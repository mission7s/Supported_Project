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
#include "Logger.h"
#include <shlobj.h>

//	Filter name
WCHAR g_wszName[] = L"GeminiSoft Scenes Detector";

//  logging support
TCHAR *GenerateLogFilename(TCHAR *pStr, int Size);
TCHAR szLogFileName[MAX_PATH];
CLogger g_Logger(GenerateLogFilename(szLogFileName, MAX_PATH));
TCHAR *szpFolder = _T("GeminiSoft\\gsScenesDetector");
TCHAR *szpDefLogName = _T("gsScenesDetector.log");
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}


const AMOVIESETUP_MEDIATYPE sudPinTypes =
{
	&MEDIATYPE_Video,		// clsMajorType
	&MEDIATYPE_NULL			// clsMinorType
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
	&CLSID_gsScenesDetectorFilter		// clsID
	, g_wszName							// strName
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
    , &CLSID_gsScenesDetectorFilter
    , CgsScenesDetectorFilter::CreateInstance
    , NULL
    , &sudFilter 
	},
	// This entry is for the property page.
    { 
        L"GeminiSoft Scenes Detector Properties",
        &CLSID_gsScenesDetectorProp,
        CgsScenesDetectorProp::CreateInstance, 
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

//------------------------------------------------------------------------------
TCHAR *GenerateLogFilename(TCHAR *pStr, int Size)
{
	if (!pStr)
	{
		LOG((_T("Error. !pStr, File:%s, line:%d"), _T(__FILE__), (int)__LINE__));
		return NULL;
	}
	TCHAR Path[MAX_PATH];
    if (!SUCCEEDED(SHGetFolderPath(NULL, CSIDL_COMMON_DOCUMENTS | CSIDL_FLAG_CREATE, NULL, SHGFP_TYPE_CURRENT, Path)))
    {
		LOG((_T("Error. SHGetFolderPath, File:%s, line:%d"), _T(__FILE__), (int)__LINE__));
		return NULL;
	}
	std::_tstring FileName (Path);
	FileName += std::_tstring(_T("\\")) + std::_tstring(szpFolder) + std::_tstring(_T("\\")) + std::_tstring(szpDefLogName);

	if ((size_t)Size < FileName.length())
	{
		LOG((_T("Error. (size_t)Size < FileName.length(), File:%s, line:%d"), _T(__FILE__), (int)__LINE__));
		return NULL;
	}
	if (_tcscpy_s(pStr, Size, FileName.c_str()) != 0)
	{
		LOG((_T("Error. _tcscpy_s(pStr, Size, FileName.c_str()) != 0, File:%s, line:%d"), _T(__FILE__), (int)__LINE__));
		return NULL;
	}
		 
	return pStr;
}
//------------------------------------------------------------------------------
