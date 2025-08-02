//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// This is version 2 of filters. 
// Internally they use only 16-channel VUMeterSample2 mediatype
// But render filter supports both IgsVUMeterRender and new IgsVUMeterRender2 interfaces
// to be compatible with old applications that only understands VUMeterSample type
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <list>
#include "FilterUids.h" 
#include "gsVUMeter_h.h"

#define NANO 10000000
#define MAX_CHANNELS_1 8 // version 1 supports up to 8 channels
#define MAX_CHANNELS 16  // this version 2 supports up to 16 channels


typedef struct 
{
	HWND	wnd;
	UINT	msg;
} WindowMessage;

/*class CgsVUMeterDecoderInputPin : public CTransformInputPin
{
public:
    CgsVUMeterDecoderInputPin(TCHAR *pObjectName,
							CTransformFilter *pTransformFilter,
							HRESULT * phr,
							LPCWSTR pName);
    STDMETHODIMP NotifyAllocator(
                    IMemAllocator * pAllocator,
                    BOOL bReadOnly);
	STDMETHODIMP GetAllocator(IMemAllocator ** ppAllocator);

};*/

class CgsVUMeterDecoderFilter : public CTransformFilter,
								public CPersistStream,
								public ISpecifyPropertyPages,
								public IgsVUMeterDecoder
{
public:
	
    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

	//	overridden to implement own pin class
	//virtual CBasePin * GetPin(int n);


	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	// -------------------
	//	CTransformFilter methods

	//	we do not use it because overrided whole Receive method
	HRESULT Transform(IMediaSample * pIn, IMediaSample *pOut) { return S_OK; };

    // check if you can support mtIn
    HRESULT CheckInputType(const CMediaType* mtIn);

    // check if you can support the transform from this input to this output
    HRESULT CheckTransform(const CMediaType* mtIn, const CMediaType* mtOut);

    // call the SetProperties function with appropriate arguments
    HRESULT DecideBufferSize(IMemAllocator * pAllocator, ALLOCATOR_PROPERTIES *pprop);

    // override to suggest OUTPUT pin media types
    HRESULT GetMediaType(int iPosition, CMediaType *pMediaType);

    // chance to customize the transform process
    virtual HRESULT Receive(IMediaSample *pSample);
	// if you override Receive, you may need to override these three too
    virtual HRESULT EndOfStream(void);
    virtual HRESULT BeginFlush(void);
    virtual HRESULT EndFlush(void);
    virtual HRESULT NewSegment(REFERENCE_TIME tStart, REFERENCE_TIME tStop, double dRate);

	virtual HRESULT StartStreaming();
	virtual HRESULT StopStreaming();

	// -------------------
	// IgsVUMeterDecoder methods
	STDMETHODIMP put_Period(double Period );
	STDMETHODIMP get_Period(double *pPeriod);

	// -------------------
	//	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int		SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
	DWORD	GetSoftwareVersion(void) { return 0; };

	// -------------------
    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

private:

    // Constructor - just calls the base class constructor
    CgsVUMeterDecoderFilter(TCHAR *Name, LPUNKNOWN pUnk);

	HRESULT ProcessInputSample(IMediaSample *pSample);
	HRESULT FillOutputSample(IMediaSample *pOutSample);
	HRESULT DeliverSample(IMediaSample *pSample, bool IsDiscont);
	HRESULT DeliverCurrentBuffer(IMediaSample *pSample, bool IsDiscont);
	void ResetArrays(void);

protected:
	//	VUMeter period
	double m_Period;

	//	variables used in VUMeter calculations
	__int64	m_Sum[MAX_CHANNELS];
    __int64	m_Peak[MAX_CHANNELS];
    int		m_ClipCur[MAX_CHANNELS]; // number of contigous clips occured
    int		m_ClipMax[MAX_CHANNELS]; // max contigous clips during period of calculation
    int		m_ChannelsCount;
    int		m_Counted;
    int		m_ToCount;
    double	m_SampleStart;
	int		m_wBitsPerSample;
	int		m_wValidBitsPerSample;
	bool	m_IsBufferDiscont;

	//  Delivery queue
	COutputQueue	*m_pOutputQueue;  

	// Private critical section
    CCritSec		m_ParamLock; 

};


class CgsVUMeterRenderFilter :	public CBaseRenderer,
								public ISpecifyPropertyPages,
								public IgsVUMeterRender2
{
public:

	static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

	DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    virtual HRESULT DoRenderSample(IMediaSample *pMediaSample);
    virtual HRESULT CheckMediaType(const CMediaType *mtIn);

    virtual HRESULT ShouldDrawSampleNow(IMediaSample *pMediaSample,
                                        REFERENCE_TIME *ptrStart,
                                        REFERENCE_TIME *ptrEnd);
	virtual HRESULT OnStartStreaming();


	// -------------------
	//	IgsVUMeterRender methods
	STDMETHODIMP RegisterWinMessage(LONG_PTR Window, long Message);
	STDMETHODIMP UnregisterWinMessage(LONG_PTR Window, long Message);
	STDMETHODIMP RegisterEvent(IgsVUMeterRenderCallback *pEventHandler);
	STDMETHODIMP UnregisterEvent(IgsVUMeterRenderCallback *pEventHandler);
	STDMETHODIMP GetLastSample(VUMeterSample *pSample);

	//	IgsVUMeterRender2 methods
	STDMETHODIMP RegisterEvent2(IgsVUMeterRenderCallback2 *pEventHandler);
	STDMETHODIMP UnregisterEvent2(IgsVUMeterRenderCallback2 *pEventHandler);
	STDMETHODIMP GetLastSample2(VUMeterSample2 *pSample);

	// -------------------
    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

private:

    //	Constructor - just calls the base class constructor
    CgsVUMeterRenderFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);

	~CgsVUMeterRenderFilter();

protected:
	
	HRESULT DetermineTimingMode(IPin *pOutputPin, bool &IsLiveCaptureMode);

	//	handlers list
	std::list<IgsVUMeterRenderCallback*>	m_EventHandlers;
	std::list<WindowMessage>				m_WindowsHandlers;

	std::list<IgsVUMeterRenderCallback2*>	m_EventHandlers2;

	VUMeterSample	m_LastSample1;
	VUMeterSample2	m_LastSample;
	LONGLONG		m_NextSampleStart;
	bool			m_LiveCaptureMode;

	//	Private critical section
    CCritSec		m_ParamLock; 


};
