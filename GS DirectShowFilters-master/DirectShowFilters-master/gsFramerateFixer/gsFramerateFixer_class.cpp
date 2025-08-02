//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "gsFramerateFixer_class.h"
#include <Dvdmedia.h>
#include <atlbase.h>


extern WCHAR g_wszName[];
//------------------------------------------------------------------------------
CgsFramerateFixerFilter::CgsFramerateFixerFilter(TCHAR *Name, LPUNKNOWN pUnk)
        : CTransformFilter (Name, pUnk,  CLSID_gsFramerateFixer),
		CPersistStream(pUnk, NULL)
{
	m_AvgTimePerFrame	= 400000;
	m_Enabled			= false;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::CheckInputType(const CMediaType *mtIn)
{
	if (mtIn->formattype != FORMAT_VideoInfo && mtIn->formattype != FORMAT_VideoInfo2)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::GetMediaType(int iPosition, CMediaType *pMediaType)
{
    // Is the input pin connected
    if (m_pInput->IsConnected() == FALSE) 
	{
        return E_UNEXPECTED;
    }

    if (iPosition < 0)
    {
        return E_INVALIDARG;
    }
	HRESULT hr;
	CheckPointer(pMediaType,E_POINTER);

	//	get media types from upstream pin
	CComPtr<IPin> pPin;
	hr = m_pInput->ConnectedTo(&pPin);
	if (FAILED(hr))
	{
		return VFW_S_NO_MORE_ITEMS;
	}
	CComPtr<IEnumMediaTypes> pEnum;
	hr = pPin->EnumMediaTypes(&pEnum);
	if (FAILED(hr))
	{
		return VFW_S_NO_MORE_ITEMS;
	}
	hr = pEnum->Skip(iPosition);
	if (hr != S_OK)
	{
		return VFW_S_NO_MORE_ITEMS;
	}
	AM_MEDIA_TYPE *mtUp;
	ULONG Fetched = 0;
	hr = pEnum->Next(1, &mtUp, &Fetched);
	if (hr != S_OK)
	{
		return VFW_S_NO_MORE_ITEMS;
	}
	pMediaType->Set(*mtUp);
	DeleteMediaType(mtUp);
	hr = ApplyFix(pMediaType);
	if (SUCCEEDED(hr))
	{
		return S_OK;
	}
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::CheckTransform(const CMediaType *mtIn, const CMediaType *mtOut)
{
	DbgLog((LOG_TRACE, 0, TEXT("+++ CheckTransform +++++++++++++")));
	DisplayType(TEXT("In type:\r\n"), mtIn);
	DisplayType(TEXT("Out type:\r\n"), mtOut);

	HRESULT hr = S_OK;
	if (m_pOutput->IsConnected() && !m_pInput->IsConnected() || m_State != State_Stopped)
	{
		//	output is connected (input - not) so just check if we can process this input
		hr = CanProcess(mtIn, mtOut);
		DbgLog((LOG_TRACE, 0, TEXT("returned x%08X"), hr));
		DbgLog((LOG_TRACE, 0, TEXT("-----------------------------")));
		return hr;
	}

	//	otherwise we accept any output type that exists in upstream pin mediatypes
	//	we will return S_OK if upstream filter can output mtOut type
	//	if current input type differ from mtOut we will reconnect upstream pin later


/*	// let's ask upstream pin
		
	CMediaType mtTestIn = m_pInput->CurrentMediaType();
	CMediaType mtTestOut = *mtOut;
	hr = CreateInputTypeMedia(mtTestIn, mtTestOut);
	if (hr == S_OK)
	{
		CComPtr<IPin> pPin;
		hr = m_pInput->ConnectedTo(&pPin);
		DbgLog((LOG_TRACE, 0, TEXT("=== ConnectedTo hr:x%08X ==============="), hr));
		if (SUCCEEDED(hr))
		{
			hr = pPin->QueryAccept(&mtTestIn);
			DbgLog((LOG_TRACE, 0, TEXT("=== QueryAccept hr:x%08X ==============="), hr));
			if (S_OK == hr)
			{
				hr = IsPositiveHeight(mtTestIn);
				DbgLog((LOG_TRACE, 0, TEXT("=== IsPositiveHeight hr:x%08X ==============="), hr));
				if (hr == S_OK)
				{
					DbgLog((LOG_TRACE, 0, TEXT("returned S_OK")));
					DbgLog((LOG_TRACE, 0, TEXT("-----------------------------")));
					return S_OK;
				}
			}
		}
	}
	DbgLog((LOG_TRACE, 0, TEXT("returned VFW_E_TYPE_NOT_ACCEPTED")));
	DbgLog((LOG_TRACE, 0, TEXT("-----------------------------")));
	return VFW_E_TYPE_NOT_ACCEPTED;
*/
	//	enum all upstream pin's preferred types and search proposed output type
	int i = 0;
	CMediaType mtTemp;
	while (GetMediaType(i++, &mtTemp) == S_OK)
	{
		if (CheckInputType(&mtTemp) == S_OK)
		{
			if (CanProcess(&mtTemp, mtOut) == S_OK)
			{
				DbgLog((LOG_TRACE, 0, TEXT("returned S_OK")));
				DbgLog((LOG_TRACE, 0, TEXT("-----------------------------")));
				return S_OK;
			}
		}
		mtTemp.InitMediaType();			
	}
	DbgLog((LOG_TRACE, 0, TEXT("returned VFW_E_TYPE_NOT_ACCEPTED")));
	DbgLog((LOG_TRACE, 0, TEXT("-----------------------------")));
	return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::CanProcess(const CMediaType *mtIn, const CMediaType *mtOut)
{
    CheckPointer(mtIn,E_POINTER);
    CheckPointer(mtOut,E_POINTER);

	CMediaType mtTemp;
	mtTemp.Set(*mtIn);
	HRESULT hr;
	if (FAILED(hr = ApplyFix(&mtTemp)))
	{
		return hr;
	}
	VIDEOINFOHEADER2 *pInVih2 = reinterpret_cast<VIDEOINFOHEADER2*>(mtTemp.pbFormat);
	VIDEOINFOHEADER *pInVih = reinterpret_cast<VIDEOINFOHEADER*>(mtTemp.pbFormat);
	VIDEOINFOHEADER2 *pVih2 = reinterpret_cast<VIDEOINFOHEADER2*>(mtOut->pbFormat);
	VIDEOINFOHEADER *pVih = reinterpret_cast<VIDEOINFOHEADER*>(mtOut->pbFormat);

	if (mtTemp == *mtOut)
	{
		return S_OK;
	}
	return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::ApplyFix(AM_MEDIA_TYPE *pMediaType)
{
	if (!pMediaType->cbFormat || !pMediaType->pbFormat)
	{
		return E_INVALIDARG; 
	}
	if (!m_Enabled)
	{
		return S_OK;
	}

	if (pMediaType->formattype == FORMAT_VideoInfo)
	{
		VIDEOINFOHEADER *pVih = reinterpret_cast<VIDEOINFOHEADER*>(pMediaType->pbFormat);
		pVih->AvgTimePerFrame = m_AvgTimePerFrame;	
		return S_OK;
	}

	if (pMediaType->formattype == FORMAT_VideoInfo2)
	{
		VIDEOINFOHEADER2 *pVih2 = reinterpret_cast<VIDEOINFOHEADER2*>(pMediaType->pbFormat);
		pVih2->AvgTimePerFrame = m_AvgTimePerFrame;	
		return S_OK;
	}

	return E_NOTIMPL;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::DecideBufferSize(IMemAllocator * pAllocator,
													ALLOCATOR_PROPERTIES *pprop)
{
    CheckPointer(pAllocator,E_POINTER);
    CheckPointer(pprop,E_POINTER);
	
    if (m_pInput->IsConnected() == FALSE) 
	{
        return E_UNEXPECTED;
    }
	HRESULT hr = S_OK;

	//	fill manually
	ALLOCATOR_PROPERTIES InProp;
	ZeroMemory(&InProp, sizeof(InProp));
	InProp.cBuffers = 1;
	InProp.cbBuffer = m_pOutput->CurrentMediaType().GetSampleSize();	
 //   if (m_pOutput->IsConnected() == TRUE) 
	//{
	//	long size = m_pOutput->CurrentMediaType().GetSampleSize();
	//	if (size > InProp.cbBuffer)
	//	{
	//		InProp.cbBuffer = size;
	//	}
 //   }
	//InProp.cbBuffer += 1024;

	//	select max values
	if (pprop)
	{
		InProp.cBuffers = max (pprop->cBuffers, InProp.cBuffers);
		InProp.cbBuffer = max (pprop->cbBuffer, InProp.cbBuffer);
		InProp.cbPrefix = max (pprop->cbPrefix, InProp.cbPrefix);
		InProp.cbAlign = max (pprop->cbAlign, InProp.cbAlign);
	}
    if (InProp.cbAlign == 0)
    {
        InProp.cbAlign = 1;
    }
	
	// Set allocator properties.
    ALLOCATOR_PROPERTIES Actual;
    hr = pAllocator->SetProperties(&InProp, &Actual);
    if (FAILED(hr)) 
    {
        return hr;
    }
    // Even when it succeeds, check the actual result.
    if (InProp.cbBuffer > Actual.cbBuffer) 
    {
        return E_FAIL;
    }
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::Transform(IMediaSample * pIn, IMediaSample *pOut)
{
	HRESULT hr;
	// Get pointers to the underlying buffers.
    BYTE *pBufferIn = NULL, *pBufferOut = NULL;
    hr = pIn->GetPointer(&pBufferIn);
    if (FAILED(hr))
    {
        return hr;
    }
    hr = pOut->GetPointer(&pBufferOut);
    if (FAILED(hr))
    {
        return hr;
    }
	long ActSize = pIn->GetActualDataLength();
	long DestSize = pOut->GetSize();
	if (DestSize < ActSize)
	{
		return E_FAIL;
	}

    // Process the data.
	CopyMemory(pBufferOut, pBufferIn, ActSize);

    hr = pOut->SetActualDataLength(ActSize);
	hr = pOut->SetSyncPoint(pIn->IsSyncPoint() == S_OK ? TRUE : FALSE);


	// Look for format changes from the video renderer.
    CMediaType *pmt = 0;
	if (S_OK == pOut->GetMediaType((AM_MEDIA_TYPE**)&pmt) && pmt)
    {
        // Notify our own output pin about the new type.
        m_pOutput->SetMediaType(pmt);
		CMediaType NewIn = m_pInput->CurrentMediaType();
		CMediaType NewOut = *pmt;
        DeleteMediaType(pmt);
	} 

    return S_OK;

}
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsFramerateFixerFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *pHr)
{
    CgsFramerateFixerFilter *pFilter = new CgsFramerateFixerFilter((TCHAR *)g_wszName, pUnk);
    if (pFilter == NULL) 
    {
        *pHr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::CompleteConnect(PIN_DIRECTION direction, IPin *pReceivePin)
{
	return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsFramerateFixerFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == IID_IgsFramerateFixer) 
	{
        return GetInterface((IgsFramerateFixer *) this, ppv);
    } 
	if (riid == IID_ISpecifyPropertyPages) 
	{
        return GetInterface((ISpecifyPropertyPages *) this, ppv);
    } 
	if (riid == IID_IPersistStream) 
	{
        return GetInterface((IPersistStream *) this, ppv);
    } 

	return CTransformFilter::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
//	IgsFramerateFixer methods
STDMETHODIMP CgsFramerateFixerFilter::get_Enabled(BOOL *bEnabled)
{
	CAutoLock cAutoLock(&m_Lock);
	CheckPointer(bEnabled, E_POINTER);	
	*bEnabled = m_Enabled;
	return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsFramerateFixerFilter::put_Enabled(BOOL bEnabled)
{
	CAutoLock cAutoLock(&m_Lock);
	if (m_Enabled != (bEnabled != 0))
	{
		if (m_State != State_Stopped)
		{
			return VFW_E_WRONG_STATE;
		}
		m_Enabled = (bEnabled != 0);
		SetDirty(TRUE);
		if (m_pOutput && m_pOutput->IsConnected())
		{
			HRESULT hr = m_pGraph->Reconnect(m_pOutput);
		}
	}
	return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsFramerateFixerFilter::get_AvgTimePerFrame(LONGLONG *iAvgTimePerFrame)
{
	CAutoLock cAutoLock(&m_Lock);
	CheckPointer(iAvgTimePerFrame, E_POINTER);	
	*iAvgTimePerFrame = m_AvgTimePerFrame;
	return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsFramerateFixerFilter::put_AvgTimePerFrame(LONGLONG iAvgTimePerFrame)
{
	CAutoLock cAutoLock(&m_Lock);
	if (m_AvgTimePerFrame != iAvgTimePerFrame)
	{
		if (m_State != State_Stopped)
		{
			return VFW_E_WRONG_STATE;
		}
		m_AvgTimePerFrame = iAvgTimePerFrame;
		SetDirty(TRUE);
		if (m_pOutput && m_pOutput->IsConnected())
		{
			HRESULT hr = m_pGraph->Reconnect(m_pOutput);
		}
	}
	return S_OK;
}
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsFramerateFixerFilter::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsFramerateFixer;
    return S_OK;

} 
//------------------------------------------------------------------------------
int CgsFramerateFixerFilter::SizeMax()
{
    return sizeof(bool) + sizeof(REFERENCE_TIME);
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsFramerateFixerFilter::WriteToStream(IStream *pStream)
{
	CAutoLock cAutoLock(&m_Lock);
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

	ULONG Written;
	hr = pStream->Write(&m_Enabled, sizeof(m_Enabled), &Written);
	if (FAILED(hr)) { return hr; }
	hr = pStream->Write(&m_AvgTimePerFrame, sizeof(m_AvgTimePerFrame), &Written);
	if (FAILED(hr)) { return hr; }

    return S_OK;
} //------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsFramerateFixerFilter::ReadFromStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

	//	read into temp vars
	ULONG Read;
	bool bVar;
	REFERENCE_TIME rtVar;
	hr = pStream->Read(&bVar, sizeof(m_Enabled), &Read);
	if (FAILED(hr)) { return hr; }
	hr = pStream->Read(&rtVar, sizeof(m_AvgTimePerFrame), &Read);
	if (FAILED(hr)) { return hr; }

	// set values via control interface
	hr = this->put_Enabled(bVar ? 1: 0);
	if (FAILED(hr)) { return hr; }
	hr = this->put_AvgTimePerFrame(rtVar);
	if (FAILED(hr)) { return hr; }

    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsFramerateFixerFilter::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsFramerateFixerProp;
    return S_OK;
}
//------------------------------------------------------------------------------
CFramerateFixerOutputPin::CFramerateFixerOutputPin( TCHAR *pObjectName,
													CTransformFilter *pTransformFilter,
													HRESULT *phr,
													LPCWSTR pPinName)
													: CTransformOutputPin(pObjectName, pTransformFilter, phr, pPinName)
{
}
//------------------------------------------------------------------------------
//	I need to overload this method to call RealCompleteConnectOutputPin method
//	only when output pin is REALLY connected (media type and allocator OK)
HRESULT CFramerateFixerOutputPin::CompleteConnect(IPin *pReceivePin)
{
	HRESULT hr = CTransformOutputPin::CompleteConnect(pReceivePin);
	if (SUCCEEDED(hr))
	{
		((CgsFramerateFixerFilter*)m_pTransformFilter)->RealCompleteConnectOutputPin();
	}
	return hr;
}
////------------------------------------------------------------------------------
//CFramerateFixerInputPin::CFramerateFixerInputPin( TCHAR *pObjectName,
//													CTransformFilter *pTransformFilter,
//													HRESULT *phr,
//													LPCWSTR pPinName)
//													: CTransformInputPin(pObjectName, pTransformFilter, phr, pPinName)
//{
//}
////------------------------------------------------------------------------------
//STDMETHODIMP CFramerateFixerInputPin::NotifyAllocator(IMemAllocator * pAllocator,
//														BOOL bReadOnly)
//{
//    CheckPointer(pAllocator,E_POINTER);
//    ValidateReadPtr(pAllocator,sizeof(IMemAllocator));
//    CAutoLock cObjectLock(m_pLock);
//
//    if (m_pAllocator != pAllocator) 
//	{
//        return E_FAIL;
//    }
//
//    // the readonly flag indicates whether samples from this allocator should
//    // be regarded as readonly - if true, then inplace transforms will not be
//    // allowed.
//    m_bReadOnly = (BYTE)bReadOnly;
//    return S_OK;
//}
//------------------------------------------------------------------------------
//	overload this method to use our output pin implementation
CBasePin *CgsFramerateFixerFilter::GetPin(int n)
{
    HRESULT hr = S_OK;

    // Create an input pin if necessary

    if (m_pInput == NULL) {

        m_pInput = new /*CFramerateFixerInputPin*/CTransformInputPin(NAME("Transform input pin"),
                                          this,              // Owner filter
                                          &hr,               // Result code
                                          L"XForm In");      // Pin name


        //  Can't fail
        ASSERT(SUCCEEDED(hr));
        if (m_pInput == NULL) {
            return NULL;
        }
        m_pOutput = (CTransformOutputPin *)
		   new CFramerateFixerOutputPin(NAME("Transform output pin"),
                                            this,            // Owner filter
                                            &hr,             // Result code
                                            L"XForm Out");   // Pin name


        // Can't fail
        ASSERT(SUCCEEDED(hr));
        if (m_pOutput == NULL) {
            delete m_pInput;
            m_pInput = NULL;
        }
    }

    // Return the appropriate pin

    if (n == 0) {
        return m_pInput;
    } else
    if (n == 1) {
        return m_pOutput;
    } else {
        return NULL;
    }
}
//------------------------------------------------------------------------------
HRESULT CgsFramerateFixerFilter::RealCompleteConnectOutputPin()
{
	HRESULT hr;
	//	output pin now connected
	//	let's reconnect input pin if needed
	DbgLog((LOG_TRACE, 0, TEXT("=== Real CompleteConnect Out ===============")));

    // Check if the current input type is compatible.
    hr = CanProcess(&m_pInput->CurrentMediaType(),
					&m_pOutput->CurrentMediaType());
    if (FAILED(hr))
    {
		// we need to reconnect the input pin.
		CMediaType mtIn, mtOut;
		mtIn.Set(m_pInput->CurrentMediaType());
		mtOut.Set(m_pOutput->CurrentMediaType());
		hr = CreateInputTypeMedia(mtIn, mtOut);
		if (hr == S_OK)
		{
			CComPtr<IPin> pPin;
			hr = m_pInput->ConnectedTo(&pPin);
			DbgLog((LOG_TRACE, 0, TEXT("=== ConnectedTo hr:x%08X ==============="), hr));
			if (SUCCEEDED(hr))
			{
				hr = pPin->QueryAccept(&mtIn);
				DbgLog((LOG_TRACE, 0, TEXT("=== QueryAccept hr:x%08X ==============="), hr));
				if (S_OK == hr)
				{
					DisplayType(TEXT("Reconnecting Pin with new In type:\r\n"), &mtIn);
					hr = ReconnectPin(pPin, &mtIn);
					DbgLog((LOG_TRACE, 0, TEXT("=== ReconnectPin hr:x%08X ==============="), hr));
				}
			}
		}
    }
	return S_OK;
}
//------------------------------------------------------------------------------
//	Construct input type from output
HRESULT CgsFramerateFixerFilter::CreateInputTypeMedia(CMediaType & mtIn, CMediaType &mtOut)
{
	HRESULT hr;

	REFERENCE_TIME rtIn = 0;
	if (mtIn.formattype == FORMAT_VideoInfo)
	{
		VIDEOINFOHEADER *pVih = reinterpret_cast<VIDEOINFOHEADER*>(mtIn.pbFormat);
		rtIn = pVih->AvgTimePerFrame;	
	}
	else if (mtIn.formattype == FORMAT_VideoInfo2)
	{
		VIDEOINFOHEADER2 *pVih2 = reinterpret_cast<VIDEOINFOHEADER2*>(mtIn.pbFormat);
		rtIn = pVih2->AvgTimePerFrame;	
	}
	if (rtIn != 0)
	{
		if (mtOut.formattype == FORMAT_VideoInfo)
		{
			mtIn = mtOut;
			VIDEOINFOHEADER *pVih = reinterpret_cast<VIDEOINFOHEADER*>(mtIn.pbFormat);
			pVih->AvgTimePerFrame = rtIn;	
			return S_OK;
		}
		else if (mtOut.formattype == FORMAT_VideoInfo2)
		{
			mtIn = mtOut;
			VIDEOINFOHEADER2 *pVih2 = reinterpret_cast<VIDEOINFOHEADER2*>(mtIn.pbFormat);
			pVih2->AvgTimePerFrame = rtIn;	
			return S_OK;
		}
	}
	return E_NOTIMPL;
}
//------------------------------------------------------------------------------
//	Construct input type from output
/*HRESULT CgsFramerateFixerFilter::IsPositiveHeight(CMediaType & mtOut)
{
	HRESULT hr = S_FALSE;

	if (mtOut.formattype == FORMAT_VideoInfo)
	{
		VIDEOINFOHEADER *pVih = reinterpret_cast<VIDEOINFOHEADER*>(mtOut.pbFormat);
		return pVih->bmiHeader.biHeight > 0 ? S_OK : S_FALSE;	
	}
	else if (mtOut.formattype == FORMAT_VideoInfo2)
	{
		VIDEOINFOHEADER2 *pVih2 = reinterpret_cast<VIDEOINFOHEADER2*>(mtOut.pbFormat);
		return pVih2->bmiHeader.biHeight > 0 ? S_OK : S_FALSE;	
	}
	return E_NOTIMPL;
}*/
//------------------------------------------------------------------------------
