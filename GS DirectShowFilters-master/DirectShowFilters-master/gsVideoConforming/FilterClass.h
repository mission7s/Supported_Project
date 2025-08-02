//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include <streams.h>     // DirectShow (includes windows.h)
#include "gsVideoConforming_h.h"
#include <atlbase.h>
#include <ipp.h>
#include "WorkerTemplate.h"
#define AUTOLOCK_IS_KNOWN
#include "VclAnalogs.h"
#include <new>
using namespace std;

//	Uncomment this if you want to profile filter
//	In this case number of workers will be 1 and after each graph stop
//	performance report will be added to gsVideoConforming.dll.perflog.csv file 
//#define USE_PERF_COUNTERS

#ifdef USE_PERF_COUNTERS
#include "PerfCounter.h"
#endif

#define NANO 10000000
#define MSEC 10000

//------------------------------------------------------------------------------
//	Stores BYTE buffer of image with its attributes
//	and deletes buffer in destructor via ippiFree if BufferOwned == true
class CImageData
{
public:
    BYTE			*pBuffer;
    int				BufferSize;
    int				StepBytes;
    gsVideoParams	Params;
    bool			BufferOwned;
    CImageData()
    {
        pBuffer		= NULL;
        Clean();
    };
    CImageData(CImageData &Right)
    {
        *this = Right;
    };
    void Clean()
    {
        if (pBuffer && BufferOwned)
        {
            ippiFree(pBuffer);	
        }
        pBuffer		= NULL;
        BufferSize	= 0;
        StepBytes	= 0;
        BufferOwned = false;
        ZeroMemory(&Params, sizeof(Params));
    }
    ~CImageData()
    {
        if (pBuffer && BufferOwned)
        {
            ippiFree(pBuffer);	
        }
    }
    CImageData & operator=(CImageData &Right)
    {
        Clean();
        pBuffer		= Right.pBuffer;
        BufferSize	= Right.BufferSize;
        BufferOwned = Right.BufferOwned;
        StepBytes	= Right.StepBytes;
        Params		= Right.Params;
        Right.BufferOwned = false;
        Right.Clean();
        return *this;
    };

};
//------------------------------------------------------------------------------
class CImageDataList : public CCommonList<CImageData>
{
public:
    //	this method is alternate to operator[]
    //	if Count() is less then index it just return requested element
    //	otherwise it creates new elements up to specified and return requested element
    CImageData *SurelyGet(size_t Index)
    {
        if (Index < 0)
        {
            return NULL;
        }
        for (size_t i = Count(); i <= Index; i++)
        {
            Add(new(nothrow) CImageData);
        }
        return m_List[Index];
    };
};
//------------------------------------------------------------------------------
//	Smart ptr for IMediaSample interface and its start/stop values
class CStoredSample
{
public:
    __int64	Start;
    __int64 Stop;
    CComPtr<IMediaSample> pSample;
    CStoredSample()
    {
        Start = 0;
        Stop = 0;
    }
};
//------------------------------------------------------------------------------
class CgsVideoConformingFilter;
class CgsVideoConformingInputPin;
//	Parameters for transform worker

class CWorkerParams
{
public:
    CStoredSample	pInSamplePrev;
    CStoredSample	pInSample;
    CStoredSample	pOutSample;
    HANDLE			hDoneEvent;
    gsVideoParams	InputVideoParams;
    gsVideoParams	OutputVideoParams;
    GUID			OutputSubtype;
    int				OutputStridePixels;
    CWorkerParams()
    {
        hDoneEvent = NULL;
    };
};
//------------------------------------------------------------------------------
//	Transform worker uses these temporary variables during processing
struct CTransformVariables
{
    CImageDataList			pCacheImages;
    CImageData				ResizeTempImage;
    CImageData				DeinterlaceSrcTempImage;
//	int						LastImageIndex;
};
//------------------------------------------------------------------------------
//	Class implements transform worker thread based on CCommonWorker template 
class CTransformWorker : public CCommonWorker<CgsVideoConformingFilter>
{
    friend CgsVideoConformingInputPin;
protected:
    CTransformVariables		m_Variables;
    HRESULT WorkerMethod();

public:
    CTransformWorker(CgsVideoConformingFilter *pFilter)	: CCommonWorker(pFilter) 
    {
//		m_Variables.LastImageIndex = -1;
    };
    CWorkerParams	Params;
};
//------------------------------------------------------------------------------
enum ItemsKinds{ikSample, ikSampleForProcessing, ikSegment, ikEOS};
class CDeliveryItem
{
public:
    ItemsKinds				Type;
    CComPtr<IMediaSample>	pSample;
    CTransformWorker		*pWorker;
    HANDLE					hDoneEvent;
    __int64					iiStart;
    __int64					iiStop;
    double					dRate;
    CDeliveryItem()
    {
        pWorker = NULL;
        hDoneEvent = 0;
    };
};
//------------------------------------------------------------------------------
class CDoneEvent
{
public:
    HANDLE	hEvent;
    bool	InUse;
    CDoneEvent()
    {
        InUse = false;
        hEvent = CreateEvent(0, TRUE, FALSE, 0);	
    };
    ~CDoneEvent()
    {
        if (hEvent)
        {
            CloseHandle(hEvent);
        }
    };
};
class CDoneEventsList : public CCommonList<CDoneEvent>
{
public:

    int IndexOfEvent(HANDLE hHandle)
    {
        int i;
        for (i = 0; i < (int)m_List.size(); i++)
        {
            if (m_List[i]->hEvent == hHandle)
            {
                return i;
            }
        }
        return -1;
    }

};
//------------------------------------------------------------------------------
//	Class implements delivering thread with delivering queue
//	Filter creates new CDeliveryItem, starts processing worker (if needed)
//	and place item in queue
//	Delivering thread wait when worker finish processing item and then delivery result downstream
//	So upstream side dows not wait while filter will create output sample
//	And we can give work to several workers simultaneously(here we use logical CPU count).
//	Class used almost as COutputQueue from Base Classes
//	Delivery thread based on CCommonWorker class 
class CDeliveryQueue :	public CCritSec,
                        public CCommonWorker<CgsVideoConformingFilter>
{
public:
    CDeliveryQueue(IPin *pInputPin, HRESULT   *phr, CgsVideoConformingFilter *pFilter);
    ~CDeliveryQueue();

    HRESULT Receive(IMediaSample *pSample, CWorkerParams *pParams = NULL);
    HRESULT NewSegment(REFERENCE_TIME tStart, REFERENCE_TIME tStop, double dRate);
    HRESULT EOS(void);
    HRESULT BeginFlush(void);
    HRESULT EndFlush(void);

protected:
    void	ThereIsJob();
    void	AddToList(CDeliveryItem *pItem);
    HRESULT WorkerMethod();
    CTransformWorker *GetFreeWorker();
    void	SetEventUsage(HANDLE hEvent, bool bInUse);
    HANDLE	GetFreeEvent();

    //CgsVideoConformingFilter	*m_pFilter; already in base class
    CComQIPtr<IMemInputPin>		m_pInputPin;
    CComPtr<IPin>				m_pPin;
    CCommonList<CTransformWorker> m_Workers;
    HANDLE						*m_phWorkersDoneEvents;
    CCommonList<CDeliveryItem>	m_List;
    CDoneEventsList				m_DoneEventsList;
    bool						m_bFlushing;
};
//------------------------------------------------------------------------------
//	Declare own output pin to implement delivery queue using
class CgsVideoConformingOutputPin : public CTransformOutputPin
{
public:
    CgsVideoConformingOutputPin(
                            TCHAR               *pObjectName,
                            CTransformFilter	*pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName);
    ~CgsVideoConformingOutputPin();

    // Used to create output queue objects
    HRESULT Active();
    HRESULT Inactive();

    // Overriden to pass data to the output queues
    HRESULT Deliver(IMediaSample *pMediaSample);
    HRESULT Deliver(IMediaSample *pMediaSample, CWorkerParams *pParams);
    HRESULT DeliverEndOfStream();
    HRESULT DeliverBeginFlush();
    HRESULT DeliverEndFlush();
    HRESULT DeliverNewSegment(
                    REFERENCE_TIME tStart,
                    REFERENCE_TIME tStop,
                    double dRate);

protected:
    
    //  Delivery queue
    CDeliveryQueue	*m_pOutputQueue; 
};
//------------------------------------------------------------------------------
//	Declare own input pin to control number of input buffers in allocator
class CgsVideoConformingInputPin : public CTransformInputPin
{
public:
    CgsVideoConformingInputPin(
                            TCHAR               *pObjectName,
                            CTransformFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName);
    STDMETHODIMP NotifyAllocator(IMemAllocator * pAllocator,
                                 BOOL bReadOnly);
    STDMETHODIMP GetAllocatorRequirements(ALLOCATOR_PROPERTIES*pProps);
    CRefTime        GetStop() { return m_tStop; };
    CRefTime        GetStart() { return m_tStart; };

};
//------------------------------------------------------------------------------
//	Filter uses delivery queue on it's output pin, wich has several processing workers
//	Each worker uses own parameters and temporary variables but calls
//	processing methods from this filter
//	Control interface IgsVideoConforming does not allow parameters changing if output pin is connected
class CgsVideoConformingFilter : public CTransformFilter,
                                public ISpecifyPropertyPages,
                                public CPersistStream,
                                public IgsVideoConforming2
{
    friend CTransformWorker;
    friend CDeliveryQueue;
    friend CgsVideoConformingOutputPin;
    friend CgsVideoConformingInputPin;
public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    //	overridden to implement own pin class
    virtual CBasePin * GetPin(int n);

    // -------------------
    //	CTransformFilter methods
    // check if you can support mtIn
    HRESULT CheckInputType(const CMediaType* mtIn);
    // check if you can support the transform from this input to this output
    HRESULT CheckTransform(const CMediaType* mtIn, const CMediaType* mtOut);
    // call the SetProperties function with appropriate arguments
    HRESULT DecideBufferSize(IMemAllocator * pAllocator, ALLOCATOR_PROPERTIES *pprop);
    // override to suggest OUTPUT pin media types
    HRESULT GetMediaType(int iPosition, CMediaType *pMediaType);
    
    virtual HRESULT Receive(IMediaSample *pSample);

    //	event handlers
    virtual HRESULT CompleteConnect(PIN_DIRECTION direction, IPin *pReceivePin);
    virtual HRESULT SetMediaType(PIN_DIRECTION direction, const CMediaType *pmt);

    virtual HRESULT BeginFlush(void);
    virtual HRESULT EndFlush(void);
    virtual HRESULT StartStreaming(void);
    virtual HRESULT StopStreaming(void);


    // IgsVideoConforming control interface methods
    virtual HRESULT __stdcall SetParams(gsConformingParams *pParams);
    virtual HRESULT __stdcall GetParams(gsConformingParams *pParams);
    virtual HRESULT __stdcall SetInputParamsForcing(gsConformingParams *pParams);
    virtual HRESULT __stdcall GetInputParamsForcing(gsConformingParams *pParams);
    virtual HRESULT __stdcall GetInputVideoParams(gsVideoParams *pParams);

    // IgsVideoConforming2 control interface methods
    virtual HRESULT __stdcall SetAllowedInputFormats(int FormatsMask);
    virtual HRESULT __stdcall GetAllowedInputFormats(int *pFormatsMask);

    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

    //	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int		SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
    DWORD	GetSoftwareVersion(void) { return 4; };

protected:

    //	Constructor - just calls the base class constructor
    CgsVideoConformingFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
    ~CgsVideoConformingFilter();

    //	private methods
    HRESULT RebuildAllParamsAndTypes(void);
    HRESULT FillInputMediaParams(void);
    HRESULT ApplyForcingRules(void);
    HRESULT RebuildOutputTypes(void);
    HRESULT RebuildOutputVideoParams(void);
    HRESULT CheckSamplesForSpeedChanging(IMediaSample * pIn);
    HRESULT DoTransform(CWorkerParams *pParams, CTransformVariables *pVars);
    HRESULT	MakeChangeSpeed(CImageData &SrcImage, CImageData &Src2Image, CImageData &TargetImage,  
                            gsVideoParams &OutputVideoParams, CImageData &TempImage,
                            __int64 &S1Start, __int64 &S2Start, __int64 &TStart);
    HRESULT	MakeResize(CImageData &SrcImage, CImageData &TargetImage, gsVideoParams &OutputVideoParams, CImageData &TempImage);
    HRESULT	MakeDeinterlace(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	BuildField(CImageData &SrcImage, CImageData &TargetImage, bool CreateFirst);
    HRESULT	MakeOrderReverse(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeCopy(CImageData &SrcImage, CImageData &TargetImage, int TargetStrideBytes);
    HRESULT	MakeCrop(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeVerticalFlip(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeFormatChangeToYV12(CImageData &SrcImage, CImageData &TargetImage, int OutputStridePixels);
    HRESULT	MakeFormatChangeToRGB24(CImageData &SrcImage, CImageData &TargetImage, int OutputStridePixels, gsVideoParams &OutputVideoParams);
    HRESULT	MakeFormatChangeToYUY2(CImageData &SrcImage, CImageData &TargetImage, int OutputStridePixels);
    HRESULT	MakeFormatChangeFromYUY2ToRGB32(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeFormatChangeFromUYVYToRGB32(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeFormatChangeFromRGB24ToRGB32(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeFormatChangeFromYV12ToRGB32(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT	MakeFormatChangeFromHDYCToRGB32(CImageData &SrcImage, CImageData &TargetImage);
    HRESULT ConnectImageToSample(CImageData &Image, IMediaSample &MediaSample, gsVideoParams &Params);
    HRESULT ConvertToRGB32IfNeeded(const GUID &Subtype, int &SrcIndex, int &TargetIndex, CTransformVariables *pVars);
    int		GetStrideInPixels(CMediaType &mtType);
    bool	IsBottomUp(CMediaType &mtType);
    std::wstring PrintConformingParams(gsConformingParams *pParams);



    //	Private variables
    CCommonList<CMediaType> m_OutputMediaTypesList;
    gsVideoParams			m_RealInputVideoParams;
    bool					m_bAspectWasCalculated;
    gsVideoParams			m_InputVideoParams;
    gsVideoParams			m_OutputVideoParams;
    __int64					m_llOurSampleStart;
    __int64					m_llOurSampleStop;
    bool					m_bDoSpeedChanging;
    int						m_WorkersCount;
    int						m_AllowedInputFormats;

    CStoredSample	m_StoredSample1;
    CStoredSample	m_StoredSample2;

    //	performance counters
    #ifdef USE_PERF_COUNTERS
    CPerformanceCounters	m_PCounters;
    #endif


    //	Private critical section
    CCritSec		m_ParamLock; 
    //	Params
    gsConformingParams		m_Params;
    gsConformingParams		m_InputForcingParams;

};
//------------------------------------------------------------------------------

