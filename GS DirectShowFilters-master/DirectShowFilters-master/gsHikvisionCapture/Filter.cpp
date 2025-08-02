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

//	Filter name
WCHAR g_wszName[] = L"GeminiSoft Hikvision Card Capture";

const AMOVIESETUP_MEDIATYPE sudPinTypes =
{
	&MEDIATYPE_Stream,					// clsMajorType
	&MEDIASUBTYPE_MPEG2_TRANSPORT		// clsMinorType
};

const AMOVIESETUP_PIN psudPins[] =
{	
	{ L"Output"         // strName
	, FALSE             // bRendered
	, TRUE              // bOutput
	, FALSE             // bZero
	, FALSE             // bMany
	, &CLSID_NULL       // clsConnectsToFilter
	, L""               // strConnectsToPin
	, 1                 // nTypes
	, &sudPinTypes		// lpTypes
	}
};

const AMOVIESETUP_FILTER sudFilter =
{ 
	&CLSID_gsHikvisionCapture			// clsID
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
    , &CLSID_gsHikvisionCapture
    , CgsHikvisionCapture::CreateInstance
    , NULL
    , &sudFilter 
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
REGFILTER2 rf2FilterReg = {
    1,						// Version 1 (no pin mediums or pin category).
	sudFilter.dwMerit,		// Merit.
	sudFilter.nPins,        // Number of pins.
    psudPins				// Pointer to pin information.
};

STDAPI DllRegisterServer()
{
    //return AMovieDllRegisterServer2(TRUE);
	HRESULT hr;
    IFilterMapper2 *pFM2 = NULL;

    hr = AMovieDllRegisterServer2(TRUE);
    if (FAILED(hr))
        return hr;

    hr = CoCreateInstance(CLSID_FilterMapper2, NULL, CLSCTX_INPROC_SERVER,
            IID_IFilterMapper2, (void **)&pFM2);

    if (FAILED(hr))
        return hr;

	// unregister registration in "DirectSHow Filters" category
	hr = AMovieSetupRegisterFilter2(g_Templates->m_pAMovieSetup_Filter, pFM2, FALSE);

	//	register filter under Capture category
    hr = pFM2->RegisterFilter(
		CLSID_gsHikvisionCapture,        // Filter CLSID. 
        g_wszName,                       // Filter name.
        NULL,                            // Device moniker. 
        &CLSID_VideoInputDeviceCategory, // Video compressor category.
        g_wszName,                       // Instance data.
        &rf2FilterReg                    // Pointer to filter information.
    );
    pFM2->Release();

	//	register type library
	ITypeLib* pTypeLib = 0;
	hr = LoadTypeLibEx(L"D:\\Jay\\DirectShowFilters\\Filters\\gsHikvisionCapture\\Debug\\gsHikvisionCapture.dll", REGKIND_REGISTER, &pTypeLib);
	if (SUCCEEDED(hr) && pTypeLib)
	{
		pTypeLib->Release();
	}

    return hr;


} // DllRegisterServer


//
// DllUnregisterServer
//
STDAPI DllUnregisterServer()
{
//    return AMovieDllRegisterServer2(FALSE);
    HRESULT hr;
    IFilterMapper2 *pFM2 = NULL;

    hr = AMovieDllRegisterServer2(FALSE);
    if (FAILED(hr))
        return hr;
 
    hr = CoCreateInstance(CLSID_FilterMapper2, NULL, CLSCTX_INPROC_SERVER,
            IID_IFilterMapper2, (void **)&pFM2);
    if (FAILED(hr))
        return hr;

    hr = pFM2->UnregisterFilter(&CLSID_VideoInputDeviceCategory, 
            g_wszName, CLSID_gsHikvisionCapture);

	if (hr == 0x80070002)
	{
		//	already unregistered
		hr = S_OK;
	}
    pFM2->Release();

	//	Unregister type library
	hr = UnRegisterTypeLib(LIBID_gsHikvisionCapture, 1, 0, LANG_NEUTRAL, SYS_WIN32);
	if (hr == 0x8002801C)
	{
		//	already unregistered
		hr = S_OK;
	}
    return hr;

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
