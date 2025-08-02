//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#include "FilterClass.h"
#include <Dvdmedia.h>
#include <intrin.h>
#include "Logger.h"
#include "DXUtils.h"
#define INITGUID
#include "KsDeckLinkMediaTypes.h"
#include <sstream>

extern WCHAR g_wszName[];
#define CHECK_HR(hr) if (FAILED(hr)) { LOG((_T("HR failed, hr=x%X, Line:%d"), hr, __LINE__));  return hr; }

#define ALLOCATORS_ALIGN	32
//	up to two input samples for each worker 
//	plus one for upstream filter 
#define INPUT_BUFFERS		((((CgsVideoConformingFilter*)m_pFilter)->m_WorkersCount) * 2 + 1)

//  logging support
extern CLogger g_Logger;
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}

#ifdef USE_PERF_COUNTERS
WCHAR *wzTransformCntr		= L"Transform";
WCHAR *wzFinalCopyCntr		= L"FinalCopy";
WCHAR *wzChangeSpeedCntr	= L"ChangeSpeed";
WCHAR *wzCropCntr			= L"Crop";
WCHAR *wzResizeCntr			= L"Resize";
WCHAR *wzResizeAllocateCntr	= L"ResizeAllocate";
WCHAR *wzResizeZeroMemoryCntr	= L"ResizeZeroMemory";
WCHAR *wzResizeCalculationsCntr	= L"ResizeCalculations";
WCHAR *wzDeinterlaceCntr	= L"Deinterlace";
WCHAR *wzOrderReverseCntr	= L"OrderReverse";
WCHAR *wzVerticalFlipCntr	= L"VerticalFlip";
WCHAR *wzFormatChangeToRGB24Cntr= L"FormatChangeToRGB24";
WCHAR *wzFormatChangeToYUY2Cntr	= L"FormatChangeToYUY2";
WCHAR *wzFormatChangeToYV12Cntr	= L"FormatChangeToYV12";
WCHAR *wzCheckSamplesForSpeedChangingCntr	= L"CheckSamplesForSpeedChanging";
WCHAR *wzFormatChangeFromYUY2ToRGB32Cntr = L"FormatChangeFromYUY2ToRGB32";
WCHAR *wzFormatChangeFromUYVYToRGB32Cntr = L"FormatChangeFromUYVYToRGB32";
WCHAR *wzFormatChangeFromRGB24ToRGB32Cntr = L"FormatChangeFromRGB24ToRGB32";
WCHAR *wzFormatChangeFromYV12ToRGB32Cntr = L"FormatChangeFromYV12ToRGB32";
WCHAR *wzFormatChangeFromHDYCToRGB32Cntr = L"FormatChangeFromHDYCToRGB32";
#endif
extern HANDLE	g_hModule;
extern int		g_MaxWorkersCount;
extern bool		g_bSaveParams;
extern bool		g_bLoadParams;
extern TCHAR	g_szIniFileName[MAX_PATH];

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
void MakeCoprime(int &A, int &B)
{
    int GCD = (int)GetGCD(A, B);
    A = A / GCD;
    B = B / GCD;
}
//------------------------------------------------------------------------------
//	Calculates length of intersection of two time segments
__inline __int64 GetCovering(__int64 SS, __int64 SE, __int64 TS, __int64 TE)
{
    return max(0, TE - TS - max(0, SS - TS) - max(0, TE - SE));
}
//------------------------------------------------------------------------------
//	Calculates alpha composition value for two covering values
__inline Ipp8u CalculateAlpha(__int64 Covering1, __int64 Covering2)
{
    if (!Covering1 && !Covering2)
    {
        return 0;
    }
    return (int)((double)Covering1 * 255 / (Covering1 + Covering2) + 0.5);
}
//------------------------------------------------------------------------------
//	CgsVideoConformingOutputPin class
//------------------------------------------------------------------------------
CgsVideoConformingOutputPin::CgsVideoConformingOutputPin(TCHAR *pObjectName,
                            CTransformFilter *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName) 
: CTransformOutputPin(pObjectName, pFilter, phr, pName),
m_pOutputQueue(NULL)
{
}
//------------------------------------------------------------------------------
CgsVideoConformingOutputPin::~CgsVideoConformingOutputPin()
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
HRESULT CgsVideoConformingOutputPin::Active()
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
        m_pOutputQueue = new(nothrow) CDeliveryQueue(m_Connected, &hr, (CgsVideoConformingFilter *)m_pFilter);
        if(m_pOutputQueue == NULL)
        {
            LOG((_T("[%08X] New CDeliveryQueue failed. m_pOutputQueue=%p, hr=x%X. Line:%d"), this, m_pOutputQueue, hr, __LINE__));
            return E_OUTOFMEMORY;
        }
        // Make sure that the constructor did not return any error
        if(FAILED(hr))
        {
            LOG((_T("[%08X] New CDeliveryQueue failed. m_pOutputQueue=%p, hr=x%X. Line:%d"), this, m_pOutputQueue, hr, __LINE__));
            delete m_pOutputQueue;
            m_pOutputQueue = NULL;
            return hr;
        }
    }

    // Pass the call on to the base class
    hr = CTransformOutputPin::Active();
    LOG((_T("[%08X] CgsVideoConformingOutputPin::Active. hr:x%X. Line:%d"), this, hr, __LINE__));
    return hr;
} 
//------------------------------------------------------------------------------
// This is called when we stop streaming
// We delete the output queue at this time
//
HRESULT CgsVideoConformingOutputPin::Inactive()
{
    CAutoLock lock_it(m_pLock);

    // Delete the output queus associated with the pin.
    if(m_pOutputQueue)
    {
        delete m_pOutputQueue;
        m_pOutputQueue = NULL;
    }

    HRESULT hr = CTransformOutputPin::Inactive();
    LOG((_T("[%08X] CgsVideoConformingOutputPin::Inactive. hr:x%X. Line:%d"), this, hr, __LINE__));
    return hr;
} 
//------------------------------------------------------------------------------
//	This sample delivered without processing
//	Usually we do not use this method
HRESULT CgsVideoConformingOutputPin::Deliver(IMediaSample *pMediaSample)
{
    CheckPointer(pMediaSample, E_POINTER);

    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }

    HRESULT hr = m_pOutputQueue->Receive(pMediaSample, NULL);
    return hr;
} 
//------------------------------------------------------------------------------
//	Our filter uses this method to initialize sample processing and delivering
HRESULT CgsVideoConformingOutputPin::Deliver(IMediaSample *pMediaSample, CWorkerParams *pParams)
{
    CheckPointer(pMediaSample, E_POINTER);

    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
    {
        return NOERROR;
    }

    HRESULT hr = m_pOutputQueue->Receive(pMediaSample, pParams);
    return hr;
} 
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingOutputPin::DeliverEndOfStream()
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
HRESULT CgsVideoConformingOutputPin::DeliverBeginFlush()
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
HRESULT CgsVideoConformingOutputPin::DeliverEndFlush()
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
HRESULT CgsVideoConformingOutputPin::DeliverNewSegment(REFERENCE_TIME tStart, 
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
} 
//------------------------------------------------------------------------------
//	CgsVideoConformingInputPin class
//------------------------------------------------------------------------------
CgsVideoConformingInputPin::CgsVideoConformingInputPin(TCHAR *pObjectName,
                            CTransformFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName) 
: CTransformInputPin(pObjectName, pFilter, phr, pName)
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVideoConformingInputPin::NotifyAllocator(IMemAllocator *pAllocator,
                                 BOOL bReadOnly)
{
    ALLOCATOR_PROPERTIES Props;
    ALLOCATOR_PROPERTIES Actual;
    if (SUCCEEDED(pAllocator->GetProperties(&Props)))
    {
        //	Apply our allocator requirements
        if (Props.cbAlign < ALLOCATORS_ALIGN || Props.cBuffers < INPUT_BUFFERS)
        {
            Props.cBuffers	= max(Props.cBuffers, INPUT_BUFFERS);
            Props.cbAlign	= max(Props.cbAlign, ALLOCATORS_ALIGN);
            pAllocator->SetProperties(&Props, &Actual);
        }

    }
    return CTransformInputPin::NotifyAllocator(pAllocator, bReadOnly);
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVideoConformingInputPin::GetAllocatorRequirements(ALLOCATOR_PROPERTIES *pProps)
{
    CheckPointer(pProps, E_POINTER);
    if (FAILED(CTransformInputPin::GetAllocatorRequirements(pProps)))
    {
        ZeroMemory(pProps, sizeof(*pProps));
    }
    //	Tell our allocator requirements
    pProps->cBuffers	= max(pProps->cBuffers, INPUT_BUFFERS);
    pProps->cbAlign		= max(pProps->cbAlign, ALLOCATORS_ALIGN);
    return S_OK;
}
//------------------------------------------------------------------------------
//	CgsVideoConformingFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsVideoConformingFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsVideoConformingFilter *pFilter = new(nothrow) CgsVideoConformingFilter((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        LOG((_T("New CgsVideoConformingFilter failed. pFilter=%p, hr=x%X, Line:%d"), pFilter, *phr, __LINE__));
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsVideoConformingFilter::CgsVideoConformingFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CTransformFilter(Name, pUnk, CLSID_gsVideoConformingFilter),
CPersistStream(pUnk, NULL)
{
    ZeroMemory(&m_RealInputVideoParams, sizeof(m_RealInputVideoParams));
    ZeroMemory(&m_InputVideoParams, sizeof(m_InputVideoParams));
    ZeroMemory(&m_OutputVideoParams, sizeof(m_OutputVideoParams));
    ZeroMemory(&m_Params, sizeof(m_Params));
    ZeroMemory(&m_InputForcingParams, sizeof(m_InputForcingParams));
    m_Params.UseVideoInfo2			= true;
    m_Params.EnableRGB32Output		= true;
    m_Params.EnableRGB24Output		= true;
    m_Params.EnableYV12Output		= true;
    m_Params.EnableYUY2Output		= true;
    m_Params.ResizeMethod			= rmInscribe;
    m_Params.ResizeAlgorithm		= raLanczos;
    m_Params.DeinterlaceAlgorithm	= daCAVT;
    m_Params.SpeedChangeAlgorithm	= saBlend;
    
    m_AllowedInputFormats			= (int)ifRGB32;
    
    //	get CPU cores number

    SYSTEM_INFO SysInfo;
    GetSystemInfo(&SysInfo);
    LOG((_T("[%08X] GetSystemInfo. dwNumberOfProcessors:%d, dwActiveProcessorMask:x%08X. Line:%d"), this, SysInfo.dwNumberOfProcessors, SysInfo.dwActiveProcessorMask, __LINE__));
    int nLogicalProcessors = SysInfo.dwNumberOfProcessors;

    if (nLogicalProcessors < 1)
    {
        nLogicalProcessors = 1;
    }
    m_WorkersCount = nLogicalProcessors;
    #ifdef USE_PERF_COUNTERS
        m_WorkersCount = 1;
    #endif

    //	apply restriction
    if (m_WorkersCount > g_MaxWorkersCount)
    {
        m_WorkersCount = g_MaxWorkersCount;
    }


    //	emulate 
    //nLogicalProcessors = 32;
    LOG((_T("[%08X] Constructor. Workers count:%d, Line:%d"), this, m_WorkersCount, __LINE__));



    if (g_bLoadParams)
    {
        // convert string to struct
        int Version = GetPrivateProfileInt(TEXT("Params"), TEXT("Version"), 0 , g_szIniFileName);
        if (Version == 1)
        {
            const int StrLen = sizeof(m_Params) * 2;
            char szStr[StrLen + 1];
            int ReadBytes = GetPrivateProfileStringA("Params", "ConformingParams", "", szStr, StrLen + 1, CreateString(g_szIniFileName).c_str());
            if (ReadBytes == StrLen)
            {
                char *ptrStruct = (char *)&m_Params;
                char *ptrStr = szStr;
                for (int i = 0; i < StrLen / 2; i++)
                {
                    int iVal;
                    sscanf_s(ptrStr, "%02X", &iVal);
                    *ptrStruct = (char)iVal;
                    ptrStruct++;
                    ptrStr += 2;
                }
            }

        }
    }

}
//------------------------------------------------------------------------------
CgsVideoConformingFilter::~CgsVideoConformingFilter()
{
    m_StoredSample1.pSample = NULL;
    m_StoredSample2.pSample = NULL;
    m_OutputMediaTypesList.Clear();
    LOG((_T("[%08X] Destructor. Line:%d"), this, __LINE__));
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVideoConformingFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsVideoConforming)) 
    {
        return GetInterface((IgsVideoConforming *) this, ppv);
    } 
    if (riid == __uuidof(IgsVideoConforming2)) 
    {
        return GetInterface((IgsVideoConforming2 *) this, ppv);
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
HRESULT CgsVideoConformingFilter::CheckInputType(const CMediaType* mtIn)
{
    if (m_pInput && m_pInput->IsConnected() && m_pInput->CurrentMediaType() == *mtIn)
    {
        //	we already connected with this media type
        return S_OK;
    }

    //	we does not support dynamic format changes
    if (m_pOutput && m_pOutput->IsConnected() == TRUE) 
    {
//		return VFW_E_ALREADY_CONNECTED;
    }

    if (mtIn->majortype == MEDIATYPE_Video)
    {
        //	Only allowed for input formats
        if ((m_AllowedInputFormats & (int)ifRGB32) &&  mtIn->subtype == MEDIASUBTYPE_RGB32
            || (m_AllowedInputFormats & (int)ifRGB24) &&  mtIn->subtype == MEDIASUBTYPE_RGB24
            || (m_AllowedInputFormats & (int)ifYUY2) &&  mtIn->subtype == MEDIASUBTYPE_YUY2
            || (m_AllowedInputFormats & (int)ifUYVY) &&  mtIn->subtype == MEDIASUBTYPE_UYVY
            || (m_AllowedInputFormats & (int)ifYV12) &&  mtIn->subtype == MEDIASUBTYPE_YV12
            || (m_AllowedInputFormats & (int)ifHDYC) &&  mtIn->subtype == BMD_MEDIASUBTYPE_HDYC
            )
        {
            if (mtIn->cbFormat && mtIn->pbFormat)
            {
                BITMAPINFOHEADER *pBmih = 0;
                if (mtIn->formattype == FORMAT_VideoInfo2)
                {
                    VIDEOINFOHEADER2 *pVih = (VIDEOINFOHEADER2 *)mtIn->pbFormat;
                    pBmih = &pVih->bmiHeader;
                }
                if (mtIn->formattype == FORMAT_VideoInfo)
                {
                    VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)mtIn->pbFormat;
                    pBmih = &pVih->bmiHeader;
                }
                if (pBmih)
                {
                    return S_OK;
                }
            }
        }
    }
    return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::GetMediaType(int iPosition, CMediaType *pMediaType)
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

    if (iPosition >= m_OutputMediaTypesList.Count())
    {
        return VFW_S_NO_MORE_ITEMS;
    }
    // copy from list to target
    *pMediaType	= *m_OutputMediaTypesList[iPosition];
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::CheckTransform(const CMediaType* mtIn, const CMediaType* mtOut)
{
    CheckPointer(mtIn, E_POINTER);
    CheckPointer(mtOut, E_POINTER);

    HRESULT hr = S_OK;

//	LOG((_T("CheckTransform. Out type:\r\n %s"), PrintMediaType(mtOut)));

    // try to find output type in our list
    int i;
    for (i = 0; i < m_OutputMediaTypesList.Count(); i++)
    {
        if (*m_OutputMediaTypesList[i] == *mtOut)
        {
//			LOG((_T("CheckTransform. Found same type in our list. Return S_OK. Line:%d"), __LINE__));
            return S_OK;
        }

        //	May be this is VMR?
        if (mtOut->majortype == m_OutputMediaTypesList[i]->majortype
            && mtOut->subtype == m_OutputMediaTypesList[i]->subtype
            && mtOut->formattype == m_OutputMediaTypesList[i]->formattype
            && mtOut->cbFormat && mtOut->pbFormat)
        {
            BITMAPINFOHEADER *pBmih = 0;
            VIDEOINFOHEADER2 *pVih2 = 0;
            VIDEOINFOHEADER *pVih	= 0;
            int RealWidth = 0;

            if (mtOut->formattype == FORMAT_VideoInfo2)
            {
                pVih2 = (VIDEOINFOHEADER2 *)mtOut->pbFormat;
                pBmih = &pVih2->bmiHeader;
                RealWidth = pVih2->rcSource.right;
            }
            if (mtOut->formattype == FORMAT_VideoInfo)
            {
                pVih = (VIDEOINFOHEADER *)mtOut->pbFormat;
                pBmih = &pVih->bmiHeader;
                RealWidth = pVih->rcSource.right;
            }
            if (pBmih)
            {
                if (pBmih->biHeight < 0)
                {
                    if (RealWidth == 0)
                    {
                        RealWidth = pBmih->biWidth;
                    }
                    if (abs(pBmih->biHeight) == m_OutputVideoParams.Height
                        && RealWidth == m_OutputVideoParams.Width)
                    {
//						LOG((_T("CheckTransform. Return S_OK. Line:%d"), __LINE__));
                        return S_OK;
                    }
                }	
            }
        }
    }
//	LOG((_T("CheckTransform. Return VFW_E_TYPE_NOT_ACCEPTED. Line:%d"), __LINE__));
    return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
//	Uses m_OutputVideoParams
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::DecideBufferSize(IMemAllocator * pAllocator, ALLOCATOR_PROPERTIES *pprop)
{
    CheckPointer(pAllocator, E_POINTER);
    CheckPointer(pprop, E_POINTER);
    LOG((_T("[%08X] CgsVideoConformingFilter::DecideBufferSize. Begin. Line:%d"), this, __LINE__));
    
    HRESULT hr = S_OK;

    //	fill manually
    ALLOCATOR_PROPERTIES InProp;
    ZeroMemory(&InProp, sizeof(InProp));

    InProp.cbBuffer = m_OutputVideoParams.Width * m_OutputVideoParams.Height * 4; //RGB32
    //	one sample in each worker, one ready - delivered downstream
    //	and one - for next sample preparing
    InProp.cBuffers = m_WorkersCount + 2;
    InProp.cbAlign = ALLOCATORS_ALIGN;
    InProp.cbPrefix = 0;

    //	select max values
    if (pprop)
    {
        InProp.cBuffers = max (pprop->cBuffers, InProp.cBuffers);
        InProp.cbBuffer = max (pprop->cbBuffer, InProp.cbBuffer);
        InProp.cbPrefix = max (pprop->cbPrefix, InProp.cbPrefix);
        InProp.cbAlign = max (pprop->cbAlign, InProp.cbAlign);
    }
    
    // Set allocator properties.
    ALLOCATOR_PROPERTIES Actual;
    hr = pAllocator->SetProperties(&InProp, &Actual);
    if (hr == VFW_E_BADALIGN)
    {
        InProp.cbAlign = max (pprop->cbAlign, 1);
        hr = pAllocator->SetProperties(&InProp, &Actual);
    }
    if (FAILED(hr)) 
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::DecideBufferSize. SetProperties failed hr:0x%08X. cBuffers:%d, size:%d. Line:%d"), this, hr, InProp.cBuffers, InProp.cbBuffer, __LINE__));
        return hr;
    }
    // Even when it succeeds, check the actual result.
    if (InProp.cbBuffer > Actual.cbBuffer) 
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::DecideBufferSize. SetProperties failed. cbBuffer:%d, Actual.cbBuffer:%d. Line:%d"), this, InProp.cbBuffer, Actual.cbBuffer, __LINE__));
        return E_FAIL;
    }
    LOG((_T("[%08X] CgsVideoConformingFilter::DecideBufferSize. cBuffers:%d, size:%d. Line:%d"), this, Actual.cBuffers, Actual.cbBuffer, __LINE__));
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::CompleteConnect(PIN_DIRECTION direction, IPin *pReceivePin)
{
    HRESULT hr = CTransformFilter::CompleteConnect(direction, pReceivePin);
    RebuildAllParamsAndTypes();
    m_llOurSampleStart = 0;
    LOG((_T("[%08X] CgsVideoConformingFilter::CompleteConnect. hr:x%X. Line:%d"), this, hr, __LINE__));
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::SetMediaType(PIN_DIRECTION direction, const CMediaType *pmt)
{
    HRESULT hr = CTransformFilter::SetMediaType(direction, pmt);
    RebuildAllParamsAndTypes();
    if (direction == PINDIR_INPUT)
    {
        if (m_pOutput && m_pOutput->IsConnected())
        {
            HRESULT hr = m_pGraph->Reconnect(m_pOutput);
            CHECK_HR(hr);
        }	
    }
    //m_llOurSampleStart = 0;
    LOG((_T("[%08X] CgsVideoConformingFilter::SetMediaType. hr:x%X. Line:%d"), this, hr, __LINE__));
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::StartStreaming(void)
{
    #ifdef USE_PERF_COUNTERS
    m_PCounters.Clean();
    #endif
    //	reset start time
    m_llOurSampleStart = 0;
    HRESULT hr = CTransformFilter::StartStreaming();
    LOG((_T("[%08X] CgsVideoConformingFilter::StartStreaming. hr:x%X. Line:%d"), this, hr, __LINE__));
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::StopStreaming(void)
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
    LOG((_T("[%08X] CgsVideoConformingFilter::StopStreaming. hr:x%X. Line:%d"), this, hr, __LINE__));
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::BeginFlush(void)
{
    HRESULT hr = CTransformFilter::BeginFlush();
    {
        //	lock streaming thread
        CAutoLock lock_2(&m_csReceive);
        //	free saved samples
        m_StoredSample1.pSample = NULL;
        m_StoredSample2.pSample = NULL;
        //	reset start time
        m_llOurSampleStart = 0;
    }
    LOG((_T("[%08X] CgsVideoConformingFilter::BeginFlush. hr=x%X, Line:%d"), this, hr, __LINE__));
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::EndFlush(void)
{
    HRESULT hr = CTransformFilter::EndFlush();
    LOG((_T("[%08X] CgsVideoConformingFilter::EndFlush. hr=x%X, Line:%d"), this, hr, __LINE__));
    m_bEOSDelivered = false;
    return hr;
}
//------------------------------------------------------------------------------
//	Here filter accumulate input samples(if needed), create output sample
//	And place item in delivery queue
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::Receive(IMediaSample *pSample)
{
    if (g_Logger.IsActive() && pSample)
    {
        LONGLONG Start = -1, Stop = -1;
        pSample->GetTime(&Start, &Stop);
        LOG((_T("[%08X] CgsVideoConformingFilter::Receive. begin. pSample=%p, %g[%g] msec, Line:%d"), this, pSample, 
            double((long double)Start / 10000), double((long double)(Stop - Start) / 10000),
            __LINE__));
    }

    // If no output to deliver to then no point sending us data
    ASSERT (m_pOutput != NULL) ;

    //  Check for other streams and pass them on 
    AM_SAMPLE2_PROPERTIES * const pProps = m_pInput->SampleProps();

    if (pProps->dwStreamId != AM_STREAM_MEDIA) 
    {
        //	deliver as-is, without processing
        LOG((_T("[%08X] CgsVideoConformingFilter::Receive. deliver as-is, exit. Line:%d"), this, __LINE__));
        return m_pOutput->Deliver(pSample);
    }
    HRESULT hr;
    ASSERT(pSample);
    IMediaSample * pOutSample;

    do
    {
        hr = m_pInput->CheckStreaming();
        if (hr != S_OK)
        {
            //	we are in flushing or else
            //	cannot continue
            LOG((_T("[%08X] CgsVideoConformingFilter::Receive. exit because flushing. Line:%d"), this, __LINE__));
            return hr;
        }
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzCheckSamplesForSpeedChangingCntr);
        #endif
        //	Check current, stored and output samples times and decide what to do
        hr = CheckSamplesForSpeedChanging(pSample);
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzCheckSamplesForSpeedChangingCntr);
        #endif
        CHECK_HR(hr)
        if (hr == S_FALSE)
        {
            //	we cannot output sample - need in another input sample
            break;
        }
        // otherwise hr == S_OK and we can produce output sample

        // Set up the output sample
        hr = InitializeOutputSample(pSample, &pOutSample);
        CHECK_HR(hr)

        //	Check, may be downstream filter changed mediatype?
        {
            CMediaType mtOut;
            AM_MEDIA_TYPE *pMT = NULL;
            hr = pOutSample->GetMediaType(&pMT);
            if (hr == S_OK && pMT)
            {
                //	Dynamic format change
                mtOut = *pMT;
                DeleteMediaType(pMT);
                //	Inform output pin about type changes
                m_pOutput->SetMediaType(&mtOut);
            }
        }

        if (m_bDoSpeedChanging)
        {
            //	set output sample times
            hr = pOutSample->SetTime(&m_llOurSampleStart, &m_llOurSampleStop); 
            m_llOurSampleStart = m_llOurSampleStop;
            CHECK_HR(hr);
        }

        // bug workaround for those source filters that do not send EOS after Segment Stop time
        CgsVideoConformingInputPin *pMyInPin = (CgsVideoConformingInputPin*)m_pInput;
        if (pMyInPin->GetStop()
            && (pMyInPin->GetStop() - pMyInPin->GetStart()) <= (m_llOurSampleStart - m_OutputVideoParams.FrameDuration))
        {
            // we are after stop position, so send EOS
            if (!m_bEOSDelivered)
            {
                hr = ((CgsVideoConformingOutputPin*)m_pOutput)->DeliverEndOfStream();
                LOG((_T("[%08X] CgsVideoConformingFilter::Receive. EOS sent because we are pass Stop time. Line:%d"), this, __LINE__));
            }
            pOutSample->Release();
            break;
        } 

        {
            //	process and deliver in separate thread
            CWorkerParams WParams;

            WParams.pInSamplePrev		= m_StoredSample1;
            WParams.pInSample			= m_StoredSample2;
            if (m_StoredSample2.pSample == NULL)
            {
                WParams.pInSample.pSample = pSample;	
            }
            WParams.pOutSample.pSample	= pOutSample;
            WParams.pOutSample.Start	= m_llOurSampleStart - m_OutputVideoParams.FrameDuration;
            WParams.pOutSample.Stop		= m_llOurSampleStart;
            WParams.InputVideoParams	= m_InputVideoParams;
            WParams.OutputVideoParams	= m_OutputVideoParams;
            WParams.OutputSubtype		= m_pOutput->CurrentMediaType().subtype;
            WParams.OutputStridePixels	= GetStrideInPixels(m_pOutput->CurrentMediaType());
            hr = ((CgsVideoConformingOutputPin*)m_pOutput)->Deliver(pOutSample, &WParams);
        }

        // release the output buffer. If the connected pin still needs it,
        // it will have addrefed it itself.
        pOutSample->Release();
        CHECK_HR(hr)
        
        //	now goto loop start if m_bDoSpeedChanging == true
    }
    while(m_bDoSpeedChanging);

    LOG((_T("[%08X] CgsVideoConformingFilter::Receive. exit. pSample=%p, Line:%d"), this, pSample, __LINE__));

    return S_OK;
}
//------------------------------------------------------------------------------
//	Check current, stored and output samples times and decide what to do
//	return S_OK if we can go ahead and call Transform
//	or S_FALSE if we need in another input sample (only if speed changing is active)
HRESULT CgsVideoConformingFilter::CheckSamplesForSpeedChanging(IMediaSample * pIn)
{
    CheckPointer(pIn, E_INVALIDARG);
    HRESULT hr;

    if (m_bDoSpeedChanging)
    {
            // Save current sample
            m_StoredSample2.pSample = pIn;

            hr = m_StoredSample2.pSample->GetTime(&m_StoredSample2.Start, &m_StoredSample2.Stop);
            CHECK_HR(hr);

            m_llOurSampleStop = m_llOurSampleStart + m_OutputVideoParams.FrameDuration;

            if (m_StoredSample1.pSample == NULL)
            {
                // we need two samples
                m_StoredSample1 = m_StoredSample2;
                m_StoredSample2.pSample = NULL;
                return S_FALSE;
            }

            // Correct times
            if (m_StoredSample1.Start > m_llOurSampleStart)
            {
                //	first sample begin later then point we are now
                //	so suggest it begin now
                m_StoredSample1.Start = m_llOurSampleStart;
            }
            if (m_StoredSample2.Start >= m_StoredSample1.Start)
            {
                //	we suggest that sample are consecutive
                m_StoredSample1.Stop = m_StoredSample2.Start;
            }

            if (m_StoredSample1.Stop <= m_llOurSampleStart)
            {
                // rotate saved samples and wait next
                m_StoredSample1 = m_StoredSample2;
                m_StoredSample2.pSample = NULL;
                return S_FALSE;
            }

    }
    return S_OK;
}
//------------------------------------------------------------------------------
//	Main transform method
//	It called by tranform workers
HRESULT CgsVideoConformingFilter::DoTransform(CWorkerParams *pParams, CTransformVariables *pVars)
{
    CheckPointer(pParams, E_POINTER);
    CheckPointer(pVars, E_POINTER);

    if ((!pParams->pInSamplePrev.pSample && m_bDoSpeedChanging) 
        || !pParams->pInSample.pSample || !pParams->pOutSample.pSample
        )
    {
        return E_INVALIDARG;
    }

    IMediaSample *pIn1	= pParams->pInSamplePrev.pSample;
    IMediaSample *pIn	= pParams->pInSample.pSample; 
    IMediaSample *pOut	= pParams->pOutSample.pSample;
    HRESULT hr;

    // set source image
    hr = ConnectImageToSample(*pVars->pCacheImages.SurelyGet(0), *pIn, pParams->InputVideoParams); 
    CHECK_HR(hr);

    //	We use pVars->Images objects as temporary buffers
    //	They are empty at first iteration but are ready at second
    //	So we do not do reallocations
    //	These two indexes points to source and target buffers for each processing method
    int SrcIndex = 0;
    int TargetIndex = 1;

    //	if source format is not RGB32, change it
    ConvertToRGB32IfNeeded(m_pInput->CurrentMediaType().subtype, SrcIndex, TargetIndex, pVars);

    //	FPS change 
    if (m_bDoSpeedChanging)
    {
        //	we need two input sample here so:
        //	... move target index
        int Src1Index = TargetIndex;
        TargetIndex++;
        //	... connect second source sample
        hr = ConnectImageToSample(*pVars->pCacheImages.SurelyGet(Src1Index), *pIn1, pParams->InputVideoParams); 
        CHECK_HR(hr);
        //	if source 2 format is not RGB32, change it
        ConvertToRGB32IfNeeded(m_pInput->CurrentMediaType().subtype, Src1Index, TargetIndex, pVars);

        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzChangeSpeedCntr);
        #endif
        if (m_Params.SpeedChangeAlgorithm == saDropNCopy)
        {
            //	copy whole nearest frame
            __int64 Covering = GetCovering(pParams->pInSamplePrev.Start, pParams->pInSample.Start, pParams->pOutSample.Start, pParams->pOutSample.Stop);
            int OurSrcIndex = (double)Covering / pParams->OutputVideoParams.FrameDuration > 0.5 ? Src1Index : SrcIndex;
            hr = MakeCopy(*pVars->pCacheImages.SurelyGet(OurSrcIndex), *pVars->pCacheImages.SurelyGet(TargetIndex), pVars->pCacheImages.SurelyGet(OurSrcIndex)->StepBytes);
        }
        else
        {
            hr = MakeChangeSpeed(*pVars->pCacheImages.SurelyGet(Src1Index), *pVars->pCacheImages.SurelyGet(SrcIndex), *pVars->pCacheImages.SurelyGet(TargetIndex),
                                pParams->OutputVideoParams, pVars->DeinterlaceSrcTempImage, 
                                pParams->pInSamplePrev.Start, pParams->pInSample.Start, pParams->pOutSample.Start); 
        }
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzChangeSpeedCntr);
        #endif
        CHECK_HR(hr);
        //	move indexes
        SrcIndex = TargetIndex;
        TargetIndex++;
    }

    //	reverse fields order
    bool bOrderReverse = pVars->pCacheImages.SurelyGet(SrcIndex)->Params.Interlaced && pParams->OutputVideoParams.Interlaced
                        && pParams->OutputVideoParams.TopFieldFirst != pVars->pCacheImages.SurelyGet(SrcIndex)->Params.TopFieldFirst;
    if (bOrderReverse)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzOrderReverseCntr);
        #endif
        hr = MakeOrderReverse(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzOrderReverseCntr);
        #endif
        CHECK_HR(hr);

    }

    //	deinterlace
    bool bDoDeinterlace = pVars->pCacheImages.SurelyGet(SrcIndex)->Params.Interlaced && !pParams->OutputVideoParams.Interlaced;
    if (bDoDeinterlace)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzDeinterlaceCntr);
        #endif
        hr = MakeDeinterlace(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzDeinterlaceCntr);
        #endif
        CHECK_HR(hr);
    }

    // crop
    bool bDoCrop = false;
    {
        gsVideoParams *pCurParams = &pVars->pCacheImages.SurelyGet(SrcIndex)->Params;
        RECT FullRect = {0, 0, pCurParams->Width, pCurParams->Height};
        if (!IsRectEmpty(&pCurParams->Region) && !EqualRect(&pCurParams->Region, &FullRect))
        {
            bDoCrop = true;
        }
    }
    if (bDoCrop)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzCropCntr);
        #endif
        hr = MakeCrop(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzCropCntr);
        #endif
        CHECK_HR(hr);
    }

    //	resize
    bool bDoResize = false;
    {
        gsVideoParams *pCurParams = &pVars->pCacheImages.SurelyGet(SrcIndex)->Params;
        if (pParams->OutputVideoParams.Width != pCurParams->Width
            || pParams->OutputVideoParams.Height != pCurParams->Height
            || pParams->OutputVideoParams.AspectX != pCurParams->AspectX
            || pParams->OutputVideoParams.AspectY != pCurParams->AspectY
            )
        {
            bDoResize = true;
        }
    }
    if (bDoResize)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzResizeCntr);
        #endif
        hr = MakeResize(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++), pParams->OutputVideoParams, pVars->ResizeTempImage);
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzResizeCntr);
        #endif
        CHECK_HR(hr);
    }

    //	vertical flip
    bool bDoVerticalFlip = (pVars->pCacheImages.SurelyGet(SrcIndex)->Params.BottomUp != pParams->OutputVideoParams.BottomUp) 
                            && (pParams->OutputSubtype == MEDIASUBTYPE_RGB32); // we will make flip inside format conversion methods

    if (bDoVerticalFlip)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzVerticalFlipCntr);
        #endif
        hr = MakeVerticalFlip(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzVerticalFlipCntr);
        #endif
        CHECK_HR(hr);
    }
    //	format change
    if (pParams->OutputSubtype == MEDIASUBTYPE_RGB24)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzFormatChangeToRGB24Cntr);
        #endif
        hr = MakeFormatChangeToRGB24(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++),
                                    pParams->OutputStridePixels, pParams->OutputVideoParams);
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzFormatChangeToRGB24Cntr);
        #endif
        CHECK_HR(hr);
    }
    //	format change
    if (pParams->OutputSubtype == MEDIASUBTYPE_YV12)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzFormatChangeToYV12Cntr);
        #endif
        hr = MakeFormatChangeToYV12(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++),
                                    pParams->OutputStridePixels);
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzFormatChangeToYV12Cntr);
        #endif
        CHECK_HR(hr);
    }
    
    //	format change
    if (pParams->OutputSubtype == MEDIASUBTYPE_YUY2)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzFormatChangeToYUY2Cntr);
        #endif
        hr = MakeFormatChangeToYUY2(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++),
                                    pParams->OutputStridePixels);
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzFormatChangeToYUY2Cntr);
        #endif
        CHECK_HR(hr);
    }
//	if (pVars->LastImageIndex <= 0)
    {
        //	if this is first iteration or there is nothing to do

        //	save last image index
//		pVars->LastImageIndex = TargetIndex - 1;
        //	... and copy this last image to output MediaSample

        //	First set actual buffer length because it will be used in next line
        int StrideBytes = pVars->pCacheImages.SurelyGet(SrcIndex)->StepBytes; 
        if (pParams->OutputSubtype == MEDIASUBTYPE_RGB32)
        {
            StrideBytes = pParams->OutputStridePixels * 4;
        }
        int BufferSize = StrideBytes * pVars->pCacheImages.SurelyGet(SrcIndex)->Params.Height;
        if (BufferSize == 0)
        {
            BufferSize = pVars->pCacheImages.SurelyGet(SrcIndex)->BufferSize;
        }
        hr = pOut->SetActualDataLength(BufferSize);
        long MaxSize = pOut->GetSize();
        CHECK_HR(hr);

        hr = ConnectImageToSample(*pVars->pCacheImages.SurelyGet(TargetIndex), *pOut, pParams->OutputVideoParams); 
        CHECK_HR(hr);
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzFinalCopyCntr);
        #endif
        hr = MakeCopy(*pVars->pCacheImages.SurelyGet(SrcIndex),  *pVars->pCacheImages.SurelyGet(TargetIndex), StrideBytes); 
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzFinalCopyCntr);
        #endif
        CHECK_HR(hr);
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::ConvertToRGB32IfNeeded(const GUID &Subtype, int &SrcIndex, int &TargetIndex, CTransformVariables *pVars)
{
    HRESULT hr;
    if (Subtype != MEDIASUBTYPE_RGB32)
    {
        if (Subtype == MEDIASUBTYPE_YUY2)
        {
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StartCounterA(wzFormatChangeFromYUY2ToRGB32Cntr);
            #endif
            hr = MakeFormatChangeFromYUY2ToRGB32(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StopCounterA(wzFormatChangeFromYUY2ToRGB32Cntr);
            #endif
            CHECK_HR(hr);
        }
        else if (Subtype == MEDIASUBTYPE_UYVY)
        {
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StartCounterA(wzFormatChangeFromUYVYToRGB32Cntr);
            #endif
            hr = MakeFormatChangeFromUYVYToRGB32(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StopCounterA(wzFormatChangeFromUYVYToRGB32Cntr);
            #endif
            CHECK_HR(hr);
        }
        else if (Subtype == MEDIASUBTYPE_RGB24)
        {
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StartCounterA(wzFormatChangeFromRGB24ToRGB32Cntr);
            #endif
            hr = MakeFormatChangeFromRGB24ToRGB32(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StopCounterA(wzFormatChangeFromRGB24ToRGB32Cntr);
            #endif
            CHECK_HR(hr);
        }
        else if (Subtype == MEDIASUBTYPE_YV12)
        {
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StartCounterA(wzFormatChangeFromYV12ToRGB32Cntr);
            #endif
            hr = MakeFormatChangeFromYV12ToRGB32(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StopCounterA(wzFormatChangeFromYV12ToRGB32Cntr);
            #endif
            CHECK_HR(hr);
        }
        else if (Subtype == BMD_MEDIASUBTYPE_HDYC)
        {
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StartCounterA(wzFormatChangeFromHDYCToRGB32Cntr);
            #endif
            hr = MakeFormatChangeFromHDYCToRGB32(*pVars->pCacheImages.SurelyGet(SrcIndex++), *pVars->pCacheImages.SurelyGet(TargetIndex++));
            #ifdef USE_PERF_COUNTERS
            m_PCounters.StopCounterA(wzFormatChangeFromHDYCToRGB32Cntr);
            #endif
            CHECK_HR(hr);
        }
        else
        {
            LOG((_T("[%08X] ConvertToRGB32IfNeeded. Unknown subtype. Line:%d"), this, __LINE__));	
            return E_FAIL;
        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
//	Overridden to implement own pins
CBasePin *CgsVideoConformingFilter::GetPin(int n)
{
    HRESULT hr = S_OK;

    // Create an input pin if not already done

    if (m_pInput == NULL) {

        m_pInput = new(nothrow) CgsVideoConformingInputPin( NAME("TransForm input pin")
                                            , this        // Owner filter
                                            , &hr         // Result code
                                            , L"Input"    // Pin name
                                            );

        // Constructor for CTransInPlaceInputPin can't fail
        ASSERT(SUCCEEDED(hr));
    }

    // Create an output pin if not already done

    if (m_pInput != NULL && m_pOutput == NULL) {

        m_pOutput = new(nothrow) CgsVideoConformingOutputPin( NAME("TransForm output pin")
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

} 
//------------------------------------------------------------------------------
//	Control interface methods
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::SetInputParamsForcing(gsConformingParams *pParams)
{
    LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. Begin. Line:%d"), this, __LINE__));  
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_State != State_Stopped)
    {
    LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. Filter is not stopped, exiting. Line:%d"), this, __LINE__));  
        return VFW_E_WRONG_STATE;
    }

    // Log input values
    LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. pParams:\r\n%ls\r\nLine:%d"), this, PrintConformingParams(pParams).c_str(), __LINE__));        


    //	validate parameters
    if (pParams->UseAspect && !(pParams->VideoParams.AspectX && pParams->VideoParams.AspectY))
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. UseAspect set but AspectX and AspectY - not, exiting. Line:%d"), this, __LINE__)); 
        return E_INVALIDARG;
    }
    if (pParams->UseRegion && (
        pParams->VideoParams.Region.left < 0 || pParams->VideoParams.Region.top < 0
        || pParams->VideoParams.Region.right > m_InputVideoParams.Width 
        || pParams->VideoParams.Region.bottom > m_InputVideoParams.Height 
        || pParams->VideoParams.Region.left  >= pParams->VideoParams.Region.right
        || pParams->VideoParams.Region.top  >= pParams->VideoParams.Region.bottom
        ))
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. UseRegion set but VideoParams.Region is wrong, exiting. Line:%d"), this, __LINE__)); 
        return E_INVALIDARG;
    }
    m_InputForcingParams = *pParams; 
    RebuildAllParamsAndTypes();

    if (m_pOutput && m_pOutput->IsConnected())
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. Reconnecting ooutput. Line:%d"), this, __LINE__)); 
        HRESULT hr = m_pGraph->Reconnect(m_pOutput);
        CHECK_HR(hr);
    }		
    LOG((_T("[%08X] CgsVideoConformingFilter::SetInputParamsForcing. Done. Line:%d"), this, __LINE__)); 
    return S_OK;
}
//------------------------------------------------------------------------------
std::wstring CgsVideoConformingFilter::PrintConformingParams(gsConformingParams *pParams)
{
    std::wstringstream Str;
    if (pParams)
    {
        #define PRINT_FIELD(StructVar, Fieldname) Str << #Fieldname << L"=" << StructVar.Fieldname << L"\r\n";
        PRINT_FIELD((*pParams), VideoParams.Width);
        PRINT_FIELD((*pParams), VideoParams.Height);
        PRINT_FIELD((*pParams), VideoParams.AspectX);
        PRINT_FIELD((*pParams), VideoParams.AspectY);
        PRINT_FIELD((*pParams), VideoParams.FrameDuration);
        PRINT_FIELD((*pParams), VideoParams.Interlaced);
        PRINT_FIELD((*pParams), VideoParams.TopFieldFirst);
        PRINT_FIELD((*pParams), VideoParams.BottomUp);
        PRINT_FIELD((*pParams), VideoParams.Region.left);
        PRINT_FIELD((*pParams), VideoParams.Region.top);
        PRINT_FIELD((*pParams), VideoParams.Region.right);
        PRINT_FIELD((*pParams), VideoParams.Region.bottom);

        PRINT_FIELD((*pParams), UseSize);
        PRINT_FIELD((*pParams), UseRegion);
        PRINT_FIELD((*pParams), UseAspect);
        PRINT_FIELD((*pParams), ResizeMethod);
        PRINT_FIELD((*pParams), ResizeAlgorithm);
        PRINT_FIELD((*pParams), UseFrameDuration);
        PRINT_FIELD((*pParams), SpeedChangeAlgorithm);
        PRINT_FIELD((*pParams), UseInterlaced);
        PRINT_FIELD((*pParams), DeinterlaceAlgorithm);
        PRINT_FIELD((*pParams), UseVideoInfo2);
        PRINT_FIELD((*pParams), EnableRGB32Output);
        PRINT_FIELD((*pParams), EnableRGB24Output);
        PRINT_FIELD((*pParams), EnableYV12Output);
        PRINT_FIELD((*pParams), EnableYUY2Output);
        #undef PRINT_FIELD
    }
    return Str.str();
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::GetInputParamsForcing(gsConformingParams *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    *pParams = m_InputForcingParams;
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::SetParams(gsConformingParams *pParams)
{
    LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Begin. Line:%d"), this, __LINE__));        
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_State != State_Stopped)
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Filter is not stopped, exiting. Line:%d"), this, __LINE__));        
        return VFW_E_WRONG_STATE;
    }

    // Log input values
    LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. pParams:\r\n%ls\r\nLine:%d"), this, PrintConformingParams(pParams).c_str(), __LINE__));        

    //	validate parameters
    if (pParams->UseSize && 
        !(
            pParams->VideoParams.Width && pParams->VideoParams.Height
            && (pParams->ResizeMethod >= rmStretch && pParams->ResizeMethod <= rmCircumscribe)
        ))
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. UseSize set but width, height and resize method - not, exiting. Line:%d"), this, __LINE__));        
        return E_INVALIDARG;
    }
    if (pParams->UseAspect && !(pParams->VideoParams.AspectX && pParams->VideoParams.AspectY))
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. UseAspect set but AspectX and AspectY - not, exiting. Line:%d"), this, __LINE__));        
        return E_INVALIDARG;
    }
    if (pParams->UseFrameDuration && !pParams->VideoParams.FrameDuration)
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. UseFrameDuration set but FrameDuration - not, exiting. Line:%d"), this, __LINE__));        
        return E_INVALIDARG;
    }
    if (pParams->ResizeAlgorithm < raLanczos || pParams->ResizeAlgorithm > raBilinear)
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Unknown ResizeAlgorithm, exiting. Line:%d"), this, __LINE__));        
        return E_INVALIDARG;
    }
    if (pParams->SpeedChangeAlgorithm < saDropNCopy || pParams->SpeedChangeAlgorithm > saBlend)
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Unknown SpeedChangeAlgorithm, exiting. Line:%d"), this, __LINE__));        
        return E_INVALIDARG;
    }	
    if (pParams->DeinterlaceAlgorithm < daBlend || pParams->DeinterlaceAlgorithm > daCAVT)
    {
        LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Unknown DeinterlaceAlgorithm, exiting. Line:%d"), this, __LINE__));        
        return E_INVALIDARG;
    }
    gsConformingParams SavedParams = m_Params;
    m_Params = *pParams; 
    RebuildAllParamsAndTypes();

    HRESULT hr = S_OK;
    if (m_pOutput && m_pOutput->IsConnected())
    {
        CComQIPtr<IPin> pThatPin;
        hr = m_pOutput->ConnectedTo(&pThatPin);
        CHECK_HR(hr);
        hr  = m_pGraph->Disconnect(pThatPin);
        CHECK_HR(hr);
        hr  = m_pGraph->Disconnect(m_pOutput);
        CHECK_HR(hr);
        CComQIPtr<IGraphBuilder> pGraph = m_pGraph;
        if (!pGraph)
        {
            return E_FAIL;
        }
        hr  = pGraph->ConnectDirect(m_pOutput, pThatPin, NULL);
        if (FAILED(hr))
        {
            LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Cannot reconnect ouptut pin with new parameters(hr=x%X), undoing and exiting. Line:%d"), this, hr, __LINE__));        
            //	restore parameters
            m_Params = SavedParams;
            RebuildAllParamsAndTypes();
            hr  = pGraph->ConnectDirect(m_pOutput, pThatPin, NULL);
            return VFW_E_CANNOT_CONNECT;
        }
    }	

    if (g_bSaveParams)
    {
        // convert struct to string
        const int StrLen = sizeof(m_Params) * 2;
        char szStr[StrLen + 2];
        char *ptrStruct = (char *)&m_Params;
        char *ptrStr = szStr;
        for (int i = 0; i < StrLen / 2; i++)
        {
            sprintf_s(ptrStr, 3, "%02X", (0xFF & (int)*ptrStruct)); //cutout high bytes of int
            ptrStruct++;
            ptrStr += 2;
        }
        *ptrStr = '\0';
        std::_tstring tzStr = CreateTString(szStr);
        WritePrivateProfileString(TEXT("Params"), TEXT("Version"), _T("1") , g_szIniFileName);
        WritePrivateProfileString(TEXT("Params"), TEXT("ConformingParams"), tzStr.c_str(), g_szIniFileName);
    }
    LOG((_T("[%08X] CgsVideoConformingFilter::SetParams. Done. Line:%d"), this, __LINE__));        
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::GetParams(gsConformingParams *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    *pParams = m_Params;
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::GetInputVideoParams(gsVideoParams *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    if (!m_pInput || !m_pInput->IsConnected())
    {
        return VFW_E_NOT_CONNECTED;
    }
    *pParams = m_RealInputVideoParams;
    return S_OK;

}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::SetAllowedInputFormats(int FormatsMask)
{
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_State != State_Stopped)
    {
        return VFW_E_WRONG_STATE;
    }
    //validate
    if (FormatsMask == 0)
    {
        return E_INVALIDARG;
    }
    m_AllowedInputFormats = FormatsMask;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsVideoConformingFilter::GetAllowedInputFormats(int *pFormatsMask)
{
    CheckPointer(pFormatsMask, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    *pFormatsMask = m_AllowedInputFormats;
    return S_OK;
}
//------------------------------------------------------------------------------
//	Calls all rebuild methods
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::RebuildAllParamsAndTypes(void)
{
    FillInputMediaParams();
    ApplyForcingRules();
    RebuildOutputVideoParams();
    RebuildOutputTypes();
    return S_OK;
}
//------------------------------------------------------------------------------
//	Fills m_RealInputVideoParams and m_InputVideoParams structs
//	Input pin must be connected
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::FillInputMediaParams(void)
{
    HRESULT hr;
    ZeroMemory(&m_RealInputVideoParams, sizeof(m_RealInputVideoParams));
    if (!m_pInput || !m_pInput->IsConnected())
    {
        return VFW_E_NOT_CONNECTED;
    }
    CMediaType MType = m_pInput->CurrentMediaType();
    if (!MType.IsValid())
    {
        return VFW_E_NOT_CONNECTED;
    }

    VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)MType.Format();
    m_RealInputVideoParams.FrameDuration = pVih->AvgTimePerFrame;
    BITMAPINFOHEADER *pBih = &(pVih->bmiHeader);   
    if (*MType.FormatType() == FORMAT_VideoInfo2)
    {
        VIDEOINFOHEADER2 *pVih2 = (VIDEOINFOHEADER2 *)MType.Format();
        pBih = &(pVih2->bmiHeader);
        m_RealInputVideoParams.AspectX = pVih2->dwPictAspectRatioX;
        m_RealInputVideoParams.AspectY = pVih2->dwPictAspectRatioY;
        if (pVih2->dwInterlaceFlags & AMINTERLACE_IsInterlaced)
        {
            m_RealInputVideoParams.Interlaced = 1;
        }
        if (pVih2->dwInterlaceFlags & AMINTERLACE_Field1First)
        {
            m_RealInputVideoParams.TopFieldFirst = 1;
        }
    }
    m_RealInputVideoParams.Width	= pBih->biWidth;
    m_RealInputVideoParams.Height	= abs(pBih->biHeight);
    m_RealInputVideoParams.BottomUp = IsBottomUp(MType);
    m_RealInputVideoParams.Region	= pVih->rcSource;
    if (!m_RealInputVideoParams.AspectX || !m_RealInputVideoParams.AspectY)
    {
        m_RealInputVideoParams.AspectX = m_RealInputVideoParams.Width;
        m_RealInputVideoParams.AspectY = m_RealInputVideoParams.Height;
        MakeCoprime(m_RealInputVideoParams.AspectX, m_RealInputVideoParams.AspectY);
    }


    //	Bugs workarounds
    if (MType.subtype == MEDIASUBTYPE_RGB32)
    {
        CComQIPtr<IPin> pPin;
        hr = m_pInput->ConnectedTo(&pPin);
        CHECK_HR(hr);
        PIN_INFO PinInfo;
        hr = pPin->QueryPinInfo(&PinInfo);
        CHECK_HR(hr);
        if (PinInfo.pFilter)
        {
            CLSID FilterCLSID;
            hr = PinInfo.pFilter->GetClassID(&FilterCLSID);
            PinInfo.pFilter->Release();
            CHECK_HR(hr);
            const GUID CLSID_SonyMpegDecoder = {0x31BBD420, 0x05DA, 0x44E3, {0xAB, 0x44, 0x1A, 0xEE, 0x05, 0xCD, 0x96, 0xDF } };
            if (FilterCLSID == CLSID_SonyMpegDecoder)
            {
                //	upstream filter is Sony MPEG decoder
                //	it has a bug: it produces top-bottom image in RGB32 but does not specify this by negative height value
                //	so fix this manually
                m_RealInputVideoParams.BottomUp = 0;
                LOG((_T("[%08X] CgsVideoConformingFilter::FillInputMediaParams. Sony MPEG Decoder detected upstream. Image orientation bug fixed. Line:%d"), this, __LINE__));
            }
        }
    }

    m_InputVideoParams = m_RealInputVideoParams;
    
    LOG((_T("[%08X] CgsVideoConformingFilter::FillInputMediaParams. m_InputVideoParams: %dx%d (%dx%d) fd:%d int:%d, tff:%d, BottomUp:%d. Region:{%d,%d,%d,%d}. Line:%d"), this, 
            m_InputVideoParams.Width, m_InputVideoParams.Height, m_InputVideoParams.AspectX, m_InputVideoParams.AspectY,
            (int)m_InputVideoParams.FrameDuration, m_InputVideoParams.Interlaced, m_InputVideoParams.TopFieldFirst, (int)m_InputVideoParams.BottomUp,
            m_RealInputVideoParams.Region.left, m_RealInputVideoParams.Region.top, m_RealInputVideoParams.Region.right, m_RealInputVideoParams.Region.bottom,
            __LINE__));

    return S_OK;
}
//------------------------------------------------------------------------------
//	Aplly forcing params from  m_InputForcingParams to m_InputVideoParams struct
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::ApplyForcingRules(void)
{
    if (!m_pInput || !m_pOutput)
    {
        return VFW_E_NOT_CONNECTED;
    }
    CAutoLock cParamslock(&m_ParamLock);
    if (m_InputForcingParams.UseAspect)
    {
        m_InputVideoParams.AspectX = m_InputForcingParams.VideoParams.AspectX;
        m_InputVideoParams.AspectY = m_InputForcingParams.VideoParams.AspectY;
    }
    if (m_InputForcingParams.UseInterlaced)
    {
        m_InputVideoParams.Interlaced		= m_InputForcingParams.VideoParams.Interlaced;
        m_InputVideoParams.TopFieldFirst	= m_InputForcingParams.VideoParams.TopFieldFirst;
    }
    if (m_InputForcingParams.UseRegion)
    {
        m_InputVideoParams.Region			= m_InputForcingParams.VideoParams.Region;
    }
    LOG((_T("[%08X] CgsVideoConformingFilter::ApplyForcingRules. m_InputVideoParams: %dx%d (%dx%d) fd:%d int:%d, tff:%d, BottomUp:%d. Region:{%d,%d,%d,%d}. Line:%d"), this, 
            m_InputVideoParams.Width, m_InputVideoParams.Height, m_InputVideoParams.AspectX, m_InputVideoParams.AspectY,
            (int)m_InputVideoParams.FrameDuration, m_InputVideoParams.Interlaced, m_InputVideoParams.TopFieldFirst, m_InputVideoParams.BottomUp,
            m_InputVideoParams.Region.left, m_InputVideoParams.Region.top, m_InputVideoParams.Region.right, m_InputVideoParams.Region.bottom,
            __LINE__));
    return S_OK;
}
//------------------------------------------------------------------------------
//	Fills m_OutputVideoParams struct
//	Uses m_Params and m_InputVideoParams
//	Defines transform pipeline steps
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::RebuildOutputVideoParams(void)
{
    if (!m_pInput || !m_pOutput)
    {
        return VFW_E_NOT_CONNECTED;
    }

    CAutoLock cParamslock(&m_ParamLock);
    m_OutputVideoParams = m_InputVideoParams;
    RECT InputVideoFull = {0, 0, m_InputVideoParams.Width, m_InputVideoParams.Height};
    if (m_Params.UseSize)
    {
        m_OutputVideoParams.Width = m_Params.VideoParams.Width;
        m_OutputVideoParams.Height = m_Params.VideoParams.Height;
        if (m_Params.UseAspect)
        {
            m_OutputVideoParams.AspectX = m_Params.VideoParams.AspectX;
            m_OutputVideoParams.AspectY = m_Params.VideoParams.AspectY;
        }
        else
        {
            m_OutputVideoParams.AspectX = m_OutputVideoParams.Width;
            m_OutputVideoParams.AspectY = m_OutputVideoParams.Height;
        }
        MakeCoprime(m_OutputVideoParams.AspectX, m_OutputVideoParams.AspectY);
    }
    else if (!IsRectEmpty(&m_InputVideoParams.Region) && !EqualRect(&m_InputVideoParams.Region, &InputVideoFull))
    {
        //	We will crop input size to specified in Region
        m_OutputVideoParams.Width = m_InputVideoParams.Region.right - m_InputVideoParams.Region.left;
        m_OutputVideoParams.Height = m_InputVideoParams.Region.bottom - m_InputVideoParams.Region.top;
        //	calculate aspect of region using input aspect ratio
        m_OutputVideoParams.AspectX = m_OutputVideoParams.Width * m_InputVideoParams.AspectY * m_InputVideoParams.Width;
        m_OutputVideoParams.AspectY = m_OutputVideoParams.Height * m_InputVideoParams.AspectX * m_InputVideoParams.Height;
        MakeCoprime(m_OutputVideoParams.AspectX, m_OutputVideoParams.AspectY);
    }

    if (m_Params.UseInterlaced)
    {
        m_OutputVideoParams.Interlaced = m_Params.VideoParams.Interlaced;
        m_OutputVideoParams.TopFieldFirst = m_Params.VideoParams.TopFieldFirst;
    }
    if (m_Params.UseFrameDuration)
    {
        m_OutputVideoParams.FrameDuration = m_Params.VideoParams.FrameDuration;
    }

    

    //	Now we don't use output Region
    m_OutputVideoParams.Region = RECT();
    //if (m_Params.UseRegion)
    //{
    //	m_OutputVideoParams.Region = m_Params.VideoParams.Region;
    //}


    //	define workflow

    m_bDoSpeedChanging = (m_OutputVideoParams.FrameDuration != m_InputVideoParams.FrameDuration);
    LOG((_T("[%08X] CgsVideoConformingFilter::RebuildOutputVideoParams. m_bDoSpeedChanging: %d"), this, (int)m_bDoSpeedChanging ));

    if (m_pOutput && m_pOutput->IsConnected())
    {
        m_OutputVideoParams.BottomUp = IsBottomUp(m_pOutput->CurrentMediaType());
    }
    LOG((_T("[%08X] CgsVideoConformingFilter::RebuildOutputVideoParams. m_OutputVideoParams: %dx%d (%dx%d) fd:%d int:%d, tff:%d, BottomUp:%d. Region:{%d,%d,%d,%d}. Line:%d"), this, 
            m_OutputVideoParams.Width, m_OutputVideoParams.Height, m_OutputVideoParams.AspectX, m_OutputVideoParams.AspectY,
            (int)m_OutputVideoParams.FrameDuration, m_OutputVideoParams.Interlaced, m_OutputVideoParams.TopFieldFirst, m_OutputVideoParams.BottomUp,
            m_OutputVideoParams.Region.left, m_OutputVideoParams.Region.top, m_OutputVideoParams.Region.right, m_OutputVideoParams.Region.bottom,
            __LINE__));
    return S_OK;
}
//------------------------------------------------------------------------------
//	Creates list of offered output formats
//	Uses m_OutputVideoParams struct
//------------------------------------------------------------------------------
HRESULT CgsVideoConformingFilter::RebuildOutputTypes(void)
{
    m_OutputMediaTypesList.Clear();
    if (m_OutputVideoParams.FrameDuration == 0)
    {
        return E_INVALIDARG;
    }
    CMediaType *pMT = NULL;
    int i, k;
    GUID *pGUIDs[4];
    int GUIDsCount = 0;
    if (m_Params.EnableRGB32Output)
    {
        pGUIDs[GUIDsCount] = (GUID*)&MEDIASUBTYPE_RGB32;
        GUIDsCount++;
    }
    if (m_Params.EnableRGB24Output)
    {
        pGUIDs[GUIDsCount] = (GUID*)&MEDIASUBTYPE_RGB24;
        GUIDsCount++;
    }
    if (m_Params.EnableYUY2Output)
    {
        pGUIDs[GUIDsCount] = (GUID*)&MEDIASUBTYPE_YUY2;
        GUIDsCount++;
    }
    if (m_Params.EnableYV12Output)
    {
        pGUIDs[GUIDsCount] = (GUID*)&MEDIASUBTYPE_YV12;
        GUIDsCount++;
    }
    int HeadersCount = (m_Params.UseVideoInfo2 ? 2 : 1);

    //	let's create list of all possible output mediatypes
    for (k = 0; k < HeadersCount; k++)
    {
        bool IsFormat2 = m_Params.UseVideoInfo2 && (k % 2 == 0);
        for (i = 0; i < GUIDsCount; i++)
        {
            GUID *pCurGUID = pGUIDs[i];
            pMT = new CMediaType;
            pMT->AllocFormatBuffer(IsFormat2 ? sizeof(VIDEOINFOHEADER2) : sizeof(VIDEOINFOHEADER));
            ZeroMemory(pMT->Format(), pMT->FormatLength());
            pMT->SetType(&MEDIATYPE_Video);
            pMT->SetSubtype(pCurGUID);
            pMT->SetTemporalCompression(FALSE);
            pMT->SetFormatType(IsFormat2 ? &FORMAT_VideoInfo2 : &FORMAT_VideoInfo);
            VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)pMT->Format();
            pVih->AvgTimePerFrame = m_OutputVideoParams.FrameDuration;
            pVih->rcSource = m_OutputVideoParams.Region;
//			pVih->rcTarget = pVih->rcSource;
            BITMAPINFOHEADER *pBih = &(pVih->bmiHeader);  
            DWORD ff = 0;
            if (IsFormat2)
            {
                VIDEOINFOHEADER2 *pVih2 = (VIDEOINFOHEADER2 *)pMT->Format();
                pBih = &(pVih2->bmiHeader);
                pVih2->dwPictAspectRatioX	= m_OutputVideoParams.AspectX;
                pVih2->dwPictAspectRatioY	= m_OutputVideoParams.AspectY;
                if (m_OutputVideoParams.Interlaced)
                {
                    pVih2->dwInterlaceFlags		= AMINTERLACE_IsInterlaced | AMINTERLACE_DisplayModeBobOrWeave
                                                    | (m_OutputVideoParams.TopFieldFirst ? AMINTERLACE_Field1First : 0);
                }
                ff = pVih2->dwInterlaceFlags;
                
            }
            pBih->biSize	= sizeof(BITMAPINFOHEADER);
            pBih->biWidth	= m_OutputVideoParams.Width;
            pBih->biHeight	= m_OutputVideoParams.Height;
            pBih->biPlanes	= 1;
            pBih->biBitCount	= 32;
            pBih->biCompression	= BI_RGB;
            if (pCurGUID == &MEDIASUBTYPE_RGB24)
            {
                pBih->biPlanes	= 1;
                pBih->biBitCount	= 24;
            }
            else if (pCurGUID == &MEDIASUBTYPE_YV12)
            {
                pBih->biPlanes	= 3;
                pBih->biBitCount	= 12;
                pBih->biCompression	= MAKEFOURCC('Y','V','1','2');
            }
            else if (pCurGUID == &MEDIASUBTYPE_YUY2)
            {
                pBih->biPlanes	= 1;
                pBih->biBitCount	= 16;
                pBih->biCompression	= MAKEFOURCC('Y','U','Y','2');
            }
            pBih->biSizeImage	= pBih->biWidth * abs(pBih->biHeight) * pBih->biBitCount / 8;
            pMT->lSampleSize	= pBih->biSizeImage;
            pVih->dwBitRate = (DWORD)((__int64)m_OutputVideoParams.Width * m_OutputVideoParams.Height * pBih->biBitCount * NANO / m_OutputVideoParams.FrameDuration);
            //	Add to list
            m_OutputMediaTypesList.Add(pMT);
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
//	Inits CImageData object so it points to existing IMediaSample object
//	BufferOwned is false
HRESULT CgsVideoConformingFilter::ConnectImageToSample(CImageData &Image, IMediaSample &MediaSample, gsVideoParams &Params)
{
    HRESULT hr;
    Image.Clean();
    hr = MediaSample.GetPointer(&Image.pBuffer);
    CHECK_HR(hr);
    Image.BufferSize	= MediaSample.GetActualDataLength();
    Image.Params		= Params;
    Image.StepBytes		= Image.BufferSize / Image.Params.Height;
    Image.BufferOwned	= false;
    return S_OK;
}
//------------------------------------------------------------------------------
//	Changes speed (frames-per-second parameter) of video stream via
//	blending two nearest source frames or fields for each target frame or field
HRESULT	CgsVideoConformingFilter::MakeChangeSpeed(CImageData &SrcImage, CImageData &Src2Image, 
                                                  CImageData &TargetImage, gsVideoParams &OutputVideoParams, CImageData &TempImage,
                                                  __int64 &S1Start, __int64 &S2Start, __int64 &TStart)
{
    HRESULT hr;
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        TargetImage.pBuffer = ippiMalloc_8u_C4(SrcImage.Params.Width, SrcImage.Params.Height, &TargetImage.StepBytes); 
        TargetImage.BufferSize = SrcImage.Params.Height * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.FrameDuration = OutputVideoParams.FrameDuration;

    IppStatus Stat;
    IppiSize ROI = {SrcImage.Params.Width, SrcImage.Params.Height};
    
    //	Target frame end time
    __int64 TEnd = TStart + TargetImage.Params.FrameDuration;
    if (!OutputVideoParams.Interlaced)
    {
        //	blend two source frames
        //	if input is interlaced then this frame will be deinterlaced further
        __int64 CoveringS1_T = GetCovering(S1Start, S2Start, TStart, TEnd);
        __int64 CoveringS2_T = GetCovering(S2Start, S2Start + Src2Image.Params.FrameDuration, TStart, TEnd);
        Ipp8u AlphaS1 = CalculateAlpha(CoveringS1_T, CoveringS2_T);

        //	blend
        Stat = ippiAlphaCompC_8u_C4R(SrcImage.pBuffer, SrcImage.StepBytes, AlphaS1,
            Src2Image.pBuffer, Src2Image.StepBytes, 255,
            TargetImage.pBuffer, TargetImage.StepBytes, ROI, ippAlphaOver);  
    }
    else
    {
        //	Output is interlaced 
        //	create two target fields independently
        ROI.height = ROI.height / 2;

        //	Indicate that it is interlaced now
        TargetImage.Params.Interlaced = 1;

        __int64 TFieldDuration = TargetImage.Params.FrameDuration / 2;

        //	is first in memory scanline first field in time?
        bool FirstIsFirst = true;

        if (SrcImage.Params.Interlaced)
        {
            //	copy field order from source
            TargetImage.Params.TopFieldFirst = SrcImage.Params.TopFieldFirst;

            if (SrcImage.Params.TopFieldFirst && SrcImage.Params.BottomUp
                || !SrcImage.Params.TopFieldFirst && !SrcImage.Params.BottomUp)
            {
                //	first field is second
                FirstIsFirst	= false;
            }
            __int64 SFieldDuration = SrcImage.Params.FrameDuration / 2;

            //	Source is interlaced
            //	So we divide two source frames (S1 and S2) onto 4 fields (S1F1, S1F2, S2F1 and S2F2
            //	We will contruct two output fields (TF1 and TF2) from 4 source ones

            //	Target frame field 1 - TF1 --

            //	how much first field of first source frame cover first target field
            __int64 CoveringS1F1_TF1 = GetCovering(S1Start, S1Start + SFieldDuration, TStart, TStart + TFieldDuration);
            //	how much second field of first source frame cover first target field
            __int64 CoveringS1F2_TF1 = GetCovering(S1Start + SFieldDuration, S2Start, TStart, TStart + TFieldDuration);

            #define FIELD1(Image) Image.pBuffer + (FirstIsFirst ? 0 : Image.StepBytes), Image.StepBytes * 2
            #define FIELD2(Image) Image.pBuffer + (FirstIsFirst ? Image.StepBytes : 0), Image.StepBytes * 2
            #define CREATE_FIELD1 FirstIsFirst
            #define CREATE_FIELD2 !FirstIsFirst

            //	build S1F1 from S1F2
            hr = BuildField(SrcImage, TempImage, CREATE_FIELD1);
            CHECK_HR(hr);

            //	CoveringS1F1_TF1 can be 0
            if (CoveringS1F1_TF1 != 0)
            {
                //	use S1F1 and S1F2
                Ipp8u Alpha = CalculateAlpha(CoveringS1F1_TF1, CoveringS1F2_TF1);
                Stat = ippiAlphaCompC_8u_C4R(FIELD1(SrcImage), Alpha,
                                            FIELD1(TempImage)/*FIELD2(SrcImage)*/, 255,
                                            FIELD1(TargetImage), ROI, ippAlphaOver);  
            }
            else
            {
                //	use S1F2 and S2F1
                //	how much first field of second source frame cover first target field
                __int64 CoveringS2F1_TF1 = GetCovering(S2Start, S2Start + SFieldDuration, TStart, TStart + TFieldDuration);
                Ipp8u Alpha = CalculateAlpha(CoveringS1F2_TF1, CoveringS2F1_TF1);
                Stat = ippiAlphaCompC_8u_C4R(FIELD1(TempImage)/*FIELD2(SrcImage)*/, Alpha,
                                            FIELD1(Src2Image), 255,
                                            FIELD1(TargetImage), ROI, ippAlphaOver);  
            }

            //	Target frame field 2 - TF2 --

            __int64 TF2Start	= TStart + TFieldDuration;
            __int64 TF2End		= TStart + TargetImage.Params.FrameDuration;

            //	how much first field of first source frame cover second target field
            __int64 CoveringS1F1_TF2 = GetCovering(S1Start, S1Start + SFieldDuration, TF2Start, TF2End);
            //	how much second field of first source frame cover second target field
            __int64 CoveringS1F2_TF2 = GetCovering(S1Start + SFieldDuration, S2Start, TF2Start, TF2End);

            if (CoveringS1F1_TF2 != 0)
            {
                //	use S1F1 and S1F2
                Ipp8u Alpha = CalculateAlpha(CoveringS1F1_TF2, CoveringS1F2_TF2);
                //	build S1F2 from S1F1
                hr = BuildField(SrcImage, TempImage, CREATE_FIELD2);
                CHECK_HR(hr);
                Stat = ippiAlphaCompC_8u_C4R(FIELD2(TempImage)/*FIELD1(SrcImage)*/, Alpha,
                                            FIELD2(SrcImage), 255,
                                            FIELD2(TargetImage), ROI, ippAlphaOver);  
            }
            else
            {
                //	how much first field of second source frame cover second target field
                __int64 CoveringS2F1_TF2 = GetCovering(S2Start, S2Start + SFieldDuration, TF2Start, TF2End);

                //	build S2F2 from S2F1
                hr = BuildField(Src2Image, TempImage, CREATE_FIELD2);
                CHECK_HR(hr);

                if(CoveringS1F2_TF2 != 0)
                {
                    //	use S1F2 and S2F1
                    Ipp8u Alpha = CalculateAlpha(CoveringS1F2_TF2, CoveringS2F1_TF2);
                    Stat = ippiAlphaCompC_8u_C4R(FIELD2(SrcImage), Alpha,
                                                FIELD2(TempImage)/*FIELD1(Src2Image)*/, 255,
                                                FIELD2(TargetImage), ROI, ippAlphaOver);  
                }
                else
                {
                    //	how much second field of second source frame cover second target field
                    __int64 CoveringS2F2_TF2 = GetCovering(S2Start + SFieldDuration, max(S2Start + SrcImage.Params.FrameDuration, TF2End), TF2Start, TF2End);
                    //	use S2F1 and S2F2
                    Ipp8u Alpha = CalculateAlpha(CoveringS2F1_TF2, CoveringS2F2_TF2);
                    Stat = ippiAlphaCompC_8u_C4R(FIELD2(TempImage)/*FIELD1(Src2Image)*/, Alpha,
                                                FIELD2(Src2Image), 255,
                                                FIELD2(TargetImage), ROI, ippAlphaOver);  
                }
            }
        }
        else
        {
            //	Source is frame-based
            //	So build each output field from two source frames
            //	but with different weights
            FirstIsFirst = !SrcImage.Params.BottomUp;	
            TargetImage.Params.TopFieldFirst = 1;


            //	how much first source frame cover first target field
            __int64 CoveringS1_TF1 = GetCovering(S1Start, S2Start, TStart, TStart + TFieldDuration);
            //	how much second source frame cover first target field
            __int64 CoveringS2_TF1 = GetCovering(S2Start, S2Start + Src2Image.Params.FrameDuration, TStart, TStart + TFieldDuration);
            //	Alpha for TF1
            Ipp8u AlphaTF1 = CalculateAlpha(CoveringS1_TF1, CoveringS2_TF1);

            //	how much first source frame cover second target field
            __int64 CoveringS1_TF2 = GetCovering(S1Start, S2Start, TStart + TFieldDuration, TEnd);
            //	how much second source frame cover second target field
            __int64 CoveringS2_TF2 = GetCovering(S2Start, S2Start + Src2Image.Params.FrameDuration, TStart + TFieldDuration, TEnd);
            //	Alpha for TF2
            Ipp8u AlphaTF2 = CalculateAlpha(CoveringS1_TF2, CoveringS2_TF2);

            //	blend first field
            Stat = ippiAlphaCompC_8u_C4R(FIELD1(SrcImage), AlphaTF1,
                                        FIELD1(Src2Image), 255,
                                        FIELD1(TargetImage), ROI, ippAlphaOver);  

            // second field
            Stat = ippiAlphaCompC_8u_C4R(FIELD2(SrcImage), AlphaTF2,
                                        FIELD2(Src2Image), 255,
                                        FIELD2(TargetImage), ROI, ippAlphaOver);  

        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
//	We cannot directly blend two different fields (odd and even) to get target field
//	because they differs not only in time but in space too: 1-pixel difference in vertical position
//	So here we using spatial deinterlace to create one field from another for the same time moment
//	Then we will use this field in speed changing method instead of first
//
//	For example. We want to blend SourceField1 and SourceField2 to get TargetField1 in result.
//	We call BuildField(Source, Temp, true) to create TempField1 from SourceField2.
//	TempField1 have the same time point as SourceField2 (and this is not equal to time point of SourceField1)
//	and it contain almost same video image as SourceField2 but it placed (in frame) as SourceField1.
//	So we can blend SourceField1 and TempField1 to get TargetField1 in result
HRESULT	CgsVideoConformingFilter::BuildField(CImageData &SrcImage, CImageData &TargetImage, bool CreateFirst)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        TargetImage.pBuffer = ippiMalloc_8u_C4(SrcImage.Params.Width, SrcImage.Params.Height, &TargetImage.StepBytes); 
        TargetImage.BufferSize = SrcImage.Params.Height * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    
    IppStatus Stat;
    IppiSize Size = {SrcImage.Params.Width * 4, SrcImage.Params.Height};
    if (CreateFirst)
    {
        Stat = ippiDeinterlaceFilterCAVT_8u_C1R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, -SrcImage.StepBytes, 
                                            TargetImage.pBuffer + (TargetImage.Params.Height - 1) * TargetImage.StepBytes, -TargetImage.StepBytes,
                                            2041, Size); 
    }
    else
    {
        Stat = ippiDeinterlaceFilterCAVT_8u_C1R(SrcImage.pBuffer, SrcImage.StepBytes, TargetImage.pBuffer, TargetImage.StepBytes,
                                            2041, Size); 
    }

    return S_OK;
}
//------------------------------------------------------------------------------
//	Resizes source image
HRESULT	CgsVideoConformingFilter::MakeResize(CImageData &SrcImage, CImageData &TargetImage,
                                             gsVideoParams &OutputVideoParams, CImageData &TempImage)
{

    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize <OutputVideoParams.Width * OutputVideoParams.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzResizeAllocateCntr);
        #endif
        TargetImage.pBuffer = ippiMalloc_8u_C4(OutputVideoParams.Width, OutputVideoParams.Height, &TargetImage.StepBytes); 
        TargetImage.BufferSize = OutputVideoParams.Height * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzResizeAllocateCntr);
        #endif
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StartCounterA(wzResizeZeroMemoryCntr);
        #endif
        ippsZero_8u(TargetImage.pBuffer, TargetImage.BufferSize); 
        #ifdef USE_PERF_COUNTERS
        m_PCounters.StopCounterA(wzResizeZeroMemoryCntr);
        #endif
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.Width = OutputVideoParams.Width;
    TargetImage.Params.Height = OutputVideoParams.Height;
    TargetImage.Params.AspectX = OutputVideoParams.AspectX;
    TargetImage.Params.AspectY = OutputVideoParams.AspectY;

    #ifdef USE_PERF_COUNTERS
    m_PCounters.StartCounterA(wzResizeCalculationsCntr);
    #endif
    //	fill values for rmStretch  resize
    IppiSize SrcSize =  {SrcImage.Params.Width, SrcImage.Params.Height};
    IppiRect SrcROI = {0, 0, SrcImage.Params.Width, SrcImage.Params.Height};
    IppiRect DstROI = {0, 0, TargetImage.Params.Width, TargetImage.Params.Height};
    double XFactor	= (double)DstROI.width / SrcROI.width;
    double YFactor	= (double)DstROI.height / SrcROI.height;
    double XShift	= 0.;
    double YShift	= 0.;
    int ExtBufSize = 0;

    
    if (m_Params.ResizeMethod != rmStretch)
    {
        // pixel aspects
        double OutPixelAspect = (double)TargetImage.Params.Height * TargetImage.Params.AspectX 
                                / (TargetImage.Params.Width * TargetImage.Params.AspectY); 
        double InPixelAspect = (double)SrcImage.Params.Height * SrcImage.Params.AspectX 
                                / (SrcImage.Params.Width * SrcImage.Params.AspectY); 

        //	change values accordingly resize method
        if (m_Params.ResizeMethod == rmCircumscribe)
        {
            //	source frame will circumscribed around output frame
            //	so output frame will not have any black borders

            //	calculate output image dimensions with square pixels
            double OutSW, OutSH;
            // image will have the same height
            OutSW = (double)TargetImage.Params.Width * OutPixelAspect;
            OutSH = TargetImage.Params.Height;

            //	calculate output image dimensions with input aspect
            double OutInAspW, OutInAspH;
            OutInAspW = OutSW / InPixelAspect;
            OutInAspH = OutSH;

            //  now inscribe output rectangle in input one
            if (OutInAspW / OutInAspH > (double)SrcImage.Params.Width / SrcImage.Params.Height)
            {
                //	output is wider
                //	so we will make equal width
                OutInAspH = OutInAspH * (double)SrcImage.Params.Width / OutInAspW;
                OutInAspW = SrcImage.Params.Width;
            }
            else
            {
                //	input is wider
                //	so we will make equal height
                OutInAspW = OutInAspW * (double)SrcImage.Params.Height / OutInAspH;
                OutInAspH = SrcImage.Params.Height;
            }
            //	Now prepare cropping values
            SrcROI.x		= (int)(((double)SrcImage.Params.Width - OutInAspW) /2);
            SrcROI.width	= (int)OutInAspW;
            SrcROI.y		= (int)(((double)SrcImage.Params.Height - OutInAspH) /2);
            SrcROI.height	= (int)OutInAspH;

            XFactor = (double)DstROI.width / SrcROI.width;
            YFactor = (double)DstROI.height / SrcROI.height;
            XShift	= -XFactor * SrcROI.x;
            YShift	= -YFactor * SrcROI.y;


        }
        else if (m_Params.ResizeMethod == rmInscribe)
        {
            //	source frame will inscribed into output frame (letterboxed)
            //	so output frame may have black borders

            //	calculate input image dimensions with square pixels
            double InSW, InSH;
            // image will have the same height
            InSW = (double)SrcImage.Params.Width * InPixelAspect;
            InSH = SrcImage.Params.Height;

            //	calculate Input image dimensions with output aspect
            double InOutAspW, InOutAspH;
            InOutAspW = InSW / OutPixelAspect;
            InOutAspH = InSH;

            //  now inscribe input rectangle in output one
            if (InOutAspW / InOutAspH > (double)TargetImage.Params.Width / TargetImage.Params.Height)
            {
                //	input is wider
                //	so we will make equal width
                InOutAspH = InOutAspH * (double)TargetImage.Params.Width / InOutAspW;
                InOutAspW = TargetImage.Params.Width;
            }
            else
            {
                //	output is wider
                //	so we will make equal height
                InOutAspW = InOutAspW * (double)TargetImage.Params.Height / InOutAspH;
                InOutAspH = TargetImage.Params.Height;
            }
            //	Now prepare cropping values
            DstROI.x		= (int)(((double)TargetImage.Params.Width - InOutAspW) /2);
            DstROI.width	= (int)InOutAspW;
            DstROI.y		= (int)(((double)TargetImage.Params.Height - InOutAspH) /2);
            DstROI.height	= (int)InOutAspH;

            XFactor = (double)DstROI.width / SrcROI.width;
            YFactor = (double)DstROI.height / SrcROI.height;
            XShift	= DstROI.x;
            YShift	= DstROI.y;
        }
    }


    //	use antialiasing only when shrinking
    int Interpolation = XFactor < 1. || YFactor < 1. ? IPPI_ANTIALIASING : 0;

    switch (m_Params.ResizeAlgorithm)
    {
        case raLanczos:	
                            Interpolation = Interpolation | IPPI_INTER_LANCZOS;
                            break;
        case raBicubic:	
                            Interpolation = Interpolation | IPPI_INTER_CUBIC;
                            break;
        case raBilinear:	
        default:
                            Interpolation = Interpolation | IPPI_INTER_LINEAR;
                            break;
    }
    #ifdef USE_PERF_COUNTERS
    m_PCounters.StopCounterA(wzResizeCalculationsCntr);
    #endif

    ippiResizeGetBufSize(SrcROI, DstROI, 4, Interpolation, &ExtBufSize);
    if (!TempImage.pBuffer || TempImage.BufferSize < ExtBufSize)
    {
        // reallocate temp buffer	
        TempImage.Clean();
        TempImage.pBuffer = ippsMalloc_8u(ExtBufSize);
        TempImage.BufferSize = ExtBufSize;
        TempImage.BufferOwned = true;

    }
    IppStatus Stat = ippStsNoErr;
    // do resize
    if (TempImage.pBuffer != NULL)
    {
        if (!SrcImage.Params.Interlaced)
        {
            //	source is frame-based
            Stat = ippiResizeSqrPixel_8u_C4R((Ipp8u *)SrcImage.pBuffer, SrcSize, SrcImage.StepBytes, SrcROI,
                                        (Ipp8u *)TargetImage.pBuffer, TargetImage.StepBytes, DstROI,
                                        XFactor, YFactor, XShift, YShift, Interpolation, TempImage.pBuffer);
        }
        else
        {
            //	source is interlaced, so do resize in two steps
            //	change size to size of one field (half height)
            SrcSize.height		= SrcSize.height / 2;
            IppiRect SrcROIf	= SrcROI;
            SrcROIf.height		= SrcROI.height / 2;
            SrcROIf.y			= SrcROI.y / 2;
            IppiRect DstROIf	= DstROI;
            DstROIf.height		= DstROI.height / 2;
            DstROIf.y			= DstROI.y / 2;
            YShift				= YShift / 2;
            // top field
            Stat = ippiResizeSqrPixel_8u_C4R((Ipp8u *)SrcImage.pBuffer, SrcSize, SrcImage.StepBytes * 2, SrcROIf,
                                        (Ipp8u *)TargetImage.pBuffer, TargetImage.StepBytes * 2, DstROIf,
                                        XFactor, YFactor, XShift, YShift, Interpolation, TempImage.pBuffer);
            // bottom field
            Stat = ippiResizeSqrPixel_8u_C4R((Ipp8u *)SrcImage.pBuffer + SrcImage.StepBytes, SrcSize, SrcImage.StepBytes * 2, SrcROIf,
                                        (Ipp8u *)TargetImage.pBuffer + TargetImage.StepBytes, TargetImage.StepBytes * 2, DstROIf,
                                        XFactor, YFactor, XShift, YShift, Interpolation, TempImage.pBuffer);
        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeDeinterlace(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        TargetImage.pBuffer = ippiMalloc_8u_C4(SrcImage.Params.Width, SrcImage.Params.Height, &TargetImage.StepBytes); 
        TargetImage.BufferSize = SrcImage.Params.Height * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.Interlaced = 0;
    TargetImage.Params.TopFieldFirst = 0;
    
    IppStatus Stat;
    IppiSize Size = {SrcImage.Params.Width * 4, SrcImage.Params.Height};
    if (m_Params.DeinterlaceAlgorithm == daCAVT)
    {
        Stat = ippiDeinterlaceFilterCAVT_8u_C1R(SrcImage.pBuffer, SrcImage.StepBytes, TargetImage.pBuffer, TargetImage.StepBytes,
                                                2041, Size); 
    }
    else if (m_Params.DeinterlaceAlgorithm == daBlend)
    {
        Stat = ippiDeinterlaceFilterTriangle_8u_C1R(SrcImage.pBuffer, SrcImage.StepBytes, TargetImage.pBuffer, TargetImage.StepBytes,
                                                Size, 128, IPP_LOWER | IPP_UPPER | IPP_CENTER); 
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeOrderReverse(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        TargetImage.pBuffer = ippiMalloc_8u_C4(SrcImage.Params.Width, SrcImage.Params.Height, &TargetImage.StepBytes); 
        TargetImage.BufferSize = SrcImage.Params.Height * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.TopFieldFirst = TargetImage.Params.TopFieldFirst ? 0 : 1;
    
    // move one pixel down
    IppStatus Stat = ippsCopy_8u(SrcImage.pBuffer, TargetImage.pBuffer + SrcImage.StepBytes, SrcImage.StepBytes * (SrcImage.Params.Height - 1)); 
    // fill first scanline with black
    Stat = ippsZero_8u(TargetImage.pBuffer, TargetImage.StepBytes); 

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeCopy(CImageData &SrcImage, CImageData &TargetImage, int TargetStrideBytes)
{
    // init target
    if (TargetImage.pBuffer && TargetImage.BufferOwned 
        && TargetImage.BufferSize < SrcImage.BufferSize * TargetStrideBytes / SrcImage.StepBytes)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        TargetImage.StepBytes	= TargetStrideBytes;
        TargetImage.BufferSize	= SrcImage.BufferSize * TargetImage.StepBytes / SrcImage.StepBytes;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize); 
        TargetImage.BufferOwned = true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    
    // copy
    IppStatus Stat;
    if (SrcImage.StepBytes == TargetImage.StepBytes)
    {
        Stat = ippsCopy_8u(SrcImage.pBuffer, TargetImage.pBuffer, 
                            min(SrcImage.BufferSize, TargetImage.BufferSize)); 
    }
    else
    {
        IppiSize ROI = {SrcImage.Params.Width * (SrcImage.StepBytes / SrcImage.Params.Width), SrcImage.Params.Height};
        Stat = ippiCopy_8u_C1R(SrcImage.pBuffer, SrcImage.StepBytes, TargetImage.pBuffer, 
                                TargetImage.StepBytes, ROI);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
//	Region must be nonzero
HRESULT	CgsVideoConformingFilter::MakeCrop(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    int TargetWidth = SrcImage.Params.Region.right - SrcImage.Params.Region.left;
    int TargetHeight = SrcImage.Params.Region.bottom - SrcImage.Params.Region.top;

    if(!TargetImage.pBuffer)
    {
        TargetImage.pBuffer = ippiMalloc_8u_C4(TargetWidth, TargetHeight, &TargetImage.StepBytes); 
        TargetImage.BufferSize = TargetHeight * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
    }
    //	set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.Width = TargetWidth;
    TargetImage.Params.Height = TargetHeight;
    RECT ZeroRect = {0, 0, 0, 0};
    TargetImage.Params.Region = ZeroRect;

    // copy
    IppStatus Stat;
    IppiSize ROI = {TargetImage.Params.Width, TargetImage.Params.Height};
    int OffsetInLines = SrcImage.Params.Region.top;
    if (SrcImage.Params.BottomUp)
    {
        OffsetInLines = SrcImage.Params.Height - SrcImage.Params.Region.bottom; 	
    }
    Stat = ippiCopy_8u_C4R(SrcImage.pBuffer + (OffsetInLines * SrcImage.StepBytes) + SrcImage.Params.Region.left * 4, 
                            SrcImage.StepBytes, TargetImage.pBuffer, 
                            TargetImage.StepBytes, ROI);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeVerticalFlip(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        TargetImage.pBuffer = ippiMalloc_8u_C4(SrcImage.Params.Width, SrcImage.Params.Height, &TargetImage.StepBytes); 
        TargetImage.BufferSize = SrcImage.Params.Height * TargetImage.StepBytes;
        TargetImage.BufferOwned = true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = !SrcImage.Params.BottomUp;
    
    // flip
    IppiSize ROI = {SrcImage.Params.Width, SrcImage.Params.Height};
    IppStatus Stat = ippiMirror_8u_C4R(SrcImage.pBuffer, SrcImage.StepBytes, TargetImage.pBuffer, TargetImage.StepBytes,
                                        ROI, ippAxsHorizontal);
    return S_OK;
}

//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeToRGB24(CImageData &SrcImage, CImageData &TargetImage, 
                                                          int OutputStridePixels, gsVideoParams	&OutputVideoParams)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < OutputStridePixels * SrcImage.Params.Height * 3)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 24 bits per pixel
        TargetImage.pBuffer = ippiMalloc_8u_C3(OutputStridePixels, SrcImage.Params.Height, 
                                                &TargetImage.StepBytes); 
        TargetImage.StepBytes = OutputStridePixels * 3;
        TargetImage.BufferSize = SrcImage.Params.Height * TargetImage.StepBytes;
        TargetImage.pBuffer = ippsMalloc_8u(TargetImage.BufferSize);

        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = OutputVideoParams.BottomUp;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiCopy_8u_AC4C3R(SrcImage.pBuffer, SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size);
    }
    else
    {
        Stat = ippiCopy_8u_AC4C3R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                            -SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeToYV12(CImageData &SrcImage, CImageData &TargetImage, 
                                                         int OutputStridePixels)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < OutputStridePixels * SrcImage.Params.Height * 3 / 2)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 12 bits per pixel
        TargetImage.BufferSize = OutputStridePixels * SrcImage.Params.Height * 3 / 2;
        TargetImage.pBuffer = ippsMalloc_8u(TargetImage.BufferSize); 
        TargetImage.BufferOwned = true;
        TargetImage.StepBytes = TargetImage.BufferSize / SrcImage.Params.Height;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = 0;

    // prepare arrays
    Ipp8u *pDst[3];
    int DstStep[3];

    pDst[0]		= TargetImage.pBuffer;
    DstStep[0]	= OutputStridePixels;
    pDst[1]		= pDst[0] + DstStep[0] * SrcImage.Params.Height;
    DstStep[1]	= OutputStridePixels / 2;
    pDst[2]		= pDst[1] + DstStep[1] * SrcImage.Params.Height / 2;
    DstStep[2]	= OutputStridePixels / 2;
    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiBGRToYCrCb420_8u_AC4P3R(SrcImage.pBuffer, SrcImage.StepBytes,
                                        pDst, DstStep, Size);
    }
    else
    {
        Stat = ippiBGRToYCrCb420_8u_AC4P3R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                        -SrcImage.StepBytes,
                                        pDst, DstStep, Size);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeToYUY2(CImageData &SrcImage, CImageData &TargetImage, 
                                                         int OutputStridePixels)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < OutputStridePixels * SrcImage.Params.Height * 2)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 16 bits per pixel
        TargetImage.BufferSize	= OutputStridePixels * SrcImage.Params.Height * 2;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize);
        TargetImage.StepBytes	= TargetImage.BufferSize / SrcImage.Params.Height;
        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = 0;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiBGRToYCbCr422_8u_AC4C2R(SrcImage.pBuffer, SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size);
    }
    else
    {
        Stat = ippiBGRToYCbCr422_8u_AC4C2R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                            -SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeFromYUY2ToRGB32(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 32 bits per pixel
        TargetImage.BufferSize	= SrcImage.Params.Width * SrcImage.Params.Height * 4;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize);
        TargetImage.StepBytes	= TargetImage.BufferSize / SrcImage.Params.Height;
        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = SrcImage.Params.BottomUp;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiYCbCr422ToBGR_8u_C2C4R(SrcImage.pBuffer, SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }
    else
    {
        Stat = ippiYCbCr422ToBGR_8u_C2C4R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                            -SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeFromUYVYToRGB32(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 32 bits per pixel
        TargetImage.BufferSize	= SrcImage.Params.Width * SrcImage.Params.Height * 4;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize);
        TargetImage.StepBytes	= TargetImage.BufferSize / SrcImage.Params.Height;
        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = SrcImage.Params.BottomUp;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiCbYCr422ToBGR_8u_C2C4R(SrcImage.pBuffer, SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }
    else
    {
        Stat = ippiCbYCr422ToBGR_8u_C2C4R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                            -SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeFromRGB24ToRGB32(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 32 bits per pixel
        TargetImage.BufferSize	= SrcImage.Params.Width * SrcImage.Params.Height * 4;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize);
        TargetImage.StepBytes	= TargetImage.BufferSize / SrcImage.Params.Height;
        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = SrcImage.Params.BottomUp;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiCopy_8u_C3AC4R(SrcImage.pBuffer, SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size);
    }
    else
    {
        Stat = ippiCopy_8u_C3AC4R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                            -SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeFromYV12ToRGB32(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 32 bits per pixel
        TargetImage.BufferSize	= SrcImage.Params.Width * SrcImage.Params.Height * 4;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize);
        TargetImage.StepBytes	= TargetImage.BufferSize / SrcImage.Params.Height;
        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = SrcImage.Params.BottomUp;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    // prepare arrays
    const Ipp8u *pSrc[3];
    int SrcStep[3];
    int SrcYStride = (SrcImage.BufferSize * 2 / 3) / SrcImage.Params.Height;

    pSrc[0]		= SrcImage.pBuffer;
    SrcStep[0]	= SrcYStride;
    pSrc[1]		= pSrc[0] + SrcStep[0] * SrcImage.Params.Height;
    SrcStep[1]	= SrcYStride / 2;
    pSrc[2]		= pSrc[1] + SrcStep[1] * SrcImage.Params.Height / 2;
    SrcStep[2]	= SrcYStride / 2;

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiYCrCb420ToRGB_8u_P3C4R(pSrc, SrcStep, TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }
    else
    {
        Stat = ippiYCrCb420ToRGB_8u_P3C4R(pSrc, SrcStep, TargetImage.pBuffer + (TargetImage.Params.Height - 1) * TargetImage.StepBytes, 
                                        -TargetImage.StepBytes, Size, 0);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT	CgsVideoConformingFilter::MakeFormatChangeFromHDYCToRGB32(CImageData &SrcImage, CImageData &TargetImage)
{
    // init target
    if (TargetImage.pBuffer 
        && TargetImage.BufferSize < SrcImage.Params.Width * SrcImage.Params.Height * 4)
    {
        TargetImage.Clean();		
    }
    if(!TargetImage.pBuffer)
    {
        // 32 bits per pixel
        TargetImage.BufferSize	= SrcImage.Params.Width * SrcImage.Params.Height * 4;
        TargetImage.pBuffer		= ippsMalloc_8u(TargetImage.BufferSize);
        TargetImage.StepBytes	= TargetImage.BufferSize / SrcImage.Params.Height;
        TargetImage.BufferOwned	= true;
    }
    // set target params
    TargetImage.Params = SrcImage.Params;
    TargetImage.Params.BottomUp = SrcImage.Params.BottomUp;

    IppiSize Size = {SrcImage.Params.Width, SrcImage.Params.Height};

    IppStatus Stat;
    if (TargetImage.Params.BottomUp == SrcImage.Params.BottomUp)
    {
        Stat = ippiCbYCr422ToBGR_709HDTV_8u_C2C4R(SrcImage.pBuffer, SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }
    else
    {
        Stat = ippiCbYCr422ToBGR_709HDTV_8u_C2C4R(SrcImage.pBuffer + (SrcImage.Params.Height - 1) * SrcImage.StepBytes, 
                                            -SrcImage.StepBytes,
                                            TargetImage.pBuffer, TargetImage.StepBytes, Size, 0);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
int CgsVideoConformingFilter::GetStrideInPixels(CMediaType &mtType)
{
    if (mtType.majortype == MEDIATYPE_Video
        && mtType.cbFormat && mtType.pbFormat)
    {
        BITMAPINFOHEADER *pBmih = 0;
        VIDEOINFOHEADER2 *pVih2 = 0;
        VIDEOINFOHEADER *pVih	= 0;

        if (mtType.formattype == FORMAT_VideoInfo2)
        {
            pVih2 = (VIDEOINFOHEADER2 *)mtType.pbFormat;
            pBmih = &pVih2->bmiHeader;
        }
        if (mtType.formattype == FORMAT_VideoInfo)
        {
            pVih = (VIDEOINFOHEADER *)mtType.pbFormat;
            pBmih = &pVih->bmiHeader;
        }
        if (pBmih)
        {
            return pBmih->biWidth;
        }
    }
    return 0;
}
//------------------------------------------------------------------------------
bool CgsVideoConformingFilter::IsBottomUp(CMediaType &mtType)
{
    if (mtType.majortype == MEDIATYPE_Video
        && mtType.cbFormat && mtType.pbFormat)
    {
        BITMAPINFOHEADER *pBmih = 0;
        VIDEOINFOHEADER2 *pVih2 = 0;
        VIDEOINFOHEADER *pVih	= 0;

        if (mtType.formattype == FORMAT_VideoInfo2)
        {
            pVih2 = (VIDEOINFOHEADER2 *)mtType.pbFormat;
            pBmih = &pVih2->bmiHeader;
        }
        if (mtType.formattype == FORMAT_VideoInfo)
        {
            pVih = (VIDEOINFOHEADER *)mtType.pbFormat;
            pBmih = &pVih->bmiHeader;
        }
        if (pBmih)
        {
            return (mtType.subtype == MEDIASUBTYPE_RGB32 || mtType.subtype == MEDIASUBTYPE_RGB24)
                    && pBmih->biHeight > 0;
        }
    }
    return false;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsVideoConformingFilter::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsVideoConformingProp;
    return S_OK;
}
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsVideoConformingFilter::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsVideoConformingFilter;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsVideoConformingFilter::SizeMax()
{
    return sizeof(m_Params) + sizeof(m_InputForcingParams) + sizeof(m_AllowedInputFormats);
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsVideoConformingFilter::WriteToStream(IStream *pStream)
{
    CAutoLock cAutoLock(&m_ParamLock);
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    ULONG Written;
    hr = pStream->Write(&m_InputForcingParams, sizeof(m_InputForcingParams), &Written);
    CHECK_HR(hr)
    hr = pStream->Write(&m_Params, sizeof(m_Params), &Written);
    CHECK_HR(hr)
    hr = pStream->Write(&m_AllowedInputFormats, sizeof(m_AllowedInputFormats), &Written);
    CHECK_HR(hr)

    return S_OK;
} 
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsVideoConformingFilter::ReadFromStream(IStream *pStream)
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
    gsConformingParams Var;
    int iVar;
    hr = pStream->Read(&Var, sizeof(m_InputForcingParams), &Read);
    CHECK_HR(hr)

    // set values via control interface
    hr = this->SetInputParamsForcing(&Var);
    CHECK_HR(hr)

    hr = pStream->Read(&Var, sizeof(m_Params), &Read);
    CHECK_HR(hr)

    // set values via control interface
    hr = this->SetParams(&Var);
    CHECK_HR(hr)

    hr = pStream->Read(&iVar, sizeof(iVar), &Read);
    CHECK_HR(hr)

    // set values via control interface
    hr = this->SetAllowedInputFormats(iVar);
    CHECK_HR(hr)

    return S_OK;
}
//------------------------------------------------------------------------------
//	CTransformWorker class definition
//------------------------------------------------------------------------------
//	Main place
//	Here we do all input image(s) transformations and get output image
//------------------------------------------------------------------------------
HRESULT CTransformWorker::WorkerMethod()
{
    //	Call transform method implemented in parent filter
    HRESULT hr = m_pFilter->DoTransform(&Params, &m_Variables);  
    //	After return we must leave smart pointers in Param struct released
    Params.pInSamplePrev.pSample	= NULL;
    Params.pInSample.pSample		= NULL;
    Params.pOutSample.pSample		= NULL;
    if (Params.hDoneEvent)
    {
        //	inform caller that job is done
        try
        {
            //	handle may be closed already
            SetEvent(Params.hDoneEvent);
        }
        catch(...){}
    }
    return hr;
}
//------------------------------------------------------------------------------
//	CDeliveryQueue class definition
//------------------------------------------------------------------------------
CDeliveryQueue::CDeliveryQueue(IPin *pInputPin, HRESULT   *phr, CgsVideoConformingFilter *pFilter)
    : CCommonWorker(pFilter)
{
    if (!pInputPin || !phr || !pFilter)
    {
        return;
    }
    m_pInputPin = pInputPin;
    m_pPin		= pInputPin;
    m_pFilter->m_bEOSDelivered = false;

    if (!m_pInputPin)
    {
        *phr = E_NOINTERFACE;
        return;
    }
    m_bFlushing = false;
    m_phWorkersDoneEvents = new(nothrow) HANDLE[pFilter->m_WorkersCount];
    for (int i = 0; i < pFilter->m_WorkersCount; i++)
    {
        //	create worker
        m_Workers.Add(new(nothrow) CTransformWorker(pFilter));
        //	fill done events array
        m_phWorkersDoneEvents[i] = m_Workers[i]->GetDoneEventHandle();
    }
}
//------------------------------------------------------------------------------
//	Delete variables in some good order
CDeliveryQueue::~CDeliveryQueue()
{
    {
        //	lock list 
        CAutoLock LockQueue(this);
        //	set flushing flag
        m_bFlushing = true;
        //	clear list
        m_List.Clear();
        //	release lock
    }
    //	wait for processing workers finish their job
    for (int i = 0; i < m_Workers.Count(); i++)
    {
        m_Workers[i]->WaitDone();
    }
    //	wait for delivery worker done current job
    WaitDone();
    //	delete workers
    m_Workers.Clear();
    //	delete delivery worker
    Quit();

    delete[] m_phWorkersDoneEvents;
}
//------------------------------------------------------------------------------
//	Waits while some worker become idle
CTransformWorker *CDeliveryQueue::GetFreeWorker()
{
    DWORD dwRet = WaitForMultipleObjects(m_Workers.Count(), m_phWorkersDoneEvents, FALSE, INFINITE);
    int Index = dwRet - WAIT_OBJECT_0;
    if (Index >= 0 && Index < m_Workers.Count())
    {
        return m_Workers[Index];
    }
    return NULL;
}
//------------------------------------------------------------------------------
//	Inform delivery queue about new item
void CDeliveryQueue::ThereIsJob()
{
    SetEvent(m_StartEvent);
}
//------------------------------------------------------------------------------
//	Add item to queue
void CDeliveryQueue::AddToList(CDeliveryItem *pItem)
{
    if (pItem)
    {
        //	lock list and add new item to it
        CAutoLock LockQueue(this);
        if (m_bFlushing)
        {
            //	caller suggest queue will own this Item
            //	so we have to delete it ourselves
            SetEventUsage(pItem->hDoneEvent, false);
            delete pItem;
            return;
        }
        pItem->hDoneEvent = GetFreeEvent();
        ResetEvent(pItem->hDoneEvent);
        //	Run worker
        if (pItem->pWorker)
        {
            pItem->pWorker->Params.hDoneEvent = pItem->hDoneEvent;
            pItem->pWorker->BeginJob();
        }

        m_List.Add(pItem);
        //	inform delivery thread
        ThereIsJob();
    }
}
//------------------------------------------------------------------------------
//	Init processing and place output sample in queue
HRESULT CDeliveryQueue::Receive(IMediaSample *pSample, CWorkerParams *pParams)
{
    if (!m_pInputPin)
    {
        return E_NOINTERFACE;
    }
    CheckPointer(pSample, E_INVALIDARG);

    CDeliveryItem *pNew = new(nothrow) CDeliveryItem;
    if (!pNew)
    {
        LOG((_T("[%08X] Receive. New CDeliveryItem failed. Line:%d"), this,  __LINE__));
        return E_OUTOFMEMORY;
    }

    pNew->pSample = pSample;

    if (!pParams)
    {
        //	does not need to be processed by workers
        //	just place in queue
        pNew->Type = ikSample;
    }
    else
    {
        //	we need to start processing job and then add item
        //	to queue
        pNew->Type = ikSampleForProcessing;
        //	wait while some worker becomes free
        pNew->pWorker = GetFreeWorker();
        //	Copy worker params
        if (pNew->pWorker)
        {
            pNew->pWorker->Params	= *pParams;
        }
        
    }

    AddToList(pNew);

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CDeliveryQueue::NewSegment(REFERENCE_TIME tStart, REFERENCE_TIME tStop, double dRate)
{
    if (!m_pInputPin)
    {
        return E_NOINTERFACE;
    }
    CDeliveryItem *pNew = new(nothrow) CDeliveryItem;
    if (!pNew)
    {
        LOG((_T("[%08X] NewSegment. New CDeliveryItem failed. Line:%d"), this,  __LINE__));
        return E_OUTOFMEMORY;
    }

    pNew->Type		= ikSegment;
    pNew->iiStart	= tStart;
    pNew->iiStop	= tStop;
    pNew->dRate		= dRate;

    AddToList(pNew);

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CDeliveryQueue::EOS(void)
{
    if (!m_pInputPin)
    {
        return E_NOINTERFACE;
    }
    CDeliveryItem *pNew = new(nothrow) CDeliveryItem;
    if (!pNew)
    {
        LOG((_T("[%08X] EOS. New CDeliveryItem failed. Line:%d"), this, __LINE__));
        return E_OUTOFMEMORY;
    }

    pNew->Type		= ikEOS;

    AddToList(pNew);

    return S_OK;
}
//------------------------------------------------------------------------------
//	Delivery thread
HRESULT CDeliveryQueue::WorkerMethod()
{
    HRESULT hr;
    //	process list of items
    do
    {
        //	will self delete at the end of loop
        std::auto_ptr<CDeliveryItem> pCurItem;
        {
            //	lock list 
            CAutoLock LockQueue(this);
            if (m_bFlushing)
            {
                //	we are flushing
                return S_FALSE;
            }
            if (m_List.Count() == 0)
            {
                return S_OK;
            }
            //	save current Item in smartptr
            pCurItem = std::auto_ptr<CDeliveryItem>(m_List[0]);
            //	zero item in list (otherwise list will call operator delete on its reference)
            m_List[0] = NULL;
            //	and remove from list
            m_List.Delete(0);
        }
        if (pCurItem.get() == NULL)
        {
            return S_OK;
        }
        //	We need to deliver item
        switch (pCurItem->Type)
        {
            case ikEOS:
                {
                    if (!m_pFilter->m_bEOSDelivered)
                    {
                        hr = m_pPin->EndOfStream();
                        m_pFilter->m_bEOSDelivered = true;
                    }
                    break;
                }
            case ikSegment:
                {
                    hr = m_pPin->NewSegment(pCurItem->iiStart, pCurItem->iiStop, pCurItem->dRate);
                    break;
                }
            case ikSample:
                {
                    hr = m_pInputPin->Receive(pCurItem->pSample);
                    break;
                }
            case ikSampleForProcessing:
                {
                    //	wait for worker done his job
                    if (pCurItem->hDoneEvent)
                    {
                        WaitForSingleObject(pCurItem->hDoneEvent, INFINITE);
                        SetEventUsage(pCurItem->hDoneEvent, false);
                    }
                    hr = m_pInputPin->Receive(pCurItem->pSample);
                    if (g_Logger.IsActive())
                    {
                        LONGLONG Start = -1, Stop = -1;
                        pCurItem->pSample->GetTime(&Start, &Stop);
                        LOG((_T("[%08X] CDeliveryQueue::WorkerMethod. Sample (%g[%g] msec) delivered. return hr:x%X. Line:%d"), this, 
                            double((long double)Start / 10000), double((long double)(Stop - Start) / 10000),
                            hr, __LINE__));
                    }
                    break;
                }
        }
    }
    while(!m_bTerminated);

    //	there are no more items in m_List
    //	so return to wait loop

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CDeliveryQueue::BeginFlush(void)
{
    //	Pass downstream
    if (m_pPin)
    {
        m_pPin->BeginFlush();
    }
    {
        //	lock list 
        CAutoLock LockQueue(this);
        //	set flushing flag
        m_bFlushing = true;
        //	clear list
        m_List.Clear();
        //	release lock
    }
    //	wait for processing workers finish their job
    for (int i = 0; i < m_Workers.Count(); i++)
    {
        m_Workers[i]->WaitDone();
    }
    //	wait for delivery worker done current job
    WaitDone();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CDeliveryQueue::EndFlush(void)
{
    {
        //	lock list ?
        CAutoLock LockQueue(this);
        //	set flushing flag
        m_bFlushing = false;
    }
    //	Pass downstream
    if (m_pPin)
    {
        m_pPin->EndFlush();
    }

    return S_OK;
}
//------------------------------------------------------------------------------
void CDeliveryQueue::SetEventUsage(HANDLE hEvent, bool bInUse)
{
    //	lock list 
    CAutoLock LockQueue(this);

    int Pos = m_DoneEventsList.IndexOfEvent(hEvent);
    if (Pos != -1)
    {
        m_DoneEventsList[Pos]->InUse = bInUse;
    }
}
//------------------------------------------------------------------------------
//	Finds or create new free event, marks it as InUse and return it's handle
HANDLE CDeliveryQueue::GetFreeEvent()
{
    //	lock list 
    CAutoLock LockQueue(this);

    int i;
    for (i = 0; i < m_DoneEventsList.Count(); i++)
    {
        if (!m_DoneEventsList[i]->InUse)
        {
            m_DoneEventsList[i]->InUse = true;
            return m_DoneEventsList[i]->hEvent;
        }
    }
    CDoneEvent *pNewEl = 0;
    m_DoneEventsList.Add(pNewEl = new(nothrow) CDoneEvent);
    if (!pNewEl)
    {
        return NULL;
    }
    pNewEl->InUse = true;
    return pNewEl->hEvent;
}
//------------------------------------------------------------------------------
