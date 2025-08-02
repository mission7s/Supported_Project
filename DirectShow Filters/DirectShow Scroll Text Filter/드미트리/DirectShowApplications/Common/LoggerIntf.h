//---------------------------------------------------------------------------
#ifndef LoggerIntfH
#define LoggerIntfH
//---------------------------------------------------------------------------
enum LogMessageLevel {lmlGlobal = 0, lmlError = 2, lmlWarning = 4, lmlTrace = 6, lmlDebug = 8};
// for backward compatibility
#define TAbstractLogger TLoggerIntf
class TLoggerIntf
{
public:
	virtual void __fastcall Log(LogMessageLevel Level, WideString Module, WideString Message) = 0;
    virtual bool __fastcall Acceptable(LogMessageLevel Level) = 0;
};
//---------------------------------------------------------------------------
class TLoggerIntf2 : public TLoggerIntf
{
public:
    virtual __int64 __fastcall    	GetPosition() = 0;
    virtual WideString __fastcall  	GetLogged(__int64 FromPos, __int64 ToPos = 0) = 0;
};
//---------------------------------------------------------------------------
AnsiString GetFileVersion(WideString FileName, bool bFull);
//---------------------------------------------------------------------------
#endif
 