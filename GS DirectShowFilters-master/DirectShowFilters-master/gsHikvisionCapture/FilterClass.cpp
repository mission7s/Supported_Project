//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <atlbase.h>
#include <math.h>
#include "HikVisionSdk.h"

extern WCHAR g_wszName[];
USHORT Format1[40] = {16, 16, _OSD_DAY, '.', _OSD_MONTH2, '.', _OSD_YEAR4, '-',  _OSD_HOUR24, ':', _OSD_MINUTE,':', _OSD_SECOND, '\0'};
USHORT FormatNoDisplay[] = {0, 0, '\0'};
#define SAMPLE_BUFFER_SIZE (1024 * 1024)


//------------------------------------------------------------------------------
//  helpers
//------------------------------------------------------------------------------
HRESULT AddInterfaceToRot(IUnknown *pInterface, DWORD &dwRegister)
{
    IMoniker * pMoniker;
    IRunningObjectTable *pROT;
    if (FAILED(GetRunningObjectTable(0, &pROT)))
    {
        return E_FAIL;
    }

    WCHAR wsz[128];
    wsprintfW(wsz, L"IgsHikvisionCapture %08x pid %08x", (DWORD_PTR)pInterface,
              GetCurrentProcessId());

    HRESULT hr = CreateItemMoniker(L"!", wsz, &pMoniker);
    if (SUCCEEDED(hr))
    {
        hr = pROT->Register(ROTFLAGS_REGISTRATIONKEEPSALIVE, pInterface, pMoniker, &dwRegister);
        pMoniker->Release();
    }

    pROT->Release();
    return hr;
}
HRESULT AddGraphToRot(IUnknown *pGraph, DWORD &dwRegister)
{
    IMoniker * pMoniker;
    IRunningObjectTable *pROT;
    if (FAILED(GetRunningObjectTable(0, &pROT)))
    {
        return E_FAIL;
    }

    WCHAR wsz[128];
    wsprintfW(wsz, L"FilterGraph %08x pid %08x", (DWORD_PTR)pGraph,
              GetCurrentProcessId());

    HRESULT hr = CreateItemMoniker(L"!", wsz, &pMoniker);
    if (SUCCEEDED(hr))
    {
        hr = pROT->Register(ROTFLAGS_REGISTRATIONKEEPSALIVE, pGraph, pMoniker, &dwRegister);
        pMoniker->Release();
    }

    pROT->Release();
    return hr;
}
//---------------------------------------------------------------------------
void __fastcall RemoveGraphFromRot(DWORD &dwRegister)
{
    IRunningObjectTable *pROT;
    if (!dwRegister)
    {
        return;
    }

    if (SUCCEEDED(GetRunningObjectTable(0, &pROT)))
    {
        pROT->Revoke(dwRegister);
        pROT->Release();
    }
    dwRegister = NULL;
}
//------------------------------------------------------------------------------
//	gsHikvisionCapture class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsHikvisionCapture::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsHikvisionCapture *pFilter = new CgsHikvisionCapture((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsHikvisionCapture::CgsHikvisionCapture(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CSource(Name, pUnk, CLSID_gsHikvisionCapture, phr),
CPersistStream(pUnk, NULL),
m_dwReg(0),
m_dwReg2(0)
{
	HRESULT hr;
	CgsHikOutputStream *pPin = 0;
	pPin = new CgsHikOutputStream(NAME("Output"), &hr, this, TEXT("Output"));
    if (pPin == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    if (FAILED(hr)) 
    {
        *phr = hr;
    }
}
//------------------------------------------------------------------------------
CgsHikvisionCapture::~CgsHikvisionCapture()
{
		if(m_dwReg)
		{
			RemoveGraphFromRot(m_dwReg);
			m_dwReg = 0;
		}
		if(m_dwReg2)
		{
			RemoveGraphFromRot(m_dwReg2);
			m_dwReg2 = 0;
		}
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsHikvisionCapture::GetState(DWORD dwMilliSecsTimeout, FILTER_STATE *pState)
{
    CheckPointer(pState, E_POINTER);
    *pState = m_State;
    if (m_State == State_Paused)
	{
        return VFW_S_CANT_CUE;
	}
    else
	{
        return S_OK;
	}
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsHikvisionCapture::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsHikvisionCapture)) 
	{
        return GetInterface((IgsHikvisionCapture *) this, ppv);
    } 
	if (riid == IID_IPersistStream) 
	{
        return GetInterface((IPersistStream *) this, ppv);
    } 
	return CSource::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsHikvisionCapture::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsHikvisionCapture;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsHikvisionCapture::SizeMax()
{
	return	sizeof(CaptureParameters);
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsHikvisionCapture::WriteToStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);
/*
	DWORD nSamplesPerSec;
	WORD  nChannels;
	WORD  wBitsPerSample;
	hr = this->GetParam(&nSamplesPerSec, &nChannels, &wBitsPerSample);
	if (FAILED(hr)) { return hr; }
	ULONG Written;
	hr = pStream->Write(&nChannels, sizeof(nChannels), &Written);
	if (FAILED(hr)) { return hr; }
	hr = pStream->Write(&nSamplesPerSec, sizeof(nSamplesPerSec), &Written);
	if (FAILED(hr)) { return hr; }
	hr = pStream->Write(&wBitsPerSample, sizeof(wBitsPerSample), &Written);
	if (FAILED(hr)) { return hr; }
*/
    return S_OK;
} //------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsHikvisionCapture::ReadFromStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);
/*
	//	read into temp vars
	ULONG Read;
	DWORD nSamplesPerSec;
	WORD  nChannels;
	WORD  wBitsPerSample;
	hr = pStream->Read(&nSamplesPerSec, sizeof(nSamplesPerSec), &Read);
	if (FAILED(hr)) { return hr; }
	hr = pStream->Read(&nChannels, sizeof(nChannels), &Read);
	if (FAILED(hr)) { return hr; }
	hr = pStream->Read(&wBitsPerSample, sizeof(wBitsPerSample), &Read);
	if (FAILED(hr)) { return hr; }

	// set values via control interface
	hr = this->SetParam(nSamplesPerSec, nChannels, wBitsPerSample);
	if (FAILED(hr)) { return hr; }
*/
    return S_OK;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT __stdcall CgsHikvisionCapture::SetParam(CaptureParameters *pParam)
{
	CheckPointer(pParam, E_POINTER);
	return ((CgsHikOutputStream*)m_paStreams[0])->SetParam(pParam);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsHikvisionCapture::GetParam(CaptureParameters *pParam)
{
	CheckPointer(pParam, E_POINTER);
	return ((CgsHikOutputStream*)m_paStreams[0])->GetParam(pParam);
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsHikvisionCapture::JoinFilterGraph(IFilterGraph * pGraph, LPCWSTR pName)
{
	HRESULT hr = CSource::JoinFilterGraph(pGraph, pName);	
	if (pGraph)
	{
//		CComQIPtr<IUnknown, &IID_IUnknown> pUnk = (IgsHikvisionCapture *) this;
		CComQIPtr<IUnknown, &IID_IUnknown> pUnk = pGraph;
		AddInterfaceToRot(pUnk, m_dwReg);
		//AddGraphToRot(pUnk, m_dwReg2);
	}
	else 
	{
		if(m_dwReg)
		{
			RemoveGraphFromRot(m_dwReg);
			m_dwReg = 0;
		}
		if(m_dwReg2)
		{
			RemoveGraphFromRot(m_dwReg2);
			m_dwReg2 = 0;
		}
	}
	return hr;
}
//------------------------------------------------------------------------------

//	CgsHikOutputStream class
//------------------------------------------------------------------------------
CgsHikOutputStream::CgsHikOutputStream(TCHAR *pObjectName, HRESULT *phr,
									CSource *pms, LPCWSTR pName)
									: CSourceStream(pObjectName, phr, pms, pName)
{
	m_fFirstSampleDelivered		= FALSE;
	m_rtSampleTime				= 0;
	m_bStreaming				= false;

	m_pBuffer	= new BYTE[SAMPLE_BUFFER_SIZE];
	m_BufferUsedSize = 0;
	m_hBufferIsReadyEvent = CreateEvent(NULL, TRUE, FALSE, NULL);
	m_hBufferIsEmptyEvent = CreateEvent(NULL, TRUE, FALSE, NULL);
	m_hShutdownEvent = CreateEvent(NULL, TRUE, FALSE, NULL);

	m_hChannel = (HANDLE)0xFFFFFFFF;


	//	init board
//	SetDefaultVideoStandard(StandardPAL);
	memset(&m_Params, 0, sizeof(m_Params));

	if (InitDSPs() <= 0)
	{
		// failed
		*phr = E_FAIL;
		return;
	}
	m_Params.ChannelsCount = GetEncodeChannelCount();
	m_Params.ChannelNum		= 0;
	m_Params.IQuantVal		= 15;
	m_Params.PQuantVal		= 15;
	m_Params.BQuantVal		= 20;
	m_Params.IsOsdVisible	= TRUE;
	m_Params.OsdX			= 16;		
	m_Params.OsdY			= 16;		
	m_Params.OsdBrightness	= 255;
	m_Params.EncoderPictureFormat	= ENC_4CIF_FORMAT;
	m_Params.KeyFrameIntervals		= 100;
	m_Params.BFrames		= 2;
	m_Params.PFrames		= 1;
	m_Params.FrameRate		= 25;
	m_Params.Maxbps			= 2 * 1024 * 1024;			
	m_Params.BitrateControlMode = brVBR;
	m_Params.Brightness		= 128;
	m_Params.Contrast		= 64;
	m_Params.Saturation		= 64;
	m_Params.Hue			= 0;

	HRESULT hr;
	hr = ApplyParams(m_Params, true);
	if (FAILED(hr))
	{
		// failed
		*phr = E_FAIL;
		return;
	}
	RegisterStreamDirectReadCallback(StreamDirectReadCallbackProxy, this);
}
//------------------------------------------------------------------------------
CgsHikOutputStream::~CgsHikOutputStream()
{
	ChannelClose(m_hChannel);
	DeInitDSPs();
	delete [] m_pBuffer;
	CloseHandle(m_hBufferIsReadyEvent);
	CloseHandle(m_hBufferIsEmptyEvent);
	CloseHandle(m_hShutdownEvent);
}
//------------------------------------------------------------------------------
//	if new parameter differ from current, apply it to board  and save as current
HRESULT CgsHikOutputStream::ApplyParams(CaptureParameters &NewParams, bool Forced)
{
	int res;
	bool RestartStreaming = false;
	if (Forced || NewParams.ChannelNum != m_Params.ChannelNum)
	{
		//	reopen channel
		if (m_hChannel != (HANDLE)0xFFFFFFFF)
		{
			Forced = true;			
			if (m_bStreaming)
			{
				res = StopVideoCapture(m_hChannel);
				RestartStreaming = true;
			}
			ChannelClose(m_hChannel);
			m_hChannel = (HANDLE)0xFFFFFFFF;
		}
		m_hChannel = ChannelOpen(NewParams.ChannelNum);
		if (m_hChannel == (HANDLE)0xFFFFFFFF)
		{
			// failed
			return E_FAIL;
		}
		m_Params.ChannelNum = NewParams.ChannelNum;
	}
	if (Forced || NewParams.EncoderPictureFormat != m_Params.EncoderPictureFormat)
	{
		if (SetEncoderPictureFormat(m_hChannel, (PictureFormat_t)NewParams.EncoderPictureFormat) != 0)
		{
			return E_FAIL;
		}
		m_Params.EncoderPictureFormat = NewParams.EncoderPictureFormat;
	}
	SetStreamType(m_hChannel, STREAM_TYPE_AVSYNC);
	if (Forced || NewParams.IQuantVal != m_Params.IQuantVal 
		|| NewParams.BQuantVal != m_Params.BQuantVal
		|| NewParams.PQuantVal != m_Params.PQuantVal)
	{
		if (SetDefaultQuant(m_hChannel, NewParams.IQuantVal, NewParams.BQuantVal, NewParams.PQuantVal) != 0)
		{
			return E_FAIL;
		}
		m_Params.IQuantVal	= NewParams.IQuantVal;
		m_Params.BQuantVal = NewParams.BQuantVal;
		m_Params.PQuantVal = NewParams.PQuantVal;
	}
	if (Forced || NewParams.KeyFrameIntervals != m_Params.KeyFrameIntervals
		|| NewParams.BFrames != m_Params.BFrames
		|| NewParams.PFrames != m_Params.PFrames
		|| NewParams.FrameRate != m_Params.FrameRate)
	{
		if (SetIBPMode(m_hChannel, NewParams.KeyFrameIntervals, NewParams.BFrames, NewParams.PFrames, NewParams.FrameRate) != 0)
		{
			return E_FAIL;
		}
		m_Params.KeyFrameIntervals	= NewParams.KeyFrameIntervals;
		m_Params.BFrames			= NewParams.BFrames;
		m_Params.PFrames			= NewParams.PFrames;
		m_Params.FrameRate			= NewParams.FrameRate;
	}
	if (Forced || NewParams.Maxbps != m_Params.Maxbps)
	{
		if (SetupBitrateControl(m_hChannel, NewParams.Maxbps) != 0)
		{
			return E_FAIL;
		}
		m_Params.Maxbps = NewParams.Maxbps;
	}
	if (Forced || NewParams.BitrateControlMode != m_Params.BitrateControlMode)
	{
		if (SetBitrateControlMode(m_hChannel, (BitrateControlType_t)NewParams.BitrateControlMode) != 0)
		{
			return E_FAIL;
		}
		m_Params.BitrateControlMode = NewParams.BitrateControlMode;
	}
	if (Forced || NewParams.OsdX != m_Params.OsdX
		|| NewParams.OsdY != m_Params.OsdY
		|| NewParams.OsdBrightness != m_Params.OsdBrightness)
	{
		Format1[0] = NewParams.OsdX;
		Format1[1] = NewParams.OsdY;
		if (SetOsdDisplayMode(m_hChannel, NewParams.OsdBrightness, TRUE, 0, Format1, FormatNoDisplay) != 0)
		{
			return E_FAIL;
		}
		m_Params.OsdX = NewParams.OsdX;
		m_Params.OsdY = NewParams.OsdY;
		m_Params.OsdBrightness = NewParams.OsdBrightness;
	}
	if (Forced || NewParams.IsOsdVisible != m_Params.IsOsdVisible)
	{
		if (SetOsd(m_hChannel, NewParams.IsOsdVisible) != 0)
		{
			return E_FAIL;
		}
		m_Params.IsOsdVisible = NewParams.IsOsdVisible;
	}
	if (Forced || NewParams.Brightness != m_Params.Brightness
		|| NewParams.Contrast != m_Params.Contrast
		|| NewParams.Saturation != m_Params.Saturation
		|| NewParams.Hue != m_Params.Hue)
	{
		if (SetVideoPara(m_hChannel, NewParams.Brightness, NewParams.Contrast, NewParams.Saturation, NewParams.Hue) != 0)
		{
			return E_FAIL;
		}
		m_Params.Brightness = NewParams.Brightness;
		m_Params.Brightness = NewParams.Brightness;
		m_Params.Brightness = NewParams.Brightness;
		m_Params.Brightness = NewParams.Brightness;
	}
	if (m_bStreaming && RestartStreaming)
	{
		CAutoLock lShared(&m_cSharedState);
		m_fFirstSampleDelivered = FALSE;
		res = StartVideoCapture(m_hChannel);
	}

	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsHikOutputStream::Active(void)
{
    // This lock must be held because the function
    // uses m_rtSampleTime, m_fFirstSampleDelivered
    CAutoLock lShared(&m_cSharedState);

    HRESULT hr = CSourceStream::Active();
	if (FAILED(hr)) { return hr; }

    m_rtSampleTime = 0;
    m_fFirstSampleDelivered = FALSE;

	ResetEvent(m_hShutdownEvent);
	ResetEvent(m_hBufferIsReadyEvent);
	SetEvent(m_hBufferIsEmptyEvent);
	StartVideoCapture(m_hChannel);
	m_bStreaming = true;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsHikOutputStream::Inactive(void)
{
    HRESULT hr = CSourceStream::Inactive();
	StopVideoCapture(m_hChannel);
	m_bStreaming = false;
	SetEvent(m_hShutdownEvent);
	if (FAILED(hr)) { return hr; }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsHikOutputStream::FillBuffer(IMediaSample *pSample)
{
	CheckPointer(pSample, E_POINTER);
	HRESULT hr;


	BYTE *pData;
	int BufSize;
    hr = pSample->GetPointer(&pData);
	if (FAILED(hr)) { return hr; }
	BufSize = pSample->GetSize();

	ZeroMemory(pData, BufSize); 

	HANDLE Handles[] = {m_hBufferIsReadyEvent, m_hShutdownEvent};
	//	wait while data arrive from device or Stop event
	DWORD res = WaitForMultipleObjects(2, Handles, FALSE, INFINITE); 
	if (res != WAIT_OBJECT_0)
	{
		return S_OK;
	}
	//	reset event
	ResetEvent(m_hBufferIsReadyEvent);

	int ActualLength = 0;
	{
		// get Buffer
		CAutoLock cAutoLock(&m_BufferLock);
		if (!(m_pBuffer && m_BufferUsedSize && (BufSize >= m_BufferUsedSize)))
		{
			return S_OK;
		}

		ActualLength = m_BufferUsedSize;
		memcpy(pData, m_pBuffer, ActualLength);
		//	inform that buffer is ready for next data
		SetEvent(m_hBufferIsEmptyEvent);
	}

	// This lock must be held because this function uses
    // m_rtSampleTime, m_fFirstSampleDelivered and
    // m_llSampleMediaTimeStart.
    CAutoLock lShared(&m_cSharedState);
	// Set the sample's time stamps.  
    CRefTime rtStart = m_rtSampleTime;

	m_rtSampleTime = m_rtSampleTime + ActualLength;

	// check duration
    hr = pSample->SetTime((REFERENCE_TIME*)&rtStart, (REFERENCE_TIME*)&m_rtSampleTime);
	if (FAILED(hr)) { return hr; }

	//	set actual length
    hr = pSample->SetActualDataLength(ActualLength);
	if (FAILED(hr)) { return hr; }

    // Set the sample's properties.
    hr = pSample->SetPreroll(FALSE);
	if (FAILED(hr)) { return hr; }

    hr = pSample->SetMediaType(NULL);
	if (FAILED(hr)) { return hr; }
   
    hr = pSample->SetDiscontinuity(!m_fFirstSampleDelivered);
	if (FAILED(hr)) { return hr; }
    
//    hr = pSample->SetSyncPoint(!m_fFirstSampleDelivered);
//    hr = pSample->SetSyncPoint(TRUE);
//	if (FAILED(hr)) { return hr; }

	// Set media times
//	LONGLONG llMediaTimeStart = llMulDiv(m_rtStart + rtStart, pwfexCurrent->nSamplesPerSec, UNITS, 0);	// in samples
//	LONGLONG llMediaTimeStop = llMulDiv(m_rtStart + m_rtSampleTime, pwfexCurrent->nSamplesPerSec, UNITS, 0);	// in samples
    
//	hr = pSample->SetMediaTime(&llMediaTimeStart, &llMediaTimeStop);
//	if (FAILED(hr)) { return hr; }

	//	for debug
	//*pData = 0xff;
	//*((int*)(pData + 1)) = (int)llMediaTimeStart;

    m_fFirstSampleDelivered = TRUE;
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsHikOutputStream::DecideBufferSize(IMemAllocator * pAlloc, 
						ALLOCATOR_PROPERTIES * ppropInputRequest)
{
	CheckPointer(pAlloc, E_POINTER);
    CheckPointer(ppropInputRequest, E_POINTER);


    ppropInputRequest->cbBuffer = SAMPLE_BUFFER_SIZE;
    ppropInputRequest->cBuffers = 2;

    ALLOCATOR_PROPERTIES Actual;
    HRESULT hr = pAlloc->SetProperties(ppropInputRequest, &Actual);
    if(FAILED(hr))
    {
        return hr;
    }

    // Is this allocator unsuitable

    if(Actual.cbBuffer < ppropInputRequest->cbBuffer)
    {
        return E_FAIL;
    }


	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsHikOutputStream::GetMediaType(CMediaType *pMediaType)
{
	pMediaType->SetType(&MEDIATYPE_Stream);
	pMediaType->SetSubtype(&MEDIASUBTYPE_MPEG2_TRANSPORT);
	return S_OK;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT CgsHikOutputStream::SetParam(CaptureParameters *pParam)
{
	CheckPointer(pParam, E_POINTER);
	CAutoLock cAutoLock(&m_ParamLock);

	if (pParam->ChannelNum > m_Params.ChannelsCount - 1 || pParam->ChannelNum < 0)
	{
		return E_INVALIDARG;
	}
	return ApplyParams(*pParam);
}
//------------------------------------------------------------------------------
HRESULT CgsHikOutputStream::GetParam(CaptureParameters *pParam)
{
	CheckPointer(pParam, E_POINTER);
	CAutoLock cAutoLock(&m_ParamLock);

	*pParam = m_Params;

	return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsHikOutputStream::NonDelegatingQueryInterface( REFIID riid, void ** ppv )
{
    if (riid == IID_IKsPropertySet) 
    {
        return GetInterface((IKsPropertySet*)this, ppv);
    }
    return CSourceStream::NonDelegatingQueryInterface(riid, ppv);
}
//------------------------------------------------------------------------------
// Set: Cannot set any properties.
STDMETHODIMP CgsHikOutputStream::Set(REFGUID guidPropSet, DWORD dwID,
			void *pInstanceData, DWORD cbInstanceData, void *pPropData, 
			DWORD cbPropData)
{
    return E_NOTIMPL;
}
//------------------------------------------------------------------------------
// Get: Return the pin category (our only property). 
STDMETHODIMP CgsHikOutputStream::Get(
							REFGUID guidPropSet,   // Which property set.
							DWORD dwPropID,        // Which property in that set.
							void *pInstanceData,   // Instance data (ignore).
							DWORD cbInstanceData,  // Size of the instance data (ignore).
							void *pPropData,       // Buffer to receive the property data.
							DWORD cbPropData,      // Size of the buffer.
							DWORD *pcbReturned     // Return the size of the property.
)
{
    if (guidPropSet != AMPROPSETID_Pin) 
        return E_PROP_SET_UNSUPPORTED;
    if (dwPropID != AMPROPERTY_PIN_CATEGORY)
        return E_PROP_ID_UNSUPPORTED;
    if (pPropData == NULL && pcbReturned == NULL)
        return E_POINTER;
    if (pcbReturned)
        *pcbReturned = sizeof(GUID);
    if (pPropData == NULL)  // Caller just wants to know the size.
        return S_OK;
    if (cbPropData < sizeof(GUID)) // The buffer is too small.
        return E_UNEXPECTED;
    *(GUID *)pPropData = PIN_CATEGORY_CAPTURE;
    return S_OK;
}
//------------------------------------------------------------------------------
// QuerySupported: Query whether the pin supports the specified property.
STDMETHODIMP CgsHikOutputStream::QuerySupported(REFGUID guidPropSet, DWORD dwPropID,
										DWORD *pTypeSupport)
{
    if (guidPropSet != AMPROPSETID_Pin)
        return E_PROP_SET_UNSUPPORTED;
    if (dwPropID != AMPROPERTY_PIN_CATEGORY)
        return E_PROP_ID_UNSUPPORTED;
    if (pTypeSupport)
        // We support getting this property, but not setting it.
        *pTypeSupport = KSPROPERTY_SUPPORT_GET; 
    return S_OK;
}
//------------------------------------------------------------------------------
int __cdecl CgsHikOutputStream::StreamDirectReadCallbackProxy(ULONG channelNum, void *DataBuf, DWORD Length, int frameType, void *context)
{
	CgsHikOutputStream *pInstance	= (CgsHikOutputStream *)context;
	if (pInstance)
	{
		return pInstance->StreamDirectReadCallback(channelNum, DataBuf, Length, frameType);
	}
	return 0;
}
//------------------------------------------------------------------------------
int CgsHikOutputStream::StreamDirectReadCallback(ULONG channelNum, void *DataBuf, DWORD Length, int frameType)
{

	if (!( frameType == PktIFrames 
		|| frameType == PktPFrames
		|| frameType == PktBBPFrames
		|| frameType == PktAudioFrames
		|| frameType == PktSysHeader
		|| frameType == PktBPFrames
		|| frameType == PktSFrames
		))
	{
		return 0;
	}
	//	wait while FillBuffer send data in Buffer or Stop event
	HANDLE Handles[] = {m_hBufferIsEmptyEvent, m_hShutdownEvent};
	DWORD res = WaitForMultipleObjects(2, Handles, FALSE, INFINITE); 
	if (res != WAIT_OBJECT_0)
	{
		return S_OK;
	}
	//	reset
	ResetEvent(m_hBufferIsEmptyEvent);
	//	get Buffer
	CAutoLock cAutoLock(&m_BufferLock);
	if (!m_pBuffer || Length > SAMPLE_BUFFER_SIZE)
	{
		return 0;
	}
	memcpy(m_pBuffer, DataBuf, Length);
	m_BufferUsedSize = Length;
	//	inform FillBuffer that data is ready
	SetEvent(m_hBufferIsReadyEvent);

	return 0;
}
//------------------------------------------------------------------------------

