unit WMFTPApi;

interface

uses WinSock, Sysutils, Classes, Windows, WMSocketApi;

resourcestring
  // FTP command
  SFTPCommand                   = '[Socket %d] %s';
  // FTP error command
  SEFTPCommand                  = '[Socket %d] %s';

const
  MAX_COMMAND = 256;                        // FTP command length
  LF = #10;                                 // Line feed
  CR = #13;                                 // Carige return
  MAX_TRANSDATA = 8192;                     // FTP file send/recv data length

var
  DebugMode: Boolean = False;

type


  PFTPCommandItem = ^TFTPCommandItem;
  TFTPCommandItem = record
    Socket: TSocket;                            // Client -> DAS FTP Server Socket
    LocalSocket: TSocket;                       // DAS FTP Server Socket -> Client Listen Socket
    LocalAddr: TSockAddrIn;
    LocalClientSocket: TSocket;                 // Local FTP Server Accept Socket
    FileStream: TFileStream;                    // Down load File Stream
    FileSize: Int64;                            // Down load File Origin Size
    CopySize: Int64;                            // Down load File Copy Size
    TransferSize: Int64;                        // Down load File Transfer Size
    Command: array[0..FTP_MAX_COMMAND - 1] of Char; // Prior FTP Remote Command
    Parameter: array[0..FTP_MAX_COMMAND - 1] of Char; // Prior FTP Remote Parameter
    User: array[0..20] of Char;
    Password: array[0..20] of Char;
    Connected: Boolean;
    State: array[0..FTP_MAX_COMMAND - 1] of Char;
  end;

  PFTPConnection = ^TFTPConnection;
  TFTPConnection = record
    Socket: TSocket;
    User: array[0..20] of Char;
    Password: array[0..20] of Char;
    Connected: Boolean;
  end;

  PFTPData = ^TFTPData;
  TFTPData = record
    DataSocket: TSocket;
    DataAddr: TSockAddrIn;
    DataClientSocket: TSocket;
  end;

  PFTPFile = ^TFTPFile;
  TFTPFile = record
    FilePath: array[0..100] of Char;
    FileName: array[0..50] of Char;
    FileStream: TFileStream;
    TransferSize: Int64;
  end;

  PFTPCommand = ^TFTPCommand;
  TFTPCommand = record
    Command: array[0..FTP_MAX_COMMAND - 1] of Char;
    Parameter: array[0..FTP_MAX_COMMAND - 1] of Char;
  end;

  PFTPItem = ^TFTPItem;
  TFTPItem = record
    FTPConnection: TFTPConnection;
    FTPCommand: TFTPCommand;
    FTPData: TFTPData;
    FTPFile: TFTPFile;
    CommandState: array[0..FTP_MAX_COMMAND - 1] of Char;
  end;

  PFTPFileItem = ^TFTPFileItem;
  TFTPFileItem = record
    DUGO: array[0..10] of Char;
    INodeRefCnt: Integer;
    User: array[0..20] of Char;
    Group: array[0..20] of Char;
    Size: Int64;
    DateTime: TDateTime;
    Name: array[0..255] of Char;
  end;  

var
  FFTPCommandList: TList;

function SetFTPItem(var FItem: PFTPItem; Socket: TSocket; Command: PChar): Integer;

function DeleteFTPItem(Socket: TSocket): Integer;

function FTP_SendCommand(var FItem: PFTPItem; Socket: TSocket; Command: PChar): Integer;

function FTP_GetState(Command: PChar): Integer;
function FTP_SetUser(var FItem: PFTPItem; Socket: TSocket; User: PChar): Integer;
function FTP_SetPassword(var FItem: PFTPItem; Socket: TSocket; Password: PChar): Integer;
function FTP_SetType(var FItem: PFTPItem; Socket: TSocket; TransferType: PChar): Integer;
function FTP_SetChangeDirectory(var FItem: PFTPItem; Socket: TSocket; Directory: PChar): Integer;

function FTP_SetList(var FItem: PFTPItem; Socket: TSocket; FileName: PChar): Integer;
function FTP_SetRest(var FItem: PFTPItem; Socket: TSocket; CopySize: Integer): Integer;

function FTP_SetPort(var FItem: PFTPItem; Socket: TSocket): Integer;
function FTP_SetStor(var FItem: PFTPItem; Socket: TSocket; FileName: PChar): Integer;
function FTP_SetRetr(var FItem: PFTPItem; Socket: TSocket; FileName: PChar): Integer;

function FTP_SetAbor(var FItem: PFTPItem; Socket: TSocket): Integer;

procedure FTPFuncSetLog(DebugMode: Boolean);

implementation

function SetFTPItem(var FItem: PFTPItem; Socket: TSocket; Command: PChar): Integer;
var
  I: Integer;
  nCommand, nParameter: String;
begin
  Result := -1;

  if FItem = nil then
  begin
    FItem := New(PFTPItem);
    FItem^.FTPConnection.Socket     := Socket;
    FItem^.FTPConnection.User       := #0;
    FItem^.FTPConnection.Password   := #0;
    FItem^.FTPConnection.Connected  := False;

    FItem^.FTPCommand.Command       := #0;
    FItem^.FTPCommand.Parameter     := #0;

    FItem^.FTPData.DataSocket       := INVALID_SOCKET;
//    FItem^.FTPData.DataAddr         := inet_addr(#0);
    FItem^.FTPData.DataClientSocket := INVALID_SOCKET;

    FItem^.FTPFile.FilePath         := #0;
    FItem^.FTPFile.FilePath         := #0;
    FItem^.FTPFile.FileStream       := nil;
    FItem^.FTPFile.TransferSize     := 0;

    FItem^.CommandState             := #0;
  end;

  I := Pos(' ', StrPas(Command));
  nCommand := Copy(StrPas(Command), 1, I - 1);
  nParameter := Copy(StrPas(Command), I + 1, MaxInt);

  StrPCopy(FItem^.FTPCommand.Command, nCommand);
  StrPCopy(FItem^.FTPCommand.Parameter, nParameter);

  Result := 0;
end;

function DeleteFTPItem(Socket: TSocket): Integer;
var
  I: Integer;
  FItem: PFTPItem;
begin
  Result := -1;

{  for I := 0 to FFTPCommandList.Count - 1 do
  begin
    FItem := PFTPItem(FFTPCommandList[I]);
    if FItem^.Socket = Socket then
    begin
//      if FItem^.LocalClientSocket <> INVALID_SOCKET then CloseSocketInit(FItem^.LocalClientSocket);
      if FItem^.LocalSocket <> INVALID_SOCKET then CloseSocketInit(FItem^.LocalSocket);
      if FItem^.FileStream <> nil then FItem^.FileStream.Free;

      Dispose(FItem);
      FFTPCommandList.Delete(I);
      Result := I;
      break;
    end;
  end; }
end;

function FTP_SendCommand(var FItem: PFTPItem; Socket: TSocket; Command: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
  nSendSize: Int64;
begin
  FillChar(nBuffer, SizeOf(nBuffer), #0);

  // 명령어에 CR/LF추가
  StrFmt(nBuffer, '%s%s%s', [Command, FTP_CR, FTP_LF]);
  nSendSize := SendInit(Socket, nBuffer, StrLen(nBuffer), 0);

  if nSendSize = SOCKET_ERROR then
    if SF_LastError <> WSAEWOULDBLOCK then
    begin
      CloseSocketInit(Socket);
      exit;
    end;

  SetFTPItem(FItem, Socket, Command);

  if FTP_DebugMode then WriteLog(lsNormal, @sFTPCommand, [Socket, Command]);
end;

function FTP_GetState(Command: PChar): Integer;
var
  nBuffer: array[0..3] of Char;
begin
  nBuffer[0] := Command[0];
  nBuffer[1] := Command[1];
  nBuffer[2] := Command[2];
  nBuffer[3] := #0;
  Result := StrToInt(nBuffer);
end;

function FTP_SetUser(var FItem: PFTPItem; Socket: TSocket; User: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'USER %s', [User]);
  FTP_SendCommand(FItem, Socket, nBuffer);

  StrCopy(FItem^.FTPConnection.User, User);
end;

function FTP_SetPassword(var FItem: PFTPItem; Socket: TSocket; Password: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'PASS %s', [Password]);
  FTP_SendCommand(FItem, Socket, nBuffer);

  StrCopy(FItem^.FTPConnection.Password, Password);
end;

function FTP_SetType(var FItem: PFTPItem; Socket: TSocket; TransferType: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'TYPE %s', [TransferType]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetChangeDirectory(var FItem: PFTPItem; Socket: TSocket; Directory: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'CWD %s', [Directory]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetRest(var FItem: PFTPItem; Socket: TSocket; CopySize: Integer): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'REST %d', [CopySize]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetList(var FItem: PFTPItem; Socket: TSocket; FileName: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'LIST %s', [FileName]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetPort(var FItem: PFTPItem; Socket: TSocket): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
  IP: array[0..3] of Byte;
  Port: array[0..1] of Byte;
begin
  CopyMemory(@IP, @FItem^.FTPData.DataAddr.sin_addr.S_addr, SizeOf(IP));
  CopyMemory(@Port, @FItem^.FTPData.DataAddr.sin_port, SizeOf(Port));

  FillChar(nBuffer, SizeOf(nBuffer), #0);
  StrFmt(nBuffer, 'PORT %d,%d,%d,%d,%d,%d', [IP[0], IP[1], IP[2], IP[3], Port[0], Port[1]]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetStor(var FItem: PFTPItem; Socket: TSocket; FileName: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
//  StrFmt(nBuffer, 'APPE %s', [FileName]);
  StrFmt(nBuffer, 'STOR %s', [FileName]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetRetr(var FItem: PFTPItem; Socket: TSocket; FileName: PChar): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'RETR %s', [FileName]);
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

function FTP_SetAbor(var FItem: PFTPItem; Socket: TSocket): Integer;
var
  nBuffer: array[0..FTP_MAX_COMMAND - 1] of Char;
begin
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrCopy(nBuffer, 'ABOR');
  FTP_SendCommand(FItem, Socket, nBuffer);
end;

procedure FTPFuncSetLog(DebugMode: Boolean);
begin
  FTP_DebugMode := DebugMode;
end;

end.
