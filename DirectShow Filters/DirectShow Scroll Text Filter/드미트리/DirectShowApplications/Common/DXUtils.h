//---------------------------------------------------------------------------
// Modified: 20.02.2014
#ifndef DXUtilsH
#define DXUtilsH
#include <Classes.hpp>
#include <dshow.h>
#include <Dvdmedia.h>
#include <Qedit.h>
#include <comdef.h>
#include "DavisSampleGrabber.h"
// define common smart pointers
#include "DavisList.h"

//---------------------------------------------------------------------------
#define NANO 10000000

#define SAFE_RELEASE(pObject) if(pObject){ pObject->Release(); pObject = NULL;}
#define SAFE_ADELETE(pObject) if(pObject){ delete[] pObject; pObject = NULL;}
#define SAFE_DELETE(pObject) if(pObject){ delete pObject; pObject = NULL;}

#define LONG2DBL(Time) ((long double)(Time) / NANO)

#define _DEF_FULL_SMARTPTR(int, iint) _COM_SMARTPTR_TYPEDEF(int, iint);  _COM_SMARTPTR_SPECIALIZE(int);
#define _DEF_FULL_SMARTPTR2(int) _DEF_FULL_SMARTPTR(int, __uuidof(int))

_COM_SMARTPTR_SPECIALIZE(IClassFactory);
//_COM_SMARTPTR_SPECIALIZE(IUnknown);

_DEF_FULL_SMARTPTR2(IGraphBuilder);
_DEF_FULL_SMARTPTR2(IMediaControl);
_DEF_FULL_SMARTPTR2(IMediaSeeking);
_DEF_FULL_SMARTPTR2(IMediaPosition);
_DEF_FULL_SMARTPTR2(IMediaEventEx);
_DEF_FULL_SMARTPTR2(IBaseFilter);
_DEF_FULL_SMARTPTR2(IFilterGraph2);
_DEF_FULL_SMARTPTR2(IMediaFilter);
_DEF_FULL_SMARTPTR2(IReferenceClock);
_DEF_FULL_SMARTPTR2(IFileSourceFilter);
_DEF_FULL_SMARTPTR2(ICaptureGraphBuilder2);
_DEF_FULL_SMARTPTR2(IPin);
_DEF_FULL_SMARTPTR2(ISampleGrabber);
_DEF_FULL_SMARTPTR2(IVideoWindow);
_DEF_FULL_SMARTPTR2(IBasicVideo2);
_DEF_FULL_SMARTPTR2(IBasicVideo);
_DEF_FULL_SMARTPTR2(IBasicAudio);
_DEF_FULL_SMARTPTR2(IEnumFilters);
_DEF_FULL_SMARTPTR2(IEnumPins);
_DEF_FULL_SMARTPTR2(IEnumMediaTypes);
_DEF_FULL_SMARTPTR2(ISpecifyPropertyPages);
_DEF_FULL_SMARTPTR2(IFileSinkFilter);
_DEF_FULL_SMARTPTR2(IFileSinkFilter2);
_DEF_FULL_SMARTPTR2(IMediaSample2);
_DEF_FULL_SMARTPTR2(IConfigInterleaving);
_DEF_FULL_SMARTPTR2(IDavisSampleGrabber);
_DEF_FULL_SMARTPTR2(IAMStreamConfig);
_DEF_FULL_SMARTPTR2(IKsPropertySet);


namespace DXUtils
{

//---------------------------------------------------------------------------
#ifndef _FRAME_TYPES_
#define _FRAME_TYPES_
typedef enum {ftProgressive = 0, ftTopFF = 1, ftBottomFF = 2 } FrameTypes;
#endif
class TMediaProps
{
public:
	bool	IsVideo;
	bool	Valid;
    bool	IsExtended;  // aspect and frametype

	int 	Width;
	int 	Height;
	int 	AspectX;
	int 	AspectY;
	double	FrameRate;
	REFERENCE_TIME AvgTimePerFrame;

	FrameTypes	FrameType;

	int 	Channels;
	int		Bits;
	int		Frequency;
	int		BlockAlign;

    AnsiString	SubType;
};
//---------------------------------------------------------------------------
// smart pointer for storing AM_MEDIA_TYPE ptr
class TAMMediaTypePtr : public TSmartPtr<AM_MEDIA_TYPE>
{
public:
	~TAMMediaTypePtr();
    void Delete();
};
//---------------------------------------------------------------------------
// Here AnsiString MonikerName can have one of two forms:
// 1. plain string contains moniker name.
// 2. "meta moniker" - string in form : \tFilterName\tCLSID\tDLL_Filename\tDllFirst

HRESULT AddSourceFilterByMoniker(IGraphBuilder *pGraph, AnsiString MonikerName,
								 LPCWSTR wszFileName, IBaseFilter **pFilter);
HRESULT AddSourceFilterByCLSID(IGraphBuilder *pGraph,  const CLSID &rclsid,
								 LPCWSTR wszFileName, IBaseFilter **pFilter);                                 
HRESULT GetPin(IBaseFilter *pFilter, PIN_DIRECTION PinDir, IPin **ppPin, int Number);
HRESULT GetUnconnectedPin(IBaseFilter *pFilter, PIN_DIRECTION PinDir, IPin **ppPin, int PinNum = 0);
HRESULT GetFriendlyNameFromMoniker(IMoniker *pMoniker, WideString &FriendlyName);
HRESULT CreateFilterByMoniker(AnsiString MonikerName, IBaseFilter **pFilter);
HRESULT AddFilterByMoniker(IGraphBuilder *pGraph, AnsiString MonikerName
						, LPCWSTR wszName, IBaseFilter **pFilter);
HRESULT AddFilterByCLSID(IGraphBuilder *pGraph, const CLSID &rclsid,
						 LPCWSTR wszName, IBaseFilter **pFilter);
HRESULT AddGraphToRot(IUnknown *pGraph, DWORD &dwRegister);
void __fastcall RemoveGraphFromRot(DWORD &dwRegister);
void WINAPI DeleteMediaType(AM_MEDIA_TYPE *pmt);
AM_MEDIA_TYPE *WINAPI CreateMediaType(AM_MEDIA_TYPE const *pSrc);
HRESULT WINAPI CopyMediaType(AM_MEDIA_TYPE *pmtTarget, const AM_MEDIA_TYPE *pmtSource);
void WINAPI FreeMediaType(AM_MEDIA_TYPE &mt);
WideString PrintMediaType(WideString label, const AM_MEDIA_TYPE *pmtIn);
WideString __fastcall DumpGraph(IFilterGraph *pGraph);
WideString __fastcall Indent(WideString Message, WideString IndentString, bool IndentFirstLine);
HRESULT FindPinInterface(IBaseFilter *pFilter, REFGUID iid, void **ppUnk);
HRESULT FindFilterInterface(IGraphBuilder *pGraph, REFGUID iid, void **ppUnk);
HRESULT FindInterfaceAnywhere(IGraphBuilder *pGraph, REFGUID iid, void **ppUnk);
HRESULT FindRenderer(IGraphBuilder *pGraph, IBaseFilter **pFilter, const GUID *MajorType);
HRESULT FindFilter(IGraphBuilder *pGraph, const CLSID &rclsid, IBaseFilter **pFilter);
long Time2Frames(AnsiString Time, double Rate);
AnsiString Frames2Time(long Frame, double Rate, int Type);
HRESULT __fastcall GetMediaProperties(AM_MEDIA_TYPE &mt, TMediaProps &Props);
HRESULT __fastcall GetInputMediaProperties(IBaseFilter *pBaseFilter, TMediaProps &Props, int PinNum = -1);
HRESULT __fastcall GetExtendedInputMediaProperties(IBaseFilter *pBaseFilter, TMediaProps &Props, int PinNum = -1);
HRESULT __fastcall GetExtendedVideoPropertiesFromUpStream(IBaseFilter *pBaseFilter, TMediaProps &Props, int PinNum = -1);
HRESULT __fastcall GetFilterName(IBaseFilter *pBaseFilter, WideString &Name);
HRESULT __fastcall GetFilterDefName(IBaseFilter *pBaseFilter, WideString &Name);
HRESULT __fastcall GetFilterName(const CLSID &rclsid, WideString &Name);
HRESULT __fastcall GetFilterName(AnsiString MonikerName, WideString &Name);
WideString __fastcall GetFilterName(AnsiString MonikerName);
HRESULT __fastcall InsertFilterBefore(IGraphBuilder *pGraphBuilder, IBaseFilter *pBaseFilter, IBaseFilter *pFilterForInsert, int PinNum = -1); // -1 means first connected
WideString WideSprintf(const WideString Format, ...);
WideString FormatDXError(HRESULT hr);
HRESULT GetUpstreamFilter(IBaseFilter *pBaseFilter, IBaseFilter **ppUpstreamFilter, int InPinNum = -1); // -1 means - first
HRESULT GetDownstreamFilter(IBaseFilter *pBaseFilter, IBaseFilter **ppDownstreamFilter, int OutPinNum = -1); // -1 means - first
HRESULT RemoveUnconnectedFilters(IGraphBuilder *pGraph);
//	Creates COM object from DLL without registration in system
HRESULT CreateObjectFromPath(char* pPath, REFCLSID clsid, IUnknown** ppUnk, IUnknown** ppUnkFactory = NULL);
HRESULT CreateObjectFromAnywhere(char* pPath, REFCLSID clsid, IUnknown** ppUnk, bool DLLFirst = true);
HRESULT AddFilterByCLSIDFromAnywhere(IGraphBuilder *pGraph, char* pPath, const CLSID &rclsid, LPCWSTR wszName, IBaseFilter **ppFilter, bool DLLFirst = true);

HRESULT __fastcall ConnectTwoFilters(IGraphBuilder *pGraph, IBaseFilter *pFirst, IBaseFilter *pSecond, bool bDirect = false);
HRESULT __fastcall GetCaptureFormats(IPin *pCapturePin, TMediaProps *pMediaProps, int *pMediaPropsSize);
HRESULT __fastcall GetCaptureFormats(IBaseFilter *pFilter, bool bVideo, TMediaProps *pMediaProps, int *pMediaPropsSize);
HRESULT __fastcall GetCaptureFormats(AnsiString MonikerName, bool bVideo, TMediaProps *pMediaProps, int *pMediaPropsSize);
//---------------------------------------------------------------------------
// CMEdiaType copied from baseclasses
//
/* Helper class that derived pin objects can use to compare media
   types etc. Has same data members as the struct AM_MEDIA_TYPE defined
   in the streams IDL file, but also has (non-virtual) functions */
class CMediaType : public _AMMediaType {

public:

    ~CMediaType();
    CMediaType();
    CMediaType(const GUID * majortype);
    CMediaType(const AM_MEDIA_TYPE&, HRESULT* phr = NULL);
    CMediaType(const CMediaType&, HRESULT* phr = NULL);

    CMediaType& operator=(const CMediaType&);
    CMediaType& operator=(const AM_MEDIA_TYPE&);

    BOOL operator == (const CMediaType&) const;
    BOOL operator != (const CMediaType&) const;

    HRESULT Set(const CMediaType& rt);
    HRESULT Set(const AM_MEDIA_TYPE& rt);

    BOOL IsValid() const;

    const GUID *Type() const { return &majortype;} ;
    void SetType(const GUID *);
    const GUID *Subtype() const { return &subtype;} ;
    void SetSubtype(const GUID *);

    BOOL IsFixedSize() const {return bFixedSizeSamples; };
    BOOL IsTemporalCompressed() const {return bTemporalCompression; };
    ULONG GetSampleSize() const;

    void SetSampleSize(ULONG sz);
    void SetVariableSize();
    void SetTemporalCompression(BOOL bCompressed);

    // read/write pointer to format - can't change length without
    // calling SetFormat, AllocFormatBuffer or ReallocFormatBuffer

    BYTE*   Format() const {return pbFormat; };
    ULONG   FormatLength() const { return cbFormat; };

    void SetFormatType(const GUID *);
    const GUID *FormatType() const {return &formattype; };
    BOOL SetFormat(BYTE *pFormat, ULONG length);
    void ResetFormatBuffer();
    BYTE* AllocFormatBuffer(ULONG length);
    BYTE* ReallocFormatBuffer(ULONG length);

    void InitMediaType();

    BOOL MatchesPartial(const CMediaType* ppartial) const;
    BOOL IsPartiallySpecified(void) const;
};
// CMEdiaType end
//---------------------------------------------------------------------------
// from base classes
// llMulDiv function implements the formula ((a*b)+rnd)/c
LONGLONG WINAPI llMulDiv(LONGLONG a, LONGLONG b, LONGLONG c, LONGLONG rnd);
}; //namespace
using namespace DXUtils;
#endif
