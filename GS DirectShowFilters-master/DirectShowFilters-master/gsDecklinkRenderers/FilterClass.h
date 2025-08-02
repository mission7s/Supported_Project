//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "DeckLinkAPI_h.h"
#include <streams.h>     // DirectShow (includes windows.h)
#include "gsDecklinkRenderers_h.h"
#include "VCTools.h"
#include <atlbase.h>

#define NANO 10000000
#define MSEC 10000
//------------------------------------------------------------------------------
//	To keep state in sync between two filters both will use same global control object
class CGlobalDecklinkOutput : public CComQIPtr<IDeckLinkOutput>
{
protected:
	bool m_IsVideoEnabled;
	bool m_Running;
	CCritSec m_StateLock;
public:
	CGlobalDecklinkOutput();
	IDeckLinkOutput* operator= (IDeckLinkOutput *pArg);
	HRESULT DisableVideoOutput();
	HRESULT EnableVideoOutput(BMDDisplayMode displayMode, BMDVideoOutputFlags flags);
	bool	IsVideoEnabled();
	HRESULT StopScheduledPlayback(BMDTimeValue stopPlaybackAtTime,
									BMDTimeValue *actualStopTime,
									BMDTimeScale timeScale);
	HRESULT StartScheduledPlayback(BMDTimeValue playbackStartTime,
									BMDTimeScale timeScale,
									double playbackSpeed);
	bool	IsRunning();
};
//------------------------------------------------------------------------------
//  We override input pin definition to do two things:
//	1. Use as minimum 2 buffers in upstream connection
//	2. Implement separate delivery thread to deliver sample to renderer
//	This allows to make frame preparation, memcopy and copy to board things 
//	in different thread, not in the main streaming (and probably decoding) thread
//	So decoder give us first frame and immediately can decode next one
//	while we are preparing and displaying first
class CgsBufferedRendererInputPin : public CRendererInputPin
{
public:
    CgsBufferedRendererInputPin(CBaseRenderer *pRenderer,
                      HRESULT *phr,
                      LPCWSTR Name);
	~CgsBufferedRendererInputPin();
    STDMETHODIMP NotifyAllocator(IMemAllocator * pAllocator, BOOL bReadOnly);
	STDMETHODIMP Receive(IMediaSample *pMediaSample);
protected:
    static DWORD WINAPI InitialThreadProc(LPVOID pv);
    DWORD ThreadProc();

	HANDLE		m_hThread;
	CAMEvent	m_evTerminate;
	CAMEvent	m_evStartDeliver;
	CAMEvent	m_evReadyToDeliver;
	IMediaSample	*m_pWorkingSample;
};
//------------------------------------------------------------------------------
struct CDisplayMode
{
	BMDDisplayMode	Mode;
	long			Width;
	long			Height;
	LONGLONG		FrameDuration;
	BMDFieldDominance FieldsOrder;
};
struct CInputVideoFormat
{
	CMediaType	MediaType;
	int			RealHeight;
	bool		IsBottomUp;
	bool		HasInterlaceInfo;
	DWORD		InterlaceFlags;
	BMDFieldDominance FieldsOrder;
};
//------------------------------------------------------------------------------
class CgsDecklinkVideoRenderer :public CBaseRenderer,
								public CBaseReferenceClock
{
public:
	
	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	//DECLARE_IUNKNOWN;
	// because we inherits from two CUnknown use this instead:
	   STDMETHODIMP QueryInterface(REFIID riid, __deref_out void **ppv) 
	{															
		LPUNKNOWN owner = CBaseRenderer::GetOwner();							
        return owner->QueryInterface(riid,ppv);					
    };                                                          
    STDMETHODIMP_(ULONG) AddRef()
	{															
		LPUNKNOWN owner = CBaseRenderer::GetOwner();							
        return owner->AddRef();                            
    };                                                          
    STDMETHODIMP_(ULONG) Release()
	{															
		LPUNKNOWN owner = CBaseRenderer::GetOwner();							
        return owner->Release();                           
    };

    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

	//	overridden to implement own pin class
	virtual CBasePin *GetPin(int n);

    virtual HRESULT DoRenderSample(IMediaSample *pMediaSample);
	virtual void OnReceiveFirstSample(IMediaSample *pMediaSample);
    virtual HRESULT CheckMediaType(const CMediaType *mtIn);
	virtual HRESULT PrepareReceive(IMediaSample *pMediaSample);
	virtual HRESULT ShouldDrawSampleNow(IMediaSample *pMediaSample,
                                        REFERENCE_TIME *ptrStart,
                                        REFERENCE_TIME *ptrEnd);

	virtual HRESULT CompleteConnect(IPin *pReceivePin);
	virtual HRESULT BreakConnect(void);
    virtual HRESULT OnStartStreaming();
    virtual HRESULT OnStopStreaming();

	//	CBaseReferenceClock
	virtual REFERENCE_TIME GetPrivateTime(void);

protected:

    //	Constructor - just calls the base class constructor
    CgsDecklinkVideoRenderer(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
	~CgsDecklinkVideoRenderer();

	//	private methods
	HRESULT FindModeForMediaType(const CMediaType *pMt, CDisplayMode **ppMode, CInputVideoFormat *pInputFormat, bool *pNeedOrderReverse);

	//	Private critical section
    CCritSec					m_ParamLock; 
	CComQIPtr<IDeckLinkOutput>	m_pDecklinkOutput;
	CCommonList<CDisplayMode>	m_Modes;
	CDisplayMode				*m_pCurrentMode;
	CInputVideoFormat			m_InputFormat;
	bool						m_IsFieldsReverseNeeded;
	CComQIPtr<IDeckLinkMutableVideoFrame>	m_VideoFrame;


};


// audio renderer
class CgsDecklinkAudioRenderer :public CBaseRenderer, 
								public IDeckLinkAudioOutputCallback,
								public CBaseReferenceClock
{
public:

	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	//DECLARE_IUNKNOWN;
	// because we inherits from two CUnknown use this instead:
	   STDMETHODIMP QueryInterface(REFIID riid, __deref_out void **ppv) 
	{															
		LPUNKNOWN owner = CBaseRenderer::GetOwner();							
        return owner->QueryInterface(riid,ppv);					
    };                                                          
    STDMETHODIMP_(ULONG) AddRef()
	{															
		LPUNKNOWN owner = CBaseRenderer::GetOwner();							
        return owner->AddRef();                            
    };                                                          
    STDMETHODIMP_(ULONG) Release()
	{															
		LPUNKNOWN owner = CBaseRenderer::GetOwner();							
        return owner->Release();                           
    };

    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    virtual HRESULT DoRenderSample(IMediaSample *pMediaSample);
	virtual void OnReceiveFirstSample(IMediaSample *pMediaSample);
    virtual HRESULT CheckMediaType(const CMediaType *mtIn);
	virtual HRESULT PrepareReceive(IMediaSample *pMediaSample);
	virtual HRESULT ShouldDrawSampleNow(IMediaSample *pMediaSample,
                                        REFERENCE_TIME *ptrStart,
                                        REFERENCE_TIME *ptrEnd);


	virtual HRESULT CompleteConnect(IPin *pReceivePin);
	virtual HRESULT BreakConnect(void);
    virtual HRESULT OnStartStreaming();
    virtual HRESULT OnStopStreaming();
	virtual HRESULT BeginFlush(void);


	//	callback
	virtual HRESULT STDMETHODCALLTYPE RenderAudioSamples(BOOL preroll);

	//	CBaseReferenceClock
	virtual REFERENCE_TIME GetPrivateTime(void);



protected:

    //	Constructor - just calls the base class constructor
    CgsDecklinkAudioRenderer(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
	~CgsDecklinkAudioRenderer();

	//	private methods
	HRESULT EnableAudio();
	HRESULT RepackAudioSamples(BYTE *pInBuffer, int InBufferSize);

	//	audio samples repack buffer
	BYTE						*m_pAudioBuffer;
	int							m_AudioBufferSize;
	IMediaSample				*m_pRepackedSample;
	HRESULT						m_RepackHr;

	//	Private critical section
    CCritSec					m_ParamLock; 
	CComQIPtr<IDeckLinkOutput>	m_pDecklinkOutput;
	CMediaType					m_CurrentMediaType;
	int							m_ChannelsCount;

};