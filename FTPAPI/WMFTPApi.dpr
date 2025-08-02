library WMFTPApi;

{ Important note about DLL memory management: ShareMem must be the
  first unit in your library's USES clause AND your project's (select
  Project-View Source) USES clause if your DLL exports any procedures or
  functions that pass strings as parameters or function results. This
  applies to all strings passed to and from your DLL--even those that
  are nested in records and classes. ShareMem is the interface unit to
  the BORLNDMM.DLL shared memory manager, which must be deployed along
  with your DLL. To avoid using BORLNDMM.DLL, pass string information
  using PChar or ShortString parameters. }

uses
  SysUtils,
  Classes,
  Forms,
  Dialogs,
  Windows, SyncObjs,
  WMFTPConsts in 'WMFTPConsts.pas',
  WMFTPFuncs in 'WMFTPFuncs.pas',
  WMSocketFuncs in 'WMSocketFuncs.pas',
  WMFTPListThread in 'WMFTPListThread.pas',
  WMFTPThread in 'WMFTPThread.pas';

{$R *.res}

var
  SaveExit: Pointer;

procedure NewExit; far;
begin
  SocketFuncCleanup;
  ExitProc := SaveExit;
end {NewExit};

procedure NewDllProc(Reason: Integer);
begin
  case Reason of
    DLL_PROCESS_ATTACH:
      begin
        WMFCriticalSection := TCriticalSection.Create;
        FTPThreadList := TThreadList.Create;
      end;
    DLL_PROCESS_DETACH:
      begin
        ClearFTPThreadList;
        FTPThreadList.Free;

        if Assigned(@WMFTaskStatusCallBackProc) then WMFTaskStatusCallBackProc := nil;
        WMFCriticalSection.Free;
      end;
  end;
end;

function AddTask(PData: Pointer): HRESULT;
var
  PTaskInfo: PWMFTaskInfo;
  FTPThread: TWMFTPThread;
begin
  Result := S_FALSE;
  if PData = nil then exit;

  PTaskInfo := PWMFTaskInfo(PData);
  FTPThread := TWMFTPThread.Create(PTaskInfo);
  FTPThread.Resume;

  Result := S_OK;
end;

function CancelTask(PData: Pointer): HRESULT;
var
  TaskID: Integer;
  FTPThread: TWMFTPThread;
begin
  Result := S_FALSE;
  if PData = nil then exit;

  try
    TaskID := PInteger(PData)^;
    FTPThread := GetFTPThreadInfoByTaskID(TaskID);
    if FTPThread <> nil then
      FTPThread.TaskCancel;
  except
    exit;
  end;

  Result := S_OK;
end;

function GetTaskingCount(PDataIn, PDataOut: Pointer): HRESULT;
var
  Types: TWMFTaskTypes;
  ALockList: TList;
  I, TaskingCount: Integer;
begin
  Result := S_FALSE;
  try
    Types := TWMFTaskTypes(PDataIn^);
    TaskingCount := 0;

    ALockList := FTPThreadList.LockList;
    try
      for I := 0 to ALockList.Count - 1 do
        if ALockList[I] <> nil then
        begin
          if (TWMFTPThread(ALockList[I]).TaskInfo.TaskStatusInfo.Status = fsProcessing) then
            if (TWMFTPThread(ALockList[I]).TaskInfo.TaskType in Types) then
              Inc(TaskingCount);
//        ALockList. Free;
        end;
//        ALockList. Free;
    finally
      FTPThreadList.UnlockList;
    end;

    Integer(PDataOut^) := TaskingCount;
  except
    Integer(PDataOut^) := 0;
  end;

  Result := S_OK;
end;

function GetFileList(PDataIn, PDataOut: Pointer): HRESULT;
var
  PListParam: PWMFFileListParam;
  PListInfo: PWMFFileListInfo;
  FTPListThread: TWMFTPListThread;
begin
  Result := S_FALSE;
  if (PDataIn = nil) or (PDataOut = nil) then exit;

  PListParam := PWMFFileListParam(PDataIn);
  PListInfo  := PWMFFileListInfo(PDataOut);

  FTPListThread := TWMFTPListThread.Create(PListParam, PListInfo);
  try
    FTPListThread.Resume;

//    WaitForSingleObject(FTPListThread.Handle, INFINITE);
  FTPListThread.WaitFor; 
  finally
    FTPListThread.Free;
  end;

  Result := S_OK;
end;

function WMFPlugInCmdCall(CmdType: TWMFPlugInCommandType; PDataIn, PDataOut: Pointer): HRESULT; stdcall;
begin
  Result := S_FALSE;

  case CmdType of
    // Set task status callback procedure
    WMFPlugInCmd_SetCallbackTaskStatus:
      begin
//        if PDataIn = nil then exit;
        @WMFTaskStatusCallBackProc := PWMFTaskStatusCallBackProc(PDataIn);
        Result := S_OK;
      end;
    // Set task file status callback procedure
    WMFPlugInCmd_SetCallbackTaskFileStatus:
      begin
//        if PDataIn = nil then exit;
        @WMFTaskFileStatusCallBackProc := PWMFTaskFileStatusCallBackProc(PDataIn);
        Result := S_OK;
      end;
    // Set log folder
    WMFPlugInCmd_SetLogFolder:
      begin
        if PDataIn = nil then exit;
        Result := SocketFuncSetLogFolder(PChar(PDataIn^));
      end;
    // Set log debug flag
    WMFPlugInCmd_SetDebugFlag:
      begin
        if PDataIn = nil then exit;
        Result := SocketFuncSetDebugFlag(Boolean(PDataIn^));
      end;
    // Set buffer size
    WMFPlugInCmd_SetBufferSize:
      begin
        if PDataIn = nil then exit;
        FTPBufferSize := Cardinal(PDataIn^);
        Result := S_OK;
      end;
    // Add task for ftp
    WMFPlugInCmd_AddTask:
      begin
        if PDataIn = nil then exit;
        Result := AddTask(PDataIn);
      end;
    // Cancel task for ftp
    WMFPlugInCmd_CancelTask:
      begin
        if PDataIn = nil then exit;
        Result := CancelTask(PDataIn);
      end;
    // Get file list for ftp
    WMFPlugInCmd_GetFileList:
      begin
        if (PDataIn = nil) or (PDataOut = nil) then exit;
        Result := GetFileList(PDataIn, PDataOut);
      end;
    // Get tasking count
    WMFPlugInCmd_GetTaskingCount:
      begin
        if (PDataIn = nil) or (PDataOut = nil) then exit;
        Result := GetTaskingCount(PDataIn, PDataOut);
      end;
  end;
end;

exports // exports 절이 추가된다.
  WMFPlugInCmdCall index 1 name 'WMFPlugInCmdCall';

begin
  { Library initialization code }
  SocketFuncStartUp;

  SaveExit := ExitProc;  { Save exit procedure chain }
  ExitProc := @NewExit;  { Install NewExit exit procedure }
  DllProc := @NewDllProc;
  NewDllProc(DLL_PROCESS_ATTACH);
end.
