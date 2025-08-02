//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include <streams.h>     // DirectShow (includes windows.h)
#include "gsAudioConforming_h.h"
#include "VCTools.h"
#include <atlbase.h>
#include <ipp.h>
#include "WorkerTemplate.h"
#include "AudioBuffers.h"

//	Uncomment this if you want to profile filter
//	In this case number of workers will be 1 and after each graph stop
//	performance report will be added to gsVideoConforming.dll.perflog.csv file 
//#define USE_PERF_COUNTERS

#ifdef USE_PERF_COUNTERS
#include "PerfCounter.h"
#endif

#ifndef NANO
#define NANO 10000000
#endif

#define MSEC 10000

#define MAX_CHANNELS		16


//------------------------------------------------------------------------------
inline gsAudioConformingParams2 & AssignAudioConformingParams1to2(gsAudioConformingParams2 &Left, gsAudioConformingParams &Right)
{
    Left.MixerMode = Right.MixerMode;
    Left.Params.ChannelsCount = Right.Params.ChannelsCount;
    Left.Params.SampleRate = Right.Params.SampleRate;
    Left.UseChannelsCount = Right.UseChannelsCount;
    Left.UseSampleRate = Right.UseSampleRate;
    return Left;
};
//------------------------------------------------------------------------------
inline gsAudioConformingParams & AssignAudioConformingParams2to1(gsAudioConformingParams &Left, gsAudioConformingParams2 &Right)
{
    Left.MixerMode = Right.MixerMode;
    Left.Params.ChannelsCount = Right.Params.ChannelsCount;
    Left.Params.SampleRate = Right.Params.SampleRate;
    Left.UseChannelsCount = Right.UseChannelsCount;
    Left.UseSampleRate = Right.UseSampleRate;
    return Left;
};
//------------------------------------------------------------------------------
inline gsBitsPerSampleFormats BitsToFormats(int BitsPerSample, bool IsInteger)
{
    gsBitsPerSampleFormats Result;
    switch(BitsPerSample)
    {
        case 8: Result = bpsf8Integer; break;
        case 16: Result = bpsf16Integer; break;
        case 24: Result = bpsf24Integer; break;
        default:
        case 32: Result = IsInteger ? bpsf32Integer : bpsf32Float; break;
    }
    return Result;
}
/*
//------------------------------------------------------------------------------
//	Declare own input pin to control number of input buffers in allocator
class CgsAudioConformingInputPin : public CTransformInputPin
{
public:
    CgsAudioConformingInputPin(
                            TCHAR               *pObjectName,
                            CTransformFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName);
    STDMETHODIMP NotifyAllocator(IMemAllocator * pAllocator,
                                 BOOL bReadOnly);
    STDMETHODIMP GetAllocatorRequirements(ALLOCATOR_PROPERTIES*pProps);
};
//------------------------------------------------------------------------------
//	Declare own output pin to implement delivery queue using
class CgsAudioConformingOutputPin : public CTransformOutputPin
{
public:
    CgsAudioConformingOutputPin(
                            TCHAR               *pObjectName,
                            CTransformFilter	*pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName);
    ~CgsAudioConformingOutputPin();

    // Used to create output queue objects
    HRESULT Active();
    HRESULT Inactive();

    // Overriden to pass data to the output queues
    HRESULT Deliver(IMediaSample *pMediaSample);
    HRESULT DeliverEndOfStream();
    HRESULT DeliverBeginFlush();
    HRESULT DeliverEndFlush();
    HRESULT DeliverNewSegment(
                    REFERENCE_TIME tStart,
                    REFERENCE_TIME tStop,
                    double dRate);
protected:
    
    //  Delivery queue
    COutputQueue	*m_pOutputQueue; 
};
//------------------------------------------------------------------------------
//	Class implements transform worker thread based on CCommonWorker template 
class CgsAudioConformingFilter;
class CTransformWorker : public CCommonWorker<CgsAudioConformingFilter>
{
protected:
    HRESULT WorkerMethod();

public:
    CTransformWorker(CgsAudioConformingFilter *pFilter)	: CCommonWorker(pFilter) 
    {
    };
};*/
//------------------------------------------------------------------------------
class CgsAudioConformingFilter : public CTransformFilter,
                                public ISpecifyPropertyPages,
                                public CPersistStream,
                                public IgsAudioConforming2
{
//	friend CTransformWorker;
public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);


    //	overridden to implement own pin class
//	virtual CBasePin * GetPin(int n);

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
    virtual HRESULT SetMediaType(PIN_DIRECTION direction, const CMediaType *pmt);

    virtual HRESULT EndOfStream(void);
    virtual HRESULT BeginFlush(void);
    virtual HRESULT EndFlush(void);
    virtual HRESULT StartStreaming(void);
    virtual HRESULT StopStreaming(void);
    virtual HRESULT NewSegment(
                        REFERENCE_TIME tStart,
                        REFERENCE_TIME tStop,
                        double dRate);


    //	control interface methods
    // IgsAudioConforming
    virtual HRESULT __stdcall SetParams(gsAudioConformingParams *pParams);
    virtual HRESULT __stdcall GetParams(gsAudioConformingParams *pParams);
    virtual HRESULT __stdcall GetInputAudioParams(gsAudioParams *pParams);
    virtual HRESULT __stdcall GetMatrix(int OutChannelIndex, int InChannelIndex, float *pValue);
    virtual HRESULT __stdcall SetMatrix(int OutChannelIndex, int InChannelIndex, float Value);
    // IgsAudioConforming2
    virtual HRESULT __stdcall SetParams2(gsAudioConformingParams2 *pParams2);
    virtual HRESULT __stdcall GetParams2(gsAudioConformingParams2 *pParams2);
    virtual HRESULT __stdcall GetInputAudioParams2(gsAudioParams2 *pParams);

    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

    //	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int		SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
    DWORD	GetSoftwareVersion(void) { return 2; };

protected:

    //	Constructor - just calls the base class constructor
    CgsAudioConformingFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
    ~CgsAudioConformingFilter();
    HRESULT	FillWaveFromType(CMediaType *pMediaType, WAVEFORMATEXTENSIBLE *pWaveType);
    HRESULT	CreateOutputType();
    HRESULT	CreateMediaTypes(WAVEFORMATEXTENSIBLE *pWaveType, CMediaType *pBase, CMediaType *pExtended);
    HRESULT	FlushAll();
    HRESULT TypeChanged();
    HRESULT Process(IMediaSample * pIn);
    HRESULT	SendDownstream();
    HRESULT	TransformBuffer(bool BottomsUp);
    HRESULT	ProcessBuffer(bool BottomsUp = false);
    HRESULT	DeliverOutputBuffer(bool BottomsUp);


    //	Private variables
    int			m_ProcessorsCount;
    WAVEFORMATEXTENSIBLE	m_InputType;
    WAVEFORMATEXTENSIBLE	m_OutputType;
    CMediaType	m_OutMediaTypeBase;
    CMediaType	m_OutMediaTypeExt;
    __int64					m_llOurSampleStart;
    __int64					m_llOurSampleStop;
    __int64					m_llSampleLength;
    int			m_OutReadingsPerSample;
    int			m_MinInputReadingsForWork;
    bool		m_bAttachTypeToOutputSample;
    bool		m_bDiscontSample;
    CAudioBuffer32fUniversal		m_InputBuffer;
    CAudioBuffer32fUniversal		m_OutputBuffer;
    CAudioBuffer32fList		m_Buffers;
    CAudioBuffer32fList		m_InterlaceBuffers;
    CAudioBuffer32fList		m_InterlaceBuffers2;
    CAudioBuffer32fUniversal		m_TempBufferOut;
    Ipp32f		m_Mixer[MAX_CHANNELS][MAX_CHANNELS];
    Ipp32f		*m_ppChannels[MAX_CHANNELS];
    int			m_UpFactor;
    int			m_DownFactor;
    CAudioBuffer32f		m_Taps;
    CAudioBuffer32fList	m_DelayLines;
    int			m_OffsetReadings;
    int			m_ExcludedOffsetReadings;
    __int64		m_llTimeOffset;
    REFERENCE_TIME		m_tSegmentStart;
    REFERENCE_TIME		m_tSegmentStop;

//	CTransformWorker	m_Worker;


    //	performance counters
    #ifdef USE_PERF_COUNTERS
    CPerformanceCounters	m_PCounters;
    #endif

    //	Private critical section
    CCritSec		m_ParamLock; 

    //	Params
    gsAudioConformingParams2		m_Params;

};
//------------------------------------------------------------------------------

