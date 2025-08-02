//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <list>
#include "FilterUids.h" 
#include "gsHikvisionCapture_h.h"

class CgsHikvisionCapture;

class CgsHikOutputStream :	public CSourceStream,
							public IKsPropertySet
							
{
	friend CgsHikvisionCapture;

public:
	CgsHikOutputStream(TCHAR *pObjectName, HRESULT *phr,
					  CSource *pms, LPCWSTR pName);
	~CgsHikOutputStream();

	DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface( REFIID riid, void ** ppv );

	virtual HRESULT FillBuffer(IMediaSample *pSamp);
	virtual HRESULT DecideBufferSize(IMemAllocator * pAlloc, 
									ALLOCATOR_PROPERTIES * ppropInputRequest);
	virtual HRESULT GetMediaType(CMediaType *pMediaType);
    
	HRESULT Active(void);
	HRESULT Inactive(void);
	HRESULT Pause(void) { return E_UNEXPECTED; };

	//	Control interface methods
    virtual HRESULT SetParam(CaptureParameters *pParam);
    virtual HRESULT GetParam(CaptureParameters *pParam);


	//  IKsPropertySet methods
    HRESULT STDMETHODCALLTYPE Set(REFGUID guidPropSet, DWORD dwID, void *pInstanceData, DWORD cbInstanceData, void *pPropData, DWORD cbPropData);
    HRESULT STDMETHODCALLTYPE Get(REFGUID guidPropSet, DWORD dwPropID, void *pInstanceData,DWORD cbInstanceData, void *pPropData, DWORD cbPropData, DWORD *pcbReturned);
    HRESULT STDMETHODCALLTYPE QuerySupported(REFGUID guidPropSet, DWORD dwPropID, DWORD *pTypeSupport);



protected:
	//typedef int (*STREAM_DIRECT_READ_CALLBACK)(ULONG channelNumber,void *DataBuf,DWORD Length,int FrameType,void *context);
	static int __cdecl StreamDirectReadCallbackProxy(ULONG channelNum, void *DataBuf, DWORD Length, int frameType, void *context);
	int StreamDirectReadCallback(ULONG channelNum, void *DataBuf, DWORD Length, int frameType);
	HRESULT ApplyParams(CaptureParameters &NewParams, bool Forced = false);

    // This lock protects: 
    // m_rtSampleTime, m_fFirstSampleDelivered and m_llSampleMediaTimeStart
	//	and CSourceSeeking variables
    CCritSec		m_cSharedState; 
	//	Private critical section
    CCritSec		m_ParamLock; 
	CaptureParameters	m_Params;
	CRefTime		m_rtSampleTime;    // The time to be stamped on each sample
	bool			m_fFirstSampleDelivered;
	bool			m_bStreaming;

	HANDLE			m_hChannel;
	BYTE			*m_pBuffer;
	int				m_BufferUsedSize;
	HANDLE			m_hBufferIsReadyEvent;
	HANDLE			m_hShutdownEvent;
	HANDLE			m_hBufferIsEmptyEvent;
    CCritSec		m_BufferLock; 

};

class CgsHikvisionCapture :	public CSource,
							public CPersistStream,
							public IgsHikvisionCapture
{
public:

	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);


	//	override
	STDMETHODIMP GetState(DWORD dwMilliSecsTimeout, FILTER_STATE *pState);
    STDMETHODIMP JoinFilterGraph(IFilterGraph * pGraph, LPCWSTR pName);
	// -------------------
	//	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
	DWORD GetSoftwareVersion(void) { return 0; };

	// -------------------
	//	Control interface methods
    virtual HRESULT __stdcall SetParam(CaptureParameters *pParam);
    virtual HRESULT __stdcall GetParam(CaptureParameters *pParam);

private:

    //	Constructor - just calls the base class constructor
    CgsHikvisionCapture(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);

	~CgsHikvisionCapture();
protected:
	DWORD	m_dwReg;
	DWORD	m_dwReg2;
};
