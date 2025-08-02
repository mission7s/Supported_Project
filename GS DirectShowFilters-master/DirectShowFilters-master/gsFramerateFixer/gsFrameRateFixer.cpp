//------------------------------------------------------------------------------
// File: gsFramerateFixer.cpp
//
// Desc: Framerate Fixer filter
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <initguid.h>    // declares DEFINE_GUID to declare an EXTERN_C const.
#include "gsFramerateFixer_class.h"
#include "CgsFramerateFixerProp.h"

//	Filter name
WCHAR g_wszName[] = L"GeminiSoft Framerate Fixer";

const AMOVIESETUP_MEDIATYPE sudPinTypes =
{
	&MEDIATYPE_Video        // clsMajorType
	, &MEDIASUBTYPE_NULL     // clsMinorType
};

const AMOVIESETUP_PIN psudPins[] =
{ { L"Input"            // strName
	, FALSE               // bRendered
	, FALSE               // bOutput
	, FALSE               // bZero
	, FALSE               // bMany
	, &CLSID_NULL         // clsConnectsToFilter
	, L""                 // strConnectsToPin
	, 1                   // nTypes
	, &sudPinTypes        // lpTypes
	}
	, { L"Output"           // strName
	, FALSE               // bRendered
	, TRUE                // bOutput
	, FALSE               // bZero
	, FALSE               // bMany
	, &CLSID_NULL         // clsConnectsToFilter
	, L""                 // strConnectsToPin
	, 1                   // nTypes
	, &sudPinTypes        // lpTypes
	}
};

const AMOVIESETUP_FILTER sudgsFramerateFixer =
{ 
	&CLSID_gsFramerateFixer            // clsID
	, g_wszName							// strName
	, MERIT_DO_NOT_USE					// dwMerit
	, 2									// nPins
	, psudPins							// lpPin
};


// List of class IDs and creator functions for the class factory. This
// provides the link between the OLE entry point in the DLL and an object
// being created. The class factory will call the static CreateInstance
CFactoryTemplate g_Templates[]=
    {   { g_wszName
        , &CLSID_gsFramerateFixer
        , CgsFramerateFixerFilter::CreateInstance
        , NULL
        , &sudgsFramerateFixer 
	},
// This entry is for the property page.
    { 
        L"GeminiSoft Framerate Fixer Properties",
        &CLSID_gsFramerateFixerProp,
        CCgsFramerateFixerProp::CreateInstance, 
        NULL, NULL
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
	return DllEntryPoint((HINSTANCE)(hModule), dwReason, lpReserved);
}