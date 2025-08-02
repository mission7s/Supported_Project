unit WMFTPThread;

interface

uses
  Classes, Windows, Forms, ActiveX, SyncObjs, Graphics, SysUtils, Dialogs,
  WinSock, ShellAPI, Messages, System.IOUtils,
  WMSocketFuncs, WMFTPFuncs, WMFTPConsts;

type
  TTaskStatusThread = class;
  TTaskFileStatusThread = class;

  TWMFTPThread = class(TThread)
  private
    { Private declarations }
    FTaskInfo: PWMFTaskInfo;
    FTaskFileInfos: PWMFAryTaskFileInfos;
    FTaskStatusThread: TTaskStatusThread;
    FTaskFileStatusThread: TTaskFileStatusThread;
    FNeededCount: Integer;
    FFailCount: Integer;
    FUserCancel: Boolean;

    FServerOSType: TWMFOSType;
    FServerSocket: TSocket;
    FDataSocket: TSocket;
    FDataAddr: TSockAddrIn;
    FDataClientSocket: TSocket;
    FLocalHostIP: String;
    FLocalHostPort: Integer;
    FFileStream: TFileStream;
    FDataRecvComplete: Boolean;
    FCommandState: TWMFCommandState;
    FLastCommand: String;
    FDirList: TStringList;
    FMakeDir: String;
    FFileListBuffer: String;
    FFileInfos: TWMFAryFileInfos;

    FFileIndex: Integer;
    FWndHandle: THandle;

    procedure WndProc(var Msg: TMessage);

    procedure SetTaskStatus(AStatus: TWMFStatus; AErrorCode: TWMFErrorCode);
    procedure SetTaskFileStatus(AIndex: Integer; AStatus: TWMFStatus; AErrorCode: TWMFErrorCode);

    function ConnectFTPServer(var ASocket: TSocket; AHostIP: PAnsiChar; AHostPort: Integer): Integer;
    function FTPListParsingWindowsNT(ABuffers: TStringList): TWMFFileInfo;
    function FTPListParsingUnixL8(ABuffers: TStringList): TWMFFileInfo;

    procedure SetFTPFileList;
    procedure FTPServerConnect(ASocket: TSocket);
    procedure FTPServerDisconnect(ASocket: TSocket);
    procedure FTPServerRead(ASocket: TSocket);
    procedure FTPServerPacketAnalysis_Login(var ASocket: TSocket; ABuffer: PAnsiChar);
    procedure FTPServerPacketAnalysis_Size(var ASocket: TSocket; ABuffer: PAnsiChar);
    procedure FTPServerPacketAnalysis_Stor(var ASocket: TSocket; ABuffer: PAnsiChar);
    procedure FTPServerPacketAnalysis_Retr(var ASocket: TSocket; ABuffer: PAnsiChar);
    procedure FTPServerPacketAnalysis_Renm(var ASocket: TSocket; ABuffer: PAnsiChar);
    procedure FTPServerPacketAnalysis_Dele(var ASocket: TSocket; ABuffer: PAnsiChar);
    procedure FTPServerPacketAnalysis_DelPath(var ASocket: TSocket; ABuffer: PAnsiChar);

    procedure FTPLocalConnect(var ASocket: TSocket);
    procedure FTPLocalAccept(var ASocket: TSocket);
    procedure FTPLocalRead(var ASocket: TSocket);
    procedure FTPLocalWrite(var ASocket: TSocket);

    function FTPLocalPasvOK(ABuffer: String): Integer;
    function FTPLocalPasvConnect(ASockAddrIn: TSockAddrIn): Integer;
    function FTPLocalBind(AHostIP: PAnsiChar; AHostPort: Integer): Integer;
    function FTPLocalListen(var ASocket: TSocket): Integer;
    function FTPFileSend(var ASocket: TSocket): Integer;
    function FTPFileRecv(var ASocket: TSocket): Integer;

    procedure FTPTaskStart(AIndex: Integer);

    function GetFileSize(FileName: String): Int64;
    function FileCopy(ASrcFileName, ADstFileName: String): Boolean;
    function FileDelete(AFileName: String): Boolean;
    function FolderDelete(AFilePath: String): Boolean;

    procedure StreamTaskStart(AIndex: Integer);

    procedure DoFTPProcess(AIndex: Integer);
    procedure DoStreamProcess(AIndex: Integer);
  protected
    procedure Execute; override;
  public
    constructor Create(APTaskInfo: PWMFTaskInfo);
    destructor Destroy; override;
    procedure TaskCancel;

    property TaskInfo: PWMFTaskInfo read FTaskInfo;
  end;

  TTaskStatusThread = class(TThread)
  private
    { Private declarations }
    FCriticalSection: TCriticalSection;
    FFTPThread: TWMFTPThread;
    FElapsedSecond: Integer;
    procedure DoControl;
  protected
    procedure Execute; override;
  public
    constructor Create(AFTPThread: TWMFTPThread);
    destructor Destroy; override;
  end;

  TTaskFileStatusThread = class(TThread)
  private
    { Private declarations }
    FCriticalSection: TCriticalSection;
    FFTPThread: TWMFTPThread;
    FElapsedSecond: Integer;
    procedure DoControl;
  protected
    procedure Execute; override;
  public
    constructor Create(AFTPThread: TWMFTPThread);
    destructor Destroy; override;
  end;

  procedure ClearFTPThreadList;
  function GetFTPThreadInfoByTaskID(ATaskID: Integer): TWMFTPThread;

implementation

uses Controls, Math, DateUtils;

procedure ClearFTPThreadList;
var
  ALockList: TList;
  I: Integer;
begin
  ALockList := FTPThreadList.LockList;
  try
    for I := ALockList.Count - 1 downto 0 do
      if ALockList[I] <> nil then
      begin
        TWMFTPThread(ALockList[I]).Terminate;
//        TWMFTPThread(ALockList[I]).Free;
      end;
    ALockList.Clear;
  finally
    FTPThreadList.UnlockList;
  end;
end;

function GetFTPThreadInfoByTaskID(ATaskID: Integer): TWMFTPThread;
var
  ALockList: TList;
  I: Integer;
begin
  Result := nil;
  ALockList := FTPThreadList.LockList;
  try
    for I := ALockList.Count - 1 downto 0 do
      if ALockList[I] <> nil then
      begin
        if TWMFTPThread(ALockList[I]).FTaskInfo.TaskID = ATaskID then
        begin
          Result := TWMFTPThread(ALockList[I]);
          break;
        end;
      end;
  finally
    FTPThreadList.UnlockList;
  end;
end;

{ Important: Methods and properties of objects in visual components can only be
  used in a method called using Synchronize, for example,

      Synchronize(UpdateCaption);

  and UpdateCaption could look like,

    procedure TWMFTPThread.UpdateCaption;
    begin
      Form1.Caption := 'Updated in a thread';
    end; }

{ TWMFTPThread }

procedure TWMFTPThread.WndProc(var Msg: TMessage);
var
  PacketSize: Integer;
begin
//  with Msg do
    if Msg.Msg = WM_FTPSERVERMESSAGE then
    begin
      with TWMSocketMessage(Msg) do
      begin
        if AsyncSelectEventError(Socket, SelectEvent, SelectError) = -1 then
        begin
          case SelectEvent of
            FD_CONNECT: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_ConnectSelectEvent);
            FD_CLOSE: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_CloseSelectEvent);
            FD_READ: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_ReadSelectEvent);
          end;
          FServerSocket := Socket;
          exit;
        end;

        case SelectEvent of
          FD_CONNECT: FTPServerConnect(Socket);
          FD_CLOSE: FTPServerDisconnect(Socket);
          FD_READ: FTPServerRead(Socket);
        end;
      end;
      Msg.Result := 1;
    end
    else if Msg.Msg = WM_FTPLOCALMESSAGE then
    begin
      with TWMSocketMessage(Msg) do
      begin
        if AsyncSelectEventError(Socket, SelectEvent, SelectError) = -1 then
        begin
          case SelectEvent of
            FD_CONNECT: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_ConnectSelectEvent);
            FD_CLOSE: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_CloseSelectEvent);
            FD_ACCEPT: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_AcceptSelectEvent);
            FD_READ: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_ReadSelectEvent);
            FD_WRITE: SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_WriteSelectEvent);
          end;
          exit;
        end;

        case SelectEvent of
          FD_CLOSE:
            begin
//            WriteLog(lsAbnormal, @sDescription, ['FD_CLOSE']);
{              PacketSize := 0;
              repeat
                ioctlSocket(Socket, FIONREAD, LongInt(PacketSize));
                ProcessFTPMessage(FWndHandle);
              until (PacketSize <= 0) or (Terminated); }
              FDataRecvComplete := True;
//              WriteLog(lsAbnormal, @sDescription, ['xxx']);
//              WriteLog(lsNormal, @SCloseSocketInit, ['FD_CLOSE', Socket]);
//              if (FCommandState = csSize) and (Socket <> INVALID_SOCKET) then CloseSocketInit(Socket);
            end;//CloseSocketInit(Socket);
          FD_CONNECT: FTPLocalConnect(Socket);
          FD_ACCEPT:
            begin
//              WriteLog(lsAbnormal, @sDescription, ['FTPLocalAccept']);
              FTPLocalAccept(Socket);
            end;
          FD_READ:
            begin
//              WriteLog(lsAbnormal, @sDescription, ['FTPLocalRead']);
              FTPLocalRead(Socket);
            end;
          FD_WRITE:
            begin
//              WriteLog(lsAbnormal, @sDescription, ['FTPLocalWrite']);
              FTPLocalWrite(Socket);
            end;
        end;
      end;
      Msg.Result := 1;
    end;
    Msg.Result := DefWindowProc(FWndHandle, Msg.Msg, Msg.wParam, Msg.lParam);
end;

constructor TWMFTPThread.Create(APTaskInfo: PWMFTaskInfo);
begin
  FUserCancel := False;
  FServerSocket := INVALID_SOCKET;
  FDataSocket := INVALID_SOCKET;
  FDataClientSocket := INVALID_SOCKET;

  FDirList := TStringList.Create;

 FTaskInfo := New(PWMFTaskInfo);
  CopyMemory(FTaskInfo, APTaskInfo, SizeOf(TWMFTaskInfo));
//  CopyMemory(@FTaskInfo, APTaskInfo, SizeOf(TWMFTaskInfo));
//  ZeroMemory(@FTaskInfo.TaskStatusInfo, SizeOf(TWMFTaskStatusInfo));

  with FTaskInfo^ do
  begin
//    TaskStatusInfo.StartTime  := Now;
    SetTaskStatus(fsReady, WMFSuccess);

    if TaskFileNum <= 0 then
    begin
      SetTaskStatus(fsErrorAbort, WMFError_InvalidFileCount);
      exit;
    end;

    FTaskFileInfos := New(PWMFAryTaskFileInfos);
    SetLength(FTaskFileInfos^, TaskFileNum);
//    CopyMemory(FTaskFileInfos, (APTaskInfo^.PFileInfo), SizeOf(TWMFTaskFileInfo) * TaskFileNum);
    CopyMemory(FTaskFileInfos, (APTaskInfo^.PFileInfo), SizeOf(TWMFAryTaskFileInfos));
  end;

  FreeOnTerminate := False;
  inherited Create(True);

  FTPThreadList.Add(Self);
end;

destructor TWMFTPThread.Destroy;
begin
  if Assigned(FDirList) then
    FreeAndNil(FDirList);

  if Assigned(FTaskInfo) then
  begin
    if Assigned(FTaskInfo^.PFileInfo) then
      Dispose(FTaskInfo^.PFileInfo);

    Dispose(FTaskInfo);
  end;

  inherited Destroy;

  FTPThreadList.Remove(Self);
end;

procedure TWMFTPThread.TaskCancel;
begin
  if (FTaskInfo^.TaskStatusInfo.Status < fsCompleted) then
  begin
    WriteLog(lsNormal, @sUSerProcessCancel, [FTaskInfo^.TaskID]);
    Terminate;
    FUserCancel := True;
    SetTaskFileStatus(FFileIndex, fsUserAbort, WMFSuccess);

    WaitFor;
    SetTaskStatus(fsUserAbort, WMFSuccess);
  end;
end;

procedure TWMFTPThread.Execute;
var
  I: Integer;
  FS: TFileStream;
  FilePath, FileName: String;
begin
  FWndHandle := AllocateHwnd(WndProc);
  { Place thread code here }
  try
    FTaskStatusThread := TTaskStatusThread.Create(Self);
    try
      FTaskStatusThread.Resume;
      with FTaskInfo^ do
      begin
        SetTaskStatus(fsProcessing, WMFSuccess);

        // Upload인 경우에는 실제 파일의 크기를 로컬에서 구한다.
        if TaskType = ftUpload then
        begin
          for I := 0 to TaskFileNum - 1 do
          begin
            // 이미 전송된 파일은 skip
            if FTaskFileInfos^[I].FileStatusInfo.Status = fsCompleted then
            begin
              Inc(TaskStatusInfo.FileSize, FTaskFileInfos^[I].FileStatusInfo.FileSize);
              Inc(TaskStatusInfo.CopySize, FTaskFileInfos^[I].FileStatusInfo.CopySize);
            end
            // 전송 중지 된 파일은 CopySize를 줄임
            else if FTaskFileInfos^[I].FileStatusInfo.Status in [fsErrorAbort, fsUserAbort] then
            begin
              Dec(TaskStatusInfo.CopySize, FTaskFileInfos^[I].FileStatusInfo.CopySize);
            end
            else
            begin
{              FilePath := StringReplace(String(FTaskFileInfos^[I].SrcFilePath), '/', '\', [rfReplaceAll]);
              FileName := String(FTaskFileInfos^[I].SrcFileName);
              try
                FS := TFileStream.Create(FilePath + FileName, fmOpenRead or fmShareDenyNone);
                try
                  FTaskFileInfos^[I].FileStatusInfo.FileSize := FS.Size;
                  Inc(TaskStatusInfo.FileSize, FTaskFileInfos^[I].FileStatusInfo.FileSize);
                  SetTaskFileStatus(I, fsAwait, WMFSuccess);
                finally
                  FS.Free;
                end;
              except
                SetTaskStatus(fsErrorAbort, WMFError_NoFileOpen);
                SetTaskFileStatus(I, fsErrorAbort, WMFError_NoFileOpen);
              end; }
            end;
            if Terminated then break;
          end;
        end;

        FNeededCount := TaskFileNum;
        FFailCount := 0;
        FFileIndex := 0;
        while (FNeededCount > 0) and not Terminated do
        begin
          with FTaskFileInfos^[FFileIndex] do
          begin
            // 이미 전송 파일 인 경우 Skip
            if FileStatusInfo.Status = fsCompleted then
            begin
              Dec(FNeededCount, 1);
              Inc(FFileIndex);
              Continue;
            end;

            case ProcessType of
              ptFTPActive,
              ptFTPPassive: DoFTPProcess(FFileIndex);
              ptStream: DoStreamProcess(FFileIndex);
            end;

            if FileStatusInfo.Status in [fsCompleted, fsErrorAbort, fsUserAbort] then Dec(FNeededCount, 1);
            if FileStatusInfo.Status in [fsErrorAbort] then Inc(FFailCount, 1);

{            if FileStatusInfo.Status in [fsCompleted, fsErrorAbort, fsUserAbort] then Dec(FNeededCount, 1);
            if FileStatusInfo.Status in [fsErrorAbort, fsUserAbort] then Inc(FFailCount, 1); }
{            if FileStatusInfo.Status in [fsCompleted] then Dec(FNeededCount, 1)
            else if FileStatusInfo.Status in [fsErrorAbort, fsUserAbort] then break; }
          end;
          Inc(FFileIndex);
        end;

        if not FUserCancel then
        begin
          if (FNeededCount > 0) or (FFailCount > 0) then
              SetTaskStatus(fsErrorAbort, WMFSuccess)
  {        if FNeededCount > 0 then
            with FTaskFileInfos^[FFileIndex] do
              SetTaskStatus(fsErrorAbort, WMFSuccess) }
          else
          begin
            TaskStatusInfo.Process := 100;
            SetTaskStatus(fsCompleted, WMFSuccess);
          end;
        end;
      end;
    finally
      FTaskStatusThread.Terminate;
    end;

    if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);
    if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);
    if FServerSocket <> INVALID_SOCKET then CloseSocketInit(FServerSocket);

// 이문장에서 Invalid pointer 에러 남
    if FFileStream <> nil then FreeAndNil(FFileStream);
  finally
    DeallocateHWnd(FWndHandle);
  end;
end;

procedure TWMFTPThread.DoFTPProcess(AIndex: Integer);
begin
  FTaskFileStatusThread := TTaskFileStatusThread.Create(Self);
  try
    FTaskFileStatusThread.Resume;
    FTPTaskStart(AIndex);

    while not (Terminated) do
    begin
      ProcessFTPMessage(FWndHandle);
      with FTaskFileInfos^[AIndex] do
        if FileStatusInfo.Status in [fsCompleted] then break
        else if FileStatusInfo.Status in [fsErrorAbort, fsUserAbort] then
        begin
//          Terminate;
          break;
        end;
    end;
{    if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);
    if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);
    if FServerSocket <> INVALID_SOCKET then CloseSocketInit(FServerSocket); }
  finally
    if Assigned(FTaskFileStatusThread) then FTaskFileStatusThread.Terminate;
  end;
end;

procedure TWMFTPThread.DoStreamProcess(AIndex: Integer);
var
  Msg: TMsg;
begin
  FTaskFileStatusThread := TTaskFileStatusThread.Create(Self);
  try
    FTaskFileStatusThread.Resume;
    StreamTaskStart(AIndex);

    while not (Terminated) do
    begin
      ProcessFTPMessage(FWndHandle);
      with FTaskFileInfos^[AIndex] do
        if FileStatusInfo.Status in [fsCompleted, fsErrorAbort, fsUserAbort] then break;

{      if (GetMessage(Msg, 0, WM_FTPSERVERMESSAGE, WM_FTPLOCALMESSAGE)) then
      begin
        TranslateMessage(Msg);
        DispatchMessage(Msg);
      end; }
    end;
  finally
    if Assigned(FTaskFileStatusThread) then FTaskFileStatusThread.Terminate;
  end;
end;

procedure TWMFTPThread.SetTaskStatus(AStatus: TWMFStatus; AErrorCode: TWMFErrorCode);
begin
  with FTaskInfo^ do
  begin
    case AStatus of
      fsReady: TaskStatusInfo.StartTime := Now;
      fsCompleted,
      fsErrorAbort,
      fsUserAbort: TaskStatusInfo.EndTime := Now;
    end;

    TaskStatusInfo.Status     := AStatus;
    TaskStatusInfo.ErrorCode  := AErrorCode;
    if Assigned(WMFTaskStatusCallBackProc) then WMFTaskStatusCallBackProc(TaskID, TaskStatusInfo);
  end;
end;

procedure TWMFTPThread.SetTaskFileStatus(AIndex: Integer; AStatus: TWMFStatus; AErrorCode: TWMFErrorCode);
begin
  with FTaskFileInfos^[AIndex] do
  begin
    case AStatus of
      fsReady: FileStatusInfo.StartTime := Now;
      fsCompleted,
      fsErrorAbort,
      fsUserAbort: FileStatusInfo.EndTime := Now;
    end;

    FileStatusInfo.Status     := AStatus;
    FileStatusInfo.ErrorCode  := AErrorCode;
    if Assigned(WMFTaskFileStatusCallBackProc) then WMFTaskFileStatusCallBackProc(FTaskInfo.TaskID, AIndex, FileStatusInfo);
  end;
end;

procedure TWMFTPThread.FTPTaskStart(AIndex: Integer);
begin
  SetTaskFileStatus(AIndex, fsReady, WMFSuccess);

  if ConnectFTPServer(FServerSocket, FTaskFileInfos^[AIndex].Server, FTaskFileInfos^[AIndex].Port) < 0 then
  begin
    SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_ConnectFailed);
    exit;
  end;
  SetTaskFileStatus(AIndex, fsProcessing, WMFSuccess);
end;

function TWMFTPThread.ConnectFTPServer(var ASocket: TSocket; AHostIP: PAnsiChar; AHostPort: Integer): Integer;
var
  SockAddr: TSockAddrIn;
begin
  FCommandState := csLogin;

  Result := SOCKET_ERROR;

  ASocket := SocketInit(AF_INET, SOCK_STREAM, IPPROTO_IP);
  if ASocket = INVALID_SOCKET then
  begin
    SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_SocketOpenFailed);
    exit;
  end;

//ShowMessage(IntToStr(nSocket));//  ShowMessage('1');
  if AsyncSelectInit(ASocket, FWndHandle, WM_FTPSERVERMESSAGE, FD_READ or FD_CONNECT or FD_CLOSE) = SOCKET_ERROR then
  begin
    SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_AsyncSelectFailed);
    exit;
  end;

  SockAddr.sin_family := AF_INET;
  SockAddr.sin_addr.s_addr := inet_addr(AHostIP);
  SockAddr.sin_port := htons(AHostPort);

  if ConnectInit(ASocket, SockAddr, Sizeof(SockAddr)) = SOCKET_ERROR then
    if SF_LastError <> WSAEWOULDBLOCK then
    begin
      SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_ConnectFailed);
      exit;
    end;

  Result := 0;
end;

procedure TWMFTPThread.FTPServerConnect(ASocket: TSocket);
begin
  WriteLog(lsNormal, @sConnectSuccess, [FTaskFileInfos^[FFileIndex].Server,  FTaskFileInfos^[FFileIndex].Port]);
  FCommandState := csLogin;
end;

procedure TWMFTPThread.FTPServerDisconnect(ASocket: TSocket);
begin
//  CloseSocketInit(ASocket);
end;

procedure TWMFTPThread.FTPServerRead(ASocket: TSocket);
var
  Buffer: PAnsiChar;
  PacketSize, RecvSize: Integer;
begin
{  // Receive packet size checking
  ioctlSocket(Socket, FIONREAD, LongInt(PacketSize));
  if PacketSize <= 0 then exit; }

//  SetLength(Buffer, 1024);
  GetMem(Buffer, MAX_TRANSDATA);
  try
    FillChar(Buffer^, MAX_TRANSDATA, #0);
    RecvSize := RecvInit(ASocket, Buffer, MAX_TRANSDATA, 0);
    if RecvSize = SOCKET_ERROR then
      if SF_LastError <> WSAEWOULDBLOCK then
      begin
  //      CloseSocketInit(ASocket);
        exit;
      end;

  //  if RecvSize <> PacketSize then ShowMessage('Invliid read data size');

    case FCommandState of
      csLogin: FTPServerPacketAnalysis_Login(ASocket, Buffer);
      csSize: FTPServerPacketAnalysis_Size(ASocket, Buffer);
      csStore: FTPServerPacketAnalysis_Stor(ASocket, Buffer);
      csRetrieve: FTPServerPacketAnalysis_Retr(ASocket, Buffer);
      csRename: FTPServerPacketAnalysis_Renm(ASocket, Buffer);
      csDelete: FTPServerPacketAnalysis_Dele(ASocket, Buffer);
      csDelPath: FTPServerPacketAnalysis_DelPath(ASocket, Buffer);
    end;
  {  if FFTPItem^.CommandState = 'LOGIN' then
      FTPServerPacketAnalysis_Login(Socket, nBuffer)
    else if FFTPItem^.CommandState = 'LIST' then
      FTPServerPacketAnalysis_List(Socket, nBuffer)
    else if FFTPItem^.CommandState = 'STOR' then
      FTPServerPacketAnalysis_Stor(Socket, nBuffer)
    else if FFTPItem^.CommandState = 'RETR' then
      FTPServerPacketAnalysis_Retr(Socket, nBuffer);
  end; }
  //  CloseSocketInit(FSocketInfos[I].Socket);
  finally
    FreeMem(Buffer);
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_LogIn(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, State: Integer;
  Len: Integer;
  Addr: TSockAddrIn;
  OSName: String;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

      State := FTP_GetState(PAnsiChar(CommandBuf));
      if State = -1 then Continue;
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // connect success
          220:
            begin
              // UserID 송신
              if FLastCommand <> 'USER' then
                FLastCommand := FTP_SetUser(ASocket, UserName);
            end;
          // user id는 성공이고, password를 요구하는경우
          331:
            begin
              // Password 송신
              if FLastCommand <> 'PASS' then
                FLastCommand := FTP_SetPassword(ASocket, Password);
            end;
          // ftp server login success
          230:
            begin
              if FCommandState <> csLogin then Continue;

              WriteLog(lsNormal, @sLoginSuccess, [Server, Port]);

              Len := SizeOf(TSockAddrIn);
              getsockname(ASocket, Addr, Len);
              FLocalHostIP   := StrPas(inet_ntoa(Addr.sin_addr));
              FLocalHostPort := Addr.sin_port;

              if SF_DebugFlag then WriteLog(lsNormal, @sDescription, [Format('Local IP = %s, Port = %d', [FLocalHostIP, FLocalHostPort])]);

              if FLastCommand <> 'SYST' then FLastCommand := FTP_SetSyst(ASocket);
            end;
          // get ftp server os
          215:
            begin
              if FCommandState <> csLogin then Continue;
              OSName := Copy(CommandBuf, 5, Length(CommandBuf));
              if UpperCase(OSName) = OS_Windows_NT then
                 FServerOSType := osWindowsNT
              else if UpperCase(OSName) = OS_Unix_L8 then
                 FServerOSType := osUnixL8
              else FServerOSType := osUnknown;

              case TaskType of
                ftUpload,
                ftDownload:
                  begin
                    // file list, get size
                    FCommandState := csSize;
                    case TaskType of
                      ftUpload: FLastCommand := FTP_SetChangeDirectory(ASocket, TrgFilePath);
                      ftDownload: FLastCommand := FTP_SetChangeDirectory(ASocket, SrcFilePath);
                    end;
                  end;
                ftRename:
                  begin
                    FCommandState := csRename;

                    FLastCommand := FTP_SetRnfr(ASocket, PAnsiChar(AnsiString(SrcFilePath) + AnsiString(SrcFileName)));
                  end;
                ftDelete:
                  begin
                    FCommandState := csDelete;
                    FLastCommand := FTP_SetChangeDirectory(ASocket, SrcFilePath);
                  end;
                ftDelPath:
                  begin
                    FCommandState := csDelPath;
                    FLastCommand := FTP_SetRemoveDirectory(ASocket, SrcFilePath);
                  end;
                else
                  begin
                    SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_UnKnown);
//                    CloseSocketInit(ASocket);
                  end;
              end;
            end;
          else
            begin
              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                WriteLog(lsNormal, @sUSerProcessCancel, [TaskID]);
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_UnKnown);
                WriteLog(lsAbnormal, @sELoginFailed, [Server, Port]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_LogIn - Error : %d', [State])]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, BufferList[I]]);
              end;
//              CloseSocketInit(ASocket);
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_Size(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, C, N, State: Integer;
  FileSize: Int64;
  MakeDirList: TStringList;
  FindFile: Boolean;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
//      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, BufferList[I]]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

//      State := FTP_GetState(PAnsiChar(BufferList[I]));
      State := FTP_GetState(PAnsiChar(CommandBuf));
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // File List, File Send/Recv Start
          150, 125:
            begin
              case TaskType of
                ftUpload: WriteLog(lsNormal, @sFileListDownloadStart, [TrgFileName]);
                ftDownload: WriteLog(lsNormal, @sFileListDownloadStart, [SrcFileName]);
              end;
            end;
          200:
            begin
              // directory change success
              if FLastCommand = 'CWD' then
              begin
                if (FDirList.Count > 0) and (TaskType = ftUpload) then
                begin
                  FLastCommand := FTP_SetMakeDirectory(ASocket, PAnsiChar(AnsiString(FDirList[0])));
                  FDirList.Delete(0);
                end
                else
                FLastCommand := FTP_SetType(ASocket, 'A');
{                  case TaskType of
                    ftUpload: FLastCommand := FTP_SetSize(ASocket, TrgFileName);
                    ftDownload: FLastCommand := FTP_SetSize(ASocket, SrcFileName);
                  end;  }
              end
              else if FLastCommand = 'TYPE' then
              begin
{                  case TaskType of
                    ftUpload: FLastCommand := FTP_SetSize(ASocket, TrgFileName);
                    ftDownload: FLastCommand := FTP_SetSize(ASocket, SrcFileName);
                  end; }

                case ProcessType of
                  ptFTPActive:
                    // FTP Local Server bind, get Local Socket, Port
                    if FTPLocalBind(PAnsiChar(AnsiString(FLocalHostIP)), FLocalHostPort) >= 0 then
                      // FTP Local Port
                      FLastCommand := FTP_SetPort(ASocket, FDataAddr);
                  else
                    FLastCommand := FTP_SetPassive(ASocket);
                end;
              end
              // Port success
              else if FLastCommand = 'PORT' then
              begin
                // FTP Local Socket Listen
                FTPLocalListen(FDataSocket);

                FFileListBuffer := '';
                FDataRecvComplete := False;
                case TaskType of
//                  ftUpload: FLastCommand := FTP_SetList(ASocket, '*');
//                  ftDownload: FLastCommand := FTP_SetList(ASocket, '*');
                  ftUpload: FLastCommand := FTP_SetList(ASocket, TrgFileName);
                  ftDownload: FLastCommand := FTP_SetList(ASocket, SrcFileName);
                end;
              end;
            end;
          // size
          213:
            begin
              if FLastCommand = 'SIZE' then
              begin
                try
//                  FileSize := StrToInt64(Copy(BufferList[I], 5, Length(BufferList[I])));//99237960;//
                  FileSize := StrToInt64Def(Copy(CommandBuf, 5, Length(CommandBuf)), 0);//99237960;//
                except
                  FileSize := 0;
                end;
                case TaskType of
                  ftDownload:
                    begin
                      for N := Low(FFileInfos) to High(FFileInfos) do
                      begin
                        if StrComp(SrcFileName, FFileInfos[N].FileName) = 0 then
                        begin
                          FileStatusInfo.FileSize := FileSize;
                          if FNeededCount = TaskFileNum then
                            TaskStatusInfo.FileSize := FileSize * FNeededCount
                          else
                          begin
                            TaskStatusInfo.FileSize := TaskStatusInfo.FileSize div (FNeededCount + 1);
                            Inc(TaskStatusInfo.FileSize, FileSize);
                            TaskStatusInfo.FileSize := TaskStatusInfo.FileSize * FNeededCount;
                          end;
                          WriteLog(lsNormal, @sDescription, [Format('Server FileSize = %d', [FileSize])]);
                          break;
                        end;
                      end;
                      FCommandState := csRetrieve;

                      // Binary Mode change
                      FLastCommand := FTP_SetType(ASocket, 'I');
                    end;
                end;
              end;
            end;
          // login out
          221:
            begin
//              CloseSocketInit(ASocket);
            end;
          // login message가 다 처리 되지 않았을 경우 Skip
          230:
            begin
            end;
          // Passive OK
          227:
            begin
//              FTPLocalPasvOK(PAnsiChar(BufferList[I]));
              FTPLocalPasvOK(ABuffer);
            end;
          // List success, File Send/Recv Complete
          226:
            begin
              // FTP Server에서는 완료되었으나 Message Queue의 Read Message를 처리한다.
//              while (not FDataRecvComplete) and (not Terminated) do ProcessFTPMessage(FWndHandle);
              C := 0;
              while ((not FDataRecvComplete) and (not Terminated)) and (C < 3) do
              begin
//                      WriteLog(lsAbnormal, @sDescription, ['c = ' + IntToStr(C)]);
//                      WriteLog(lsAbnormal, @sDescription, ['ccc ' + FFileListBuffer]);
                ProcessFTPMessage(FWndHandle);
                Inc(C);
                Sleep(100);
//                      WriteLog(lsAbnormal, @sDescription, ['bbb ' + FFileListBuffer]);
              end;

              if FTaskFileInfos^[FFileIndex].ProcessType = ptFTPActive then
              begin
                CloseSocketInit(FDataSocket);
              end
              else FDataSocket := INVALID_SOCKET;

              CloseSocketInit(FDataClientSocket);

              if (FLastCommand = 'LIST') then
              begin
                SetFTPFileList;

                case TaskType of
                  ftUpload:
                    begin
                      WriteLog(lsNormal, @sFileListDownloadSuccess, [TrgFileName]);

                      FileStatusInfo.CopySize := 0;
                      for N := Low(FFileInfos) to High(FFileInfos) do
                      begin
                        if StrComp(TrgFileName, FFileInfos[N].FileName) = 0 then
                        begin
{                          FileSize := FFileInfos[N].FileSize;
                          FileStatusInfo.CopySize := FileSize;
//                          WriteLog(lsNormal, @sDescription, [Format('Server FileSize = %d', [FileSize])]); }
                          FindFile := True;
                          break;
                        end;
                      end;

                      if FindFile then // 이 부분에서 실제 파일의 사이즈를 구하고 이어서 업로드 할 것인지를 결정해야 함
                      begin
                        // Overwrite를 위한 삭제처리
                        FLastCommand := FTP_SetDele(ASocket, TrgFileName);
                        exit;
                      end;

                      FCommandState := csStore;

                      // Binary Mode change
                      FLastCommand := FTP_SetType(ASocket, 'I');

{                      if Length(FFileInfos) > 0 then
                      begin
                        FileSize := FFileInfos[0].FileSize;
//                        FTaskFileInfo.CopySize := FileSize;
//                        Inc(FFTPThread.FTaskStatusInfo.TaskCopySize, FileSize);
                      end
                      else
                      begin
//                        FTaskFileInfo.CopySize := 0;
                      end;  }

                    end;
                  ftDownload:
                    begin
                      WriteLog(lsNormal, @sFileListDownloadSuccess, [SrcFileName]);
                      FindFile := False;

                      for N := Low(FFileInfos) to High(FFileInfos) do
                      begin
                        if StrComp(SrcFileName, FFileInfos[N].FileName) = 0 then
                        begin
{                          FileSize := FFileInfos[N].FileSize;
                          FileStatusInfo.FileSize := FileSize;
                          if FNeededCount = TaskFileNum then
                            TaskStatusInfo.FileSize := FileSize * FNeededCount
                          else
                          begin
                            TaskStatusInfo.FileSize := TaskStatusInfo.FileSize div (FNeededCount + 1);
                            Inc(TaskStatusInfo.FileSize, FileSize);
                            TaskStatusInfo.FileSize := TaskStatusInfo.FileSize * FNeededCount;
                          end;
                          WriteLog(lsNormal, @sDescription, [Format('Server FileSize = %d', [FileSize])]); }
                          FindFile := True;
                          break;
                        end;
                      end;

                      if not FindFile then
                      begin
                        FileStatusInfo.FileSize := 0;
                        CloseSocketInit(ASocket);

                        SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoGetFileInfo);
                        WriteLog(lsAbnormal, @sENotExist, [TaskID, SrcFileName]);
                        exit;
                      end
                      else
                      begin
                        // 실제 Size 구함
                        FLastCommand := FTP_SetSize(ASocket, SrcFileName);
                        exit;
                      end;
                    end;
                end;
              end
              else CloseSocketInit(ASocket);
            end;
          // 요청된 화일행위 success
          250:
            begin
              // directory change success
              if FLastCommand = 'CWD' then
              begin
                if (FDirList.Count > 0) and (TaskType = ftUpload) then
                begin
                  FLastCommand := FTP_SetMakeDirectory(ASocket, PAnsiChar(AnsiString(FDirList[0])));
                  FDirList.Delete(0);
                end
                else
                FLastCommand := FTP_SetType(ASocket, 'A');
{                  case TaskType of
                    ftUpload: FLastCommand := FTP_SetSize(ASocket, TrgFileName);
                    ftDownload: FLastCommand := FTP_SetSize(ASocket, SrcFileName);
                  end;  }
              end
              else if FLastCommand = 'DELE' then
              begin
                // file delete success
                WriteLog(lsNormal, @sDeleteFileSuccess, [TaskID, TrgFileName]);
                case TaskType of
                  ftUpload:
                    begin
                      FCommandState := csStore;

                      // Binary Mode change
                      FLastCommand := FTP_SetType(ASocket, 'I');
                    end;
                end;
              end;
            end;
          //
{          213, 500:
            begin
              if FLastCommand = 'SIZE' then
              begin
                try
                  FileSize :=  StrToInt64(Copy(BufferList[I], 5, Length(BufferList[I]) - 4));
                except
                  FileSize := 0;
                end;

                case TaskType of
                  ftUpload:
                    begin
        //                    FTaskFileInfo.CopySize := FileSize;
        //                    Inc(FFTPThread.FTaskStatusInfo.TaskCopySize, FileSize);
                      FCommandState := csStore;
                      FileStatusInfo.CopySize := 0;
                    end;
                  ftDownload:
                    begin
                      FCommandState := csRetrieve;
                      FileStatusInfo.FileSize := FileSize;
                      if FNeededCount = TaskFileNum then
                        TaskStatusInfo.FileSize := FileSize * FNeededCount
                      else
                      begin
                        TaskStatusInfo.FileSize := TaskStatusInfo.FileSize div (FNeededCount + 1);
                        Inc(TaskStatusInfo.FileSize, FileSize);
                        TaskStatusInfo.FileSize := TaskStatusInfo.FileSize * FNeededCount;
                      end;
                      WriteLog(lsNormal, @sDescription, ['Server FileSize = ' + IntToStr(FileSize)]);
                    end;
                end;

                // Binary Mode change
                FLastCommand := FTP_SetType(ASocket, 'I');
              end;
            end; }
          // Mkdir
          257:
            begin
              if FLastCommand = 'XMKD' then
              begin
                if (FDirList.Count > 0) and (TaskType = ftUpload) then
                begin
                  FMakeDir := FMakeDir + '/' + FDirList[0];
                  FLastCommand := FTP_SetMakeDirectory(ASocket, PAnsiChar(AnsiString(FMakeDir)));
                  FDirList.Delete(0);
                end
                else
                  FLastCommand := FTP_SetChangeDirectory(ASocket, TrgFilePath);
              end;
            end;
          // change directory fail
          501, // Change No Permission
          550: // Not Exist Diractory
            begin
              if FLastCommand = 'CWD' then
              begin
                case TaskType of
                  ftUpload:
                    begin
{                      if FMakeDir <> '' then
                      begin
                        SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoCreateDirectory);
                        WriteLog(lsNormal, @sECannotChangeDirectory, [TaskID, SrcFilePath]);
                      end
                      else }
                      begin
                        FMakeDir := '';
                        FDirList.Clear;
                        ExtractStrings(['/'], [' '], PChar(String(TrgFilePath)), FDirList);

                        FMakeDir := FDirList[0];
                        FLastCommand := FTP_SetMakeDirectory(ASocket, PAnsiChar(AnsiString(FMakeDir)));
                        FDirList.Delete(0);
                      end;
                    end;
                  ftDownload:
                    begin
                      SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_InvalidDirectory);
                      WriteLog(lsNormal, @sECannotChangeDirectory, [TaskID, SrcFilePath]);
//                      CloseSocketInit(ASocket);
                    end;
                end;
              end
              else if FLastCommand = 'XMKD' then
              begin
// 디렉토리 생성 실패 시 에러 처리
                if TaskType = ftUpload then
                begin
                  if FDirList.Count > 0 then
                  begin
                    FMakeDir := FMakeDir + '/' + FDirList[0];
                    FLastCommand := FTP_SetMakeDirectory(ASocket, PAnsiChar(AnsiString(FMakeDir)));
                    FDirList.Delete(0);
                  end
                  else
                  begin
                    FLastCommand := FTP_SetChangeDirectory(ASocket, TrgFilePath);
                  end;
                end
                else
                begin
                  SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoCreateDirectory);
                  WriteLog(lsAbnormal, @sECannotMakeDirectory, [TaskID, TrgFilePath]);

//                  FLastCommand := FTP_SetQuit(ASocket);
//                  CloseSocketInit(ASocket);
                end;
              end
              else if (FLastCommand = 'LIST') and (TaskType = ftUpload) then
              begin
                if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);

                if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);

                FCommandState := csStore;
                FileStatusInfo.CopySize := 0;

                // Binary Mode change
                FLastCommand := FTP_SetType(ASocket, 'I');
              end
              else
              begin
                if FileStatusInfo.Status = fsUserAbort then
                begin
                  case TaskType of
                    ftUpload:
                      begin
                        WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, SrcFileName]);
                      end;
                    ftDownload:
                      begin
                        WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, TrgFileName]);
                      end;
                  end;
                end
                else
                begin
                  SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoGetFileInfo);
                  WriteLog(lsAbnormal, @sEServerFileInfoFailed, [TaskID]);
                end;

                if SF_DebugFlag then
                begin
                  WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_List - Error : %d', [State])]);
//                  WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, BufferList[I]]);
                  WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, CommandBuf]);
                end;

//                if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);

//                if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);

//                FLastCommand := FTP_SetQuit(ASocket);
//                CloseSocketInit(ASocket);
              end;
            end;
          else
            begin
              if FLastCommand = 'QUIT' then
              begin
//                CloseSocketInit(ASocket);
                exit;
              end;

              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                case TaskType of
                  ftUpload:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, SrcFileName]);
                    end;
                  ftDownload:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, TrgFileName]);
                    end;
                end;
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoGetFileInfo);
                WriteLog(lsAbnormal, @sEServerFileInfoFailed, [TaskID]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_List - Error : %d', [State])]);
//                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, BufferList[I]]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, CommandBuf]);
              end;

//              if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);

//              if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);

//              FLastCommand := FTP_SetQuit(ASocket);
//              CloseSocketInit(ASocket);
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_Stor(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, State: Integer;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

      State := FTP_GetState(PAnsiChar(CommandBuf));
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // Log out
          221:
            begin
//              CloseSocketInit(ASocket);
            end;
          // command success
          200:
            begin
              // Type success
              if FLastCommand = 'TYPE' then
              begin
                case ProcessType of
                  ptFTPActive:
                    // FTP Local Server bind, get Local Socket, Port
                    if FTPLocalBind(PAnsiChar(AnsiString(FLocalHostIP)), FLocalHostPort) >= 0 then
                      // FTP Local Port
                      FLastCommand := FTP_SetPort(ASocket, FDataAddr);
                  else
                    FLastCommand := FTP_SetPassive(ASocket);
                end;
              end
              // Port success
              else if FLastCommand = 'PORT' then
              begin
                // FTP Local Socket Listen
                FTPLocalListen(FDataSocket);

                // File Store
                FLastCommand := FTP_SetStor(ASocket, TrgFileName);
              end;
            end;
          // File Send/Recv Start
          150, 125:
            begin
              WriteLog(lsNormal, @sUploadStart, [TaskID, SrcFileName]);
            end;
          // Passive OK
          227:
            begin
              FTPLocalPasvOK(PAnsiChar(CommandBuf));
            end;
          // List success, File Send/Recv Complete
          226:
            begin
              if (FLastCommand = 'STOR') then
              begin
                if FileStatusInfo.CopySize >= FileStatusInfo.FileSize then
                begin
                  SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
                  WriteLog(lsNormal, @sUploadSuccess, [TaskID, SrcFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
                end
                else
                begin
                  SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_UnKnown);
                  WriteLog(lsAbnormal, @sEUploadFailed, [TaskID, SrcFileName]);
                end;

                if FTaskFileInfos^[FFileIndex].ProcessType = ptFTPActive then
                begin
                  CloseSocketInit(FDataSocket);
                end
                else FDataSocket := INVALID_SOCKET;

//                CloseSocketInit(FDataClientSocket);

                CloseSocketInit(ASocket);
                FServerSocket := INVALID_SOCKET;

                if FFileStream <> nil then FreeAndNil(FFileStream);

//                FLastCommand := FTP_SetQuit(ASocket);
//                CloseSocketInit(ASocket);
              end;
            end;
          else
            begin
              if FLastCommand = 'QUIT' then
              begin
//                CloseSocketInit(ASocket);
                exit;
              end;

              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                case TaskType of
                  ftUpload:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, SrcFileName]);
                    end;
                  ftDownload:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, TrgFileName]);
                    end;
                end;
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoGetFileInfo);
                WriteLog(lsAbnormal, @sEServerFileInfoFailed, [TaskID]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_Stor - Error : %d', [State])]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, CommandBuf]);
              end;

              if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);

              if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);

              CloseSocketInit(ASocket);
              FServerSocket := INVALID_SOCKET;

              if FFileStream <> nil then FreeAndNil(FFileStream);

//              FLastCommand := FTP_SetQuit(ASocket);
//              CloseSocketInit(ASocket);
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_Retr(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, C, State: Integer;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

      State := FTP_GetState(PAnsiChar(CommandBuf));
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // command success
          200:
            begin
              // Type success
              if FLastCommand = 'TYPE' then
              begin
                case ProcessType of
                  ptFTPActive:
                    // FTP Local Server bind, get Local Socket, Port
                    if FTPLocalBind(PAnsiChar(AnsiString(FLocalHostIP)), FLocalHostPort) >= 0 then
                      // FTP Local Port
                      FLastCommand := FTP_SetPort(ASocket, FDataAddr);
                  else
                    FLastCommand := FTP_SetPassive(ASocket);
                end;
              end
              // Port success
              else if FLastCommand = 'PORT' then
              begin
                // FTP Local Socket Listen
                FTPLocalListen(FDataSocket);

                FDataRecvComplete := False;
                // File Retrieve
                FLastCommand := FTP_SetRetr(ASocket, SrcFileName);
              end;
            end;
          // File Send/Recv Start
          150, 125:
            begin
              WriteLog(lsNormal, @sDownloadStart, [TaskID, SrcFileName]);
            end;
          // Passive OK
          227:
            begin
              FTPLocalPasvOK(PAnsiChar(CommandBuf));
            end;
          // List success, File Send/Recv Complete
          226:
            begin
              // FTP Server에서는 완료되었으나 Message Queue의 Read Message를 처리한다.
//              while (not FDataRecvComplete) and (not Terminated) do ProcessFTPMessage(FWndHandle);
              C := 0;
              while ((not FDataRecvComplete) and (not Terminated)) and (C < 3) do
              begin
//                      WriteLog(lsAbnormal, @sDescription, ['c = ' + IntToStr(C)]);
//                      WriteLog(lsAbnormal, @sDescription, ['ccc ' + FFileListBuffer]);
                ProcessFTPMessage(FWndHandle);
                Inc(C);
                Sleep(100);
//                      WriteLog(lsAbnormal, @sDescription, ['bbb ' + FFileListBuffer]);
              end;

              // 제주도 2007.06.13
    //            while FTaskFileInfo.FileStatusInfo.CopySize < FTaskFileInfo.FileStatusInfo.FileSize do Application.ProcessMessages;

              if FLastCommand = 'RETR' then
              begin
//                SetTaskFileStatus(FFileIndex, fsProcessing, WMFSuccess);
//                SetTaskStatus(fsProcessing, WMFSuccess);

//                CloseSocketInit(ASocket);
                // 226 무조건 성공으로 처리
//                if FileStatusInfo.CopySize >= FileStatusInfo.FileSize then
//                begin
                  SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
                  WriteLog(lsNormal, @sDownloadSuccess, [TaskID, SrcFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
//                end
//                else
//                begin
//                  SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_UnKnown);
//                  WriteLog(lsAbnormal, @sEDownloadFailed, [TaskID, SrcFileName]);
//                  WriteLog(lsAbnormal, @sDescription, [Format('Transmit Size : %d/%d', [FileStatusInfo.CopySize, FileStatusInfo.FileSize])]);
//                end;

                if FTaskFileInfos^[FFileIndex].ProcessType = ptFTPActive then
                begin
                  CloseSocketInit(FDataSocket);
                end
                else FDataSocket := INVALID_SOCKET;

                CloseSocketInit(FDataClientSocket);

                CloseSocketInit(ASocket);
                FServerSocket := INVALID_SOCKET;

                if FFileStream <> nil then FreeAndNil(FFileStream);
              end;
            end;
          else
            begin
              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                case TaskType of
                  ftUpload:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, SrcFileName]);
                    end;
                  ftDownload:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, TrgFileName]);
                    end;
                end;
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoGetFileInfo);
                WriteLog(lsAbnormal, @sEServerFileInfoFailed, [TaskID]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_Retr - Error : %d', [State])]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, BufferList[I]]);
              end;

              if FDataClientSocket <> INVALID_SOCKET then CloseSocketInit(FDataClientSocket);

              if FDataSocket <> INVALID_SOCKET then CloseSocketInit(FDataSocket);

              CloseSocketInit(ASocket);
              FServerSocket := INVALID_SOCKET;

              if FFileStream <> nil then FreeAndNil(FFileStream);
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_Renm(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, State: Integer;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

      State := FTP_GetState(PAnsiChar(CommandBuf));
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // ready for rnto
          350:
            begin
              // rename from
              if FLastCommand = 'RNFR' then
              begin
                // file rename
                FLastCommand := FTP_SetRnto(ASocket, PAnsiChar(AnsiString(TrgFilePath) + AnsiString(TrgFileName)));
              end;
            end;
          // rename successful
          250:
            begin
              if FLastCommand = 'RNTO' then
              begin
                // rename success
                SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
                WriteLog(lsNormal, @sRenameSuccess, [TaskID, String(SrcFilePath) + String(SrcFileName)]);

//                CloseSocketInit(ASocket);
//                FServerSocket := INVALID_SOCKET;
              end;
            end;
          else
            begin
              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                case TaskType of
                  ftRename:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, String(SrcFilePath) + String(SrcFileName)]);
                    end;
                end;
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoRenameFile);
                WriteLog(lsAbnormal, @sERenameFailed, [TaskID, String(SrcFilePath) + String(SrcFileName)]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_Renm - Error : %d', [State])]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, CommandBuf]);
              end;

//              CloseSocketInit(ASocket);
//              FServerSocket := INVALID_SOCKET;
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_Dele(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, State: Integer;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

      State := FTP_GetState(PAnsiChar(CommandBuf));
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // 요청된 화일행위 success
          250:
            begin
              // directory change success
              if FLastCommand = 'CWD' then
              begin
                // file delete
                FLastCommand := FTP_SetDele(ASocket, SrcFileName);
              end
              else if FLastCommand = 'DELE' then
              begin
                // file delete success
                SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
                WriteLog(lsNormal, @sDeleteFileSuccess, [TaskID, SrcFileName]);

//                CloseSocketInit(ASocket);
//                FServerSocket := INVALID_SOCKET;
              end;
            end;
          else
            begin
              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                case TaskType of
                  ftDelPath:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, SrcFileName]);
                    end;
                end;
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoDeleteFile);
                WriteLog(lsAbnormal, @sEDeleteFileFailed, [TaskID, SrcFileName]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_Dele - Error : %d', [State])]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, CommandBuf]);
              end;

//              CloseSocketInit(ASocket);
//              FServerSocket := INVALID_SOCKET;
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

procedure TWMFTPThread.FTPServerPacketAnalysis_DelPath(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  BufferList: TStringList;
  CommandBuf: AnsiString;
  I, State: Integer;
begin
  BufferList := TStringList.Create;
  try
    ExtractStrings([#0], [' '], PChar(String(ABuffer)), BufferList);
    for I := 0 to BufferList.Count - 1 do
    begin
      CommandBuf := AnsiString(BufferList[I]);
      if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, CommandBuf]);

      State := FTP_GetState(PAnsiChar(CommandBuf));
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
        case State of
          // 요청된 화일행위 success
          250:
            begin
              // directory remove success
              if FLastCommand = 'XRMD' then
              begin
                SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
                WriteLog(lsNormal, @sDeleteFolderSuccess, [TaskID, SrcFilePath]);

//                CloseSocketInit(ASocket);
//                FServerSocket := INVALID_SOCKET;
              end;
            end;
          else
            begin
              // User Cancel
              if FileStatusInfo.Status = fsUserAbort then
              begin
                case TaskType of
                  ftDelPath:
                    begin
                      WriteLog(lsNormal, @sUSerProcessCancel, [TaskID, SrcFilePath]);
                    end;
                end;
              end
              else
              begin
                SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoDeleteFolder);
                WriteLog(lsAbnormal, @sEDeleteFolderFailed, [TaskID, SrcFilePath]);
              end;

              if SF_DebugFlag then
              begin
                WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_DeleteFolder - Error : %d', [State])]);
                WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, CommandBuf]);
              end;

//              CloseSocketInit(ASocket);
//              FServerSocket := INVALID_SOCKET;
            end;
        end;
      end;
    end;
  finally
    BufferList.Free;
  end;
end;

function TWMFTPThread.FTPListParsingWindowsNT(ABuffers: TStringList): TWMFFileInfo;
var
  I, N: Integer;
  YY, MM, DD, HH, MI, SS, MS: Word;
  TwoYear, Century: Word;
  FileName: String;
begin
  FillChar(Result, SizeOf(TWMFFileInfo), #0);

  for I := 0 to ABuffers.Count - 1 do
  begin
    if I in [1] then continue;
    case I of
      0:
        begin
          DecodeDate(Now, YY, MM, DD);
          HH := 0;
          MI := 0;
          SS := 0;
          MS := 0;

          try
            MM := StrToInt(Copy(ABuffers[I], 1, 2));
          except
          end;

          try
            DD := StrToInt(Copy(ABuffers[I], 4, 2));
          except
          end;

          try
            YY := StrToInt(Copy(ABuffers[I], 7, 2));
          except
          end;

          Century := (YearOf(Now) - SysUtils.FormatSettings.TwoDigitYearCenturyWindow) div 100;
          TwoYear := (YearOf(Now) - SysUtils.FormatSettings.TwoDigitYearCenturyWindow) mod 100;
          if (TwoYear > YY) then YY := YY + ((Century + 1) * 100)
          else YY := YY + (Century * 100);

          try
            HH := StrToInt(Copy(ABuffers[1], 1, 2));
          except
          end;

          try
            MI := StrToInt(Copy(ABuffers[1], 4, 2));
          except
          end;

          if Copy(ABuffers[I], 6, 2) = 'PM' then HH := HH + 12;

          Result.FileDate := EncodeDateTime(YY, MM, DD, HH, MI, SS, MS);
        end;
      2:
        begin
          if Pos('DIR', ABuffers[I]) > 0 then
          begin
            Result.IsDirectory  := True;
            Result.FileSize     := 0;
          end
          else
          begin
            Result.IsDirectory := False;

            try
              Result.FileSize := StrToInt64(ABuffers[I]);
            except
              Result.FileSize := 0;
            end;
          end;
        end;
      3:
        begin
          FileName := '';
          for N := 3 to ABuffers.Count - 1 do
          begin
            if N > 3 then FileName := FileName + ' ';
            FileName := FileName + ABuffers[N];
          end;
          StrPCopy(Result.FileName, FileName);
        end;
      else continue;
    end;
  end;
end;

function TWMFTPThread.FTPListParsingUnixL8(ABuffers: TStringList): TWMFFileInfo;
var
  I, N: Integer;
  YY, MM, DD, HH, MI, SS, MS: Word;
  FileName: String;
begin
  FillChar(Result, SizeOf(TWMFFileInfo), #0);

  for I := 0 to ABuffers.Count - 1 do
  begin
//    Writelog(lsAbnormal, @sDescription, [ABuffers[I]]);
    if I in [1, 2, 3, 6, 7] then continue;
    case I of
      0: Result.IsDirectory := Copy(ABuffers[I], 1, 1) = 'd';
      4:
        begin
          try
            Result.FileSize := StrToInt64Def(ABuffers[I], 0);
          except
            Result.FileSize := 0;
          end;
        end;
      5:
        begin
          DecodeDate(Now, YY, MM, DD);
          HH := 0;
          MI := 0;
          SS := 0;
          MS := 0;

          for N := Low(MONTH_NAMES) to High(MONTH_NAMES) do
            if UpperCase(ABuffers[I]) = MONTH_NAMES[N] then
            begin
              MM := N;
              break;
            end;

          try
            DD := StrToIntDef(ABuffers[6], 0);
          except
          end;

          if Pos(':', ABuffers[7]) <= 0 then
            try
              YY := StrToIntDef(ABuffers[7], 0);
            except
            end
          else
          begin
            try
              HH := StrToIntDef(Copy(ABuffers[7], 1, 2), 0);
            except
            end;
            try
              MI := StrToIntDef(Copy(ABuffers[7], 4, 2), 0);
            except
            end;
            try
              SS := StrToIntDef(Copy(ABuffers[7], 7, 2), 0);
            except
            end;
{            try
              HH := StrToInt(Copy(ABuffers[7], 1, Pos(':', ABuffers[7]) - 1));
            except
            end;
            try
              MI := StrToInt(Copy(ABuffers[7], Pos(':', ABuffers[7]) + 1, MaxInt));
            except
            end;  }
          end;

          Result.FileDate := EncodeDateTime(YY, MM, DD, HH, MI, SS, MS);
        end;
      8:
        begin
          FileName := '';
          for N := 8 to ABuffers.Count - 1 do
          begin
            if N > 8 then FileName := FileName + ' ';
            FileName := FileName + ABuffers[N];
          end;
          StrPCopy(Result.FileName, FileName);
        end;
      else continue;
    end;
  end;
end;

procedure TWMFTPThread.SetFTPFileList;
var
  I, C, D: Integer;
  FileNameList, FileDesc: TStringList;
  Year, Month, Day, Hour, Min, Sec, Msec: Word;
  FileStr: String;
  FileStrLen: Integer;
begin
  FileNameList := TStringList.Create;
  try
    Writelog(lsNormal, @sDescription, ['List = ' + FFileListBuffer]);
    ExtractStrings([#0], [' '], PChar(FFileListBuffer), FileNameList);
    // 파일정보가 이닌것 은 삭제 처리
    for I := FileNameList.Count - 1 downto 0 do
    begin
      FileStr := FileNameList[I];
      FileStrLen := Length(FileStr);
      if (FileStrLen < 0) or
         ((FileStrLen > 0) and not (FileStr[1] in ['-', 'd', '0', '1'])) then
      begin
        FileNameList.Delete(I);
      end;
    end;

    SetLength(FFileInfos, FileNameList.Count);

    if FileNameList.Count <= 0 then exit;

    for I := 0 to FileNameList.Count - 1 do
    begin
      FileDesc := TStringList.Create;
      try
        ExtractStrings([' '], [' '], PChar(FileNameList[I]), FileDesc);
        if (FileNameList[I][1] in ['-', 'd']) then
          FFileInfos[I] := FTPListParsingUnixL8(FileDesc)
        else
          FFileInfos[I] := FTPListParsingWindowsNT(FileDesc);
      finally
        FileDesc.Free;
      end;
    end;

//    FPListInfo^.FileNum := FileNameList.Count;
//    CopyMemory(FPListInfo^.PFileInfo, @FFileInfos, SizeOf(TWMFAryFileInfos));
  finally
    FileNameList.Free;
  end;
end;

function TWMFTPThread.FTPLocalPasvOK(ABuffer: String): Integer;
var
  HostIP: array[0..3] of Byte;
  HostPort: array[0..1] of Byte;
  Temp: String;
  P1, P2: Integer;
  AA: TStringList;
begin
//              ShowMessage(BufferList[I]);
  P1 := Pos('(', ABuffer);
  P2 := Pos(')', ABuffer);
  Temp := Copy(ABuffer, P1 + 1, P2 - P1 - 1);
//              ShowMessage(Temp);
  AA := TStringList.Create;
  try
    ExtractStrings([','], [' '], PChar(Temp), AA);
    HostIP[0] := Byte(StrToInt(AA[0]));
    HostIP[1] := Byte(StrToInt(AA[1]));
    HostIP[2] := Byte(StrToInt(AA[2]));
    HostIP[3] := Byte(StrToInt(AA[3]));
    HostPort[0] := Byte(StrToInt(AA[4]));
    HostPort[1] := Byte(StrToInt(AA[5]));

  finally
    AA.Free;
  end;
  CopyMemory(@FDataAddr.sin_addr.S_addr, @HostIP, SizeOf(HostIP));
  CopyMemory(@FDataAddr.sin_Port, @HostPort, SizeOf(HostPort));

  FDataAddr.sin_family := AF_INET;
  Result := FTPLocalPasvConnect(FDataAddr);
end;

function TWMFTPThread.FTPLocalPasvConnect(ASockAddrIn: TSockAddrIn): Integer;
var
//  Addr: TSockAddrIn;
  Socket: TSocket;
begin
  Result := -1;
  FDataSocket := INVALID_SOCKET;

  Result := SOCKET_ERROR;

  // FTP Local Server socket open;
  Socket := SocketInit(AF_INET, SOCK_STREAM, IPPROTO_IP);
  if Socket = INVALID_SOCKET then exit;

//ShowMessage(IntToStr(nSocket));//  ShowMessage('1');
  // FTP Local Server socket async
  case FTaskInfo.TaskType of
    ftUpload,
    ftDelete,
    ftDelPath : if AsyncSelectInit(Socket, FWndHandle, WM_FTPLOCALMESSAGE, FD_CLOSE or FD_READ or FD_WRITE or FD_CONNECT) = SOCKET_ERROR then exit;
    ftDownload : if AsyncSelectInit(Socket, FWndHandle, WM_FTPLOCALMESSAGE, FD_CLOSE or FD_READ or FD_CONNECT) = SOCKET_ERROR then exit;
  end;

  if ConnectInit(Socket, ASockAddrIn, Sizeof(ASockAddrIn)) = SOCKET_ERROR then
    if SF_LastError <> WSAEWOULDBLOCK then
    begin
      SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_ConnectFailed);
      exit;
    end;

  // 2015-06-18 start, sb lee
  // Passive일 경우에는 DataClientSocket와 DataSocket을 같은 걸 사용함
//  FDataSocket := Socket;
  // end, sb lee

  FDataAddr   := ASockAddrIn;

  Result := 0;
end;

function TWMFTPThread.FTPLocalBind(AHostIP: PAnsiChar; AHostPort: Integer): Integer;
var
  Addr: TSockAddrIn;
  Socket: TSocket;
  Len: Integer;
begin
  Result := -1;
  FDataSocket := INVALID_SOCKET;

  // FTP Local Server socket open;
  Socket := SocketInit(AF_INET, SOCK_STREAM, IPPROTO_IP);
  if Socket = INVALID_SOCKET then exit;

  Addr.sin_family      := AF_INET;
  Addr.sin_addr.s_addr := inet_addr(AHostIP);
//  Addr.sin_port        := htons(0);
  Addr.sin_port        := 0;

  // FTP Local Server socket binding
  if BindInit(Socket, Addr, sizeof(Addr)) = SOCKET_ERROR then exit;

  // FTP Local Server socket async
  case FTaskInfo.TaskType of
    ftUpload,
    ftDelete,
    ftDelPath : if AsyncSelectInit(Socket, FWndHandle, WM_FTPLOCALMESSAGE, FD_CLOSE or FD_READ or FD_WRITE or FD_ACCEPT) = SOCKET_ERROR then exit;
    ftDownload : if AsyncSelectInit(Socket, FWndHandle, WM_FTPLOCALMESSAGE, FD_CLOSE or FD_READ or FD_ACCEPT) = SOCKET_ERROR then exit;
  end;
//  if AsyncSelectInit(Socket, Handle, WM_FTPLOCALMESSAGE, FD_READ or FD_WRITE or FD_ACCEPT) = SOCKET_ERROR then exit;

  Len := SizeOf(TSockAddrIn);
  getsockname(Socket, Addr, Len);

  FDataSocket := Socket;
  FDataAddr   := Addr;

  Result := 0;
end;

function TWMFTPThread.FTPLocalListen(var ASocket: TSocket): Integer;
begin
  // FTP Local Server socket Listening...
  Result := -1;
  if ListenInit(ASocket, SOMAXCONN) = SOCKET_ERROR then exit;
  Result := 0;
end;

procedure TWMFTPThread.FTPLocalConnect(var ASocket: TSocket);
var
  ClientSocket: TSocket;
  Addr: TSockAddrIn;
  Len: Integer;
begin
  FDataClientSocket := INVALID_SOCKET;

  Len := SizeOf(TSockAddrIn);
  ClientSocket := ASocket;
  if ClientSocket = INVALID_SOCKET then exit;

  FDataClientSocket := ClientSocket;

  if FCommandState in [csSize] then
  begin
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
                FFileListBuffer := '';
                FDataRecvComplete := False;
                case TaskType of
                  ftUpload: FLastCommand := FTP_SetList(FServerSocket, TrgFileName);
                  ftDownload: FLastCommand := FTP_SetList(FServerSocket, SrcFileName);
                end;
      end;
  end
  else if FCommandState in [csStore, csAppend, csRetrieve] then
  begin
      with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
      begin
    case FTaskInfo.TaskType of
      // UpLoad
      ftUpload: FLastCommand := FTP_SetStor(FServerSocket, TrgFileName);
      // DownLoad
      ftDownload: FLastCommand := FTP_SetRetr(FServerSocket, SrcFileName);
    end;
    end;
//    exit;


    case FTaskInfo.TaskType of
      // UpLoad
      ftUpload: FTPFileSend(ClientSocket);
      // DownLoad
      ftDownload: FTPFileRecv(ClientSocket);
      else
      begin
//        CloseSocketInit(ClientSocket);
      end;
    end;

    // FD_WRITE의 경우는 최초 Connect시 한번 발생 후 Send시 WSAEWOULDBLOCK 경우 호출되므로
    // 최초에 접속된 후에는 바로 send를 호출한다.
{    case FTaskInfo.TaskType of
      // UpLoad
      ftUpload: FTPLocalWrite(ClientSocket);
      ftDownload: FTPLocalRead(ClientSocket);
    end; }
  end;
end;

procedure TWMFTPThread.FTPLocalAccept(var ASocket: TSocket);
var
  ClientSocket: TSocket;
  Addr: TSockAddrIn;
  Len: Integer;
begin
  FDataClientSocket := INVALID_SOCKET;

  Len := SizeOf(TSockAddrIn);
  ClientSocket := AcceptInit(ASocket, @Addr, @Len);
  if ClientSocket = INVALID_SOCKET then exit;

  FDataClientSocket := ClientSocket;

  if FCommandState in [csStore, csAppend, csRetrieve] then
  begin
    case FTaskInfo.TaskType of
      // UpLoad
      ftUpload: FTPFileSend(ClientSocket);
      // DownLoad
      ftDownload: FTPFileRecv(ClientSocket);
      else
      begin
//        CloseSocketInit(ClientSocket);
      end;
    end;

    // FD_WRITE의 경우는 최초 Connect시 한번 발생 후 Send시 WSAEWOULDBLOCK 경우 호출되므로
    // 최초에 접속된 후에는 바로 send를 호출한다.
{    case FTaskInfo.TaskType of
      // UpLoad
      ftUpload: FTPLocalWrite(ClientSocket);
      ftDownload: FTPLocalRead(ClientSocket);
    end; }
  end;
end;

procedure TWMFTPThread.FTPLocalRead(var ASocket: TSocket);
var
  Buffer: PAnsiChar;
//  WriteBuf: array[0..819200 - 1] of Char;
  WriteSize, PacketSize, RecvSize, AddingSize, Len: Integer;
begin
  // Receive packet size checking
//  ioctlSocket(ASocket, FIONREAD, LongInt(PacketSize));
//  WriteLog(lsAbnormal, @sDescription, ['FTPLocalRead']);

  GetMem(Buffer, FTPBufferSize);
  try
  case FCommandState of
    csSize:
      begin
      //  WriteLog(lsAbnormal, @sDescription, ['PacketSize Size = ' + InttoStr(PacketSize)]);

        while (not Terminated)  do
        begin
{        ioctlSocket(ASocket, FIONREAD, LongInt(PacketSize));
        if PacketSize <= 0 then break;
          FillChar(Buffer^, FTPBufferSize, #0); }
          RecvSize := RecvInit(ASocket, Buffer, FTPBufferSize, 0);
        //  WriteLog(lsNormal, @sDescription, [Buffer]);
      //    WriteLog(lsNormal, @sDescription, ['RecvSize = ' + IntToStr(RecvSize)]);

          if RecvSize = SOCKET_ERROR then
          begin
            if SF_LastError <> WSAEWOULDBLOCK then
            begin
              if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, [Format('FTPLocalRead - Error : %d', [SF_LastError])]);
//              CloseSocketInit(ASocket);
//              FDataClientSocket := INVALID_SOCKET;
            end;
            break;
          end
          else if RecvSize <= 0 then break;

          if RecvSize > 0 then
          begin
            Dec(PacketSize, RecvSize);
            FFileListBuffer := FFileListBuffer + Copy(String(Buffer), 1, RecvSize);
          end;
        end;

{        if FTaskFileInfos^[FFileIndex].ProcessType = ptFTPPassive then
        begin
          CloseSocket(FDataSocket);
          FDataSocket := INVALID_SOCKET;
        end; }

{        FillChar(Buffer, SizeOf(Buffer), #0);
//  WriteLog(lsAbnormal, @sDescription, ['111']);
        RecvSize := RecvInit(ASocket, Buffer, SizeOf(Buffer), 0);
//  WriteLog(lsAbnormal, @sDescription, ['RecvSize = ' + InttoStr(RecvSize)]);

        if RecvSize = SOCKET_ERROR then
        begin
          if SF_LastError <> WSAEWOULDBLOCK then
          begin
            if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, [Format('FTPLocalRead - Error : %d', [SF_LastError])]);
            CloseSocketInit(ASocket);
            FDataClientSocket := INVALID_SOCKET;
          end;
//  WriteLog(lsAbnormal, @sDescription, ['SOCKET_ERROR']);
          exit;
        end;

//  WriteLog(lsAbnormal, @sDescription, ['222']);
        if RecvSize > 0 then
        begin
          Dec(PacketSize, RecvSize);
          FFileListBuffer := FFileListBuffer + String(Buffer);
        end;
//  WriteLog(lsAbnormal, @sDescription, ['333']);  }
      end;
    csRetrieve:
      begin
//        while (FTaskFileInfos^[FFileIndex].FileStatusInfo.CopySize < FTaskFileInfos^[FFileIndex].FileStatusInfo.FileSize) and (not Terminated)  do
        while (not Terminated)  do
        begin
{        ioctlSocket(ASocket, FIONREAD, LongInt(PacketSize));
        if PacketSize <= 0 then
        begin
//          WriteLog(lsAbnormal, @sDescription, ['PacketSize = 0']);
          break;
        end; }
//          FillChar(Buffer^, FTPBufferSize, #0);
          RecvSize := RecvInit(ASocket, Buffer, FTPBufferSize, 0);
        //  WriteLog(lsNormal, @sDescription, [Buffer]);
//          WriteLog(lsNormal, @sDescription, ['RecvSize = ' + IntToStr(RecvSize)]);

          if RecvSize = SOCKET_ERROR then
          begin
            if SF_LastError <> WSAEWOULDBLOCK then
            begin
              SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_UnKnown);
              if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, [Format('FTPLocalRead - Error : %d', [SF_LastError])]);

//              CloseSocketInit(ASocket);
//              FDataClientSocket := INVALID_SOCKET;
            end;
            break;
          end
          else if RecvSize <= 0 then
          begin
            FreeAndNil(FFileStream);

            // K2 Size를 제대로 구하지 못하는 버그로 인해 파일사이즈 조정
            with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
            begin
              TaskStatusInfo.FileSize := TaskStatusInfo.FileSize - FileStatusInfo.FileSize + FileStatusInfo.CopySize;
              FileStatusInfo.FileSize := FileStatusInfo.CopySize;
              WriteLog(lsNormal, @sDownloadSuccess, [TaskID, SrcFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
            end;

            SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);

            CloseSocketInit(ASocket);
            CloseSocketInit(FDataClientSocket);
            CloseSocketInit(FServerSocket);
            FDataClientSocket := INVALID_SOCKET;
            FServerSocket := INVALID_SOCKET;

            Terminate;
            exit;
          end;

          if RecvSize > 0 then
          begin
//            Dec(PacketSize, RecvSize);
            if FCommandState = csRetrieve then
            begin
              WriteSize := 0;
              if FFileStream <> nil then
              begin
            //     WriteLog(lsAbnormal, @sDescription, ['Position Size = ' + InttoStr(FFileStream.Position)]);
            //     WriteLog(lsAbnormal, @sDescription, ['File Size = ' + InttoStr(FFileStream.Size)]);
//                CopyMemory(@WriteBuf, @Buffer, SizeOf(Buffer));
                FFileStream.Write(Buffer^, RecvSize);

                with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
                begin
                  Inc(FileStatusInfo.CopySize, RecvSize);
                  Inc(TaskStatusInfo.CopySize, RecvSize);


          //                   WriteLog(lsNormal, @sDescription, ['FTPLocalRead - ' + IntToStr(FTaskFileInfo.CopySize)]);

//---2010.10.08
                  if FileStatusInfo.CopySize >= FileStatusInfo.FileSize then
                  begin
{                    SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
                    WriteLog(lsNormal, @sDownloadSuccess, [TaskID, SrcFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
                    if ProcessType = ptFTPActive then CloseSocketInit(FDataSocket)
                    else FDataSocket := INVALID_SOCKET;

                    CloseSocketInit(FDataClientSocket);

                    CloseSocketInit(FServerSocket);
                    FServerSocket := INVALID_SOCKET;

                    if FFileStream <> nil then FreeAndNil(FFileStream); }
                  end;
//---2010.10.08
                  if TaskStatusInfo.CopySize >= FileStatusInfo.FileSize then
                  begin
        //    WriteLog(lsNormal, @sDescription, ['FileSize = ' + IntToStr(FFTPThread.FTaskFileInfo.FileSize)]);
        //    WriteLog(lsNormal, @sDescription, ['CopySize = ' + IntToStr(FFTPThread.FTaskFileInfo.CopySize)]);
        //            SetTaskStatus(fsCompleted, WMFSuccess);
        //            WriteLog(lsNormal, @sDownloadSuccess, [FFTPThread.FTaskID, FFTPThread.FTaskFileInfo.SrcFileName]);
      //              CloseSocketInit(ASocket);
      {              FDataClientSocket := INVALID_SOCKET;
                    FreeAndNil(FFileStream); }
                  end;
                end;
              end;
            end;
          end;
        end;
{        if FTaskFileInfos^[FFileIndex].ProcessType = ptFTPPassive then
        begin
          CloseSocket(FDataSocket);
          FDataSocket := INVALID_SOCKET;
        end; }

{        with FTaskInfo, FTaskFileInfos^[FFileIndex] do
        if FileStatusInfo.CopySize >= FileStatusInfo.FileSize then
        begin
          TaskStatusInfo.FileSize := TaskStatusInfo.FileSize - FileStatusInfo.FileSize + FileStatusInfo.CopySize;
          FileStatusInfo.FileSize := FileStatusInfo.CopySize;
        end; }
      end;
  end;
  finally
  FreeMem(Buffer);
  end;
end;

procedure TWMFTPThread.FTPLocalWrite(var ASocket: TSocket);
var
  Buffer: PAnsiChar;
  ReadSize, SendSize: Int64;
begin
//    WriteLog(lsNormal, @sDescription, ['FileSize = ' + IntToStr(FFileStream.Size)]);
//    WriteLog(lsNormal, @sDescription, ['CopySize = ' + IntToStr(FFileStream.Position)]);
  if FCommandState = csSize then
  begin
    exit;//  CloseSocketInit(ASocket);
  end;

  if FFileStream <> nil then
  begin
    GetMem(Buffer, FTPBufferSize);
    try
    while (FFileStream.Position < FFileStream.Size) and (not Terminated)  do
    begin
      FillChar(Buffer^, FTPBufferSize, #0);
      ReadSize := FFileStream.Read(Buffer^, FTPBufferSize);

      SendSize := SendInit(ASocket, Buffer, ReadSize, 0);

      if SendSize = SOCKET_ERROR then
      begin
        FFileStream.Position := FFileStream.Position - ReadSize;
        if SF_LastError <> WSAEWOULDBLOCK then
        begin
          SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_UnKnown);
          if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, [Format('FTPLocalWrite - Error : %d', [SF_LastError])]);

          CloseSocketInit(ASocket);
          FDataClientSocket := INVALID_SOCKET;
        end;
        break;
      end;

      // 실 전송크기가 없으면 화일 포인터 위치 조정
      if (SendSize >= 0) and (SendSize <> ReadSize) then
      begin
//    WriteLog(lsNormal, @sDescription, ['ReadSize = ' + IntToStr(ReadSize) + ' SendSize = ' + IntToStr(SendSize)]);
        FFileStream.Position := FFileStream.Position - (ReadSize - SendSize);
      end
      else
      begin
        with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
        begin
          Inc(FileStatusInfo.CopySize, SendSize);
          Inc(TaskStatusInfo.CopySize, SendSize);
        end;
      end;
    end;

    // File 전송 완료
    if FFileStream.Position >= FFileStream.Size then
    begin
      CloseSocketInit(ASocket);
      FDataClientSocket := INVALID_SOCKET;
//--2010.10.08 -- 주석으로 처리한 이유는 업로드 시 226이 발생되지 않기 때문임(2011.11.04)
{      with FTaskInfo, FTaskFileInfos^[FFileIndex] do
      begin
        SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
        WriteLog(lsNormal, @sUploadSuccess, [TaskID, SrcFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);

        if ProcessType <> ptFTPActive then FDataSocket := INVALID_SOCKET;

  //    CloseSocketInit(FDataClientSocket);

        CloseSocketInit(FServerSocket);
        FServerSocket := INVALID_SOCKET;
      end;  }
//--2010.10.08

//      CloseSocketInit(FDataClientSocket); //kimnamkyu

{      CloseSocketInit(FServerSocket); //kimnamkyu  }

      FreeAndNil(FFileStream);

{      SetTaskFileStatus(FFileIndex, fsCompleted, WMFSuccess);
      with FTaskInfo, FTaskFileInfos^[FFileIndex] do
      begin
        WriteLog(lsNormal, @sUploadSuccess, [TaskID, SrcFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
      end; }
      //kimnamkyu
{      SetTaskStatus(fsCompleted, WMFSuccess);
      WriteLog(lsNormal, @sUploadSuccess, [FTaskID, FTaskFileInfo.SrcFileName]);
      CloseSocketInit(Socket);
      CloseSocketInit(FDataSocket); }
//      FFileStream.Free;
    end;
    finally
      FreeMem(Buffer);
    end;
  end;
end;

function TWMFTPThread.FTPFileSend(var ASocket: TSocket): Integer;
var
  FilePath, FileName: String;
begin
  Result := -1;
  with FTaskFileInfos^[FFileIndex] do
  begin
    try
      FilePath := StringReplace(String(SrcFilePath), '/', '\', [rfReplaceAll]);
      FileName := TPath.Combine(FilePath, String(SrcFileName));
//      FileName := String(SrcFilePath) + String(SrcFileName);
      FFileStream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    except
      SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoFileOpen);
      WriteLog(lsAbnormal, @sEFileOpen, [FileName]);
      if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, ['FTPFileSend - Error']);

      CloseSocketInit(ASocket);
      FDataClientSocket := INVALID_SOCKET;
      exit;
    end;
//      WriteLog(lsAbnormal, @sDescription, ['111']);

{    // Upload시에는 화일 Size를 Client Local에서 구한다.
    FileSize := FFileStream.Size;
    Inc(FFTPThread.FTaskStatusInfo.TaskFileSize, FileSize);
    WriteLog(lsNormal, @sDescription, ['Local FileSize = ' + IntToStr(FileSize)]);  }

    // 전송할 화일의 위치를 Destnation의 CopySize로 정한다.
//    FFileStream.Position := CopySize;
  end;
  Result := 0;
end;

function TWMFTPThread.FTPFileRecv(var ASocket: TSocket): Integer;
var
  I: Integer;
  FilePath, FileName: String;
begin
  Result := -1;
  with FTaskFileInfos^[FFileIndex] do
  begin
    try
      FilePath := StringReplace(String(TrgFilePath), '/', '\', [rfReplaceAll]);
      FileName := TPath.Combine(FilePath, String(TrgFileName));
      if not DirectoryExists(FilePath) then ForceDirectories(FilePath);
      FFileStream := TFileStream.Create(FileName, fmCreate or fmOpenWrite or fmShareDenyNone);
    except
      SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoFileCreate);
      WriteLog(lsAbnormal, @sEFileCreate, [FileName]);
      if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, ['FTPFileRecv - Error']);

      CloseSocketInit(ASocket);
      FDataClientSocket := INVALID_SOCKET;
      exit;
    end;
  end;

  // 현재 화일의 위치를 CopySize로 설정함
//  FFileStream.Position := FTRItem^.CopySize;

  Result := 0;
end;

function TWMFTPThread.GetFileSize(FileName: String): Int64;
var
  FS: TFileStream;
begin
  Result := -1;
  try
    FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      Result := FS.Size;
    finally
      FS.Free;
    end;
  except
    SetTaskStatus(fsErrorAbort, WMFError_NoFileOpen);
    WriteLog(lsAbnormal, @sEFileOpen, [FileName]);
  end;
end;

function TWMFTPThread.FileCopy(ASrcFileName, ADstFileName: String): Boolean;
var
  SrcFS, DstFS: TFileStream;
  Buffer: array[0..8191] of Char;
  ReadLen, WriteLen: Integer;
begin
  WriteLog(lsNormal, @sFileCopyStart, [ASrcFileName, ADstFileName]);
  Result := False;

  with FTaskInfo^, FTaskFileInfos^[FFileIndex] do
  begin
    SrcFS := TFileStream.Create(ASrcFileName, fmOpenRead or fmShareDenyNone);
    try
      try
        DstFS := TFileStream.Create(ADstFileName, fmCreate or fmOpenWrite or fmShareDenyNone);
        try
          DstFS.Size := 0;
          DstFS.Position := 0;
          while (SrcFS.Size > SrcFS.Position) and (not Terminated)  do
          begin
            FillChar(Buffer, SizeOf(Buffer), #0);
            ReadLen := SrcFS.Read(Buffer, SizeOf(Buffer));
            WriteLen := DstFS.Write(Buffer, ReadLen);

            Inc(FileStatusInfo.CopySize, WriteLen);
            Inc(TaskStatusInfo.CopySize, WriteLen);
          end;
        finally
          DstFS.Free;
          WriteLog(lsNormal, @sFileCopySuccess, [ASrcFileName, ADstFileName]);
          Result := True;
        end;
      except
        SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoFileCreate);
        WriteLog(lsAbnormal, @sEFileCreate, [ADstFileName]);
      end;
    finally
      SrcFS.Free;
    end;
  end;
end;

function TWMFTPThread.FileDelete(AFileName: String): Boolean;
begin
  Result := False;

  if DeleteFile(AFileName) then
  begin
    WriteLog(lsNormal, @sDeleteFileSuccess, [FTaskInfo.TaskID, AFileName]);
    Result := True;
  end
  else
  begin
    SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoDeleteFile);
    WriteLog(lsAbnormal, @sEDeleteFileFailed, [FTaskInfo.TaskID, AFileName]);
  end;
end;

function TWMFTPThread.FolderDelete(AFilePath: String): Boolean;

  function DelTree(DirName: String): Boolean;
  {
  Completely deletes a directory regardless
  of whether the directory is filled or has
  subdirectories. No confirmation is requested
  so be careful. If the operation is successful
  then True is returned, False otherwise
  }
  var
    SHFileOpStruct : TSHFileOpStruct;
    DirBuf : array [0..255] of char;
  begin
    try
      Fillchar(SHFileOpStruct,Sizeof(SHFileOpStruct),0);
      FillChar(DirBuf, Sizeof(DirBuf), 0 );
      StrPCopy(DirBuf, DirName);
      with SHFileOpStruct do
      begin
        Wnd := 0;
        pFrom := @DirBuf;
        wFunc := FO_DELETE;
        fFlags := FOF_ALLOWUNDO;
        fFlags := fFlags or FOF_NOCONFIRMATION;
        fFlags := fFlags or FOF_SILENT;
      end;
      Result := (SHFileOperation(SHFileOpStruct) = 0);
    except
      Result := False;
    end;
  end;
begin
  Result := False;

  if DelTree(AFilePath) then
  begin
    WriteLog(lsNormal, @sDeleteFolderSuccess, [AFilePath]);
    Result := True;
  end
  else
  begin
    SetTaskFileStatus(FFileIndex, fsErrorAbort, WMFError_NoDeleteFolder);
    WriteLog(lsAbnormal, @sEDeleteFolderFailed, [AFilePath]);
  end;
end;

procedure TWMFTPThread.StreamTaskStart(AIndex: Integer);
var
  SFilePath, SFileName: String;
  TFilePath, TFileName: String;
  FileSize: Int64;
begin
  SetTaskFileStatus(AIndex, fsReady, WMFSuccess);
  with FTaskInfo^, FTaskFileInfos^[AIndex] do
  begin
    SFilePath := StringReplace(SrcFilePath, '/', '\', [rfReplaceAll]);
    SFileName := StringReplace(SrcFileName, '/', '\', [rfReplaceAll]);

    TFilePath := StringReplace(TrgFilePath, '/', '\', [rfReplaceAll]);
    TFileName := StringReplace(TrgFileName, '/', '\', [rfReplaceAll]);

    if TaskType in [ftUpload, ftDownload] then
    begin
      if not FileExists(SFilePath + SFileName) then
      begin
        WriteLog(lsAbnormal, @sENotExist, [TaskID, SFilePath + SFileName]);
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_NoGetFileInfo);
        exit;
      end;

      if TaskType = ftDownload then
      begin
        FileSize := GetFileSize(SFilePath + SFileName);
        if TaskStatusInfo.Status in [fsErrorAbort, fsUserAbort] then exit;

        FileStatusInfo.FileSize := FileSize;
        Inc(TaskStatusInfo.FileSize, FileSize);
        WriteLog(lsNormal, @sDescription, ['Server FileSize = ' + IntToStr(FileStatusInfo.FileSize)]);
      end;
      SetTaskFileStatus(AIndex, fsProcessing, WMFSuccess);

      // Target Directory 생성
      try
        if not DirectoryExists(TFilePath) then ForceDirectories(TFilePath);
      except
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_NoCreateDirectory);
        WriteLog(lsAbnormal, @sENotCreateDirectory, [TFilePath]);
        exit;
      end;

      // Copy
      if FileCopy(SFilePath + SFileName, TFilePath + TFileName) then
      begin
        SetTaskFileStatus(AIndex, fsCompleted, WMFSuccess);
        case TaskType of
          ftUpload: WriteLog(lsNormal, @sUploadSuccess, [TaskID, SFilePath + SFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
          ftDownload: WriteLog(lsNormal, @sDownloadSuccess, [TaskID, TFilePath + TFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
        end;
      end
      else
      begin
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_UnKnown);
        case TaskType of
          ftUpload: WriteLog(lsNormal, @sEUploadFailed, [TaskID, SFilePath + SFileName]);
          ftDownload: WriteLog(lsNormal, @sEDownloadFailed, [TaskID, TFilePath + TFileName]);
        end;
      end;
    end
    else if TaskType in [ftMove] then
    begin
      if not FileExists(SFilePath + SFileName) then
      begin
        WriteLog(lsAbnormal, @sENotExist, [TaskID, SFilePath + SFileName]);
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_NoGetFileInfo);
        exit;
      end;

      // Target Directory 생성
      try
        if not DirectoryExists(TFilePath) then ForceDirectories(TFilePath);
      except
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_NoCreateDirectory);
        WriteLog(lsAbnormal, @sENotCreateDirectory, [TFilePath]);
        exit;
      end;

      // Move
      if MoveFile(PWideChar(SFilePath + SFileName), PWideChar(TFilePath + TFileName)) then
      begin
        SetTaskFileStatus(AIndex, fsCompleted, WMFSuccess);
        case TaskType of
          ftMove:
            begin
              WriteLog(lsNormal, @sDeleteFileSuccess, [TaskID, SFilePath + SFileName]);
              WriteLog(lsNormal, @sMoveSuccess, [TaskID, TFilePath + TFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
            end;
        end;
      end
      else
      begin
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_UnKnown);
        case TaskType of
          ftMove: WriteLog(lsNormal, @sEMoveFailed, [TaskID, TFilePath + TFileName, FileStatusInfo.FileSize, FileStatusInfo.CopySize]);
        end;
      end;
    end
    else if TaskType in [ftDelete] then
    begin
      if FileDelete(SFilePath + SFileName) then
      begin
        SetTaskFileStatus(AIndex, fsCompleted, WMFSuccess);
        WriteLog(lsNormal, @sDeleteFileSuccess, [TaskID, SFilePath + SFileName]);
      end
      else
      begin
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_UnKnown);
        WriteLog(lsNormal, @sEDeleteFileFailed, [TaskID, SFilePath + SFileName]);
      end;
    end
    else if TaskType in [ftDelPath] then
    begin
      if FolderDelete(SrcFilePath) then
      begin
        SetTaskFileStatus(AIndex, fsCompleted, WMFSuccess);
        WriteLog(lsNormal, @sDeleteFolderSuccess, [TaskID, SFilePath]);
      end
      else
      begin
        SetTaskFileStatus(AIndex, fsErrorAbort, WMFError_UnKnown);
        WriteLog(lsNormal, @sEDeleteFolderFailed, [TaskID, SFilePath]);
      end;
    end;
  end;
end;

// TTaskStatusThread
constructor TTaskStatusThread.Create(AFTPThread: TWMFTPThread);
begin
//  FCriticalSection := TCriticalSection.Create;

  FFTPThread := AFTPThread;

  FElapsedSecond := 0;

  FreeOnTerminate := True;
  inherited Create(True);
end;

destructor TTaskStatusThread.Destroy;
begin
//  FCriticalSection.Free;
  inherited Destroy;
end;

procedure TTaskStatusThread.Execute;
begin
  { Place thread code here }
  while not Terminated do
  begin
    DoControl;
    Sleep(1000);
  end;
end;

procedure TTaskStatusThread.DoControl;
begin
//  FCriticalSection.Enter;
  try
    if FFTPThread = nil then exit;

    with FFTPThread.FTaskInfo^ do
    begin
      with TaskStatusInfo do
      begin
        if FElapsedSecond = 0 then Speed := 0
        else
          try
            Speed := Trunc(CopySize / FElapsedSecond);
          except
            Speed := 0;
          end;

        Process := Trunc(CopySize / FileSize * 100);

        if Speed <> 0 then
          try
            TimeNeeded := Trunc((FileSize - CopySize) / Speed);
          except
            TimeNeeded := 0;
          end
        else TimeNeeded := 0;

        if TimeNeeded < 0 then TimeNeeded := 0;
      end;

      if Assigned(WMFTaskStatusCallBackProc) then WMFTaskStatusCallBackProc(TaskID, TaskStatusInfo);
    end;
    Inc(FElapsedSecond, 1);
  finally
//    FCriticalSection.Leave;
  end;
end;

// TTaskFileStatusThread
constructor TTaskFileStatusThread.Create(AFTPThread: TWMFTPThread);
begin
//  FCriticalSection := TCriticalSection.Create;

  FFTPThread := AFTPThread;

  FElapsedSecond := 0;

  FreeOnTerminate := True;
  inherited Create(True);
end;

destructor TTaskFileStatusThread.Destroy;
begin
//  FCriticalSection.Free;
  inherited Destroy;
end;

procedure TTaskFileStatusThread.Execute;
begin
  { Place thread code here }
  while not Terminated do
  begin
    DoControl;
    Sleep(1000);
  end;
end;

procedure TTaskFileStatusThread.DoControl;
begin
//  FCriticalSection.Enter;
  try
    if FFTPThread <> nil then
    begin
      with FFTPThread do
      begin
        with FTaskFileInfos^[FFileIndex].FileStatusInfo do
        begin
          if FElapsedSecond = 0 then Speed := 0
          else
            try
              Speed := Trunc(CopySize / FElapsedSecond);
            except
              Speed := 0;
            end;

          Process := Trunc(CopySize / FileSize * 100);

          if Speed <> 0 then
            try
              TimeNeeded := Trunc((FileSize - CopySize) / Speed);
            except
              TimeNeeded := 0;
            end
          else TimeNeeded := 0;

          if TimeNeeded < 0 then TimeNeeded := 0;
        end;
//        if Assigned(WMFTaskFileStatusCallBackProc) then WMFTaskFileStatusCallBackProc(FTaskInfo.TaskID, FFileIndex, FTaskFileInfos^[FFileIndex].FileStatusInfo);
      end;
    end;
    Inc(FElapsedSecond, 1);
  finally
//    FCriticalSection.Leave;
  end;
end;

end.
