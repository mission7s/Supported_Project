//------------------------------------------------------------------------------
// Desc: Logger class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
// include Version.lib to project
#include "Logger.h"
#include <strsafe.h>
#include <Mmsystem.h>
#include <locale.h>

//------------------------------------------------------------------------------
CLogger::CLogger(const TCHAR* pFile, bool bCreateFile, TCHAR *pUseLocale)
: m_hFile(NULL)
, m_pLocaleName(NULL)
{
    SetLocaleName(pUseLocale);
    ChangeFile(pFile, bCreateFile);
}
//------------------------------------------------------------------------------
CLogger::~CLogger()
{
    if (m_hFile != NULL)
    {
        CloseHandle(m_hFile);
    }
    if (m_pLocaleName)
    {
        delete[] m_pLocaleName;
    }
}
//------------------------------------------------------------------------------
void CLogger::SetLocaleName(TCHAR *pUseLocale)
{
    if (m_pLocaleName)
    {
        delete[] m_pLocaleName;
        m_pLocaleName = NULL;
    }
    int NewSize = (int)_tcsclen (pUseLocale);
    if (NewSize)
    {
        m_pLocaleName = new TCHAR[NewSize + 1];
        _tcsncpy_s(m_pLocaleName, NewSize, pUseLocale, NewSize);
    }
}
//------------------------------------------------------------------------------
void CLogger::Log(const TCHAR* pFormat, ...)
{
    if (m_hFile != NULL)
    {
        va_list ArgList;
        va_start(ArgList, pFormat);
        SYSTEMTIME st;
        GetLocalTime(&st);
        const int BufSize = 4096;
        TCHAR  ach[BufSize + 1];

        int ReadyCh = 0;

        //	temporarily set locale to system default
        //	we have to do this because _l functions does not behave as I guess
        //	seems like they ignore locale for Unicode->Ansi conversion
        TCHAR *pOldLocale = NULL;
        if (m_pLocaleName)
        {
            pOldLocale = _tsetlocale(LC_ALL, m_pLocaleName);
        }


        int Done = _stprintf_s(ach + ReadyCh, BufSize - ReadyCh, _T("%02d.%02d.%04d %02d:%02d:%02d.%03d\t"),
            st.wDay,
            st.wMonth,
            st.wYear,
            st.wHour,
            st.wMinute,
            st.wSecond,
            st.wMilliseconds);  
        if (Done > 0)
        {
            ReadyCh += Done;	
        }
        Done = _vstprintf_s(ach + ReadyCh, BufSize - ReadyCh, pFormat/*, loc*/, ArgList);  
        if (Done > 0)
        {
            ReadyCh += Done;	
        }
        else
        {
            Done = _stprintf_s(ach + ReadyCh, BufSize - ReadyCh, _T("Format:\"%s\". Error occured. Errno:%d, CurLocale:%s"), pFormat, errno, _tsetlocale(LC_ALL, NULL));  
            if (Done > 0)
            {
                ReadyCh += Done;	
            }
        }
        va_end(ArgList);
        // restore locale
        if (pOldLocale)
        {
            _tsetlocale(LC_ALL, pOldLocale);
        }

        // add time at start and newline at end for file output
        ach[ReadyCh++] = _T('\r');
        ach[ReadyCh++] = _T('\n');
        ach[ReadyCh] = _T('\0');

        DWORD cActual;
        CAutoLockL lock(&m_csLog);
        // maybe edited?
        DWORD Len = SetFilePointer(m_hFile, 0, NULL, FILE_END);
        #ifdef _UNICODE
            if (!Len)
            {	
                //	write BOM
                DWORD cActual;
                WriteFile(m_hFile, "\xFF\xFE", 2, &cActual, NULL);
            }
            WriteFile(m_hFile, ach, ReadyCh * (int)sizeof(WCHAR), &cActual, NULL);
        #else
            int WSize = 0;
            WSize = MultiByteToWideChar(CP_ACP, 0, ach, -1, NULL, 0);
            if (WSize)
            {
                WCHAR *pWBuf = new WCHAR[WSize];
                int Done;
                Done = MultiByteToWideChar(CP_ACP, 0, ach, -1, pWBuf, WSize);
                if (Done)
                {
                    WriteFile(m_hFile, pWBuf, Done * (int)sizeof(WCHAR), &cActual, NULL);
                }
                delete[] pWBuf;
            }
        #endif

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
void CLogger::ChangeFile(const TCHAR* pFile, bool bCreateFile)
{
    
    CAutoLockL lock(&m_csLog);
    DWORD dwCreation = bCreateFile ? OPEN_ALWAYS : OPEN_EXISTING;

    if (m_hFile != NULL)
    {
        CloseHandle(m_hFile);
    }

    m_hFile = CreateFile(pFile, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, dwCreation, 0, NULL);
    if (m_hFile == INVALID_HANDLE_VALUE)
    {
        m_hFile = NULL;
    } 
    else
    {
        DWORD Len = SetFilePointer(m_hFile, 0, NULL, FILE_END);
        if (!Len)
        {	
            //	write BOM
            DWORD cActual;
            WriteFile(m_hFile, "\xFF\xFE", 2, &cActual, NULL);
        }
    }
}
//------------------------------------------------------------------------------
