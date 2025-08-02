//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include <streams.h>     // DirectShow (includes windows.h)
#include "gsScenesDetector_h.h"
#define CutKindMasks_DEFINED
#define AUTOLOCK_IS_KNOWN
#include "VclAnalogs.h"
#include <atlbase.h>
#include "CScenesDetector.h"

#define NANO 10000000
#define MSEC 10000
//------------------------------------------------------------------------------
inline bool operator == (_ScenesDetectorParameters L, _ScenesDetectorParameters R)
{
    return	L.Threshold == R.Threshold
        && L.CanUseYuvInput == R.CanUseYuvInput
        && L.CanUseRgbInput == R.CanUseRgbInput
        && L.WorkInYuv == R.WorkInYuv
        && L.LowLumaThreshold == R.LowLumaThreshold
        && L.HighLumaThreshold == R.HighLumaThreshold
        && L.TargetImageThreshold == R.TargetImageThreshold
        && L.ColorThresholds.BV == R.ColorThresholds.BV
        && L.ColorThresholds.GU == R.ColorThresholds.GU
        && L.ColorThresholds.RY == R.ColorThresholds.RY
        && L.ColorValues.BV == R.ColorValues.BV
        && L.ColorValues.GU == R.ColorValues.GU
        && L.ColorValues.RY == R.ColorValues.RY
        && L.SameImageThreshold == R.SameImageThreshold
        && L.PeriodicalCutInterval == R.PeriodicalCutInterval
        && L.GiveImages == R.GiveImages
        ;
}
inline bool operator != (_ScenesDetectorParameters L, _ScenesDetectorParameters R)
{
    return !(L == R);
}
//------------------------------------------------------------------------------
inline ColorTriple  ConvertColorTriple(_ColorTriple &R)
{
    ColorTriple L;
    L.RY = R.RY;
    L.GU = R.GU;
    L.BV = R.BV;
    return L;
}
//------------------------------------------------------------------------------
inline ScenesDetectorParameters& Assign(ScenesDetectorParameters &L, _ScenesDetectorParameters &R)
{
    L.LowLumaThreshold	= R.LowLumaThreshold;
    L.Threshold			= R.Threshold;
    L.HighLumaThreshold	= R.HighLumaThreshold;
    L.TargetImageThreshold	= R.TargetImageThreshold;
//	L.CanUseYuvInput	= R.CanUseYuvInput;
//	L.CanUseRgbInput	= R.CanUseRgbInput;
    L.WorkInYuv			= R.WorkInYuv;
    L.ColorThresholds	= ConvertColorTriple(R.ColorThresholds);
    L.ColorValues		= ConvertColorTriple(R.ColorValues);
    L.SameImageThreshold = R.SameImageThreshold;
    L.PeriodicalCutInterval = R.PeriodicalCutInterval;
    L.GiveImages		= R.GiveImages;
    return L;
}
//------------------------------------------------------------------------------
typedef struct CALLBACK_INFO
{
    CComPtr<IgsScenesDetectorFilterCallback> pClient;
} CALLBACK_INFO;
//------------------------------------------------------------------------------
typedef enum EventKinds { eiBegin, eiNewScene, eiEnd } EventKinds;
class CEventInfo
{
public:
    EventKinds	Type; 
    LONGLONG	Time;
    int			CutKind;
    CFrameImageStore Image;
    CFrameImageStore PrevImage;
    CEventInfo(){};
    CEventInfo(CEventInfo &R)
    {
        *this = R;
    }
    CEventInfo & operator=(CEventInfo &R)
    {
        Type	= R.Type;
        Time	= R.Time;
        CutKind = R.CutKind;
        //	only one owner allowed
        Image.Attach(R.Image);
        PrevImage.Attach(R.PrevImage);
        return *this;
    };
};
//------------------------------------------------------------------------------
//	CgsScenesDetectorFilter 
//------------------------------------------------------------------------------
class CgsScenesDetectorFilter : public CTransInPlaceFilter,
                        public IgsScenesDetector,
                        public ISpecifyPropertyPages,
                        public CPersistStream,
                        public CSceneDetectorCallback
{
public:
    CgsScenesDetectorFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
    ~CgsScenesDetectorFilter();

//	friend CgsScenesDetectorFilterOutputPin;
//	friend CgsScenesDetectorFilterInputPin;
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    // -------------------
    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

    //	override base class abstract methods
    virtual HRESULT CheckInputType(const CMediaType* mtIn);
    virtual HRESULT Transform(IMediaSample *pSample);

    //	control interface methods
    virtual HRESULT __stdcall SetParams(_ScenesDetectorParameters *pParams);
    virtual HRESULT __stdcall GetParams(_ScenesDetectorParameters *pParams);
    virtual HRESULT __stdcall SetTargetImage(BYTE *pBuffer, int BufferSize, int Width, int Height);
    virtual HRESULT __stdcall GetTargetImage(BYTE *pBuffer, int *pBufferSize, int *pWidth, int *pHeight);
    virtual HRESULT __stdcall RegisterCallback(IgsScenesDetectorFilterCallback *pCallback);
    virtual HRESULT __stdcall UnregisterCallback(IgsScenesDetectorFilterCallback *pCallback);
    virtual HRESULT __stdcall GetScenesCount(int *pCount);
    virtual HRESULT __stdcall GetScene(int Index, LONGLONG *pTime, int *pCutKind);

    //	override base class helpers
    virtual HRESULT StartStreaming(void);
    virtual HRESULT StopStreaming(void);

    //	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int		SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
    DWORD	GetSoftwareVersion(void) { return 4; };

    //	callback interface for scene detector class
    virtual void AtBegin();
    virtual void AtEnd();
    virtual void AtNewScene(LONGLONG Time, int CutKind, CFrameImageStore &Image, CFrameImageStore &PreviousImage);
    virtual void Log(LPTSTR pszMessage);

protected:

    //	Detector
    CScenesDetector	m_Detector;
    //	Detector critical section
    CCritSec	m_DetectorLock; 

    //	Private critical section
    CCritSec	m_ParamLock; 

    //	Parameters
    _ScenesDetectorParameters	m_DetectorParams;
    CFrameImageStore			m_TargetImage;

    //	callbacks list
    CCommonList<CALLBACK_INFO>	m_CallbackList;

    //	events delivering variables
    CCommonList<CEventInfo>		m_EventsList;
    CCritSec					m_EventsListLock; 
    HANDLE						m_TerminateEvent;
    HANDLE						m_ReadyForDeliverEvent;
    HANDLE						m_hThread;
    
    // misc vars
    bool						m_bInputIsTopDown;
    bool						m_bIsInputYUV;

    //	events delivering methods
    static DWORD WINAPI InitialThreadProc(LPVOID pv)
    {
        CoInitializeEx(0, COINIT_MULTITHREADED);
        CgsScenesDetectorFilter * pThis = (CgsScenesDetectorFilter *) pv;
        DWORD dwRet = pThis->ThreadProc();
        CoUninitialize();
        return dwRet;
    };
    DWORD __fastcall ThreadProc(void);
    
    //	Load parameters from ini file
    void LoadIniFile();

    void FlipVertical(BYTE *pBuffer, int ScanSize, int Height);

};
//------------------------------------------------------------------------------

