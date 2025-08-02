unit WMFTPListThread;

interface

uses
  Classes, Windows, Forms, ActiveX, SyncObjs, Graphics, SysUtils, Dialogs,
  WinSock, ShellAPI, Messages, WMSocketFuncs, WMFTPFuncs, WMFTPConsts;

type
  TWMFTPListThread = class(TThread)
  private
    { Private declarations }
    FPListParam: PWMFFileListParam;
    FPListInfo: PWMFFileListInfo;

    FServerOSType: TWMFOSType;
    FServerSocket: TSocket;
    FDataSocket: TSocket;
    FDataAddr: TSockAddrIn;
    FDataClientSocket: TSocket;
    FLocalHostIP: String;
    FLocalHostPort: Integer;
    FCommandState: TWMFCommandState;
    FLastCommand: String;

    FDataRecvComplete: Boolean;
    FFileListBuffer: String;
    FFileInfos: TWMFAryFileInfos;

    FWndHandle: THandle;

    procedure WndProc(var Msg: TMessage);

    function ConnectFTPServer(var ASocket: TSocket; AHostIP: PAnsiChar; AHostPort: Integer): Integer;
    function FTPListParsingWindowsNT(ABuffers: TStringList): TWMFFileInfo;
    function FTPListParsingUnixL8(ABuffers: TStringList): TWMFFileInfo;

    procedure FTPServerConnect(ASocket: TSocket);
    procedure FTPServerDisconnect(ASocket: TSocket);
    procedure FTPServerRead(ASocket: TSocket);
    procedure SetFTPFileList;

    procedure FTPServerAnalysis(var ASocket: TSocket; ABuffer: PAnsiChar);

    procedure FTPLocalAccept(var ASocket: TSocket);
    procedure FTPLocalRead(var ASocket: TSocket);

    function FTPLocalBind(AHostIP: PAnsiChar; AHostPort: Integer): Integer;
    function FTPLocalListen(var ASocket: TSocket): Integer;

    procedure FTPTaskStart;

    procedure DoFTPProcess;
    procedure DoStreamProcess(Index: Integer);
  protected
    procedure Execute; override;
  public
    constructor Create(APListParam: PWMFFileListParam; APListInfo: PWMFFileListInfo);
    destructor Destroy; override;
    procedure TaskCancel;
  end;

implementation

uses Math, DateUtils;

{ Important: Methods and properties of objects in visual components can only be
  used in a method called using Synchronize, for example,

      Synchronize(UpdateCaption);

  and UpdateCaption could look like,

    procedure TWMFTPListThread.UpdateCaption;
    begin
      Form1.Caption := 'Updated in a thread';
    end; }

{ TWMFTPListThread }

function TWMFTPListThread.ConnectFTPServer(var ASocket: TSocket; AHostIP: PAnsiChar; AHostPort: Integer): Integer;
var
  SockAddr: TSockAddrIn;
begin
  Result := SOCKET_ERROR;

  ASocket := SocketInit(AF_INET, SOCK_STREAM, IPPROTO_IP);
  if ASocket = INVALID_SOCKET then exit;

  if AsyncSelectInit(ASocket, FWndHandle, WM_FTPSERVERMESSAGE, FD_READ or FD_CONNECT or FD_CLOSE) = SOCKET_ERROR then exit;

  SockAddr.sin_family := AF_INET;
  SockAddr.sin_addr.s_addr := inet_addr(AHostIP);
  SockAddr.sin_port := htons(AHostPort);

  if ConnectInit(ASocket, SockAddr, Sizeof(SockAddr)) = SOCKET_ERROR then
    if SF_LastError <> WSAEWOULDBLOCK then exit;

  Result := 0;
end;

procedure TWMFTPListThread.FTPServerConnect(ASocket: TSocket);
begin
  FCommandState := csLogin;
end;

procedure TWMFTPListThread.FTPServerDisconnect(ASocket: TSocket);
begin
//  CloseSocketInit(FSocketInfos[I].Socket);
end;

procedure TWMFTPListThread.FTPServerRead(ASocket: TSocket);
var
  I: Integer;
  Buffer: PAnsiChar;
  PacketSize, RecvSize: Integer;
begin
{  // Receive packet size checking
  ioctlSocket(Socket, FIONREAD, LongInt(PacketSize));
  if PacketSize <= 0 then exit; }

  GetMem(Buffer, MAX_TRANSDATA);
  try
    FillChar(Buffer^, MAX_TRANSDATA, #0);
    RecvSize := RecvInit(ASocket, Buffer, SizeOf(Buffer), 0);
    if RecvSize = SOCKET_ERROR then
      if SF_LastError <> WSAEWOULDBLOCK then
      begin
        CloseSocketInit(ASocket);
        exit;
      end;

    FTPServerAnalysis(ASocket, Buffer);
  {  case FCommandState of
      csLogin: FTPServerPacketAnalysis_Login(Socket, Buffer);
      csList: FTPServerPacketAnalysis_List(Socket, Buffer);
    end; }
  finally
    FreeMem(Buffer);
  end;
end;

procedure TWMFTPListThread.FTPServerAnalysis(var ASocket: TSocket; ABuffer: PAnsiChar);
var
  State: Integer;
  Len: Integer;
  Addr: TSockAddrIn;
  OSName: String;
begin
  if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [ASocket, ABuffer]);

  State := FTP_GetState(ABuffer);
  with FPListParam^ do
  begin
    if State <= 0 then exit;
    case State of
      // connect success
      220:
        begin
          // UserID 송신
          FLastCommand := FTP_SetUser(ASocket, UserName);
        end;
      // user id는 성공이고, password를 요구하는경우
      331:
        begin
          // Password 송신
          FLastCommand := FTP_SetPassword(ASocket, Password);
        end;
      // ftp server login success
      230:
        begin
          WriteLog(lsNormal, @sLoginSuccess, [Server, Port]);

          Len := SizeOf(TSockAddrIn);
          getsockname(ASocket, Addr, Len);
          FLocalHostIP   := StrPas(inet_ntoa(Addr.sin_addr));
          FLocalHostPort := Addr.sin_port;

          if SF_DebugFlag then WriteLog(lsNormal, @sDescription, [Format('Local IP = %s, Port = %d', [FLocalHostIP, FLocalHostPort])]);

          FLastCommand := FTP_SetSyst(ASocket);
        end;
      // get ftp server os
      215:
        begin
          OSName := Copy(ABuffer, 5, StrLen(ABuffer));
          if UpperCase(OSName) = OS_Windows_NT then
             FServerOSType := osWindowsNT
          else if UpperCase(OSName) = OS_Unix_L8 then
             FServerOSType := osUnixL8
          else FServerOSType := osUnknown;

          // FTP Local Server bind, get Local Socket, Port
          if FTPLocalBind(PAnsiChar(FLocalHostIP), FLocalHostPort) >= 0 then
            // FTP Local Port
            FLastCommand := FTP_SetPort(ASocket, FDataAddr);
        end;
      // command success
      200:
        begin
          // Port success
          if FLastCommand = 'PORT' then
          begin
            // FTP Local Socket Listen
            FTPLocalListen(FDataSocket);

            FFileListBuffer := '';
            FDataRecvComplete := False;
            FLastCommand := FTP_SetList(ASocket, FilePath);
          end;
        end;
      // File List, File Send/Recv Start
      150:
        begin
          WriteLog(lsNormal, @sFileListDownloadStart, [FilePath]);
        end;
      // List success, File Send/Recv Complete
      226:
        begin
          // FTP Server에서는 완료되었으나 Message Queue의 Read Message를 처리한다.
          while not FDataRecvComplete do ProcessFTPMessage(FWndHandle);

          if (FLastCommand = 'LIST') then
          begin
            SetFTPFileList;

            WriteLog(lsNormal, @sFileListDownloadSuccess, [FilePath]);
          end;

          CloseSocketInit(FDataClientSocket);

          CloseSocketInit(FDataSocket);

          CloseSocketInit(ASocket);

          Terminate;
        end;
      else
        begin
          if SF_DebugFlag then
          begin
            WriteLog(lsAbnormal, @sDescription, [Format('FTPServerPacketAnalysis_LogIn - Error : %d', [State])]);
            WriteLog(lsAbnormal, @sEFTPCommand, [ASocket, ABuffer]);
          end;
          CloseSocketInit(ASocket);

          Terminate;
        end;
    end;
  end;
end;

function TWMFTPListThread.FTPListParsingWindowsNT(ABuffers: TStringList): TWMFFileInfo;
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
              Result.FileSize := StrToInt(ABuffers[I]);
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

function TWMFTPListThread.FTPListParsingUnixL8(ABuffers: TStringList): TWMFFileInfo;
var
  I, N: Integer;
  YY, MM, DD, HH, MI, SS, MS: Word;
  FileName: String;
begin
  FillChar(Result, SizeOf(TWMFFileInfo), #0);

  for I := 0 to ABuffers.Count - 1 do
  begin
    if I in [1, 2, 3, 6, 7] then continue;
    case I of
      0: Result.IsDirectory := Copy(ABuffers[I], 1, 1) = 'd';
      4:
        begin
          try
            Result.FileSize := StrToInt(ABuffers[I]);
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
            DD := StrToInt(ABuffers[6]);
          except
          end;

          if Pos(':', ABuffers[7]) <= 0 then
            try
              YY := StrToInt(ABuffers[7]);
            except
            end
          else
          begin
            try
              HH := StrToInt(Copy(ABuffers[7], 1, Pos(':', ABuffers[7]) - 1));
            except
            end;
            try
              MI := StrToInt(Copy(ABuffers[7], Pos(':', ABuffers[7]) + 1, MaxInt));
            except
            end;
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

procedure TWMFTPListThread.SetFTPFileList;
var
  I, C, D: Integer;
  FileNameList, FileDesc: TStringList;
  Year, Month, Day, Hour, Min, Sec, Msec: Word;
  FileName: String;
  FileSize: Int64;
begin
  FileNameList := TStringList.Create;
  try
//    Writelog(lsAbnormal, @sDescription, [FFileListBuffer]);
    ExtractStrings([#0], [' '], PChar(FFileListBuffer), FileNameList);

    SetLength(FFileInfos, FileNameList.Count);
    for I := 0 to FileNameList.Count - 1 do
    begin
      FileDesc := TStringList.Create;
      try
        ExtractStrings([' '], [' '], PChar(FileNameList[I]), FileDesc);
        if (FileNameList[I][1] in ['-', 'd']) then
          FFileInfos[I] := FTPListParsingUnixL8(FileDesc)
        else
          FFileInfos[I] := FTPListParsingWindowsNT(FileDesc);
{        case FServerOSType of
          osWindowsNT : FFileInfos[I] := FTPListParsingWindowsNT(FileDesc);
          osUnixL8 : FFileInfos[I] := FTPListParsingUnixL8(FileDesc);
        end; }
      finally
        FileDesc.Free;
      end;
    end;

    FPListInfo^.FileNum := FileNameList.Count;
    CopyMemory(FPListInfo^.PFileInfo, @FFileInfos, SizeOf(TWMFAryFileInfos));
  finally
    FileNameList.Free;
  end;
end;

function TWMFTPListThread.FTPLocalBind(AHostIP: PAnsiChar; AHostPort: Integer): Integer;
var
  Addr: TSockAddrIn;
  Socket: TSocket;
  Len: Integer;
begin
  Result := -1;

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
  if AsyncSelectInit(Socket, FWndHandle, WM_FTPLOCALMESSAGE, FD_CLOSE or FD_READ or FD_ACCEPT) = SOCKET_ERROR then exit;

  Len := SizeOf(TSockAddrIn);
  getsockname(Socket, Addr, Len);

  FDataSocket := Socket;
  FDataAddr   := Addr;

  Result := 0;
end;

function TWMFTPListThread.FTPLocalListen(var ASocket: TSocket): Integer;
begin
  // FTP Local Server socket Listening...
  Result := -1;
  if ListenInit(ASocket, SOMAXCONN) = SOCKET_ERROR then exit;
  Result := 0;
end;

procedure TWMFTPListThread.FTPLocalAccept(var ASocket: TSocket);
var
  ClientSocket: TSocket;
  Addr: TSockAddrIn;
  Len: Integer;
begin
  Len := SizeOf(TSockAddrIn);
  ClientSocket := AcceptInit(ASocket, @Addr, @Len);
  if ClientSocket = INVALID_SOCKET then exit;

  FDataClientSocket := ClientSocket;
end;

procedure TWMFTPListThread.FTPLocalRead(var ASocket: TSocket);
var
  Buffer: PAnsiChar;
  WriteBuf: array[0..MAX_TRANSDATA - 1] of Char;
  WriteSize, PacketSize, RecvSize, AddingSize, Len: Integer;
begin
  // Receive packet size checking
  ioctlSocket(ASocket, FIONREAD, LongInt(PacketSize));
//  WriteLog(lsAbnormal, @sDescription, ['PacketSize Size = ' + InttoStr(PacketSize)]);

  GetMem(Buffer, FTPBufferSize);
  try
  while PacketSize > 0 do
  begin
    FillChar(Buffer^, FTPBufferSize, #0);
    RecvSize := RecvInit(ASocket, Buffer, FTPBufferSize, 0);
  //  WriteLog(lsNormal, @sDescription, [Buffer]);
//    WriteLog(lsNormal, @sDescription, ['RecvSize = ' + IntToStr(RecvSize)]);

    if RecvSize = SOCKET_ERROR then
    begin
      if SF_LastError <> WSAEWOULDBLOCK then
      begin
        if SF_DebugFlag then WriteLog(lsAbnormal, @sDescription, [Format('FTPLocalRead - Error : %d', [SF_LastError])]);
        CloseSocketInit(ASocket);
      end;
      exit;
    end;

    if RecvSize > 0 then
    begin
      Dec(PacketSize, RecvSize);
      FFileListBuffer := FFileListBuffer + String(Buffer);
    end;
  end;
  finally
    FreeMem(Buffer);
  end;
end;

procedure TWMFTPListThread.FTPTaskStart;
begin
  if ConnectFTPServer(FServerSocket, FPListParam^.Server, FPListParam^.Port) < 0 then
  begin
//    SetTaskStatus(fsErrorAbort, WMFError_ConnectFailed);
    exit;
  end;
end;

procedure TWMFTPListThread.WndProc(var Msg: TMessage);
begin
//  with Msg do
    if Msg.Msg = WM_FTPSERVERMESSAGE then
    begin
      with TWMSocketMessage(Msg) do
      begin
        if AsyncSelectEventError(Socket, SelectEvent, SelectError) = -1 then
        begin
    {      case SelectEvent of
            FD_CONNECT: SetTaskStatus(fsErrorAbort, WMFError_ConnectSelectEvent);
            FD_CLOSE: SetTaskStatus(fsErrorAbort, WMFError_CloseSelectEvent);
            FD_READ: SetTaskStatus(fsErrorAbort, WMFError_ReadSelectEvent);
          end; }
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
    {      case SelectEvent of
            FD_CONNECT: SetTaskStatus(fsErrorAbort, WMFError_ConnectSelectEvent);
            FD_CLOSE: SetTaskStatus(fsErrorAbort, WMFError_CloseSelectEvent);
            FD_READ: SetTaskStatus(fsErrorAbort, WMFError_ReadSelectEvent);
          end;   }
          exit;
        end;

        case SelectEvent of
          FD_CLOSE:
            begin
    {          repeat
                ioctlSocket(Socket, FIONREAD, LongInt(PacketSize));
                Application.ProcessMessages;
              until PacketSize <= 0;   }
              FDataRecvComplete := True;
    //          WriteLog(lsAbnormal, @sDescription, ['111']);
            end;//CloseSocketInit(Socket);
          FD_ACCEPT: FTPLocalAccept(Socket);
          FD_READ: FTPLocalRead(Socket);
        end;
      end;
      Msg.Result := 1;
    end
    else Msg.Result := DefWindowProc(FWndHandle, Msg.Msg, Msg.wParam, Msg.lParam);
end;

constructor TWMFTPListThread.Create(APListParam: PWMFFileListParam; APListInfo: PWMFFileListInfo);
begin
  FPListParam := APListParam;
  FPListInfo := APListInfo;

  FreeOnTerminate := False;
  inherited Create(True);
end;

destructor TWMFTPListThread.Destroy;
begin
  inherited Destroy;
end;

procedure TWMFTPListThread.TaskCancel;
begin
  Terminate;
end;

procedure TWMFTPListThread.Execute;
var
  Msg: TMsg;
begin
  FWndHandle := AllocateHwnd(WndProc);
  try
    case FPListParam^.ProcessType of
      ptFTPActive,
      ptFTPPassive: DoFTPProcess;
    end;
  finally
    DeallocateHWnd(FWndHandle);
  end;
end;

procedure TWMFTPListThread.DoFTPProcess;
begin
  FTPTaskStart;

  while not (Terminated) do ProcessFTPMessage(FWndHandle);
end;

procedure TWMFTPListThread.DoStreamProcess(Index: Integer);
begin
end;

end.
