//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <atlbase.h>
#include <math.h>
#include <new>
using namespace std;

extern WCHAR g_wszName[];


//------------------------------------------------------------------------------
//	CgsSilenceGenerator class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsSilenceGenerator::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsSilenceGenerator *pFilter = new(nothrow) CgsSilenceGenerator((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsSilenceGenerator::CgsSilenceGenerator(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CSource(Name, pUnk, CLSID_gsSilenceGenerator, phr),
CPersistStream(pUnk, NULL)
{
    HRESULT hr;
    CgsSilenceStream *pStream = new(nothrow) CgsSilenceStream(NAME("Output"), &hr, this, TEXT("Output"));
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
CgsSilenceGenerator::~CgsSilenceGenerator()
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsSilenceGenerator::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsSilenceGenerator)) 
    {
        return GetInterface((IgsSilenceGenerator *) this, ppv);
    } 
    if (riid == IID_IPersistStream) 
    {
        return GetInterface((IPersistStream *) this, ppv);
    } 
    return CSource::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsSilenceGenerator::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsSilenceGenerator;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsSilenceGenerator::SizeMax()
{
    return	sizeof(WORD/*WAVEFORMATEX::nChannels*/) 
            + sizeof(DWORD/*WAVEFORMATEX::nSamplesPerSec*/)
            + sizeof(WORD/*WAVEFORMATEX::wBitsPerSample*/)
            ;
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsSilenceGenerator::WriteToStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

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

    return S_OK;
} //------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsSilenceGenerator::ReadFromStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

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

    return S_OK;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT __stdcall CgsSilenceGenerator::SetParam(DWORD SamplesPerSec, WORD Channels, WORD BitsPerSample)
{
    CheckPointer(m_paStreams, E_POINTER);
    CheckPointer(m_paStreams[0], E_POINTER);
    return ((CgsSilenceStream*)m_paStreams[0])->SetParam(SamplesPerSec, Channels, BitsPerSample);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsSilenceGenerator::GetParam(DWORD *pSamplesPerSec, WORD *pChannels, WORD *pBitsPerSample)
{
    CheckPointer(m_paStreams, E_POINTER);
    CheckPointer(m_paStreams[0], E_POINTER);
    return ((CgsSilenceStream*)m_paStreams[0])->GetParam(pSamplesPerSec, pChannels, pBitsPerSample);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsSilenceGenerator::SetMediaDuration(LONGLONG Duration)
{
    CheckPointer(m_paStreams, E_POINTER);
    CheckPointer(m_paStreams[0], E_POINTER);
    return ((CgsSilenceStream*)m_paStreams[0])->SetMediaDuration(Duration);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsSilenceGenerator::GetMediaDuration(LONGLONG *pDuration)
{
    CheckPointer(m_paStreams, E_POINTER);
    CheckPointer(m_paStreams[0], E_POINTER);
    return ((CgsSilenceStream*)m_paStreams[0])->GetMediaDuration(pDuration);
}
//------------------------------------------------------------------------------
//	CgsSilenceStream class
//------------------------------------------------------------------------------
CgsSilenceStream::CgsSilenceStream(TCHAR *pObjectName, HRESULT *phr,
                                    CSource *pms, LPCWSTR pName)
                                    : CSourceStream(pObjectName, phr, pms, pName),
                                    CSourceSeeking(pObjectName, (IPin*)this, phr, &m_cSharedState)
{
    m_fFirstSampleDelivered		= FALSE;
    m_rtSampleTime				= 0;

    //	for del
    //	SetMediaDuration(10 * UNITS);

    m_MediaParams.InitMediaType();
    m_MediaParams.SetType(&MEDIATYPE_Audio);
    m_MediaParams.SetSubtype(&MEDIASUBTYPE_PCM);
    m_MediaParams.SetFormatType(&FORMAT_WaveFormatEx);
    m_MediaParams.AllocFormatBuffer(sizeof(WAVEFORMATEX));
    WAVEFORMATEX *pWave = (WAVEFORMATEX *)m_MediaParams.Format();
    ZeroMemory(pWave, m_MediaParams.FormatLength()); 
    pWave->wFormatTag	= WAVE_FORMAT_PCM;
    pWave->nChannels	= 2;
    pWave->nSamplesPerSec = 48000;
    pWave->wBitsPerSample = 16;
    pWave->nBlockAlign = pWave->nChannels * pWave->wBitsPerSample / 8; 
    pWave->nAvgBytesPerSec = pWave->nSamplesPerSec * pWave->nBlockAlign;
    
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::Active(void)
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
HRESULT CgsSilenceStream::FillBuffer(IMediaSample *pSample)
{
    CheckPointer(pSample, E_POINTER);
    HRESULT hr;

    // This lock must be held because this function uses
    // m_rtSampleTime, m_fFirstSampleDelivered and
    // m_llSampleMediaTimeStart.
    CAutoLock lShared(&m_cSharedState);

    WAVEFORMATEX* pwfexCurrent = (WAVEFORMATEX*)m_mt.Format();
    BYTE *pData;
    int BufSize;
    hr = pSample->GetPointer(&pData);
    if (FAILED(hr)) { return hr; }
    BufSize = pSample->GetSize();

    ZeroMemory(pData, BufSize); 

    // Set the sample's time stamps.  
    CRefTime rtStart = m_rtSampleTime;

    m_rtSampleTime = rtStart + (REFERENCE_TIME)(UNITS * BufSize) / 
                     (REFERENCE_TIME)pwfexCurrent->nAvgBytesPerSec;


    int ActualLength = BufSize;
    // check duration
    if ((m_rtSampleTime + m_rtStart) > m_rtStop)
    {
        if ((rtStart + m_rtStart) < m_rtStop)
        {
            //	we will send incomplete filled buffer
            m_rtSampleTime = m_rtStop - m_rtStart;
            ActualLength = (int)llMulDiv(m_rtSampleTime - rtStart, pwfexCurrent->nAvgBytesPerSec, UNITS, 0);
        }
        else
        {
            //	we have to stop processing
            //	and send EOS
            return S_FALSE;
        }
    }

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
    hr = pSample->SetSyncPoint(TRUE);
    if (FAILED(hr)) { return hr; }

    // Set media times
    LONGLONG llMediaTimeStart = llMulDiv(m_rtStart + rtStart, pwfexCurrent->nSamplesPerSec, UNITS, 0);	// in samples
    LONGLONG llMediaTimeStop = llMulDiv(m_rtStart + m_rtSampleTime, pwfexCurrent->nSamplesPerSec, UNITS, 0);	// in samples
    
    hr = pSample->SetMediaTime(&llMediaTimeStart, &llMediaTimeStop);
    if (FAILED(hr)) { return hr; }

    //	for debug
    //*pData = 0xff;
    //*((int*)(pData + 1)) = (int)llMediaTimeStart;

    m_fFirstSampleDelivered = TRUE;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::DecideBufferSize(IMemAllocator * pAlloc, 
                        ALLOCATOR_PROPERTIES * ppropInputRequest)
{
    CheckPointer(pAlloc, E_POINTER);
    CheckPointer(ppropInputRequest, E_POINTER);

    WAVEFORMATEX *pwfexCurrent = (WAVEFORMATEX*)m_mt.Format();

    if(WAVE_FORMAT_PCM == pwfexCurrent->wFormatTag)
    {
        ppropInputRequest->cbBuffer = 16 * 1024;
    }
    else
    {
        return E_FAIL;
    }

    int nBitsPerSample = pwfexCurrent->wBitsPerSample;
    int nSamplesPerSec = pwfexCurrent->nSamplesPerSec;
    int nChannels = pwfexCurrent->nChannels;

    ppropInputRequest->cBuffers = (nChannels * nSamplesPerSec * nBitsPerSample) / 
                            (ppropInputRequest->cbBuffer * 8);

    // Get 1/2 second worth of buffers
    ppropInputRequest->cBuffers /= 2;
    if(ppropInputRequest->cBuffers < 1)
    {
        ppropInputRequest->cBuffers = 1;
    }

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
HRESULT CgsSilenceStream::GetMediaType(CMediaType *pMediaType)
{

    *pMediaType = m_MediaParams;
    return S_OK;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT CgsSilenceStream::SetParam(DWORD SamplesPerSec, WORD Channels, WORD BitsPerSample)
{
    //	we will check connection status
    CAutoLock lock(m_pFilter->pStateLock());
    if (this->IsConnected())
    {
        return VFW_E_WRONG_STATE;
    }

    if (Channels < 1 || Channels > 8)
    {
        return E_INVALIDARG;
    }
    if (BitsPerSample != 8 && BitsPerSample != 16)
    {
        return E_INVALIDARG;
    }
    if (SamplesPerSec != 48000 && SamplesPerSec != 44100 && SamplesPerSec != 22050 
        && SamplesPerSec != 11025 && SamplesPerSec != 8000 && SamplesPerSec != 32000)
    {
        return E_INVALIDARG;
    }
    CAutoLock cAutoLock(&m_ParamLock);

    //	set new values
    WAVEFORMATEX *pWave = (WAVEFORMATEX *)m_MediaParams.Format();
    CheckPointer(pWave, E_POINTER);
    pWave->nSamplesPerSec = SamplesPerSec;
    pWave->nChannels = Channels;
    pWave->wBitsPerSample = BitsPerSample;
    pWave->nBlockAlign = pWave->nChannels * pWave->wBitsPerSample / 8; 
    pWave->nAvgBytesPerSec = pWave->nSamplesPerSec * pWave->nBlockAlign;

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::GetParam(DWORD *pSamplesPerSec, WORD *pChannels, WORD *pBitsPerSample)
{
    CheckPointer(pSamplesPerSec, E_POINTER);
    CheckPointer(pChannels, E_POINTER);
    CheckPointer(pBitsPerSample, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);
    WAVEFORMATEX *pWave = (WAVEFORMATEX *)m_MediaParams.Format();
    CheckPointer(pWave, E_POINTER);
    *pSamplesPerSec = pWave->nSamplesPerSec;
    *pChannels = pWave->nChannels;
    *pBitsPerSample = pWave->wBitsPerSample;

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::SetMediaDuration(LONGLONG Duration)
{
    {	//	we will check connection status
        //	this method is possible only if output pin is unconnected
        CAutoLock lock(m_pFilter->pStateLock());
        if (this->IsConnected())
        {
            return VFW_E_WRONG_STATE;
        }
    }
    CAutoLock cAutoLock(&m_cSharedState);
    m_rtDuration = Duration;
    ChangeStart();
    ChangeStop();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::GetMediaDuration(LONGLONG *pDuration)
{
    CheckPointer(pDuration, E_POINTER);
    CAutoLock cAutoLock(&m_cSharedState);
    *pDuration = m_rtDuration;
    return S_OK;
}
//------------------------------------------------------------------------------
void CgsSilenceStream::UpdateFromSeek()
{
    if (ThreadExists()) 
    {
        DeliverBeginFlush();
        Stop();
        DeliverEndFlush();
        Run();
    }
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::ChangeStart()
{
    {
        CAutoLock lShared(&m_cSharedState);
        if (m_rtStart > m_rtDuration)
        {
            m_rtStart = m_rtDuration;	
        }
        if (m_rtStart < 0)
        {
            m_rtStart = 0;	
        }
        m_rtSampleTime = 0;				// Reset the time stamps.
    }
    UpdateFromSeek();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::ChangeStop()
{
    {
        CAutoLock lShared(&m_cSharedState);
        if (m_rtStop > m_rtDuration)
        {
            m_rtStop = m_rtDuration;	
        }
        if (m_rtStop < 0)
        {
            m_rtStop = m_rtDuration;	
        }
    }
    UpdateFromSeek();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::ChangeRate()
{
    {   // Scope for critical section lock.
        CAutoLock cAutoLock(&m_cSharedState);
        if (m_dRateSeeking != 1.0) 
        {
            m_dRateSeeking = 1.0;  // Reset to a reasonable value.
            return E_FAIL;
        }
    }
    UpdateFromSeek();
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsSilenceStream::NonDelegatingQueryInterface( REFIID riid, void ** ppv )
{
    if (riid == IID_IMediaSeeking) 
    {
        return CSourceSeeking::NonDelegatingQueryInterface( riid, ppv );
    }
    return CSourceStream::NonDelegatingQueryInterface(riid, ppv);
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::OnThreadStartPlay()
{
    DeliverNewSegment(m_rtStart, m_rtStop, m_dRateSeeking);
    return CSourceStream::OnThreadStartPlay();
}
//------------------------------------------------------------------------------
HRESULT CgsSilenceStream::GetCurrentPosition(LONGLONG *pCurrent)
{
    {   // Scope for critical section lock.
        CAutoLock cAutoLock(&m_cSharedState);
        if(pCurrent) 
        {
            *pCurrent = m_rtStart + m_rtSampleTime;
        }
    }
    return S_OK;;
}
//------------------------------------------------------------------------------
