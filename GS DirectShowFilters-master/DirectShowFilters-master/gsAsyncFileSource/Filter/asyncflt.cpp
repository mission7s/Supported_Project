//------------------------------------------------------------------------------
// File: AsyncFlt.cpp
//
// Desc: DirectShow sample code - implementation of CAsyncFilter.
//
// Copyright (c) Microsoft Corporation.  All rights reserved.
//------------------------------------------------------------------------------


#include <streams.h>

#include "asyncio.h"
#include "asyncrdr.h"

#pragma warning(disable:4710)  // 'function' not inlined (optimization)
#include "asyncflt.h"

//
// Setup data for filter registration
//
const AMOVIESETUP_MEDIATYPE sudOpPinTypes =
{ &MEDIATYPE_Stream     // clsMajorType
, &MEDIASUBTYPE_NULL }; // clsMinorType

const AMOVIESETUP_PIN sudOpPin =
{ L"Output"          // strName
, FALSE              // bRendered
, TRUE               // bOutput
, FALSE              // bZero
, FALSE              // bMany
, &CLSID_NULL        // clsConnectsToFilter
, L"Input"           // strConnectsToPin
, 1                  // nTypes
, &sudOpPinTypes };  // lpTypes

const AMOVIESETUP_FILTER sudAsync =
{ &CLSID_GeminiAsyncSource              // clsID
, L"GeminiSoft File Source (Async.)"  // strName
, MERIT_UNLIKELY                  // dwMerit
, 1                               // nPins
, &sudOpPin };                    // lpPin


//
//  Object creation template
//
CFactoryTemplate g_Templates[1] = {
    { L"GeminiSoft File Source (Async.)"
    , &CLSID_GeminiAsyncSource
    , CAsyncFilter::CreateInstance
    , NULL
    , &sudAsync }
};

int g_cTemplates = sizeof(g_Templates) / sizeof(g_Templates[0]);


////////////////////////////////////////////////////////////////////////
//
// Exported entry points for registration and unregistration 
// (in this case they only call through to default implementations).
//
////////////////////////////////////////////////////////////////////////

STDAPI DllRegisterServer()
{
    return AMovieDllRegisterServer2(TRUE);
}

STDAPI DllUnregisterServer()
{
    return AMovieDllRegisterServer2(FALSE);
}

//
// DllEntryPoint
//
extern "C" BOOL WINAPI DllEntryPoint(HINSTANCE, ULONG, LPVOID);

BOOL APIENTRY DllMain(HANDLE hModule, 
                      DWORD  dwReason, 
                      LPVOID lpReserved)
{
	return DllEntryPoint((HINSTANCE)(hModule), dwReason, lpReserved);
}


//* Create a new instance of this class
CUnknown * WINAPI CAsyncFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    ASSERT(phr);

    //  DLLEntry does the right thing with the return code and
    //  the returned value on failure

    return new CAsyncFilter(pUnk, phr);
}


BOOL CAsyncFilter::OpenTheFile(LPCTSTR lpszFileName)
{
	CloseTheFile();
	DbgLog((LOG_TRACE, 10, TEXT("Open file %S\n"), lpszFileName));

    // Open the requested file
    m_Stream.m_hFile = CreateFile(lpszFileName,
                              GENERIC_READ,
                              FILE_SHARE_READ|FILE_SHARE_WRITE,
                              NULL,
                              OPEN_EXISTING,
                              0,
                              NULL);
    if (m_Stream.m_hFile == INVALID_HANDLE_VALUE) 
    {
        DbgLog((LOG_TRACE, 2, TEXT("Could not open %S\n"), lpszFileName));
        return FALSE;
    }
	DbgLog((LOG_TRACE, 10, TEXT("File opened\n")));

    // Determine the file size
	LONGLONG llTotal, llAvail;
	m_Stream.m_llLastSize = 0;
	int len;
	// lstrlenW is one of the few Unicode functions that works on win95
    len = lstrlenW(lpszFileName) + 1;
    m_Stream.m_lpszFileName = new WCHAR[len];
	if (m_Stream.m_lpszFileName != NULL)
	{
        CopyMemory(m_Stream.m_lpszFileName, lpszFileName, len * sizeof(WCHAR));
	}
	//	Init value
	m_Stream.m_bLocked = true;
	llTotal = m_Stream.Size(&llAvail);

//	StartThread();

    return TRUE;
}


// Close file
void CAsyncFilter::CloseTheFile(void)
{
	if (m_Stream.m_hFile)
	{
		// Close the file
		CloseHandle(m_Stream.m_hFile);
		m_Stream.m_hFile = NULL;

		DbgLog((LOG_TRACE, 10, TEXT("File closed\n"))); 

	}
	//CloseThread();
}

//// start the thread
//HRESULT CAsyncFilter::StartThread(void)
//{
//
//	if(m_hThread)
//	{
//		return S_OK;
//	}
//
//	// clear the stop event before starting
//	m_evStop.Reset();
//
//	DWORD dwThreadID;
//	m_hThread = CreateThread(NULL,
//							0,
//							InitialThreadProc,
//							this,
//							0,
//							&dwThreadID);
//	if(!m_hThread)
//	{
//		DWORD dwErr = GetLastError();
//		return HRESULT_FROM_WIN32(dwErr);
//	}
//
//	return S_OK;
//	DbgLog((LOG_TRACE, 2, TEXT("FileCheck thread started\n")));
//}

//// stop the thread and close the handle
//HRESULT CAsyncFilter::CloseThread(void)
//{
//    // signal the thread-exit object
//    m_evStop.Set();
//
//    if(m_hThread)
//    {
//        WaitForSingleObject(m_hThread, INFINITE);
//        CloseHandle(m_hThread);
//        m_hThread = NULL;
//		DbgLog((LOG_TRACE, 2, TEXT("FileCheck thread stopped\n")));
//    }
//
//    return S_OK;
//}
//
//// the thread proc - assumes that DWORD thread param is the
//// this pointer
//DWORD CAsyncFilter::ThreadProc(void)
//{
//    HANDLE ahev[] = {m_evStop};
//	HRESULT hr;
//
//    for(;;)
//    {
//        DWORD dw = WaitForMultipleObjects(1,
//                                          ahev,
//                                          FALSE,
//                                          2000);
//        if(dw == WAIT_OBJECT_0)
//        {
//            // any error or stop event - we should exit
//            return 0;
//        }
//        else
//        {
//			if (dw == WAIT_TIMEOUT)
//			{
//				//	CheckFile state
//				// Determine the file size
//				ULARGE_INTEGER uliSize;
//				uliSize.LowPart = GetFileSize(m_Stream.m_hFile, &uliSize.HighPart);
//
//
//				if ((LONGLONG)uliSize.QuadPart != m_Stream.m_llLastSize)
//				{
//					CAutoLock lck(m_pLock);
//					//	Size was changed
//					m_Stream.m_llLastSize = (LONGLONG)uliSize.QuadPart;
//					hr = NotifyEvent(EC_LENGTH_CHANGED, NULL, NULL); 
//					DbgLog((LOG_TRACE, 2, TEXT("File size changed. HR=0x%08X"), hr));
//
//				}
//
//			}
//        }
//    }
//}