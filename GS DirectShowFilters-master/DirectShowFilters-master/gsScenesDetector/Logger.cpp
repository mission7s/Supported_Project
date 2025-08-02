//------------------------------------------------------------------------------
// Desc: Logger class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
// include Version.lib to project
#include "Logger.h"
#include <TCHAR.H>
#include <string.h>
#pragma warning(push)
#pragma warning(disable:4996)
#include <strsafe.h>
#include <locale.h>
//------------------------------------------------------------------------------

CLogger::CLogger(const TCHAR* pFile)
: m_pFilename(NULL)
, m_bFileCheckedAndAbsent(false)
{
    // to turn this on, create the file *pFile
    int StrLen = _tcslen(pFile);
    if (!pFile || StrLen <= 0)
    {
        return; //turned off
    }
    // copy file name
    m_pFilename = new TCHAR[StrLen + 1];
    _tcsncpy(m_pFilename, pFile, StrLen + 1);  

    m_msBase = timeGetTime();

    SYSTEMTIME st;
    GetLocalTime(&st);
    Log(TEXT("Started %04d-%02d-%02d %02d:%02d:%02d"),
        st.wYear,
        st.wMonth,
        st.wDay,
        st.wHour,
        st.wMinute,
        st.wSecond);
    
}
//------------------------------------------------------------------------------
CLogger::~CLogger()
{
    if (m_pFilename != NULL)
    {
        delete[] m_pFilename;
        m_pFilename = 0;
    }
}
//------------------------------------------------------------------------------
void CLogger::Log(const TCHAR* pFormat, ...)
{
    if (m_pFilename != NULL)
    {
        //	temporarily set locale to system default
        //	we have to do this because _l functions does not behave as I guess
        //	seems like they ignore locale for Unicode->Ansi conversion
        TCHAR *pOldLocale = NULL;
        pOldLocale = _tsetlocale(LC_ALL, _T(""));

        va_list va;
        va_start(va, pFormat);
        const int BufSize = 4096;
        TCHAR  ach[BufSize];
        TCHAR *ptr = ach;
        TCHAR *ptr2 = ach;
        size_t Remaining = 0;
        // add time at start
        StringCchPrintfEx(ach, BufSize, &ptr, &Remaining, STRSAFE_NULL_ON_FAILURE, TEXT("%d:\t"), timeGetTime() - m_msBase);
        StringCchVPrintfEx(ptr, Remaining, &ptr2, &Remaining, STRSAFE_NULL_ON_FAILURE, pFormat, va);
        StringCchPrintfEx(ptr2, Remaining, &ptr2, &Remaining, STRSAFE_NULL_ON_FAILURE,  TEXT("\r\n"));
        va_end(va);

        // restore locale
        if (pOldLocale)
        {
            _tsetlocale(LC_ALL, pOldLocale);
        }

        // debug output without newline and without time (added by existing debug code)
        DbgLog((LOG_TRACE, 0, "%s", ptr));

        Write(ach);
    }
}
//------------------------------------------------------------------------------
bool CLogger::IsActive()
{
    return m_pFilename != NULL && !m_bFileCheckedAndAbsent;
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
void __fastcall CLogger::Write(TCHAR *pMessage)
{
    CAutoLock lock(&m_csLog);
    try
    {
        if (GetFileAttributes(m_pFilename) != INVALID_FILE_ATTRIBUTES) //only if file exists
        {
            HANDLE hFile = CreateFile(m_pFilename, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_ALWAYS, 0, NULL);
            if (hFile != INVALID_HANDLE_VALUE)
            {
                DWORD Len = SetFilePointer(hFile, 0, NULL, FILE_END);
                if (!Len && sizeof(TCHAR) > 1)
                {	
                    //	write BOM
                    DWORD cActual;
                    WriteFile(hFile, "\xFF\xFE", 2, &cActual, NULL);
                }
            }

            DWORD cActual;
            int StrLen = _tcslen(pMessage);
            WriteFile(hFile, pMessage, StrLen * sizeof(TCHAR), &cActual, NULL);
            CloseHandle(hFile);
        }
        else
        {
            m_bFileCheckedAndAbsent = true;
        }
    }
    catch (...) {}

}
//------------------------------------------------------------------------------
#pragma warning(pop)
