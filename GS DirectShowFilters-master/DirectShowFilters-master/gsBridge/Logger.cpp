//------------------------------------------------------------------------------
// Desc: Logger class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
// include Version.lib to project
#include "Logger.h"
#pragma warning(push)
#pragma warning(disable:4996)
#include <strsafe.h>
#pragma warning(pop)
//------------------------------------------------------------------------------

CLogger::CLogger(const TCHAR* pFile)
: m_hFile(NULL)
{
    // to turn this on, create the file *pFile

    if (GetFileAttributes(pFile) != INVALID_FILE_ATTRIBUTES)
    {
        m_hFile = CreateFile(pFile, GENERIC_WRITE, FILE_SHARE_READ, NULL, OPEN_ALWAYS, 0, NULL);
        if (m_hFile == INVALID_HANDLE_VALUE)
        {
            m_hFile = NULL;
        } else
        {
            DWORD Len = SetFilePointer(m_hFile, 0, NULL, FILE_END);
			if (!Len)
			{	
				//	write BOM
				DWORD cActual;
				WriteFile(m_hFile, "\xFF\xFE", 2, &cActual, NULL);
			}
        }
        Log(TEXT("Started ---------------"));
    }
}
//------------------------------------------------------------------------------
CLogger::~CLogger()
{
    if (m_hFile != NULL)
    {
        CloseHandle(m_hFile);
    }
}
//------------------------------------------------------------------------------
void CLogger::Log(const TCHAR* pFormat, ...)
{
    if (m_hFile != NULL)
    {
        va_list va;
        va_start(va, pFormat);
		const int BufSize = 4096;
        TCHAR  ach[BufSize];
		TCHAR *ptr = ach;
		TCHAR *ptr2 = ach;
		size_t Remaining = 0;
		SYSTEMTIME st;
		GetLocalTime(&st);
		StringCbPrintfEx (ach, 4096, &ptr, &Remaining, STRSAFE_NULL_ON_FAILURE, TEXT("%04d-%02d-%02d %02d:%02d:%02d.%03d\t"),
				st.wYear,
				st.wMonth,
				st.wDay,
				st.wHour,
				st.wMinute,
				st.wSecond,
				st.wMilliseconds);
        StringCbVPrintfEx(ptr, Remaining, &ptr2, &Remaining, STRSAFE_NULL_ON_FAILURE, pFormat, va);
        va_end(va);

        // debug output without newline and without time (added by existing debug code)
		#ifdef UNICODE
        DbgLog((LOG_TRACE, 0, "%ls", ptr));
		#else
        DbgLog((LOG_TRACE, 0, "%hs", ptr));
		#endif

        // add time at start and newline at end for file output
        *ptr2++ = '\r';
        *ptr2++ = '\n';

        CAutoLock lock(&m_csLog);
        DWORD cActual;
        WriteFile(m_hFile, ach, (ptr2 - ach) * sizeof(TCHAR), &cActual, NULL);
    }
}
//------------------------------------------------------------------------------
bool CLogger::IsActive()
{
	return m_hFile != NULL;
}
//------------------------------------------------------------------------------
bool CLogger::GetFileVersion(TCHAR *pFileName, TCHAR *pVersion, int VersionBufSize)
{
	if (!pVersion)
	{
		return false;
	}
	DWORD Fake;
	bool RetCode = false;
    int BufSize = GetFileVersionInfoSize(pFileName, &Fake);
    if (!BufSize)
    {
    	return false;
    }
	BYTE *pBuffer = new BYTE[BufSize];
	ZeroMemory(pBuffer, BufSize);
	if (GetFileVersionInfo(pFileName, 0, BufSize, pBuffer))
	{
    	VS_FIXEDFILEINFO *pInfo;
        UINT			 Size;
        if (VerQueryValue(pBuffer, TEXT("\\"), (void **)&pInfo, &Size))
        {
			StringCbPrintf(pVersion, VersionBufSize, TEXT("%d.%d.%d.%d"), pInfo->dwFileVersionMS >> 16,
							pInfo->dwFileVersionMS & 0xFFFF, pInfo->dwFileVersionLS >> 16,
							pInfo->dwFileVersionLS & 0xFFFF);
			RetCode = true;
		}

	}
	delete[] pBuffer;
	return RetCode;
}
//------------------------------------------------------------------------------
