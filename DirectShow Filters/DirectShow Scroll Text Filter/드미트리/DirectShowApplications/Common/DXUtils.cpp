//---------------------------------------------------------------------------
// Modified: 20.02.2014
#pragma hdrstop
#include "DXUtils.h"
#include <SysUtils.hpp>
#include <Dvdmedia.h>
#include <math.h>
#include <Registry.hpp>
#include <stdio.h>
#include <initguid>
#include "DavisSampleGrabber.h"  // init
#include <algorithm.h>


//---------------------------------------------------------------------------
#pragma package(smart_init)
#ifdef _DEBUG
#  pragma link "strmbasd.lib"
#else
#  pragma link "strmbase.lib"
#endif
#pragma link "amstrmid.lib"
#pragma link "quartz.lib"
//---------------------------------------------------------------------------

#define CHECK_RETURN(hr) if (FAILED(hr)) { return E_FAIL;}
#define CHECK_OBJECT_RETURN(ptr) if (ptr == NULL) { return E_FAIL;}

#define QueryFilterInfoReleaseGraph(fi) if ((fi).pGraph) (fi).pGraph->Release();
#define QueryPinInfoReleaseFilter(pi) if ((pi).pFilter) (pi).pFilter->Release();

_DEF_FULL_SMARTPTR2(IMoniker);
_DEF_FULL_SMARTPTR2(IBindCtx);


#define MY_DECLARE_GUID(name, l, w1, w2, b1, b2, b3, b4, b5, b6, b7, b8)\
	const GUID name = { l, w1, w2, { b1, b2,  b3,  b4,  b5,  b6,  b7,  b8 } }

MY_DECLARE_GUID(FORMAT_VideoInfo2,
				0xf72a76A0, 0xeb0a, 0x11d0, 0xac, 0xe4, 0x00, 0x00, 0xc0, 0xcc, 0x16, 0xba);

namespace DXUtils
{
// strmbase.lib implements this for compatibility with people who
// managed to link to this directly.  we don't want to advertise it.
//
// STDAPI_(/* T */ CHAR *) GetSubtypeName(const GUID *pSubtype);

STDAPI_(CHAR *) GetSubtypeNameA(const GUID *pSubtype);
STDAPI_(WCHAR *) GetSubtypeNameW(const GUID *pSubtype);

#ifdef UNICODE
#define GetSubtypeName GetSubtypeNameW
#else
#define GetSubtypeName GetSubtypeNameA
#endif

//---------------------------------------------------------------------------
#ifdef _OBJBASE_H_

//  Outputting GUID names.  If you want to include the name
//  associated with a GUID (eg CLSID_...) then
//
//      GuidNames[yourGUID]
//
//  Returns the name defined in uuids.h as a string

typedef struct
{
	CHAR   *szName;
	GUID    guid;
} GUID_STRING_ENTRY;

class CGuidNameList
{
public:
	CHAR *operator [](const GUID &guid);
};

extern CGuidNameList GuidNames;

/*  Stuff for printing out our GUID names */

GUID_STRING_ENTRY g_GuidNames[] =
{
#define OUR_GUID_ENTRY(name, l, w1, w2, b1, b2, b3, b4, b5, b6, b7, b8) \
	{ #name, { l, w1, w2, { b1, b2,  b3,  b4,  b5,  b6,  b7,  b8 } } },
#include <uuids.h>
};
CGuidNameList GuidNames;
int g_cGuidNames = sizeof(g_GuidNames) / sizeof(g_GuidNames[0]);

char *CGuidNameList::operator [](const GUID &guid)
{
	for (int i = 0; i < g_cGuidNames; i++)
	{
		if (g_GuidNames[i].guid == guid)
		{
			return g_GuidNames[i].szName;
		}
	}
	if (guid == GUID_NULL)
	{
		return "GUID_NULL";
	}

	// !!! add something to print FOURCC guids?

	// shouldn't this print the hex CLSID?

	return AnsiString("Unknown GUID " + GUIDToString(guid)).c_str();
}

#endif

//---------------------------------------------------------------------------
TAMMediaTypePtr::~TAMMediaTypePtr()
{
	Delete();
};
void TAMMediaTypePtr::Delete()
{
    if (pObject)
    {
        DeleteMediaType(pObject);
        pObject = NULL;
    }
}
//---------------------------------------------------------------------------
// general purpose function to delete a heap allocated AM_MEDIA_TYPE structure
// which is useful when calling IEnumMediaTypes::Next as the interface
// implementation allocates the structures which you must later delete
// the format block may also be a pointer to an interface to release

//---------------------------------------------------------------------------
void WINAPI DeleteMediaType(AM_MEDIA_TYPE *pmt)
{
	// allow NULL pointers for coding simplicity

	if (pmt == NULL)
	{
		return;
	}

	FreeMediaType(*pmt);
	CoTaskMemFree((PVOID)pmt);
    pmt = NULL;
}
//---------------------------------------------------------------------------
// this also comes in useful when using the IEnumMediaTypes interface so
// that you can copy a media type, you can do nearly the same by creating
// a CMediaType object but as soon as it goes out of scope the destructor
// will delete the memory it allocated (this takes a copy of the memory)
AM_MEDIA_TYPE *WINAPI CreateMediaType(AM_MEDIA_TYPE const *pSrc)
{
	if (!pSrc)
	{
		return NULL;
	}

	// Allocate a block of memory for the media type

	AM_MEDIA_TYPE *pMediaType =
		(AM_MEDIA_TYPE *)CoTaskMemAlloc(sizeof(AM_MEDIA_TYPE));

	if (pMediaType == NULL)
	{
		return NULL;
	}
	// Copy the variable length format block

	HRESULT hr = CopyMediaType(pMediaType, pSrc);
	if (FAILED(hr))
	{
		CoTaskMemFree((PVOID)pMediaType);
		return NULL;
	}

	return pMediaType;
}
//---------------------------------------------------------------------------
//  Copy 1 media type to another
HRESULT WINAPI CopyMediaType(AM_MEDIA_TYPE *pmtTarget, const AM_MEDIA_TYPE *pmtSource)
{
	//  We'll leak if we copy onto one that already exists - there's one
	//  case we can check like that - copying to itself.
	if (pmtSource == pmtTarget)
	{
		return E_FAIL;
	}
	*pmtTarget = *pmtSource;
	if (pmtSource->cbFormat != 0)
	{
		if (pmtSource->pbFormat == NULL)
		{
			return E_FAIL;
		}
		pmtTarget->pbFormat = (PBYTE)CoTaskMemAlloc(pmtSource->cbFormat);
		if (pmtTarget->pbFormat == NULL)
		{
			pmtTarget->cbFormat = 0;
			return E_OUTOFMEMORY;
		}
		else
		{
			CopyMemory((PVOID)pmtTarget->pbFormat, (PVOID)pmtSource->pbFormat,
					   pmtTarget->cbFormat);
		}
	}
	if (pmtTarget->pUnk != NULL)
	{
		pmtTarget->pUnk->AddRef();
	}

	return S_OK;
}

//  Free an existing media type (ie free resources it holds)
//---------------------------------------------------------------------------
void WINAPI FreeMediaType(AM_MEDIA_TYPE &mt)
{
	if (mt.cbFormat != 0)
	{
		CoTaskMemFree((PVOID)mt.pbFormat);

		// Strictly unnecessary but tidier
		mt.cbFormat = 0;
		mt.pbFormat = NULL;
	}
	if (mt.pUnk != NULL)
	{
		mt.pUnk->Release();
		mt.pUnk = NULL;
	}
}
//---------------------------------------------------------------------------
HRESULT AddSourceFilterByMoniker(IGraphBuilder *pGraph, AnsiString MonikerName,
								 LPCWSTR wszFileName, IBaseFilter **pFilter)
{
	HRESULT hr;

	if (!pGraph)
	{
		return E_POINTER;
	}
	IBaseFilterPtr pMyFilter;
	hr = AddFilterByMoniker(pGraph, MonikerName, NULL, &pMyFilter);
	if (SUCCEEDED(hr))
	{
		IFileSourceFilterPtr Src = pMyFilter;
		hr = Src->Load(wszFileName, NULL);
		if (SUCCEEDED(hr) && pFilter)
		{
			*pFilter = pMyFilter.Detach();
		}
	}
	return hr;
}
//---------------------------------------------------------------------------
HRESULT AddSourceFilterByCLSID(IGraphBuilder *pGraph,  const CLSID &rclsid,
								 LPCWSTR wszFileName, IBaseFilter **pFilter)
{
	HRESULT hr;

	if (!pGraph)
	{
		return E_POINTER;
	}
	IBaseFilterPtr pMyFilter;
	hr = AddFilterByCLSID(pGraph, rclsid, NULL, &pMyFilter);
	if (SUCCEEDED(hr))
	{
		IFileSourceFilterPtr Src = pMyFilter;
		hr = Src->Load(wszFileName, NULL);
		if (SUCCEEDED(hr) && pFilter)
		{
			*pFilter = pMyFilter.Detach();;
		}
	}
	return hr;
}
//---------------------------------------------------------------------------
HRESULT GetPin(IBaseFilter *pFilter, PIN_DIRECTION PinDir, IPin **ppPin, int Number)
{
	IEnumPins  	*pEnum = NULL;
	IPin       	*pPin = NULL;
	HRESULT    	hr;
	int			ToSkip;

	ToSkip = Number;

	if (ppPin == NULL)
	{
		return E_POINTER;
	}

	hr = pFilter->EnumPins(&pEnum);
	if (FAILED(hr))
	{
		return hr;
	}
	while (pEnum->Next(1, &pPin, 0) == S_OK)
	{
		PIN_DIRECTION PinDirThis;
		hr = pPin->QueryDirection(&PinDirThis);
		if (FAILED(hr))
		{
			pPin->Release();
			pEnum->Release();
			return hr;
		}
		if (PinDir == PinDirThis)
		{
			//	Skip unneeded pins
			if (ToSkip > 0)
			{
				ToSkip--;
			}
			else
			{
				// Found a match. Return the IPin pointer to the caller.
				*ppPin = pPin;
				pEnum->Release();
				return S_OK;
			}
		}
		// Release the pin for the next time through the loop.
		pPin->Release();
	}
	// No more pins. We did not find a match.
	pEnum->Release();
	return E_NOTIMPL;
}
//---------------------------------------------------------------------------
HRESULT GetUnconnectedPin(
    IBaseFilter *pFilter,   // Pointer to the filter.
    PIN_DIRECTION PinDir,   // Direction of the pin to find.
    IPin **ppPin,           // Receives a pointer to the pin.
    int PinNum)				// number skipped pins
{
	CHECK_OBJECT_RETURN(pFilter);
	CHECK_OBJECT_RETURN(ppPin);

    *ppPin = 0;
    IEnumPinsPtr pEnum;
    IPinPtr pPin;
    HRESULT hr = pFilter->EnumPins(&pEnum);
    CHECK_RETURN(hr);
    int Skipped = 0;
    while (pEnum->Next(1, &pPin, NULL) == S_OK)
    {
        PIN_DIRECTION ThisPinDir;
        hr = pPin->QueryDirection(&ThisPinDir);
	    CHECK_RETURN(hr);
        if (ThisPinDir == PinDir)
        {
            IPinPtr pTmp;
            hr = pPin->ConnectedTo(&pTmp);
            if (FAILED(hr)) // Unconnected, this is the pin we want.
            {
            	if (PinNum == Skipped)
                {
                    *ppPin = pPin.Detach();
                    return S_OK;
                }
                // otherwise skip this pin
                Skipped++;
            }
        }
    }
    // Did not find a matching pin.
    return E_FAIL;
}
//---------------------------------------------------------------------------
HRESULT GetFriendlyNameFromMoniker(IMoniker *pMoniker, WideString &FriendlyName)
{
	HRESULT hr;
	IPropertyBag *pPropBag = NULL;

	hr = pMoniker->BindToStorage(0, 0, IID_IPropertyBag, (void **)&pPropBag);
	if (FAILED(hr))
	{
		return hr;
	}

	VARIANT var;
	VariantInit(&var);
	hr = pPropBag->Read(L"FriendlyName", &var, 0);
	if (SUCCEEDED(hr))
	{
		FriendlyName = WideString(var.bstrVal);
	}
	VariantClear(&var);
	SAFE_RELEASE(pPropBag);
	return S_OK;
}
//---------------------------------------------------------------------------
HRESULT CreateFilterByPlainMoniker(AnsiString MonikerName, IBaseFilter **pFilter)
{
	IBindCtxPtr pBindCtx;
	ULONG chEaten = 0;
	IMonikerPtr pMoniker;
	HRESULT hr;

	hr = CreateBindCtx(0, &pBindCtx);
    CHECK_RETURN(hr);
	hr = MkParseDisplayName(pBindCtx, WideString(MonikerName).c_bstr(), &chEaten, &pMoniker);
    CHECK_RETURN(hr);

    //  bind to a DirectShow filter.
    IBaseFilterPtr pMyFilter = NULL;
    hr = pMoniker->BindToObject(NULL, NULL, IID_IBaseFilter, (void **) &pMyFilter);
    CHECK_RETURN(hr);

    if (pFilter)
    {
        *pFilter = pMyFilter.Detach();
    }

	return S_OK;

}
//---------------------------------------------------------------------------
HRESULT CreateFilterByMoniker(AnsiString MonikerName, IBaseFilter **pFilter)
{
    CHECK_OBJECT_RETURN(pFilter);
    
	if (MonikerName.IsEmpty())
    {
    	return E_INVALIDARG;
    }
    if (MonikerName[1] != '\t')
    {
        // this is not metamoniker
        return CreateFilterByPlainMoniker(MonikerName, pFilter);

    }

    // moniker is metamoniker, so split it to fields
    TSmartPtrEx<TStringList> pMetaMonker;
    ExtractStrings(TSysCharSet()<<'\t', TSysCharSet(), MonikerName.c_str(), pMetaMonker);

    if (pMetaMonker->Count < 4)
    {
     	return E_INVALIDARG;
    }
    AnsiString FilterName = pMetaMonker->Strings[0];
    AnsiString sCLSID = pMetaMonker->Strings[1];
    AnsiString Filename = pMetaMonker->Strings[2];
    Variant DLLFirst = pMetaMonker->Strings[3];

    GUID clsid = StringToGUID(sCLSID);
	IUnknownPtr pUnk;
    HRESULT hr = CreateObjectFromAnywhere(Filename.c_str(), clsid, &pUnk, (bool)DLLFirst);

    IBaseFilterPtr pBaseFilter = pUnk.Detach();
    *pFilter = pBaseFilter.Detach();
    
	return hr;
}
//---------------------------------------------------------------------------
HRESULT AddFilterByMoniker(IGraphBuilder *pGraph, AnsiString MonikerName,
						   LPCWSTR wszName, IBaseFilter **pFilter)
{
	HRESULT hr;

	if (!pGraph)
	{
		return E_POINTER;
	}
    IBaseFilterPtr pMyFilter;
    hr = CreateFilterByMoniker(MonikerName, &pMyFilter);
    CHECK_RETURN(hr);

    WideString Name = wszName;
    if (wszName == NULL)
    {
    	AnsiString Str = "@device:sw:";
    	if (MonikerName.SubString(1, Str.Length()) == Str)
        {
        	// This is native DS filter
        	GetFilterDefName(pMyFilter, Name);
        }
        else
        {
         	GetFilterName(MonikerName, Name);
        }
    }
    hr = pGraph->AddFilter(pMyFilter, Name);
    CHECK_RETURN(hr);

    if (pFilter)
    {
    	*pFilter = pMyFilter.Detach();
    }

	return hr;
}
//---------------------------------------------------------------------------
HRESULT AddFilterByCLSID(IGraphBuilder *pGraph, const CLSID &rclsid,
						 LPCWSTR wszName, IBaseFilter **pFilter)
{

	HRESULT hr;
	IBaseFilterPtr pBase;
	hr = pBase.CreateInstance(rclsid);
	if (SUCCEEDED(hr))
	{
		WideString Name = wszName;
		if (wszName == NULL)
		{
			GetFilterName(rclsid, Name);
		}
		hr = pGraph->AddFilter(pBase, Name);
		if (SUCCEEDED(hr) && pBase != NULL && pFilter != NULL)
		{
			*pFilter = pBase.Detach();
		}
	}
	return hr;
}
//---------------------------------------------------------------------------
HRESULT AddGraphToRot(IUnknown *pGraph, DWORD &dwRegister)
{
	IMoniker *pMoniker;
	IRunningObjectTable *pROT;
	if (FAILED(GetRunningObjectTable(0, &pROT)))
	{
		return E_FAIL;
	}

	WCHAR wsz[128];
	wsprintfW(wsz, L"FilterGraph %08x pid %08x", (DWORD_PTR)pGraph,
			  GetCurrentProcessId());

	HRESULT hr = CreateItemMoniker(L"!", wsz, &pMoniker);
	if (SUCCEEDED(hr))
	{
		hr = pROT->Register(ROTFLAGS_REGISTRATIONKEEPSALIVE, pGraph, pMoniker, &dwRegister);
		pMoniker->Release();
	}

	pROT->Release();
	return hr;
}
//---------------------------------------------------------------------------
void __fastcall RemoveGraphFromRot(DWORD &dwRegister)
{
	IRunningObjectTable *pROT;
	if (!dwRegister)
	{
		return;
	}

	if (SUCCEEDED(GetRunningObjectTable(0, &pROT)))
	{
		pROT->Revoke(dwRegister);
		pROT->Release();
	}
	dwRegister = NULL;
}
//---------------------------------------------------------------------------
//	use %S type for char* and %s for wchar_t*
WideString WideSprintf(const WideString Format, ...)
{
/*        va_list va;
        va_start(va, Format);
		const int BufSize = 4096;
        wchar_t  ach[BufSize];
		wchar_t *ptr = ach;
		wchar_t *ptr2 = ach;
		size_t Remaining = 0;
        StringCbVPrintfExW(ach, 4096, &ptr, &Remaining, STRSAFE_NULL_ON_FAILURE, Format.c_bstr(), va);
        va_end(va);

        return WideString(ach, (ptr - ach));*/
    va_list va;
    va_start(va, Format);
    int BufSize = vsnwprintf(NULL, 0, Format, va) + 1;
    wchar_t *pBuf = new wchar_t[BufSize];
    vsnwprintf(pBuf, BufSize, Format, va);
    WideString WRet = pBuf;
    va_end(va);
    delete[] pBuf;
    return  WRet;
}
//---------------------------------------------------------------------------
WideString FormatDXError(HRESULT hr)
{
	const int 	BufSize = 4096;
    wchar_t  	Buff[BufSize] = L"";
    AMGetErrorTextW(hr, Buff, BufSize);
    return TrimRight(WideString(Buff));
}
//---------------------------------------------------------------------------
WideString __fastcall Indent(WideString Message, WideString IndentString, bool IndentFirstLine)
{
	int pos;
	WideString Source, Result;
	Source = Message;

	Result = "";

	if (IndentFirstLine)
	{
		Result = IndentString;
	}

	while ((pos = Source.Pos("\r\n")) > 0)
	{
		if (pos == Source.Length() - 1)
		{
			break;
		}
		Result = Result + Source.SubString(1, pos + 1) + IndentString;
		Source.Delete(1, pos + 1);
	}

	Result = Result + Source;

	return Result;
}
//---------------------------------------------------------------------------
WideString PrintMediaType(const AM_MEDIA_TYPE *pmtIn)
{
	if (!pmtIn)
	{
		return WideString("pmtIn is NULL");
	}

	WideString WStr = "";
#define ADD_STRING(val) WStr = WStr + (val) + L"\r\n";
	try
	{
		// Dump the GUID types and a short description

		try
		{
			ADD_STRING(WideSprintf("Major type: %hs",
								   GuidNames[pmtIn->majortype]));
			ADD_STRING(WideSprintf("Subtype: %hs",
								   GuidNames[pmtIn->subtype]));
			ADD_STRING(WideSprintf("Subtype description: %hs", GetSubtypeName(&pmtIn->subtype)));
			ADD_STRING(WideSprintf("Format type: %hs",
								   GuidNames[pmtIn->formattype]));
		}
		catch (...) {}


		// Dump the generic media types

		if (pmtIn->bTemporalCompression)
		{
			ADD_STRING("Temporally compressed");
		}
		else
		{
			ADD_STRING("Not temporally compressed");
		}

		if (pmtIn->bFixedSizeSamples)
		{
			ADD_STRING(WideSprintf(TEXT("Sample size: %d"), (int)pmtIn->lSampleSize));
		}
		else
		{
			ADD_STRING(TEXT("Variable size samples"));
		}

		if (pmtIn->formattype == FORMAT_VideoInfo && pmtIn->pbFormat != NULL)
		{
			// Dump the contents of the BITMAPINFOHEADER structure
			BITMAPINFOHEADER *pbmi = HEADER(pmtIn->pbFormat);
			VIDEOINFOHEADER *pVideoInfo = (VIDEOINFOHEADER *)pmtIn->pbFormat;

			ADD_STRING(WideSprintf(TEXT("Source rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcSource.left,
								   (int)pVideoInfo->rcSource.top,
								   (int)pVideoInfo->rcSource.right,
								   (int)pVideoInfo->rcSource.bottom));

			ADD_STRING(WideSprintf(TEXT("Target rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcTarget.left,
								   (int)pVideoInfo->rcTarget.top,
								   (int)pVideoInfo->rcTarget.right,
								   (int)pVideoInfo->rcTarget.bottom));

			ADD_STRING(WideSprintf(TEXT("Size of BITMAPINFO structure: %d"), (int)pbmi->biSize));
			if (pbmi->biCompression < 256)
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit  (%d)"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (int)pbmi->biCompression));
			}
			else
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit '%4.4hs'"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (char *)&pbmi->biCompression));
			}
			ADD_STRING(WideSprintf(TEXT("AvgTimePerFrame: %g msec"), (double)pVideoInfo->AvgTimePerFrame / 10000));
			ADD_STRING(WideSprintf(TEXT("Image size: %d"), (int)pbmi->biSizeImage));
			ADD_STRING(WideSprintf(TEXT("Planes: %d"), (int)pbmi->biPlanes));
			ADD_STRING(WideSprintf(TEXT("X Pels per metre: %d"), (int)pbmi->biXPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Y Pels per metre: %d"), (int)pbmi->biYPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Colours used: %d"), (int)pbmi->biClrUsed));

		}
		else if (pmtIn->pbFormat != NULL && (pmtIn->formattype == FORMAT_VideoInfo2
											 || pmtIn->formattype == FORMAT_MPEGVideo
											 || pmtIn->formattype == FORMAT_MPEG2Video))
		{
			// Dump the contents of the BITMAPINFOHEADER structure
			VIDEOINFOHEADER2 *pVideoInfo = (VIDEOINFOHEADER2 *)pmtIn->pbFormat;
			BITMAPINFOHEADER *pbmi = &pVideoInfo->bmiHeader;

			ADD_STRING(WideSprintf(TEXT("Source rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcSource.left,
								   (int)pVideoInfo->rcSource.top,
								   (int)pVideoInfo->rcSource.right,
								   (int)pVideoInfo->rcSource.bottom));

			ADD_STRING(WideSprintf(TEXT("Target rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcTarget.left,
								   (int)pVideoInfo->rcTarget.top,
								   (int)pVideoInfo->rcTarget.right,
								   (int)pVideoInfo->rcTarget.bottom));

			ADD_STRING(WideSprintf(TEXT("Size of BITMAPINFO structure: %d"), (int)pbmi->biSize));
			if (pbmi->biCompression < 256)
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit  (%d)"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (int)pbmi->biCompression));
			}
			else
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit '%4.4hs'"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (char *)&pbmi->biCompression));
			}
			ADD_STRING(WideSprintf(TEXT("AvgTimePerFrame: %g msec"), (double)pVideoInfo->AvgTimePerFrame / 10000));
			ADD_STRING(WideSprintf(TEXT("InterlaceFlags: %x"), (int)pVideoInfo->dwInterlaceFlags));
			ADD_STRING(WideSprintf(TEXT("Picture aspect ratio: %dx%d"), (int)pVideoInfo->dwPictAspectRatioX, (int)pVideoInfo->dwPictAspectRatioY));
			ADD_STRING(WideSprintf(TEXT("Image size: %d"), (int)pbmi->biSizeImage));
			ADD_STRING(WideSprintf(TEXT("Planes: %d"), (int)pbmi->biPlanes));
			ADD_STRING(WideSprintf(TEXT("X Pels per metre: %d"), (int)pbmi->biXPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Y Pels per metre: %d"), (int)pbmi->biYPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Colours used: %d"), (int)pbmi->biClrUsed));

		}
		else if (pmtIn->majortype == MEDIATYPE_Audio && pmtIn->pbFormat != NULL)
		{
			if ((pmtIn->subtype != MEDIASUBTYPE_MPEG1Packet)
				&& (pmtIn->cbFormat >= sizeof(PCMWAVEFORMAT)))
			{
				// Dump the contents of the WAVEFORMATEX type-specific format structure

				WAVEFORMATEX *pwfx = (WAVEFORMATEX *) pmtIn->pbFormat;
				ADD_STRING(WideSprintf(TEXT("wFormatTag: %d"), pwfx->wFormatTag));
				ADD_STRING(WideSprintf(TEXT("nChannels: %d"), pwfx->nChannels));
				ADD_STRING(WideSprintf(TEXT("nSamplesPerSec: %d"), (int)pwfx->nSamplesPerSec));
				ADD_STRING(WideSprintf(TEXT("nAvgBytesPerSec: %d"), (int)pwfx->nAvgBytesPerSec));
				ADD_STRING(WideSprintf(TEXT("nBlockAlign: %d"), pwfx->nBlockAlign));
				ADD_STRING(WideSprintf(TEXT("wBitsPerSample: %d"), pwfx->wBitsPerSample));

				// PCM uses a WAVEFORMAT and does not have the extra size field

				if (pmtIn->cbFormat >= sizeof(WAVEFORMATEX))
				{
					ADD_STRING(WideSprintf(TEXT("cbSize: %d"), pwfx->cbSize));
				}
			}
			else
			{
			}

		}
		else
		{
			ADD_STRING(WideSprintf(TEXT("Format type %hs"),
								   GuidNames[pmtIn->formattype]));
			// !!!! should add code to dump wave format, others
		}
	}
	catch (...)
	{
		ADD_STRING(TEXT("Exception..."));
	}
#undef ADD_STRING
	return WStr;
}
//---------------------------------------------------------------------------
WideString __fastcall DumpGraph(IFilterGraph *pGraph)
{
	WideString WStr;
    HRESULT hr;

	if (!pGraph)
	{
		return "pGraph is NULL";
	}

	IEnumFilters *pFilters = NULL;
	WStr = WideSprintf(L"DumpGraph [%p]\r\n", pGraph);

	if (FAILED(pGraph->EnumFilters(&pFilters)))
	{
		WStr = WStr + TEXT("EnumFilters failed!\r\n");
	}

	IBaseFilter *pFilter = NULL;
	ULONG	n;
	while (pFilters->Next(1, &pFilter, &n) == S_OK)
	{
		FILTER_INFO	info;
		memset(&info, 0, sizeof(info));

		if (FAILED(pFilter->QueryFilterInfo(&info)))
		{
			WStr = WStr + WideSprintf(TEXT("\tFilter\t[%p]  -- failed QueryFilterInfo\r\n"), pFilter);
		}
		else
		{
			QueryFilterInfoReleaseGraph(info);

			// !!! should QueryVendorInfo here!

			WStr = WStr + WideSprintf(TEXT("\tFilter\t[%p]  '%ls'\r\n"), pFilter, info.achName);

            GUID FilterClass;
            hr = pFilter->GetClassID(&FilterClass);
            if (SUCCEEDED(hr))
            {
             	WStr = WStr + WideSprintf(TEXT("\tCLSID\t%hs\r\n"), GUIDToString(FilterClass));
    	        WideString ObjectName;
	            hr = GetFilterName(FilterClass, ObjectName);
                if (SUCCEEDED(hr))
                {
                    WStr = WStr + WideSprintf(TEXT("\tName\t'%ls'\r\n"), ObjectName);
                }
            }



			IEnumPins *pins = NULL;

			if (FAILED(pFilter->EnumPins(&pins)))
			{
				WStr = WStr + TEXT("EnumPins failed!\r\n");
			}
			else
			{
				IPin *pPin = NULL;
				while (pins->Next(1, &pPin, &n) == S_OK)
				{
					PIN_INFO info;
					memset(&info, 0, sizeof(info));

					if (FAILED(pPin->QueryPinInfo(&info)))
					{
						WStr = WStr + WideSprintf(TEXT("\t\tPin\t[%p]  -- failed QueryPinInfo\r\n"), pPin);
					}
					else
					{
						QueryPinInfoReleaseFilter(info);

						IPin *pPinConnected = NULL;

						HRESULT hr = pPin->ConnectedTo(&pPinConnected);

						if (pPinConnected)
						{
							WStr = WStr + WideSprintf(TEXT("\t\tPin\t[%p]  '%ls' [%lsput]  Connected to pin [%p]\r\n"),
													  pPin, info.achName,
													  info.dir == PINDIR_INPUT ? L"In" : L"Out",
													  pPinConnected);

							SAFE_RELEASE(pPinConnected);

							// perhaps we should really dump the type both ways as a sanity
							// check?
							if (info.dir == PINDIR_OUTPUT)
							{
								AM_MEDIA_TYPE mt;
								memset(&mt, 0, sizeof(mt));

								hr = pPin->ConnectionMediaType(&mt);

								if (SUCCEEDED(hr))
								{
									try
									{
										WStr = WStr + Indent("Connection Info\r\n" + PrintMediaType(&mt), "\t\t\t", true);
									}
									catch (...)
									{
										WStr = WStr + " PrintMediaType failed\r\n";
									}
									FreeMediaType(mt);
								}
							}
						}
						else
						{
							WStr = WStr + WideSprintf(TEXT("\t\tPin [%p]  '%ls' [%lsput]\r\n"),
													  pPin, info.achName,
													  info.dir == PINDIR_INPUT ? L"In" : L"Out");

							if (info.dir == PINDIR_OUTPUT)
							{

								IEnumMediaTypes *pMTypes = NULL;
								hr = pPin->EnumMediaTypes(&pMTypes);
								if (SUCCEEDED(hr))
								{
									AM_MEDIA_TYPE *pmt = NULL;
									hr = pMTypes->Next(1, &pmt, NULL);
									if (hr == S_OK && pmt)
									{
										try
										{
											WStr = WStr + Indent("Preferred media type\r\n" + PrintMediaType(pmt), "\t\t\t", true);
										}
										catch (...)
										{
											WStr = WStr + " PrintMediaType failed\r\n";
										}
										DeleteMediaType(pmt);
									}
									SAFE_RELEASE(pMTypes);
								}

							}
						}
					}
					SAFE_RELEASE(pPin);
				}
				SAFE_RELEASE(pins);
			}
		}
		SAFE_RELEASE(pFilter);
	}
	SAFE_RELEASE(pFilters);

	return WStr;
}
//---------------------------------------------------------------------------
HRESULT FindPinInterface(
	IBaseFilter *pFilter,  // Pointer to the filter to search.
	REFGUID iid,           // IID of the interface.
	void **ppUnk)          // Receives the interface pointer.
{
	if (!pFilter || !ppUnk) { return E_POINTER; }

	HRESULT hr = E_FAIL;
	IEnumPins *pEnum = 0;
	if (FAILED(pFilter->EnumPins(&pEnum)))
	{
		return E_FAIL;
	}
	// Query every pin for the interface.
	IPin *pPin = 0;
	while (S_OK == pEnum->Next(1, &pPin, 0))
	{
		hr = pPin->QueryInterface(iid, ppUnk);
		pPin->Release();
		if (SUCCEEDED(hr))
		{
			break;
		}
	}
	pEnum->Release();
	return hr;
}
//---------------------------------------------------------------------------
HRESULT FindFilterInterface(
	IGraphBuilder *pGraph, // Pointer to the Filter Graph Manager.
	REFGUID iid,           // IID of the interface to retrieve.
	void **ppUnk)          // Receives the interface pointer.
{
	if (!pGraph || !ppUnk) { return E_POINTER; }

	HRESULT hr = E_FAIL;
	IEnumFilters *pEnum = NULL;
	IBaseFilter *pF = NULL;
	if (FAILED(pGraph->EnumFilters(&pEnum)))
	{
		return E_FAIL;
	}
	// Query every filter for the interface.
	while (S_OK == pEnum->Next(1, &pF, 0))
	{
		hr = pF->QueryInterface(iid, ppUnk);
		pF->Release();
		if (SUCCEEDED(hr))
		{
			break;
		}
	}
	pEnum->Release();
	return hr;
}
//---------------------------------------------------------------------------
HRESULT FindInterfaceAnywhere(
	IGraphBuilder *pGraph,
	REFGUID iid,
	void **ppUnk)
{
	if (!pGraph || !ppUnk) { return E_POINTER; }
	HRESULT hr = E_FAIL;
	IEnumFilters *pEnum = 0;
	if (FAILED(pGraph->EnumFilters(&pEnum)))
	{
		return E_FAIL;
	}
	// Loop through every filter in the graph.
	IBaseFilter *pF = 0;
	while (S_OK == pEnum->Next(1, &pF, 0))
	{
		hr = pF->QueryInterface(iid, ppUnk);
		if (FAILED(hr))
		{
			// The filter does not expose the interface, but maybe
			// one of its pins does.
			hr = FindPinInterface(pF, iid, ppUnk);
		}
		pF->Release();
		if (SUCCEEDED(hr))
		{
			break;
		}
	}
	pEnum->Release();
	return hr;
}
//---------------------------------------------------------------------------
HRESULT FindRenderer(
	IGraphBuilder *pGraph, 	// 	Pointer to the Filter Graph Manager.
	IBaseFilter **pFilter,  // 	Receives the interface pointer.
	const GUID *MajorType)			//  Major type of connected input pin
{
	if (!pGraph || !pFilter) { return E_POINTER; }
	HRESULT hr = E_FAIL;
	IEnumFiltersPtr pEnum;
	IEnumPinsPtr  	pEnumPins;
	IBaseFilterPtr 	pF;
	PIN_DIRECTION 	PinDirThis;
	bool 			bConnected;
	bool 			bOutput;

	if (FAILED(pGraph->EnumFilters(&pEnum)))
	{
		return E_FAIL;
	}
	// Query every filter for output pin
	while (S_OK == pEnum->Next(1, &pF, 0))
	{
		IPinPtr pPin;
		IPinPtr pPin2;
		hr = pF->EnumPins(&pEnumPins);
		if (FAILED(hr)) { continue; }
		bOutput = false;
		bConnected = false;
		while (S_OK == pEnumPins->Next(1, &pPin, 0))
		{
			hr = pPin->QueryDirection(&PinDirThis);
			if (FAILED(hr)) { continue; }
			if (PinDirThis == PINDIR_OUTPUT)
			{
				// Filter has output pin - it cannot be renderer
				bOutput = true;
				continue;
			}
			hr = pPin->ConnectedTo(&pPin2);
			if (FAILED(hr)) { continue; }
			if (pPin2)
			{
				//	Check media type
				if (MajorType != NULL)
				{
					AM_MEDIA_TYPE mt;
					memset(&mt, 0, sizeof(mt));
					hr = pPin->ConnectionMediaType(&mt);
					if (FAILED(hr)) { continue; }
					if (mt.majortype == *MajorType)
					{
						bConnected = true;
					}
					FreeMediaType(mt);
				}
				else
				{
					bConnected = true;
				}
			}
		}
		if (!bOutput && bConnected)
		{
			//	Found!
			*pFilter = pF.Detach();
			return S_OK;
		}
	}
	*pFilter = NULL;
	return E_NOTIMPL;
}
//---------------------------------------------------------------------------
HRESULT FindFilter(
	IGraphBuilder *pGraph, 	// 	Pointer to the Filter Graph Manager.
    const CLSID &rclsid,	//	filter CLSID
	IBaseFilter **pFilter  // 	Receives the interface pointer.
	)
{
	if (!pGraph || !pFilter) { return E_POINTER; }
	HRESULT hr = E_FAIL;
	IEnumFiltersPtr pEnum;
	IBaseFilterPtr 	pF;

	if (FAILED((hr = pGraph->EnumFilters(&pEnum))))
	{
		return hr;
	}
	// Query every filter for CLSID
    GUID FilterClsid;
	while (S_OK == pEnum->Next(1, &pF, 0))
	{
    	hr = pF->GetClassID(&FilterClsid);
        if (SUCCEEDED(hr))
        {
         	if (FilterClsid == rclsid)
            {
				*pFilter = pF.Detach();
				return S_OK;
            }
        }
	}
	*pFilter = NULL;
	return E_NOTIMPL;
}
//---------------------------------------------------------------------------
long Time2Frames(AnsiString Time, double Rate)
{
	long h;
	long min;
	long sec;
	long frames;
	int p, i;
	long Frame;
	AnsiString Str2, Str, Delim = ":";

	if (Time.Pos(Delim) == 0)
	{
		Delim = ";"; // DF
	}

	if (Time.Pos(Delim) == 0)
	{
		return -1;
	}
	p = Time.Pos(Delim);
	Str = Time.SubString(1, p - 1);

	if (Str.IsEmpty())
	{
		return 0;
	}
	h = Str.ToInt();
	Str2 = Time.SubString(p + 1, Time.Length() - p);
	p = Str2.Pos(Delim);
	Str = Str2.SubString(1, p - 1);

	if (Str.IsEmpty())
	{
		return 0;
	}
	min = Str.ToInt();
	Str2 = Str2.SubString(p + 1, Str2.Length() - p);
	p = Str2.Pos(Delim);
	Str = Str2.SubString(1, p - 1);

	if (Str.IsEmpty())
	{
		return 0;
	}
	sec = Str.ToInt();
	Str = Str2.SubString(p + 1, Str2.Length() - p);

	if (Str.IsEmpty())
	{
		return 0;
	}
	frames = Str.ToInt();

	#define DBL_ACCURACY 0.0001
    double UsingRate = Rate;
    int CorrectionFrames = 0;
    bool IsRateInteger = !(fabs(Rate - floor(Rate + DBL_ACCURACY)) > DBL_ACCURACY);
    if (Delim == ";")
	{
    	// DF
       	int BaseRate = Rate * 100. + DBL_ACCURACY;
       	if (BaseRate == 2997)
		{
        	//	NTSC DF
            UsingRate = 30.;
            int PassedMinutes = min + 60 * h;
            int PassedTenMinutes = PassedMinutes / 10;
            int DroppedFrames = (PassedMinutes - PassedTenMinutes) * 2;
            CorrectionFrames = -DroppedFrames;
        }
    }
    else
    {
    	// 	NDF
        if (!IsRateInteger)
        {
	        //	Using next integer framerate
          	UsingRate = int(Rate + 1.);
        }
    }
    Frame = long((long double)frames + (long double)UsingRate * sec
    		+ (long double)UsingRate * 60. * min
            + (long double)UsingRate * 60. * 60. * h
            + (long double)CorrectionFrames
            + 1.0 - DBL_ACCURACY);
            
    return Frame;

/*
	Fr = (frames + Base * sec + Base * 60 * min + Base * 60 * 60 * h);
	Fr1 = Fr;

	if (Delim == ";")
	{
		ten = -1;

		for (i = 0; i <= Fr1; i += (30 * 60))
		{
			ten++;

			if (ten == 10)
			{
				ten = 0;
			}

			if (ten == 0)
			{
				continue;
			}
			Fr -= 2;
		}
	}
	return Fr;
*/
}

//---------------------------------------------------------------------------
__inline double Frame2Seconds(int Frame, double Rate)
{
    return (double)Frame / Rate;
}
//---------------------------------------------------------------------------
//	Type:
//	0 - frames
//	1 - SMPTE
//	2 - SMPTE DF
//---------------------------------------------------------------------------
AnsiString Frames2Time(long Frame, double Rate, int Type)
{
    int BaseRate = Rate * 100. + DBL_ACCURACY;
    double UsingRate = Rate;
    long UsingFrame = Frame;
    int OutH, OutM, OutS, OutF; 
    bool bUseDropFrame = false;

	if (Type == 0)
	{
		return AnsiString(Frame);
	}
        
    if (BaseRate == 2997)
    {
        //  NTSC
        UsingRate = 30.;
		bUseDropFrame = Type == 2 ? true : false;
        if (bUseDropFrame)
        {
            int MinutesPassed = floor(Frame2Seconds(UsingFrame, UsingRate) / 60.);
            int AlreadyDroppedLabels = (MinutesPassed - floor(MinutesPassed / 10)) * 2;
            int TotalMinutesPassed = floor(Frame2Seconds(UsingFrame + AlreadyDroppedLabels, UsingRate) / 60.);
            int DroppedLabels = (TotalMinutesPassed - floor(TotalMinutesPassed / 10)) * 2;
            
            UsingFrame += DroppedLabels;          
        }
    }
    else
    {
        if (fabs(Rate - floor(Rate + DBL_ACCURACY)) > DBL_ACCURACY)
        {
            //	not integer framerate
            bUseDropFrame = Type == 2 ? true : false;
            if (!bUseDropFrame)
            {
                //	for not-integer framerates use:
                //	NDF: rounded up to integer
                //	DF: real framerate
                UsingRate = int(Rate + 1.);
            }
        }
    }
    double UsingTime = Frame2Seconds(UsingFrame, UsingRate); 
    OutH = floor(UsingTime / (60 * 60));
    OutM = floor(UsingTime / 60.) - OutH * 60;;
    OutS = floor(UsingTime) -  OutH * 60 * 60 - OutM * 60;
    OutF = floor((UsingTime - floor(UsingTime)) * UsingRate + DBL_ACCURACY);
    char Separator = bUseDropFrame ? ';' : ':';
    AnsiString RetStr = AnsiString().sprintf("%02d%c%02d%c%02d%c%02d", OutH, Separator, OutM, Separator, OutS, Separator, OutF);
    return RetStr;

    #undef DBL_ACCURACY
/*	int h;
	int min;
	int sec;
	int frames;
	int ten, i;
	AnsiString Ret;

	if (Type == 0)
	{
		return AnsiString(Fr);
	}

//	if (((int)(Base * 100.)) == 2997)
    int BaseHandred = Base * 100. + 0.5;
	if (BaseHandred == 2997)
	{
		Base = 30.;

		if (Type == 2)
		{
			//30fps drop frame!!
			Ret = "";
			ten = -1;

			for (i = 0; i <= Fr; i += (30 * 60))
			{
				ten++;

				if (ten == 10)
				{
					ten = 0;
				}

				if (ten == 0)
				{
					continue;
				}
				Fr += 2;
			}
			sec = Fr / Base;
			frames = floor((Fr / Base - sec) * Base + 0.5);
			min = sec / 60;
			sec = sec - min * 60;
			h = min / 60;
			min = min - h * 60;
			Ret = AnsiString().sprintf("%02d", h);
			Ret = Ret + ";";
			Ret = Ret + AnsiString().sprintf("%02d", min);
			Ret = Ret + ";";
			Ret = Ret + AnsiString().sprintf("%02d", sec);
			Ret = Ret + ";";
			Ret = Ret + AnsiString().sprintf("%02d", frames);
			return Ret;
		}
	}
	Ret = "";
	sec = Fr / Base;
	frames = floor((Fr / Base - sec) * Base + 0.5);
	min = sec / 60;
	sec = sec - min * 60;
	h = min / 60;
	min = min - h * 60;
	Ret = AnsiString().sprintf("%02d", h);
	Ret = Ret + ":";
	Ret = Ret + AnsiString().sprintf("%02d", min);
	Ret = Ret + ":";
	Ret = Ret + AnsiString().sprintf("%02d", sec);
	Ret = Ret + ":";
	Ret = Ret + AnsiString().sprintf("%02d", frames);
	return Ret;       */
}
//---------------------------------------------------------------------------
HRESULT __fastcall GetMediaProperties(AM_MEDIA_TYPE &mt, TMediaProps &Props)
{
	HRESULT hr;
    Props.SubType = GuidNames[mt.subtype];
    if (int Pos = Props.SubType.Pos("_"))
    {
    	// remove word "MEDIASUBTYPE_"
        Props.SubType = Props.SubType.SubString(Pos + 1, Props.SubType.Length() - Pos);
    }    
	if (mt.majortype == MEDIATYPE_Video)
	{
		//	This is video stream
		VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)mt.pbFormat;
		VIDEOINFOHEADER2 *pVih2 = (VIDEOINFOHEADER2 *)mt.pbFormat;
		if (mt.pbFormat)
		{
			if (mt.formattype != FORMAT_MPEGVideo
				&& mt.formattype != FORMAT_MPEG2Video
				&& mt.formattype != FORMAT_VideoInfo
				&& mt.formattype != FORMAT_VideoInfo2)
			{
				return E_FAIL;
			}
			Props.IsVideo = true;

			if (pVih->AvgTimePerFrame == 0)
			{
				Props.FrameRate = -1;
			}
			else
			{
				Props.FrameRate = (long double)NANO / pVih->AvgTimePerFrame;
			}
            Props.AvgTimePerFrame = pVih->AvgTimePerFrame;

			//	Round up to three digits after point
			Props.FrameRate = (double)((int)(Props.FrameRate * 1000)) / 1000.;

			Props.FrameType = ftProgressive;
            Props.IsExtended = false;
			if (mt.formattype == FORMAT_MPEG2Video
				|| mt.formattype == FORMAT_VideoInfo2)
			{
	            Props.IsExtended = true;
                Props.SubType = AnsiString((char *)&pVih2->bmiHeader.biCompression, 4);
				Props.AspectX = pVih2->dwPictAspectRatioX;
				Props.AspectY = pVih2->dwPictAspectRatioY;
				Props.Width   = pVih2->bmiHeader.biWidth;
				Props.Height  = pVih2->bmiHeader.biHeight;
				if (pVih2->dwInterlaceFlags & AMINTERLACE_IsInterlaced)
				{
					Props.FrameType	= ftBottomFF;
					if (pVih2->dwInterlaceFlags & AMINTERLACE_Field1First)
					{
						Props.FrameType	= ftTopFF;
					}
				}
			}
			else
			{
                Props.SubType = AnsiString((char *)&pVih->bmiHeader.biCompression, 4);
				Props.AspectX = pVih->bmiHeader.biWidth;
				Props.AspectY = pVih->bmiHeader.biHeight;
				Props.Width   = pVih->bmiHeader.biWidth;
				Props.Height  = pVih->bmiHeader.biHeight;
			}
			Props.Valid = true;
			return S_OK;
		}
	}
	else if (mt.majortype == MEDIATYPE_Audio)
	{
		if (mt.formattype == FORMAT_WaveFormatEx)
		{
			// Dump the contents of the WAVEFORMATEX type-specific format structure

			WAVEFORMATEX *pwfx = (WAVEFORMATEX *) mt.pbFormat;
			if (pwfx)
			{
				Props.Channels 		= pwfx->nChannels;
				Props.Bits			= pwfx->wBitsPerSample;
				Props.Frequency		= pwfx->nSamplesPerSec;
				Props.BlockAlign	= pwfx->nBlockAlign;
				Props.IsVideo		= false;
				FreeMediaType(mt);
				Props.Valid = true;
				return S_OK;
			}
		}
	}
    return S_FALSE;
}
//---------------------------------------------------------------------------
HRESULT __fastcall GetFilterName(IBaseFilter *pBaseFilter, WideString &Name)
{
	HRESULT hr;
	FILTER_INFO	info;
	if (pBaseFilter == NULL)
	{
		return E_INVALIDARG;
	}

	if (FAILED(hr = pBaseFilter->QueryFilterInfo(&info)))
	{
		Name = "";
		return hr;
	}
	else
	{
		QueryFilterInfoReleaseGraph(info);
		Name = WideString(info.achName);
	}
	return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __fastcall InsertFilterBefore(IGraphBuilder *pGraphBuilder, IBaseFilter *pBaseFilter,
									  IBaseFilter *pFilterForInsert, int PinNum)
{
	if (!pBaseFilter || !pFilterForInsert || !pGraphBuilder)
	{
		return E_INVALIDARG;
	}

	IBaseFilterPtr pFilter = pBaseFilter;
	IBaseFilterPtr pFilterIns = pFilterForInsert;
	IGraphBuilderPtr pGraph = pGraphBuilder;
	if (pFilter == NULL || pFilterIns == NULL || pGraph == NULL)
	{
		return E_INVALIDARG;
	}

	HRESULT hr = S_OK;
	IPinPtr pPin;
	IPinPtr pPin2;
	//	Create Capture Graph Builder object
	ICaptureGraphBuilder2Ptr pBuilder;
	pBuilder.CreateInstance(CLSID_CaptureGraphBuilder2);
	hr = pBuilder->SetFiltergraph(pGraph);
	if (FAILED(hr)) { return hr; }

	//	Get input connected pin
	int i = PinNum == -1 ? 0 : PinNum;
	do
	{
		hr = GetPin(pFilter, PINDIR_INPUT, &pPin, i++);
		if (FAILED(hr))
		{
			break;
		}
		hr = pPin->ConnectedTo(&pPin2);
		if (SUCCEEDED(hr))
		{
			break;
		}
	}
	while (PinNum == -1);
	if (pPin2 == NULL)
	{
		return VFW_E_NOT_CONNECTED;
	}
	//	Disconnect them
	hr = pPin->Disconnect();
	if (FAILED(hr)) { return hr; }
	hr = pPin2->Disconnect();
	if (FAILED(hr)) { return hr; }

	//	Connect filters via Insert filter
	hr =  pBuilder->RenderStream(NULL, NULL, pPin2, pFilterIns, pFilter);
	return hr;
}
//---------------------------------------------------------------------------
HRESULT __fastcall GetFilterName(const CLSID &rclsid, WideString &Name)
{
	TRegistry *pReg = new TRegistry(KEY_READ);
	try
	{
		pReg->RootKey = HKEY_CLASSES_ROOT;
		pReg->OpenKeyReadOnly("\\CLSID\\" + GUIDToString(rclsid));
		Name = pReg->ReadString("");
	}
	__finally
	{
		delete pReg;
	}
	return S_OK;
}
//---------------------------------------------------------------------------
// parse moniker and get filter name
HRESULT __fastcall GetFilterName(AnsiString MonikerName, WideString &Name)
{
	if (!MonikerName.IsEmpty() && MonikerName[1] == '\t')
    {
    	// this is metamoniker
        TSmartPtrEx<TStringList> pMetaMonker;
        ExtractStrings(TSysCharSet()<<'\t', TSysCharSet(), MonikerName.c_str(), pMetaMonker);

        if (pMetaMonker->Count >= 4)
        {
            Name = pMetaMonker->Strings[0];
            return S_OK;
        }
    }

	AnsiString Str = "@device:";
	if (MonikerName.SubString(1, Str.Length()) != Str)
    {
    	// unknown format
        return E_FAIL;
    }
    AnsiString CurrentMoniker = MonikerName.SubString(Str.Length() + 1, MonikerName.Length() - Str.Length());
    if (CurrentMoniker.Length() < 1)
    {
        return E_FAIL;
    }
	int Pos = CurrentMoniker.Pos(":");
    if (Pos == 0)
    {
     	return E_FAIL;
    }
    // get category
    Str = CurrentMoniker.SubString(1, Pos - 1);
    if (Str.IsEmpty())
    {
     	return E_FAIL;
    }
    // delete with next ':'
    CurrentMoniker.Delete(1, Str.Length() + 1);
    if (CurrentMoniker.Length() < 1)
    {
        return E_FAIL;
    }
    
    AnsiString sCLSID;
    AnsiString FriendlyName;
    // switch on Str
    if (Str == "sw")
    {
    	// native DirectShow filter
        // "@device:sw:{<ds_category>}\{<clsid>}"

		Pos = CurrentMoniker.Pos("\\");
	    if (Pos == 0)
	    {
	     	return E_FAIL;
	    }
	    sCLSID = CurrentMoniker.SubString(Pos + 1, CurrentMoniker.Length() - Pos);
    }
    else if (Str == "dmo")
    {
    	// "@device:dmo:{<clsid>}{<dmo_category>}"
		Pos = CurrentMoniker.Pos("}");
	    if (Pos == 0)
	    {
	     	return E_FAIL;
	    }
	    sCLSID = CurrentMoniker.SubString(1, Pos);
    }
    else if (Str == "cm")
    {
    	// - WMM drivers:
    	//"@device:cm:{<CLSID_LegacyAmFilterCategory>}\{<clsid>}"
    	//"@device:cm:{<CLSID_VideoCompressorCategory>}\<vcm_codec_fourcc>"
    	//"@device:cm:{<CLSID_AudioCompressorCategory>}\<wFormatTag(decimal)><acm_codec_name>"
    	//"@device:cm:{<CLSID_AudioInputDeviceCategory>}\<device_name>"
    	//"@device:cm:{<CLSID_AudioRendererCategory>}\<device_name>"
    	//"@device:cm:{<CLSID_MidiRendererCategory>}\<device_name>"
        
   	    AnsiString Keyname = "\\Software\\Microsoft\\ActiveMovie\\devenum\\";
        Keyname = Keyname + CurrentMoniker;

        // need to read CLSID value from this key
        TRegistry *pReg = new TRegistry(KEY_READ);
        try
        {
            pReg->RootKey = HKEY_CURRENT_USER;
            pReg->OpenKeyReadOnly(Keyname);
            FriendlyName = pReg->ReadString("FriendlyName");
        }
        __finally
        {
            delete pReg;
        }
    }
    else
    {
    	// unknown
     	return E_FAIL;
    }  

    if (!FriendlyName.IsEmpty())
    {
     	Name = FriendlyName;
        return S_OK;
    }

    if (sCLSID.IsEmpty())
    {
     	return E_FAIL;
    }

    CLSID clsid = StringToGUID(sCLSID);
    return GetFilterName(clsid, Name);
}
//---------------------------------------------------------------------------
WideString __fastcall GetFilterName(AnsiString MonikerName)
{
	WideString WStr;
    GetFilterName(MonikerName, WStr);
    return WStr;
}
//---------------------------------------------------------------------------
HRESULT __fastcall GetFilterDefName(IBaseFilter *pBaseFilter, WideString &Name)
{
	if (!pBaseFilter)
	{
		return E_INVALIDARG;
	}
    GUID clsid;
    HRESULT hr;
    hr = pBaseFilter->GetClassID(&clsid);
	if (FAILED(hr))
	{
		return hr;
	}
    hr = GetFilterName(clsid, Name);
	if (FAILED(hr))
	{
		return hr;
	}
    return S_OK; 	
}
//---------------------------------------------------------------------------
//	Get video properties of upstream output pin
//	only if they are extended 
HRESULT __fastcall GetExtendedVideoPropertiesFromUpStream(IBaseFilter *pBaseFilter,
														TMediaProps &Props, int PinNum)
{
	HRESULT hr;

	if (!pBaseFilter)
	{
		return E_INVALIDARG;
	}
	Props.Valid = false;

	IPinPtr pPin;
	IBaseFilterPtr pFilter = pBaseFilter;

	bool GotPin = false;

	if (PinNum != -1)
	{
		hr = GetPin(pBaseFilter, PINDIR_INPUT, &pPin, PinNum);
		if (SUCCEEDED(hr))
		{
			GotPin = true;
		}
	}
	else
	{
		do
		{
			hr = GetPin(pBaseFilter, PINDIR_INPUT, &pPin, 0);
			if (FAILED(hr))
			{
				break;
			}
            GotPin = true;
            break;
		}
		while (1);
	}

	if (!GotPin)
	{
		return E_FAIL;
	}

    IPinPtr pOutPin;
    hr = pPin->ConnectedTo(&pOutPin);
	if (FAILED(hr)) { return hr; }

    //	enum output media types
    IEnumMediaTypesPtr pEnum;
    hr = pOutPin->EnumMediaTypes(&pEnum);
    if (FAILED(hr)) { return hr; }

    //	Get properties
    AM_MEDIA_TYPE *pmt = NULL;

    while(!Props.Valid && pEnum->Next(1, &pmt, 0) == S_OK)
    {
        if (pmt->formattype == FORMAT_MPEG2Video
            || pmt->formattype == FORMAT_VideoInfo2)
        {
            hr = GetMediaProperties(*pmt, Props);
        }
        DeleteMediaType(pmt);
    }
	return Props.Valid ? S_OK : hr;
}
//---------------------------------------------------------------------------
//	Get video or audio froperties of input connection
HRESULT __fastcall GetInputMediaProperties(IBaseFilter *pBaseFilter, TMediaProps &Props, int PinNum)
{
	HRESULT hr;

	if (!pBaseFilter)
	{
		return E_INVALIDARG;
	}
	Props.Valid = false;

	IPinPtr pPin;
	IBaseFilterPtr pFilter = pBaseFilter;

	//	Get properties
	AM_MEDIA_TYPE mt;
	memset(&mt, 0, sizeof(mt));
	bool GotPin = false;

	if (PinNum != -1)
	{
		hr = GetPin(pBaseFilter, PINDIR_INPUT, &pPin, PinNum);
		if (SUCCEEDED(hr))
		{
			GotPin = true;
		}
	}
	else
	{
		do
		{
			hr = GetPin(pBaseFilter, PINDIR_INPUT, &pPin, 0);
			if (FAILED(hr))
			{
				break;
			}
            GotPin = true;
            break;
		}
		while (1);
	}

	if (!GotPin)
	{
		return E_FAIL;
	}
    hr = pPin->ConnectionMediaType(&mt);
	if (FAILED(hr)) { return hr; }

    hr = GetMediaProperties(mt, Props);

	FreeMediaType(mt);
	return hr;
}
//---------------------------------------------------------------------------
//	Get video or audio properties of input connection
//	if connection is video then tries to get extended properties
//	travelling upstream
HRESULT __fastcall GetExtendedInputMediaProperties(IBaseFilter *pBaseFilter, TMediaProps &Props, int PinNum)
{
	HRESULT hr;

    hr = GetInputMediaProperties(pBaseFilter, Props, PinNum);
	if (FAILED(hr)) { return hr; }
	if (!Props.Valid) {	return hr; }
    if (Props.IsExtended || !Props.IsVideo)
    {
     	return S_OK;
    }
    //	Try to get extended properties from upstream filter
    TMediaProps ExtProps;
    hr = GetExtendedVideoPropertiesFromUpStream(pBaseFilter, ExtProps);
	if (FAILED(hr)) { return hr; }
    if (ExtProps.Valid && ExtProps.IsExtended)
    {
       	//	copy extended values
        Props.IsExtended 	= ExtProps.IsExtended;
        Props.FrameType		= ExtProps.FrameType;
        Props.AspectX 		= ExtProps.AspectX;
        Props.AspectY 		= ExtProps.AspectY;
        return S_OK;
    }
    // 	still have not extended properties
    //	try to recurse
    //	find upstream filter and call this method on it

    //	find first connected input pin
	IPinPtr pPin;
    IPinPtr pOutPin;
	bool GotPin = false;
    do
    {
        hr = GetPin(pBaseFilter, PINDIR_INPUT, &pPin, 0);
        if (SUCCEEDED(hr))
        {
		    hr = pPin->ConnectedTo(&pOutPin);
	        if (SUCCEEDED(hr))
    	    {
		        GotPin = true;
                break;
            }
        }
        else
        {
        	break;
        }
    }
    while (1);
    
	if (!GotPin)
	{
		return E_FAIL;
	}
	//	get upstream filter reference        
    PIN_INFO Info;
    memset(&Info, 0, sizeof(Info));
    hr = pOutPin->QueryPinInfo(&Info);
    if (SUCCEEDED(hr))
    {
    	//	run into recursion
        hr = GetExtendedInputMediaProperties(Info.pFilter, ExtProps);
        QueryPinInfoReleaseFilter(Info);
        if (ExtProps.Valid && ExtProps.IsExtended)
        {
        	//	copy extended values
            Props.IsExtended 	= ExtProps.IsExtended;
            Props.FrameType		= ExtProps.FrameType;
            Props.AspectX 		= ExtProps.AspectX;
            Props.AspectY 		= ExtProps.AspectY;
            return S_OK;
        }
        return hr;
    }
    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT GetUpstreamFilter(IBaseFilter *pBaseFilter, IBaseFilter **ppUpstreamFilter, int InPinNum)
{
	HRESULT hr;
   	if (!pBaseFilter || !ppUpstreamFilter)
	{
		return E_INVALIDARG;
	}

    //	find first connected input pin
	IPinPtr pPin;
    IPinPtr pOutPin;
    int i = 0;
	bool GotPin = false;
    do
    {
        hr = GetPin(pBaseFilter, PINDIR_INPUT, &pPin, InPinNum == -1 ? i++ : InPinNum);
        if (SUCCEEDED(hr))
        {
		    hr = pPin->ConnectedTo(&pOutPin);
	        if (SUCCEEDED(hr))
    	    {
		        GotPin = true;
                break;
            }
            continue;
        }
       	break;
    }
    while (InPinNum == -1);
    
	if (!GotPin)
	{
		return E_FAIL;
	}
	//	get upstream filter reference        
    PIN_INFO Info;
    memset(&Info, 0, sizeof(Info));
    hr = pOutPin->QueryPinInfo(&Info);
    CHECK_RETURN(hr);

   	*ppUpstreamFilter = Info.pFilter;
    
    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT GetDownstreamFilter(IBaseFilter *pBaseFilter, IBaseFilter **ppDownstreamFilter, int OutPinNum)
{
	HRESULT hr;
   	if (!pBaseFilter || !ppDownstreamFilter)
	{
		return E_INVALIDARG;
	}

    //	find first connected output pin
	IPinPtr pPin;
    IPinPtr pInPin;
    int i = 0;
	bool GotPin = false;
    do
    {
        hr = GetPin(pBaseFilter, PINDIR_OUTPUT, &pPin, OutPinNum == -1 ? i++ : OutPinNum);
        if (SUCCEEDED(hr))
        {
		    hr = pPin->ConnectedTo(&pInPin);
	        if (SUCCEEDED(hr))
    	    {
		        GotPin = true;
                break;
            }
            continue;
        }
       	break;
    }
    while (OutPinNum == -1);
    
	if (!GotPin)
	{
		return E_FAIL;
	}
	//	get upstream filter reference        
    PIN_INFO Info;
    memset(&Info, 0, sizeof(Info));
    hr = pInPin->QueryPinInfo(&Info);
    CHECK_RETURN(hr);

   	*ppDownstreamFilter = Info.pFilter;
    
    return S_OK;
}
//---------------------------------------------------------------------------
// define the prototype of the class factory entry point in a COM dll
typedef HRESULT (STDAPICALLTYPE* FN_DLLGETCLASSOBJECT)(REFCLSID clsid, REFIID iid, void** ppv);
//---------------------------------------------------------------------------
//	Creates COM object from DLL without registration in system
HRESULT CreateObjectFromPath(char* pPath, REFCLSID clsid, IUnknown** ppUnk, IUnknown** ppUnkFactory)
{
	if (!pPath || !ppUnk)
    {
     	return E_INVALIDARG;
    }
    // load the target DLL directly
    HMODULE lib = LoadLibrary(pPath);
    if (!lib)
    {
        return HRESULT_FROM_WIN32(GetLastError());
    }

    // the entry point is an exported function
    FN_DLLGETCLASSOBJECT fn = (FN_DLLGETCLASSOBJECT)GetProcAddress(lib, "DllGetClassObject");
    if (fn == NULL)
    {
        return HRESULT_FROM_WIN32(GetLastError());
    }

    // create a class factory
    IUnknownPtr pUnk;
    HRESULT hr = fn(clsid,  IID_IUnknown,  (void**)(IUnknown**)&pUnk);
    if (SUCCEEDED(hr))
    {
        IClassFactoryPtr pCF = pUnk;
        if (pCF == NULL)
        {
            hr = E_NOINTERFACE;
        }
        else
        {
            // ask the class factory to create the object
            hr = pCF->CreateInstance(NULL, IID_IUnknown, (void**)ppUnk);
            if (ppUnkFactory)
            {
             	*ppUnkFactory = pUnk.Detach();
            }
        }     
    }           

    return hr;
}
//---------------------------------------------------------------------------
// creates COM object from registry or from DLL
HRESULT CreateObjectFromAnywhere(char* pPath, REFCLSID clsid, IUnknown** ppUnk, bool DLLFirst)
{
 	HRESULT hr;

    if (DLLFirst && pPath)
    {
        hr = CreateObjectFromPath(pPath, clsid, ppUnk);
        if (FAILED(hr))
        {
	        hr = CoCreateInstance(clsid, NULL, CLSCTX_INPROC_SERVER, IID_IUnknown, (void **)ppUnk);
        }
    }
    else
    {
        hr = CoCreateInstance(clsid, NULL, CLSCTX_INPROC_SERVER, IID_IUnknown, (void **)ppUnk);
        if (FAILED(hr) && pPath)
        {
            hr = CreateObjectFromPath(pPath, clsid, ppUnk);
        }
    }
	return hr;
}
//---------------------------------------------------------------------------
HRESULT AddFilterByCLSIDFromAnywhere(IGraphBuilder *pGraph, char* pPath, const CLSID &rclsid,
						 LPCWSTR wszName, IBaseFilter **ppFilter, bool DLLFirst)
{
	if (!pGraph || !ppFilter)
    {
     	return E_INVALIDARG;
    }
  	HRESULT hr = E_FAIL;
    IUnknownPtr pUnk;
    hr = CreateObjectFromAnywhere(pPath, rclsid, &pUnk, DLLFirst);
    if (SUCCEEDED(hr))
    {
    	IBaseFilterPtr pBaseFilter = pUnk;
        if (pBaseFilter == NULL)
        {
        	return E_NOINTERFACE;
        }
		WideString Name = wszName;
		if (wszName == NULL)
		{
			GetFilterName(rclsid, Name);
		}
		hr = pGraph->AddFilter(pBaseFilter, Name);
		if (SUCCEEDED(hr) && pBaseFilter != NULL)
		{
			*ppFilter = pBaseFilter.Detach();
		}

    }
    return hr;
}
//---------------------------------------------------------------------------
HRESULT RemoveUnconnectedFilters(IGraphBuilder *pGraph)
{
	if (!pGraph)
    {
     	return E_INVALIDARG;
    }
	HRESULT hr;
	IEnumFiltersPtr pEnum;
	IBaseFilterPtr pFilter;
    hr = pGraph->EnumFilters(&pEnum);
    if (FAILED(hr)) { return hr; }

	// Enum pins of filter
	while (S_OK == pEnum->Next(1, &pFilter, 0))
	{
    	IEnumPinsPtr pEnumPins;
    	hr = pFilter->EnumPins(&pEnumPins);
   		if (FAILED(hr)) { return hr; }
        IPinPtr pPin;
        bool IsConnected = false;
		while (S_OK == pEnumPins->Next(1, &pPin, 0))
		{
        	IPinPtr pPin2;
        	hr = pPin->ConnectedTo(&pPin2);
            if (hr == S_OK)
            {
             	// pin is connected so break
                IsConnected = true;
                break;
            }
        }
        if (!IsConnected)
        {
            hr = pGraph->RemoveFilter(pFilter);
            if (FAILED(hr)) { return hr; }
            // restart
			hr = pEnum->Reset();
    		if (FAILED(hr)) { return hr; }
        }
	}

    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __fastcall ConnectTwoFilters(IGraphBuilder *pGraph, IBaseFilter *pFirst
											, IBaseFilter *pSecond, bool bDirect)
{
	CHECK_OBJECT_RETURN(pFirst);
	CHECK_OBJECT_RETURN(pSecond);
	CHECK_OBJECT_RETURN(pGraph);
    
    HRESULT hr;

    IPinPtr pInPin;
    int NumberOfInPin = 0;
    hr = GetUnconnectedPin(pSecond, PINDIR_INPUT, &pInPin);
    while(SUCCEEDED(GetUnconnectedPin(pSecond, PINDIR_INPUT, &pInPin, NumberOfInPin++)))
    {
	    IPinPtr pOutPin;
    	int NumberOfOutPin = 0;
     	while(SUCCEEDED(GetUnconnectedPin(pFirst, PINDIR_OUTPUT, &pOutPin, NumberOfOutPin++)))
        {
            if (bDirect)
            {
                hr = pGraph->ConnectDirect(pOutPin, pInPin, 0);
            }
            else
            {
                hr = pGraph->Connect(pOutPin, pInPin);
            }
            if (SUCCEEDED(hr))
            {
             	return S_OK;
            }
        }
    }
    return E_FAIL;

/*    IPinPtr pOutPin;
    hr = GetUnconnectedPin(pFirst, PINDIR_OUTPUT, &pOutPin);
    CHECK_RETURN(hr);
	CHECK_OBJECT_RETURN(pOutPin);

    IPinPtr pInPin;
    hr = GetUnconnectedPin(pSecond, PINDIR_INPUT, &pInPin);
    CHECK_RETURN(hr);
	CHECK_OBJECT_RETURN(pInPin);

    if (bDirect)
    {
    	hr = pGraph->ConnectDirect(pOutPin, pInPin, 0);
    }
    else
    {
    	hr = pGraph->Connect(pOutPin, pInPin);
    }
    CHECK_RETURN(hr);

	return S_OK;         */
}
//---------------------------------------------------------------------------
// Creates list of available capture formats
// if ppMediaProps==NULL returns S_FALSE and fills *pMediaPropsSize with correct value
HRESULT __fastcall GetCaptureFormats(IPin *pCapturePin, TMediaProps *pMediaProps
									, int *pMediaPropsSize)
{
	CHECK_OBJECT_RETURN(pCapturePin);
	CHECK_OBJECT_RETURN(pMediaPropsSize);

    HRESULT hr;
    IAMStreamConfigPtr pConfig = pCapturePin;
	CHECK_OBJECT_RETURN(pConfig);

    int Count = 0;
    int InfoSize = 0;
    hr = pConfig->GetNumberOfCapabilities(&Count, &InfoSize);
    CHECK_RETURN(hr);

    if (pMediaProps == NULL)
    {
    	*pMediaPropsSize = Count;
        return S_FALSE;
    }

    TSmartArray<BYTE, 0> Buffer(InfoSize);
    TAMMediaTypePtr pMT;

    // version 2
    for (int i = 0; i < Count; i++)
    {
     	hr = pConfig->GetStreamCaps(i, &pMT, Buffer);
	    CHECK_RETURN(hr);
        CHECK_OBJECT_RETURN(pMT);
        hr = GetMediaProperties(*pMT, pMediaProps[i]);
	    CHECK_RETURN(hr);
        pMT.Delete();  // zero pmt to free MT before reuse
    }
    


    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __fastcall GetCaptureFormats(IBaseFilter *pFilter, bool bVideo
								, TMediaProps *pMediaProps, int *pMediaPropsSize)
{
	CHECK_OBJECT_RETURN(pFilter);
	CHECK_OBJECT_RETURN(pMediaPropsSize);

    // inspect output capture pins and find need type

    IEnumPinsPtr pEnum;
    IPinPtr pPin;
    HRESULT hr = pFilter->EnumPins(&pEnum);
    CHECK_RETURN(hr);
    while (pEnum->Next(1, &pPin, NULL) == S_OK)
    {
        PIN_DIRECTION ThisPinDir;
        hr = pPin->QueryDirection(&ThisPinDir);
	    CHECK_RETURN(hr);
        if (ThisPinDir == PINDIR_OUTPUT)
        {
        	// get pin category
            IKsPropertySetPtr pKs;
            GUID PinCategory;
            hr = pPin->QueryInterface(IID_IKsPropertySet, (void **)&pKs);
		    CHECK_RETURN(hr);

            // Try to retrieve the pin category.
            DWORD cbReturned;
            hr = pKs->Get(AMPROPSETID_Pin, AMPROPERTY_PIN_CATEGORY, NULL, 0,
                &PinCategory, sizeof(GUID), &cbReturned);
		    CHECK_RETURN(hr);
            // If this succeeded, pPinCategory now contains the category GUID.
            if (PinCategory != PIN_CATEGORY_CAPTURE)
            {
             	continue;
            }
            TAMMediaTypePtr pMT;

            IEnumMediaTypesPtr pMTEnum;
            hr = pPin->EnumMediaTypes(&pMTEnum);
		    CHECK_RETURN(hr);
            ULONG Fetched;
            hr = pMTEnum->Next(1, &pMT, &Fetched);
		    CHECK_RETURN(hr);
			CHECK_OBJECT_RETURN(pMT);

			if (pMT->majortype == MEDIATYPE_Video && bVideo
            	|| pMT->majortype == MEDIATYPE_Audio && !bVideo)
            {
				hr = GetCaptureFormats(pPin, pMediaProps, pMediaPropsSize);
                return hr;
            }
        }
    }
    // not found
    return E_FAIL;  
}
//---------------------------------------------------------------------------
HRESULT __fastcall GetCaptureFormats(AnsiString MonikerName, bool bVideo
								, TMediaProps *pMediaProps, int *pMediaPropsSize)
{
	CHECK_OBJECT_RETURN(pMediaPropsSize);

    IGraphBuilderPtr pGraph;
    HRESULT hr;
	hr = pGraph.CreateInstance(CLSID_FilterGraph);
    CHECK_RETURN(hr);

    IBaseFilterPtr pFilter;
    hr = AddFilterByMoniker(pGraph, MonikerName, NULL, &pFilter);
    CHECK_RETURN(hr);

	return GetCaptureFormats(pFilter, bVideo, pMediaProps, pMediaPropsSize);   
}
//---------------------------------------------------------------------------
// CMEdiaType copied from baseclasses
//
// helper class that derived pin objects can use to compare media
// types etc. Has same data members as the struct AM_MEDIA_TYPE defined
// in the streams IDL file, but also has (non-virtual) functions


CMediaType::~CMediaType(){
    FreeMediaType(*this);
}


CMediaType::CMediaType()
{
    InitMediaType();
}


CMediaType::CMediaType(const GUID * type)
{
    InitMediaType();
    majortype = *type;
}


// copy constructor does a deep copy of the format block

CMediaType::CMediaType(const AM_MEDIA_TYPE& rt, HRESULT* phr)
{
    HRESULT hr = CopyMediaType(this, &rt);
    if (FAILED(hr) && (NULL != phr)) {
        *phr = hr;
    }
}


CMediaType::CMediaType(const CMediaType& rt, HRESULT* phr)
{
    HRESULT hr = CopyMediaType(this, &rt);
    if (FAILED(hr) && (NULL != phr)) {
        *phr = hr;
    }
}
// this class inherits publicly from AM_MEDIA_TYPE so the compiler could generate
// the following assignment operator itself, however it could introduce some
// memory conflicts and leaks in the process because the structure contains
// a dynamically allocated block (pbFormat) which it will not copy correctly

CMediaType&
CMediaType::operator=(const AM_MEDIA_TYPE& rt)
{
    Set(rt);
    return *this;
}

CMediaType&
CMediaType::operator=(const CMediaType& rt)
{
    *this = (AM_MEDIA_TYPE &) rt;
    return *this;
}

BOOL
CMediaType::operator == (const CMediaType& rt) const
{
    // I don't believe we need to check sample size or
    // temporal compression flags, since I think these must
    // be represented in the type, subtype and format somehow. They
    // are pulled out as separate flags so that people who don't understand
    // the particular format representation can still see them, but
    // they should duplicate information in the format block.

    return ((IsEqualGUID(majortype,rt.majortype) == TRUE) &&
        (IsEqualGUID(subtype,rt.subtype) == TRUE) &&
        (IsEqualGUID(formattype,rt.formattype) == TRUE) &&
        (cbFormat == rt.cbFormat) &&
        ( (cbFormat == 0) ||
          (memcmp(pbFormat, rt.pbFormat, cbFormat) == 0)));
}


BOOL
CMediaType::operator != (const CMediaType& rt) const
{
    /* Check to see if they are equal */

    if (*this == rt) {
        return FALSE;
    }
    return TRUE;
}


HRESULT
CMediaType::Set(const CMediaType& rt)
{
    return Set((AM_MEDIA_TYPE &) rt);
}


HRESULT
CMediaType::Set(const AM_MEDIA_TYPE& rt)
{
    if (&rt != this) {
        FreeMediaType(*this);
        HRESULT hr = CopyMediaType(this, &rt);
        if (FAILED(hr)) {
            return E_OUTOFMEMORY;
        }
    }

    return S_OK;    
}


BOOL
CMediaType::IsValid() const
{
    return (!IsEqualGUID(majortype,GUID_NULL));
}


void
CMediaType::SetType(const GUID* ptype)
{
    majortype = *ptype;
}


void
CMediaType::SetSubtype(const GUID* ptype)
{
    subtype = *ptype;
}


ULONG
CMediaType::GetSampleSize() const {
    if (IsFixedSize()) {
        return lSampleSize;
    } else {
        return 0;
    }
}


void
CMediaType::SetSampleSize(ULONG sz) {
    if (sz == 0) {
        SetVariableSize();
    } else {
        bFixedSizeSamples = TRUE;
        lSampleSize = sz;
    }
}


void
CMediaType::SetVariableSize() {
    bFixedSizeSamples = FALSE;
}


void
CMediaType::SetTemporalCompression(BOOL bCompressed) {
    bTemporalCompression = bCompressed;
}

BOOL
CMediaType::SetFormat(BYTE * pformat, ULONG cb)
{
    if (NULL == AllocFormatBuffer(cb))
	return(FALSE);

    memcpy(pbFormat, pformat, cb);
    return(TRUE);
}


// set the type of the media type format block, this type defines what you
// will actually find in the format pointer. For example FORMAT_VideoInfo or
// FORMAT_WaveFormatEx. In the future this may be an interface pointer to a
// property set. Before sending out media types this should be filled in.

void
CMediaType::SetFormatType(const GUID *pformattype)
{
    formattype = *pformattype;
}


// reset the format buffer

void CMediaType::ResetFormatBuffer()
{
    if (cbFormat) {
        CoTaskMemFree((PVOID)pbFormat);
    }
    cbFormat = 0;
    pbFormat = NULL;
}


// allocate length bytes for the format and return a read/write pointer
// If we cannot allocate the new block of memory we return NULL leaving
// the original block of memory untouched (as does ReallocFormatBuffer)

BYTE*
CMediaType::AllocFormatBuffer(ULONG length)
{

    // do the types have the same buffer size

    if (cbFormat == length) {
        return pbFormat;
    }

    // allocate the new format buffer

    BYTE *pNewFormat = (PBYTE)CoTaskMemAlloc(length);
    if (pNewFormat == NULL) {
        if (length <= cbFormat) return pbFormat; //reuse the old block anyway.
        return NULL;
    }

    // delete the old format

    if (cbFormat != 0) {
        CoTaskMemFree((PVOID)pbFormat);
    }

    cbFormat = length;
    pbFormat = pNewFormat;
    return pbFormat;
}


// reallocate length bytes for the format and return a read/write pointer
// to it. We keep as much information as we can given the new buffer size
// if this fails the original format buffer is left untouched. The caller
// is responsible for ensuring the size of memory required is non zero

BYTE*
CMediaType::ReallocFormatBuffer(ULONG length)
{

    // do the types have the same buffer size

    if (cbFormat == length) {
        return pbFormat;
    }

    // allocate the new format buffer

    BYTE *pNewFormat = (PBYTE)CoTaskMemAlloc(length);
    if (pNewFormat == NULL) {
        if (length <= cbFormat) return pbFormat; //reuse the old block anyway.
        return NULL;
    }

    // copy any previous format (or part of if new is smaller)
    // delete the old format and replace with the new one

    if (cbFormat != 0) {
        memcpy(pNewFormat,pbFormat,min(length,cbFormat));
        CoTaskMemFree((PVOID)pbFormat);
    }

    cbFormat = length;
    pbFormat = pNewFormat;
    return pNewFormat;
}

// initialise a media type structure

void CMediaType::InitMediaType()
{
    ZeroMemory((PVOID)this, sizeof(*this));
    lSampleSize = 1;
    bFixedSizeSamples = TRUE;
}


// a partially specified media type can be passed to IPin::Connect
// as a constraint on the media type used in the connection.
// the type, subtype or format type can be null.
BOOL
CMediaType::IsPartiallySpecified(void) const
{
    if ((majortype == GUID_NULL) ||
        (formattype == GUID_NULL)) {
            return TRUE;
    } else {
        return FALSE;
    }
}

BOOL
CMediaType::MatchesPartial(const CMediaType* ppartial) const
{
    if ((ppartial->majortype != GUID_NULL) &&
        (majortype != ppartial->majortype)) {
            return FALSE;
    }
    if ((ppartial->subtype != GUID_NULL) &&
        (subtype != ppartial->subtype)) {
            return FALSE;
    }

    if (ppartial->formattype != GUID_NULL) {
        // if the format block is specified then it must match exactly
        if (formattype != ppartial->formattype) {
            return FALSE;
        }
        if (cbFormat != ppartial->cbFormat) {
            return FALSE;
        }
        if ((cbFormat != 0) &&
            (memcmp(pbFormat, ppartial->pbFormat, cbFormat) != 0)) {
                return FALSE;
        }
    }

    return TRUE;
}
// CMEdiaType end
//---------------------------------------------------------------------------
}; //namespace
//---------------------------------------------------------------------------
#ifndef USE_MY_COM_ISSUE_ERROR
void __stdcall _com_issue_error(HRESULT hr) throw(_com_error)
{
	throw _com_error(hr);
}
//---------------------------------------------------------------------------
#endif

