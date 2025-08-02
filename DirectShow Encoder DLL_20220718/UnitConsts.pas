{$MINENUMSIZE 4}

unit UnitConsts;

interface

uses System.Classes, System.SysUtils, Winapi.Windows, Winapi.DirectShow9, Winapi.ActiveX,
  WMUtils, LAVFilterCLSID;

type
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
    DSEError_NoError = 0);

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

var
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

end.
