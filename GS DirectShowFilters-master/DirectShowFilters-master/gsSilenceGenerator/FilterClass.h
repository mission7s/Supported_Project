//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <list>
#include "FilterUids.h" 
#include "gsSilenceGenerator_h.h"

class CgsSilenceGenerator;

class CgsSilenceStream :	public CSourceStream,
							public CSourceSeeking
{
	friend CgsSilenceGenerator;

public:
	CgsSilenceStream(TCHAR *pObjectName, HRESULT *phr,
					  CSource *pms, LPCWSTR pName);
    STDMETHODIMP NonDelegatingQueryInterface( REFIID riid, void ** ppv );
	virtual HRESULT FillBuffer(IMediaSample *pSamp);
	virtual HRESULT DecideBufferSize(IMemAllocator * pAlloc, 
									ALLOCATOR_PROPERTIES * ppropInputRequest);
	virtual HRESULT GetMediaType(CMediaType *pMediaType);
    // resets the stream time to zero.
    HRESULT Active(void);

	//	Control interface methods
    virtual HRESULT SetParam(DWORD SamplesPerSec, WORD Channels, WORD BitsPerSample);
    virtual HRESULT GetParam(DWORD *pSamplesPerSec, WORD *pChannels, WORD *pBitsPerSample);
	virtual HRESULT SetMediaDuration(LONGLONG Duration);
	virtual HRESULT GetMediaDuration(LONGLONG *pDuration);

    // Resets the stream time to zero
    //
    HRESULT OnThreadStartPlay( );
    STDMETHODIMP GetCurrentPosition(LONGLONG *pCurrent);

protected:
	void UpdateFromSeek();

	//overridden pure methods
    virtual HRESULT ChangeStart();
    virtual HRESULT ChangeStop();
    virtual HRESULT ChangeRate();

    // This lock protects: 
    // m_rtSampleTime, m_fFirstSampleDelivered and m_llSampleMediaTimeStart
	//	and CSourceSeeking variables
    CCritSec		m_cSharedState; 
	//	Private critical section
    CCritSec		m_ParamLock; 
	CMediaType		m_MediaParams;
	CRefTime		m_rtSampleTime;    // The time to be stamped on each sample
	bool			m_fFirstSampleDelivered;
};

class CgsSilenceGenerator :	public CSource,
							public CPersistStream,
							public IgsSilenceGenerator
{
public:

	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

	// -------------------
	//	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
	DWORD GetSoftwareVersion(void) { return 0; };

	// -------------------
	//	Control interface methods
    virtual HRESULT __stdcall SetParam(DWORD SamplesPerSec, WORD Channels, WORD BitsPerSample);
    virtual HRESULT __stdcall GetParam(DWORD *pSamplesPerSec, WORD *pChannels, WORD *pBitsPerSample);
	virtual HRESULT __stdcall SetMediaDuration(LONGLONG Duration);
	virtual HRESULT __stdcall GetMediaDuration(LONGLONG *pDuration);

private:

    //	Constructor - just calls the base class constructor
    CgsSilenceGenerator(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);

	~CgsSilenceGenerator();
};
