//------------------------------------------------------------------------------
// File: filter.cpp
//
// Desc: DirectShow filter
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <initguid.h>    // declares DEFINE_GUID to declare an EXTERN_C const.
#include "FilterClass.h"
#include "FilterProps.h"
#include "Logger.h"
#include <shlobj.h>
#include <strsafe.h>

//  logging support
TCHAR szLogName[MAX_PATH]= TEXT("");
TCHAR *CreateLogName(TCHAR *pBuffer, int CharCount)
{
    TCHAR Path[MAX_PATH];
    if (!SUCCEEDED(SHGetFolderPath(NULL, CSIDL_COMMON_DOCUMENTS | CSIDL_FLAG_CREATE, NULL, SHGFP_TYPE_CURRENT, Path)))
    {
        return pBuffer;
    }
    TCHAR FullName[MAX_PATH];
    if (FAILED(StringCbPrintfEx(FullName, MAX_PATH, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s\\Gemiso\\gsVUMeter\\gsVUMeter.log"),
        Path)))
    {
        return pBuffer;
    }
    // save in global variable
    _tcsncpy(pBuffer, FullName, CharCount);

    return pBuffer;
}
CLogger g_Logger(CreateLogName(szLogName, MAX_PATH));
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}

//	Filter name
WCHAR g_wszName[] = L"GeminiSoft VUMeter Decoder";
WCHAR g_wszName2[] = L"GeminiSoft VUMeter Renderer";

const AMOVIESETUP_MEDIATYPE sudPinTypes =
{
    &MEDIATYPE_Audio,     // clsMajorType
    &MEDIASUBTYPE_PCM     // clsMinorType
};
const AMOVIESETUP_MEDIATYPE sudPinTypes2 =
{
    &MEDIATYPE_Stream,     // clsMajorType
    &MEDIATYPE_VUMeter2    // clsMinorType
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
    { L"output"           // strName
    , TRUE               // bRendered
    , TRUE                // bOutput
    , FALSE               // bZero
    , FALSE               // bMany
    , &CLSID_NULL         // clsConnectsToFilter
    , L""                 // strConnectsToPin
    , 1                   // nTypes
    , &sudPinTypes2       // lpTypes
    }
};

const AMOVIESETUP_FILTER sudFilter =
{ 
    &CLSID_gsVUMeterDecoder				// clsID
    , g_wszName							// strName
    , MERIT_DO_NOT_USE					// dwMerit
    , 2									// nPins
    , psudPins							// lpPin
};

const AMOVIESETUP_PIN psudPins2[] =
{ 
    { L"Input"            // strName
    , TRUE                // bRendered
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
    &CLSID_gsVUMeterRender				// clsID
    , g_wszName2						// strName
    , MERIT_UNLIKELY					// dwMerit
    , 1									// nPins
    , psudPins2							// lpPin
};


// List of class IDs and creator functions for the class factory. This
// provides the link between the OLE entry point in the DLL and an object
// being created. The class factory will call the static CreateInstance
CFactoryTemplate g_Templates[]=
{   
    { g_wszName
    , &CLSID_gsVUMeterDecoder
    , CgsVUMeterDecoderFilter::CreateInstance
    , NULL
    , &sudFilter 
    },
    { g_wszName2
    , &CLSID_gsVUMeterRender
    , CgsVUMeterRenderFilter::CreateInstance
    , NULL
    , &sudFilter2 
    },
    // This entry is for the property page.
    { 
        L"GeminiSoft VUMeter Decoder Properties",
        &CLSID_gsVUMeterDecoderProp,
        CgsVUMeterDecoderProp::CreateInstance, 
        NULL, NULL
    },
    // This entry is for the property page.
    { 
        L"GeminiSoft VUMeter Redner Properties",
        &CLSID_gsVUMeterRenderProp,
        CgsVUMeterRenderProp::CreateInstance, 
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