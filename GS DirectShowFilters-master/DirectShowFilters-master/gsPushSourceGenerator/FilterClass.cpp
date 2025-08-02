//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <atlbase.h>
#include <math.h>
#include <Dvdmedia.h>

extern WCHAR g_wszName[];

#define NANO 10000000

//------------------------------------------------------------------------------
//	CgsPushSourceGenerator class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsPushSourceGenerator::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsPushSourceGenerator *pFilter = new(nothrow) CgsPushSourceGenerator((TCHAR *)g_wszName, pUnk, phr);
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
    CgsPushSourceStream *pStream = new(nothrow) CgsPushSourceStream(NAME("Output"), &hr, this, TEXT("Output"));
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
HRESULT __stdcall CgsPushSourceGenerator::SetParam( 
            /* [in] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [in] */ int Count,
            /* [in] */ BOOL CanChangeMTForVMR)
{
    CheckPointer(m_paStreams, E_POINTER);
    CheckPointer(m_paStreams[0], E_POINTER);
    return ((CgsPushSourceStream*)m_paStreams[0])->SetParam(pMediaTypes, Count, CanChangeMTForVMR);
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsPushSourceGenerator::GetParam( 
            /* [out] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [out] */ int *pCount,
            /* [out] */ BOOL *pCanChangeMTForVMR)
{
    CheckPointer(m_paStreams, E_POINTER);
    CheckPointer(m_paStreams[0], E_POINTER);
    return ((CgsPushSourceStream*)m_paStreams[0])->GetParam(pMediaTypes, pCount, pCanChangeMTForVMR);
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
                                    , CSourceSeeking(pObjectName, (IPin*)this, phr, &m_TimesProtect)
{
    m_fFirstSampleDelivered		= FALSE;
    m_rtSampleTime				= 0;
    m_DebugFillColor			= 0;
    m_pCallback					= NULL;
    
    //	for del
    //	SetMediaDuration(10 * UNITS);

    m_CanChangeMTForVMR = false;
    CMediaType DefaultMT;
    DefaultMT.InitMediaType();
    DefaultMT.SetType(&MEDIATYPE_Video);
    DefaultMT.SetSubtype(&MEDIASUBTYPE_RGB24);
    DefaultMT.SetFormatType(&FORMAT_VideoInfo);
    DefaultMT.AllocFormatBuffer(sizeof(VIDEOINFOHEADER));
    VIDEOINFOHEADER *pVH = (VIDEOINFOHEADER*) DefaultMT.Format();
    ZeroMemory(pVH, DefaultMT.FormatLength()); 
    pVH->AvgTimePerFrame = NANO /25;
    pVH->bmiHeader.biSize = sizeof (pVH->bmiHeader);
    pVH->bmiHeader.biBitCount = 24;
    pVH->bmiHeader.biPlanes = 1;
    pVH->bmiHeader.biWidth = 800;
    pVH->bmiHeader.biHeight = 600;
    pVH->bmiHeader.biSizeImage = DIBSIZE(pVH->bmiHeader);

    DefaultMT.lSampleSize = pVH->bmiHeader.biSizeImage;
    m_MediaTypeList.push_back(DefaultMT);
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::Active(void)
{
    // This lock must be held because the function
    // uses m_rtSampleTime, m_fFirstSampleDelivered
    // and m_llSampleMediaTimeStart.
    CAutoLock lShared(&m_TimesProtect);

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
    HRESULT hr, hrRet = E_FAIL;


        //	Check, may be downstream filter changed mediatype?
    {
        CMediaType mtOut;
        AM_MEDIA_TYPE *pMT = NULL;
        hr = pSample->GetMediaType(&pMT);
        if (hr == S_OK && pMT)
        {
            //	Dynamic format change
            mtOut = *pMT;
            DeleteMediaType(pMT);
            //	Inform output pin about type changes
            SetMediaType(&mtOut);
        }
    }

    BYTE *pData = nullptr;
    int BufSize = 0;
    {
        // This lock must be held because this function uses
        // m_rtSampleTime, m_fFirstSampleDelivered and
        // m_llSampleMediaTimeStart.
        CAutoLock lShared(&m_TimesProtect);

        // Set the sample's properties.
        hr = pSample->SetPreroll(FALSE);
        if (FAILED(hr)) { return hr; }

        hr = pSample->SetDiscontinuity(!m_fFirstSampleDelivered);
        if (FAILED(hr)) { return hr; }
    
        hr = pSample->SetSyncPoint(TRUE);
        if (FAILED(hr)) { return hr; }

        if (m_mt.formattype == FORMAT_VideoInfo)
        {
            // do some job, useful for debug output
            VIDEOINFOHEADER *pVH = (VIDEOINFOHEADER*) m_mt.Format();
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

        }
    }
    {
        CAutoLock cAutoLock(&m_ParamLock);	
        if (m_pCallback)
        {
            hrRet = m_pCallback->FillBuffer(pSample, m_Cookie);
        }
        else if (pData && BufSize) 
        {
            //	for debug. fill solid color
            FillMemory(pData, BufSize, m_DebugFillColor);
            m_DebugFillColor = ~m_DebugFillColor;
            hrRet = S_OK;
        }
        else
        {
            hrRet = E_FAIL;
        }
    }
    
    {
        // This lock must be held because this function uses
        // m_rtSampleTime, m_fFirstSampleDelivered and
        // m_llSampleMediaTimeStart.
        CAutoLock lShared(&m_TimesProtect);
        m_fFirstSampleDelivered = TRUE;
        REFERENCE_TIME rtStart, rtStop;
        hr = pSample->GetTime(&rtStart, &rtStop);
        if (SUCCEEDED(hr))
        { 
            m_rtSampleTime = rtStop; // save
        }

    }
    return hrRet;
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
HRESULT CgsPushSourceStream::GetMediaType(int iPosition, CMediaType *pMediaType)
{
    CAutoLock cAutoLock(&m_ParamLock);
    if (iPosition < 0 || iPosition >= int(m_MediaTypeList.size()))
    {
        return VFW_S_NO_MORE_ITEMS;
    }

    *pMediaType = m_MediaTypeList[iPosition];
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::CheckMediaType(const CMediaType *pMediaType)
{
    CheckPointer(pMediaType, E_POINTER);
    CAutoLock cAutoLock(&m_ParamLock);

    // try to find output type in our list
    size_t i;
    for (i = 0; i < m_MediaTypeList.size(); i++)
    {
        if (m_MediaTypeList[i] == *pMediaType)
        {
            return S_OK;
        }
    }
    //	May be this is VMR?
    if (m_CanChangeMTForVMR && pMediaType->majortype == MEDIATYPE_Video)
    {
        for (i = 0; i < m_MediaTypeList.size(); i++)
        {
            // VMR can ask different stride for image
            // in this case it sets negative height
            // width is equal to stride
            // and also there can be additional info after bitmap header so cbFormat also can be changed
            // and sample size also can be different
            // compare all other values


            bool Rez;
            CMediaType *pTmpMediaType = &m_MediaTypeList[i];
            Rez = IsEqualGUID(m_MediaTypeList[i].majortype, pMediaType->majortype) != 0;
            Rez = IsEqualGUID(m_MediaTypeList[i].subtype, pMediaType->subtype) != 0;
            Rez = IsEqualGUID(m_MediaTypeList[i].formattype, pMediaType->formattype) != 0;

            // first compare main fields
            if ((IsEqualGUID(m_MediaTypeList[i].majortype, pMediaType->majortype) == TRUE) &&
                (IsEqualGUID(m_MediaTypeList[i].subtype, pMediaType->subtype) == TRUE) &&
                (IsEqualGUID(m_MediaTypeList[i].formattype, pMediaType->formattype) == TRUE))
            {
                // now compare videoinfoheaders
                BITMAPINFOHEADER *pBmih     = nullptr;
                BITMAPINFOHEADER *pBmihOur  = nullptr;
                int RealWidth   = 0;
                bool bEqualVihs = false;
                #define COMPARE_VIH_FIELD(fieldname) (pVihOur->fieldname == pVih->fieldname)
                if (pMediaType->formattype == FORMAT_VideoInfo)
                {
                    VIDEOINFOHEADER *pVihOur    = (VIDEOINFOHEADER *)m_MediaTypeList[i].pbFormat;
                    VIDEOINFOHEADER *pVih       = (VIDEOINFOHEADER *)pMediaType->pbFormat;
                    pBmihOur = &pVihOur->bmiHeader;
                    pBmih = &pVih->bmiHeader;
                    RealWidth = pVih->rcTarget.right;
                    bEqualVihs = COMPARE_VIH_FIELD(rcSource.left)
                                && COMPARE_VIH_FIELD(rcSource.top)
                                && COMPARE_VIH_FIELD(rcSource.right)
                                && COMPARE_VIH_FIELD(rcSource.bottom)
                                && COMPARE_VIH_FIELD(rcTarget.left)
                                && COMPARE_VIH_FIELD(rcTarget.top)
                                && COMPARE_VIH_FIELD(rcTarget.right)
                                && COMPARE_VIH_FIELD(rcTarget.bottom)
                                && COMPARE_VIH_FIELD(AvgTimePerFrame)
                                ;
                }
                else if (pMediaType->formattype == FORMAT_VideoInfo2)
                {
                    VIDEOINFOHEADER2 *pVihOur    = (VIDEOINFOHEADER2 *)m_MediaTypeList[i].pbFormat;
                    VIDEOINFOHEADER2 *pVih       = (VIDEOINFOHEADER2 *)pMediaType->pbFormat;
                    pBmihOur = &pVihOur->bmiHeader;
                    pBmih = &pVih->bmiHeader;
                    RealWidth = pVih->rcTarget.right;
                    bEqualVihs = COMPARE_VIH_FIELD(rcSource.left)
                                && COMPARE_VIH_FIELD(rcSource.top)
                                && COMPARE_VIH_FIELD(rcSource.right)
                                && COMPARE_VIH_FIELD(rcSource.bottom)
                                && COMPARE_VIH_FIELD(rcTarget.left)
                                && COMPARE_VIH_FIELD(rcTarget.top)
                                && COMPARE_VIH_FIELD(rcTarget.right)
                                && COMPARE_VIH_FIELD(rcTarget.bottom)
                                && COMPARE_VIH_FIELD(AvgTimePerFrame)
                                && COMPARE_VIH_FIELD(dwInterlaceFlags)
                                && COMPARE_VIH_FIELD(dwPictAspectRatioX)
                                && COMPARE_VIH_FIELD(dwPictAspectRatioY)
                                && COMPARE_VIH_FIELD(dwControlFlags)
                                ;
                }
                #undef COMPARE_VIH_FIELD
                if (bEqualVihs && pBmih && pBmihOur && RealWidth && pBmih->biHeight < 0)
                {
                    // this is VMR format query so manually compare significant fields
                    #define COMPARE_BMIH_FIELD(fieldname) (pBmihOur->fieldname == pBmih->fieldname)
                    if (COMPARE_BMIH_FIELD(biPlanes)
                            && COMPARE_BMIH_FIELD(biBitCount) 
                            && COMPARE_BMIH_FIELD(biCompression) 
                            && COMPARE_BMIH_FIELD(biXPelsPerMeter) 
                            && COMPARE_BMIH_FIELD(biYPelsPerMeter) 
                            && abs(pBmihOur->biHeight) == abs(pBmih->biHeight))
                    #undef COMPARE_BMIH_FIELD
                    {
                        // now we can consider that we can support this format
                        return S_OK;                        
                    }

                }
            }
        }
    }

    return E_FAIL;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT __stdcall CgsPushSourceStream::SetParam(
            /* [in] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [in] */ int Count,
            /* [in] */ BOOL CanChangeMTForVMR)
{
    //	we will check connection status
    CAutoLock lock(m_pFilter->pStateLock());
    if (this->IsConnected())
    {
        return VFW_E_WRONG_STATE;
    }
    CheckPointer(pMediaTypes, E_INVALIDARG);
    CAutoLock cAutoLock(&m_ParamLock);

    //	set new values
    m_MediaTypeList.clear();
    for (int i = 0; i < Count; i++)
    {
        m_MediaTypeList.emplace_back(pMediaTypes[i]);
    }
    m_CanChangeMTForVMR = CanChangeMTForVMR != 0;

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsPushSourceStream::GetParam( 
            /* [out] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [out] */ int *pCount,
            /* [out] */ BOOL *pCanChangeMTForVMR)
{
    CheckPointer(pCount, E_INVALIDARG);
    CheckPointer(pCanChangeMTForVMR, E_INVALIDARG);
    
    CAutoLock cAutoLock(&m_ParamLock);
    *pCount = (int)m_MediaTypeList.size();
    *pCanChangeMTForVMR = m_CanChangeMTForVMR;
    if (!pMediaTypes)
    {
        // just return count when pMediaTypes == null
        return S_OK;
    }
    // copy mediatypes
    for (int i = 0; i < m_MediaTypeList.size(); i++)
    {
        CopyMediaType(&pMediaTypes[i], &m_MediaTypeList[i]);
    }
    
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
void CgsPushSourceStream::UpdateFromSeek()
{
    if (ThreadExists()) 
    {
        DeliverBeginFlush();
        if (m_pCallback)
        {
            m_pCallback->SetActive(FALSE, m_Cookie);
        }
        Stop();
        DeliverEndFlush();
        Run();
    }
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsPushSourceStream::NonDelegatingQueryInterface( REFIID riid, void ** ppv )
{
    if (riid == IID_IMediaSeeking) 
    {
        return CSourceSeeking::NonDelegatingQueryInterface( riid, ppv );
    }
    return CSourceStream::NonDelegatingQueryInterface(riid, ppv);
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::OnThreadStartPlay()
{
    if (m_pCallback)
    {
        m_pCallback->SetActive(TRUE, m_Cookie);
    }
    DeliverNewSegment(m_rtStart, m_rtStop, m_dRateSeeking);
    return CSourceStream::OnThreadStartPlay();
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::OnThreadDestroy()
{
    if (m_pCallback)
    {
        m_pCallback->SetActive(FALSE, m_Cookie);
    }
    return CSourceStream::OnThreadDestroy();
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::GetCurrentPosition(LONGLONG *pCurrent)
{
    {   // Scope for critical section lock.
        CAutoLock cAutoLock(&m_TimesProtect);
        if(pCurrent) 
        {
            *pCurrent = /*m_rtStart + */m_rtSampleTime;
        }
    }
    return S_OK;;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::SetPositions( LONGLONG * pCurrent,  DWORD CurrentFlags
                                , LONGLONG * pStop,  DWORD StopFlags )
{
    HRESULT hr = CSourceSeeking::SetPositions(pCurrent, CurrentFlags, pStop, StopFlags);
    {
        CAutoLock cAutoLock(&m_TimesProtect);
        m_rtDuration = m_rtStop;
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::ChangeStart()
{
    {
        CAutoLock cAutoLock(&m_TimesProtect);
        m_rtSampleTime = 0;          // Reset the time stamps.
    }
    UpdateFromSeek();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::ChangeStop()
{
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsPushSourceStream::ChangeRate()
{
    {   // Scope for critical section lock.
        CAutoLock cAutoLockSeeking(CSourceSeeking::m_pLock);
        if( m_dRateSeeking != 1.0 ) // only this rate we support
        {
            m_dRateSeeking = 1.0;  // Reset to a reasonable value.
            return E_FAIL;
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------

