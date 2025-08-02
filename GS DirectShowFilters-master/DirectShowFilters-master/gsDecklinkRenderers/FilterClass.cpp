//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <Dvdmedia.h>
#define _USE_MATH_DEFINES
#include <math.h>

#include "Logger.h"

//  logging support
extern CLogger g_Logger;
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}

extern WCHAR g_wszName[];
//	global IDeckLinkOutput object. Must be single object of this type at the fraction of time
CGlobalDecklinkOutput	g_pDecklinkOutput;
//	give Decklink some time to process data
int	g_SheduleDelay = 0;

#define DECKLINK_NATIVE_CLOCK_FREQ 1024
//#define SIMULATE_HD

//------------------------------------------------------------------------------
//  CGlobalDecklinkOutput class
//------------------------------------------------------------------------------
CGlobalDecklinkOutput::CGlobalDecklinkOutput() 
{ 
	m_IsVideoEnabled	= false; 
	m_Running			= false;
}
//------------------------------------------------------------------------------
IDeckLinkOutput* CGlobalDecklinkOutput::operator= (IDeckLinkOutput *pArg)
{
	return CComQIPtr::operator=(pArg);
}
//------------------------------------------------------------------------------
HRESULT CGlobalDecklinkOutput::DisableVideoOutput() 
{ 
	CAutoLock Lock(&m_StateLock); 
	HRESULT hr = S_OK;
	if (m_IsVideoEnabled)
	{
		hr = p->DisableVideoOutput(); 
		m_IsVideoEnabled = !SUCCEEDED(hr);
	}
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CGlobalDecklinkOutput::EnableVideoOutput(BMDDisplayMode displayMode, BMDVideoOutputFlags flags) 
{ 
	CAutoLock Lock(&m_StateLock); 
	HRESULT hr = S_OK;
	if (!m_IsVideoEnabled)
	{
		hr = p->EnableVideoOutput(displayMode, flags); 
		m_IsVideoEnabled = SUCCEEDED(hr);
	}
	return hr;
}
//------------------------------------------------------------------------------
bool CGlobalDecklinkOutput::IsVideoEnabled() 
{ 
	CAutoLock Lock(&m_StateLock);  
	return m_IsVideoEnabled; 
}
//------------------------------------------------------------------------------
HRESULT CGlobalDecklinkOutput::StopScheduledPlayback(BMDTimeValue stopPlaybackAtTime,
        /* [out] */ BMDTimeValue *actualStopTime,
        BMDTimeScale timeScale) 
{ 
	CAutoLock Lock(&m_StateLock); 
	HRESULT hr = S_OK;
	if (m_Running)
	{
		hr = p->StopScheduledPlayback(stopPlaybackAtTime, actualStopTime, timeScale); 
		m_Running = !SUCCEEDED(hr); 
	}
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CGlobalDecklinkOutput::StartScheduledPlayback(BMDTimeValue playbackStartTime,
        BMDTimeScale timeScale,
        double playbackSpeed) 
{ 
	CAutoLock Lock(&m_StateLock); 
	HRESULT hr = S_OK;
	if (!m_Running)
	{
		hr = p->StartScheduledPlayback(playbackStartTime, timeScale, playbackSpeed); 
		m_Running = SUCCEEDED(hr); 
	}
	return hr;
}
//------------------------------------------------------------------------------
bool CGlobalDecklinkOutput::IsRunning() 
{ 
	CAutoLock Lock(&m_StateLock);  
	return m_Running; 
}
//------------------------------------------------------------------------------
//	CgsBufferedRendererInputPin class
//------------------------------------------------------------------------------
CgsBufferedRendererInputPin::CgsBufferedRendererInputPin(CBaseRenderer *pRenderer,
														HRESULT *phr, LPCWSTR Name)
: CRendererInputPin(pRenderer, phr, Name),
m_hThread(0),
m_pWorkingSample(0),
m_evTerminate(TRUE),
m_evStartDeliver(TRUE),
m_evReadyToDeliver(TRUE)
{
	//	Creating delivery thread
    DWORD dwThreadId;
    m_hThread = CreateThread(NULL,
                             0,
                             InitialThreadProc,
                             (LPVOID)this,
                             0,
                             &dwThreadId);
    if (m_hThread == NULL) 
	{
        DWORD dwError = GetLastError();
        *phr = AmHresultFromWin32(dwError);
        return;
    }
}
//------------------------------------------------------------------------------
CgsBufferedRendererInputPin::~CgsBufferedRendererInputPin()
{
	if (m_hThread)
	{
		//	destroy delivery thread
		m_evTerminate.Set();
		WaitForSingleObject(m_hThread, INFINITE);
		CloseHandle(m_hThread);
		m_hThread = NULL;
	}
}
//------------------------------------------------------------------------------
//  Call the real thread proc as a member function
DWORD WINAPI CgsBufferedRendererInputPin::InitialThreadProc(LPVOID pv)
{
    HRESULT hrCoInit = CoInitializeEx(0, COINIT_DISABLE_OLE1DDE);
    
    DWORD dwReturn = ((CgsBufferedRendererInputPin *)pv)->ThreadProc();

    if (hrCoInit == S_OK) 
	{
        CoUninitialize();
    }
    return dwReturn;
}
//------------------------------------------------------------------------------
DWORD CgsBufferedRendererInputPin::ThreadProc()
{
	HANDLE ahWaitEvents[] = {(HANDLE)m_evTerminate, (HANDLE)m_evStartDeliver};
	DWORD dwNumWaitEvents = sizeof(ahWaitEvents) / sizeof(HANDLE);
	DWORD dwRet;

	while(true)
	{
		//	we are ready to deliver next sample
		m_evReadyToDeliver.Set();
		//	wait for signal
		dwRet = WaitForMultipleObjects(dwNumWaitEvents, ahWaitEvents, FALSE, INFINITE);  
		switch(dwRet)
		{
			//	we have to terminate
			case WAIT_OBJECT_0:		
				return S_OK;

			//	there is sample for delivery
			case WAIT_OBJECT_0 + 1: 
				m_evStartDeliver.Reset();
				if (m_pWorkingSample)
				{
					CRendererInputPin::Receive(m_pWorkingSample);
					m_pWorkingSample->Release();	//	it has outstanding reference
					m_pWorkingSample = NULL;
				}
				break;
		}
	}

	return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsBufferedRendererInputPin::Receive(IMediaSample *pMediaSample)
{
	CheckPointer(pMediaSample, E_POINTER);
    ValidateReadPtr(pMediaSample, sizeof(IMediaSample));
    ASSERT(pMediaSample);

	//  Check filter state
    HRESULT hr = CheckStreaming();
    if (S_OK != hr) 
	{
        return hr;
    }

	if (!m_hThread)
	{
		return CRendererInputPin::Receive(pMediaSample);
	}
	HANDLE ahWaitEvents[] = {(HANDLE)m_evTerminate, (HANDLE)m_evReadyToDeliver};
	DWORD dwNumWaitEvents = sizeof(ahWaitEvents)/sizeof(HANDLE);
	DWORD dwRet = WaitForMultipleObjects(dwNumWaitEvents, ahWaitEvents, FALSE, INFINITE);
	if (dwRet != WAIT_OBJECT_0 + 1)	//	m_evReadyToDeliver
	{
		return CRendererInputPin::Receive(pMediaSample);
	}
	//	m_evReadyToDeliver event

	//  Check filter state again
    hr = CheckStreaming();
    if (S_OK != hr) 
	{
        return hr;
    }
	m_evReadyToDeliver.Reset();
	// give sample to delivery thread
	m_pWorkingSample = pMediaSample;
	//	Increment the reference count to keep sample alive
	m_pWorkingSample->AddRef();
	//	send signal to delivery thread
	m_evStartDeliver.Set();

	return S_OK;
}
//------------------------------------------------------------------------------
//	Here we will ask allocator to use more then 1 buffer
STDMETHODIMP CgsBufferedRendererInputPin::NotifyAllocator(IMemAllocator * pAllocator, BOOL bReadOnly)
{
	HRESULT hrB = CRendererInputPin::NotifyAllocator(pAllocator, bReadOnly);
	HRESULT hr;
	//	Now we will correct buffers count
	if (pAllocator)
	{
		ALLOCATOR_PROPERTIES Props, Actual;
		hr = pAllocator->GetProperties(&Props);
		if (SUCCEEDED(hr))
		{
			Props.cBuffers = max(Props.cBuffers, 2);	
		}
		hr = pAllocator->SetProperties(&Props, &Actual);
	}
	return hrB;
}
//------------------------------------------------------------------------------
//	CgsDecklinkVideoRenderer class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsDecklinkVideoRenderer::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsDecklinkVideoRenderer *pFilter = new CgsDecklinkVideoRenderer((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return (CUnknown *)(CBaseRenderer*)pFilter;
}
//------------------------------------------------------------------------------
CgsDecklinkVideoRenderer::CgsDecklinkVideoRenderer(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CBaseRenderer(CLSID_gsDecklinkVideoRenderer, Name, pUnk, phr),
CBaseReferenceClock(Name, pUnk, phr)
{
	m_bRepaintStatus = FALSE;

	HRESULT hr;

	m_pDecklinkOutput = g_pDecklinkOutput;
	if (!m_pDecklinkOutput)
	{
		// Initialize the DeckLink API
		CComQIPtr<IDeckLinkIterator> pDeckLinkIterator;
		CComQIPtr<IDeckLink>		pDecklink;
		hr = CoCreateInstance(CLSID_CDeckLinkIterator, NULL, CLSCTX_ALL, IID_IDeckLinkIterator, (void**)&pDeckLinkIterator);
		if (FAILED(hr))
		{
			*phr = hr;
			return;
		}
		hr = pDeckLinkIterator->Next(&pDecklink);
		if (FAILED(hr))
		{
			*phr = hr;
			return;
		}
		m_pDecklinkOutput = pDecklink;
		g_pDecklinkOutput = m_pDecklinkOutput;
	}
	if (!m_pDecklinkOutput)
	{
		*phr = E_FAIL;
		return;
	}
	//	get display modes
	CComQIPtr<IDeckLinkDisplayModeIterator>	pDisplayModeIterator;
	CComQIPtr<IDeckLinkDisplayMode>			pDeckLinkDisplayMode;

	hr = m_pDecklinkOutput->GetDisplayModeIterator(&pDisplayModeIterator);
	if (FAILED(hr))
	{
		*phr = hr;
		return;
	}
	while (pDisplayModeIterator->Next(&pDeckLinkDisplayMode) == S_OK)
	{
		CDisplayMode Mode;
		Mode.Mode	= pDeckLinkDisplayMode->GetDisplayMode();
		Mode.Width	= pDeckLinkDisplayMode->GetWidth();
		Mode.Height	= pDeckLinkDisplayMode->GetHeight();
		Mode.FieldsOrder = pDeckLinkDisplayMode->GetFieldDominance();
		BMDTimeValue FrameDuration;
		BMDTimeScale TimeScale;
		hr = pDeckLinkDisplayMode->GetFrameRate(&FrameDuration, &TimeScale);
		if (SUCCEEDED(hr))
		{
			Mode.FrameDuration = FrameDuration * NANO / TimeScale;
			CDisplayMode *pNewMode = new CDisplayMode;
			*pNewMode = Mode;
			m_Modes.Add(pNewMode);
		}

		pDeckLinkDisplayMode.Release();
	}
	pDisplayModeIterator.Release();

}
//------------------------------------------------------------------------------
CgsDecklinkVideoRenderer::~CgsDecklinkVideoRenderer()
{
}
//------------------------------------------------------------------------------
//	overridden to implement own pin class
CBasePin *CgsDecklinkVideoRenderer::GetPin(int n)
{
    CAutoLock cObjectCreationLock(&m_ObjectCreationLock);

    // Should only ever be called with zero
    ASSERT(n == 0);

    if (n != 0) {
        return NULL;
    }

    // Create the input pin if not already done so

    if (m_pInputPin == NULL) {

        // hr must be initialized to NOERROR because
        // CRendererInputPin's constructor only changes
        // hr's value if an error occurs.
        HRESULT hr = NOERROR;

        m_pInputPin = new CgsBufferedRendererInputPin(this, &hr, L"In");
        if (NULL == m_pInputPin) {
            return NULL;
        }

        if (FAILED(hr)) {
            delete m_pInputPin;
            m_pInputPin = NULL;
            return NULL;
        }
    }
    return m_pInputPin;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkVideoRenderer::FindModeForMediaType(const CMediaType *pMt, CDisplayMode **ppMode, 
													   CInputVideoFormat *pInputFormat, bool *pNeedOrderReverse)
{
	CheckPointer(pMt, E_INVALIDARG);
	CheckPointer(ppMode, E_INVALIDARG);

	*ppMode = NULL;
	DWORD InterlaceFlags = 0;
	CInputVideoFormat TempFormat;

	if (pMt->majortype == MEDIATYPE_Video
		&& pMt->subtype == MEDIASUBTYPE_RGB32
		&& (pMt->formattype == FORMAT_VideoInfo || pMt->formattype == FORMAT_VideoInfo2) 
		)
	{
		int i;
		CDisplayMode TempMode;
		BITMAPINFOHEADER *pBmInfo = NULL;
		if (pMt->formattype == FORMAT_VideoInfo)
		{
			VIDEOINFOHEADER *pVih = reinterpret_cast<VIDEOINFOHEADER *>(pMt->pbFormat);
			pBmInfo = (BITMAPINFOHEADER *) &(pVih->bmiHeader);
			TempMode.FrameDuration = pVih->AvgTimePerFrame;
			TempFormat.HasInterlaceInfo	= false;
		}
		else if (pMt->formattype == FORMAT_VideoInfo2)
		{
			VIDEOINFOHEADER2 *pVih = reinterpret_cast<VIDEOINFOHEADER2 *>(pMt->pbFormat);
			pBmInfo = (BITMAPINFOHEADER *) &(pVih->bmiHeader);
			TempMode.FrameDuration = pVih->AvgTimePerFrame;
			InterlaceFlags = pVih->dwInterlaceFlags;
			TempFormat.HasInterlaceInfo	= true;
		}
		else
		{
			return E_FAIL;
		}
		TempMode.Width = pBmInfo->biWidth;
		TempMode.Height = abs(pBmInfo->biHeight);

		//	fill input format info
		TempFormat.IsBottomUp = pBmInfo->biHeight > 0;	
		TempFormat.RealHeight = TempMode.Height;
		TempFormat.InterlaceFlags = InterlaceFlags;
		TempFormat.FieldsOrder = bmdProgressiveFrame;
		//	if interlaced
		if (TempFormat.InterlaceFlags & AMINTERLACE_IsInterlaced)
		{
			if (TempFormat.InterlaceFlags & AMINTERLACE_Field1First)
			{
				//	Top Field First
				TempFormat.FieldsOrder = bmdUpperFieldFirst;
			}
			else
			{
				//	Bottom Field First
				TempFormat.FieldsOrder = bmdLowerFieldFirst;
			}
		}

		//	try to find correspondent modes
		CDisplayMode *pProgressiveMode = NULL;
		CDisplayMode *pInterlacedMode = NULL;
		for (i = 0; i < m_Modes.Count(); i++)
		{
			if ((TempMode.Width == m_Modes[i]->Width)
				&& (m_Modes[i]->Height - TempMode.Height >= 0)							// height of  connection is less or equal to mode
				&& (_abs64(TempMode.FrameDuration - m_Modes[i]->FrameDuration) <= 1)	// allow difference in 1 for NTSC rounding errors
				)
			{
				*ppMode	= m_Modes[i];
				if (m_Modes[i]->FieldsOrder == bmdLowerFieldFirst || m_Modes[i]->FieldsOrder == bmdUpperFieldFirst)
				{
					// Interlaced mode
					pInterlacedMode = m_Modes[i];
				}
				else
				{
					pProgressiveMode = m_Modes[i];
				}
			}
		}
		if (!*ppMode)
		{
			return E_FAIL;
		}
		if (pProgressiveMode && pInterlacedMode)
		{
			//	found both modes. let's select best suited

			//	set to progressive
			*ppMode = pProgressiveMode;
			if (TempFormat.FieldsOrder == bmdLowerFieldFirst || TempFormat.FieldsOrder == bmdUpperFieldFirst)
			{
				*ppMode = pInterlacedMode;	
			}
		}
		if (pNeedOrderReverse)
		{
			*pNeedOrderReverse = false;
			if (((*ppMode)->FieldsOrder == bmdLowerFieldFirst || (*ppMode)->FieldsOrder == bmdUpperFieldFirst) // if output interlaced
				&& (TempFormat.FieldsOrder == bmdLowerFieldFirst || TempFormat.FieldsOrder == bmdUpperFieldFirst))	// and input interlaced
			{
				*pNeedOrderReverse = (*ppMode)->FieldsOrder != TempFormat.FieldsOrder;
			}
		}
		if (pInputFormat)
		{
			pInputFormat->FieldsOrder		= TempFormat.FieldsOrder;
			pInputFormat->HasInterlaceInfo	= TempFormat.HasInterlaceInfo;
			pInputFormat->InterlaceFlags	= TempFormat.InterlaceFlags;
			pInputFormat->IsBottomUp		= TempFormat.IsBottomUp;
			pInputFormat->RealHeight		= TempFormat.RealHeight;
		}

		return S_OK;
	}
	
	return E_FAIL;
}
//------------------------------------------------------------------------------

HRESULT CgsDecklinkVideoRenderer::CompleteConnect(IPin *pReceivePin)
{
	HRESULT hr;
	if (m_pDecklinkOutput)
	{

		//	save current mediatype
		AM_MEDIA_TYPE mt;
		hr = m_pInputPin->ConnectionMediaType(&mt);
		if (SUCCEEDED(hr))
		{
			m_InputFormat.MediaType = mt;
			FreeMediaType(mt);
		}
		//	and current mode
		m_pCurrentMode = NULL;
		HRESULT hr = FindModeForMediaType(&m_InputFormat.MediaType, &m_pCurrentMode, &m_InputFormat, &m_IsFieldsReverseNeeded);
		if (SUCCEEDED(hr) && m_pCurrentMode)
		{
			//	disable current video output in a case somebody enabled it before
			if (g_pDecklinkOutput.IsVideoEnabled())
			{
				g_pDecklinkOutput.DisableVideoOutput();
			}
			//	enable video output
			hr = g_pDecklinkOutput.EnableVideoOutput(m_pCurrentMode->Mode, bmdVideoOutputFlagDefault);
			m_VideoFrame.Release();
			hr = m_pDecklinkOutput->CreateVideoFrame(m_pCurrentMode->Width, m_InputFormat.RealHeight,
				m_pCurrentMode->Width * 4, bmdFormat8BitBGRA, m_InputFormat.IsBottomUp ? bmdFrameFlagFlipVertical : bmdFrameFlagDefault, &m_VideoFrame); 
			LOG((TEXT("Video out enabled. Mode: 0x%X, m_IsFieldsReverseNeeded:%d, mode width:%d, mode height:%d, framedur:%d, output fields order:0x%X"), 
				m_pCurrentMode->Mode, m_IsFieldsReverseNeeded, m_pCurrentMode->Width, m_pCurrentMode->Height, int(m_pCurrentMode->FrameDuration), int(m_pCurrentMode->FieldsOrder)));
			LOG((TEXT("Video input params. IsBottomUp:%d, real height:%d, input fields order:0x%X, has interlace info:%d, interlace flags:0x%X"), 
				int(m_InputFormat.IsBottomUp), int(m_InputFormat.RealHeight), int(m_InputFormat.FieldsOrder), int(m_InputFormat.HasInterlaceInfo), int(m_InputFormat.InterlaceFlags)));
		}
	}

	return CBaseRenderer::CompleteConnect(pReceivePin);

}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkVideoRenderer::BreakConnect(void)
{
	if (m_pDecklinkOutput)
	{
		//	disable output
		g_pDecklinkOutput.DisableVideoOutput();
		m_VideoFrame.Release();
	}

	return CBaseRenderer::BreakConnect();
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkVideoRenderer::OnStartStreaming(void)
{
	HRESULT hr;

	if (m_pDecklinkOutput)
	{
		//	if we start with nonzero stream time, then use this value for Decklink too
		REFERENCE_TIME rtDecklinkStart = 0;
		if (m_pClock)
		{
			hr = m_pClock->GetTime(&rtDecklinkStart);
			if (SUCCEEDED(hr))
			{
				rtDecklinkStart -= m_tStart;
			}
		}
/*		if (rtDecklinkStart < 0)
		{
			rtDecklinkStart = 0;
		}*/
		//	add our own delay
		rtDecklinkStart -= g_SheduleDelay * MSEC;

		hr = g_pDecklinkOutput.StartScheduledPlayback(rtDecklinkStart, NANO, 1.0);
		LOG((TEXT("Video renderer active. Start time:%d"), int(rtDecklinkStart / MSEC)));					
	}
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkVideoRenderer::OnStopStreaming(void)
{
	HRESULT hr;
	if (m_pDecklinkOutput)
	{
		hr = g_pDecklinkOutput.StopScheduledPlayback(0, NULL, 0);
		LOG((TEXT("Video renderer inactive")));					
	}
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkVideoRenderer::CheckMediaType(const CMediaType *mtIn)
{
	CheckPointer(mtIn, E_POINTER);
	
	if (m_pInputPin->IsConnected())
	{
		if (*mtIn == m_InputFormat.MediaType)
		{
			return S_OK;
		}
		//	we do not allow media type changing after connection
		return VFW_E_TYPE_NOT_ACCEPTED;
	}

	CDisplayMode *pMode = NULL;
	HRESULT hr = FindModeForMediaType(mtIn, &pMode, NULL, NULL);
	if (SUCCEEDED(hr))
	{
		//	if there is corresponding Mode
		return S_OK;
	}
	return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsDecklinkVideoRenderer::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IReferenceClock)) 
	{
        return GetInterface((IReferenceClock *) this, ppv);
    } 
	return CBaseRenderer::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
void CgsDecklinkVideoRenderer::OnReceiveFirstSample(IMediaSample *pMediaSample)
{
	DoRenderSample(pMediaSample);
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkVideoRenderer::DoRenderSample(IMediaSample *pMediaSample)
{
	CheckPointer(pMediaSample, E_POINTER);
	CheckPointer(m_pDecklinkOutput, E_FAIL);

	HRESULT hr;

	REFERENCE_TIME rtTime = 0;

	//	display frame already prepared in PrepareReceive method
	if (m_pClock)
	{
		m_pClock->GetTime(&rtTime);
		rtTime -= m_tStart;
	}
	LOG((TEXT("Vid before render. Times:%d-%d, stream time:%d"), int(m_pInputPin->SampleProps()->tStart / MSEC), int(m_pInputPin->SampleProps()->tStop / MSEC), int(rtTime / MSEC)));					
	REFERENCE_TIME rtStart = m_pInputPin->SampleProps()->tStart;
	if (!m_bStreaming)
	{
		hr = m_pDecklinkOutput->DisplayVideoFrameSync(m_VideoFrame);
	}
	else
	{
		hr = m_pDecklinkOutput->ScheduleVideoFrame(m_VideoFrame, rtStart, m_pCurrentMode->FrameDuration, NANO);
	}
	#ifdef SIMULATE_HD
		Sleep(7);
	#endif

	if (m_pClock)
	{
		m_pClock->GetTime(&rtTime);
		rtTime -= m_tStart;
	}
	REFERENCE_TIME rDTime;
	double Speed;
	m_pDecklinkOutput->GetScheduledStreamTime(NANO, &rDTime, &Speed);
	LOG((TEXT("Vid rendered. Times:%d-%d, stream time:%d, DLstream time:%d, streams diff:%d"), 
		int(m_pInputPin->SampleProps()->tStart / MSEC), int(m_pInputPin->SampleProps()->tStop / MSEC), 
		int(rtTime / MSEC), int(rDTime / MSEC), int((rtTime - rDTime) / MSEC)));					

	return S_OK;
}
//------------------------------------------------------------------------------
REFERENCE_TIME CgsDecklinkVideoRenderer::GetPrivateTime(void)
{
	if (!m_pDecklinkOutput)
	{
		return 0;
	}
	REFERENCE_TIME rtTimeNative = 0;
	HRESULT hr = m_pDecklinkOutput->GetHardwareReferenceClock(DECKLINK_NATIVE_CLOCK_FREQ, &rtTimeNative, NULL, NULL);
	REFERENCE_TIME rtTime = Int64x32Div32(rtTimeNative, NANO, DECKLINK_NATIVE_CLOCK_FREQ, DECKLINK_NATIVE_CLOCK_FREQ); // (rtTimeNative * NANO  + DECKLINK_NATIVE_CLOCK_FREQ)/ DECKLINK_NATIVE_CLOCK_FREQ
	//LOG((TEXT("Vid. GetPrivateTime. Native: %I64d, return:%d"), __int64(rtTimeNative), int(rtTime / MSEC)));					
	return rtTime;
}
//------------------------------------------------------------------------------
//	Do fields order change and buffer copying before going to wait
HRESULT CgsDecklinkVideoRenderer::PrepareReceive(IMediaSample *pMediaSample)
{
	REFERENCE_TIME rtTime = 0;
	HRESULT hr;
	#ifdef SIMULATE_HD
		Sleep(28);
	#endif

	//	call parent 
	hr = CBaseRenderer::PrepareReceive(pMediaSample);
	if (FAILED(hr))
	{
		return hr;
	}
	if (m_pClock)
	{
		m_pClock->GetTime(&rtTime);
		rtTime -= m_tStart;
	}
	LOG((TEXT("Vid. PrepareReceive. After parent. Times:%d-%d, stream time:%d"), int(m_pInputPin->SampleProps()->tStart / MSEC), int(m_pInputPin->SampleProps()->tStop / MSEC), int(rtTime / MSEC)));					

	BYTE *pBuffer = NULL;
	hr = pMediaSample->GetPointer(&pBuffer);
	if (FAILED(hr)) { return S_OK; }
	long BufferSize = pMediaSample->GetActualDataLength();		
	if (!BufferSize) { return S_OK; }

	#ifdef SIMULATE_HD
		Sleep(7);
	#endif

	//	copy buffer into frame
	BYTE *pDestBufer = NULL;
	hr = m_VideoFrame->GetBytes((void **)&pDestBufer);
	if (FAILED(hr)) { return S_OK; }

	if (m_VideoFrame->GetRowBytes() * m_VideoFrame->GetHeight() < BufferSize)
	{
		return S_OK;
	}
	if (!m_IsFieldsReverseNeeded)
	{
		memcpy(pDestBufer, pBuffer, BufferSize);
	}
	else
	{
		//	drop first scanline
		int ScanlineSize = m_pCurrentMode->Width * 4; //RGB32
		int Scanlines = BufferSize / ScanlineSize;
		BYTE *pTo	= pDestBufer;
		BYTE *pFrom	= pBuffer + ScanlineSize;	
		if (m_InputFormat.IsBottomUp)
		{
			pTo		= pDestBufer + ScanlineSize;
			pFrom	= pBuffer;
			//	clear bottom scanline
			memset(pDestBufer, 0, ScanlineSize);
		}
		else
		{
			//	clear bottom scanline
			memset(pDestBufer + (Scanlines - 1) * ScanlineSize, 0, ScanlineSize);
		}
		memcpy(pTo, pFrom, (Scanlines - 1) * ScanlineSize);
	}

	if (m_pClock)
	{
		m_pClock->GetTime(&rtTime);
		rtTime -= m_tStart;
	}
	LOG((TEXT("Vid. PrepareReceive. Done. Times:%d-%d, stream time:%d"), int(m_pInputPin->SampleProps()->tStart / MSEC), int(m_pInputPin->SampleProps()->tStop / MSEC), int(rtTime / MSEC)));					
	return S_OK;
}
//------------------------------------------------------------------------------
//	S_OK - immediately
//	S_FALSE - shedule
//	error - drop
HRESULT CgsDecklinkVideoRenderer::ShouldDrawSampleNow(IMediaSample *pMediaSample,
                                        REFERENCE_TIME *ptrStart, REFERENCE_TIME *ptrEnd)
{
	if (!ptrStart || !ptrEnd ||!m_pClock)
	{
		return S_FALSE;
	}
	REFERENCE_TIME rtTime = 0;
	HRESULT hr;
	hr = m_pClock->GetTime(&rtTime);
	rtTime -= m_tStart;
	REFERENCE_TIME rtDTime;
	double Speed;
	if (SUCCEEDED(hr))
	{
		hr = m_pDecklinkOutput->GetScheduledStreamTime(NANO, &rtDTime, &Speed);
	}
	if (SUCCEEDED(hr) && m_bStreaming)
	{
		//	sample end less then even DL time
		if (*ptrEnd < rtDTime)
		{
			//	sample is late
			LOG((TEXT("Vid. ShouldDrawSampleNow. Sample is late, dropped. Sample times:%d-%d, stream time:%d, DL stream time:%d"), 
				int(*ptrStart / MSEC), int(*ptrEnd / MSEC), int(rtTime / MSEC), int(rtDTime / MSEC)));				
			return VFW_E_SAMPLE_REJECTED;
		}
		//	sample start is greater then current time, sample end is less then DL time
		if (*ptrStart <= rtTime && rtDTime <= *ptrEnd)
		{
			LOG((TEXT("Vid. ShouldDrawSampleNow. To render. Sample times:%d-%d, stream time:%d, DL stream time:%d"),
				int(*ptrStart / MSEC), int(*ptrEnd / MSEC), int(rtTime / MSEC), int(rtDTime / MSEC)));
			return S_OK;
		}
	}
	//	otherwise - shedule
	LOG((TEXT("Vid. ShouldDrawSampleNow. To sheduler. Sample times:%d-%d, stream time:%d, DL stream time:%d"),
		int(*ptrStart / MSEC), int(*ptrEnd / MSEC), int(rtTime / MSEC), int(rtDTime / MSEC)));
	return S_FALSE;

}
//------------------------------------------------------------------------------
//	CgsDecklinkAudioRenderer class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsDecklinkAudioRenderer::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsDecklinkAudioRenderer *pFilter = new CgsDecklinkAudioRenderer((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return (CUnknown *)(CBaseRenderer*)pFilter;
}
//------------------------------------------------------------------------------
CgsDecklinkAudioRenderer::CgsDecklinkAudioRenderer(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CBaseRenderer(CLSID_gsDecklinkAudioRenderer, Name, pUnk, phr),
CBaseReferenceClock(Name, pUnk, phr),
m_pAudioBuffer(NULL),
m_AudioBufferSize(0)
{
	HRESULT hr;
	m_bRepaintStatus = FALSE;


	m_pDecklinkOutput = g_pDecklinkOutput;
	if (!m_pDecklinkOutput)
	{
		// Initialize the DeckLink API
		CComQIPtr<IDeckLinkIterator> pDeckLinkIterator;
		CComQIPtr<IDeckLink>		pDecklink;
		hr = CoCreateInstance(CLSID_CDeckLinkIterator, NULL, CLSCTX_ALL, IID_IDeckLinkIterator, (void**)&pDeckLinkIterator);
		if (FAILED(hr))
		{
			*phr = hr;
			return;
		}
		hr = pDeckLinkIterator->Next(&pDecklink);
		if (FAILED(hr))
		{
			*phr = hr;
			return;
		}
		m_pDecklinkOutput = pDecklink;
		g_pDecklinkOutput = m_pDecklinkOutput;
	}
	if (!m_pDecklinkOutput)
	{
		*phr = E_FAIL;
		return;
	}
	//hr = m_pDecklinkOutput->SetAudioCallback(this);

}
//------------------------------------------------------------------------------
CgsDecklinkAudioRenderer::~CgsDecklinkAudioRenderer()
{
//	HRESULT hr;
	CoTaskMemFree(m_pAudioBuffer);
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::CompleteConnect(IPin *pReceivePin)
{
	HRESULT hr;
	hr = EnableAudio();
	return CBaseRenderer::CompleteConnect(pReceivePin);

}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::EnableAudio()
{
	HRESULT hr = S_OK;
	if (m_pDecklinkOutput)
	{
		//	save current mediatype
		AM_MEDIA_TYPE mt;
		hr = m_pInputPin->ConnectionMediaType(&mt);
		if (SUCCEEDED(hr))
		{
			m_CurrentMediaType = mt;
			FreeMediaType(mt);
			m_ChannelsCount = 0;
			WAVEFORMATEX *pWave = (WAVEFORMATEX *) m_CurrentMediaType.pbFormat;
			if (pWave)
			{
				m_ChannelsCount = pWave->nChannels;
				//	enable audio output
				int OutChannelsCount = m_ChannelsCount <= 8? (m_ChannelsCount <= 2 ? 2 : 8) : 16;
				hr = m_pDecklinkOutput->EnableAudioOutput(bmdAudioSampleRate48kHz, bmdAudioSampleType16bitInteger,
										OutChannelsCount, bmdAudioOutputStreamTimestamped);
				if (FAILED(hr))
				{
					return hr;
				}	
				LOG((TEXT("Audio enabled. Real channels:%d, Out channels:%d"), int(m_ChannelsCount), int(OutChannelsCount)));				
			}
		}
	}
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::BreakConnect(void)
{
	HRESULT hr;
	if (m_pDecklinkOutput)
	{
		//	disable output
		hr = m_pDecklinkOutput->DisableAudioOutput();
		m_ChannelsCount = 0;
	}

	return CBaseRenderer::BreakConnect();
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::OnStartStreaming(void)
{
	HRESULT hr;

	if (m_pDecklinkOutput)
	{
		if (!g_pDecklinkOutput.IsVideoEnabled())
		{
			//	looks like we are alone in the graph - without video renderer
			//  try to enable video because audio does not work alone
			g_pDecklinkOutput.EnableVideoOutput(bmdModePAL, bmdVideoOutputFlagDefault);
		}
		//	if we start with nonzero stream time, then use this value for Decklink too
		REFERENCE_TIME rtDecklinkStart = 0;
		if (m_pClock)
		{
			hr = m_pClock->GetTime(&rtDecklinkStart);
			if (SUCCEEDED(hr))
			{
				rtDecklinkStart -= m_tStart;
			}
		}
/*		if (rtDecklinkStart < 0)
		{
			rtDecklinkStart = 0;
		}*/
		//	add our own delay
		rtDecklinkStart -= g_SheduleDelay * MSEC;

		hr = g_pDecklinkOutput.StartScheduledPlayback(rtDecklinkStart, NANO, 1.0);
		LOG((TEXT("Audio renderer active. Start time:%d"), int(rtDecklinkStart / MSEC)));					
	}

	return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::OnStopStreaming(void)
{
	HRESULT hr;
	if (m_pDecklinkOutput)
	{
		hr = g_pDecklinkOutput.StopScheduledPlayback(0, NULL, 0);
		LOG((TEXT("Audio renderer inactive")));					
	}
	return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::CheckMediaType(const CMediaType *mtIn)
{
	CheckPointer(mtIn, E_POINTER);

	if (mtIn->majortype == MEDIATYPE_Audio
		&& mtIn->subtype == MEDIASUBTYPE_PCM
		&& mtIn->formattype == FORMAT_WaveFormatEx
		&& mtIn->pbFormat)
	{
		WAVEFORMATEX *pWave = (WAVEFORMATEX *) mtIn->pbFormat;
		if ((pWave->wFormatTag == WAVE_FORMAT_PCM || pWave->wFormatTag == WAVE_FORMAT_EXTENSIBLE)
			&& pWave->nSamplesPerSec == 48000
			&& pWave->wBitsPerSample == 16
			&& pWave->nChannels > 0 &&  pWave->nChannels <= 16)
		{
			return S_OK;
		}
	}
	return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsDecklinkAudioRenderer::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IReferenceClock)) 
	{
        return GetInterface((IReferenceClock *) this, ppv);
    } 
	return CBaseRenderer::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
void CgsDecklinkAudioRenderer::OnReceiveFirstSample(IMediaSample *pMediaSample)
{
	//DoRenderSample(pMediaSample);
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::DoRenderSample(IMediaSample *pMediaSample)
{
	CheckPointer(pMediaSample, E_POINTER);
	CheckPointer(m_pDecklinkOutput, E_FAIL);
	HRESULT hr;

	REFERENCE_TIME rtTime = 0;

	BYTE *pBuffer = NULL;
	hr = pMediaSample->GetPointer(&pBuffer);
	if (FAILED(hr)) { return hr; }
	long BufferSize = pMediaSample->GetActualDataLength();
	if (m_pClock)
	{
		m_pClock->GetTime(&rtTime);
		rtTime -= m_tStart;
	}
	WAVEFORMATEX *pWave = (WAVEFORMATEX *) m_CurrentMediaType.pbFormat;
	REFERENCE_TIME rtSS, rtSE;
	pMediaSample->GetTime(&rtSS, &rtSE);
	if (pWave)
	{
		unsigned long InBuffer = 0, SamplesToWrite, SamplesWritten = 0;
		SamplesToWrite = (__int64)BufferSize / (pWave->nChannels * 2); // 16 bits per sample
		hr = m_pDecklinkOutput->GetBufferedAudioSampleFrameCount(&InBuffer);
		LOG((TEXT("Aud. In buffer:%d, stream time:%d"), int(InBuffer), int(rtTime / MSEC)));				
	/*	if (SUCCEEDED(hr) && InBuffer > SamplesToWrite * 3)
		{
			//	too many buffered samples, drop current
			LOG((TEXT("Aud. Too many sheduled samples, dropped. In buffer:%d, to buffer:%d. Sample times:%d-%d, stream time:%d"), 
				int(InBuffer), int(SamplesToWrite), int(m_pInputPin->SampleProps()->tStart / MSEC), 
				int(m_pInputPin->SampleProps()->tStop / MSEC), int(rtTime / MSEC)));				
			return S_OK;
		}*/
		//	repack samples if needed (already done in PrepareReceive method)
		hr = m_RepackHr;
		REFERENCE_TIME rtStart = m_pInputPin->SampleProps()->tStart;
		if (hr == S_OK)
		{
			//	repacked
			hr = m_pDecklinkOutput->ScheduleAudioSamples(m_pAudioBuffer, SamplesToWrite, rtStart, NANO, &SamplesWritten);
		}
		else if (hr == S_FALSE)
		{
			//	repack don't needed
			hr = m_pDecklinkOutput->ScheduleAudioSamples(pBuffer, SamplesToWrite, rtStart, NANO, &SamplesWritten);
		}
		if (m_pClock)
		{
			m_pClock->GetTime(&rtTime);
			rtTime -= m_tStart;
		}
		hr = m_pDecklinkOutput->GetBufferedAudioSampleFrameCount(&InBuffer);
		REFERENCE_TIME rDTime;
		double Speed;
		m_pDecklinkOutput->GetScheduledStreamTime(NANO, &rDTime, &Speed);
		LOG((TEXT("Aud rendered. Times:%d-%d, dur:%d, samples:%d, written:%d, in buffer:%d, stream time:%d, DL stream time:%d, streams diff:%d"),
			int(m_pInputPin->SampleProps()->tStart / MSEC), 
			int(m_pInputPin->SampleProps()->tStop / MSEC), int(SamplesToWrite / 48), int(SamplesToWrite), 
			int(SamplesWritten), int(InBuffer), int(rtTime / MSEC), int(rDTime / MSEC), int((rtTime - rDTime) / MSEC) ));	
		return hr;
	}
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT STDMETHODCALLTYPE CgsDecklinkAudioRenderer::RenderAudioSamples(BOOL preroll)
{

	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsDecklinkAudioRenderer::BeginFlush(void)
{
	HRESULT hr2 = CBaseRenderer::BeginFlush();
	HRESULT hr;
	if (m_pDecklinkOutput)
	{
		hr = m_pDecklinkOutput->FlushBufferedAudioSamples();
	}
	return hr2;
}
//------------------------------------------------------------------------------
REFERENCE_TIME CgsDecklinkAudioRenderer::GetPrivateTime(void)
{
	if (!m_pDecklinkOutput)
	{
		return 0;
	}
	REFERENCE_TIME rtTimeNative = 0;
	HRESULT hr = m_pDecklinkOutput->GetHardwareReferenceClock(DECKLINK_NATIVE_CLOCK_FREQ, &rtTimeNative, NULL, NULL);
	REFERENCE_TIME rtTime = Int64x32Div32(rtTimeNative, NANO, DECKLINK_NATIVE_CLOCK_FREQ, DECKLINK_NATIVE_CLOCK_FREQ); // (rtTimeNative * NANO  + DECKLINK_NATIVE_CLOCK_FREQ)/ DECKLINK_NATIVE_CLOCK_FREQ
	//LOG((TEXT("Aud. GetPrivateTime. Native: %I64d, return:%d"), __int64(rtTimeNative), int(rtTime / MSEC)));					
	return rtTime;
}
//------------------------------------------------------------------------------
//	Decklink audio stream can be only 2,8 or 16 channels
//	To add support of all possible channel number between 0 and 16 
//	we do samples repack, adding silence streams
HRESULT CgsDecklinkAudioRenderer::RepackAudioSamples(BYTE *pInBuffer, int InBufferSize)
{
	CheckPointer(pInBuffer, E_POINTER);
	CheckPointer(InBufferSize, E_INVALIDARG);

	int OutChannelsCount = m_ChannelsCount <= 8? (m_ChannelsCount <= 2 ? 2 : 8) : 16;
	int SamplesCount = InBufferSize / (2 * m_ChannelsCount); //16 bits per sample
	if (OutChannelsCount == m_ChannelsCount)
	{
		return S_FALSE; // repack don't needed
	}
	if (!m_pAudioBuffer || m_AudioBufferSize < SamplesCount * 2 * OutChannelsCount)
	{
		// reallocate buffer
		m_pAudioBuffer = (BYTE *)CoTaskMemRealloc(m_pAudioBuffer, m_AudioBufferSize = (SamplesCount * 2 * OutChannelsCount));
		CheckPointer(m_pAudioBuffer, E_OUTOFMEMORY);
		memset(m_pAudioBuffer, 0, m_AudioBufferSize);
	}
	__int16 *pIn = (__int16 *)pInBuffer;
	__int16 *pOut = (__int16 *)m_pAudioBuffer;
	for (int i = 0; i < SamplesCount; i++)
	{
		for (int j = 0; j < m_ChannelsCount; j++)
		{
			*pOut = *pIn;	
			pOut++;
			pIn++;
		}
		pOut += OutChannelsCount - m_ChannelsCount;
	}
	return S_OK;
}
//------------------------------------------------------------------------------
//	Do repack before going to wait
HRESULT CgsDecklinkAudioRenderer::PrepareReceive(IMediaSample *pMediaSample)
{
	//	reset repack result 
	m_RepackHr = E_FAIL;
	//	call parent 
	HRESULT hr = CBaseRenderer::PrepareReceive(pMediaSample);
	if (FAILED(hr))
	{
		return hr;
	}

	// Look for format changes 
	if (m_pInputPin->SampleProps()->pMediaType)
    {
		//	media type changed!
		// reenable audio out with new channel count
		if (m_pDecklinkOutput)
		{
			//	disable output
			hr = m_pDecklinkOutput->DisableAudioOutput();
			m_ChannelsCount = 0;
		}
		//	enable audio output with new channel count
		hr = EnableAudio();
    } 

	BYTE *pBuffer = NULL;
	hr = pMediaSample->GetPointer(&pBuffer);
	if (FAILED(hr)) { return hr; }
	long BufferSize = pMediaSample->GetActualDataLength();

	WAVEFORMATEX *pWave = (WAVEFORMATEX *) m_CurrentMediaType.pbFormat;
	if (pWave)
	{
		//	repack samples if needed ans store result value
		m_RepackHr = RepackAudioSamples(pBuffer, BufferSize);
	}

	return S_OK;
}
//------------------------------------------------------------------------------
//	S_OK - immediately
//	S_FALSE - shedule
//	error - drop
HRESULT CgsDecklinkAudioRenderer::ShouldDrawSampleNow(IMediaSample *pMediaSample,
                                        REFERENCE_TIME *ptrStart, REFERENCE_TIME *ptrEnd)
{
	if (!ptrStart || !ptrEnd ||!m_pClock)
	{
		return S_FALSE;
	}
	REFERENCE_TIME rtTime = 0;
	HRESULT hr;
	hr = m_pClock->GetTime(&rtTime);
	rtTime -= m_tStart;
	REFERENCE_TIME rtDTime;
	double Speed;
	if (SUCCEEDED(hr))
	{
		hr = m_pDecklinkOutput->GetScheduledStreamTime(NANO, &rtDTime, &Speed);
	}
	if (SUCCEEDED(hr) && m_bStreaming)
	{
		//	sample end less then even DL time
		if (*ptrEnd < rtDTime)
		{
			//	sample is late
			LOG((TEXT("Aud. ShouldDrawSampleNow. Sample is late, dropped. Sample times:%d-%d, stream time:%d, DL stream time:%d"), 
				int(*ptrStart / MSEC), int(*ptrEnd / MSEC), int(rtTime / MSEC), int(rtDTime / MSEC)));				
			return VFW_E_SAMPLE_REJECTED;
		}
		//	sample start is greater then current time, sample end is less then DL time
		if (*ptrStart <= rtTime && rtDTime <= *ptrEnd)
		{
			LOG((TEXT("Aud. ShouldDrawSampleNow. To render. Sample times:%d-%d, stream time:%d, DL stream time:%d"),
				int(*ptrStart / MSEC), int(*ptrEnd / MSEC), int(rtTime / MSEC), int(rtDTime / MSEC)));
			return S_OK;
		}
	}
	//	otherwise - shedule
	LOG((TEXT("Aud. ShouldDrawSampleNow. To sheduler. Sample times:%d-%d, stream time:%d, DL stream time:%d"),
		int(*ptrStart / MSEC), int(*ptrEnd / MSEC), int(rtTime / MSEC), int(rtDTime / MSEC)));
	return S_FALSE;

}
//------------------------------------------------------------------------------
