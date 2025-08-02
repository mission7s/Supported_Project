//------------------------------------------------------------------------------
// File: AsyncFlt.h
//
// Desc: DirectShow sample code - header file for async filter.
//
// Copyright (c) Microsoft Corporation.  All rights reserved.
//------------------------------------------------------------------------------


//	Original def
// 5e947e0d-6b3f-4a7a-8566-db94dd6a438a
DEFINE_GUID(CLSID_GeminiAsyncSource,
0x5e947e0d, 0x6b3f, 0x4a7a, 0x85, 0x66, 0xdb, 0x94, 0xdd, 0x6a, 0x43, 0x8a);

//	Fake def. as HUK's filter
//	78B72865-0881-4A25-A0C4-A750EA28C297
//DEFINE_GUID(CLSID_GeminiAsyncSource,
//0x78B72865, 0x0881, 0x4A25, 0xA0, 0xC4, 0xA7, 0x50, 0xEA, 0x28, 0xC2, 0x97);

// 78B72865-0881-4A25-A0C4-A750EA28C297
DEFINE_GUID(MEDIASUBTYPE__HKM4,
0x78B72865, 0x0881, 0x4A25, 0xA0, 0xC4, 0xA7, 0x50, 0xEA, 0x28, 0xC2, 0x97);

// 9A248AD2-F102-4C61-8DBA-DBDD4DECF0E4
DEFINE_GUID(FORMAT__HKM4,
0x9A248AD2, 0xF102, 0x4C61, 0x8D, 0xBA, 0xDB, 0xDD, 0x4D, 0xEC, 0xF0, 0xE4);

//#define HUGE_SIZE (LONGLONG)1024*1024*1024*1024*1024
//	4 GB
#define HUGE_SIZE (LONGLONG)4*1024*1024*1024

//  NOTE:  This filter does NOT support AVI format

//
//  Define an internal filter that wraps the base CBaseReader stuff
//

class CGSStream : public CAsyncStream
{
public:
    CGSStream() :
        m_llPosition(0),
        m_llSize(0),
        m_lpszFileName(0),
        m_pFilter(0)
    {
    }
    ~CGSStream()
    {
        if (m_lpszFileName)
        {
            delete [] m_lpszFileName;
        }
    }
    HRESULT SetPointer(LONGLONG llPos)
    {
        LONGLONG llCurSize;

        DbgLog((LOG_TRACE, 10, TEXT("Move pointer to %I64d request"), llPos));
        //	Wait until new data will be ready
        WaitForNewData(llPos, 0);

        llCurSize = (m_bLocked ? m_llLastSize : m_llSize);

        if (!m_hFile || llPos < 0 || llPos > llCurSize) 
        {
            DbgLog((LOG_TRACE, 10, TEXT("Error. SetPointer failed m_hFile=%X\, llCurSize=%I64d, llPos =%I64d"), m_hFile, llCurSize, llPos));
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
            return S_FALSE;
        } else {
            LARGE_INTEGER Pos, NewPos;
            Pos.QuadPart = llPos;
            if (SetFilePointerEx(m_hFile, Pos, &NewPos, FILE_BEGIN))
            {
                DbgLog((LOG_TRACE, 10, TEXT("Pointer set to %I64d"), NewPos.QuadPart));
                m_llPosition = llPos;
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
                return S_OK;
            }
            else
            {
                DbgLog((LOG_TRACE, 10, TEXT("Error. SetFilePointerEx failed")));
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
                return S_FALSE;
            }
        }
    }
        DWORD Alignment()
    {
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
        return 1;
    }

    void Lock()
    {
        m_csLock.Lock();
    }

    void Unlock()
    {
        m_csLock.Unlock();
    }
    HRESULT Read(PBYTE pbBuffer,
                 DWORD dwBytesToRead,
                 BOOL bAlign,
                 LPDWORD pdwBytesRead)
    {
        CAutoLock lck(&m_csLock);
        DWORD dwReadLength;
        DWORD dwBytesRead;
        LONGLONG llCurSize;
        
        DbgLog((LOG_TRACE, 10, TEXT("Stream read request, len=%d"), dwBytesToRead));

        //	Wait until new data will be ready
        WaitForNewData(m_llPosition, dwBytesToRead);

        llCurSize = (m_bLocked ? m_llLastSize : m_llSize);


        if (m_llPosition + dwBytesToRead > llCurSize) {
            dwReadLength = (DWORD)(llCurSize - m_llPosition);
            DbgLog((LOG_TRACE, 10, TEXT("Stream read request length corrected, new len=%d"), dwReadLength));
        } else {
            dwReadLength = dwBytesToRead;
        }

        // Read the data from the file
        if (!ReadFile(m_hFile,
                      (LPVOID) pbBuffer,
                      dwReadLength,
                      &dwBytesRead,
                      NULL) )
        {
            DbgLog((LOG_TRACE, 1, TEXT("Error. Could not read file")));
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
            return ERROR_READ_FAULT;
        }

        m_llPosition += dwBytesRead;
        *pdwBytesRead = dwBytesRead;
        DbgLog((LOG_TRACE, 10, TEXT("Read %d bytes"), dwBytesRead));
        
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
        return S_OK;
    }
    LONGLONG Size(LONGLONG *pSizeAvailable)
    {
        if (!m_hFile)
        {
            *pSizeAvailable = 0;
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
            return 0;
        }
        LARGE_INTEGER uliSize;
        uliSize.QuadPart = 0;
        if (!GetFileSizeEx(m_hFile, &uliSize))
        {
            DbgLog((LOG_TRACE, 1, TEXT("Error. GetFileSizeEx failed")));	
            uliSize.QuadPart = 0;
        }
        m_llSize = (LONGLONG)uliSize.QuadPart;

        
        *pSizeAvailable =  m_llSize;
        m_llLastSize = m_llSize;

        //	check only if was blocked before
        if (m_bLocked)
        {
            //	Is file locked?
            m_bLocked = IsFileLocked();
        }
        if (m_bLocked)
        {
            m_llSize = HUGE_SIZE;
            //HRESULT hr = m_pFilter->NotifyEvent(EC_LENGTH_CHANGED, NULL, NULL);
        }

        DbgLog((LOG_TRACE, 10, TEXT("Size requested. SizeAvailable=%I64d, m_llSize=%I64d"), (*pSizeAvailable), m_llSize ));
        
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
        return m_llSize;
    }

    HANDLE		m_hFile;
    LONGLONG	m_llSize;
    LONGLONG	m_llLastSize;
    LPWSTR		m_lpszFileName;
    bool		m_bLocked;
    CBaseFilter *m_pFilter;
private:
    CCritSec    m_csLock;
    PBYTE       m_pbData;
    LONGLONG    m_llPosition;
public:

    // Check is file being written now by another app
    bool IsFileLocked(void)
    {

        bool RetVal = false;
        HANDLE hFile;
        if (m_lpszFileName == NULL )
        {
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
            return true;
        }
        hFile = CreateFile(m_lpszFileName,
                          GENERIC_READ,
                          FILE_SHARE_READ,
                          NULL,
                          OPEN_EXISTING,
                          0,
                          NULL);
        if (hFile == INVALID_HANDLE_VALUE) 
        {
            RetVal = true;
            DbgLog((LOG_TRACE, 10, TEXT("File locked by another app")));
        }
        else
        {
            CloseHandle(hFile);
            DbgLog((LOG_TRACE, 10, TEXT("File is not locked anymore")));
        }
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
        return RetVal;
    }

    //	Wait until new data will be ready
    void WaitForNewData(LONGLONG llPos, LONGLONG llLen)
    {
        //	Return if graph stopped
        {
            FILTER_STATE State;
            HRESULT hr;
            hr = m_pFilter->GetState(0, &State);
            if ( SUCCEEDED(hr) && State == State_Stopped)
            {
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
                return;
            }
        }

        LONGLONG llCurSize;
        llCurSize = (m_bLocked ? m_llLastSize : m_llSize);		
        //	If start position if beyong current file size - EOF
        if (llPos > llCurSize)
        {
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
            return;
        }
        //	Otherwise - wait for new data or file deblocking
        LONGLONG llT, llA;
        while(llLen < HUGE_SIZE/2 && m_bLocked && (llPos + llLen) > llCurSize)
        {
            DbgLog((LOG_TRACE, 10, TEXT("Waiting for new data up to pos=%I64d"), (llPos + llLen)));
            Sleep(100);
            llT = Size(&llA);
            llCurSize = (m_bLocked ? m_llLastSize : m_llSize);
        }

DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this
    }
};


class CAsyncFilter : public CAsyncReader, public IFileSourceFilter
{
public:
    CAsyncFilter(LPUNKNOWN pUnk, HRESULT *phr) :
        CAsyncReader(NAME("File Reader"), pUnk, &m_Stream, phr),
        m_pFileName(NULL),
        m_pbData(NULL)
    {
        m_Stream.m_hFile = NULL;
        m_Stream.m_pFilter = this;
    }

    ~CAsyncFilter()
    {
        delete [] m_pbData;
        m_pbData	= NULL;
        delete [] m_pFileName;
        m_pFileName = NULL;
        CloseTheFile();
    }

    static CUnknown * WINAPI CreateInstance(LPUNKNOWN, HRESULT *);

    DECLARE_IUNKNOWN

    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void **ppv)
    {
        if (riid == IID_IFileSourceFilter) {
            return GetInterface((IFileSourceFilter *)this, ppv);
        } else {
            return CAsyncReader::NonDelegatingQueryInterface(riid, ppv);
        }
    }

    /*  IFileSourceFilter methods */

    //  Load a (new) file
    STDMETHODIMP Load(LPCOLESTR lpwszFileName, const AM_MEDIA_TYPE *pmt)
    {
        CheckPointer(lpwszFileName, E_POINTER);

        // lstrlenW is one of the few Unicode functions that works on win95
        int cch = lstrlenW(lpwszFileName) + 1;

#ifndef UNICODE
        TCHAR *lpszFileName=0;
        lpszFileName = new char[cch * 2];
        if (!lpszFileName) {
            return E_OUTOFMEMORY;
        }
        WideCharToMultiByte(GetACP(), 0, lpwszFileName, -1,
                lpszFileName, cch, NULL, NULL);
#else
        TCHAR lpszFileName[MAX_PATH]={0};
        lstrcpy(lpszFileName, lpwszFileName);
#endif
        CAutoLock lck(&m_csFilter);

        /*  Check the file type */
        CMediaType cmt;
        if (NULL == pmt) {
            cmt.SetType(&MEDIATYPE_Stream);
            cmt.SetSubtype(&MEDIASUBTYPE_NULL);

            //	Custom types
            /*  Find the extension */
            int len = lstrlen(lpszFileName);
            LPTSTR lpType;
            if(len >= 4 && lpszFileName[len - 4] == TEXT('.'))
            {
                lpType = lpszFileName + len - 3;

                //	AVI
                if(lstrcmpi(lpType, TEXT("avi")) == 0) 
                {
                    cmt.SetSubtype(&MEDIASUBTYPE_Avi);
                }

                ////	HKM4
                //if(lstrcmpi(lpType, TEXT("mp4")) == 0
                //	|| lstrcmpi(lpType, TEXT("264")) == 0) 
                //{
             //       cmt.SetSubtype(&MEDIASUBTYPE__HKM4);
             //       cmt.SetFormatType(&FORMAT__HKM4);
                //}

            }
        } else {
            cmt = *pmt;
        }

        if (!OpenTheFile(lpszFileName)) {
#ifndef UNICODE
            delete [] lpszFileName;
#endif
            return E_FAIL;
        }

        m_pFileName = new WCHAR[cch];

        if (m_pFileName!=NULL)
            CopyMemory(m_pFileName, lpwszFileName, cch*sizeof(WCHAR));

        // this is not a simple assignment... pointers and format
        // block (if any) are intelligently copied
        m_mt = cmt;

        /*  Work out file type */
        cmt.bTemporalCompression = TRUE;	       //???
        cmt.lSampleSize = 1;
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this

        return S_OK;
    }

    // Modeled on IPersistFile::Load
    // Caller needs to CoTaskMemFree or equivalent.

    STDMETHODIMP GetCurFile(LPOLESTR * ppszFileName, AM_MEDIA_TYPE *pmt)
    {
        CheckPointer(ppszFileName, E_POINTER);
        *ppszFileName = NULL;

        if (m_pFileName!=NULL) {
            SIZE_T n = sizeof(WCHAR) * (1 + lstrlenW(m_pFileName));

            *ppszFileName = (LPOLESTR) CoTaskMemAlloc( n );
            if (*ppszFileName!=NULL) {
                  CopyMemory(*ppszFileName, m_pFileName, n);
            }
        }

        if (pmt!=NULL) {
            CopyMediaType(pmt, &m_mt);
        }
DbgLog((LOG_TRACE, 11, TEXT("Trace. Line %d, file \"%S\""), __LINE__, __FILE__));	//	delete this

        return NOERROR;
    }

private:
    BOOL CAsyncFilter::OpenTheFile(LPCTSTR lpszFileName);

    //// start the thread
    //HRESULT StartThread(void);

    //// stop the thread and close the handle
    //HRESULT CloseThread(void);

    //// initial static thread proc calls ThreadProc with DWORD
    //// param as this
    //static DWORD WINAPI InitialThreadProc(LPVOID pv) {
    //    CAsyncFilter * pThis = (CAsyncFilter*) pv;
    //    return pThis->ThreadProc();
    //};

    //DWORD ThreadProc(void);

private:
    LPWSTR		m_pFileName;
    PBYTE		m_pbData;
    CGSStream	m_Stream;
    CAMEvent m_evStop;         // set when thread should exit
    HANDLE m_hThread;
    // Close file
    void CloseTheFile(void);
};
