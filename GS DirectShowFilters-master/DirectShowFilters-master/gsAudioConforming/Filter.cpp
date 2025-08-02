//------------------------------------------------------------------------------
// File: filter.cpp
//
// Desc: DirectShow filter
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include "FilterClass.h"
#include "FilterProps.h"

#if _MSC_VER > 1900  // starting from VS 2015
#pragma comment(lib, "legacy_stdio_definitions.lib")
#endif

//	Filter name
WCHAR g_wszName[] = L"GeminiSoft Audio Conforming";
HANDLE g_hModule;

const AMOVIESETUP_MEDIATYPE sudPinTypes =
{
    &MEDIATYPE_Audio,		// clsMajorType
    &MEDIASUBTYPE_PCM		// clsMinorType
};

const AMOVIESETUP_PIN psudPins[] =
{ 
    { L"Input"            // strName
    , FALSE               // bRendered
    , FALSE               // bOutput
    , FALSE               // bZero
    , FALSE               // bMany
    , &CLSID_NULL         // clsConnectsToFilter
    , L""                 // strConnectsToPin
    , 1                   // nTypes
    , &sudPinTypes        // lpTypes
    },
    { L"Output"            // strName
    , FALSE               // bRendered
    , TRUE               // bOutput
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
    &CLSID_gsAudioConformingFilter		// clsID
    , g_wszName							// strName
    , MERIT_DO_NOT_USE					// dwMerit
    , sizeof(psudPins)/sizeof(psudPins[0])// nPins
    , psudPins							// lpPin
};

// List of class IDs and creator functions for the class factory. This
// provides the link between the OLE entry point in the DLL and an object
// being created. The class factory will call the static CreateInstance
CFactoryTemplate g_Templates[]=
{   
    { g_wszName
    , &CLSID_gsAudioConformingFilter
    , CgsAudioConformingFilter::CreateInstance
    , NULL
    , &sudFilter 
    },
    // This entry is for the property page.
    { 
        L"GeminiSoft Audio Conforming Properties",
        &CLSID_gsAudioConformingProp,
        CgsAudioConformingProp::CreateInstance, 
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
/*void ResetFlagOnce(void)
{
      _asm
      {
      //////////////////////////////////////////////////////////////
      //
      // IsDebuggerPresent Resetter
      //
      //////////////////////////////////////////////////////////////
         mov eax, dword ptr fs:[0x18]      // Obtain _TEB Pointer
         mov eax, dword ptr ds:[eax+0x30]   // Obtain _PEB Pointer
         mov byte ptr ds:[eax+0x2], 0x0      // Overwrite BeingDebugged Flag
      }
}*/

BOOL APIENTRY DllMain(HANDLE hModule, DWORD  dwReason, LPVOID lpReserved)
{
    if (dwReason == DLL_PROCESS_ATTACH)
    {
        ippStaticInit();
        g_hModule = hModule;
    }
    return DllEntryPoint((HINSTANCE)(hModule), dwReason, lpReserved);
}
