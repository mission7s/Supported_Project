//---------------------------------------------------------------------------
#ifndef LoggerH
#define LoggerH
#include <system.hpp>
#include "TAutoLock.h"
#include "LoggerIntf.h"
#include <DavisList.h>
//---------------------------------------------------------------------------
class TCustomLogger: public TLoggerIntf2
{
public:
	LogMessageLevel 	Verbose;
	bool 				Wide;
	void __fastcall 				Log(LogMessageLevel Level, WideString Module, WideString Message);
    bool __fastcall 				Acceptable(LogMessageLevel Level) { return (int)Level <= (int)Verbose; }
    
	__fastcall TCustomLogger(LogMessageLevel AVerbose = lmlDebug);
	__fastcall ~TCustomLogger();
protected:
	TSmartPtrEx<TCriticalSection> m_pCS;
	virtual void __fastcall Write(WideString Message) = 0;
};
//---------------------------------------------------------------------------
//---------------------------------------------------------------------------
class TFileLogger: public TCustomLogger
{
public:
	__fastcall TFileLogger(AnsiString FileName, LogMessageLevel AVerbose = lmlDebug);
	__fastcall ~TFileLogger();
    virtual __int64 __fastcall    	GetPosition();
    virtual WideString __fastcall  	GetLogged(__int64 FromPos, __int64 ToPos = 0);

protected:
	AnsiString m_FileName;
	virtual void __fastcall Write(WideString Message);
	virtual void __fastcall WriteBuffer(BYTE *pBuffer, int BufferSize);
};
//---------------------------------------------------------------------------
//---------------------------------------------------------------------------
class TSaveItem
{
public:
	BYTE 	*pBuffer;
    int		BufferSize;
    TSaveItem()
    {
     	pBuffer = NULL;
        BufferSize = 0;
    }
    ~TSaveItem()
    {
     	if (pBuffer)
        {
         	delete[] pBuffer;
        }
    }
};
//---------------------------------------------------------------------------
class TFileLoggerAsync: public TFileLogger
{
public:
	__fastcall TFileLoggerAsync(AnsiString FileName, LogMessageLevel AVerbose = lmlDebug);
	__fastcall ~TFileLoggerAsync();    

protected:
    TCommonObjectListPtr<TSaveItem>	m_pList;
	TSmartPtrEx<TCriticalSection> 	m_pListLock;
    HANDLE	 	m_hThread;
	HANDLE 		m_evStopThread;
	HANDLE 		m_evItemReady;

	virtual void __fastcall WriteBuffer(BYTE *pBuffer, int BufferSize);    
	static DWORD WINAPI 	InitialThreadProc(LPVOID pv);
    DWORD 					ThreadProc(void);    
};
//---------------------------------------------------------------------------
//---------------------------------------------------------------------------
class TMemLogger: public TCustomLogger
{
public:
	__fastcall TMemLogger(LogMessageLevel AVerbose = lmlDebug);
	__fastcall ~TMemLogger();
    virtual __int64 __fastcall    	GetPosition();
    virtual WideString __fastcall  	GetLogged(__int64 FromPos, __int64 ToPos = 0);

protected:
	TMemoryStream *pStream;
	virtual void __fastcall Write(WideString Message);
};
//---------------------------------------------------------------------------
//WideString __fastcall Indent(WideString Message, WideString IndentString, bool IndentFirstLine)
//---------------------------------------------------------------------------
#endif
