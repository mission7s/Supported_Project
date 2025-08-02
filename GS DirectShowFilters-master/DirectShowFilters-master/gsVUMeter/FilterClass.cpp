//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <atlbase.h>
#include <math.h>
#include "Logger.h"
#include <Mmreg.h>
#include <new>
using namespace std;

extern WCHAR g_wszName[];
extern WCHAR g_wszName2[];
//  logging support
extern CLogger g_Logger;
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}
#define LONGLONG2MSEC(value) (double((long double)value / 10000))

//------------------------------------------------------------------------------
void CopyToOldFormat(VUMeterSample2 &Source, VUMeterSample &Target)
{
    for (int i = 0; i < MAX_CHANNELS_1; i++)
    {
        Target.RMSLevel[i]	 = Source.RMSLevel[i];
        Target.PeakLevel[i] = Source.PeakLevel[i];
        Target.IsClipped[i] = Source.IsClipped[i];
    }
    Target.Start = Source.Start;
    Target.Stop = Source.Stop;
    Target.FullScale = Source.FullScale;
    Target.Count = Source.Count <= MAX_CHANNELS_1 ? Source.Count : MAX_CHANNELS_1;
    Target.RenderStarted = Source.RenderStarted;
};
//------------------------------------------------------------------------------


//------------------------------------------------------------------------------
//	CgsVUMeterDecoderFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsVUMeterDecoderFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsVUMeterDecoderFilter *pFilter = new(nothrow) CgsVUMeterDecoderFilter((TCHAR *)g_wszName, pUnk);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsVUMeterDecoderFilter::CgsVUMeterDecoderFilter(TCHAR *Name, LPUNKNOWN pUnk)
    :CTransformFilter(Name, pUnk, CLSID_gsVUMeterDecoder),
    CPersistStream(pUnk, NULL),
    m_wBitsPerSample(0),
    m_wValidBitsPerSample(0),
    m_ChannelsCount(0),
    m_ToCount(0),
    m_SampleStart(-1.),
    m_Period(0.2),
    m_pOutputQueue(NULL)
{
    LOG((_T("CgsVUMeterDecoderFilter. Created. Line:%d"), __LINE__));
    ResetArrays();
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterDecoderFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsVUMeterDecoder)) 
    {
        return GetInterface((IgsVUMeterDecoder *) this, ppv);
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
HRESULT CgsVUMeterDecoderFilter::GetMediaType(int iPosition, CMediaType *pMediaType)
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
    CheckPointer(pMediaType, E_POINTER);

    if (iPosition > 0)
    {
        return VFW_S_NO_MORE_ITEMS;
    }
    //	fill media type
    pMediaType->majortype				= MEDIATYPE_Stream;
    pMediaType->subtype					= MEDIATYPE_VUMeter2;
    pMediaType->bFixedSizeSamples		= TRUE;
    pMediaType->bTemporalCompression	= FALSE;
    pMediaType->lSampleSize				= sizeof(VUMeterSample2);
    pMediaType->formattype				= FORMAT_None;
    pMediaType->pUnk					= NULL;
    pMediaType->cbFormat				= 0;
    pMediaType->pbFormat				= NULL;
    
    return S_OK;
}
//------------------------------------------------------------------------------
// we accept:
// WAVE_FORMAT_PCM 8, 16, 20, 24 or 32 bits per sample
HRESULT CgsVUMeterDecoderFilter::CheckInputType(const CMediaType* mtIn)
{
    CheckPointer(mtIn, E_POINTER);

    if (mtIn->formattype != FORMAT_WaveFormatEx)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    if (!mtIn->cbFormat || !mtIn->pbFormat)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    if (mtIn->cbFormat < sizeof(WAVEFORMATEX))
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    WAVEFORMATEX *pWave = reinterpret_cast<WAVEFORMATEX*>(mtIn->pbFormat);

    if (pWave->wFormatTag == WAVE_FORMAT_PCM)
    {
        if (pWave->wBitsPerSample != 8 && pWave->wBitsPerSample != 16) 
        {
            return VFW_E_TYPE_NOT_ACCEPTED;        
        }
    } 
    else if (pWave->wFormatTag == WAVE_FORMAT_EXTENSIBLE)
    {
        WAVEFORMATEXTENSIBLE *pWaveExt = reinterpret_cast<WAVEFORMATEXTENSIBLE*>(mtIn->pbFormat);	
        if (pWaveExt->SubFormat != KSDATAFORMAT_SUBTYPE_PCM)
        {
            return VFW_E_TYPE_NOT_ACCEPTED;        
        }
        if (pWaveExt->Samples.wValidBitsPerSample != 8
            && pWaveExt->Samples.wValidBitsPerSample != 16
            && pWaveExt->Samples.wValidBitsPerSample != 20
            && pWaveExt->Samples.wValidBitsPerSample != 24
            && pWaveExt->Samples.wValidBitsPerSample != 32
            )
        {
            return VFW_E_TYPE_NOT_ACCEPTED;        
        }

    }
    else 
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    return S_OK; 
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::CheckTransform(const CMediaType* mtIn, const CMediaType* mtOut)
{
    CheckPointer(mtIn, E_POINTER);
    CheckPointer(mtOut, E_POINTER);

    if (CheckInputType(mtIn) != S_OK)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    if (mtOut->majortype == MEDIATYPE_Stream
        && mtOut->subtype == MEDIATYPE_VUMeter2
        && mtOut->lSampleSize >= sizeof(VUMeterSample2)
        && mtOut->formattype == FORMAT_None)
    {
        return S_OK;
    }
    
    return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::DecideBufferSize(IMemAllocator * pAllocator, ALLOCATOR_PROPERTIES *pprop)
{
    CheckPointer(pAllocator, E_POINTER);
    CheckPointer(pprop, E_POINTER);
    
    HRESULT hr = S_OK;

    //	fill manually
    ALLOCATOR_PROPERTIES InProp;
    ZeroMemory(&InProp, sizeof(InProp));
    InProp.cBuffers = 20;
    InProp.cbBuffer = sizeof(VUMeterSample2);	
    InProp.cbAlign = 1;
    InProp.cbPrefix = 0;

    //	select max values
    InProp.cBuffers = max (pprop->cBuffers, InProp.cBuffers);
    InProp.cbBuffer = max (pprop->cbBuffer, InProp.cbBuffer);
    InProp.cbPrefix = max (pprop->cbPrefix, InProp.cbPrefix);
    InProp.cbAlign = max (pprop->cbAlign, InProp.cbAlign);
    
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
//	Override Receive because we have different samples per second rate on input and output pins
//	Receive calls ProcessInputSample method
HRESULT CgsVUMeterDecoderFilter::Receive(IMediaSample *pSample)
{
    LOG((_T("Receive. Begin. Line:%d"), __LINE__));
    //Beep(1000, 3);
    //return CTransformFilter::Receive(pSample);

    HRESULT hr;
    //  Check for other streams and pass them on 
    AM_SAMPLE2_PROPERTIES * const pProps = m_pInput->SampleProps();
    if (pProps->dwStreamId != AM_STREAM_MEDIA) 
    {
        if (m_pOutputQueue)
        {
            // deliver using queue
            pSample->AddRef();
            LOG((_T("Receive. Done. Other Stream. Line:%d"), __LINE__));
            return m_pOutputQueue->Receive(pSample);
        }
        else
        {
            //	deliver to downstream filter as usually
            CComPtr<IPin> pPin;
            hr = m_pOutput->ConnectedTo(&pPin);
            CComQIPtr<IMemInputPin> pMemPin = pPin;
            if (!pMemPin)
            {
                return E_FAIL; // reject
            }
            LOG((_T("Receive. Done. Other Stream. Line:%d"), __LINE__));
            return pMemPin->Receive(pSample);
        }
    }
    ASSERT(pSample);

    // Start timing the transform (if PERF is defined)
    MSR_START(m_idTransform);

    // process sample. Sending output sample is inside of processing
    hr = ProcessInputSample(pSample);

    // Stop the clock and log it (if PERF is defined)
    MSR_STOP(m_idTransform);

    //hr = S_OK;

//	Beep(5000, 1);
    LOG((_T("Receive. Done. Line:%d"), __LINE__));
    return hr;
}
//------------------------------------------------------------------------------
//	Here we calculate values for VUMeter using input Sample
//	when we have enough data (based on m_Period value
//	we call DeliverSample method to prepare and send output sample
HRESULT CgsVUMeterDecoderFilter::ProcessInputSample(IMediaSample *pSample)
{
    HRESULT hr;
    // Look for format changes from the video renderer.
    CMediaType *pmt = 0;
    if (S_OK == (hr = pSample->GetMediaType((AM_MEDIA_TYPE**)&pmt)) && pmt)
    {
        // Notify our own output pin about the new type.
        m_pInput->SetMediaType(pmt);
        DeleteMediaType(pmt);
        pmt = 0;
        LOG((_T("ProcessInputSample. New MediaType. Line:%d"), __LINE__));
    } 
    CMediaType mt;
    hr = m_pInput->ConnectionMediaType(&mt);
    if (FAILED(hr)) { return hr; }
    LONGLONG Start, Stop;
    hr = pSample->GetTime(&Start, &Stop);

    if (FAILED(hr)) 
    {
        LOG((_T("ProcessInputSample.Cannot get sample times. hr: 0x%X, Line:%d"), (int)hr, __LINE__));
        return hr; 
    }
    double dStart, dStop;
    dStart = (long double)Start / NANO;
    dStop = (long double)Stop / NANO;
    BYTE *pBuffer = NULL;
    hr = pSample->GetPointer(&pBuffer);
    if (FAILED(hr)) { return hr; }
    long Length = pSample->GetActualDataLength();

    WAVEFORMATEX *pWave = reinterpret_cast<WAVEFORMATEX*>(mt.pbFormat);
    if (!pWave) 
    { 
        return E_FAIL; // reject
    } 
    m_wBitsPerSample = pWave->wBitsPerSample;
    m_wValidBitsPerSample = m_wBitsPerSample;
    if (pWave->wFormatTag == WAVE_FORMAT_EXTENSIBLE)
    {
        WAVEFORMATEXTENSIBLE *pWaveExt = reinterpret_cast<WAVEFORMATEXTENSIBLE*>(mt.pbFormat);
        m_wValidBitsPerSample = pWaveExt->Samples.wValidBitsPerSample;
    }	
    if (m_wValidBitsPerSample != 8
        && m_wValidBitsPerSample != 16
        && m_wValidBitsPerSample != 20
        && m_wValidBitsPerSample != 24
        && m_wValidBitsPerSample != 32
        )
    {
        return E_FAIL; // reject
    }

    LOG((_T("ProcessInputSample. Got sample. Times(msec):%g-%g. Size:%d, Dur:%g msec, IsDisc:%d. Line:%d"), 
            LONGLONG2MSEC(Start), LONGLONG2MSEC(Stop), (int)Length, (double)Length * 1000 / pWave->nAvgBytesPerSec, 
            (int)(pSample->IsDiscontinuity() == S_OK ? 1 : 0), __LINE__));


    //	reset arrays if need
    if (pSample->IsDiscontinuity() == S_OK || m_ChannelsCount != pWave->nChannels)
    {
        m_ChannelsCount = pWave->nChannels;
        DeliverCurrentBuffer(pSample, m_IsBufferDiscont);
        m_IsBufferDiscont = true;
    }

    m_ToCount = (int)(m_Period * (double)pWave->nSamplesPerSec);

    // Count values
    BYTE *pByte = NULL;
    int SamplesCount = Length / pWave->nBlockAlign;
    __int64 UnsignedRange =  (__int64)1 << m_wValidBitsPerSample;
    __int64 MaxAvailableSignedValue = UnsignedRange / 2 - 1;
    __int64 ClippedThreshold = MaxAvailableSignedValue - MaxAvailableSignedValue / 200; // use 0.5% bias 
    
    int BytesPerSample = pWave->wBitsPerSample / 8;
    for (int i = 0; i < SamplesCount ; i++)
    {
        if (m_SampleStart < -0.9) //I don't like to compare double as "== -1."
        {
            m_SampleStart = dStart + (long double)i / pWave->nSamplesPerSec;
        }
        pByte = pBuffer + i * pWave->nBlockAlign;
        for (int c = 0; c < m_ChannelsCount; c++)
        {
            // get sample integer value
            __int64 Value = 0;
            if (m_wValidBitsPerSample == 8 && pWave->wBitsPerSample == 8)
            {
                Value = *pByte;
                pByte++;
            }
            else if (m_wValidBitsPerSample <= 64 && pWave->wBitsPerSample <= 64)
            {
                for (int j = 0; j < BytesPerSample; j++)
                {
                    Value += ((__int64)(*pByte)) << (j * 8);
                    pByte++;
                }
                if (pWave->wBitsPerSample > m_wValidBitsPerSample)
                {
                    // shift padded bits
                    Value = Value >> (pWave->wBitsPerSample - m_wValidBitsPerSample);
                }
            }
            // restore twos-complement arithmetics
            if (Value > MaxAvailableSignedValue)
            {
                Value = UnsignedRange - Value;
            }
            Value = abs(Value);

            m_Sum[c] += Value * Value;
            if (Value >= ClippedThreshold)
            {
                m_ClipCur[c]++;
            }
            else if (m_ClipCur[c])
            {
                if (m_ClipMax[c] < m_ClipCur[c])
                {
                    m_ClipMax[c] = m_ClipCur[c];
                }
                m_ClipCur[c] = 0;
            }
            //LOG((_T("TRACE. Value: %I64d, ClippedThreshold: %I64d, m_ClipCur[%d]:%d. Line:%d"), Value, ClippedThreshold, c, m_ClipCur[c], __LINE__));

            if (Value > m_Peak[c])
            {
                m_Peak[c] = Value;
            }
        }
        m_Counted++;
        //	May be counted enough number of samples?
        if (m_Counted >= m_ToCount)
        {
            hr = DeliverCurrentBuffer(pSample, m_IsBufferDiscont);
            if (FAILED(hr)) { return hr; }
        }
    }
    // if this is first sample of streaming then send all counted even if it is less then needed
    // because otherwise graph can stuck
    if (m_Counted && m_IsBufferDiscont)
    {
        hr = DeliverCurrentBuffer(pSample, m_IsBufferDiscont);
        if (FAILED(hr)) { return hr; }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
void CgsVUMeterDecoderFilter::ResetArrays(void)
{
    for (int i = 0; i < MAX_CHANNELS; i++)
    {
        m_Sum[i] 		= 0;
        m_Peak[i] 		= 0;
        m_ClipCur[i] 	= 0;
        m_ClipMax[i] 	= 0;
    }
    m_Counted = 0;
    m_IsBufferDiscont = false;
}
//------------------------------------------------------------------------------
// Build and deliver current buffer if non empty
HRESULT CgsVUMeterDecoderFilter::DeliverCurrentBuffer(IMediaSample *pSample, bool IsDiscont)
{
    CheckPointer(pSample, E_POINTER);
    HRESULT hr;
    if (!m_Counted)
    {
        // buffer is empty
        return S_OK;
    }
    hr = DeliverSample(pSample, IsDiscont);
    ResetArrays();
    m_SampleStart = -1.;
    
    return hr;
}
//------------------------------------------------------------------------------
//	fill output sample with calculated values
HRESULT CgsVUMeterDecoderFilter::FillOutputSample(IMediaSample *pOutSample)
{
    HRESULT hr;
    BYTE *pBuffer = NULL;
    CheckPointer(pOutSample, E_POINTER);
    hr = pOutSample->GetPointer(&pBuffer);
    if (FAILED(hr)) { return hr; }
    long size = pOutSample->GetActualDataLength();
    if (size < sizeof(VUMeterSample2)) 
    { 
        return E_FAIL; 
    }
    
    VUMeterSample2 *pMeterSample = (VUMeterSample2 *)pBuffer;

    pMeterSample->Count = m_ChannelsCount;
    pMeterSample->Start = m_SampleStart;
    pMeterSample->Stop  = pMeterSample->Start + m_Period * m_Counted / m_ToCount;
    double FullScale = 6.02 * m_wValidBitsPerSample;
    pMeterSample->FullScale = FullScale;

    //	set times
    REFERENCE_TIME rtStart, rtEnd;
    rtStart = (REFERENCE_TIME)(pMeterSample->Start * NANO);
    rtEnd = (REFERENCE_TIME)(pMeterSample->Stop * NANO);
    hr = pOutSample->SetTime(&rtStart, &rtEnd);
    LOG((_T("FillOutputSample. Output sample [%p] times(msec):%g-%g. Line:%d"), pOutSample, LONGLONG2MSEC(rtStart), LONGLONG2MSEC(rtEnd), __LINE__));

    int c;
    double DB;
    __int64 UnsignedRange =  (__int64)1 << m_wValidBitsPerSample;
    __int64 MaxAvailableSignedValue = UnsignedRange / 2 - 1;

    //set unused to zero
    for (c = m_ChannelsCount; c < MAX_CHANNELS; c++)
    {
        pMeterSample->RMSLevel[c] = -FullScale;
        pMeterSample->PeakLevel[c] = -FullScale;
    }
    //calculate other channels
    for (c = 0; c < m_ChannelsCount; c++)
    {
        //	RMS level
        pMeterSample->RMSLevel[c] = sqrtl((long double)m_Sum[c] / m_Counted);
        DB = -FullScale;
        if (pMeterSample->RMSLevel[c])
        {
            DB = log10((long double)MaxAvailableSignedValue / pMeterSample->RMSLevel[c]) * 20.;
            DB = -DB;
        }
        pMeterSample->RMSLevel[c] = DB;

        //	peak level
        DB = -FullScale;
        if (m_Peak[c])
        {
            DB = log10((long double)MaxAvailableSignedValue / m_Peak[c]) * 20.;
            DB = -DB;
        }
        pMeterSample->PeakLevel[c] = DB;

        //	now clipping array
        pMeterSample->IsClipped[c] = false;
        if (m_ClipMax[c] > 3)
        {
            pMeterSample->IsClipped[c] = true;
        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
//	create and prepare output sample
//	then call FillOutputSample to set it content and then send it downstream
HRESULT CgsVUMeterDecoderFilter::DeliverSample(IMediaSample *pSample, bool IsDiscont)
{
    CheckPointer(pSample, E_POINTER);
    HRESULT hr;
    CComPtr<IMediaSample> pOutSample;

    ASSERT (m_pOutput != NULL) ;

    LOG((_T("DecoderDeliverSample. Data ready for new sample, will create it. Line:%d"), __LINE__));
    // Set up the output sample
    hr = InitializeOutputSample(pSample, &pOutSample);
    if (FAILED(hr)) 
    {
        return hr;
    }

    //	Fill sample
    hr = FillOutputSample(pOutSample);
    if (FAILED(hr)) 
    {
        return hr;
    }
    pOutSample->SetDiscontinuity(IsDiscont ? TRUE : FALSE);


    LOG((_T("DecoderDeliverSample. Output sample [%p] is ready for deliver, IsDisc:%d. Line:%d"), pOutSample, IsDiscont ? 1 : 0, __LINE__));
    // deliver using queue
    if (m_pOutputQueue)
    {
        //	we need to add ref but AddRef is protected member in CComPtr, so make a trick
        pOutSample = pOutSample.Detach();
        hr = m_pOutputQueue->Receive(pOutSample);
    }
    else
    {
        //	deliver to downstream filter as usually
        CComPtr<IPin> pPin;
        hr = m_pOutput->ConnectedTo(&pPin);
        CComQIPtr<IMemInputPin> pMemPin = pPin;
        if (!pMemPin)
        {
            return E_POINTER; // reject
        }
        hr = pMemPin->Receive(pOutSample);
    }

    
    m_bSampleSkipped = FALSE;	// last thing no longer dropped

    LOG((_T("DecoderDeliverSample. Sample [%p] delivered %hs. hr:0x%X Line:%d"), pOutSample, m_pOutputQueue ? "to queue" : "to pin", hr, __LINE__));

    // release the output buffer. If the connected pin still needs it,
    // it will have addrefed it itself.
    pOutSample = NULL;

    
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::StartStreaming()
{
    ResetArrays();
    m_SampleStart = -1.;
    m_IsBufferDiscont = true;
    m_Counted = 0;
    HRESULT hr = S_OK;
    // Create the output queue if we have to
    if (m_pOutputQueue == NULL)
    {
        m_pOutputQueue = new(nothrow) COutputQueue(m_pOutput->GetConnected(), &hr, FALSE, TRUE);
        if(m_pOutputQueue == NULL)
        {
            return E_OUTOFMEMORY;
        }
        // Make sure that the constructor did not return any error
        if(FAILED(hr))
        {
            delete m_pOutputQueue;
            m_pOutputQueue = NULL;
            return hr;
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::StopStreaming()
{
    // Delete the output queus associated with the pin.
    if(m_pOutputQueue)
    {
        delete m_pOutputQueue;
        m_pOutputQueue = NULL;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::BeginFlush(void)
{
    LOG((_T("CgsVUMeterDecoderFilter::BeginFlush")));
    if (!m_pOutputQueue)
    {
        return CTransformFilter::BeginFlush();
    }
    m_pOutputQueue->BeginFlush();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::EndFlush(void)
{
    LOG((_T("CgsVUMeterDecoderFilter::EndFlush")));
    ResetArrays();
    m_SampleStart = -1.;
    m_IsBufferDiscont = true;
    m_Counted = 0;
    if (!m_pOutputQueue)
    {
        return CTransformFilter::EndFlush();
    }
    m_pOutputQueue->EndFlush();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::EndOfStream(void)
{
    if (!m_pOutputQueue)
    {
        return CTransformFilter::EndOfStream();
    }
    m_pOutputQueue->EOS();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterDecoderFilter::NewSegment(REFERENCE_TIME tStart, REFERENCE_TIME tStop, double dRate)
{
    if (!m_pOutputQueue)
    {
        return CTransformFilter::NewSegment(tStart, tStop, dRate);
    }
    m_pOutputQueue->NewSegment(tStart, tStop, dRate);
    return S_OK;
}
//------------------------------------------------------------------------------

STDMETHODIMP CgsVUMeterDecoderFilter::put_Period(double Period)
{
    CAutoLock cAutoLock(&m_ParamLock);
    if (m_Period != Period)
    {
        m_Period = Period;
        SetDirty(TRUE);
    }
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterDecoderFilter::get_Period(double *pPeriod)
{
    CAutoLock cAutoLock(&m_ParamLock);
    CheckPointer(pPeriod, E_POINTER);	
    *pPeriod = m_Period;
    return S_OK;
}
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsVUMeterDecoderFilter::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsVUMeterDecoder;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsVUMeterDecoderFilter::SizeMax()
{
    return sizeof(double);
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsVUMeterDecoderFilter::WriteToStream(IStream *pStream)
{
    CAutoLock cAutoLock(&m_ParamLock);
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    ULONG Written;
    hr = pStream->Write(&m_Period, sizeof(m_Period), &Written);
    if (FAILED(hr)) { return hr; }

    return S_OK;
} //------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsVUMeterDecoderFilter::ReadFromStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    //	read into temp vars
    ULONG Read;
    double dVar;
    hr = pStream->Read(&dVar, sizeof(m_Period), &Read);
    if (FAILED(hr)) { return hr; }

    // set values via control interface
    hr = this->put_Period(dVar);
    if (FAILED(hr)) { return hr; }

    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterDecoderFilter::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsVUMeterDecoderProp;
    return S_OK;
}
//------------------------------------------------------------------------------
/*CgsVUMeterDecoderInputPin::CgsVUMeterDecoderInputPin(TCHAR *pObjectName,
                                                    CTransformFilter *pTransformFilter,
                                                    HRESULT *phr,
                                                    LPCWSTR pPinName)
                                                    : CTransformInputPin(pObjectName, pTransformFilter, phr, pPinName)
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterDecoderInputPin::NotifyAllocator(IMemAllocator * pAllocator,
                                                        BOOL bReadOnly)
{
    ALLOCATOR_PROPERTIES aprop;
    pAllocator->GetProperties(&aprop);
    return CTransformInputPin::NotifyAllocator(pAllocator, bReadOnly);
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterDecoderInputPin::GetAllocator(IMemAllocator ** ppAllocator)
{
    return CTransformInputPin::GetAllocator(ppAllocator);
}
//------------------------------------------------------------------------------
//	overload this method to use our output pin implementation
CBasePin *CgsVUMeterDecoderFilter::GetPin(int n)
{
    HRESULT hr = S_OK;

    // Create an input pin if necessary

    if (m_pInput == NULL) {

        m_pInput = new CgsVUMeterDecoderInputPin(NAME("Transform input pin"),
                                          this,              // Owner filter
                                          &hr,               // Result code
                                          L"XForm In");      // Pin name


        //  Can't fail
        ASSERT(SUCCEEDED(hr));
        if (m_pInput == NULL) {
            return NULL;
        }
        m_pOutput = new CTransformOutputPin(NAME("Transform output pin"),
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
}*/
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------





//------------------------------------------------------------------------------
//	CgsVUMeterRenderFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsVUMeterRenderFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsVUMeterRenderFilter *pFilter = new(nothrow) CgsVUMeterRenderFilter((TCHAR *)g_wszName2, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsVUMeterRenderFilter::CgsVUMeterRenderFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CBaseRenderer(CLSID_gsVUMeterRender, Name, pUnk, phr)
{
    m_bRepaintStatus = FALSE;
    m_NextSampleStart = 0;
    LOG((_T("Render::CgsVUMeterRenderFilter. Created. Line:%d"), __LINE__));
}
//------------------------------------------------------------------------------
CgsVUMeterRenderFilter::~CgsVUMeterRenderFilter()
{

    //	empty list
    std::list <IgsVUMeterRenderCallback *>::iterator Iter;
    while (!m_EventHandlers.empty())
    {
        Iter = m_EventHandlers.begin();
        (*Iter)->Release();
        m_EventHandlers.pop_front();
    }	
    LOG((_T("Render::CgsVUMeterRenderFilter. Destroyed. Line:%d"), __LINE__));
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterRenderFilter::OnStartStreaming()
{
    m_NextSampleStart = 0;
    if (m_pInputPin && m_pInputPin->GetConnected())
    {
        if (FAILED(DetermineTimingMode(m_pInputPin->GetConnected(), m_LiveCaptureMode)))
        {
            m_LiveCaptureMode = false;
        }
        LOG((_T("Render::OnStartStreaming. m_LiveCaptureMode:%d. Line:%d"), m_LiveCaptureMode ? 1 : 0, __LINE__));
    }
    return S_OK;
}
//------------------------------------------------------------------------------
//	Here we modify sample times to correctly render late samples in "capture" scenario
HRESULT CgsVUMeterRenderFilter::ShouldDrawSampleNow(IMediaSample *pMediaSample,
                                                  REFERENCE_TIME *pStartTime,
                                                  REFERENCE_TIME *pEndTime)
{
    if (!m_LiveCaptureMode || !m_pClock)
    {
        return S_FALSE;
    }
    CheckPointer(pMediaSample, S_FALSE); 
    CheckPointer(pStartTime, S_FALSE); 
    CheckPointer(pEndTime, S_FALSE); 

    HRESULT hr;

    CRefTime tCurrent;
    hr = StreamTime(tCurrent);
    if (FAILED(hr)) return S_FALSE;

    LOG((_T("Render::ShouldDrawSampleNow. Sample [%p], Times: %d-%d, CurTime:%d. Line:%d"), pMediaSample,
            CRefTime(*pStartTime).Millisecs(), 
            CRefTime(*pEndTime).Millisecs(),
            tCurrent.Millisecs(),
            __LINE__));

    if (tCurrent - *pEndTime > 0)
    {
        // sample is late
        LONGLONG Diff = tCurrent - *pStartTime;
        *pStartTime = *pStartTime + Diff;
        *pEndTime = *pEndTime + Diff;
        LOG((_T("Render::ShouldDrawSampleNow. Sample is late, Diff:%d, New times: %d-%d. Line:%d"),
            CRefTime(Diff).Millisecs(), 
            CRefTime(*pStartTime).Millisecs(), 
            CRefTime(*pEndTime).Millisecs(),
            __LINE__));
    }
    if (pMediaSample->IsDiscontinuity() == S_OK)
    {
        LOG((_T("Render::ShouldDrawSampleNow. Sample is discont so reset m_NextSampleStart")));
        m_NextSampleStart = 0;	
    }
    if (m_NextSampleStart)
    {
        //	there was sample rendered before
        //	so this sample cannot start before this time
        if (*pStartTime < m_NextSampleStart)
        {
            LONGLONG Diff = m_NextSampleStart - *pStartTime;
            *pStartTime = *pStartTime + Diff;
            *pEndTime = *pEndTime + Diff;
            LOG((_T("Render::ShouldDrawSampleNow. Sample is not first, m_NextSampleStart:%d, Diff:%d, New times: %d-%d. Line:%d"),
                CRefTime(m_NextSampleStart).Millisecs(), 
                CRefTime(Diff).Millisecs(), 
                CRefTime(*pStartTime).Millisecs(), 
                CRefTime(*pEndTime).Millisecs(),
                __LINE__));
        }
    }
    m_NextSampleStart = *pEndTime;

    return S_FALSE;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterRenderFilter::DoRenderSample(IMediaSample *pMediaSample)
{
    LOG((_T("Render::DoRenderSample. Begin. Line:%d"), __LINE__));
    CheckPointer(pMediaSample, E_POINTER);
    HRESULT hr;
    BYTE *pBuffer = NULL;
    hr = pMediaSample->GetPointer(&pBuffer);
    if (FAILED(hr)) { return hr; }
    long size = pMediaSample->GetActualDataLength();
    if (size < sizeof(VUMeterSample2)) 
    { 
        LOG((_T("Render::DoRenderSample. Sample [%p] too small. size:%d. Line:%d"), pMediaSample, size, __LINE__));
        return S_OK; 
    }
    
    VUMeterSample2 *pMeterSample = (VUMeterSample2 *)pBuffer;

    //	check times
    REFERENCE_TIME rtCurTime = 0;
    if (m_pClock)
    {
        hr = m_pClock->GetTime(&rtCurTime);
        if (SUCCEEDED(hr) && m_SignalTime)
        {
            rtCurTime -= m_tStart;
            if (m_SignalTime < rtCurTime)
            {
                //	sample is late, dropping
                LOG((_T("Render::DoRenderSample. Sample [%p] too late. m_SignalTime:%g msec, CurTime:%g msec. Line:%d"), 
                        pMediaSample, LONGLONG2MSEC(m_SignalTime), LONGLONG2MSEC(rtCurTime), __LINE__));
                //return S_OK;
            }
        }
    }

    //	set render start time field
    GetLocalTime(&pMeterSample->RenderStarted);

    LOG((_T("Render::DoRenderSample. Got sample [%p]. Times:%g-%g, Channels:%d, IsDisc:%d, CurTime:%g msec. Line:%d"),
        pMediaSample, 
        pMeterSample->Start, pMeterSample->Stop, pMeterSample->Count, 
        pMediaSample->IsDiscontinuity() == S_OK ? 1 : 0, LONGLONG2MSEC(rtCurTime), 
        __LINE__));

    {
        //	Store sample
        CAutoLock cAutoLock(&m_ParamLock);
        m_LastSample = *pMeterSample;
        CopyToOldFormat(m_LastSample, m_LastSample1);
    }
    //	call event handlers

    //	message handlers
    {
        std::list <WindowMessage>::iterator Iter;
        for (Iter = m_WindowsHandlers.begin(); Iter !=  m_WindowsHandlers.end(); Iter++)
        {
            WindowMessage WHandler;
            WHandler.wnd = (*Iter).wnd;
            WHandler.msg = (*Iter).msg;
            PostMessage(WHandler.wnd, WHandler.msg, 0, 0);
        }
    }
    //	interface handlers
    // new type
    {
        std::list <IgsVUMeterRenderCallback2 *>::iterator Iter;
        for (Iter = m_EventHandlers2.begin(); Iter !=  m_EventHandlers2.end(); Iter++)
        {
            (*Iter)->RenderSample(m_LastSample);
        }
    }
    // old type
    {
        std::list <IgsVUMeterRenderCallback *>::iterator Iter;
        for (Iter = m_EventHandlers.begin(); Iter !=  m_EventHandlers.end(); Iter++)
        {
            (*Iter)->RenderSample(m_LastSample1);
        }
    }

    LOG((_T("Render::DoRenderSample. [%p] Rendered. Line:%d"), pMediaSample, __LINE__));

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterRenderFilter::CheckMediaType(const CMediaType *mtIn)
{
    CheckPointer(mtIn, E_POINTER);

    if (mtIn->majortype == MEDIATYPE_Stream
        && mtIn->subtype == MEDIATYPE_VUMeter2
        && mtIn->lSampleSize >= sizeof(VUMeterSample2)
        && mtIn->formattype == FORMAT_None)
    {
        return S_OK;
    }
    return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsVUMeterRender)) 
    {
        return GetInterface((IgsVUMeterRender *) this, ppv);
    } 
    if (riid == __uuidof(IgsVUMeterRender2)) 
    {
        return GetInterface((IgsVUMeterRender2 *) this, ppv);
    } 
    if (riid == IID_ISpecifyPropertyPages) 
    {
        return GetInterface((ISpecifyPropertyPages *) this, ppv);
    } 
    return CBaseRenderer::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::RegisterEvent(IgsVUMeterRenderCallback *pEventHandler)
{
    CheckPointer(pEventHandler, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);

    pEventHandler->AddRef();
    m_EventHandlers.push_back(pEventHandler);
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::UnregisterEvent(IgsVUMeterRenderCallback *pEventHandler)
{
    CheckPointer(pEventHandler, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);
    std::list <IgsVUMeterRenderCallback *>::iterator Iter;

    for (Iter = m_EventHandlers.begin(); Iter !=  m_EventHandlers.end(); Iter++)
    {
        if (*Iter == pEventHandler)
        {
            (*Iter)->Release();
            m_EventHandlers.erase(Iter);
            return S_OK;
        }
    }
    return E_INVALIDARG;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::RegisterWinMessage(LONG_PTR Window, long Message)
{
    CAutoLock cAutoLock(&m_ParamLock);
    WindowMessage NewHandler;
    NewHandler.wnd = (HWND)Window;
    NewHandler.msg = Message;
    m_WindowsHandlers.push_back(NewHandler);
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::UnregisterWinMessage(LONG_PTR Window, long Message)
{
    CAutoLock cAutoLock(&m_ParamLock);
    std::list <WindowMessage>::iterator Iter;

    for (Iter = m_WindowsHandlers.begin(); Iter !=  m_WindowsHandlers.end(); Iter++)
    {
        if ((*Iter).msg == Message && (*Iter).wnd == (HWND)Window)
        {
            m_WindowsHandlers.erase(Iter);
            return S_OK;
        }
    }
    return E_INVALIDARG;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::GetLastSample(VUMeterSample *pSample)
{
    CheckPointer(pSample, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);

    *pSample = m_LastSample1;
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::RegisterEvent2(IgsVUMeterRenderCallback2 *pEventHandler)
{
    CheckPointer(pEventHandler, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);

    pEventHandler->AddRef();
    m_EventHandlers2.push_back(pEventHandler);
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::UnregisterEvent2(IgsVUMeterRenderCallback2 *pEventHandler)
{
    CheckPointer(pEventHandler, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);
    std::list <IgsVUMeterRenderCallback2 *>::iterator Iter;

    for (Iter = m_EventHandlers2.begin(); Iter !=  m_EventHandlers2.end(); Iter++)
    {
        if (*Iter == pEventHandler)
        {
            (*Iter)->Release();
            m_EventHandlers2.erase(Iter);
            return S_OK;
        }
    }
    return E_INVALIDARG;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::GetLastSample2(VUMeterSample2 *pSample)
{
    CheckPointer(pSample, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);

    *pSample = m_LastSample;
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVUMeterRenderFilter::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsVUMeterRenderProp;
    return S_OK;
}
//------------------------------------------------------------------------------
//	recursively checks upstream filters and trying to determine type of graph - playback or live capture
HRESULT CgsVUMeterRenderFilter::DetermineTimingMode(IPin *pOutputPin, bool &IsLiveCaptureMode)
{
    CheckPointer(pOutputPin, E_POINTER);
    LOG((_T("Render::DetermineTimingMode. Enter. Line:%d"), __LINE__));

    PIN_INFO PinInfo;
    HRESULT hr;
    hr = pOutputPin->QueryPinInfo(&PinInfo);
    if (FAILED(hr)) return hr;

    if (!PinInfo.pFilter) { return E_FAIL; };

    //	Got upstream filter
    CComPtr<IBaseFilter> pFilter = PinInfo.pFilter;
    PinInfo.pFilter->Release();


    // Check this filter on "live source"
    // A filter is considered to be a live source if either of the following are true:
    // - The filter returns the AM_FILTER_MISC_FLAGS_IS_SOURCE flag from the IAMFilterMiscFlags::GetMiscFlags method, AND at least one of its output pins exposes the IAMPushSource interface.
    // - The filter exposes the IKsPropertySet interface and has a capture pin (PIN_CATEGORY_CAPTURE). See Pin Property Set for more information.

    // First
    {
        CComQIPtr<IAMFilterMiscFlags> pMiscFlags = pFilter;
        if (pMiscFlags != NULL)
        {
            ULONG Flags = pMiscFlags->GetMiscFlags();
            if (Flags == AM_FILTER_MISC_FLAGS_IS_SOURCE)
            {
                CComQIPtr<IAMPushSource> pPushSrc = pOutputPin;
                if (pPushSrc != NULL)
                {
                    // Live source
                    IsLiveCaptureMode = true;
                    LOG((_T("Render::DetermineTimingMode. Mode is Live. First variant. Line:%d"), __LINE__));
                    return S_OK;	
                }		
            }
        }
    }

    // Second
    {
        CComQIPtr<IKsPropertySet> pPropsSet = pFilter;
        if (pPropsSet != NULL)
        {
            // Try to retrieve the pin category.
            DWORD cbReturned = 0;
            GUID PinCategory;
            hr = pPropsSet->Get(AMPROPSETID_Pin, AMPROPERTY_PIN_CATEGORY, NULL, 0, 
                &PinCategory, sizeof(GUID), &cbReturned);
            if (SUCCEEDED(hr) && PinCategory == PIN_CATEGORY_CAPTURE)
            {
                // Live source
                IsLiveCaptureMode = true;
                LOG((_T("Render::DetermineTimingMode. Mode is Live. Second variant. Line:%d"), __LINE__));
                return S_OK;	
            }
        }
    }

    //	let's enum it's pins and found input ones
    CComPtr<IEnumPins> pEnum;
    hr = pFilter->EnumPins(&pEnum);
    if (FAILED(hr)) return hr;

    CComPtr<IPin> pPin;
    while (pEnum->Next(1, &pPin, 0) == S_OK)
    {
        PIN_DIRECTION PinDir;
        hr = pPin->QueryDirection(&PinDir);
        if (FAILED(hr)) return hr;

        if (PinDir == PINDIR_INPUT)
        {
            CComPtr<IPin> pPinUp;
            hr = pPin->ConnectedTo(&pPinUp);
            if (SUCCEEDED(hr) && (pPinUp != NULL))
            {
                //  this is input pin connected to upstream filter
                //	check it recursively
                hr = DetermineTimingMode(pPinUp, IsLiveCaptureMode); 
                if (SUCCEEDED(hr))
                {
                    LOG((_T("Render::DetermineTimingMode. Got info from upstream, returning. Line:%d"), __LINE__));
                    return S_OK;
                }
            }
        } 
        pPin = NULL;
    }

    //	this is not live source and it has not connected input pins
    //	so set playback mode

    IsLiveCaptureMode = false;
    LOG((_T("Render::DetermineTimingMode. Mode is Playback. Line:%d"), __LINE__));

    return S_OK;
}
//------------------------------------------------------------------------------

