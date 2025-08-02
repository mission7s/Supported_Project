//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <atlbase.h>
#include <math.h>

extern WCHAR g_wszName[];

#define NANO 10000000

//------------------------------------------------------------------------------
//	CgsPushSourceGenerator class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsPushSourceGenerator::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsPushSourceGenerator *pFilter = new CgsPushSourceGenerator((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsPushSourceGenerator::CgsPushSourceGenerator(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CSource(Name, pUnk, CLSID_gsPushSourceGenerator, phr)
//, CPersistStream(pUnk, NULL)
{
	HRESULT hr;
	CgsPushSourceStream *pStream = new CgsPushSourceStream(NAME("Output"), &hr, this, TEXT("Output"));
    if (pStream == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    if (FAILED(hr)) 
    {
        *phr = hr;
    }
}
//------------------------------------------------------------------------------
CgsPushSourceGenerator::~CgsPushSourceGenerator()
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsPushSourceGenerator::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsPushSourceGenerator)) 
	{
        return GetInterface((IgsPushSourceGenerator *) this, ppv);
    } 
/*	if (riid == IID_IPersistStream) 
	{
        return GetInterface((IPersistStream *) this, ppv);
    }*/ 
	return CSource::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
//	control interface methods
HRESULT __stdcall CgsPushSourceGenerator::SetParam(AM_MEDIA_TYPE *pMediaType)
{
	CheckPointer(m_paStreams, E_POINTER);
	CheckPointer(m_paStreams[0], E_POINTER);
	return ((CgsPushSourceStream*)m_paStreams[0])->SetParam(pMediaType);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsPushSourceGenerator::GetParam(AM_MEDIA_TYPE *pMediaType)
{
	CheckPointer(m_paStreams, E_POINTER);
	CheckPointer(m_paStreams[0], E_POINTER);
	return ((CgsPushSourceStream*)m_paStreams[0])->GetParam(pMediaType);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsPushSourceGenerator::SetCallback(IgsPushSourceGeneratorCallback *pCallback, INT_PTR Cookie)
{
	CheckPointer(m_paStreams, E_POINTER);
	CheckPointer(m_paStreams[0], E_POINTER);
	return ((CgsPushSourceStream*)m_paStreams[0])->SetCallback(pCallback, Cookie);
}
//------------------------------------------------------------------------------
//	CgsPushSourceStream class
//------------------------------------------------------------------------------
CgsPushSourceStream::CgsPushSourceStream(TCHAR *pObjectName, HRESULT *phr,
									CSource *pms, LPCWSTR pName)
									: CSourceStream(pObjectName, phr, pms, pName)
									//, CSourceSeeking(pObjectName, (IPin*)this, phr, &m_cSharedState)
{
	m_fFirstSampleDelivered		= FALSE;
	m_rtSampleTime				= 0;
	m_DebugFillColor			= 0;
	m_pCallback					= NULL;

	//	for del
	//	SetMediaDuration(10 * UNITS);

	m_MediaParams.InitMediaType();
	m_MediaParams.SetType(&MEDIATYPE_Video);
	m_MediaParams.SetSubtype(&MEDIASUBTYPE_RGB24);
	m_MediaParams.SetFormatType(&FORMAT_VideoInfo);
	m_MediaParams.AllocFormatBuffer(sizeof(VIDEOINFOHEADER));
	VIDEOINFOHEADER *pVH = (VIDEOINFOHEADER*) m_MediaParams.Format();
	ZeroMemory(pVH, m_MediaParams.FormatLength()); 
	pVH->AvgTimePerFrame = NANO /25;
	pVH->bmiHeader.biSize = sizeof (pVH->bmiHeader);
	pVH->bmiHeader.biBitCount = 24;
	pVH->bmiHeader.biPlanes = 1;
	pVH->bmiHeader.biWidth = 800;
	pVH->bmiHeader.biHeight = 600;
	pVH->bmiHeader.biSizeImage = DIBSIZE(pVH->bmiHeader);

	m_MediaParams.lSampleSize = pVH->bmiHeader.biSizeImage;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::Active(void)
{
    // This lock must be held because the function
    // uses m_rtSampleTime, m_fFirstSampleDelivered
    // and m_llSampleMediaTimeStart.
    CAutoLock lShared(&m_cSharedState);

    HRESULT hr = CSourceStream::Active();
	if (FAILED(hr)) { return hr; }

    m_rtSampleTime = 0;
    m_fFirstSampleDelivered = FALSE;

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::FillBuffer(IMediaSample *pSample)
{
	CheckPointer(pSample, E_POINTER);
	HRESULT hr;

	// This lock must be held because this function uses
    // m_rtSampleTime, m_fFirstSampleDelivered and
    // m_llSampleMediaTimeStart.
    CAutoLock lShared(&m_cSharedState);

	VIDEOINFOHEADER *pVH = (VIDEOINFOHEADER*) m_mt.Format();
    BYTE *pData;
	int BufSize;
    hr = pSample->GetPointer(&pData);
	if (FAILED(hr)) { return hr; }
	BufSize = pSample->GetSize();

	//ZeroMemory(pData, BufSize); 

	// Set the sample's time stamps.  
    CRefTime rtStart = m_rtSampleTime;

    m_rtSampleTime = rtStart + pVH->AvgTimePerFrame;

	int ActualLength = BufSize;
	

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
    
    hr = pSample->SetSyncPoint(TRUE);
	if (FAILED(hr)) { return hr; }

	// Set media times
	LONGLONG llMediaTimeStart = llMulDiv(/*m_rtStart + */rtStart, pVH->AvgTimePerFrame, UNITS, 0);	// in samples
	LONGLONG llMediaTimeStop = llMulDiv(/*m_rtStart + */m_rtSampleTime, pVH->AvgTimePerFrame, UNITS, 0);	// in samples
   
   	hr = pSample->SetMediaTime(&llMediaTimeStart, &llMediaTimeStop);
	if (FAILED(hr)) { return hr; }

	{
		CAutoLock cAutoLock(&m_ParamLock);	
		if (m_pCallback)
		{
			hr = m_pCallback->FillBuffer(pSample, m_Cookie);
		}
		else
		{
			//	for debug. fill solid color
			FillMemory(pData, BufSize, m_DebugFillColor);
			m_DebugFillColor = ~m_DebugFillColor;
			hr = S_OK;
		}
	
	}
	

    m_fFirstSampleDelivered = TRUE;
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::DecideBufferSize(IMemAllocator * pAlloc, 
						ALLOCATOR_PROPERTIES * ppropInputRequest)
{
	CheckPointer(pAlloc, E_POINTER);
    CheckPointer(ppropInputRequest, E_POINTER);

    VIDEOINFOHEADER *pVH = (VIDEOINFOHEADER*)m_mt.Format();

    ppropInputRequest->cbBuffer = m_mt.lSampleSize;

    ppropInputRequest->cBuffers = 5;


    // Ask the allocator to reserve us the memory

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
HRESULT CgsPushSourceStream::GetMediaType(CMediaType *pMediaType)
{

	*pMediaType = m_MediaParams;
	return S_OK;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT __stdcall CgsPushSourceStream::SetParam(AM_MEDIA_TYPE *pMediaType)
{
	//	we will check connection status
	CAutoLock lock(m_pFilter->pStateLock());
	if (this->IsConnected())
	{
		return VFW_E_WRONG_STATE;
	}
	CheckPointer(pMediaType, E_INVALIDARG);

	CAutoLock cAutoLock(&m_ParamLock);

	//	set new values
	m_MediaParams = *pMediaType;

	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsPushSourceStream::GetParam(AM_MEDIA_TYPE *pMediaType)
{
	CheckPointer(pMediaType, E_INVALIDARG);

	CAutoLock cAutoLock(&m_ParamLock);

	CopyMediaType(pMediaType, &m_MediaParams);
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsPushSourceStream::SetCallback(IgsPushSourceGeneratorCallback *pCallback, INT_PTR Cookie)
{
	CAutoLock cAutoLock(&m_ParamLock);
	if (m_pCallback)
	{
		m_pCallback->Release();
		m_pCallback = NULL;
	}
	m_pCallback = pCallback;
	if (m_pCallback)
	{
		m_pCallback->AddRef();
	}
	m_Cookie = Cookie;
	return S_OK;
}
//------------------------------------------------------------------------------
//void CgsPushSourceStream::UpdateFromSeek()
//{
//    if (ThreadExists()) 
//    {
//        DeliverBeginFlush();
//        Stop();
//        DeliverEndFlush();
//        Run();
//    }
//}
//------------------------------------------------------------------------------
STDMETHODIMP CgsPushSourceStream::NonDelegatingQueryInterface( REFIID riid, void ** ppv )
{
    //if (riid == IID_IMediaSeeking) 
    //{
    //    return CSourceSeeking::NonDelegatingQueryInterface( riid, ppv );
    //}
    return CSourceStream::NonDelegatingQueryInterface(riid, ppv);
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::OnThreadStartPlay()
{
//    DeliverNewSegment(m_rtStart, m_rtStop, m_dRateSeeking);
    return CSourceStream::OnThreadStartPlay();
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::GetCurrentPosition(LONGLONG *pCurrent)
{
    {   // Scope for critical section lock.
        CAutoLock cAutoLock(&m_cSharedState);
		if(pCurrent) 
		{
			*pCurrent = /*m_rtStart + */m_rtSampleTime;
		}
	}
    return S_OK;;
}
//------------------------------------------------------------------------------
