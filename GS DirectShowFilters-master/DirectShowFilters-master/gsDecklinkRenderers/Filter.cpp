//------------------------------------------------------------------------------
// File: filter.cpp
//
// Desc: DirectShow filter
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include "FilterClass.h"
//#include "FilterProps.h"

#include "Logger.h"

//  logging support
CLogger g_Logger(TEXT("c:\\gsDecklinkRenderers.txt"));
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}


//	Filter name
WCHAR g_wszName[] = L"GeminiSoft Decklink Video Renderer";
WCHAR g_wszName2[] = L"GeminiSoft Decklink Audio Renderer";
extern CComQIPtr<IDeckLinkOutput>	g_pDecklinkOutput;

const AMOVIESETUP_MEDIATYPE sudPinTypes =
{
	&MEDIATYPE_Video,		// clsMajorType
	&MEDIASUBTYPE_RGB32     // clsMinorType
};

const AMOVIESETUP_PIN psudPins[] =
{ 
	{ L"Input"            // strName
	, TRUE               // bRendered
	, FALSE               // bOutput
	, FALSE               // bZero
	, FALSE               // bMany
	, &CLSID_NULL         // clsConnectsToFilter
	, L""                 // strConnectsToPin
	, 1                   // nTypes
	, &sudPinTypes        // lpTypes
	}
};

const AMOVIESETUP_FILTER sudFilter =
{ 
	&CLSID_gsDecklinkVideoRenderer		// clsID
	, g_wszName							// strName
	, MERIT_DO_NOT_USE					// dwMerit
	, 1									// nPins
	, psudPins							// lpPin
};

// filter 2

const AMOVIESETUP_MEDIATYPE sudPinTypes2 =
{
	&MEDIATYPE_Audio,		// clsMajorType
	&MEDIASUBTYPE_PCM     // clsMinorType
};

const AMOVIESETUP_PIN psudPins2[] =
{ 
	{ L"Input"            // strName
	, TRUE               // bRendered
	, FALSE               // bOutput
	, FALSE               // bZero
	, FALSE               // bMany
	, &CLSID_NULL         // clsConnectsToFilter
	, L""                 // strConnectsToPin
	, 1                   // nTypes
	, &sudPinTypes2        // lpTypes
	}
};

const AMOVIESETUP_FILTER sudFilter2 =
{ 
	&CLSID_gsDecklinkAudioRenderer		// clsID
	, g_wszName2							// strName
	, MERIT_DO_NOT_USE					// dwMerit
	, 1									// nPins
	, psudPins							// lpPin
};

// List of class IDs and creator functions for the class factory. This
// provides the link between the OLE entry point in the DLL and an object
// being created. The class factory will call the static CreateInstance
CFactoryTemplate g_Templates[]=
{   
	{ g_wszName
    , &CLSID_gsDecklinkVideoRenderer
    , CgsDecklinkVideoRenderer::CreateInstance
    , NULL
    , &sudFilter 
	},
	{ g_wszName2
    , &CLSID_gsDecklinkAudioRenderer
    , CgsDecklinkAudioRenderer::CreateInstance
    , NULL
    , &sudFilter2 
	}
};

int g_cTemplates = sizeof(g_Templates)/sizeof(g_Templates[0]);

////////////////////////////////////////////////////////////////////////
//
// Exported entry points for registration and unregistration 
// (in this case they only call through to default implementations).
//
////////////////////////////////////////////////////////////////////////

//
// DllRegisterServer
//
// Handle registration of this filter
//
STDAPI DllRegisterServer()
{
    return AMovieDllRegisterServer2(TRUE);

} // DllRegisterServer


//
// DllUnregisterServer
//
STDAPI DllUnregisterServer()
{
    return AMovieDllRegisterServer2(FALSE);

} // DllUnregisterServer


//
// DllEntryPoint
//
extern "C" BOOL WINAPI DllEntryPoint(HINSTANCE, ULONG, LPVOID);

//
BOOL APIENTRY DllMain(HANDLE hModule, DWORD  dwReason, LPVOID lpReserved)
{
	if (dwReason == DLL_PROCESS_DETACH)
	{
		SYSTEMTIME st;
		GetLocalTime(&st);
		LOG((TEXT("Exited %04d-%02d-%02d %02d:%02d:%02d ---"),
			st.wYear,
			st.wMonth,
			st.wDay,
			st.wHour,
			st.wMinute,
			st.wSecond));
	}
	if (dwReason == DLL_PROCESS_ATTACH)
	{
		TCHAR Version[MAX_PATH] = TEXT("");
		TCHAR NameBuf[MAX_PATH];
		if (GetModuleFileName((HMODULE)hModule, NameBuf, MAX_PATH) != 0)
		{
			if (g_Logger.GetFileVersion(NameBuf, Version, MAX_PATH))
			{
				LOG((TEXT("File \"%s\", Version: %s"), NameBuf, Version));
			}
		}
	}
	return DllEntryPoint((HINSTANCE)(hModule), dwReason, lpReserved);
}