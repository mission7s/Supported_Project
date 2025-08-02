unit WMFTPWindow;

interface

uses Windows, Controls, Classes, SysUtils, Forms, WinSock, Dialogs, WMFTPFuncs, WMSocketFuncs, WMFTPConsts;

type
  TWMFSocketInfo = record
    Socket: TSocket;
    DataSocket: TSocket;
    DataClientSocket: TSocket;
  end;

  TWMFTPWindow = class(TCustomForm)
  private
    FTaskID: Integer;
    FTaskType: TWMFType;
    FTaskFileCount: Integer;
    FTaskFileInfos: array of TWMFTaskFileInfo;
    FSocketInfos: array of TWMFSocketInfo;
    FTaskStatusInfo: TWMFTaskStatusInfo;
    function GetIndexBySocket(Socket: TSocket): Integer;
    function ConnectFTPServer(var Socket: TSocket; HostIP: PChar; HostPort: Integer): Integer;
    procedure FTPServerConnect(Socket: TSocket);
    procedure FTPServerDisconnect(Socket: TSocket);
    procedure CMFTPServerMessage(var Message: TCMSocketMessage); message CM_FTPSERVERMESSAGE;
    procedure CMFTPLocalMessage(var Message: TCMSocketMessage); message CM_FTPLOCALMESSAGE;

    procedure ReturnTaskStatus(TaskStatus: TWMFStatus; ErrorCode: TWMFErrorCode);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetTaskInfo(ATaskInfo: PWMFTaskInfo);
    property TaskID: Integer read FTaskID default -1;
  end;

implementation

constructor TWMFTPWindow.Create(AOwner: TComponent);
begin
  ShowMessage('2');
  inherited CreateNew(AOwner);

  FillChar(FTaskStatusInfo, SizeOf(TWMFTaskStatusInfo), #0);

  Visible := False;
//  Parent := TWinControl(AOwner);

  FTPWindowList.Add(Self);
end;

destructor TWMFTPWindow.Destroy;
begin
  inherited Destroy;

  FTPWindowList.Remove(Self);
end;

procedure TWMFTPWindow.SetTaskInfo(ATaskInfo: PWMFTaskInfo);
var
  I: Integer;
  TaskFileSize: Int64;
  CloseAction: TCloseAction;
begin
  FTaskID         := ATaskInfo^.TaskID;
  FTaskType       := ATaskInfo^.TaskType;
  FTaskFileCount  := ATaskInfo^.FileNum;

  if FTaskFileCount <= 0 then ReturnTaskStatus(fsErrorAbort, WMFError_InvalidFileCount);

  SetLength(FTaskFileInfos, FTaskFileCount);
  CopyMemory(@FTaskFileInfos, ATaskInfo^.PFileInfo, SizeOf(FTaskFileInfos));

  SetLength(FSocketInfos, FTaskFileCount);

  TaskFileSize := 0;
  for I := 0 to FTaskFileCount - 1 do
  begin
    with FTaskFileInfos[I] do
      if ConnectFTPServer(FSocketInfos[I].Socket, Server, Port) < 0 then
      begin
        ReturnTaskStatus(fsErrorAbort, WMFError_ConnectFailed);
        exit;
      end;

    if FTaskType = ftUpload then Inc(FTaskStatusInfo.TaskFileSize, FTaskFileInfos[I].FileSize);
  end;

  ReturnTaskStatus(fsReady, WMFSuccess);

//  ShowMessage(FTaskFileInfos[0].SrcFileName);
//  ShowMessage(FTaskFileInfos[1].SrcFileName);

//  FTaskInfo^.Status := tsConnected;
//    ConnectFTPServer(FTRItem^.ServerFile.HostIP, FTRItem^.ServerFile.HostPort);
//  end;
//  ConnectFTPServer('211.237.35.2', 21);
//  ConnectFTPServer('211.237.35.2', 21);
//  Destroy;
end;

function TWMFTPWindow.GetIndexBySocket(Socket: TSocket): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(FSocketInfos) do
    if FSocketInfos[I].Socket = Socket then
    begin
      Result := I;
      break;
    end;
end;

function TWMFTPWindow.ConnectFTPServer(var Socket: TSocket; HostIP: PChar; HostPort: Integer): Integer;
var
  SockAddr: TSockAddrIn;
begin
  Result := SOCKET_ERROR;

  Socket := SocketInit(AF_INET, SOCK_STREAM, IPPROTO_IP);
  if Socket = INVALID_SOCKET then exit;

//ShowMessage(IntToStr(nSocket));//  ShowMessage('1');
  if AsyncSelectInit(Socket, Handle, CM_FTPSERVERMESSAGE, FD_READ or FD_CONNECT or FD_CLOSE) = SOCKET_ERROR then exit;

  SockAddr.sin_family := AF_INET;
  SockAddr.sin_addr.s_addr := inet_addr(HostIP);
  SockAddr.sin_port := htons(HostPort);

  ConnectInit(Socket, SockAddr, Sizeof(SockAddr));

  Result := 0;
end;

procedure TWMFTPWindow.FTPServerConnect(Socket: TSocket);
var
  I: Integer;
begin
  I := GetIndexBySocket(Socket);
  if I < 0 then
  begin
    ReturnTaskStatus(fsErrorAbort, WMFError_InvalidFileIndex);
    exit;
  end;
end;

procedure TWMFTPWindow.FTPServerDisconnect(Socket: TSocket);
var
  I: Integer;
begin
  I := GetIndexBySocket(Socket);
  if I < 0 then
  begin
    ReturnTaskStatus(fsErrorAbort, WMFError_InvalidFileIndex);
    exit;
  end;

  CloseSocketInit(FSocketInfos[I].Socket);
end;

procedure TWMFTPWindow.CMFTPServerMessage(var Message: TCMSocketMessage);
begin
  with Message do
  begin
    if AsyncSelectEventError(Socket, SelectEvent, SelectError) = -1 then
    begin
      case SelectEvent of
        FD_CONNECT: ReturnTaskStatus(fsErrorAbort, WMFError_ConnectSelectEvent);
        FD_CLOSE: ReturnTaskStatus(fsErrorAbort, WMFError_CloseSelectEvent);
        FD_READ: ReturnTaskStatus(fsErrorAbort, WMFError_ReadSelectEvent);
      end;
      exit;
    end;

    case SelectEvent of
      FD_CONNECT: FTPServerConnect(Socket);
      FD_CLOSE: FTPServerDisconnect(Socket);
//      FD_READ: FTPServerRead(Socket);
    end;
  end;
end;

procedure TWMFTPWindow.CMFTPLocalMessage(var Message: TCMSocketMessage);
begin
  with Message do
  begin
{    if AsyncSelectEventError(Socket, SelectEvent, SelectError) = -1 then
    begin
      case SelectEvent of
        FD_CONNECT: FTRItem^.Status := tsConnectFailed;
      end;
      exit;
    end;

    case SelectEvent of
//      FD_CLOSE: CloseSocketInit(Socket);
      FD_ACCEPT: FTPLocalAccept(Socket);
      FD_READ: FTPLocalRead(Socket);
      FD_WRITE: FTPLocalWrite(Socket);
    end;  }
  end;
end;

procedure TWMFTPWindow.ReturnTaskStatus(TaskStatus: TWMFStatus; ErrorCode: TWMFErrorCode);
begin
  FTaskStatusInfo.TaskStatus := TaskStatus;
  FTaskStatusInfo.ErrorCode  := ErrorCode;
  if Assigned(WMFStatusCallBackProc) then WMFStatusCallBackProc(FTaskID, FTaskStatusInfo);
end;

end.
