{$MINENUMSIZE 4}

unit UnitConsts;

interface

uses System.Classes, System.SysUtils, Winapi.Windows, Winapi.DirectShow9, Winapi.ActiveX,
  System.SyncObjs, Vcl.Forms,
  WMUtils, LAVFilterCLSID;

resourcestring
  // Log string
  RS_MODULE_START                       = 'DSEncoder dll module start.';
  RS_PARAM_INFO                         = 'Parameter info, params: %s';
  RS_TASK_SETTING                       = 'Task setting information, TaskID: %d, Source file: %s, Destination file: %s';
  RS_TASK_START                         = 'Task start, TaskID: %d, ProcessCount: %d';
  RS_TASK_PAUSE                         = 'Task pause, TaskID: %d';
  RS_TASK_RESTART                       = 'Task restart, TaskID: %d';
  RS_TASK_CANCEL                        = 'Task cancel, TaskID: %d';
  RS_TASK_RETRY                         = 'Task retry process, TaskID: %d, ProcessCount: %d';

  RS_TASK_SIGNAL_TERMINATE              = 'Task thread signal terminate, TaskID: %d';
  RS_TASK_SIGNAL_RESTART                = 'Task thread signal restart, TaskID: %d';
  RS_TASK_SIGNAL_PAUSE                  = 'Task thread signal pause, TaskID: %d';
  RS_TASK_SIGNAL_EVENT                  = 'Task thread signal media event, TaskID: %d';
  RS_TASK_STATUS_PREPROCESS             = 'Task status pre process, TaskID: %d';
  RS_TASK_STATUS_ERROR                  = 'Task status error, TaskID: %d, Errorcode: %d';
  RS_TASK_STATUS_CANCEL                 = 'Task status cancel, TaskID: %d';
  RS_TASK_STATUS_SUCCESS                = 'Task status success, TaskID: %d';

  RS_FILTERGRAPH_EVENT                  = 'Task filter graph media event, TaskID: %d, Event code: %d, Param1: %d, Param2: %d';

  RSE_JOB_START                         = 'Job start, TaskID : %s, File : %s';
  RSE_FILE_NOT_EXIST                    = '%s : File does not exist ''%s''';
  RSE_FILE_NOT_OPEN                     = '%s : File does not open ''%s''';
  RSE_FILE_NOT_CREATE                   = '%s : File does not create ''%s''';
  RSE_DIR_NOT_CREATE                    = '%s : Directory does not create ''%s''';

  RSE_DESCRIPTION                       = '%s';

  RSE_PARAM_INVALID                     = 'Invalid parameters, params: %s';
  RSE_NOT_EXIST_SOURCEFILE              = 'Not exist source file, TaskID: %d, Source file: %s';
  RSE_FILTERGRAPH_EVENT                 = 'No get filter graph event, TaskID: %d';

type
  TDSELogState = (
    DSELog_Normal,
    DSELog_Abnormal
    );

  TDSEErrorCode = (
    DSEError_UnKnown = -9999,
    DSEError_NotExistSrcFile,
    DSEError_NotExistProfile,
    DSEError_NotCreateDir,
    DSEError_NotCreateProfileData,
    DSEError_NotApplyVideoAdvanced,
    DSEError_NotCreateFilter,
    DSEError_NotGetMediaDuration,
    DSEError_NotGetMediaEvent,
    DSEError_NotPreprocessCompleted,
    DSEError_NotMatchAudioVideoStream,
    DSEError_NotHasVideoAndAudioStream,
    DSEError_RenderErrorAbort,
    DSEError_RenderUserAbort,
    DSEError_NoError = 0
    );

  // Task status
  TDSETaskStatus = (
    DSEStatus_Wait = 0,
    DSEStatus_PreProcess,
    DSEStatus_Processing,
    DSEStatus_Pause,
    DSEStatus_Error,
    DSEStatus_Canceled,
    DSEStatus_Success
    );

  // Process status of task
  TDSETaskProcess = record
    StartTime: TDateTime;                     // start time of task
    EndTime: TDateTime;                       // end time of task
    Status: TDSETaskStatus;				            // status of task
    Duration: Int64;
	  Passes: Integer;						              // multi passes
	  Process: Integer;						              // process percent
	  Elasped: Integer;						              // elasped time
    TimeNeeded: Integer;					            // remain time
    Speed: Single;						                // current process speed
    ErrorCode: TDSEErrorCode;				          // error code
  end;
  PDSETaskProcess = ^TDSETaskProcess;

  // Information of task
  TDSETask = record
    TaskID: Integer;
    SrcFileName: array[0..MAX_PATH - 1] of Char;
    DstFileName: array[0..MAX_PATH - 1] of Char;
    ProfileName: array[0..MAX_PATH - 1] of Char;
//	  Duration: Double;
  end;
  PDSETask = ^TDSETask;

  TDSETaskProcessCallback = procedure(ATaskID: Integer; ATaskProcess: TDSETaskProcess); stdcall;
  PDSETaskProcessCallback = ^TDSETaskProcessCallback;

  // DLL functions
  function DSETaskProcessCallback(ACallbackFunc: PDSETaskProcessCallback): Integer; stdcall;
  function DSEAddTask(ATask: PDSETask): Integer; stdcall;

  // Local functions
  function AddLavSplitterSource(const AFilterGraph: IGraphBuilder; const AFileName: String; var AFileSource, ASplitter: IBaseFilter; var AStreamSelect: IAMStreamSelect; ANo: Integer): HResult;

  // Log functions
  function GetLogStr(AState: TDSELogState; PRec: PResStringRec; const Args: array of const): String;
  function WriteAssertLog(const ALogStr: String): Integer;

  procedure AssertProc(const AMessage, AFileName: String; ALineNumber: Integer; AErrorAddr: Pointer);

var
  // Log
  GV_LogCS: TCriticalSection;
  GV_LogPath: String = 'DllLog';
  GV_LogExt: String = 'dll.log';
  GV_LogDebugMode: Boolean = False;

  GV_TaskStatusCallBack: TDSETaskProcessCallback;
  GV_ThreadList: TThreadList;

exports
  DSETaskProcessCallback name 'DSETaskProcessCallback',
  DSEAddTask name 'DSEAddTask';

implementation

uses UnitEncodeThread, UnitEncodeWMVThread;

// DLL functions
function DSETaskProcessCallback(ACallbackFunc: PDSETaskProcessCallback): Integer;
begin
  Result := S_FALSE;

  @GV_TaskStatusCallBack := ACallbackFunc;

  Result := S_OK;
end;

function DSEAddTask(ATask: PDSETask): Integer;
var
  EncodeThread: TEncodeThread;
begin
  Result := S_FALSE;

  if (ATask = nil) then exit;

  EncodeThread := TEncodeWMVThread.Create(ATask^);
  EncodeThread.Start;

  Result := S_OK;
end;

// Local functions
function AddLavSplitterSource(const AFilterGraph: IGraphBuilder; const AFileName: String; var AFileSource, ASplitter: IBaseFilter; var AStreamSelect: IAMStreamSelect; ANo: Integer): HResult;
var
  FileSource: IFileSourceFilter;
  SourceOutPin: IPin;
  SplitterInPin: IPin;
begin
  ASplitter := nil;
  AStreamSelect := nil;

  // LAV Splitter Source를 직접 사용하면 스토리지(NAS) 속도가 늦는 경우 대용량(1시간 이상) 파일 재생 시 스크래치 나는 현상 발생
  // File Async Source -> LAV Splitter로 연결하면 위 중상은 사라지지만 재생 시 약간의 버벅거림이 생김

  // LAV Splitter
  try
    Result := CoCreateInstance(CLSID_FileSourceAsync, nil, CLSCTX_INPROC, IID_IBaseFilter, AFileSource);
    if Failed(Result) then exit;

    Result := AFilterGraph.AddFilter(AFileSource, PWideChar(Format('FileSourceAsync %d', [ANo])));
    if Failed(Result) then exit;

    Result := AFileSource.QueryInterface(IID_IFileSourceFilter, FileSource);
    if Failed(Result) then exit;

    Result := FileSource.Load(StringToOleStr(AFileName), nil);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(AFileSource, PINDIR_OUTPUT, SourceOutPin);
    if Failed(Result) then exit;

    Result := CoCreateInstance(CLSID_LAVSplitter, nil, CLSCTX_INPROC, IID_IBaseFilter, ASplitter);
    if Failed(Result) then exit;

    Result := AFilterGraph.AddFilter(ASplitter, PWideChar(Format('LAVSplitter %d', [ANo])));
    if Failed(Result) then exit;

    Result := FindPinOnFilter(ASplitter, PINDIR_INPUT, SplitterInPin);
    if Failed(Result) then exit;

    Result := AFilterGraph.Connect(SourceOutPin, SplitterInPin);
    if Failed(Result) then exit;


    Result := ASplitter.QueryInterface(IID_IAMStreamSelect, AStreamSelect);
    if Failed(Result) then exit;
  finally
    SourceOutPin  := nil;
    SplitterInPin := nil;

    FileSource := nil;
  end;

{
  // LAV Splitter Source
  try
    Result := CoCreateInstance(CLSID_LAVSplitterSource, nil, CLSCTX_INPROC, IID_IBaseFilter, ASplitter);
    if Failed(Result) then exit;

    Result := AFilterGraph.AddFilter(ASplitter, PWideChar(Format('LAVSplitterSource %d', [ANo])));
    if Failed(Result) then exit;

    Result := ASplitter.QueryInterface(IID_IFileSourceFilter, FileSource);
    if Failed(Result) then exit;

    Result := FileSource.Load(StringToOleStr(AFileName), nil);
    if Failed(Result) then exit;

    Result := ASplitter.QueryInterface(IID_IAMStreamSelect, AStreamSelect);
    if Failed(Result) then exit;
  finally
    FileSource := nil;
  end;
}
end;

function GetLogStr(AState: TDSELogState; PRec: PResStringRec; const Args: array of const): String;
var
  DateStr: String;
begin
  DateStr := FormatDateTime('YYYY-MM-DD tt', Now);
  case AState of
    DSELog_Normal : Result := Format('[%s] %s', [DateStr, Format(LoadResString(PRec), Args)]);
    DSELog_Abnormal : Result := Format('[%s] [Error] %s', [DateStr, Format(LoadResString(PRec), Args)]);
    else Result := Format('[%s] %s', [DateStr, Format(LoadResString(PRec), Args)]);
  end;
end;

function WriteAssertLog(const ALogStr: String): Integer;
var
  DivPos: Integer;
  LogDivStr: String;
  FilePath: String;
  FileName: String;
  DateStr, LogStr: String;

  FS: TFileStream;
  PBuffer: Pointer;
  byteorder_marker: Word;
begin
  GV_LogCS.Enter;
  try
    FilePath := Format('%s%s\%s\', [ExtractFilePath(Application.ExeName),
                                    GV_LogPath,
                                    FormatDateTime('YYYY-MM', System.SysUtils.Date)]);

    DivPos := Pos('[', ALogStr);
    if DivPos > 0 then
    begin
      LogDivStr := Trim(Copy(ALogStr, 1, DivPos - 1));
      LogStr    := Copy(ALogStr, DivPos + 1, Length(ALogStr));
    end;

    if LogDivStr = '' then
    begin
      LogDivStr := GV_LogExt;
      LogStr    := ALogStr;
    end
    else LogDivStr := Format('%s_%s', [LogDivStr, GV_LogExt]);

    FileName := Format('%s%s_%s', [FilePath,
                                   FormatDateTime('YYYY-MM-DD', System.SysUtils.Date),
                                   LogDivStr]);

    // Log directory
    if not DirectoryExists(FilePath) then
      if not ForceDirectories(FilePath) then
      begin
        MessageBeep(MB_ICONERROR);
        MessageBox(Application.Handle, PChar(Format('Cannot create log directory %s', [FilePath])), PChar(Application.Title), MB_OK or MB_ICONERROR);
        exit;
      end;

    try
      if not FileExists(FileName) then
      begin
        FS := TFileStream.Create(FileName, fmCreate or fmShareDenyNone);
        FS.Size := 0;
        FS.Position := 0;

        byteorder_marker := $FEFF;
        FS.Write(byteorder_marker, sizeof(byteorder_marker));
      end
      else FS := TFileStream.Create(FileName, fmOpenWrite or fmShareDenyNone);

      try
        FS.Position := FS.Size;
        FS.Write(PWideChar(LogStr)^, SizeOf(WideChar) * Length(LogStr));
//        FS.Write(PAnsiChar(AnsiString(LogStr))^, Length(AnsiString(LogStr)));
//        FS.Write(PChar(LogStr)^, Length(LogStr));
      finally
        if (FS <> nil) then FreeAndNil(FS);
      end;
    except
      MessageBeep(MB_ICONERROR);
      MessageBox(Application.Handle, PChar(Format('Cannot create or open log file %s', [FileName])), PChar(Application.Title), MB_OK or MB_ICONERROR);
      exit;
    end;
  finally
    GV_LogCS.Leave;
  end;
end;

procedure AssertProc(const AMessage, AFileName: String; ALineNumber: Integer; AErrorAddr: Pointer);
var
  LogFilePath: String;
  LogFileName: String;
  LogStr: String;

  FS: TFileStream;
  PBuffer: Pointer;
begin
  OutputDebugString(PChar(Format('%s(%dLine $%x) %s', [ExtractFileName(AFileName),
                                                       ALineNumber,
                                                       Integer(AErrorAddr),
                                                       AMessage])));

  LogStr := Format('%s %s(%dLine $%x)'#13#10, [AMessage, ExtractFileName(AFileName), ALineNumber, Integer(AErrorAddr)]);

  WriteAssertLog(LogStr);
end;

initialization
  AssertErrorProc := AssertProc;

end.
