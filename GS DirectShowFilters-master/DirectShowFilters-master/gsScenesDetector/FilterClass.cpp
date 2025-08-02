//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <Dvdmedia.h>
#include "Logger.h"
#include <shlobj.h>
#pragma warning(push)
#pragma warning(disable:4996)
#include <strsafe.h>
#pragma warning(pop)
#include <new>
using namespace std;

extern WCHAR g_wszName[];

//  logging support
extern CLogger g_Logger;
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}
//------------------------------------------------------------------------------
//	CgsScenesDetectorFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsScenesDetectorFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsScenesDetectorFilter *pFilter = new(nothrow) CgsScenesDetectorFilter((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsScenesDetectorFilter::CgsScenesDetectorFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CTransInPlaceFilter(Name, pUnk, CLSID_gsScenesDetectorFilter, phr, FALSE)
, m_Detector(g_Logger.IsActive())
, CPersistStream(pUnk, NULL)
{
    m_bModifiesData = FALSE;
    m_DetectorParams.CanUseYuvInput	= 1;
    m_DetectorParams.CanUseRgbInput	= 1;
    m_DetectorParams.WorkInYuv		= 1;
    m_DetectorParams.Threshold		= 5;
    m_DetectorParams.HighLumaThreshold	= -1;
    m_DetectorParams.LowLumaThreshold = -1;
    m_DetectorParams.TargetImageThreshold = -1;
    m_DetectorParams.ColorValues.RY	= 0;
    m_DetectorParams.ColorValues.GU	= 0;
    m_DetectorParams.ColorValues.BV	= 0;
    m_DetectorParams.ColorThresholds.RY	= -1;
    m_DetectorParams.ColorThresholds.GU	= -1;
    m_DetectorParams.ColorThresholds.BV	= -1;
    m_DetectorParams.SameImageThreshold = -1.;
    m_DetectorParams.PeriodicalCutInterval = 0;
    m_DetectorParams.GiveImages		= 0;

    m_TerminateEvent = CreateEvent(0, TRUE, FALSE, 0);
    m_ReadyForDeliverEvent = CreateEvent(0, TRUE, FALSE, 0);
    DWORD dwThreadID;
    m_hThread = CreateThread(NULL,
                                0,
                                InitialThreadProc,
                                this,
                                0,
                                &dwThreadID);
    LoadIniFile();
}
//------------------------------------------------------------------------------
CgsScenesDetectorFilter::~CgsScenesDetectorFilter()
{
    if (SetEvent(m_TerminateEvent))
    {
        WaitForSingleObject(m_hThread, INFINITE);
    }
    CloseHandle(m_hThread);
    CloseHandle(m_TerminateEvent);
    CloseHandle(m_ReadyForDeliverEvent);
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsScenesDetectorFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsScenesDetector)) 
    {
        return GetInterface((IgsScenesDetector *) this, ppv);
    } 
    if (riid == IID_ISpecifyPropertyPages) 
    {
        return GetInterface((ISpecifyPropertyPages *) this, ppv);
    } 
    if (riid == IID_IPersistStream) 
    {
        return GetInterface((IPersistStream *) this, ppv);
    } 
    return CTransInPlaceFilter::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
STDMETHODIMP CgsScenesDetectorFilter::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsScenesDetectorProp;
    return S_OK;
}
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsScenesDetectorFilter::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsScenesDetectorFilter;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsScenesDetectorFilter::SizeMax()
{
    return sizeof(m_DetectorParams) + sizeof(int) * 3 + m_TargetImage.BufferSize;
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsScenesDetectorFilter::WriteToStream(IStream *pStream)
{
    CAutoLock cAutoLock(&m_ParamLock);
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    ULONG Written;
    hr = pStream->Write(&m_DetectorParams, sizeof(m_DetectorParams), &Written);
    if (FAILED(hr)) { return hr;}

    hr = pStream->Write(&m_TargetImage.BufferSize, sizeof(m_TargetImage.BufferSize), &Written);
    if (FAILED(hr)) { return hr;}
    hr = pStream->Write(&m_TargetImage.Width, sizeof(m_TargetImage.Width), &Written);
    if (FAILED(hr)) { return hr;}
    hr = pStream->Write(&m_TargetImage.Height, sizeof(m_TargetImage.Height), &Written);
    if (FAILED(hr)) { return hr;}
    if (m_TargetImage.BufferSize && m_TargetImage.pBuffer)
    {
        hr = pStream->Write(m_TargetImage.pBuffer, m_TargetImage.BufferSize, &Written);
        if (FAILED(hr)) { return hr;}
    }

    return S_OK;
} 
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsScenesDetectorFilter::ReadFromStream(IStream *pStream)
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
    _ScenesDetectorParameters Var;
    hr = pStream->Read(&Var, sizeof(Var), &Read);
    if (FAILED(hr)) { return hr;}

    // set values via control interface
    hr = this->SetParams(&Var);
    if (FAILED(hr)) { return hr;}

    int iVal, iVal2, iVal3;
    hr = pStream->Read(&iVal, sizeof(iVal), &Read);
    if (FAILED(hr)) { return hr;}
    hr = pStream->Read(&iVal2, sizeof(iVal2), &Read);
    if (FAILED(hr)) { return hr;}
    hr = pStream->Read(&iVal3, sizeof(iVal3), &Read);
    if (FAILED(hr)) { return hr;}

    if (iVal)
    {
        BYTE *pBuf = (BYTE*)CoTaskMemAlloc(iVal);
        hr = pStream->Read(pBuf, iVal, &Read);
        if (FAILED(hr)) 
        { 
            CoTaskMemFree(pBuf);
            return hr;
        }
        CAutoLock cAutoLock(&m_ParamLock);
        m_TargetImage.pBuffer = pBuf;
        m_TargetImage.BufferSize = iVal;
        m_TargetImage.Width = iVal2;
        m_TargetImage.Height = iVal3;
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorFilter::CheckInputType(const CMediaType* mtIn)
{
    if (mtIn->majortype == MEDIATYPE_Video)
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
            if (pBmih && pBmih->biHeight < 0)
            {
                //	we do not allow VMR renderer to connect
                return VFW_E_TYPE_NOT_ACCEPTED;
            }
            // final checks
            if (m_DetectorParams.CanUseYuvInput && mtIn->subtype == MEDIASUBTYPE_YUY2
                || m_DetectorParams.CanUseRgbInput && mtIn->subtype == MEDIASUBTYPE_RGB24)
            {
                return S_OK;
            }
        }
    }
    return VFW_E_TYPE_NOT_ACCEPTED;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorFilter::Transform(IMediaSample *pSample)
{
    if (!m_pInput->IsConnected())
    {
        return S_OK;
    }
    BYTE *pBuffer = NULL;
    int BufferSize = 0;
    LONGLONG SampleStartTime = -1;
    LONGLONG SampleStopTime = -1;
    HRESULT hr;
    BufferSize = pSample->GetActualDataLength();
    hr = pSample->GetPointer(&pBuffer);
    if (FAILED(hr))
    {
        return S_OK;
    }
    hr = pSample->GetTime(&SampleStartTime, &SampleStopTime);
    if (FAILED(hr))
    {
        return S_OK;
    }
    //	calculate media time from stream times
    SampleStartTime += m_pInput->CurrentStartTime();
    SampleStopTime += m_pInput->CurrentStartTime();

    //	lock detector
    CAutoLock cLock(&m_DetectorLock);
    hr = m_Detector.ProcessFrame(pBuffer, BufferSize, SampleStartTime, SampleStopTime);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorFilter::StartStreaming(void)
{
    if (!m_pInput->IsConnected())
    {
        return S_OK;
    }
    BITMAPINFOHEADER *pBmih = 0;
    if (m_pInput->CurrentMediaType().formattype == FORMAT_VideoInfo2)
    {
        VIDEOINFOHEADER2 *pVih = (VIDEOINFOHEADER2 *)m_pInput->CurrentMediaType().pbFormat;
        pBmih = &pVih->bmiHeader;
    }
    if (m_pInput->CurrentMediaType().formattype == FORMAT_VideoInfo)
    {
        VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)m_pInput->CurrentMediaType().pbFormat;
        pBmih = &pVih->bmiHeader;
    }
    if (!pBmih)
    {
        return S_OK;
    }
    m_bIsInputYUV = m_pInput->CurrentMediaType().subtype == MEDIASUBTYPE_YUY2 ? true : false;

    ScenesDetectorParameters Params;
    Assign(Params, m_DetectorParams);
    Params.TargetImage.Copy(m_TargetImage);
    Params.UseYuvInput = m_bIsInputYUV;

    // determine input memory orientation
    m_bInputIsTopDown = true;
    if (!Params.UseYuvInput)
    {
        // RGB24
        m_bInputIsTopDown = pBmih->biHeight < 0;	
    }
    // make memory orientation equal
    if (Params.TargetImage.pBuffer && Params.TargetImage.BufferSize && Params.TargetImage.Height)
    {
        if (m_bInputIsTopDown)
        {
            // TargetImage is always BottomUp, so let's rearrange it
            FlipVertical(Params.TargetImage.pBuffer, Params.TargetImage.BufferSize / Params.TargetImage.Height, Params.TargetImage.Height); 
        }
    }

    //	lock detector
    CAutoLock cLock(&m_DetectorLock);
    m_Detector.Begin(pBmih->biWidth, pBmih->biHeight, Params, this);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorFilter::StopStreaming(void)
{
    //	lock detector
    CAutoLock cLock(&m_DetectorLock);
    m_Detector.End();
    return S_OK;
}
//------------------------------------------------------------------------------
//	Control interface methods
//------------------------------------------------------------------------------
HRESULT __stdcall CgsScenesDetectorFilter::SetParams(_ScenesDetectorParameters *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (m_DetectorParams != *pParams)
    {
        if (m_State != State_Stopped)
        {
            return VFW_E_WRONG_STATE;
        }
        if ((m_pInput && m_pInput->IsConnected()))
        {
            if (m_DetectorParams.CanUseYuvInput != pParams->CanUseYuvInput
                || m_DetectorParams.CanUseRgbInput != pParams->CanUseRgbInput)
            {
                return VFW_E_WRONG_STATE;
            }
        }
        #define CHECK_BOUNDS(val, min, max) (((val) >= (min)) && ((val) <= (max)))
        if (   !CHECK_BOUNDS(pParams->Threshold, -1, 255)
            || !CHECK_BOUNDS(pParams->LowLumaThreshold, -1, 255)
            || !CHECK_BOUNDS(pParams->HighLumaThreshold, -1, 255)
            || !CHECK_BOUNDS(pParams->TargetImageThreshold, -1, 255)
            || !CHECK_BOUNDS(pParams->ColorThresholds.RY, -1, 255)
            || !CHECK_BOUNDS(pParams->ColorThresholds.GU, -1, 255)
            || !CHECK_BOUNDS(pParams->ColorThresholds.BV, -1, 255)
            )
        {
            return E_INVALIDARG;
        }
        #undef CHECK_BOUNDS
        m_DetectorParams = *pParams;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsScenesDetectorFilter::GetParams(_ScenesDetectorParameters *pParams)
{
    CheckPointer(pParams, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    *pParams = m_DetectorParams;
    return S_OK;
}
//------------------------------------------------------------------------------
//	Pass NULL in pBuffer to reset current image
HRESULT __stdcall CgsScenesDetectorFilter::SetTargetImage(BYTE *pBuffer, 
                                        int BufferSize, int Width, int Height)
{
    CAutoLock cParamslock(&m_ParamLock);
    CAutoLock cFilterState(&m_csFilter);
    if (!BufferSize || !Width || !Height)
    {
        return E_INVALIDARG;
    }

    m_TargetImage.Free();
    if (pBuffer != NULL)
    {
        m_TargetImage.Copy(0, 0, pBuffer, BufferSize, false, Width, Height);
    }
    
    return S_OK;
}
//------------------------------------------------------------------------------
//	returns 0 in *pBufferSize if image is not set
//	returns requested buffer size in *pBufferSize if *pBufferSize==0
HRESULT __stdcall CgsScenesDetectorFilter::GetTargetImage(BYTE *pBuffer, 
                                        int *pBufferSize, int *pWidth, int *pHeight)
{
    CheckPointer(pBufferSize, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    if (!m_TargetImage.pBuffer)
    {
        // there is no image
        *pBufferSize = 0;
        return S_OK;
    }
    if (*pBufferSize == 0)
    {
        *pBufferSize = m_TargetImage.BufferSize;
        return S_OK;
    }
    CheckPointer(pBuffer, E_INVALIDARG);
    CheckPointer(pWidth, E_INVALIDARG);
    CheckPointer(pHeight, E_INVALIDARG);
    if (*pBufferSize < m_TargetImage.BufferSize)
    {
        return E_INVALIDARG;
    }
    memcpy(pBuffer, m_TargetImage.pBuffer, m_TargetImage.BufferSize);
    *pBufferSize = m_TargetImage.BufferSize; 
    *pWidth = m_TargetImage.Width; 
    *pHeight = m_TargetImage.Height;
    
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsScenesDetectorFilter::RegisterCallback(IgsScenesDetectorFilterCallback *pCallback)
{
    CheckPointer(pCallback, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    int i;
    for (i = 0; i < m_CallbackList.Count(); i++)
    {
        if (m_CallbackList[i]->pClient == pCallback)
        {
            return S_FALSE;
        }
    }
    CALLBACK_INFO *NewEl = new CALLBACK_INFO;
    NewEl->pClient = pCallback;
    m_CallbackList.Add(NewEl);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsScenesDetectorFilter::UnregisterCallback(IgsScenesDetectorFilterCallback *pCallback)
{
    CheckPointer(pCallback, E_INVALIDARG);
    CAutoLock cParamslock(&m_ParamLock);
    int i;
    for (i = 0; i < m_CallbackList.Count(); i++)
    {
        if (m_CallbackList[i]->pClient == pCallback)
        {
            m_CallbackList.Delete(i);
            return S_OK;
        }
    }
    return S_FALSE;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsScenesDetectorFilter::GetScenesCount(int *pCount)
{
    CheckPointer(pCount, E_POINTER);
    //	lock detector
    CAutoLock cLock(&m_DetectorLock);
    *pCount = m_Detector.ScenesCount();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsScenesDetectorFilter::GetScene(int Index, LONGLONG *pTime, int *pCutKind)
{
    CheckPointer(pTime, E_POINTER);
    CheckPointer(pCutKind, E_POINTER);
    //	lock detector
    CAutoLock cLock(&m_DetectorLock);
    *pTime = m_Detector.SceneTime(Index);
    *pCutKind = m_Detector.SceneKind(Index);
    if (*pTime == -1 && *pCutKind == -1)
    {
        // bad index
        return E_INVALIDARG;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
//	callback interface for scene detector class
//	all methods register event in list to delivery by separate delivery thread
void CgsScenesDetectorFilter::AtBegin()
{
    CEventInfo *NewEl = new CEventInfo;
    NewEl->Type = eiBegin;
    CAutoLock cLock(&m_EventsListLock);
    m_EventsList.Clear();
    m_EventsList.Add(NewEl);
    SetEvent(m_ReadyForDeliverEvent);
}
//------------------------------------------------------------------------------
void CgsScenesDetectorFilter::AtEnd()
{
    CEventInfo *NewEl = new CEventInfo;
    NewEl->Type = eiEnd;
    CAutoLock cLock(&m_EventsListLock);
    m_EventsList.Add(NewEl);
    SetEvent(m_ReadyForDeliverEvent);
}
//------------------------------------------------------------------------------
void CgsScenesDetectorFilter::AtNewScene(LONGLONG Time, int CutKind, CFrameImageStore &Image, CFrameImageStore &PreviousImage)
{
    CEventInfo *NewEl = new CEventInfo;
    NewEl->Type = eiNewScene;
    NewEl->Time = Time;
    NewEl->CutKind = CutKind;
    //	store pImage to EVENT_INFO. It will be freed in delivery thread
    NewEl->Image.Attach(Image);
    //	store pPrevImage to EVENT_INFO. It will be freed in delivery thread
    NewEl->PrevImage.Attach(PreviousImage);
    CAutoLock cLock(&m_EventsListLock);
    m_EventsList.Add(NewEl);
    SetEvent(m_ReadyForDeliverEvent);
}
//------------------------------------------------------------------------------
void CgsScenesDetectorFilter::Log(LPTSTR pszMessage)
{
    LOG((pszMessage));
}
//------------------------------------------------------------------------------
//	events delivery thread
DWORD __fastcall CgsScenesDetectorFilter::ThreadProc(void)
{
    HANDLE Events[2] = {m_TerminateEvent, m_ReadyForDeliverEvent};
    do
    {
        DWORD ret = WaitForMultipleObjects(2, Events, FALSE, INFINITE);
        if (ret == WAIT_OBJECT_0)
        {
            break;
        }
        if (ret != (WAIT_OBJECT_0 + 1))
        {
            break;
        }
        //	process
        ResetEvent(m_ReadyForDeliverEvent);
        bool ListIsEmpty = false;
        CEventInfo Event;
        while (!ListIsEmpty)
        {
            {
                //	lock list
                CAutoLock cLock(&m_EventsListLock);
                if (m_EventsList.Count() == 0)
                {
                    break;
                }
                //	move first event to local variable
                Event = *m_EventsList[0];
                m_EventsList.Delete(0);
                if (m_EventsList.Count() == 0)
                {
                    ListIsEmpty = true;
                }
                //	unlock list
            }	
            //	deliver event
            {
                //	lock params because we will use callbacks list
                CAutoLock cParamslock(&m_ParamLock);
                int i;
                for (i = 0; i < m_CallbackList.Count(); i++)
                {
                    if (m_CallbackList[i]->pClient)
                    {
                        switch (Event.Type)
                        {
                            case eiBegin:
                                m_CallbackList[i]->pClient->AtBegin();
                                break;
                            case eiEnd:
                                m_CallbackList[i]->pClient->AtEnd();
                                break;
                            case eiNewScene:
                                {
                                    _CFrameImage Image;
                                    Image.pBuffer		= Event.Image.pBuffer;
                                    Image.BufferSize	= Event.Image.BufferSize;
                                    Image.Width			= Event.Image.Width;
                                    Image.Height		= Event.Image.Height;
                                    Image.Time			= Event.Image.Time;
                                    _CFrameImage PrevImage;
                                    PrevImage.pBuffer		= Event.PrevImage.pBuffer;
                                    PrevImage.BufferSize	= Event.PrevImage.BufferSize;
                                    PrevImage.Width			= Event.PrevImage.Width;
                                    PrevImage.Height		= Event.PrevImage.Height;
                                    PrevImage.Time			= Event.PrevImage.Time;
                                    if (m_bInputIsTopDown && Image.Height && PrevImage.Height)
                                    {
                                        // make it bottom-up
                                        FlipVertical(Image.pBuffer, Image.BufferSize / Image.Height, Image.Height); 
                                        FlipVertical(PrevImage.pBuffer, PrevImage.BufferSize / PrevImage.Height, PrevImage.Height); 
                                    }
                                    m_CallbackList[i]->pClient->AtNewScene(Event.Time, Event.CutKind, 
                                                &Image, &PrevImage);
                                    break;
                                }
                        }
                    }
                }
            }
        }
    }
    while(1);

    return 0;
}
//------------------------------------------------------------------------------
//	Flips RGB24 image vertically
void CgsScenesDetectorFilter::FlipVertical(BYTE *pBuffer, int ScanSize, int Height)
{
    if (!pBuffer || !ScanSize || !Height)
    {
        return;
    }
    
    BYTE *pTemp = new BYTE[ScanSize];
    
    BYTE *pBegin = pBuffer;
    BYTE *pEnd = pBuffer + (Height - 1) * ScanSize;

    for (int i = 0; i < Height / 2; i++)
    {
        memcpy(pTemp, pBegin, ScanSize);  
        memcpy(pBegin, pEnd, ScanSize);  
        memcpy(pEnd, pTemp, ScanSize);  
        pBegin += ScanSize;
        pEnd -= ScanSize;
    }
    delete[] pTemp;
}
//------------------------------------------------------------------------------
void CgsScenesDetectorFilter::LoadIniFile()
{
    TCHAR *szGeneral = _T("General");
    TCHAR Path[MAX_PATH];
    if (!SUCCEEDED(SHGetFolderPath(NULL, CSIDL_COMMON_DOCUMENTS | CSIDL_FLAG_CREATE, NULL, SHGFP_TYPE_CURRENT, Path)))
    {
        return;
    }
    TCHAR FullName[MAX_PATH];
    if (FAILED(StringCbPrintfEx(FullName, MAX_PATH, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s\\GeminiSoft\\gsScenesDetector\\gsScenesDetector.ini"),
        Path)))
    {
        return;
    }
    m_DetectorParams.CanUseYuvInput = GetPrivateProfileInt(szGeneral, TEXT("CanUseYuvInput"), m_DetectorParams.CanUseYuvInput, FullName);
    m_DetectorParams.CanUseRgbInput = GetPrivateProfileInt(szGeneral, TEXT("CanUseRgbInput"), m_DetectorParams.CanUseRgbInput, FullName);
    m_DetectorParams.WorkInYuv = GetPrivateProfileInt(szGeneral, TEXT("WorkInYuv"), m_DetectorParams.WorkInYuv, FullName);
    m_DetectorParams.Threshold = GetPrivateProfileInt(szGeneral, TEXT("Threshold"), m_DetectorParams.Threshold, FullName);
    m_DetectorParams.LowLumaThreshold = GetPrivateProfileInt(szGeneral, TEXT("LowLumaThreshold"), m_DetectorParams.LowLumaThreshold, FullName);
    m_DetectorParams.HighLumaThreshold = GetPrivateProfileInt(szGeneral, TEXT("HighLumaThreshold"), m_DetectorParams.HighLumaThreshold, FullName);
    m_DetectorParams.TargetImageThreshold = GetPrivateProfileInt(szGeneral, TEXT("TargetImageThreshold"), m_DetectorParams.TargetImageThreshold, FullName);
    m_DetectorParams.ColorThresholds.RY = GetPrivateProfileInt(szGeneral, TEXT("ColorThresholds.RY"), m_DetectorParams.ColorThresholds.RY, FullName);
    m_DetectorParams.ColorThresholds.GU = GetPrivateProfileInt(szGeneral, TEXT("ColorThresholds.GU"), m_DetectorParams.ColorThresholds.GU, FullName);
    m_DetectorParams.ColorThresholds.BV = GetPrivateProfileInt(szGeneral, TEXT("ColorThresholds.BV"), m_DetectorParams.ColorThresholds.BV, FullName);
    m_DetectorParams.ColorValues.RY = GetPrivateProfileInt(szGeneral, TEXT("ColorValues.RY"), m_DetectorParams.ColorValues.RY, FullName);
    m_DetectorParams.ColorValues.GU = GetPrivateProfileInt(szGeneral, TEXT("ColorValues.GU"), m_DetectorParams.ColorValues.GU, FullName);
    m_DetectorParams.ColorValues.BV = GetPrivateProfileInt(szGeneral, TEXT("ColorValues.BV"), m_DetectorParams.ColorValues.BV, FullName);
    {
        TCHAR szpBuf[MAX_PATH];
        TCHAR szpCurrent[MAX_PATH];
        _stprintf_s(szpCurrent, MAX_PATH, _T("%lg"), m_DetectorParams.SameImageThreshold);
        if (GetPrivateProfileString(szGeneral, TEXT("SameImageThreshold"), szpCurrent, szpBuf, MAX_PATH, FullName))
        {
            _stscanf_s(szpBuf, _T("%lg"), &m_DetectorParams.SameImageThreshold);
        }
    }
    m_DetectorParams.GiveImages = GetPrivateProfileInt(TEXT("General"), TEXT("GiveImages"), m_DetectorParams.GiveImages, FullName);
}
//------------------------------------------------------------------------------
