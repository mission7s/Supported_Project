//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#ifndef gsFramerateFixer_class_H
#define gsFramerateFixer_class_H

#include <streams.h>     // DirectShow (includes windows.h)
#include "gsuids.h" 
#include "IgsFramerateFixer.h"


//class CFramerateFixerInputPin : public CTransformInputPin
//{
//public:
//    CFramerateFixerInputPin(TCHAR *pObjectName,
//							CTransformFilter *pTransformFilter,
//							HRESULT * phr,
//							LPCWSTR pName);
//    STDMETHODIMP NotifyAllocator(
//                    IMemAllocator * pAllocator,
//                    BOOL bReadOnly);
//};

class CFramerateFixerOutputPin : public CTransformOutputPin
{
public:
    CFramerateFixerOutputPin(TCHAR *pObjectName,
							CTransformFilter *pTransformFilter,
							HRESULT * phr,
							LPCWSTR pName);
	HRESULT CompleteConnect(IPin *pReceivePin);
};

class CgsFramerateFixerFilter : public CTransformFilter,
								public IgsFramerateFixer,
								public CPersistStream,
								public ISpecifyPropertyPages
{
public:
	friend class CFramerateFixerOutputPin;

	virtual CBasePin * GetPin(int n);

    DECLARE_IUNKNOWN;
	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

	// -------------------
    // Overridden CTransformFilter methods 
	HRESULT Transform(IMediaSample * pIn, IMediaSample *pOut);

    // check if you can support mtIn
    HRESULT CheckInputType(const CMediaType* mtIn);

    // check if you can support the transform from this input to this output
    HRESULT CheckTransform(const CMediaType* mtIn, const CMediaType* mtOut);

    // call the SetProperties function with appropriate arguments
    HRESULT DecideBufferSize(IMemAllocator * pAllocator,
									ALLOCATOR_PROPERTIES *pprop);

    // override to suggest OUTPUT pin media types
    HRESULT GetMediaType(int iPosition, CMediaType *pMediaType);

	// used to reconnect input pin
	HRESULT CompleteConnect(PIN_DIRECTION direction,IPin *pReceivePin);

	// -------------------
	//	IgsFramerateFixer methods
	STDMETHODIMP get_Enabled(BOOL *bEnabled);
	STDMETHODIMP put_Enabled(BOOL bEnabled);
	STDMETHODIMP get_AvgTimePerFrame(LONGLONG *iAvgTimePerFrame);
	STDMETHODIMP put_AvgTimePerFrame(LONGLONG iAvgTimePerFrame);

	// -------------------
	//	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
	DWORD GetSoftwareVersion(void) { return 0; };

	// -------------------
    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

private:

    // Constructor - just calls the base class constructor
    CgsFramerateFixerFilter(TCHAR *Name, LPUNKNOWN pUnk);

	//	private checking media types
    HRESULT CanProcess(const CMediaType* mtIn, const CMediaType* mtOut);
	
	//	fix framerate in mediatype
	HRESULT ApplyFix(AM_MEDIA_TYPE *pMediaType);

	HRESULT RealCompleteConnectOutputPin();

protected:
	//	new framerate
	REFERENCE_TIME      m_AvgTimePerFrame;
	// is filter enabled
	bool m_Enabled;
	// Private critical section
    CCritSec    m_Lock;   

	HRESULT CreateInputTypeMedia(CMediaType & mtIn, CMediaType & mtOut);
//	HRESULT IsPositiveHeight(CMediaType & mtOut);
};


#endif