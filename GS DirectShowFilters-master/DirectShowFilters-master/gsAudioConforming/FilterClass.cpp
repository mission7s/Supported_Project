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
#include <new>
using namespace std;



extern WCHAR g_wszName[];
#define CHECK_HR(hr) if (FAILED(hr)) { return hr; }
#define CHECK_HR(hr) if (FAILED(hr)) { return hr; }

#define ALLOCATORS_ALIGN	32
#define	MAX_FREQ			96000
//#define	MAX_BITS			16
#define SAMPLE_LEN_MSEC		40
// 0 - Linear, 1 - kaiser window
#define USE_FIR_FILTER		1

#ifdef USE_PERF_COUNTERS
WCHAR *wzTransformCntr		= L"Transform";
WCHAR *wzFinalCopyCntr		= L"FinalCopy";
WCHAR *wzChangeSpeedCntr	= L"ChangeSpeed";
WCHAR *wzResizeCntr			= L"Resize";
WCHAR *wzResizeAllocateCntr	= L"ResizeAllocate";
WCHAR *wzResizeZeroMemoryCntr	= L"ResizeZeroMemory";
WCHAR *wzResizeCalculationsCntr	= L"ResizeCalculations";
WCHAR *wzDeinterlaceCntr	= L"Deinterlace";
WCHAR *wzOrderReverseCntr	= L"OrderReverse";
WCHAR *wzVerticalFlipCntr	= L"VerticalFlip";
WCHAR *wzFormatChangeToYUY2Cntr	= L"FormatChangeToYUY2";
WCHAR *wzFormatChangeToYV12Cntr	= L"FormatChangeToYV12";
WCHAR *wzCheckSamplesForSpeedChangingCntr	= L"CheckSamplesForSpeedChanging";
#endif
extern HANDLE g_hModule;

//------------------------------------------------------------------------------
//	Helpers
//------------------------------------------------------------------------------
/// find Greatest Common Divisor (GCD) of 2 integers
/// using Euclid algorithm; ignore sign
__int64 GetGCD(__int64 Value1, __int64 Value2)
{
    __int64 a;            // local var1
    __int64 b;            // local var2
    __int64 _gcd = 1;     // Greates Common Divisor

    if (Value1 == 0 || Value2 == 0)   
    {
        return 0; 
    }

    // assign absolute values to local vars
    a = _abs64(Value1);
    b = _abs64(Value2); 

    // if numbers are equal return the first
    if (a == b) { return a; }
   // if var "b" is GCD return "b"
    else if (a > b && a % b == 0) { return b; }
   // if var "a" is GCD return "a"
    else if (b > a && b % a == 0) { return a; }

    // Euclid algorithm to find GCD (a,b):
    // estimated maximum iterations: 
    // 5* (number of dec digits in smallest number)
    while (b != 0) 
    {
        _gcd = b;
        b = a % b;
        a = _gcd;
    }
    return _gcd;
}
//------------------------------------------------------------------------------
/// Find Least common Multiply of 2 integers
/// using math formula: LCM(a,b)= a*(b/GCD(a,b));
__int64 GetLCM(__int64 Value1, __int64 Value2)
{
    __int64 a = _abs64(Value1);
    __int64 b = _abs64(Value2);

    // perform division first to avoid potential overflow
    a = (__int64)(a / GetGCD(a, b));
    return (__int64)(a * b);
}
//------------------------------------------------------------------------------
__inline float Sinc(float t)
{
    if (t == 0.f)
    {
        return 1.f;
    }
    double pt = M_PI * t;
    return float(sin(pt) / pt);
}
/*//------------------------------------------------------------------------------
//	CgsAudioConformingInputPin class
//------------------------------------------------------------------------------
CgsAudioConformingInputPin::CgsAudioConformingInputPin(TCHAR *pObjectName,
                            CTransformFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName) 
: CTransformInputPin(pObjectName, pFilter, phr, pName)
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioConformingInputPin::NotifyAllocator(IMemAllocator *pAllocator,
                                 BOOL bReadOnly)
{
    ALLOCATOR_PROPERTIES Props;
    ALLOCATOR_PROPERTIES Actual;
    if (SUCCEEDED(pAllocator->GetProperties(&Props)))
    {
        //	Apply our allocator requirements
        if (Props.cbAlign < ALLOCATORS_ALIGN || Props.cBuffers < 2)
        {
            Props.cBuffers	= max(Props.cBuffers, 2);
            Props.cbAlign	= max(Props.cbAlign, ALLOCATORS_ALIGN);
            pAllocator->SetProperties(&Props, &Actual);
        }

    }
    return CTransformInputPin::NotifyAllocator(pAllocator, bReadOnly);
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioConformingInputPin::GetAllocatorRequirements(ALLOCATOR_PROPERTIES *pProps)
{
    CheckPointer(pProps, E_POINTER);
    if (FAILED(CTransformInputPin::GetAllocatorRequirements(pProps)))
    {
        ZeroMemory(pProps, sizeof(pProps));
    }
    //	Tell our allocator requirements
    pProps->cBuffers	= max(pProps->cBuffers, 2);
    pProps->cbAlign		= max(pProps->cbAlign, ALLOCATORS_ALIGN);
    return S_OK;
}
//------------------------------------------------------------------------------
//	CgsAudioConformingOutputPin class
//------------------------------------------------------------------------------
CgsAudioConformingOutputPin::CgsAudioConformingOutputPin(TCHAR *pObjectName,
                            CTransformFilter *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName) 
: CTransformOutputPin(pObjectName, pFilter, phr, pName),
m_pOutputQueue(NULL)
{
}
//------------------------------------------------------------------------------
CgsAudioConformingOutputPin::~CgsAudioConformingOutputPin()
{
   // Delete the output queus associated with the pin.
    if(m_pOutputQueue)
    {
        delete m_pOutputQueue;
        m_pOutputQueue = NULL;
    }
}
//------------------------------------------------------------------------------
// This is called when we start running or go paused. We create the
// output queue object to send data to our associated peer pin
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingOutputPin::Active()
{
    CAutoLock lock_it(m_pLock);
    HRESULT hr = NOERROR;

    // Make sure that the pin is connected
    if(m_Connected == NULL)
    {
        return NOERROR;
    }

    // Create the output queue if we have to
    if(m_pOutputQueue == NULL)
    {
        m_pOutputQueue = new COutputQueue(m_Connected, &hr, FALSE, TRUE, 1, 0, 100);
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

    // Pass the call on to the base class
    return CTransformOutputPin::Active();
} 
//------------------------------------------------------------------------------
// This is called when we stop streaming
// We delete the output queue at this time
//
HRESULT CgsAudioConformingOutputPin::Inactive()
{
    CAutoLock lock_it(m_pLock);

    // Delete the output queus associated with the pin.
    if(m_pOutputQueue)
    {
        delete m_pOutputQueue;
        m_pOutputQueue = NULL;
    }

    return CTransformOutputPin::Inactive();
} 
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingOutputPin::Deliver(IMediaSample *pMediaSample)
{
    CheckPointer(pMediaSample, E_POINTER);

    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }
    pMediaSample->AddRef();
    return m_pOutputQueue->Receive(pMediaSample);
} 
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingOutputPin::DeliverEndOfStream()
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }

    m_pOutputQueue->EOS();
    return NOERROR;

} 
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingOutputPin::DeliverBeginFlush()
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }

    m_pOutputQueue->BeginFlush();
    return NOERROR;

} 
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingOutputPin::DeliverEndFlush()
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }

    m_pOutputQueue->EndFlush();
    return NOERROR;

} 
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingOutputPin::DeliverNewSegment(REFERENCE_TIME tStart, 
                                         REFERENCE_TIME tStop,  
                                         double dRate)
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }

    m_pOutputQueue->NewSegment(tStart, tStop, dRate);
    return S_OK;
} */
//------------------------------------------------------------------------------
//	CgsAudioConformingFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsAudioConformingFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsAudioConformingFilter *pFilter = new(nothrow) CgsAudioConformingFilter((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsAudioConformingFilter::CgsAudioConformingFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CTransformFilter(Name, pUnk, CLSID_gsAudioConformingFilter)
, CPersistStream(pUnk, NULL)
, m_tSegmentStart(-1)
, m_tSegmentStop(-1)
//, m_Worker(this)
{
    ZeroMemory(&m_Params, sizeof(m_Params));
    
    //	get CPU cores number
    int CPUInfo[4];
    __cpuid(CPUInfo, 1);
    int nLogicalProcessors = ((CPUInfo[1] >> 16) & 0xff);
    if (nLogicalProcessors < 1)
    {
        nLogicalProcessors = 1;
    }
    m_ProcessorsCount = nLogicalProcessors;
    #ifdef USE_PERF_COUNTERS
        m_ProcessorsCount = 1;
    #endif

    m_llSampleLength = SAMPLE_LEN_MSEC * 10000;

    // to be compatible with first version of filter
    // we initially allow only 16bit input and do not use targetbits
    m_Params.AllowedInputFormats = bpsf16Integer;
    m_Params.UseFormat = FALSE;

    memset(&m_Mixer, 0, sizeof(m_Mixer));
    for (int i = 0; i < MAX_CHANNELS; i++)
    {
        m_Mixer[i][i] = 1.0f;
    }

/*	m_Params.Params.ChannelsCount	= 8;
    m_Params.UseChannelsCount		= false;
    m_Params.Params.SampleRate		= 48000;
    m_Params.UseSampleRate			= true;*/
}
//------------------------------------------------------------------------------
CgsAudioConformingFilter::~CgsAudioConformingFilter()
{
    FlushAll();
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioConformingFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsAudioConforming)) 
    {
        return GetInterface((IgsAudioConforming *) this, ppv);
    } 
    if (riid == __uuidof(IgsAudioConforming2)) 
    {
        return GetInterface((IgsAudioConforming2 *) this, ppv);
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
/*//------------------------------------------------------------------------------
//	Overridden to implement own pins
CBasePin *CgsAudioConformingFilter::GetPin(int n)
{
    HRESULT hr = S_OK;

    // Create an input pin if not already done

    if (m_pInput == NULL) {

        m_pInput = new CgsAudioConformingInputPin( NAME("TransForm input pin")
                                            , this        // Owner filter
                                            , &hr         // Result code
                                            , L"Input"    // Pin name
                                            );

        // Constructor for CTransInPlaceInputPin can't fail
        ASSERT(SUCCEEDED(hr));
    }

    // Create an output pin if not already done

    if (m_pInput != NULL && m_pOutput == NULL) {

        m_pOutput = new CgsAudioConformingOutputPin( NAME("TransForm output pin")
                                              , this       // Owner filter
                                              , &hr        // Result code
                                              , L"Output"  // Pin name
                                              );

        // a failed return code should delete the object

        ASSERT(SUCCEEDED(hr));
        if (m_pOutput == NULL) 
        {
            delete m_pInput;
            m_pInput = NULL;
        }
    }

    // Return the appropriate pin

    ASSERT (n>=0 && n<=1);
    if (n == 0) {
        return m_pInput;
    } else if (n==1) {
        return m_pOutput;
    } else {
        return NULL;
    }

}*/
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::CheckInputType(const CMediaType* mtIn)
{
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
                    if (pWFh->wBitsPerSample == 16 && (m_Params.AllowedInputFormats & bpsf16Integer)
                        || pWFh->wBitsPerSample == 8 && (m_Params.AllowedInputFormats & bpsf8Integer)
                        || pWFh->wBitsPerSample == 24 && (m_Params.AllowedInputFormats & bpsf24Integer)
                        || pWFh->wBitsPerSample == 32 && (m_Params.AllowedInputFormats & bpsf32Integer)
                        )
                    {
                        return S_OK;
                    }
                }
                else if (pWFh->wFormatTag == WAVE_FORMAT_IEEE_FLOAT
                    || (pWFh->wFormatTag == WAVE_FORMAT_EXTENSIBLE && pWFEh->SubFormat == MEDIASUBTYPE_IEEE_FLOAT))
                {
                    // float
                    if (pWFh->wBitsPerSample == 32 && (m_Params.AllowedInputFormats & bpsf32Float))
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
HRESULT CgsAudioConformingFilter::GetMediaType(int iPosition, CMediaType *pMediaType)
{
    // Is the input pin connected
    if (m_pInput && m_pInput->IsConnected() == FALSE) 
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
HRESULT CgsAudioConformingFilter::CheckTransform(const CMediaType* mtIn, const CMediaType* mtOut)
{
    CheckPointer(mtIn, E_POINTER);
    CheckPointer(mtOut, E_POINTER);


    //	Ask output pin about type changes
/*	if (m_State != State_Stopped && m_pOutput && m_pOutput->IsConnected())
    {
        IPin *pPin = m_pOutput->GetConnected();
        if (pPin)
        {
            return pPin->QueryAccept(mtIn);
        }
    }*/
    // try to find output type in our list
    if (*mtOut != m_OutMediaTypeBase
        && *mtOut != m_OutMediaTypeExt)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::DecideBufferSize(IMemAllocator * pAllocator, ALLOCATOR_PROPERTIES *pprop)
{
    CheckPointer(pAllocator, E_POINTER);
    CheckPointer(pprop, E_POINTER);
    
    HRESULT hr = S_OK;

    //	fill manually
    ALLOCATOR_PROPERTIES InProp;
    ZeroMemory(&InProp, sizeof(InProp));

    InProp.cbBuffer = (((__int64)m_OutputType.Format.wBitsPerSample / 8 * m_OutputType.Format.nSamplesPerSec * m_OutputType.Format.nChannels) * SAMPLE_LEN_MSEC / 1000 / 32 + 1)* 32;
    InProp.cBuffers = 4;
    InProp.cbAlign = ALLOCATORS_ALIGN;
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
HRESULT CgsAudioConformingFilter::SetMediaType(PIN_DIRECTION direction, const CMediaType *pmt)
{
    HRESULT hr = CTransformFilter::SetMediaType(direction, pmt);
    if (direction == PINDIR_INPUT)
    {
        TypeChanged();
    }
    else
    {
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::StartStreaming(void)
{
    #ifdef USE_PERF_COUNTERS
    m_PCounters.Clean();
    #endif
    //	reset start time
    FlushAll();

    HRESULT hr = CTransformFilter::StartStreaming();
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::StopStreaming(void)
{
    #ifdef USE_PERF_COUNTERS
    {
        TCHAR NameBuf[MAX_PATH];
        if (GetModuleFileName((HMODULE)g_hModule, NameBuf, MAX_PATH) != 0)
        {
            TCHAR FinalNameBuf[MAX_PATH] = L"";
            _stprintf_s(FinalNameBuf, MAX_PATH, L"%s.perflog.csv", NameBuf);
            m_PCounters.WriteCSVReportToFile(FinalNameBuf);
        }
        else
        {
            m_PCounters.WriteCSVReportToFile(L"\\Perflog.csv");
        }
    }
    #endif
    HRESULT hr = CTransformFilter::StopStreaming();
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::BeginFlush(void)
{
    HRESULT hr = CTransformFilter::BeginFlush();
    {
        //	lock streaming thread
        CAutoLock lock_2(&m_csReceive);
        FlushAll();
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::EndFlush(void)
{
    HRESULT hr = CTransformFilter::EndFlush();
    m_bEOSDelivered = false;
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::NewSegment(REFERENCE_TIME tStart, REFERENCE_TIME tStop, double dRate)
{
    m_tSegmentStart = tStart;
    m_tSegmentStop = tStop;
    return CTransformFilter::NewSegment(tStart, tStop, dRate);
}
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::EndOfStream(void)
{
    //	send remainder of buffer
    HRESULT hr = ProcessBuffer(true);

    hr = CTransformFilter::EndOfStream();
    m_bEOSDelivered = true;
    return hr;
}
//------------------------------------------------------------------------------
//	Here filter accumulate input samples(if needed), create output sample
//	And place item in delivery queue
//------------------------------------------------------------------------------
HRESULT CgsAudioConformingFilter::Receive(IMediaSample *pSample)
{
    //return CTransformFilter::Receive(pSample);
//	Beep(1000, 10);
    // If no output to deliver to then no point sending us data
    ASSERT (m_pOutput != NULL) ;

    //  Check for other streams and pass them on 
    AM_SAMPLE2_PROPERTIES * const pProps = m_pInput->SampleProps();

    if (pProps->dwStreamId != AM_STREAM_MEDIA) 
    {
        //	deliver as-is, without processing
        return m_pOutput->Deliver(pSample);
    }

    HRESULT hr;
    ASSERT(pSample);

    hr = m_pInput->CheckStreaming();
    if (hr != S_OK)
    {
        //	we are in flushing or else
        //	cannot continue
        return hr;
    }
    hr = Process(pSample);
    CHECK_HR(hr);

    return S_OK;
}
//------------------------------------------------------------------------------
//	Control interface methods
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::SetParams(gsAudioConformingParams *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_State != State_Stopped)
    {
        return VFW_E_WRONG_STATE;
    }
    //	validate parameters

    //	set
    AssignAudioConformingParams1to2(m_Params,*pParams);
    
    //	refresh workflow
    TypeChanged();


    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::SetParams2(gsAudioConformingParams2 *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_State != State_Stopped)
    {
        return VFW_E_WRONG_STATE;
    }
    //	validate parameters

    //	set
    m_Params = *pParams; 
    
    //	refresh workflow
    TypeChanged();


    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::GetParams(gsAudioConformingParams *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    AssignAudioConformingParams2to1(*pParams, m_Params); 
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::GetParams2(gsAudioConformingParams2 *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    *pParams = m_Params;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::GetMatrix(int OutChannelIndex, int InChannelIndex, float *pValue)
{
    CheckPointer(pValue, E_INVALIDARG);
    if (OutChannelIndex >= MAX_CHANNELS || InChannelIndex >= MAX_CHANNELS
        || OutChannelIndex < 0 || InChannelIndex < 0)
    {
        return E_INVALIDARG;
    }
    CAutoLock cParamslock(&m_ParamLock);

    *pValue = m_Mixer[InChannelIndex][OutChannelIndex];
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::SetMatrix(int OutChannelIndex, int InChannelIndex, float Value)
{
    if (OutChannelIndex >= MAX_CHANNELS || InChannelIndex >= MAX_CHANNELS
        || OutChannelIndex < 0 || InChannelIndex < 0)
    {
        return E_INVALIDARG;
    }
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_State != State_Stopped)
    {
        return VFW_E_WRONG_STATE;
    }
    //	validate parameters
    if (m_Params.MixerMode != mmCustom)
    {
        return E_INVALIDARG;
    }

    //	set
    m_Mixer[InChannelIndex][OutChannelIndex] = Value; 
    
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::GetInputAudioParams(gsAudioParams *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    if (!m_pInput || !m_pInput->IsConnected())
    {
        return VFW_E_NOT_CONNECTED;
    }
    pParams->ChannelsCount = m_InputType.Format.nChannels;
    pParams->SampleRate = m_InputType.Format.nSamplesPerSec;
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsAudioConformingFilter::GetInputAudioParams2(gsAudioParams2 *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    if (!m_pInput || !m_pInput->IsConnected())
    {
        return VFW_E_NOT_CONNECTED;
    }
    pParams->ChannelsCount = m_InputType.Format.nChannels;
    pParams->SampleRate = m_InputType.Format.nSamplesPerSec;
    pParams->Format = BitsToFormats(m_InputType.Format.wBitsPerSample, IsIntegerSample(m_InputType));
    return S_OK;
}
//------------------------------------------------------------------------------
// ISpecifyPropertyPages
//------------------------------------------------------------------------------
STDMETHODIMP CgsAudioConformingFilter::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsAudioConformingProp;
    return S_OK;
}
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsAudioConformingFilter::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsAudioConformingFilter;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsAudioConformingFilter::SizeMax()
{
    return sizeof(m_Params) + sizeof(m_Mixer);
}
//------------------------------------------------------------------------------
// Write our properties to the stream.
HRESULT CgsAudioConformingFilter::WriteToStream(IStream *pStream)
{
    CAutoLock cAutoLock(&m_ParamLock);
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    ULONG Written;
    hr = pStream->Write(&m_Params, sizeof(m_Params), &Written);
    if (FAILED(hr)) { return hr; }

    hr = pStream->Write(&m_Mixer, sizeof(m_Mixer), &Written);
    if (FAILED(hr)) { return hr; }

    return S_OK;
} 
//------------------------------------------------------------------------------
// Read our properties from the stream.
HRESULT CgsAudioConformingFilter::ReadFromStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    //	check version
    if (mPS_dwFileVersion != GetSoftwareVersion())
    {
        return S_FALSE;
    }
    //	read into temp vars
    ULONG Read;
    gsAudioConformingParams2 Var;

    hr = pStream->Read(&Var, sizeof(Var), &Read);
    if (FAILED(hr)) { return hr; }

    // set values via control interface
    hr = this->SetParams2(&Var);
    if (FAILED(hr)) { return hr; }

    {
        CAutoLock cParamslock(&m_ParamLock);
        CAutoLock cFilterState(&m_csFilter);
        hr = pStream->Read(m_Mixer, sizeof(m_Mixer), &Read);
        if (FAILED(hr)) { return hr; }

    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::FillWaveFromType(CMediaType *pMediaType, WAVEFORMATEXTENSIBLE *pWaveType)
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
HRESULT	CgsAudioConformingFilter::CreateOutputType()
{
    m_OutputType = m_InputType;
    if (m_Params.UseChannelsCount)
    {
        m_OutputType.Format.nChannels = m_Params.Params.ChannelsCount;
    }
    if (m_OutputType.Format.nChannels > MAX_CHANNELS)
    {
        m_OutputType.Format.nChannels = MAX_CHANNELS;
    }
    // set wBitsPerSample for output
    if (m_Params.UseFormat)
    {
        bool IsInteger = true;
        switch (m_Params.Params.Format)
        {
            case bpsf8Integer:	m_OutputType.Format.wBitsPerSample = 8; break;
            case bpsf16Integer:	m_OutputType.Format.wBitsPerSample = 16; break;
            case bpsf24Integer:	m_OutputType.Format.wBitsPerSample = 24; break;
            case bpsf32Integer:	m_OutputType.Format.wBitsPerSample = 32; break;
            case bpsf32Float:	m_OutputType.Format.wBitsPerSample = 32; IsInteger = false; break;
            default:			IsInteger = IsIntegerSample(m_InputType); break; // copy from input
        }
        // set type
        if (IsExt(m_OutputType))
        {
            m_OutputType.SubFormat = IsInteger ? MEDIASUBTYPE_PCM : MEDIASUBTYPE_IEEE_FLOAT;		
        }
        else
        {
            m_OutputType.Format.wFormatTag = IsInteger ? WAVE_FORMAT_PCM : WAVE_FORMAT_IEEE_FLOAT;
        }
    }

    m_OutputType.Format.nBlockAlign = m_OutputType.Format.nChannels * m_OutputType.Format.wBitsPerSample / 8;
    if (m_Params.UseSampleRate)
    {
        m_OutputType.Format.nSamplesPerSec = m_Params.Params.SampleRate;
    }
    if (m_OutputType.Format.nSamplesPerSec > MAX_FREQ)
    {
        m_OutputType.Format.nSamplesPerSec = MAX_FREQ;
    }
    m_OutputType.Format.nAvgBytesPerSec = m_OutputType.Format.nSamplesPerSec * m_OutputType.Format.nBlockAlign;

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::CreateMediaTypes(WAVEFORMATEXTENSIBLE *pWaveType, 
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
HRESULT	CgsAudioConformingFilter::FlushAll()
{
    //	free saved samples

    //	reset start time
    m_InputBuffer.Destroy();
    m_InputBuffer.ElementsPerSec	= m_InputType.Format.nSamplesPerSec * m_InputType.Format.nChannels;
    m_OutputBuffer.Destroy();
    m_OutputBuffer.ElementsPerSec	= m_OutputType.Format.nSamplesPerSec * m_OutputType.Format.nChannels;


    m_bDiscontSample = true;
    m_bAttachTypeToOutputSample = false;

    m_Buffers.Clear();
    m_ExcludedOffsetReadings = 0;

    for (int i = 0; i < m_DelayLines.Count(); i++)
    {
        if (m_DelayLines[i]->pBuffer && m_DelayLines[i]->ActualSize)
        {
            ippsZero_32f(m_DelayLines[i]->pBuffer, m_DelayLines[i]->ActualSize);
        }
    }

    m_tSegmentStop = -1;
    m_tSegmentStart = -1;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::TypeChanged()
{
    if (m_pInput && m_pInput->IsConnected())
    {
        HRESULT hr;
        hr = FillWaveFromType(&m_pInput->CurrentMediaType(), &m_InputType);
        CHECK_HR(hr);
        hr = CreateOutputType();
        CHECK_HR(hr);
        hr = CreateMediaTypes(&m_OutputType, &m_OutMediaTypeBase, &m_OutMediaTypeExt);
        CHECK_HR(hr);
        if (m_pOutput && m_pOutput->IsConnected() && m_State == State_Stopped)
        {
            //	Reconnect Output pin because our output format changed
            if (m_pOutput->CurrentMediaType() != m_OutMediaTypeBase
                && m_pOutput->CurrentMediaType() != m_OutMediaTypeExt)
            {
                hr = m_pGraph->Reconnect(m_pOutput);
            }
        }			

        //	prepare for resample
        int GCD = (int)GetGCD(m_InputType.Format.nSamplesPerSec, m_OutputType.Format.nSamplesPerSec);
        m_UpFactor = m_OutputType.Format.nSamplesPerSec / GCD;
        m_DownFactor = m_InputType.Format.nSamplesPerSec / GCD;

        //	allocate taps
        m_Taps.Destroy();
        int TapsNum = m_UpFactor * 2 - 1;
        m_Taps.Resize(TapsNum);
        m_Taps.ActualSize = TapsNum;
        ippsZero_32f(m_Taps.pBuffer, m_Taps.ActualSize); 

        //	init taps 
        m_OffsetReadings = 0;
        m_ExcludedOffsetReadings = 0;
        int L = m_UpFactor;

        if (m_OutputType.Format.nSamplesPerSec != m_InputType.Format.nSamplesPerSec)
        {
            #if USE_FIR_FILTER == 0
            //	with linear filter
            ippsVectorRamp_32f(m_Taps.pBuffer, m_UpFactor,
            1.0f / m_UpFactor, 1.0f / m_UpFactor);
            ippsVectorRamp_32f(m_Taps.pBuffer + m_UpFactor - 1, m_UpFactor,
            1.0f, -1.0f / m_UpFactor);
            m_OffsetReadings = m_UpFactor - m_DownFactor;
            #elif USE_FIR_FILTER == 1
            //	with kaiser window

            // properties of the antialiasing filter
            {
                float log10_rejection = -3.0f;
                float stopband_cutoff_f = 1.0f / (2.0f * max(m_UpFactor, m_DownFactor));
                float roll_off_width = stopband_cutoff_f / 10.0f;

                // determine filter length
                float rejection_dB = -20.0f * log10_rejection;
                L = int(ceil((rejection_dB - 8.0f) / (28.714f * roll_off_width)));
                m_Taps.Resize(2 * L + 1);
                m_Taps.ActualSize = m_Taps.Size;

                for (int t = -L; t <= L; t++)
                {
                    m_Taps.pBuffer[t + L] = 2 * m_UpFactor * stopband_cutoff_f * Sinc(2 * stopband_cutoff_f * t);

                }
                int Lh = m_Taps.ActualSize;


                //	multiply ideal lowpass filter on Kaiser window to get resample filter taps
                ippsWinKaiser_32f_I(m_Taps.pBuffer, m_Taps.ActualSize, rejection_dB); 
            }
            #endif
            {
                // pre and postpad filter response
                float nz_pre = floor((float)m_DownFactor - (L % m_DownFactor));
                
                int offset = int(floor((L + nz_pre) / m_DownFactor));
                m_OffsetReadings = offset - 1;
            }
        }

        // Set up delay line
        m_DelayLines.Clear();
        for (int i = 0; i < m_OutputType.Format.nChannels; i++)
        {
            m_DelayLines.SurelyGet(i)->Destroy();
            m_DelayLines[i]->Resize((m_Taps.ActualSize + m_UpFactor - 1) / m_UpFactor);
            m_DelayLines[i]->ActualSize = m_DelayLines[i]->Size;
            ippsZero_32f(m_DelayLines[i]->pBuffer, m_DelayLines[i]->ActualSize); 
        }

        m_OutReadingsPerSample = m_OutputType.Format.nSamplesPerSec * SAMPLE_LEN_MSEC / 1000;
        m_OutReadingsPerSample = (int)((double)m_OutReadingsPerSample / 8 + .5) * 8;
        //	align to 8
        m_MinInputReadingsForWork = m_OutReadingsPerSample 
                                    * m_InputType.Format.nSamplesPerSec / m_OutputType.Format.nSamplesPerSec;
        m_MinInputReadingsForWork = (int)((double)m_MinInputReadingsForWork / m_DownFactor + 0.5) * m_DownFactor;
        m_llTimeOffset = __int64((long double)m_OffsetReadings * NANO / m_OutputType.Format.nSamplesPerSec + 0.5);


        //	Init mixer matrix
        if (m_Params.MixerMode == mmAsIs)
        {
            memset(&m_Mixer, 0, sizeof(m_Mixer));
            for (int i = 0; i < MAX_CHANNELS; i++)
            {
                m_Mixer[i][i] = 1.0f;
            }
        }

        // set bitscount
        m_InputBuffer.ElementsPerSec	= m_InputType.Format.nSamplesPerSec * m_InputType.Format.nChannels;
        m_OutputBuffer.ElementsPerSec	= m_OutputType.Format.nSamplesPerSec * m_OutputType.Format.nChannels;

    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::SendDownstream()
{
    HRESULT hr;

    // Set up the output sample
    int BytesPerAudSample = (m_OutputType.Format.wBitsPerSample / 8);

    CComPtr<IMediaSample>	pOutSample;

    DWORD dwFlags = m_bDiscontSample ? AM_GBF_PREVFRAMESKIPPED : 0;

    // This will prevent the image renderer from switching us to DirectDraw
    // when we can't do it without skipping frames because we're not on a
    // keyframe.  If it really has to switch us, it still will, but then we
    // will have to wait for the next keyframe
    if (!(m_bAttachTypeToOutputSample)) 
    {
        dwFlags |= AM_GBF_NOTASYNCPOINT;
    }

    //	we cannot exceed sample size, so check buffer size and clip if needed

    int CurReadings = m_OutputBuffer.ActualSize;
    if (CurReadings > m_OutReadingsPerSample * m_OutputType.Format.nChannels)
    {
        CurReadings = m_OutReadingsPerSample * m_OutputType.Format.nChannels;
    }

    hr = m_pOutput->GetDeliveryBuffer(
             &pOutSample
             , NULL
             , NULL
             , dwFlags
         );
    CHECK_HR(hr);

    long BufSize = pOutSample->GetSize();
    if (BufSize < CurReadings * BytesPerAudSample)
    {
        CurReadings = (BufSize / BytesPerAudSample);
    }
    // round to channels number
    CurReadings = (CurReadings / m_OutputType.Format.nChannels) * m_OutputType.Format.nChannels; 	 // round to nChannels

    if (CurReadings == 0)
    {
        return S_FALSE;
    }

    hr = pOutSample->SetSyncPoint(TRUE);

    if (m_bDiscontSample) 
    {
        hr = pOutSample->SetDiscontinuity(TRUE);
        m_bSampleSkipped = FALSE;
    }
    m_bDiscontSample = false;

    if (m_bAttachTypeToOutputSample && m_pOutput && m_pOutput->IsConnected())
    {
        hr = pOutSample->SetMediaType(&m_pOutput->CurrentMediaType());
        m_bAttachTypeToOutputSample = false;
        CHECK_HR(hr);
    }

    BYTE *pDstBuffer  = 0;
    hr = pOutSample->GetPointer(&pDstBuffer);
    CHECK_HR(hr);
    hr = pOutSample->SetActualDataLength(CurReadings * BytesPerAudSample);

    IppStatus Stat = m_OutputBuffer.ExportBufferToBytes(pDstBuffer, CurReadings, 0, m_OutputType.Format.wBitsPerSample, IsIntegerSample(m_OutputType)); 


    __int64	llStart = m_OutputBuffer.Start;

    //	delete delivered part of buffer
    if (!m_OutputBuffer.Delete(CurReadings))
    {
        return E_FAIL;
    }
    __int64	llStop = m_OutputBuffer.Start;
    hr = pOutSample->SetTime(&llStart, &llStop);
    CHECK_HR(hr);
/*	#ifdef _DEBUG
    {
        TCHAR sz[100];
        _stprintf_s(sz, 100, TEXT("Start:%I64d, Dur:%I64d, size:%d%s\r\n"), 
                                llStart, m_OutputBuffer.Start - llStart, CurReadings * m_OutputBuffer.ElementSize(),
                                pOutSample->IsDiscontinuity() == S_OK ? TEXT(", Discont") : TEXT("")); 
        OutputDebugString(sz);
    }
    #endif*/
//	hr = pOutSample->SetMediaTime(NULL, NULL);
//	CHECK_HR(hr);

    pOutSample->SetPreroll(FALSE);

    //	Deliver Output sample
    hr = m_pOutput->Deliver(pOutSample);
    CHECK_HR(hr);


    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::Process(IMediaSample * pIn)
{
    HRESULT hr;

    //	check dynamic format changes

    CMediaType mtIn;
    AM_MEDIA_TYPE *pMT = NULL;
    hr = pIn->GetMediaType(&pMT);
    if (hr == S_OK && pMT)
    {
        //	Dynamic format change
        mtIn = *pMT;
        //	Inform input pin about type changes
        m_pInput->SetMediaType(&mtIn);
        DeleteMediaType(pMT);

        //	Inform output pin about type changes
        if (m_pOutput && m_pOutput->IsConnected())
        {
            //	may be already this type used?
            if (m_pOutput->CurrentMediaType() != m_OutMediaTypeExt
                && m_pOutput->CurrentMediaType() != m_OutMediaTypeBase)
            {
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
                    return E_FAIL;
                }
                //	set new media type of same kind
                hr = m_pOutput->SetMediaType(pNewOut);
                m_bAttachTypeToOutputSample = true;
            }
        }

    }

    //	Now this is real input format
    mtIn = m_pInput->CurrentMediaType();


    long SrcLen = pIn->GetActualDataLength();
    BYTE *pSrcBuffer  = 0;
    hr = pIn->GetPointer(&pSrcBuffer);
    CHECK_HR(hr);
    __int64	llInStart, llInStop;
    hr = pIn->GetTime(&llInStart, &llInStop); 
    CHECK_HR(hr);



    bool IsInputDiscont = pIn->IsDiscontinuity() == S_OK;

    #define MY_TIMES
    //	correct stop time
    //	Some filters provide trash in stop parameter
    __int64 llMyDur = __int64((long double)SrcLen * NANO / (m_InputType.Format.nBlockAlign * m_InputType.Format.nSamplesPerSec) + 0.5);
    #ifdef MY_TIMES
        //	and some  - trash in both times :(
        llInStart = IsInputDiscont ? llInStart : m_InputBuffer.Stop;
        llInStop = llInStart + llMyDur;
    #else
    if (_abs64(llMyDur - (llInStop - llInStart)) > 2)
    {
        llInStop = llInStart + llMyDur;
    }
    #endif

    // bug workaround for those source filters that does not send EOS after Segment Stop time
    if (m_tSegmentStop > 0 && llInStop >= (m_tSegmentStop - m_tSegmentStart))
    {
        // this is last sample, correct it's size to exactly requested length of segment
        __int64 llNewSampleStop = m_tSegmentStop - m_tSegmentStart;
        if (llNewSampleStop - llInStart > 0)
        {
            int NewSrcLen = long((llNewSampleStop - llInStart) * SrcLen / (llInStop - llInStart));
            //round up to m_InputType.Format.nBlockAlign
            NewSrcLen = (NewSrcLen / m_InputType.Format.nBlockAlign + 1) * m_InputType.Format.nBlockAlign;
            if (NewSrcLen > SrcLen)
            {
                NewSrcLen -= m_InputType.Format.nBlockAlign; 
            }
            SrcLen = NewSrcLen;
            llInStop = llNewSampleStop;
        }
        if (llInStart >= (m_tSegmentStop - m_tSegmentStart))
        {
            //send EOS
            if (!m_bEOSDelivered)
            {
                EndOfStream();
            }			
            return S_OK;
        }
    }

//	m_Worker.WaitDone();

    if (m_InputBuffer.ActualSize && m_InputBuffer.Stop != llInStart || pIn->IsDiscontinuity() == S_OK)
    {
        //	discontinue. Deliver current buffer as is
        hr = ProcessBuffer(true);
        CHECK_HR(hr);
        m_bDiscontSample = true;
    }
    bool bRet = m_InputBuffer.AppendBytes(pSrcBuffer, SrcLen, llInStart, llInStop, m_InputType.Format.wBitsPerSample, IsIntegerSample(m_InputType));
    if (!bRet)
    {
        return E_FAIL;
    }

    //	Check input buffer size
    if (m_InputBuffer.ActualSize < m_MinInputReadingsForWork * m_InputType.Format.nChannels)
    {
        //	buffer is not full, let's wait next sample
        return S_OK;
    }

    //	process buffer
//	m_Worker.BeginJob();
    hr = ProcessBuffer();
    CHECK_HR(hr);

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::ProcessBuffer(bool BottomsUp)
{
    HRESULT hr;
    CAudioBuffer32fUniversal *pSrcBuffer = &m_InputBuffer;

    if (!(m_InputType.Format.nChannels == m_OutputType.Format.nChannels
        && m_InputType.Format.nSamplesPerSec == m_OutputType.Format.nSamplesPerSec
        && m_InputType.Format.wBitsPerSample == m_OutputType.Format.wBitsPerSample
        && m_Params.MixerMode == mmAsIs)
        )
    {
        //	do transformations
        hr = TransformBuffer(BottomsUp);
        CHECK_HR(hr);

        pSrcBuffer = &m_TempBufferOut;
    }

    //	move to output buffer
    if (pSrcBuffer->ActualSize)
    {
        m_OutputBuffer.Append(*pSrcBuffer);
        pSrcBuffer->Empty();
    }

    hr = DeliverOutputBuffer(BottomsUp);
    CHECK_HR(hr);

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::DeliverOutputBuffer(bool BottomsUp)
{
    HRESULT hr = S_OK;
    int Remainder = BottomsUp ? 0 : m_OutReadingsPerSample * m_OutputType.Format.nChannels;
    while(hr == S_OK && m_OutputBuffer.ActualSize && m_OutputBuffer.ActualSize >= Remainder)
    {
        hr = SendDownstream(); //can return S_FALSE
        CHECK_HR(hr);
    }
    if (S_FALSE == hr && BottomsUp && m_OutputBuffer.ActualSize)
    {
        // we have to send whole buffer but cannot
        // just empty buffer
        m_OutputBuffer.Delete(m_OutputBuffer.ActualSize);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsAudioConformingFilter::TransformBuffer(bool BottomsUp)
{
    IppStatus Stat;
    int InChannels	= m_InputType.Format.nChannels;
    int OutChannels = m_OutputType.Format.nChannels;

    if (m_InputBuffer.ActualSize == 0 && !(BottomsUp && m_ExcludedOffsetReadings != 0))
    {
        return S_OK;
    }
    int iSrc = 0;
    CAudioBuffer32f *pSrc = m_Buffers.SurelyGet(iSrc);

    //	Check granularity - may be we cannot get whole buffer?
    int NumReadings = m_InputBuffer.ActualSize / InChannels;			//	number of reaidng in input buffer
    int NumValidReadings = NumReadings - NumReadings % m_DownFactor;	//	round up to next m_DownFactor readings
    int ValidSize = NumValidReadings * InChannels;						//	get number of elements that we can process
    int SizeToCopy = ValidSize;

    //	End of stream
    if (BottomsUp && m_OffsetReadings && m_DelayLines.Count())
    {
        //	append DelayLine->Size zeroes at end
        ValidSize = int((NumReadings + m_DelayLines[0]->ActualSize) / (double)m_DownFactor + 0.5) * m_DownFactor 
                    * InChannels;

        if (!pSrc->Resize(ValidSize))
        {	return E_FAIL; }

        SizeToCopy = m_InputBuffer.ActualSize;
        ippsZero_32f(pSrc->pBuffer + SizeToCopy, ValidSize - SizeToCopy); 
    }

    //	Convert to float =====================

    if (!pSrc->Resize(ValidSize)) {return E_FAIL;}

    if (SizeToCopy)
    {
        //Stat = m_InputBuffer.ConvertTo32f(pSrc->pBuffer, SizeToCopy);
        Stat = m_InputBuffer.CopyBufferTo(pSrc->pBuffer, SizeToCopy);
        if (Stat != ippStsNoErr) { return E_FAIL; }
    }
    pSrc->ActualSize = ValidSize;
    pSrc->CopyParams(m_InputBuffer);
    pSrc->Stop = pSrc->Start + (__int64)ValidSize * NANO / pSrc->ElementsPerSec;

    if (pSrc->ActualSize == 0)
    {
        return S_OK;
    }
    //	delete processed part of  input buffer
    m_InputBuffer.Delete(ValidSize);

    CAudioBuffer32f *pDst = m_Buffers.SurelyGet(iSrc + 1);
    pDst->CopyParams(*pSrc);

    //	Mix channels =====================
    if (InChannels != OutChannels || m_Params.MixerMode == mmCustom)
    {
        int NewActualSize = pSrc->ActualSize * OutChannels / InChannels;
        if (!pDst->Resize(NewActualSize)) {return E_FAIL;}
        pDst->ActualSize = NewActualSize;
        pDst->ElementsPerSec = m_InputType.Format.nSamplesPerSec * OutChannels;

        Stat = ippmMul_mm_32f(
                pSrc->pBuffer,							//	pSrc1
                InChannels * pSrc->ElementSizeBytes(),		//	src1Stride1	
                pSrc->ElementSizeBytes(),					//	src1Stride2
                InChannels,								//	src1Width
                pSrc->ActualSize / InChannels,			//	src1Height
                reinterpret_cast<Ipp32f *>(m_Mixer),	//	pSrc2
                MAX_CHANNELS * sizeof(Ipp32f),			//	src2Stride1
                sizeof(Ipp32f),							//	src2Stride2
                OutChannels,							//	src2Width
                InChannels,								//	src2Height
                pDst->pBuffer,							//	pDst
                OutChannels * pDst->ElementSizeBytes(),		//	dstStride1
                pDst->ElementSizeBytes()						//	dstStride2
                );
        if (Stat != ippStsNoErr) { return E_FAIL; }

        iSrc++;
        pSrc = m_Buffers.SurelyGet(iSrc);
    }

    //	Resample =====================
    if (m_InputType.Format.nSamplesPerSec != m_OutputType.Format.nSamplesPerSec)
    {
        //	We have to do FIR to resample buffer

        //	First make deinterlace
        int i;
        int ChannelSize = pSrc->ActualSize / OutChannels;
        for (i = 0; i < OutChannels; i++)
        {
            //	fill array of pointers on channels
            m_InterlaceBuffers.SurelyGet(i)->Resize(ChannelSize);
            m_ppChannels[i] = m_InterlaceBuffers[i]->pBuffer;
        }
        Stat = ippsDeinterleave_32f(pSrc->pBuffer, OutChannels, ChannelSize, m_ppChannels);

        //	Resample
        int	NumReadings = ChannelSize;
        int NumIters = NumReadings / m_DownFactor;

        int DstReadings = NumIters * m_UpFactor;
        int DstChannelSize = DstReadings;
        int DstSize = DstReadings * OutChannels;

        for (i = 0; i < OutChannels; i++)
        {
            m_InterlaceBuffers2.SurelyGet(i)->Resize(DstChannelSize);
            Stat = ippsFIRMR_Direct_32f(m_InterlaceBuffers[i]->pBuffer, 
                                        m_InterlaceBuffers2[i]->pBuffer,
                                        NumIters,	m_Taps.pBuffer, m_Taps.ActualSize,
                                        m_UpFactor, 0, m_DownFactor, 0, m_DelayLines[i]->pBuffer);

        }

        //	Now make interlace back
        pDst = m_Buffers.SurelyGet(iSrc + 1);
        pDst->CopyParams(*pSrc);
        pDst->ElementsPerSec = m_OutputType.Format.nSamplesPerSec * OutChannels;
        if (!pDst->Resize(DstSize)) {return E_FAIL;}
        pDst->ActualSize = DstSize;
        for (i = 0; i < OutChannels; i++)
        {
            //	fill array of pointers on channels
            m_ppChannels[i] = m_InterlaceBuffers2[i]->pBuffer;
        }
        Stat = ippsInterleave_32f((const Ipp32f **)m_ppChannels, OutChannels, 
                                DstChannelSize, pDst->pBuffer);
        if (Stat != ippStsNoErr) { return E_FAIL; }

        iSrc++;
        pSrc = m_Buffers.SurelyGet(iSrc);
    }

    //	Convert to integer =====================

    m_TempBufferOut.Clear();
    if (!m_TempBufferOut.Resize(pSrc->ActualSize)) {return E_FAIL;}

    if (!m_TempBufferOut.Copy(*pSrc)) { return E_FAIL; }
    m_TempBufferOut.CopyParams(*pSrc);
    m_TempBufferOut.ActualSize = pSrc->ActualSize;

    //	Remove extra readings in begin of stream created by FIR filter =====================
    if (m_OffsetReadings)
    {
        if (m_TempBufferOut.Start == 0 || m_ExcludedOffsetReadings < m_OffsetReadings)
        {
            __int64 llOldStart = m_TempBufferOut.Start;
            int NeedToExclude = m_OffsetReadings - m_ExcludedOffsetReadings;
            if (NeedToExclude > m_TempBufferOut.ActualSize / OutChannels)
            {
                //	we throw away whole current buffer
                //	and will delete some from next
                m_ExcludedOffsetReadings += m_TempBufferOut.ActualSize / OutChannels;
                m_TempBufferOut.Clear();
                m_TempBufferOut.Start = m_TempBufferOut.Stop = llOldStart;
            }
            else
            {
                //	we delete part of buffer start, rest will be passed further
                m_ExcludedOffsetReadings += NeedToExclude;
                m_TempBufferOut.Delete(NeedToExclude * OutChannels);
                m_TempBufferOut.Stop = pSrc->Stop - m_TempBufferOut.Start - llOldStart;
                m_TempBufferOut.Start = 0;
            }
        }
        else
        {
            //	in the middle of stream, just shift times
            m_TempBufferOut.Start	-= m_llTimeOffset;
            m_TempBufferOut.Stop	-= m_llTimeOffset;
        }
    }

    //	End of stream. 
    //	remove trails - restrict length to original length
    if (BottomsUp && m_OffsetReadings && (m_InputType.Format.nSamplesPerSec != m_OutputType.Format.nSamplesPerSec))
    {
        __int64	Numerator = m_TempBufferOut.Stop - m_TempBufferOut.Start;
        __int64	Denominator = m_TempBufferOut.ActualSize;
        m_TempBufferOut.Stop = m_InputBuffer.Stop;
        m_TempBufferOut.ActualSize = int(double((m_TempBufferOut.Stop - m_TempBufferOut.Start) * Denominator) / Numerator + 0.5);
        //	reset prepad excluding
        m_ExcludedOffsetReadings = 0;
    }
    return S_OK;
}
/*//------------------------------------------------------------------------------
//	CTransformWorker class definition
//------------------------------------------------------------------------------
HRESULT CTransformWorker::WorkerMethod()
{
    //	Call transform method implemented in parent filter
    HRESULT hr = m_pFilter->ProcessBuffer();  
    return hr;
}*/
//------------------------------------------------------------------------------