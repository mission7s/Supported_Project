//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <list>
#include "FilterUids.h" 
#include "gsPushSourceGenerator_h.h"
#include <new>
#include <vector>
using namespace std;

class CgsPushSourceGenerator;

class CgsPushSourceStream :	public CSourceStream
                            , public CSourceSeeking
{
    friend CgsPushSourceGenerator;

public:
    CgsPushSourceStream(TCHAR *pObjectName, HRESULT *phr,
                      CSource *pms, LPCWSTR pName);
    STDMETHODIMP NonDelegatingQueryInterface( REFIID riid, void ** ppv );
    virtual HRESULT FillBuffer(IMediaSample *pSamp);
    virtual HRESULT DecideBufferSize(IMemAllocator * pAlloc, 
                                    ALLOCATOR_PROPERTIES * ppropInputRequest);
    virtual HRESULT GetMediaType(int iPosition, CMediaType *pMediaType);
    virtual HRESULT CheckMediaType(const CMediaType *pMediaType);
    // resets the stream time to zero.
    HRESULT Active(void);

    // Quality control
    // Not implemented because we aren't going in real time.
    // If the file-writing filter slows the graph down, we just do nothing, which means
    // wait until we're unblocked. No frames are ever dropped.
    STDMETHODIMP Notify(IBaseFilter *pSelf, Quality q)
    {
        return E_FAIL;
    }


    //	Control interface methods
    virtual HRESULT __stdcall SetParam( 
            /* [in] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [in] */ int Count,
            /* [in] */ BOOL CanChangeMTForVMR);
    virtual HRESULT __stdcall GetParam( 
            /* [out] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [out] */ int *pCount,
            /* [out] */ BOOL *pCanChangeMTForVMR);
    virtual HRESULT __stdcall SetCallback(IgsPushSourceGeneratorCallback *pCallback, INT_PTR Cookie);

    // Resets the stream time to zero
    //
    HRESULT         OnThreadStartPlay();
    HRESULT         OnThreadDestroy();  
    STDMETHODIMP    GetCurrentPosition(LONGLONG *pCurrent);
    STDMETHODIMP    SetPositions( LONGLONG * pCurrent,  DWORD CurrentFlags
                                , LONGLONG * pStop,  DWORD StopFlags );

protected:
    void UpdateFromSeek();

    //overridden pure methods
    virtual HRESULT ChangeStart();
    virtual HRESULT ChangeStop();
    virtual HRESULT ChangeRate();

    // This lock protects: 
    // m_rtSampleTime, m_fFirstSampleDelivered and m_llSampleMediaTimeStart
    //	and CSourceSeeking variables
    CCritSec		m_TimesProtect; 
    //	Private critical section
    CCritSec		m_ParamLock; 
    vector<CMediaType>  m_MediaTypeList;
    bool            m_CanChangeMTForVMR;
    CRefTime		m_rtSampleTime;    // The time to be stamped on each sample
    bool			m_fFirstSampleDelivered;
    BYTE			m_DebugFillColor;
    IgsPushSourceGeneratorCallback	*m_pCallback;
    INT_PTR			m_Cookie;
};

class CgsPushSourceGenerator :	public CSource,
                            //public CPersistStream,
                            public IgsPushSourceGenerator
{
public:

    static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    // -------------------
    //	IPersistStream methods
 //   HRESULT WriteToStream(IStream *pStream);
 //   HRESULT ReadFromStream(IStream *pStream);
 //   int SizeMax();
 //   STDMETHODIMP GetClassID(CLSID *pClsid);
    //DWORD GetSoftwareVersion(void) { return 0; };

    // -------------------
    //	Control interface methods
    virtual HRESULT _stdcall SetParam(AM_MEDIA_TYPE *pMediaTypes,
            /* [in] */ int Count,
            /* [in] */ BOOL CanChangeMTForVMR);
    virtual HRESULT _stdcall GetParam( 
            /* [out] */ AM_MEDIA_TYPE *pMediaTypes,
            /* [out] */ int *pCount,
            /* [out] */ BOOL *pCanChangeMTForVMR);
    virtual HRESULT __stdcall SetCallback(IgsPushSourceGeneratorCallback *pCallback, INT_PTR Cookie);

private:

    //	Constructor - just calls the base class constructor
    CgsPushSourceGenerator(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);

    ~CgsPushSourceGenerator();
};
