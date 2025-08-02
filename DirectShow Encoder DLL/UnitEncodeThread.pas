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

    FEventTerminate: THandle;
    FEventPause: THandle;
    FEventReStart: THandle;
    FEventComplete: THandle;

    FProcessThread: TProcessThread;

    function WaitForCompletion: LongInt; virtual;

    procedure SetTaskStatus(AStatus: TDSETaskStatus; AErrorCode: TDSEErrorCode); virtual;

    procedure DoEncode; virtual;

    procedure Execute; override;
  public
    constructor Create(ATask: TDSETask); virtual;
    destructor Destroy; override;

    procedure Cancel; virtual;
    procedure Pause; virtual;
    procedure Restart; virtual;
    procedure Complete; virtual;

    property Task: TDSETask read FTask;
  end;

  TProcessThread = class(TThread)
  private
    FEncodeThread: TEncodeThread;
    FElapsedSecond: Integer;
    FLastSumCur: Int64;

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

  FEventTerminate := CreateEvent(nil, True, False, nil);
  FEventPause := CreateEvent(nil, True, False, nil);
  FEventReStart := CreateEvent(nil, True, False, nil);
  FEventComplete := CreateEvent(nil, True, False, nil);


  SetTaskStatus(DSEStatus_PreProcess, DSEError_NoError);
end;

destructor TEncodeThread.Destroy;
begin
  CloseHandle(FEventTerminate);
  CloseHandle(FEventPause);
  CloseHandle(FEventReStart);
  CloseHandle(FEventComplete);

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

function TEncodeThread.WaitForCompletion: LongInt;
var
  HR: HResult;
  EventCode: LongInt;
  Event: THandle;
  Param1, Param2: NativeInt;
  WaitHandles: array[0..4] of THandle;
  WaitEvent: Cardinal;

  CurrentPos: Int64;
begin
  Result := EC_SYSTEMBASE;

  HR := FMediaEvent.GetEventHandle(OAEVENT(Event));
  if (Succeeded(HR)) then
  begin
    WaitHandles[0] := FEventTerminate;
    WaitHandles[1] := FEventReStart;
    WaitHandles[2] := FEventPause;
    WaitHandles[3] := FEventComplete;
    WaitHandles[4] := Event;
    while True do
    begin
      WaitEvent := WaitForMultipleObjects(5, @WaitHandles, False, INFINITE);

      case WaitEvent of
        WAIT_OBJECT_0:
        begin
          Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_SIGNAL_TERMINATE, [FTask.TaskID]));

          Result := EC_USERABORT;
          Break;
        end;
        WAIT_OBJECT_0 + 1:
        begin
          Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_SIGNAL_RESTART, [FTask.TaskID]));

          ResetEvent(FEventReStart);

          FFilterGraph.Play;
          SetTaskStatus(DSEStatus_PreProcess, DSEError_NoError);

//          if (FProgressThread <> nil) then
//            FProgressThread.Resume;
        end;
        WAIT_OBJECT_0 + 2:
        begin
          Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_SIGNAL_PAUSE, [FTask.TaskID]));

          ResetEvent(FEventPause);

          FFilterGraph.Pause;
          SetTaskStatus(DSEStatus_Pause, DSEError_NoError);

//          if (FProgressThread <> nil) then
//            FProgressThread.Suspend;
        end;
        WAIT_OBJECT_0 + 3:
        begin
          // Not notify filter graph event EC_COMPLETE event but process completed
          Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Set Event Complete, TaskID: %d', [FTask.TaskID])]));

          Result := EC_COMPLETE;
          break;
        end;
        WAIT_OBJECT_0 + 4:
        begin
          // Event signaled. See if we're done.
          if (FMediaEvent.GetEvent(EventCode, Param1, Param2, INFINITE) = S_OK) then
          begin
            FMediaEvent.FreeEventParams(EventCode, Param1, Param2);

            Assert(False, GetLogStr(DSELog_Normal, @RS_FILTERGRAPH_EVENT, [FTask.TaskID, EventCode, Param1, Param2]));

            Result := EventCode;

            if (EventCode in [EC_COMPLETE, EC_ERRORABORT, EC_USERABORT, EC_PREPROCESS_COMPLETE]) then
            begin
              FMediaSeeking.GetCurrentPosition(CurrentPos);
              Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('%d, %d', [FTaskProcess.Duration, CurrentPos])]));
              break;
            end;
          end
          else
          begin
            Assert(False, GetLogStr(DSELog_Abnormal, @RSE_FILTERGRAPH_EVENT, [FTask.TaskID]));

            Result := EC_ERRORABORT;
            break;
          end;
        end;
      end;
    end;
  end;
end;

procedure TEncodeThread.SetTaskStatus(AStatus: TDSETaskStatus; AErrorCode: TDSEErrorCode);
begin
  case AStatus of
    DSEStatus_Wait: FTaskProcess.StartTime := Now;
    DSEStatus_Success,
    DSEStatus_Error,
    DSEStatus_Canceled: FTaskProcess.EndTime := Now;
  end;

  if (AStatus = DSEStatus_Success) then FTaskProcess.Process := 100;

  FTaskProcess.Status    := AStatus;
  FTaskProcess.ErrorCode := AErrorCode;

  case AStatus of
    DSEStatus_PreProcess:
      Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_STATUS_PREPROCESS, [FTask.TaskID]));
    DSEStatus_Error:
      Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_STATUS_ERROR, [FTask.TaskID, Integer(AErrorCode)]));
    DSEStatus_Canceled:
      Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_STATUS_CANCEL, [FTask.TaskID]));
    DSEStatus_Success:
      Assert(False, GetLogStr(DSELog_Normal, @RS_TASK_STATUS_SUCCESS, [FTask.TaskID]));
  end;

  if (Assigned(GV_TaskStatusCallBack)) then
    GV_TaskStatusCallBack(FTask.TaskID, FTaskProcess);
end;

procedure TEncodeThread.Cancel;
begin
  SetEvent(FEventTerminate);
end;

procedure TEncodeThread.Pause;
begin
  SetEvent(FEventPause);
end;

procedure TEncodeThread.ReStart;
begin
  SetEvent(FEventReStart);
end;

procedure TEncodeThread.Complete;
begin
//  SetEvent(FEventComplete);
  Terminate;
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
  FLastSumCur := 0;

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

//        Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('%d, %d', [Dur, Cur])]));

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

        if (SumCur >= SumDur) and (FLastSumCur = SumCur) then
        begin
          // Not notify filter graph event EC_COMPLETE event but process completed
          Assert(False, GetLogStr(DSELog_Normal, @RSE_DESCRIPTION, [Format('Progress notify completed. stop = %d, current = %d', [SumDur, SumCur])]));

          Complete;
//          FEncodeThread.Terminate;

          exit;
        end;

        FLastSumCur := SumCur;
      end;
    end;
  finally
    Inc(FElapsedSecond, 1);
  end;
end;

end.
