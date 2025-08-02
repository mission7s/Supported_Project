//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include <streams.h>     // DirectShow (includes windows.h)
#include "gsBufferCopy_h.h"
#include "VCTools.h"
#include <atlbase.h>

#define NANO 10000000
#define MSEC 10000
//------------------------------------------------------------------------------
class CgsBufferFilterOutputPin : public CTransInPlaceOutputPin
{
public:
    CgsBufferFilterOutputPin(
							TCHAR               *pObjectName,
							CTransInPlaceFilter *pFilter,
							HRESULT             *phr,
							LPCWSTR              pName);
	~CgsBufferFilterOutputPin();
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
class CgsBufferFilterInputPin : public CTransInPlaceInputPin
{
public:
    CgsBufferFilterInputPin(
							TCHAR               *pObjectName,
							CTransInPlaceFilter *pFilter,
							HRESULT             *phr,
							LPCWSTR              pName);
    STDMETHODIMP NotifyAllocator(IMemAllocator * pAllocator,
                                 BOOL bReadOnly);
};
//------------------------------------------------------------------------------
//	CgsBufferFilter can do two independent things: copy and buffer samples.
//	If Copying enabled then filter use two allocators: one for input connection, 
//		second for output and copies sample content from one to another buffer.
//		Otherwise it tries to share allocator between upstream and downstream filters.
//	if Buffering enabled then filter use queue on its output pin to buffer samples 
//		so upstream filter does not needed to wait while sample will be rendered downstream.
//		Default minimal output buffers count is 3 and client can change this value.
//------------------------------------------------------------------------------
class CgsBufferFilter : public CTransInPlaceFilter,
						public IgsBufferCopy
{
public:
	friend CgsBufferFilterOutputPin;
	friend CgsBufferFilterInputPin;
	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

	//	overridden to implement own pin class
	virtual CBasePin * GetPin(int n);

	//	override base class abstract methods
    virtual HRESULT CheckInputType(const CMediaType* mtIn);
	virtual HRESULT Transform(IMediaSample *pSample);

	//	control interface methods
    virtual HRESULT __stdcall SetCopyMode(BOOL DoCopy);
    virtual HRESULT __stdcall GetCopyMode(BOOL *pDoCopy);
    virtual HRESULT __stdcall SetBufferMode(BOOL DoBuffering, int MinBuffers);
    virtual HRESULT __stdcall GetBufferMode(BOOL *pDoBuffering, int *pMinBuffers);

protected:

    //	Constructor - just calls the base class constructor
    CgsBufferFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);
	~CgsBufferFilter();

	//	private methods
    CgsBufferFilterOutputPin *OutputPin() const
    {
        return (CgsBufferFilterOutputPin *)m_pOutput;
    };

	//	Private critical section
    CCritSec	m_ParamLock; 

	//	buffering params
	BOOL	m_UsingBuffering;
	int		m_MinBuffers;

};
//------------------------------------------------------------------------------

