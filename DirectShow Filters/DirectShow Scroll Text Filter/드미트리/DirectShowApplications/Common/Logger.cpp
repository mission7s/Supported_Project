//---------------------------------------------------------------------------

#pragma hdrstop
#include "Logger.h"
#include <Dialogs.hpp>
#include <ReplaceVCL.h>
//---------------------------------------------------------------------------
#pragma package(smart_init)
//---------------------------------------------------------------------------
WideString __fastcall Indent(WideString Message, WideString IndentString, bool IndentFirstLine)
{
	int pos;
	WideString Source, Result;
	Source = Message;

	Result = "";

	if (IndentFirstLine)
	{
		Result = IndentString;
	}

	while ((pos = Source.Pos("\r\n")) > 0)
	{
		if (pos == Source.Length() - 1)
		{
			break;
		}
		Result = Result + Source.SubString(1, pos + 1) + IndentString;
		Source.Delete(1, pos + 1);
	}

	Result = Result + Source;

	return Result;
}
//---------------------------------------------------------------------------
void __fastcall TCustomLogger::Log(LogMessageLevel Level, WideString Module, WideString Message)
{
	if (Level <= Verbose)
	{
		Write(WideString(FormatDateTime("dd.mm.yyyy hh:mm:ss.zzz", TDateTime().CurrentDateTime()))
			  + "\t" + WideString((int)Level) + "\t" + Module + "\t" \
			  + Indent(Message, AnsiString().StringOfChar('\t', 9), false));
	}
}
//---------------------------------------------------------------------------
__fastcall TCustomLogger::TCustomLogger(LogMessageLevel AVerbose)
{
	Wide 		= false;
	Verbose 	= AVerbose;
}
//---------------------------------------------------------------------------
__fastcall TCustomLogger::~TCustomLogger()
{
}
//---------------------------------------------------------------------------
// File Logger version
__fastcall TFileLogger::TFileLogger(AnsiString FileName, LogMessageLevel AVerbose)
: TCustomLogger(AVerbose)
{
	m_FileName 	= FileName;
}
//---------------------------------------------------------------------------
__fastcall TFileLogger::~TFileLogger()
{
}
//---------------------------------------------------------------------------
void __fastcall TFileLogger::Write(WideString Message)
{
    if (Wide)
    {
        WriteBuffer((BYTE *)Message.c_bstr(), Message.Length() * sizeof(wchar_t));
    }
    else
    {
        AnsiString Str = Message;
        WriteBuffer((BYTE *)Str.c_str(), Str.Length());
    }
}
//---------------------------------------------------------------------------
void __fastcall TFileLogger::WriteBuffer(BYTE *pBuffer, int BufferSize)
{
	TAutoLock ObjectLock(m_pCS);
	bool bCreated = false;
	try
	{
		int h = 0;
		if (!ReplaceVCL::FileExists(m_FileName))
		{
			ForceDirectories(ExtractFileDir(m_FileName));
			h = FileCreate(m_FileName);
			bCreated = true;
		}
		else
		{
			h = FileOpen(m_FileName, fmOpenWrite | fmShareDenyNone);
		}
		if (h == -1)
		{
			return;
		}
		int off = FileSeek(h, 0, 2);
		if (Wide)
		{
			if (bCreated || off == 0)
			{
				FileWrite(h, "\xFF\xFE", 2);
			}
		}
		FileWrite(h, pBuffer, BufferSize);
		FileClose(h);
	}
	catch (...) {}
}
//---------------------------------------------------------------------------
__int64 __fastcall TFileLogger::GetPosition()
{
	TAutoLock ObjectLock(m_pCS);
	try
	{
		int h = 0;
		if (!ReplaceVCL::FileExists(m_FileName))
		{
        	return 0;
		}
		h = FileOpen(m_FileName, fmOpenRead | fmShareDenyNone);
		if (h == -1)
		{
			return 0;
		}
		__int64 Offset = FileSeek(h, 0i64, 2);
        FileClose(h);
        if (Offset == -1L)
        {
         	return 0;
        }
        return Offset;
	}
	catch (...) {}
    return 0;    
}
//---------------------------------------------------------------------------
WideString __fastcall TFileLogger::GetLogged(__int64 FromPos, __int64 ToPos)
{
	TAutoLock ObjectLock(m_pCS);
    WideString WStr;
	try
	{
		int h = 0;
		if (!ReplaceVCL::FileExists(m_FileName))
		{
        	return WStr;
		}
		h = FileOpen(m_FileName, fmOpenRead | fmShareDenyNone);
		if (h == -1)
		{
			return WStr;
		}
		__int64 FileSize = FileSeek(h, 0i64, 2);
		__int64 StartOffset = FileSeek(h, FromPos, 0);
        if (StartOffset == -1L || FileSize == -1L)
        {
	        FileClose(h);
         	return WStr;
        }
        __int64 Size = (ToPos == 0L ? FileSize : ToPos) - StartOffset;
        if (Size <= 0)
        {
	        FileClose(h);
         	return WStr;
        }
        BYTE *pBuf = new BYTE[Size + 2];
        if (FileRead(h, pBuf, Size) >= Size)
        {
        	if (Wide)
            {
         		WStr = WideString((wchar_t *)pBuf, Size / sizeof(wchar_t));
            }
            else
            {
         		WStr = WideString(AnsiString((char *)pBuf, Size / sizeof(char)));
            }
        }
        delete[] pBuf;
        FileClose(h);
	}
	catch (...) {}

   	return WStr;
}
//---------------------------------------------------------------------------
//	Async version
//---------------------------------------------------------------------------
__fastcall TFileLoggerAsync::TFileLoggerAsync(AnsiString FileName, LogMessageLevel AVerbose)
: TFileLogger(FileName, AVerbose)
{
    // create message thread
    m_evStopThread = CreateEvent(NULL, TRUE, FALSE, NULL);
    m_evItemReady = CreateEvent(NULL, TRUE, FALSE, NULL);
	DWORD dwThreadID;
    m_hThread = CreateThread(NULL,
                            0,
                            InitialThreadProc,
                            this,
                            0,
                            &dwThreadID);
}
//---------------------------------------------------------------------------
__fastcall TFileLoggerAsync::~TFileLoggerAsync()
{
    // close thread
    if (m_hThread)
    {
    	SetEvent(m_evStopThread);
        if (WaitForSingleObject(m_hThread, 5 * 1000) == WAIT_TIMEOUT)
        {
        	TerminateThread(m_hThread, 0);
        }
        CloseHandle(m_hThread);
        m_hThread = NULL;
    }
    m_pList->Clear();
    CloseHandle(m_evItemReady);
    CloseHandle(m_evStopThread);
}
//---------------------------------------------------------------------------
void __fastcall TFileLoggerAsync::WriteBuffer(BYTE *pBuffer, int BufferSize)
{
    if (pBuffer == NULL || BufferSize == 0)
    {
     	return;
    }
    // async
    TSaveItem *pItem = new TSaveItem;
    if (pItem == NULL)
    {
     	return;
    }    
    pItem->BufferSize = BufferSize;
    pItem->pBuffer = new BYTE[pItem->BufferSize];
    memcpy(pItem->pBuffer, pBuffer, pItem->BufferSize);

	TAutoLock ObjectLock(m_pListLock);
	m_pList->Add(pItem);
   	SetEvent(m_evItemReady);
}
//---------------------------------------------------------------------------
DWORD WINAPI TFileLoggerAsync::InitialThreadProc(LPVOID pv)
{
    TFileLoggerAsync *pThis = reinterpret_cast<TFileLoggerAsync *>(pv);
    if (pThis)
    {
     	return pThis->ThreadProc();
    }
    return 0;
}
//---------------------------------------------------------------------------
DWORD TFileLoggerAsync::ThreadProc(void)
{
	HANDLE lphObjects[2] = {m_evStopThread, m_evItemReady};
    DWORD cObjects = 2;
    DWORD DelayStartAt = GetTickCount();
   	DWORD WaitInterval = INFINITE;
    const DWORD DelayInterval = 5 * 1000;
    
    while(TRUE)
    {
     	DWORD result = WaitForMultipleObjects(cObjects, lphObjects,
                 FALSE, WaitInterval);

       	// new item ready
        if (result == (WAIT_OBJECT_0 + 1))
        {
        	if (WaitInterval == INFINITE)
            {
             	// start new delay
                DelayStartAt = GetTickCount();
            }
            DWORD ElapsedFromDelayStart = GetTickCount() - DelayStartAt;
            if (ElapsedFromDelayStart < DelayInterval)
            {
            	// too early, wait again but set new correct timeout
                WaitInterval =  DelayInterval - ElapsedFromDelayStart;
                ResetEvent(m_evItemReady);
                continue;
            }
        }
        // reset wait interval for next wait and continue with writing
        WaitInterval = INFINITE;

        // if timeout or signal to exit save current items         
		if (result == WAIT_TIMEOUT || result == WAIT_OBJECT_0 || result == (WAIT_OBJECT_0 + 1))
        {
        	// copy all items from list
            TCommonObjectListPtr<TSaveItem>	pListForSave;
            {
                TAutoLock ObjectLock(m_pListLock);
                while (m_pList->Count > 0)
                {
                    // move items to local list
                    TSaveItem *pItem = m_pList->Extract(m_pList->Items[0]);
                    pListForSave->Add(pItem);
                }
            }
            if (pListForSave->Count > 0)
            {
            	// concat all items
                TSaveItem AllItems;
                // count total size
                for (int i = 0; i < pListForSave->Count; i++)
                {
                	if (pListForSave->Items[i]->pBuffer)
                    {
                		AllItems.BufferSize += pListForSave->Items[i]->BufferSize;
                    }
                }
                if (AllItems.BufferSize)
                {
                    // concat
                    AllItems.pBuffer = new BYTE[AllItems.BufferSize];
                    int Offset = 0;
                    for (int i = 0; i < pListForSave->Count; i++)
                    {
                        if (pListForSave->Items[i]->pBuffer)
                        {
                        	memcpy(AllItems.pBuffer + Offset, pListForSave->Items[i]->pBuffer, pListForSave->Items[i]->BufferSize);
                            Offset += pListForSave->Items[i]->BufferSize;
                        }
                    }
                    // write thru base method
                    TFileLogger::WriteBuffer(AllItems.pBuffer, AllItems.BufferSize);
                }
            }
            if (result == WAIT_OBJECT_0)
            {
            	// exit thread signal
            	break;
            }
            continue;
        }
		// some error, exit
        break;
    }
    return 0;
}
//---------------------------------------------------------------------------
// Memory Logger version
//---------------------------------------------------------------------------
__fastcall TMemLogger::TMemLogger(LogMessageLevel AVerbose)
: TCustomLogger(AVerbose)
{
	pStream = new TMemoryStream;
}
//---------------------------------------------------------------------------
__fastcall TMemLogger::~TMemLogger()
{
	if (pStream)
    {
     	delete pStream;
    }
}
//---------------------------------------------------------------------------
void __fastcall TMemLogger::Write(WideString Message)
{
	TAutoLock ObjectLock(m_pCS);
	try
	{
        if (pStream)
        {
            if (Wide)
            {
         		pStream->WriteBuffer(Message.c_bstr(), Message.Length() * sizeof(wchar_t));
            }
            else
            {
                AnsiString Str = Message;
	         	pStream->WriteBuffer(Str.c_str(), Str.Length());
            }
        }
	}
	catch (...) {}
}
//---------------------------------------------------------------------------
__int64 __fastcall TMemLogger::GetPosition()
{
	TAutoLock ObjectLock(m_pCS);
	try
	{
        if (pStream)
        {
            return pStream->Position;
        }    
	}
	catch (...) {}
	return 0;
}
//---------------------------------------------------------------------------
WideString __fastcall TMemLogger::GetLogged(__int64 FromPos, __int64 ToPos)
{
	TAutoLock ObjectLock(m_pCS);
    WideString WStr;
	try
	{
        if (pStream)
        {
            __int64 Size = (ToPos == 0L ? pStream->Position : ToPos) - FromPos;
            if (Size <= 0)
            {
                return WStr;
            }
            void *pBuf = pStream->Memory;
            if (pBuf)
            {
                if (Wide)
                {
                    WStr = WideString((wchar_t *)pBuf, Size / sizeof(wchar_t));
                }
                else
                {
                    WStr = WideString(AnsiString((char *)pBuf, Size / sizeof(char)));
                }
            }
        }      
	}
	catch (...) {}
    return WStr;
}
//---------------------------------------------------------------------------
AnsiString GetFileVersion(WideString FileName = L"", bool bFull = false)
{
	char *buf;
    int bufSize = 0;
    DWORD fake;
   	AnsiString Str = "";
	WideString wFileName = FileName;
	if (wFileName.IsEmpty())
    {
      	wFileName = Application->ExeName;
    }
    bufSize = GetFileVersionInfoSizeW(wFileName.c_bstr(), &fake);
    if (!bufSize)
    {
    	return "";
    }
	buf = new char[bufSize];
    setmem(buf, bufSize, 0);

    if (GetFileVersionInfoW(wFileName, 0, bufSize, buf))
    {
    	VS_FIXEDFILEINFO *Info;
        UINT			 Size;
        if (VerQueryValue(buf, TEXT("\\"), (void**)&Info, &Size))
        {
        	Str = Str + AnsiString(Info->dwFileVersionMS >> 16);
            Str = Str + ".";
        	Str = Str + AnsiString(Info->dwFileVersionMS & 0xFFFF);
            if (bFull)
            {
	            Str = Str + ".";
                Str = Str + AnsiString(Info->dwFileVersionLS >> 16);
                Str = Str + ".";
                Str = Str + AnsiString(Info->dwFileVersionLS & 0xFFFF);
            }
        }
    }
    delete[] buf;
    return Str;
}
//---------------------------------------------------------------------------
