unit UnitEncodeThread;

interface

uses
  System.Classes, System.SysUtils, Winapi.Windows, Winapi.ActiveX,
  Winapi.DirectShow9, Winapi.MMSystem, UnitConsts, UnitProfileConsts,
  WMTools, WMUtils;

type
  TProcessThread = class;

  TEncodeThread = class(TThread)
  private
    { Private declarations }
  protected
    FTask: TDSETask;
    FTaskProcess: TDSETaskProcess;

    FSrcFileName: String;
    FDstFileName: String;
    FProfileName: String;

    FProfile: PProfile;

    FSrcVideoStreamCount: Cardinal;
    FSrcAudioStreamCount: Cardinal;

    FFilterGraph: TWMFilterGraph;
    FMediaSeeking: IMediaSeeking;
    FMediaEvent: IMediaEvent;

    FMultiPassCount: Cardinal;

    FTerminateEvent: THandle;

    FProcessThread: TProcessThread;

    procedure SetTaskStatus(AStatus: TDSETaskStatus; AErrorCode: TDSEErrorCode); virtual;

    procedure DoEncode; virtual;

    procedure Execute; override;
  public
    constructor Create(ATask: TDSETask); virtual;
    destructor Destroy; override;

    procedure TaskCancel; virtual;

    property Task: TDSETask read FTask;
  end;

  TProcessThread = class(TThread)
  private
    FEncodeThread: TEncodeThread;
    FElapsedSecond: Integer;

    procedure DoProcess;
  protected
    procedure Execute; override;
  public
    constructor Create(AEncodeThread: TEncodeThread);
    destructor Destroy; override;
  end;

implementation

{ TEncodeThread }

constructor TEncodeThread.Create(ATask: TDSETask);
var
  DstPath: String;
begin
  GV_ThreadList.Add(Self);

  Move(ATask, FTask, SizeOf(TDSETask));
  SetTaskStatus(DSEStatus_Wait, DSEError_NoError);

  FSrcFileName := StringReplace(String(FTask.SrcFileName), '/', '\', [rfReplaceAll]);
  FDstFileName := StringReplace(String(FTask.DstFileName), '/', '\', [rfReplaceAll]);
  FProfileName := StringReplace(String(FTask.ProfileName), '/', '\', [rfReplaceAll]);

  FSrcVideoStreamCount := 0;
  FSrcAudioStreamCount := 0;

  FreeOnTerminate := False;

  inherited Create(True);

  if (not FileExists(FSrcFileName)) then
  begin
    SetTaskStatus(DSEStatus_Error, DSEError_NotExistSrcFile);
    exit;
  end;

  DstPath := ExtractFilePath(FDstFileName);
  if (not DirectoryExists(DstPath)) then
  begin
    if (not ForceDirectories(DstPath)) then
    begin
      SetTaskStatus(DSEStatus_Error, DSEError_NotCreateDir);
      exit;
    end;
  end;

  if (not FileExists(FProfileName)) then
  begin
    SetTaskStatus(DSEStatus_Error, DSEError_NotExistProfile);
    exit;
  end;

  FProfile := New(PProfile);

  if (Failed(LoadFromProfile(FProfileName, FProfile))) then
  begin
    SetTaskStatus(DSEStatus_Error, DSEError_NotCreateProfileData);
    exit;
  end;

  FFilterGraph           := TWMFilterGraph.Create(nil);
  FFilterGraph.Mode      := fgmCapture;
  FFilterGraph.GraphEdit := True;

  FMultiPassCount := 1;

  FTerminateEvent := CreateEvent(nil, True, False, nil);

  SetTaskStatus(DSEStatus_PreProcess, DSEError_NoError);
end;

destructor TEncodeThread.Destroy;
begin
  CloseHandle(FTerminateEvent);

  if (FFilterGraph <> nil) then
  begin
    FFilterGraph.Stop;
    FFilterGraph.ClearGraph;
    FFilterGraph.Active := False;
    FreeAndNil(FFilterGraph);
  end;

  if (FProfile <> nil) then Dispose(FProfile);

  inherited Destroy;

  GV_ThreadList.Remove(Self);
end;

procedure TEncodeThread.SetTaskStatus(AStatus: TDSETaskStatus; AErrorCode: TDSEErrorCode);
begin
  with FTask do
  begin
    case AStatus of
      DSEStatus_Wait: FTaskProcess.StartTime := Now;
      DSEStatus_Success,
      DSEStatus_Error,
      DSEStatus_Canceled: FTaskProcess.EndTime := Now;
    end;

    FTaskProcess.Status    := AStatus;
    FTaskProcess.ErrorCode := AErrorCode;

    if (Assigned(GV_TaskStatusCallBack)) then
      GV_TaskStatusCallBack(TaskID, FTaskProcess);
  end;
end;

procedure TEncodeThread.TaskCancel;
begin
  Terminate;

  SetEvent(FTerminateEvent);

  SetTaskStatus(DSEStatus_Error, DSEError_NoError);
end;

procedure TEncodeThread.DoEncode;
begin

end;

procedure TEncodeThread.Execute;
begin
  DoEncode;
end;

// TProcessThread
constructor TProcessThread.Create(AEncodeThread: TEncodeThread);
begin
  FEncodeThread := AEncodeThread;

  FElapsedSecond := 0;

  FreeOnTerminate := False;

  inherited Create(True);
end;

destructor TProcessThread.Destroy;
begin
  inherited Destroy;
end;

procedure TProcessThread.Execute;
begin
  { Place thread code here }
  while not Terminated do
  begin
    DoProcess;
    Sleep(1000);
  end;
end;

procedure TProcessThread.DoProcess;
var
  HR: HRESULT;
  Dur, Cur: Int64;
  SumDur, SumCur: Int64;
begin
  if (FEncodeThread = nil) then exit;

  try
    with FEncodeThread do
    begin
      if (Assigned(FMediaSeeking)) and (Assigned(@GV_TaskStatusCallBack)) then
      begin
        HR := FMediaSeeking.GetDuration(Dur);
        if (Failed(HR)) then exit;

        HR := FMediaSeeking.GetCurrentPosition(Cur);
        if (Failed(HR)) then exit;

        SumDur := (Dur * FMultiPassCount);
        SumCur := (Dur * (FTaskProcess.Passes - 1)) + Cur;

        if (SumCur > SumDur) then Cur := Dur;

        if (FElapsedSecond = 0) then
          FTaskProcess.Speed := 0
        else
          FTaskProcess.Speed := Trunc(SumCur / FElapsedSecond);

        FTaskProcess.Process := Trunc((SumCur / SumDur) * 100);

        if (FTaskProcess.Speed <> 0) then
          FTaskProcess.TimeNeeded := Round((SumDur - SumCur) / FTaskProcess.Speed)
        else
          FTaskProcess.TimeNeeded := 0;

        FTaskProcess.Duration := Dur;

        if (Assigned(GV_TaskStatusCallBack)) then GV_TaskStatusCallBack(FTask.TaskID, FTaskProcess);
      end;
    end;
  finally
    Inc(FElapsedSecond, 1);
  end;
end;

end.
