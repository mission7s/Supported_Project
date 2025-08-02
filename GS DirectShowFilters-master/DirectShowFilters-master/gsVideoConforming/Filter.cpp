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
#include <strsafe.h>

//	Filter name
WCHAR g_wszName[] = L"GeminiSoft Video Conforming";
TCHAR g_szIniFileName[MAX_PATH] = _T("");
HANDLE g_hModule;
int	g_MaxWorkersCount = 8;
bool g_bSaveParams = false;
bool g_bLoadParams = false;

//  logging support
std::wstring CreateLogName();
CLogger g_Logger(CreateLogName().c_str());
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
    &CLSID_gsVideoConformingFilter		// clsID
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
    , &CLSID_gsVideoConformingFilter
    , CgsVideoConformingFilter::CreateInstance
    , NULL
    , &sudFilter 
    },
    // This entry is for the property page.
    { 
        L"GeminiSoft Video Conforming Properties",
        &CLSID_gsVideoConformingProp,
        CgsVideoConformingProp::CreateInstance, 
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
//------------------------------------------------------------------------------
void LoadIniFile()
{
    TCHAR Path[MAX_PATH];
    if (!SUCCEEDED(SHGetFolderPath(NULL, CSIDL_COMMON_DOCUMENTS | CSIDL_FLAG_CREATE, NULL, SHGFP_TYPE_CURRENT, Path)))
    {
        return;
    }
    TCHAR FullName[MAX_PATH];
    if (FAILED(StringCbPrintfEx(FullName, MAX_PATH, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s\\Gemiso\\gsVideoConforming\\gsVideoConforming.ini"),
        Path)))
    {
        return;
    }
    // save in global variable
    _tcsncpy(g_szIniFileName, FullName, MAX_PATH);

    g_MaxWorkersCount = GetPrivateProfileInt(TEXT("General"), TEXT("MaxWorkersCount"), g_MaxWorkersCount, FullName);
    if (g_MaxWorkersCount < 1)
    {
        g_MaxWorkersCount = 1;
    }
    int ret = GetPrivateProfileString(TEXT("General"), TEXT("LogFile"), _T(""), Path,MAX_PATH, FullName);
    if (ret)
    {
        g_Logger.ChangeFile(Path, true);	
    }
    g_bSaveParams = GetPrivateProfileInt(TEXT("General"), TEXT("SaveParams"), g_bSaveParams ? 1 : 0, FullName) != 0;
    g_bLoadParams = GetPrivateProfileInt(TEXT("General"), TEXT("LoadParams"), g_bLoadParams ? 1 : 0, FullName) != 0;
}
//------------------------------------------------------------------------------
std::wstring CreateLogName()
{
    std::wstring FallBack = L"c:\\gsVideoConforming.log";
    wchar_t Path[MAX_PATH];
    if (!SUCCEEDED(SHGetFolderPath(NULL, CSIDL_COMMON_DOCUMENTS | CSIDL_FLAG_CREATE, NULL, SHGFP_TYPE_CURRENT, Path)))
    {
        return FallBack;
    }
    FallBack = Path;
    FallBack += L"\\Gemiso\\gsVideoConforming\\gsVideoConforming.log";
    return FallBack;
}
//------------------------------------------------------------------------------

BOOL APIENTRY DllMain(HANDLE hModule, DWORD  dwReason, LPVOID lpReserved)
{
    if (dwReason == DLL_PROCESS_ATTACH)
    {
        ippStaticInit();
        g_hModule = hModule;
        LoadIniFile();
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
    }
    return DllEntryPoint((HINSTANCE)(hModule), dwReason, lpReserved);
}
//------------------------------------------------------------------------------
