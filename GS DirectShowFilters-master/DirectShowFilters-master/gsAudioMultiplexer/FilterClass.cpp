//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <Dvdmedia.h>
#include <intrin.h>
#include <Ks.h>
#include <Ksmedia.h>
#define _USE_MATH_DEFINES
#include <math.h>
#include <Mmreg.h>
#include <shlobj.h>
#include <strsafe.h>

extern WCHAR g_wszName[];

#define ALLOCATORS_ALIGN	32
#define MAX_TIME    MAXINT64
#define MIN_TIME    MININT64


#define MY_SAMPLE_TIMES     //use own calculated sample stop time

extern HANDLE g_hModule;

//  logging support
#define LOG(x)	if (m_pLogger->IsActive()) {m_pLogger->Log x;}
// cool macro, adds thread, func name and line number automatically, msg shuld be wrapped in ()
#define LOGD(msg) if (m_pLogger->IsActive()) { gsBSTR Str; Str.Sprintf msg; LOG((_T("[%X] %ls. %ls. Line:%d"), GetCurrentThreadId(), __FUNCTIONW__, (BSTR)Str,__LINE__)) }
#define LONGLONG2MSEC(value) (double((long double)value / 10000))


#define CHECK_HR_RETURN_VAL(hr, msg, retval) \
if (FAILED(hr)) \
{\
    LOG((_T("[%X] %ls. ")   _T(msg)   _T(", hr: 0x%X. Line:%d"), GetCurrentThreadId(), __FUNCTIONW__, hr, __LINE__)); \
    return retval; \
} 
#define CHECK_HR_RETURN(hr, msg) CHECK_HR_RETURN_VAL(hr, msg, E_FAIL)
// improve old entries
#define CHECK_HR(hr) CHECK_HR_RETURN_VAL(hr, "Failed", hr)

long volatile CgsAudioMultiplexerFilter::m_LogCounter = 0;

//------------------------------------------------------------------------------
__inline bool IsExt(WAVEFORMATEX &Wave)
{
	return (Wave.wFormatTag == WAVE_FORMAT_EXTENSIBLE && Wave.cbSize >= 22);
};
//------------------------------------------------------------------------------
__inline bool IsExt(WAVEFORMATEXTENSIBLE &WaveExt)
{
	return (WaveExt.Format.wFormatTag == WAVE_FORMAT_EXTENSIBLE && WaveExt.Format.cbSize >= 22);
};
//------------------------------------------------------------------------------
__inline bool IsIntegerSample(WAVEFORMATEX &Wave)
{
	if (IsExt(Wave))
	{
		WAVEFORMATEXTENSIBLE *pExtWave = (WAVEFORMATEXTENSIBLE*)&Wave;
		return !(pExtWave->SubFormat != MEDIASUBTYPE_PCM);
	}
	return (Wave.wFormatTag == WAVE_FORMAT_PCM);
};
//------------------------------------------------------------------------------
__inline bool IsIntegerSample(WAVEFORMATEXTENSIBLE &WaveExt)
{
	return IsIntegerSample(*((WAVEFORMATEX *)&WaveExt));
};
//------------------------------------------------------------------------------
//	CgsAudioMultiplexerInputPin class
//------------------------------------------------------------------------------
CgsAudioMultiplexerInputPin::CgsAudioMultiplexerInputPin(TCHAR *pObjectName,
                            CgsAudioMultiplexerFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName) 
: CBaseInputPin(pObjectName, pFilter, &pFilter->m_csFilter, phr, pName)
, m_cOurRef(0)
{
    m_pMultiplexerFilter = pFilter;
    m_pLogger = m_pMultiplexerFilter->m_pLogger; 
}
//------------------------------------------------------------------------------
CgsAudioMultiplexerInputPin::~CgsAudioMultiplexerInputPin()
{
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerInputPin::CheckMediaType(const CMediaType *pType)
{
    if (!m_pMultiplexerFilter)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    return m_pMultiplexerFilter->CheckInputMediaType(pType, this);
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerInputPin::SetMediaType(const CMediaType *pmt)
{
    // Set the base class media type (should always succeed)
    HRESULT hr = __super::SetMediaType(pmt);
    if (FAILED(hr)) 
    {
        return hr;
    }
    
    return m_pMultiplexerFilter->SetMediaType(PINDIR_INPUT, pmt, this);
}
//------------------------------------------------------------------------------
// Let filter class know when the input pin is connected
HRESULT CgsAudioMultiplexerInputPin::CompleteConnect(IPin *pReceivePin)
{
    HRESULT hr = __super::CompleteConnect(pReceivePin);
    if (SUCCEEDED(hr)) 
    {
        hr = m_pMultiplexerFilter->CompleteConnect(PINDIR_INPUT, pReceivePin, this);
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerInputPin::BreakConnect()
{
    //  Can't disconnect unless stopped
    ASSERT(IsStopped());
    HRESULT hr = __super::BreakConnect();
    if (SUCCEEDED(hr)) 
    {
        hr = m_pMultiplexerFilter->BreakConnect(PINDIR_INPUT, this);
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerInputPin::CheckStreaming()
{
    if (!IsConnected() || !m_pMultiplexerFilter->m_pOutput || !m_pMultiplexerFilter->m_pOutput->IsConnected())
    {
        return VFW_E_NOT_CONNECTED;
    }
    return __super::CheckStreaming();
}
//------------------------------------------------------------------------------
//
// NonDelegatingAddRef
//
// We need override this method so that we can do proper reference counting
// on our output pin. The base class CBasePin does not do any reference
// counting on the pin in RETAIL.
//
// Please refer to the comments for the NonDelegatingRelease method for more
// info on why we need to do this.
//
STDMETHODIMP_(ULONG) CgsAudioMultiplexerInputPin::NonDelegatingAddRef()
{
    CAutoLock lock_it(m_pLock);

#ifdef DEBUG
    // Update the debug only variable maintained by the base class
    m_cRef++;
    ASSERT(m_cRef > 0);
#endif

    // Now update our reference count
    m_cOurRef++;
    ASSERT(m_cOurRef > 0);
    return m_cOurRef;
} 
//------------------------------------------------------------------------------
//
// NonDelegatingRelease
//
// CTeeOutputPin overrides this class so that we can take the pin out of our
// output pins list and delete it when its reference count drops to 1 and there
// is atleast two free pins.
//
// Note that CreateNextOutputPin holds a reference count on the pin so that
// when the count drops to 1, we know that no one else has the pin.
//
// Moreover, the pin that we are about to delete must be a free pin(or else
// the reference would not have dropped to 1, and we must have atleast one
// other free pin(as the filter always wants to have one more free pin)
//
// Also, note that we maintain our own reference count m_cOurRef as the m_cRef
// variable maintained by CBasePin is debug only.
//
STDMETHODIMP_(ULONG) CgsAudioMultiplexerInputPin::NonDelegatingRelease()
{
    CAutoLock lock_it(m_pLock);

#ifdef DEBUG
    // Update the debug only variable in CBasePin
    m_cRef--;
    ASSERT(m_cRef >= 0);
#endif

    // Now update our reference count
    m_cOurRef--;
    ASSERT(m_cOurRef >= 0);

    // if the reference count on the object has gone to one, remove
    // the pin from our output pins list and physically delete it
    // provided there are atealst two free pins in the list(including
    // this one)

    // Also, when the ref count drops to 0, it really means that our
    // filter that is holding one ref count has released it so we
    // should delete the pin as well.

    if(m_cOurRef == 1)
    {
        if (m_pMultiplexerFilter)
        { 
            m_pMultiplexerFilter->DeletePinIfUnneeded(this);
            return(ULONG) m_cOurRef;
        }
    }
    else if (m_cOurRef == 0)
    {
        delete this;
        return 0;
    }

    return(ULONG) m_cOurRef;

} // NonDelegatingRelease
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerInputPin::Inactive(void)
{
    HRESULT hr;
    hr = __super::Inactive();  // call this first to Decommit the allocator
    if (FAILED(hr)) 
    {
        return hr;
    }
    // empty input samples buffer
    // get lock
    CAutoLock Lock(&m_pInputMediaSamplesList.Locker);
    // clear 
    m_pInputMediaSamplesList.clear();

    return S_OK;
}
/*//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerInputPin::Active(void)
{
    return __super::Active();
}*/
//------------------------------------------------------------------------------
// enter flushing state. Call default handler to block Receives, then
// pass to overridable method in filter
STDMETHODIMP CgsAudioMultiplexerInputPin::BeginFlush(void)
{
    CAutoLock lck(m_pLock);
    LOGD((_T("Pin: %ls"), Name()));
    //  Are we actually doing anything?
    ASSERT(m_pMultiplexerFilter->m_pOutput != NULL);
    if (!IsConnected() || !m_pMultiplexerFilter->m_pOutput->IsConnected()) 
        {
        return VFW_E_NOT_CONNECTED;
    }
    // First, make sure the Receive method will fail from now on.
    HRESULT hr = __super::BeginFlush();
    CHECK_HR_RETURN_VAL(hr, "BeginFlush return failed", hr);
    return m_pMultiplexerFilter->BeginFlush(this);
}
//------------------------------------------------------------------------------
// leave flushing state.
// Pass to overridable method in filter, then call base class
// to unblock receives (finally)
STDMETHODIMP CgsAudioMultiplexerInputPin::EndFlush(void)
{
    CAutoLock lck(m_pLock);
    CAutoLock lck2(&m_csReceive);
    LOGD((_T("Pin: %ls"), Name()));

    //  Are we actually doing anything?
    ASSERT(m_pMultiplexerFilter->m_pOutput != NULL);
    if (!IsConnected() || !m_pMultiplexerFilter->m_pOutput->IsConnected()) 
    {
        return VFW_E_NOT_CONNECTED;
    }

    HRESULT hr = m_pMultiplexerFilter->EndFlush(this);
    CHECK_HR_RETURN_VAL(hr, "EndFlush return failed", hr);
    hr = __super::EndFlush();
    return hr;
}
//------------------------------------------------------------------------------
// override to pass downstream
STDMETHODIMP CgsAudioMultiplexerInputPin::NewSegment(
                                                    REFERENCE_TIME tStart,
                                                    REFERENCE_TIME tStop,
                                                    double dRate)
{
    LOGD((_T("Pin: %ls. tStart: %.03f, tStop: %.03f, dRate: %g"), Name(), LONGLONG2MSEC(tStart), LONGLONG2MSEC(tStop), dRate));
    __super::NewSegment(tStart, tStop, dRate);
    return m_pMultiplexerFilter->NewSegment(this, tStart, tStop, dRate);
}
//------------------------------------------------------------------------------
// override to pass downstream
STDMETHODIMP CgsAudioMultiplexerInputPin::EndOfStream(void)
{
    CAutoLock lck(&m_csReceive);
    LOGD((_T("Pin: %ls"), Name()));
    //  Save the values in the pin
    HRESULT hr = __super::EndOfStream();

    // place special NULL sample to queue
    auto pNewSample = make_shared<CInputMediaSample>();
    {
        // get lock
        CAutoLock Lock(&m_pInputMediaSamplesList.Locker);
        pNewSample->llStart     = m_SampleProps.tStop; // save EOS position
        pNewSample->llStop      = pNewSample->llStart;
        pNewSample->ActualSize  = 0;
        pNewSample->pBuffer     = NULL;
        pNewSample->bIsDiscont  = true;
        // add to back
        m_pInputMediaSamplesList.push_back(std::move(pNewSample));
        if (m_pFilter)
        {
            ((CgsAudioMultiplexerFilter*)m_pFilter)->OnNewInputSampleAdded();   
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioMultiplexerInputPin::Receive(IMediaSample * pSample)
{
    HRESULT hr;
    CAutoLock lck(&m_csReceive);
    ASSERT(pSample);

    // check all is well with the base class
    hr = __super::Receive(pSample);
    if (S_OK == hr) 
    {
        // did sample type changed?
        if (m_SampleProps.dwSampleFlags & AM_SAMPLE_TYPECHANGED)
        {
            hr = SetMediaType((CMediaType *)m_SampleProps.pMediaType);
            if (FAILED(hr))
            {
                return hr;
            }
        }
        // place sample to queue
        auto pNewSample             = make_shared<CInputMediaSample>();
        pNewSample->pMediaSample    = pSample;
        pNewSample->bIsDiscont      = pSample->IsDiscontinuity() == S_OK;
        pNewSample->ActualSize      = pSample->GetActualDataLength();
        hr = pSample->GetPointer(&pNewSample->pBuffer);
        CHECK_HR_RETURN_VAL(hr, "GetPointer failed", VFW_E_BUFFER_NOTSET);
        hr = pSample->GetTime(&pNewSample->llStart, &pNewSample->llStop);
        CHECK_HR_RETURN_VAL(hr, "GetTime failed", VFW_E_SAMPLE_TIME_NOT_SET);
        //	correct stop time
        //	Some filters provide trash in stop parameter
        __int64 llMyDur = llMulDiv(pNewSample->ActualSize, NANO, m_InputWave.Format.nAvgBytesPerSec, m_InputWave.Format.nAvgBytesPerSec / 2);
        #ifdef MY_SAMPLE_TIMES
            pNewSample->llStop = pNewSample->llStart + llMyDur;
        #endif

        {
            // get lock
            CAutoLock Lock(&m_pInputMediaSamplesList.Locker);

            /* // not needed with new lavfilters 0.71.0 but keep here for a while to have under the hand
            // first check is times changed from low to high
            // and remove wrong - thanks LAVfilters
            while (m_pInputMediaSamplesList.size() 
                    && m_pInputMediaSamplesList.front() 
                    && m_pInputMediaSamplesList.front()->llStart > pNewSample->llStart)
            {
                LOGD((_T("TRACE. Pin: %ls, deleting wrong queue sample [%.03f-%0.3f]"), Name(), LONGLONG2MSEC(m_pInputMediaSamplesList.front()->llStart), LONGLONG2MSEC(m_pInputMediaSamplesList.front()->llStop)));
                m_pInputMediaSamplesList.pop_front();         
            } */

            // add to back
            LOGD((_T("Pin: %ls, mediaSample[%.03f-%0.3f] disc: %d, size: %d added to queue"), Name(), LONGLONG2MSEC(pNewSample->llStart), LONGLONG2MSEC(pNewSample->llStop), (int)pNewSample->bIsDiscont, pNewSample->ActualSize));
            m_pInputMediaSamplesList.push_back(std::move(pNewSample));
            if (m_pFilter)
            {
                 ((CgsAudioMultiplexerFilter*)m_pFilter)->OnNewInputSampleAdded();   
            }
        }
        hr = S_OK;
    }
    return hr;
}
//------------------------------------------------------------------------------
//	CgsAudioMultiplexerOutputPin class
//------------------------------------------------------------------------------
CgsAudioMultiplexerOutputPin::CgsAudioMultiplexerOutputPin(TCHAR *pObjectName,
                            CgsAudioMultiplexerFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName) 
: CBaseOutputPin(pObjectName, pFilter, &pFilter->m_csFilter, phr, pName)
, m_evInactive(TRUE)
{
    m_pMultiplexerFilter = pFilter;
    m_pLogger = m_pMultiplexerFilter->m_pLogger; 
    m_evInactive.Set();
}
//------------------------------------------------------------------------------
CgsAudioMultiplexerOutputPin::~CgsAudioMultiplexerOutputPin()
{
    m_pPosition = NULL;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioMultiplexerOutputPin::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == IID_IMediaPosition || riid == IID_IMediaSeeking) {

        // we should have an input pin by now
        if (m_pPosition == NULL) 
        {
            HRESULT hr = S_OK;
            m_pPosition = make_shared<CMultiInputPosPassThru>(L"PosThru", CBaseOutputPin::GetOwner(), &hr, (IPin *)m_pMultiplexerFilter->m_pMasterInput, m_pMultiplexerFilter);   
            if (FAILED(hr)) 
            {
                return hr;
            }
            if (!m_pPosition) 
            {
                return E_OUTOFMEMORY;
            }
        }
        return m_pPosition->NonDelegatingQueryInterface(riid, ppv);
    }
    return __super::NonDelegatingQueryInterface(riid, ppv);

}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::CheckMediaType(const CMediaType *pType)
{
    if (!m_pMultiplexerFilter)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    return m_pMultiplexerFilter->CheckOutputMediaType(pType);
}
//------------------------------------------------------------------------------
// Let filter class know when the pin is connected
HRESULT CgsAudioMultiplexerOutputPin::CompleteConnect(IPin *pReceivePin)
{
    HRESULT hr = m_pMultiplexerFilter->CompleteConnect(PINDIR_OUTPUT, pReceivePin, this);
    if (FAILED(hr)) 
    {
        return hr;
    }
    return __super::CompleteConnect(pReceivePin);
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::SetMediaType(const CMediaType *pmt)
{
    // Set the base class media type (should always succeed)
    HRESULT hr = __super::SetMediaType(pmt);
    if (FAILED(hr)) 
    {
        return hr;
    }
    
    return m_pMultiplexerFilter->SetMediaType(PINDIR_OUTPUT, pmt, this);
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::DecideBufferSize(IMemAllocator * pAlloc
                                                        , ALLOCATOR_PROPERTIES *ppropInputRequest)
{
    return m_pMultiplexerFilter->DecideOutputBufferSize(pAlloc, ppropInputRequest);
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::BreakConnect()
{
    //  Can't disconnect unless stopped
    ASSERT(IsStopped());
    m_pMultiplexerFilter->BreakConnect(PINDIR_OUTPUT, this);
    return __super::BreakConnect();
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::GetMediaType(int iPosition, CMediaType *pMediaType)
{
    return m_pMultiplexerFilter->GetOutputMediaType(iPosition, pMediaType);
}
//------------------------------------------------------------------------------
// The pin is active - start up the worker thread
HRESULT CgsAudioMultiplexerOutputPin::Active(void) 
{

    CAutoLock lock(m_pLock);

    HRESULT hr;

    if (m_pFilter->IsActive()) 
    {
	    return S_FALSE;	// succeeded, but did not allocate resources (they already exist...)
    }

    // do nothing if not connected - its ok not to connect to
    // all pins of a source filter
    if (!IsConnected()) 
    {
        return NOERROR;
    }

    hr = __super::Active();
    if (FAILED(hr)) 
    {
        return hr;
    }
    m_evInactive.Reset();

    ASSERT(!ThreadExists());

    // start the thread
    if (!Create()) 
    {
        return E_FAIL;
    }

    // Tell thread to initialize. If OnThreadCreate Fails, so does this.
    hr = WorkerInit();
    if (FAILED(hr))
    {
	    return hr;
    }

    return WorkerRun();
}
//------------------------------------------------------------------------------
// Pin is inactive - shut down the worker thread
// Waits for the worker to exit before returning.
HRESULT CgsAudioMultiplexerOutputPin::Inactive(void) 
{

    CAutoLock lock(m_pLock);

    HRESULT hr;

    // do nothing if not connected - its ok not to connect to
    // all pins of a source filter
    if (!IsConnected()) 
    {
        return NOERROR;
    }

    // !!! need to do this before trying to stop the thread, because
    // we may be stuck waiting for our own allocator!!!

    hr = __super::Inactive();  // call this first to Decommit the allocator
    if (FAILED(hr)) 
    {
	    return hr;
    }
    m_evInactive.Set();

    if (ThreadExists()) 
    {
	    hr = WorkerStop();

	    if (FAILED(hr)) 
        {
	        return hr;
	    }

	    hr = WorkerExit();
	    if (FAILED(hr)) 
        {
	        return hr;
	    }

	    Close();	// Wait for the thread to exit, then tidy up.
    }
    
    return NOERROR;
}
//------------------------------------------------------------------------------
// ThreadProc
//
// When this returns the thread exits
// Return codes > 0 indicate an error occured
DWORD CgsAudioMultiplexerOutputPin::ThreadProc(void) 
{

    HRESULT hr;  // the return code from calls
    Command com;

    do 
    {
	    com = GetRequest();
	    if (com != CMD_INIT) 
        {
            LOGD((_T("ERROR. Thread expected init command")));
	        Reply((DWORD) E_UNEXPECTED);
	    }
    } while (com != CMD_INIT);

    LOGD((_T("Worker thread initializing")));

    hr = OnThreadCreate(); // perform set up tasks
    if (FAILED(hr)) 
    {
        LOGD((_T("ERROR. OnThreadCreate failed. Aborting thread")));
        OnThreadDestroy();
	    Reply(hr);	// send failed return code from OnThreadCreate
        return 1;
    }

    // Initialisation suceeded
    Reply(NOERROR);

    Command cmd;
    do 
    {
	    cmd = GetRequest();

	    switch (cmd) 
        {

	        case CMD_EXIT:
	            Reply(NOERROR);
	            break;

	        case CMD_RUN:
	            Reply(NOERROR);
	            DoBufferProcessingLoop();
	            break;

	        case CMD_STOP:
	            Reply(NOERROR);
	            break;

	        default:
	            LOGD((_T("ERROR. Unknown command %d received!"), cmd));
	            Reply((DWORD) E_NOTIMPL);
	            break;
	    }
    } while (cmd != CMD_EXIT);

    hr = OnThreadDestroy();	// tidy up.
    if (FAILED(hr)) 
    {
        LOGD((_T("ERROR. OnThreadDestroy failed. Exiting thread")));
        return 1;
    }

    LOGD((_T("Worker thread exiting")));
    return 0;
}
//------------------------------------------------------------------------------
// DoBufferProcessingLoop
//
// Grabs a buffer and calls the users processing function.
// Overridable, so that different delivery styles can be catered for.
HRESULT CgsAudioMultiplexerOutputPin::DoBufferProcessingLoop(void) 
{

    Command com;

    OnThreadStartPlay();

    do {
	    while (!CheckRequest(&com)) 
        {
	        IMediaSample *pSample;

	        HRESULT hr = GetDeliveryBuffer(&pSample, NULL, NULL, 0);
	        if (FAILED(hr)) 
            {
                Sleep(1);
		        continue;	// go round again. Perhaps the error will go away
			                // or the allocator is decommited & we will be asked to
			                // exit soon.
	        }

	        // Virtual function user will override.
	        hr = FillBuffer(pSample);

	        if (hr == S_OK) 
            {
                //save stop pos
                REFERENCE_TIME llStart;
                m_bLastSampleStopValid = SUCCEEDED(pSample->GetTime(&llStart, &m_llLastSampleStop));

		        hr = Deliver(pSample);
                pSample->Release();

                // downstream filter returns S_FALSE if it wants us to
                // stop or an error if it's reporting an error.
                if (hr != S_OK)
                {
                    LOGD((_T(" Deliver() returned 0x%X; stopping"), hr));
                    return S_OK;
                }
	        } 
            else if (hr == S_FALSE) 
            {
                // derived class wants us to stop pushing data
		        pSample->Release();
		        DeliverEndOfStream();
		        return S_OK;
	        } 
            else 
            {
                // derived class encountered an error
                pSample->Release();
                LOGD((_T("Error 0x%X from FillBuffer"), hr));
                DeliverEndOfStream();
                m_pFilter->NotifyEvent(EC_ERRORABORT, hr, 0);
                return hr;
	        }

            // all paths release the sample
	    }

        // For all commands sent to us there must be a Reply call!

	    if (com == CMD_RUN) 
        {
	        Reply(NOERROR);
	    } 
        else if (com != CMD_STOP) 
        {
	        Reply((DWORD) E_UNEXPECTED);
	        LOGD((_T("ERROR. Unexpected command!")));
	    }
    } while (com != CMD_STOP);

    return S_FALSE;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::FillBuffer(IMediaSample *pSample)
{
    if (m_pFilter)
    {
        return ((CgsAudioMultiplexerFilter*)m_pFilter)->FillOutputSample(pSample);
    }
    return S_FALSE;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerOutputPin::OnThreadStartPlay(void) 
{
    LOGD((_T(" Output samples filling loop started")));
    // reset flags
    m_pMultiplexerFilter->m_llCurrentOutPos = MIN_TIME;
    m_pMultiplexerFilter->m_llOutEOSPos = MAX_TIME;
    m_bLastSampleStopValid = false;
    return NOERROR;
};
//------------------------------------------------------------------------------
//	CgsAudioMultiplexerFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsAudioMultiplexerFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsAudioMultiplexerFilter *pFilter = new(nothrow) CgsAudioMultiplexerFilter((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsAudioMultiplexerFilter::CgsAudioMultiplexerFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CBaseFilter(Name, pUnk, &m_csFilter, CLSID_gsAudioMultiplexerFilter)
, m_pOutput(0)
, m_bEOSDelivered(FALSE)
, m_pMasterInput(0)
, m_evInputMediaSamplesListUpdated(TRUE)
, m_evOutputFlushing(TRUE)
, m_Logger(L"")
, m_pLogger(&m_Logger)
{
    // generate log filename and set it
    {
        TCHAR szLogName[MAX_PATH]= TEXT("");
        bool bCreateLogFile = false;
        CreateLogName(szLogName, MAX_PATH, bCreateLogFile);
        if (bCreateLogFile)
        {
            m_Logger.ChangeFile(szLogName, bCreateLogFile); 
        }
    }


    LOGD((_T("Created")));
    {
        TCHAR Version[MAX_PATH] = TEXT("");
        TCHAR NameBuf[MAX_PATH];
        if (GetModuleFileName((HMODULE)g_hModule, NameBuf, MAX_PATH) != 0)
        {
            if (m_Logger.GetFileVersion(NameBuf, Version, MAX_PATH))
            {
                LOG((TEXT("File \"%s\", Version: %s"), NameBuf, Version));
            }
        }
    }
}
//------------------------------------------------------------------------------
CgsAudioMultiplexerFilter::~CgsAudioMultiplexerFilter()
{
    {
        CAutoLock Lock(&m_csInputPinsList);
        m_InputPinsList.clear();
    }
    if (m_pOutput)
    {
        delete m_pOutput;
    }
    LOGD((_T("Destroyed")));
}
//------------------------------------------------------------------------------
TCHAR *CgsAudioMultiplexerFilter::CreateLogName(TCHAR *pBuffer, int CharCount, bool &bCreateLogFile)
{
    bCreateLogFile = false;
    TCHAR Path[MAX_PATH];
    if (!SUCCEEDED(SHGetFolderPath(NULL, CSIDL_COMMON_DOCUMENTS | CSIDL_FLAG_CREATE, NULL, SHGFP_TYPE_CURRENT, Path)))
    {
        return pBuffer;
    }
    TCHAR FullName[MAX_PATH];
    if (FAILED(StringCbPrintfEx(FullName, MAX_PATH, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s\\Gemiso\\gsAudioMultiplexer\\gsAudioMultiplexer.log"),
        Path)))
    {
        return pBuffer;
    }
    // test if file exists
    if (!FileExists(FullName))
    {
        return pBuffer;
    }
    // change file name, adding PID , Counter and datetime to it.
    FullName[0] = _T('\0');
    long Counter = InterlockedIncrement(&m_LogCounter);
    SYSTEMTIME st;
    GetLocalTime(&st);
    if (FAILED(StringCbPrintfEx(FullName, MAX_PATH, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s\\Gemiso\\gsAudioMultiplexer\\gsAudioMultiplexer_%d_%02d.%02d.%04d_%02d.%02d_%d.log")
        , Path, GetCurrentProcessId()
        , st.wYear, st.wMonth, st.wDay, st.wHour, st.wMinute
        , Counter
        )))
    {
        return pBuffer;
    }

    // save in global variable
    _tcsncpy_s(pBuffer, CharCount, FullName, MAX_PATH);
    bCreateLogFile = true;
    return pBuffer;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioMultiplexerFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    return __super::NonDelegatingQueryInterface(riid, ppv);
} 
//------------------------------------------------------------------------------
int CgsAudioMultiplexerFilter::GetPinCount()
{
    CAutoLock Lock(&m_csInputPinsList);
    return (int)(m_InputPinsList.size() + 1);
}
//------------------------------------------------------------------------------
// return a non-addrefed CBasePin * for the user to addref if he holds onto it
// for longer than his pointer to us.
CBasePin *CgsAudioMultiplexerFilter::GetPin(int n)
{
    HRESULT hr = S_OK;
    CAutoLock Lock(&m_csInputPinsList);

    // create at least one input pin
    if (m_InputPinsList.size() == 0)
    {
        hr = AddInputPin();
        if (FAILED(hr))
        {
            return NULL;
        }
    }

    // create output pin
    if (!m_pOutput)
    {
        m_pOutput = new(nothrow) CgsAudioMultiplexerOutputPin(TEXT("Multiplexer output pin"),
                                            this,            // Owner filter
                                            &hr,             // Result code
                                            L"Out");   // Pin name
        if (FAILED(hr) || m_pOutput == NULL)
        {
            return NULL;
        }
        IncrementPinVersion();
    }


    int TotalPins = GetPinCount();
    if (n >= TotalPins || n < 0)
    {
        return NULL;
    }
    if (n < (int)m_InputPinsList.size())
    {
        return m_InputPinsList[n]; 
    }
    return m_pOutput;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::DecideOutputBufferSize(IMemAllocator *pAlloc
                                                    , ALLOCATOR_PROPERTIES *ppropInputRequest)
{
    CheckPointer(pAlloc, E_POINTER);
    CheckPointer(ppropInputRequest, E_POINTER);
    if (!m_pMasterInput)
    {
        return VFW_E_NOT_CONNECTED;
    }
    
    HRESULT hr = S_OK;

    //	fill manually
    ALLOCATOR_PROPERTIES InProp;
    ZeroMemory(&InProp, sizeof(InProp));

    InProp.cbBuffer = (long)llMulDiv(m_OutputTypeWave.Format.nAvgBytesPerSec, SAMPLE_LEN_MSEC, 1000, 0) + 31; // aliquot to 32 up to next
    InProp.cbBuffer -= InProp.cbBuffer % 32; // aliquot to 32 up to next
    InProp.cbBuffer = InProp.cbBuffer * 4; // make room for dynamic type changes
    InProp.cBuffers = max(OUT_QUEUE_DUR_MSEC / SAMPLE_LEN_MSEC, 4);
    InProp.cbAlign = ALLOCATORS_ALIGN;
    InProp.cbPrefix = 0;


    //	select max values
    InProp.cBuffers = max (ppropInputRequest->cBuffers, InProp.cBuffers);
    InProp.cbBuffer = max (ppropInputRequest->cbBuffer, InProp.cbBuffer);
    InProp.cbPrefix = max (ppropInputRequest->cbPrefix, InProp.cbPrefix);
    InProp.cbAlign = max (ppropInputRequest->cbAlign, InProp.cbAlign);
    
    // Set allocator properties.
    ALLOCATOR_PROPERTIES Actual;
    hr = pAlloc->SetProperties(&InProp, &Actual);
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
HRESULT CgsAudioMultiplexerFilter::CompleteConnect(PIN_DIRECTION Direction, IPin *pReceivePin, IPin *pMyPin)
{
    HRESULT hr = S_OK;
    // manage input pins
    if (Direction == PINDIR_INPUT)
    {
        CAutoLock Lock(&m_csInputPinsList);

        // Since this pin has been connected up, create another input pin
        // if there is no more unconnected input pins
        bool HaveFreeUnconnected = false;
        for (size_t i = 0; i < m_InputPinsList.size(); i++)
        {
            if (m_InputPinsList[i] && m_InputPinsList[i] == pMyPin)
            {
                continue; // this finishing connection now, skip it
            }
            if (m_InputPinsList[i] && !m_InputPinsList[i]->IsConnected())
            {
                HaveFreeUnconnected = true;
                break;	
            }
        }
        if (!HaveFreeUnconnected)
        {
            // create new input pin
            hr = AddInputPin();
            if (FAILED(hr))
            {
                return E_FAIL;
            }
        }
        UpdateMasterInput();
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::BreakConnect(PIN_DIRECTION Direction, IPin *pMyPin)
{
    if (Direction == PINDIR_INPUT)
    {
        UpdateMasterInput(pMyPin);
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::AddInputPin()
{
    // create new input pin
    HRESULT hr = S_OK;
    gsBSTR Str;
    Str.Sprintf(L"In%d", m_InputPinsList.size());
    CgsAudioMultiplexerInputPin *pPin = new(nothrow) CgsAudioMultiplexerInputPin(_T("Multiplexer input pin"),
                                                                    this,            // Owner filter
                                                                    &hr,             // Result code
                                                                    Str);
    if (pPin == NULL) 
    {
        return E_FAIL;
    }
    m_InputPinsList.push_back(CComPtr<CgsAudioMultiplexerInputPin>(pPin));
    IncrementPinVersion();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::DeletePinIfUnneeded(CgsAudioMultiplexerInputPin *pMyPin)
{
    if (!pMyPin)
    {
        return S_OK;
    }

    // manage input pins
    // delete pin if it is: last, unconnected and there is another unconnected below it

    if (pMyPin->IsConnected())
    {
        return S_OK; //connected
    }
    int IndexOfMyPin = -1;

    CAutoLock Lock(&m_csInputPinsList);

    for (int i = 0; i < (int)m_InputPinsList.size(); i++)
    {
        if (m_InputPinsList[i] == pMyPin)
        {
            IndexOfMyPin = i;
            break;
        }
    }
    if (IndexOfMyPin == -1 || IndexOfMyPin != m_InputPinsList.size() - 1)
    {
        return S_OK; // not last
    }

    bool bHaveUnconnected = false;
    for (int i = 0; i < IndexOfMyPin; i++)
    {
        if (m_InputPinsList[i] && !(m_InputPinsList[i]->IsConnected()))
        {
            bHaveUnconnected = true;
            break;		
        }
    }
    if (bHaveUnconnected)
    {
        m_InputPinsList.erase(m_InputPinsList.begin() + IndexOfMyPin);
        IncrementPinVersion();
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::CheckInputMediaType(const CMediaType *mtIn, CgsAudioMultiplexerInputPin *pMyPin)
{
    bool LooksOK = false;
    if (mtIn->majortype == MEDIATYPE_Audio)
    {
        if (mtIn->subtype == MEDIASUBTYPE_PCM || mtIn->subtype == MEDIASUBTYPE_IEEE_FLOAT)
        {
            if (mtIn->cbFormat && mtIn->pbFormat &&  mtIn->formattype == FORMAT_WaveFormatEx)
            {
                WAVEFORMATEX *pWFh = (WAVEFORMATEX *)mtIn->pbFormat;
                WAVEFORMATEXTENSIBLE *pWFEh = (WAVEFORMATEXTENSIBLE *)mtIn->pbFormat;
                if (pWFh->wFormatTag == WAVE_FORMAT_PCM
                        || (pWFh->wFormatTag == WAVE_FORMAT_EXTENSIBLE && pWFEh->SubFormat == MEDIASUBTYPE_PCM))
                {
                    //PCM
                    if (pWFh->wBitsPerSample == 16
                        || pWFh->wBitsPerSample == 8
                        || pWFh->wBitsPerSample == 24 
                        || pWFh->wBitsPerSample == 32
                        )
                    {
                        LooksOK = true;
                    }
                }
                else if (pWFh->wFormatTag == WAVE_FORMAT_IEEE_FLOAT
                        || (pWFh->wFormatTag == WAVE_FORMAT_EXTENSIBLE && pWFEh->SubFormat == MEDIASUBTYPE_IEEE_FLOAT))
                {
                    // float
                    if (pWFh->wBitsPerSample == 32)
                    {
                        LooksOK = true;
                    }
                }
                //==========
                if (LooksOK)
                {
                    // if we have master input? Then compare to it
                    if (!m_pMasterInput || (pWFh->nSamplesPerSec == m_MasterInputWave.Format.nSamplesPerSec 
                                            && pWFh->wBitsPerSample == m_MasterInputWave.Format.wBitsPerSample
                                            && IsIntegerSample(*pWFh) == IsIntegerSample(m_MasterInputWave))
                        )
                    {
                        return S_OK;
                    }
                }
            }
        }

    }

    return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::CheckOutputMediaType(const CMediaType *pOutType)
{
    CheckPointer(pOutType, E_POINTER);

    // try to find output type in our list
    if (*pOutType != m_OutMediaTypeBase
        && *pOutType != m_OutMediaTypeExt)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::SetMediaType(PIN_DIRECTION Direction, const CMediaType *pmt, IPin *pPin)
{
    if (m_State != State_Stopped && Direction == PINDIR_INPUT)
    {
        // dynamic type changing!
        HRESULT hr = TypeChanged(0);
        if (hr == S_OK)
        {
        }
        return hr;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::GetOutputMediaType(int iPosition, CMediaType *pMediaType)
{
    // Is the input pin connected
    if (!m_pMasterInput) 
    {
        return VFW_E_NOT_CONNECTED;
    }

    if (iPosition < 0)
    {
        return E_INVALIDARG;
    }
    CheckPointer(pMediaType, E_POINTER);

    if (iPosition > 1)
    {
        return VFW_S_NO_MORE_ITEMS;
    }

    *pMediaType = iPosition == 0 ? m_OutMediaTypeExt : m_OutMediaTypeBase;

    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioMultiplexerFilter::Pause()
{
    CAutoLock cObjectLock(m_pLock);
    HRESULT hr = S_OK;
    
    if (m_State == State_Paused) 
    {
        // (This space left deliberately blank)
    }

    // If we have no input pin or it isn't yet connected then when we are
    // asked to pause we deliver an end of stream to the downstream filter.
    // This makes sure that it doesn't sit there forever waiting for
    // samples which we cannot ever deliver without an input connection.
    else if (m_pMasterInput == NULL || m_pMasterInput->IsConnected() == FALSE) 
    {
        if (m_pOutput && m_bEOSDelivered == FALSE) 
        {
            m_pOutput->DeliverEndOfStream();
            m_bEOSDelivered = TRUE;
        }
        m_State = State_Paused;
    }
    // We may have an input connection but no output connection
    // However, if we have an input pin we do have an output pin
    else if (m_pOutput->IsConnected() == FALSE) 
    {
        m_State = State_Paused;
    }	
    else 
    {
        if (m_State == State_Stopped) 
        {
            // allow a class derived from this filter
            // to know about starting and stopping streaming
            //CAutoLock lck2(&m_csReceive);
            hr = StartStreaming();
        }
        if (SUCCEEDED(hr)) 
        {
            hr = __super::Pause();
        }
    }
    
    return hr;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioMultiplexerFilter::Stop()
{
    CAutoLock cObjectLock(m_pLock);
    if (m_State == State_Stopped) 
    {
        return NOERROR;
    }
    // Succeed the Stop if we are not completely connected
    ASSERT(m_pMasterInput == NULL || m_pOutput != NULL);
    if (m_pMasterInput == NULL || m_pMasterInput->IsConnected() == FALSE 
        || m_pOutput == NULL || m_pOutput->IsConnected() == FALSE) 
    {
        m_State = State_Stopped;
        m_bEOSDelivered = FALSE;
        return NOERROR;
    }

    ASSERT(m_pMasterInput);
    ASSERT(m_pOutput);

    // decommit the input pins before locking or we can deadlock
    for (size_t i = 0; i < m_InputPinsList.size(); i++)
    {
        if(m_InputPinsList[i] && m_InputPinsList[i]->IsConnected())
        {
            m_InputPinsList[i]->Inactive();
        }
    }
    // synchronize with Receive calls
    //CAutoLock lck2(&m_csReceive);
    m_pOutput->Inactive();

    // allow a class derived from CTransformFilter
    // to know about starting and stopping streaming

    HRESULT hr = StopStreaming();
    if (SUCCEEDED(hr)) 
    {
        // complete the state transition
        m_State = State_Stopped;
        m_bEOSDelivered = FALSE;
    }
    return hr;
}
//------------------------------------------------------------------------------
// enter flush state. Receives already blocked
// must override this if you have queued data or a worker thread
//
HRESULT CgsAudioMultiplexerFilter::BeginFlush(CgsAudioMultiplexerInputPin *pInPin)
{
    CheckPointer(pInPin, E_POINTER);

    HRESULT hr = NOERROR;
    LOGD((_T("Start, pin: %ls"), pInPin->Name()));

    m_BeginFlushCount++;
    // only at first BeginFlush
    if (m_BeginFlushCount == 1)
    {
        // Force downstream filters to release samples. If our Receive method
        // is blocked in GetBuffer or Deliver, this will unblock it.
        if (m_pOutput)
        {
            hr = m_pOutput->DeliverBeginFlush();
            LOGD((_T("Master pin %ls, BeginFlush delivered downstream"), pInPin->Name()));
        }
        // inform worker
        m_evOutputFlushing.Set();
        // and stop it
        if (m_pOutput)
        {
            m_pOutput->WorkerStop();
        }
    }

    // Unblock our Receive method if it is waiting on an event.
    
    // At this point, the Receive method can't be blocked. Make sure 
    // it finishes, by taking the streaming lock.
    {
        CAutoLock Lock(&pInPin->m_csReceive);
        // free input buffers

        // get lock
        CAutoLock Lock2(&pInPin->m_pInputMediaSamplesList.Locker);
        pInPin->m_pInputMediaSamplesList.clear();
        LOGD((_T("Input queue cleared, pin: %ls"), pInPin->Name()));
    }
    
    LOGD((_T("Done, pin: %ls. hr: 0x%X"), pInPin->Name(), hr));
    return hr;

}
//------------------------------------------------------------------------------
// leave flush state. must override this if you have queued data
// or a worker thread
HRESULT CgsAudioMultiplexerFilter::EndFlush(CgsAudioMultiplexerInputPin *pInPin)
{
    CheckPointer(pInPin, E_INVALIDARG);
    HRESULT hr;
    LOGD((_T("Start, pin: %ls"), pInPin->Name()));

    m_EndFlushCount++;
    // if not last EndFlush
    if (m_EndFlushCount < m_ConnectedInPinsCount)
    {
        LOGD((_T("Done for slave pin: %ls"), pInPin->Name()));
        return S_OK;
    }
    // this is last EndFlush in series

    // reset counters for next 
    m_EndFlushCount = 0;
    m_BeginFlushCount = 0;

    m_bEOSDelivered = false;

    // call EndFlush on downstream pins
    if (m_pOutput)
    {
        hr = m_pOutput->DeliverEndFlush();
    }

    // run worker again
    m_evOutputFlushing.Reset();
    if (m_pOutput)
    {
        m_pOutput->WorkerRun();
    }
    LOGD((_T("Done for master pin: %ls, delivered downstream. hr: 0x%X"), pInPin->Name(), hr));
    return hr;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioMultiplexerFilter::NewSegment(CgsAudioMultiplexerInputPin *pInPin,
                                REFERENCE_TIME tStart,
                                REFERENCE_TIME tStop,
                                double dRate)
{
    CheckPointer(pInPin, E_INVALIDARG);
    // only pass notifications from master input
    if (pInPin != m_pMasterInput)  
    {
        return S_OK;
    }

    HRESULT hr = S_OK;
    if (m_pOutput != NULL) 
    {
        hr = m_pOutput->DeliverNewSegment(tStart, tStop, dRate);
        LOGD((_T("NewSegment delivered downstream. hr: 0x%X, tStart: %.03f, tStop: %.03f, dRate: %g"), hr, LONGLONG2MSEC(tStart), LONGLONG2MSEC(tStop), dRate));
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::StartStreaming()
{
    LOGD((_T("Begin")));

    // not all input pins are connected
    m_ConnectedInPinsCount = 0;
    for (size_t i = 0; i < m_InputPinsList.size(); i++)
    {
        if (m_InputPinsList[i] && m_InputPinsList[i]->IsConnected())
        {
            m_ConnectedInPinsCount++;
        }
    }
    m_BeginFlushCount = 0;
    m_EndFlushCount = 0;
    LOGD((_T("Done")));
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::StopStreaming()
{
    LOGD((_T("Begin")));

    LOGD((_T("Done")));
    return S_OK;
}
//------------------------------------------------------------------------------
//	updates current master input pin
//	and if changed - refresh dependent info
HRESULT CgsAudioMultiplexerFilter::UpdateMasterInput(IPin *pDisconnectingPin)
{
    HRESULT hr = S_OK;
    CgsAudioMultiplexerInputPin *pOldMaster = m_pMasterInput;
    SelectMasterInput(pDisconnectingPin);
    if (pOldMaster != m_pMasterInput)
    {
        // master changed
    }

    // create new output media type
    if (m_pMasterInput)
    {
        TypeChanged(pDisconnectingPin);
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioMultiplexerFilter::TypeChanged(IPin *pDisconnectingPin)
{
    LOGD((_T("Begin")));
    HRESULT hr = S_OK;
    // create new output media type
    if (m_pMasterInput && pDisconnectingPin != m_pMasterInput)
    {
        CMediaType Old_OutMediaTypeBase = m_OutMediaTypeBase;
        CMediaType Old_OutMediaTypeExt = m_OutMediaTypeExt;		

        hr = CreateOutputType(pDisconnectingPin);
        CHECK_HR(hr);
        hr = CreateMediaTypes(&m_OutputTypeWave, &m_OutMediaTypeBase, &m_OutMediaTypeExt);
        CHECK_HR(hr);

        if (Old_OutMediaTypeBase != m_OutMediaTypeBase || Old_OutMediaTypeExt != m_OutMediaTypeExt)
        { 
            // type is really different
            //m_OutChannelsBuffers.Clear();
            if (m_pOutput && m_pOutput->IsConnected())
            {
                //	Reconnect Output pin because our output format changed
                if (m_pOutput->CurrentMediaType() != m_OutMediaTypeBase
                    && m_pOutput->CurrentMediaType() != m_OutMediaTypeExt)
                {
                    if (m_State == State_Stopped)
                    {
                        hr = m_pGraph->Reconnect(m_pOutput);
                        LOGD((_T("Reconnected")));
                    }
                    else
                    {
                        LOGD((_T("ERROR. We does not support dynamic reconnects")));
                        return VFW_E_INVALIDMEDIATYPE;
                        /*
                        LOGD((_T("Begin dynamic reconnect")));
                        // we are running
                        //	Ask downstream filter about new type
                        CMediaType *pNewOut = &m_OutMediaTypeExt;
                        hr = m_pOutput->QueryAccept(pNewOut);
                        if (hr != S_OK)
                        {
                            pNewOut = &m_OutMediaTypeBase;
                            hr = m_pOutput->QueryAccept(pNewOut);
                        }
                        CHECK_HR(hr);
                        if (hr != S_OK)
                        {
                            return VFW_E_INVALIDMEDIATYPE;
                        }
                        //	set new media type of same kind
                        hr = m_pOutput->SetMediaType(pNewOut);
                        m_bAttachTypeToOutputSample = true;
                        LOGD((_T("Downstream filter accepted new mediatype. Next sample will be of new type")));

                        // refresh worker's internal variables
                        */
                    }
                }
            }	

        }
    }
    LOGD((_T("Done")));
    return S_OK;
}
//------------------------------------------------------------------------------
// selects first connected pin
// if already selected and it is still valid then keeps it
void CgsAudioMultiplexerFilter::SelectMasterInput(IPin *pDisconnectingPin)
{
    CAutoLock Lock(&m_csInputPinsList);
    if (pDisconnectingPin && pDisconnectingPin == m_pMasterInput)
    {
        // it wis disconnecting now, so reset master
        m_pMasterInput = NULL; 
    }
    if (m_pMasterInput)
    {
        // check if it still exists
        for (size_t i = 0; i < m_InputPinsList.size(); i++)
        {
            if(m_InputPinsList[i] && m_InputPinsList[i] == m_pMasterInput 
                && m_InputPinsList[i]->IsConnected())
            {
                // it exists and connected - nothing to do
                return;
            }
        }
    }
    //reset because old is absent or unconnected
    m_pMasterInput = NULL; 
    //select new master
    for (size_t i = 0; i < m_InputPinsList.size(); i++)
    {
        if(m_InputPinsList[i] && m_InputPinsList[i]->IsConnected())
        {
            m_pMasterInput = m_InputPinsList[i];
        }
    }
}
//------------------------------------------------------------------------------
// build output WAVEFORMAT
HRESULT	CgsAudioMultiplexerFilter::CreateOutputType(IPin *pDisconnectingPin)
{
    if (!m_pMasterInput || !m_pMasterInput->IsConnected())
    {
        return S_FALSE;
    }
    HRESULT hr;
    // get type form master input
    hr = FillWaveFromType(&m_pMasterInput->CurrentMediaType(), &m_MasterInputWave);
    CHECK_HR(hr);
    m_OutputTypeWave = m_MasterInputWave;

    // fill channels field
    m_OutputTypeWave.Format.nChannels = 0;
    {
        CAutoLock Lock(&m_csInputPinsList);
        for (size_t i = 0; i < m_InputPinsList.size(); i++)
        {
            if(m_InputPinsList[i] && pDisconnectingPin != m_InputPinsList[i]
                && m_InputPinsList[i]->IsConnected())
            {
                hr = FillWaveFromType(&m_InputPinsList[i]->CurrentMediaType(), &m_InputPinsList[i]->m_InputWave);
                CHECK_HR(hr);
                m_OutputTypeWave.Format.nChannels += m_InputPinsList[i]->m_InputWave.Format.nChannels;
            }
        }
    }
    m_OutputTypeWave.Format.nBlockAlign = m_OutputTypeWave.Format.nChannels * m_OutputTypeWave.Format.wBitsPerSample / 8;
    m_OutputTypeWave.Format.nAvgBytesPerSec = m_OutputTypeWave.Format.nSamplesPerSec * m_OutputTypeWave.Format.nBlockAlign;

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioMultiplexerFilter::CreateMediaTypes(WAVEFORMATEXTENSIBLE *pWaveType, 
                                                   CMediaType *pBase, CMediaType *pExtended)
{
    if (!pWaveType || (!pBase && !pExtended))
    {
        return E_INVALIDARG;
    }
    HRESULT hr;
    bool bInputIsInteger = IsIntegerSample(*pWaveType);

    if (pExtended)
    {
        WAVEFORMATEXTENSIBLE Ext	= *pWaveType;
        Ext.Format.wFormatTag		= WAVE_FORMAT_EXTENSIBLE;
        Ext.Format.cbSize			= 22;
        Ext.Samples.wValidBitsPerSample	= Ext.Format.wBitsPerSample;
        if (bInputIsInteger)
        {
            Ext.SubFormat			= MEDIASUBTYPE_PCM;
        }
        else
        {
            Ext.SubFormat			= MEDIASUBTYPE_IEEE_FLOAT;
        }
        switch (Ext.Format.nChannels)
        {
            case 1:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_MONO;
                break;
            case 2:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_STEREO;
                break;
            case 3:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_3POINT0;
                break;
            case 4:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_QUAD;
                break;
            case 5:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_5POINT0;
                break;
            case 6:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_5POINT1;
                break;
            case 7:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_7POINT0;
                break;
            case 8:
                Ext.dwChannelMask = KSAUDIO_SPEAKER_7POINT1;
                break;
            default:
                // just build mask with exact channel count
                Ext.dwChannelMask = 0;
                for (size_t i = 0; i < Ext.Format.nChannels; i++)
                {
                    Ext.dwChannelMask = Ext.dwChannelMask | (1u << i);
                }
                break;
        }
        pExtended->InitMediaType();
        hr = CreateAudioMediaType((WAVEFORMATEX *)&Ext, pExtended, TRUE);
        CHECK_HR(hr);
    }

    if (pBase)
    {
        WAVEFORMATEX Base = pWaveType->Format;
        if (bInputIsInteger)
        {
            Base.wFormatTag	= WAVE_FORMAT_PCM;
        }
        else
        {
            Base.wFormatTag	= WAVE_FORMAT_IEEE_FLOAT;
        }
        Base.cbSize		= 0;
        pBase->InitMediaType();
        hr = CreateAudioMediaType(&Base, pBase, TRUE);
        CHECK_HR(hr);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioMultiplexerFilter::FillWaveFromType(CMediaType *pMediaType, WAVEFORMATEXTENSIBLE *pWaveType)
{
    if (!pMediaType || !pWaveType)
    {
        return E_INVALIDARG;
    }
    if (pMediaType->formattype != FORMAT_WaveFormatEx
        || pMediaType->pbFormat == NULL)
    {
        return S_FALSE;
    }
    ZeroMemory(pWaveType, sizeof(WAVEFORMATEXTENSIBLE));
    WAVEFORMATEX *pWave = (WAVEFORMATEX *)pMediaType->pbFormat;
    if (IsExt(*pWave))
    {
        //	CMediaType is WAVEFORMATEXTENSIBLE 
        *pWaveType = *((WAVEFORMATEXTENSIBLE *)pMediaType->pbFormat);
    }
    else
    {
        //	CMediaType is WAVEFORMATEX  
        pWaveType->Format = *pWave;
    }

    return S_OK;
}
//------------------------------------------------------------------------------
// we are in a worker thread and have to build new output sample
HRESULT CgsAudioMultiplexerFilter::FillOutputSample(IMediaSample *pSample)
{
    CheckPointer(pSample, E_INVALIDARG);
    CheckPointer(m_pOutput, E_INVALIDARG);
    HRESULT hr;

    // Version 3
    // use all pins, copy needed amount of data from source samples to output
    // output sample contains only times for what we have data from all pins
    // when source fully used then remove it from queue


    // Prepare output related variables
    REFERENCE_TIME llOutSampleLength    = llMulDiv(SAMPLE_LEN_MSEC, NANO, 1000, 0);    // length of output sample
    REFERENCE_TIME llNeedDurForOutput   = llOutSampleLength;                // empty space in output sample remains
    REFERENCE_TIME llOutStart   = m_llCurrentOutPos;
    REFERENCE_TIME llOutStop    = -1;
    BYTE *pOutputBuffer         = NULL;
    LONG OutBufferSize          = pSample->GetSize();
    LONG OutBufferActualSize    = 0;
    
    hr = pSample->GetPointer(&pOutputBuffer);
    CHECK_HR_RETURN(hr, "Out->GetPointer failed");



    HANDLE Events[] = {m_pOutput->m_evInactive, m_evOutputFlushing, m_evInputMediaSamplesListUpdated};
    while(1)
    {
        // wait for input queues updated
        DWORD WaitRes = WaitForMultipleObjects(sizeof(Events) / sizeof(Events[0]), Events, FALSE, INFINITE);
        // pin become inactive, return immediately
        if (WaitRes == WAIT_OBJECT_0)
        {
            LOGD((_T("Out pin become inactive, return immediately")));
            return S_FALSE;
        }
        // pin flushing, clear output buffers and return immediately
        if (WaitRes == (WAIT_OBJECT_0 + 1))
        {
            LOGD((_T("Out pin flushing, clear output buffers and return immediately")));
            return S_FALSE;
        }
        // some error
        if (WaitRes != (WAIT_OBJECT_0 + 2))
        {
            LOGD((_T("Wait return error %d, return immediately"), (int)WaitRes));
            return E_FAIL;
        }

        // lock pins list and input queues
        CAutoLockAllInputsLists MasterLock(*this);
   
        // cycle through all pins and calculate common data
        REFERENCE_TIME llMaxStart = MIN_TIME;
        REFERENCE_TIME llMinStop = MAX_TIME;
        int HaveToWaitForMoreCount = 0;
        for (size_t i = 0; i < m_InputPinsList.size(); i++)
        {
            if (!m_InputPinsList[i]->IsConnected()) 
            { 
                continue; 
            }

            CInputMediaSamplesList &SamplesList = m_InputPinsList[i]->m_pInputMediaSamplesList; 

            // remove samples that ended before m_llCurrentOutPos
            for (size_t j = 0; j < SamplesList.size() && SamplesList[j]->pMediaSample; j++) 
            {
                if (SamplesList[j]->llStop <= m_llCurrentOutPos)
                {
                    // we don't needed in it
                    SamplesList.erase(SamplesList.begin() + j);
                    j--;
                }
            }
            
            if (!SamplesList.size()) // no samples at all
            {
                // reset event to wait for more samples
                m_evInputMediaSamplesListUpdated.Reset();
                HaveToWaitForMoreCount++;
                continue;
            }
            // get reference to first input sample
            CInputMediaSample &InputSample = *SamplesList.front();

            // this is EOS sample?
            if (!InputSample.pMediaSample)
            {
                // earliest EOS defines our stop pos
                m_llOutEOSPos = min(m_llOutEOSPos, InputSample.llStart);
            }
            // now we have at least one non-empty sample in queue

            // find common start/stop
            llMaxStart = max(llMaxStart, InputSample.llStart);
            llMinStop = min(llMinStop, InputSample.llStop);
        }

        // now let's analize
        if (HaveToWaitForMoreCount > 0)
        {
            // some queues are empty
            // so let's wait for them
            continue;
        }
        // now we have in each queue at least one sample: valid or EOS
        if (llMaxStart > m_llCurrentOutPos)
        {
            // we have data for m_llCurrentOutPos but
            // in some stream first sample's start is later then it
            // so we have to leap our Pos to this max value
            // and reenter loop

            // but if we have unfinished out sample, then deliver it first
            if (OutBufferActualSize)
            {
                LOGD((_T("Unfilled mediaSample [%.03f-%0.3f] size: %d, disc: %d sent downstream"), LONGLONG2MSEC(llOutStart), LONGLONG2MSEC(m_llCurrentOutPos), OutBufferActualSize, pSample->IsDiscontinuity() == S_OK ? 1 : 0));
                return S_OK;
            }

            LOGD((_T("Input data discontinuity. Wanted CurrentOutPos: %.03f, MaxStart: %0.3f. Updating CurrentOutPos to MaxStart"), LONGLONG2MSEC(m_llCurrentOutPos), LONGLONG2MSEC(llMaxStart)));
            m_llCurrentOutPos = llMaxStart;
            continue;
        }
        if (m_llCurrentOutPos >= m_llOutEOSPos)
        {
            // we reached our stop pos
            // deliver EOS downstream

            // but if we have unfinished out sample, then deliver it first
            if (OutBufferActualSize)
            {
                LOGD((_T("Unfilled mediaSample[%.03f-%0.3f] size: %d, disc: %d sent downstream"), LONGLONG2MSEC(llOutStart), LONGLONG2MSEC(m_llCurrentOutPos), OutBufferActualSize, pSample->IsDiscontinuity() == S_OK ? 1 : 0));
                return S_OK;
            }
            LOGD((_T("CurrentOutPos: %.03f, OutEOSPos: %.03f. Sending EOS downstream"), LONGLONG2MSEC(m_llCurrentOutPos), LONGLONG2MSEC(m_llOutEOSPos)));

            // set return value to S_FALSE to inform that this is last sample
            return S_FALSE;
        }

        // now we have in each queue at least one sample
        // valid samples started before m_llCurrentOutPos and ends after m_llCurrentOutPos
        // thus we can use some data from it: [m_llCurrentOutPos:llMinStop]
        REFERENCE_TIME llHaveInputDur = llMinStop - m_llCurrentOutPos;
        REFERENCE_TIME llCopyDur = min(llHaveInputDur, llNeedDurForOutput);

        // append data to output sample

        // init if out sample is empty
        if (OutBufferActualSize == 0)
        {
            // set start time for new sample
            llOutStart = m_llCurrentOutPos;
            // and discont
            if (!m_pOutput->m_bLastSampleStopValid 
                || m_pOutput->m_llLastSampleStop != llOutStart)
            {
                hr = pSample->SetDiscontinuity(TRUE);
                CHECK_HR_RETURN(hr, "SetDiscontinuity failed");
                LOGD((_T("Discont flag set to current output sample")));
            }
        }

        int CurChannel = -1;
        size_t DstBytesCount = 0;
        for (size_t i = 0; i < m_InputPinsList.size(); i++)
        {
            if (!m_InputPinsList[i]->IsConnected()) 
            { 
                continue; 
            }
            CurChannel++;
            CInputMediaSamplesList &SamplesList = m_InputPinsList[i]->m_pInputMediaSamplesList; 
            // get reference to first input sample
            CInputMediaSample &InputSample = *SamplesList.front();
 
            BYTE *pFrom = InputSample.pBuffer; // start of sample
            // convert time to bytes
            size_t SrcBytesOffset = (size_t)llMulDiv(m_llCurrentOutPos - InputSample.llStart, m_InputPinsList[i]->m_InputWave.Format.nAvgBytesPerSec , NANO, NANO / 2); 
            // we have to be aliquot to BlockAlign
            SrcBytesOffset -= SrcBytesOffset % m_InputPinsList[i]->m_InputWave.Format.nBlockAlign;
            pFrom += SrcBytesOffset; // src start point 
                
            // bytes to copy
            long SrcBytesCount = (long)llMulDiv(llCopyDur, m_InputPinsList[i]->m_InputWave.Format.nAvgBytesPerSec , NANO, NANO / 2);
            // we have to be aliquot to BlockAlign
            SrcBytesCount -= SrcBytesCount % m_InputPinsList[i]->m_InputWave.Format.nBlockAlign;

            size_t SrcBytesPerBlock     = m_InputPinsList[i]->m_InputWave.Format.nBlockAlign;
            size_t SourceStrideBytes    = SrcBytesPerBlock;
            size_t SourceBlocksToCopy   = SrcBytesCount / SrcBytesPerBlock;
            size_t DestStrideBytes      = m_OutputTypeWave.Format.nBlockAlign;

            BYTE *pTo                   = pOutputBuffer + OutBufferActualSize + CurChannel * SrcBytesPerBlock; // all input channels have same format, so we can use SrcBytesPerBlock here for offset calulation
            DstBytesCount               = SourceBlocksToCopy * DestStrideBytes;
                
            //check bounds
            ASSERT(OutBufferActualSize + (long)DstBytesCount < OutBufferSize);
            if (OutBufferActualSize + (long)DstBytesCount > OutBufferSize)
            {
                // bad case - buffer too small. This should not happen, finish with error
                LOGD((_T("ERROR. buffer is too small. BSize: %d, wanted: %d. Stopping"), OutBufferSize, OutBufferActualSize + DstBytesCount));
                return E_FAIL;
            }
            hr = ChangeStreamInterleave(pFrom, SrcBytesPerBlock, SourceStrideBytes, SourceBlocksToCopy, pTo, DestStrideBytes); 
            CHECK_HR_RETURN(hr, "InterleaveOneStream failed, return immediately");
        }
        // update counters
        OutBufferActualSize += (long)DstBytesCount;
        llNeedDurForOutput -= llCopyDur;
        m_llCurrentOutPos += llCopyDur;

        // save to sample
        hr = pSample->SetActualDataLength(OutBufferActualSize);
        CHECK_HR_RETURN(hr, "SetActualDataLength failed");
        hr = pSample->SetTime(&llOutStart, &m_llCurrentOutPos);
        CHECK_HR_RETURN(hr, "SetTime failed");            

        // check if output sample is fully filled
        if (llNeedDurForOutput <= 0)
        {
            // this sample is filled, so send it
            LOGD((_T("MediaSample [%.03f-%0.3f] size: %d, disc: %d sent downstream"), LONGLONG2MSEC(llOutStart), LONGLONG2MSEC(m_llCurrentOutPos), OutBufferActualSize, pSample->IsDiscontinuity() == S_OK ? 1 : 0));
            return S_OK;
        }
    };

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioMultiplexerFilter::ChangeStreamInterleave(BYTE *pSource, 
                                                size_t SourceBytesPerBlock, size_t SourceStrideBytes, size_t SourceBlocksToCopy, 
                                                BYTE *pDest, size_t DestStrideBytes)
{
    CheckPointer(pSource, E_INVALIDARG);
    CheckPointer(pDest, E_INVALIDARG);
     
    BYTE *pCurSrc = pSource;
    BYTE *pCurDst = pDest;
    if (SourceBytesPerBlock == 1)
    {
        for (size_t i = 0; i < SourceBlocksToCopy; i++)
        {
            *pCurDst = *pCurSrc;
            pCurSrc += SourceStrideBytes;
            pCurDst += DestStrideBytes;
        }
    }
    else if (SourceBytesPerBlock == 2)
    {
        for (size_t i = 0; i < SourceBlocksToCopy; i++)
        {
            *((__int16 *)pCurDst) = *((__int16 *)pCurSrc);
            pCurSrc += SourceStrideBytes;
            pCurDst += DestStrideBytes;
        }
    }
    else if (SourceBytesPerBlock == 4)
    {
        for (size_t i = 0; i < SourceBlocksToCopy; i++)
        {
            *((__int32 *)pCurDst) = *((__int32 *)pCurSrc);
            pCurSrc += SourceStrideBytes;
            pCurDst += DestStrideBytes;
        }
    }
    else if (SourceBytesPerBlock == 8)
    {
        for (size_t i = 0; i < SourceBlocksToCopy; i++)
        {
            *((__int64 *)pCurDst) = *((__int64 *)pCurSrc);
            pCurSrc += SourceStrideBytes;
            pCurDst += DestStrideBytes;
        }
    }
    else
    {
        for (size_t i = 0; i < SourceBlocksToCopy; i++)
        {
            memcpy(pCurDst, pCurSrc, SourceBytesPerBlock); 
            pCurSrc += SourceStrideBytes;
            pCurDst += DestStrideBytes;
        }
    }
    return S_OK;     
} 

//------------------------------------------------------------------------------
// called by input pins after pin placed new sample in its queue
void CgsAudioMultiplexerFilter::OnNewInputSampleAdded()
{
    // now pin already holds queue lock
    // set event to inform worker
    m_evInputMediaSamplesListUpdated.Set();
}
//------------------------------------------------------------------------------
//	Locks all pins queues
//------------------------------------------------------------------------------
CAutoLockAllInputsLists::CAutoLockAllInputsLists(CgsAudioMultiplexerFilter &Filter)
{
    //store filter
    m_pFilter = &Filter;
    // lock list
    m_pFilter->m_csInputPinsList.Lock();
    // lock all queues
    for (size_t i = 0; i < m_pFilter->m_InputPinsList.size(); i++)
    {
        if(m_pFilter->m_InputPinsList[i])
        {
            m_pFilter->m_InputPinsList[i]->m_pInputMediaSamplesList.Locker.Lock();
        }
    }
}
//------------------------------------------------------------------------------
CAutoLockAllInputsLists::~CAutoLockAllInputsLists()
{
    // unlock all queues
    for (size_t i = 0; i < m_pFilter->m_InputPinsList.size(); i++)
    {
        if(m_pFilter->m_InputPinsList[i])
        {
            m_pFilter->m_InputPinsList[i]->m_pInputMediaSamplesList.Locker.Unlock(); 
        }
    }
    //unlock list
    m_pFilter->m_csInputPinsList.Unlock();

}
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
// CMultiInputPosPassThru definition
//------------------------------------------------------------------------------
CMultiInputPosPassThru::CMultiInputPosPassThru(const TCHAR *pName, LPUNKNOWN pUnk, HRESULT *phr, 
                                                IPin *pPin, CBaseFilter *pFilter) 
: CPosPassThru(pName, pUnk, phr, pPin)
, m_pFilter(pFilter)
{
};
//------------------------------------------------------------------------------
HRESULT CMultiInputPosPassThru::GetPeerSeeking(IPin *pInputPin, IMediaSeeking **ppMS)
{
    CheckPointer(pInputPin, E_INVALIDARG);
    CheckPointer(ppMS, E_INVALIDARG);

    *ppMS = NULL;

    IPin *pConnected;
    HRESULT hr = pInputPin->ConnectedTo(&pConnected);
    if (FAILED(hr)) 
    {
        return E_NOTIMPL;
    }
    IMediaSeeking * pMS;
    hr = pConnected->QueryInterface(IID_IMediaSeeking, (void **) &pMS);
    pConnected->Release();
    if (FAILED(hr)) 
    {
        return E_NOTIMPL;
    }

    *ppMS = pMS;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CMultiInputPosPassThru::GetPeer(IPin *pInputPin, IMediaPosition **ppMP)
{
    CheckPointer(pInputPin, E_INVALIDARG);
    CheckPointer(ppMP, E_INVALIDARG);

    *ppMP = NULL;

    IPin *pConnected;
    HRESULT hr = pInputPin->ConnectedTo(&pConnected);
    if (FAILED(hr)) 
    {
        return E_NOTIMPL;
    }
    IMediaPosition *pMP;
    hr = pConnected->QueryInterface(IID_IMediaPosition, (void **) &pMP);
    pConnected->Release();
    if (FAILED(hr)) 
    {
        return E_NOTIMPL;
    }

    *ppMP = pMP;
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::SetTimeFormat(const GUID *pFormat)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaSeeking> pMS;
                if (SUCCEEDED(GetPeerSeeking(pPin, &pMS)) && pMS != NULL)
                {
                    pMS->SetTimeFormat(pFormat);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::SetPositions(LONGLONG *pCurrent, DWORD CurrentFlags
                                                , LONGLONG *pStop, DWORD StopFlags)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaSeeking> pMS;
                if (SUCCEEDED(GetPeerSeeking(pPin, &pMS)) && pMS != NULL)
                {
                    pMS->SetPositions(pCurrent, CurrentFlags, pStop, StopFlags);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::SetRate( double dRate)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaSeeking> pMS;
                if (SUCCEEDED(GetPeerSeeking(pPin, &pMS)) && pMS != NULL)
                {
                    pMS->SetRate(dRate);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
// All must return same
STDMETHODIMP CMultiInputPosPassThru::IsFormatSupported( const GUID *pFormat)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    CheckPointer(pFormat, E_POINTER);

    int PinCount = m_pFilter->GetPinCount();
    HRESULT Ret_hr = S_OK;
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaSeeking> pMS;
                if (SUCCEEDED(GetPeerSeeking(pPin, &pMS)) && pMS != NULL)
                {
                    //	return TRUE only if all TRUE
                    HRESULT hr = pMS->IsFormatSupported(pFormat);
                    if (hr != S_OK)
                    {
                        return S_FALSE;
                    }
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
// return smallest from all
STDMETHODIMP CMultiInputPosPassThru::GetAvailable(LONGLONG *pEarliest, LONGLONG *pLatest)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    CheckPointer(pEarliest, E_POINTER);
    CheckPointer(pLatest, E_POINTER);

    LONGLONG Earliest = 0, Latest = MAX_TIME;
    HRESULT Ret_hr = E_NOTIMPL;

    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaSeeking> pMS;
                if (SUCCEEDED(GetPeerSeeking(pPin, &pMS)) && pMS != NULL)
                {
                    LONGLONG CurEarliest, CurLatest;
                    HRESULT hr = pMS->GetAvailable(&CurEarliest, &CurLatest);
                    if (hr != S_OK)
                    {
                        return hr;
                    }
                    Ret_hr = S_OK;
                    Earliest = max(Earliest, CurEarliest);
                    Latest = min(Latest, CurLatest);
                }
            }
        }
    }
    *pEarliest = Earliest;
    *pLatest = Latest;
    return Ret_hr;
}
//------------------------------------------------------------------------------
// return smallest from all
STDMETHODIMP CMultiInputPosPassThru::GetDuration(LONGLONG *pDuration)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    CheckPointer(pDuration, E_POINTER);

    LONGLONG Duration = MAX_TIME;
    HRESULT Ret_hr = E_NOTIMPL;

    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaSeeking> pMS;
                if (SUCCEEDED(GetPeerSeeking(pPin, &pMS)) && pMS != NULL)
                {
                    LONGLONG CurDuration;
                    HRESULT hr = pMS->GetDuration(&CurDuration);
                    if (hr != S_OK)
                    {
                        return hr;
                    }
                    Ret_hr = S_OK;
                    Duration = min(Duration, CurDuration);
                }
            }
        }
    }
    *pDuration = Duration;
    return Ret_hr;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::put_CurrentPosition(REFTIME llTime)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaPosition> pMP;
                if (SUCCEEDED(GetPeer(pPin, &pMP)) && pMP != NULL)
                {
                    pMP->put_CurrentPosition(llTime);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::put_StopTime(REFTIME llTime)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaPosition> pMP;
                if (SUCCEEDED(GetPeer(pPin, &pMP)) && pMP != NULL)
                {
                    pMP->put_StopTime(llTime);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::put_PrerollTime(REFTIME llTime)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaPosition> pMP;
                if (SUCCEEDED(GetPeer(pPin, &pMP)) && pMP != NULL)
                {
                    pMP->put_PrerollTime(llTime);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::put_Rate(double dRate)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaPosition> pMP;
                if (SUCCEEDED(GetPeer(pPin, &pMP)) && pMP != NULL)
                {
                    pMP->put_Rate(dRate);
                }
            }
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CMultiInputPosPassThru::get_Duration(REFTIME * pDuration)
{
    CheckPointer(m_pFilter, E_INVALIDARG);
    CheckPointer(pDuration, E_POINTER);

    REFTIME Duration = DBL_MAX;
    HRESULT Ret_hr = E_NOTIMPL;

    int PinCount = m_pFilter->GetPinCount();
    for (int i = 0; i < PinCount; i++)
    {
        IPin *pPin = m_pFilter->GetPin(i);
        PIN_DIRECTION Direction; 
        if (pPin && SUCCEEDED(pPin->QueryDirection(&Direction)))
        {
            if (Direction == PINDIR_INPUT)
            {
                CComPtr<IMediaPosition> pMP;
                if (SUCCEEDED(GetPeer(pPin, &pMP)) && pMP != NULL)
                {
                    REFTIME CurDuration;
                    HRESULT hr = pMP->get_Duration(&CurDuration);
                    if (hr != S_OK)
                    {
                        return hr;
                    }
                    Ret_hr = S_OK;
                    Duration = min(Duration, CurDuration);
                }
            }
        }
    }
    *pDuration = Duration;
    return Ret_hr;
}
//------------------------------------------------------------------------------

