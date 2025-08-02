//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include <streams.h>     // DirectShow (includes windows.h)
#include "gsAudioMultiplexer_h.h"
#define AUTOLOCK_IS_KNOWN
#include "VclAnalogs.h"
#include "Logger.h"
#include <atlbase.h>
#include <new>
#include <queue>
#include <algorithm>
#include <memory>

using namespace std;

#ifndef NANO
#define NANO 10000000
#endif
#define MSEC 10000

// filter restrictions
#define	MAX_FREQ			96000
#define	MAX_BITS			16
#define MAX_CHANNELS		16
// output sample duration
#define SAMPLE_LEN_MSEC		50
// output queue duration, used in decideallocator
#define OUT_QUEUE_DUR_MSEC  500


//------------------------------------------------------------------------------
//	CPosPassThru modified for several input pins	
//------------------------------------------------------------------------------
class CMultiInputPosPassThru : public CPosPassThru
{
public:
    CMultiInputPosPassThru(const TCHAR *pName,
                          LPUNKNOWN pUnk,
                          HRESULT *phr,
                          IPin *pPin,
                          CBaseFilter *pFilter);

    // IMediaSeeking methods
    STDMETHODIMP SetTimeFormat(const GUID * pFormat);
    STDMETHODIMP SetPositions(LONGLONG * pCurrent, DWORD CurrentFlags
                             , LONGLONG * pStop, DWORD StopFlags);
    STDMETHODIMP SetRate(double dRate);
    STDMETHODIMP IsFormatSupported( const GUID * pFormat);
    STDMETHODIMP GetDuration(LONGLONG *pDuration);
    STDMETHODIMP GetAvailable(LONGLONG *pEarliest, LONGLONG *pLatest);
    // IMediaPosition properties
    STDMETHODIMP put_CurrentPosition(REFTIME llTime);
    STDMETHODIMP put_StopTime(REFTIME llTime);
    STDMETHODIMP put_PrerollTime(REFTIME llTime);
    STDMETHODIMP put_Rate(double dRate);
    STDMETHODIMP get_Duration(REFTIME * plength);
protected:
    HRESULT GetPeerSeeking(IPin *pInputPin, IMediaSeeking **ppMS);
    HRESULT GetPeer(IPin *pInputPin, IMediaPosition **ppMP);

    CBaseFilter	*m_pFilter;
};
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
struct CInputMediaSample
{
    CComPtr<IMediaSample>   pMediaSample;
    LONGLONG                llStart;
    LONGLONG                llStop;
    BYTE                    *pBuffer;
    LONG                    ActualSize;
    bool                    bIsDiscont;
};
//------------------------------------------------------------------------------
typedef deque<shared_ptr<CInputMediaSample>> CInputMediaSamplesListContainer;
//------------------------------------------------------------------------------
class CInputMediaSamplesList : public CInputMediaSamplesListContainer
{
public:
    CCritSec        Locker;
};
//------------------------------------------------------------------------------
//	Own input pin 
//------------------------------------------------------------------------------
class CgsAudioMultiplexerFilter;
class CAutoLockAllInputsLists;
class CgsAudioMultiplexerInputPin : public CBaseInputPin
{
    friend CgsAudioMultiplexerFilter;
    friend CAutoLockAllInputsLists;
public:
    CgsAudioMultiplexerInputPin(
                            TCHAR               *pObjectName,
                            CgsAudioMultiplexerFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName);
    ~CgsAudioMultiplexerInputPin();

    // Override since the life time of pins and filters are not the same
    LONG m_cOurRef;                // We maintain reference counting
    STDMETHODIMP_(ULONG) NonDelegatingAddRef();
    STDMETHODIMP_(ULONG) NonDelegatingRelease();

    HRESULT         CheckMediaType(const CMediaType *pmt);
    HRESULT         SetMediaType(const CMediaType *pmt);

    HRESULT         CompleteConnect(IPin *pReceivePin);
    HRESULT         BreakConnect();

    STDMETHODIMP    ReceiveCanBlock() { return S_OK; } 
    HRESULT         CheckStreaming();
    
    //HRESULT         Active(void);
    HRESULT         Inactive(void);

    // Allow the filter to see what allocator we have
    // N.B. This does NOT AddRef
    IMemAllocator   *PeekAllocator() const
        {  return m_pAllocator; }

    CMediaType& CurrentMediaType() { return m_mt; };

    // streaming lock
    CCritSec        m_csReceive;
    STDMETHODIMP    Receive(IMediaSample * pSample);

    STDMETHODIMP    BeginFlush(void);
    STDMETHODIMP    EndFlush(void);
    STDMETHODIMP    NewSegment(REFERENCE_TIME tStart,
                                REFERENCE_TIME tStop,
                                double dRate);
    STDMETHODIMP    EndOfStream(void);

protected:
    CgsAudioMultiplexerFilter	*m_pMultiplexerFilter;
    WAVEFORMATEXTENSIBLE		m_InputWave;
    CLogger                     *m_pLogger;

    CInputMediaSamplesList      m_pInputMediaSamplesList;
};
//------------------------------------------------------------------------------
//	Own output pin 
//------------------------------------------------------------------------------
class CgsAudioMultiplexerOutputPin : public CAMThread, public CBaseOutputPin
{
    friend CgsAudioMultiplexerFilter;
public:
    CgsAudioMultiplexerOutputPin(
                            TCHAR               *pObjectName,
                            CgsAudioMultiplexerFilter  *pFilter,
                            HRESULT             *phr,
                            LPCWSTR              pName);
    ~CgsAudioMultiplexerOutputPin();

    
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void **ppv);

    HRESULT CheckMediaType(const CMediaType *);
    HRESULT SetMediaType(const CMediaType *pmt);
    HRESULT GetMediaType(int iPosition,CMediaType *pMediaType);

    HRESULT CompleteConnect(IPin *pReceivePin);
    HRESULT BreakConnect();
    
    HRESULT DecideBufferSize(IMemAllocator * pAlloc, ALLOCATOR_PROPERTIES * ppropInputRequest);

    CMediaType& CurrentMediaType() { return m_mt; };

    // thread commands
    enum Command {CMD_INIT, CMD_RUN, CMD_STOP, CMD_EXIT};
    HRESULT WorkerInit(void) { return CallWorker(CMD_INIT); }
    HRESULT WorkerExit(void) { return CallWorker(CMD_EXIT); }
    HRESULT WorkerRun(void) { return CallWorker(CMD_RUN); }
    HRESULT WorkerStop(void) { return CallWorker(CMD_STOP); }

protected:

    HRESULT     Active(void);    // Starts up the worker thread
    HRESULT     Inactive(void);  // Exits the worker thread.
    HRESULT     FillBuffer(IMediaSample *pSample);

    // Called as the thread is created/destroyed - use to perform
    // jobs such as start/stop streaming mode
    // If OnThreadCreate returns an error the thread will exit.
    virtual HRESULT OnThreadCreate(void) {return NOERROR;};
    virtual HRESULT OnThreadDestroy(void) {return NOERROR;};
    virtual HRESULT OnThreadStartPlay(void);

    Command         GetRequest(void) { return (Command) CAMThread::GetRequest(); }
    BOOL            CheckRequest(Command *pCom) { return CAMThread::CheckRequest( (DWORD *) pCom); }

    virtual DWORD   ThreadProc(void);  		        // the thread function

    virtual HRESULT DoBufferProcessingLoop(void);    // the loop executed whilst running

    CgsAudioMultiplexerFilter	*m_pMultiplexerFilter;
    shared_ptr<CMultiInputPosPassThru> m_pPosition;
    CAMEvent                    m_evInactive;

    REFERENCE_TIME              m_llLastSampleStop;
    bool                        m_bLastSampleStopValid;
    
    CLogger                     *m_pLogger;
};
//------------------------------------------------------------------------------
class CAutoLockAllInputsLists
{
public:
    CAutoLockAllInputsLists(CgsAudioMultiplexerFilter &Filter);
    ~CAutoLockAllInputsLists();

protected:
    CgsAudioMultiplexerFilter *m_pFilter;
};
//------------------------------------------------------------------------------
//	Filter class
//------------------------------------------------------------------------------
class CgsAudioMultiplexerFilter : public CBaseFilter
{
    friend CgsAudioMultiplexerInputPin;
    friend CgsAudioMultiplexerOutputPin;
    friend CAutoLockAllInputsLists;
public:
    static CUnknown *WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

    DECLARE_IUNKNOWN;
    STDMETHODIMP            NonDelegatingQueryInterface(REFIID riid, void ** ppv);	

    //	overridden to implement own pin class
    virtual CBasePin        *GetPin(int n);
    virtual int             GetPinCount();

    // call the SetProperties function with appropriate arguments
    virtual HRESULT         DecideOutputBufferSize(IMemAllocator * pAllocator, ALLOCATOR_PROPERTIES *pprop);

    virtual HRESULT         CompleteConnect(PIN_DIRECTION Direction, IPin *pReceivePin, IPin *pMyPin);
    virtual HRESULT         BreakConnect(PIN_DIRECTION Direction, IPin *pMyPin);

    virtual HRESULT         CheckInputMediaType(const CMediaType *pInType, CgsAudioMultiplexerInputPin *pMyPin);
    virtual HRESULT         CheckOutputMediaType(const CMediaType *pOutType);
    virtual HRESULT         SetMediaType(PIN_DIRECTION Direction, const CMediaType *pmt, IPin *pPin);
    virtual HRESULT         GetOutputMediaType(int iPosition, CMediaType *pMediaType);

    virtual HRESULT         StartStreaming();
    virtual HRESULT         StopStreaming();

    virtual STDMETHODIMP    Pause();
    virtual STDMETHODIMP    Stop();

    virtual STDMETHODIMP    BeginFlush(CgsAudioMultiplexerInputPin *pInPin);
    virtual STDMETHODIMP    EndFlush(CgsAudioMultiplexerInputPin *pInPin);
    virtual STDMETHODIMP    NewSegment(CgsAudioMultiplexerInputPin *pInPin,
                                REFERENCE_TIME tStart,
                                REFERENCE_TIME tStop,
                                double dRate);

protected:
    //	Constructor - just calls the base class constructor
    CgsAudioMultiplexerFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
    virtual                 ~CgsAudioMultiplexerFilter();

    HRESULT                 DeletePinIfUnneeded(CgsAudioMultiplexerInputPin *pMyPin);
    HRESULT                 AddInputPin();

    HRESULT	                CreateOutputType(IPin *pDisconnectingPin = NULL);
    HRESULT	                CreateMediaTypes(WAVEFORMATEXTENSIBLE *pWaveType, CMediaType *pBase, CMediaType *pExtended);
    void	                SelectMasterInput(IPin *pDisconnectingPin = NULL);
    HRESULT	                UpdateMasterInput(IPin *pDisconnectingPin = NULL);
    HRESULT	                FillWaveFromType(CMediaType *pMediaType, WAVEFORMATEXTENSIBLE *pWaveType);
    HRESULT	                TypeChanged(IPin *pDisconnectingPin = NULL);
    HRESULT                 FillOutputSample(IMediaSample *pSample);
    void                    OnNewInputSampleAdded();
    HRESULT                 ChangeStreamInterleave(BYTE *pSource, size_t SourceBytesPerBlock, size_t SourceStrideBytes, size_t SourceBlocksToCopy, BYTE *pDest, size_t DestStrideBytes); 
    TCHAR                   *CreateLogName(TCHAR *pBuffer, int CharCount, bool &bCreateLogFile);
    

    WAVEFORMATEXTENSIBLE	m_OutputTypeWave;
    CMediaType				m_OutMediaTypeBase;
    CMediaType				m_OutMediaTypeExt;
    bool					m_bAttachTypeToOutputSample;

    BOOL                    m_bEOSDelivered;              // have we sent EndOfStream

    // critical section protecting filter state.
    CCritSec	            m_csFilter;

    // Output pin
    CgsAudioMultiplexerOutputPin	*m_pOutput;

    // Input pins
    vector<CComPtr<CgsAudioMultiplexerInputPin> >   m_InputPinsList;
    CCritSec						m_csInputPinsList; // protect m_InputPinsList
    int                             m_ConnectedInPinsCount;

    CgsAudioMultiplexerInputPin		*m_pMasterInput;
    WAVEFORMATEXTENSIBLE			m_MasterInputWave;

    // used to know when pass call downstream
    int                     m_BeginFlushCount;
    int                     m_EndFlushCount;

    // all pins use this sinfle event to inform worker
    CAMEvent                m_evInputMediaSamplesListUpdated;
    // used to wake up worker for flushing
    CAMEvent                m_evOutputFlushing;
    REFERENCE_TIME          m_llCurrentOutPos;
    REFERENCE_TIME          m_llOutEOSPos;

    CLogger                 m_Logger;
    CLogger                 *m_pLogger; // for macros
    static long volatile    m_LogCounter;
};
//------------------------------------------------------------------------------

