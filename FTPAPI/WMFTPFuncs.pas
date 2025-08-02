unit WMFTPFuncs;

interface

uses WinSock, Sysutils, Classes, Windows, WMSocketFuncs;

resourcestring
  // FTP command
  SFTPCommand                   = '[Socket %d] %s';
  // FTP error command
  SEFTPCommand                  = '[Socket %d] %s';

const
  MAX_COMMAND = 256;                        // FTP command length
  MAX_TRANSDATA = 1024;                      // FTP file send/recv data length
//  MAX_TRANSDATA = 1024;                      // FTP file send/recv data length
//  MAX_TRANSDATA = 819200;                     // FTP file send/recv data length
  LF = #10;                                 // Line feed
  CR = #13;                                 // Carige return

type
  TWMFCommandState = (csLogin, csSize, csStore, csAppend, csRetrieve, csMove, csRename, csDelete, csDelPath);
  TWMFSocketInfo = record
    Socket: TSocket;
    DataSocket: TSocket;
    DataClientSocket: TSocket;
    FileStream: TFileStream;
    LocalIP: array [0..50] of Char;
    LocalPort: Integer;
    CommandState: TWMFCommandState;
    Command: array [0..MAX_COMMAND - 1] of Char;
  end;
  PWMFSocketInfo = ^TWMFSocketInfo;

  TWMFFileInfo = record
    DUGO: array[0..10] of Char;
    INodeRefCnt: Integer;
    User: array[0..20] of Char;
    Group: array[0..20] of Char;
    Size: Int64;
    DateTime: TDateTime;
    Name: array[0..255] of Char;
  end;
  PWMFFileInfo = ^TWMFFileInfo;

function FTP_SendCommand(Socket: TSocket; Command: PAnsiChar): Integer;

function FTP_GetState(Command: PAnsiChar): Integer;

function FTP_SetUser(Socket: TSocket; User: PAnsiChar): String;
function FTP_SetPassword(Socket: TSocket; Password: PAnsiChar): String;
function FTP_SetPassive(Socket: TSocket): String;
function FTP_SetType(Socket: TSocket; FTPType: PAnsiChar): String;
function FTP_SetChangeDirectory(Socket: TSocket; Directory: PAnsiChar): String;
function FTP_SetMakeDirectory(Socket: TSocket; Directory: PAnsiChar): String;
function FTP_SetRemoveDirectory(Socket: TSocket; Directory: PAnsiChar): String;

function FTP_SetList(Socket: TSocket; FilePath: PAnsiChar): String;
function FTP_SetNlst(Socket: TSocket; FilePath: PAnsiChar): String;
function FTP_SetSize(Socket: TSocket; FileName: PAnsiChar): String;
function FTP_SetRest(Socket: TSocket; CopySize: Integer): String;

function FTP_SetDele(Socket: TSocket; FileName: PAnsiChar): String;

function FTP_SetPort(Socket: TSocket; AddrIn: TSockAddrIn): String;
function FTP_SetStor(Socket: TSocket; FileName: PAnsiChar): String;
function FTP_SetAppe(Socket: TSocket; FileName: PAnsiChar): String;
function FTP_SetRetr(Socket: TSocket; FileName: PAnsiChar): String;

function FTP_SetRnfr(Socket: TSocket; FileName: PAnsiChar): String;
function FTP_SetRnto(Socket: TSocket; FileName: PAnsiChar): String;

function FTP_SetAbor(Socket: TSocket): String;

function FTP_SetSyst(Socket: TSocket): String;
function FTP_SetQuit(Socket: TSocket): String;

implementation

function FTP_SendCommand(Socket: TSocket; Command: PAnsiChar): Integer;
var
  nBuffer: PAnsiChar;
//  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
  nSendSize: Int64;
begin
  GetMem(nBuffer, MAX_COMMAND);
  try
    FillChar(nBuffer^, MAX_COMMAND, #0);
//    FillChar(nBuffer, MAX_COMMAND, #0);

    // 명령어에 CR/LF추가
//    StrFmt(nBuffer, '%s%s%s', [Command, CR, LF]);
    StrFmt(nBuffer, '%s'#13#10, [Command, CR, LF]);
    nSendSize := SendInit(Socket, nBuffer, StrLen(nBuffer), 0);

    if nSendSize = SOCKET_ERROR then
      if SF_LastError <> WSAEWOULDBLOCK then
      begin
        CloseSocketInit(Socket);
        exit;
      end;

  //  StrCopy(SocketInfo.Command, Command);
    if SF_DebugFlag then WriteLog(lsNormal, @sFTPCommand, [Socket, Command]);
  finally
    FreeMem(nBuffer);
  end;
end;

function FTP_GetState(Command: PAnsiChar): Integer;
var
  nBuffer: array[0..3] of AnsiChar;
begin
  try
    nBuffer[0] := Command[0];
    nBuffer[1] := Command[1];
    nBuffer[2] := Command[2];
    nBuffer[3] := #0;
    Result := StrToIntDef(nBuffer, -1);
  except
    Result := -1;
  end;
end;

function FTP_SetUser(Socket: TSocket; User: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'USER';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'USER %s', [User]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetPassword(Socket: TSocket; Password: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'PASS';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'PASS %s', [Password]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetPassive(Socket: TSocket): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'PASV';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'PASV', []);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetType(Socket: TSocket; FTPType: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'TYPE';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'TYPE %s', [FTPType]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetChangeDirectory(Socket: TSocket; Directory: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'CWD';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'CWD %s', [Directory]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetMakeDirectory(Socket: TSocket; Directory: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'XMKD';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'XMKD %s', [Directory]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetRemoveDirectory(Socket: TSocket; Directory: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'XRMD';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'XRMD %s', [Directory]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetRest(Socket: TSocket; CopySize: Integer): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'REST';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'REST %d', [CopySize]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetDele(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'DELE';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'DELE %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetList(Socket: TSocket; FilePath: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'LIST';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'LIST %s', [FilePath]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetNlst(Socket: TSocket; FilePath: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'NLST';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'NLST %s', [FilePath]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetSize(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'SIZE';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'SIZE %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetPort(Socket: TSocket; AddrIn: TSockAddrIn): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
  HostIP: array[0..3] of Byte;
  HostPort: array[0..1] of Byte;
begin
  Result := 'PORT';
  CopyMemory(@HostIP, @AddrIn.sin_addr.S_addr, SizeOf(HostIP));
  CopyMemory(@HostPort, @AddrIn.sin_Port, SizeOf(HostPort));

  FillChar(nBuffer, SizeOf(nBuffer), #0);
  StrFmt(nBuffer, 'PORT %d,%d,%d,%d,%d,%d', [HostIP[0], HostIP[1], HostIP[2], HostIP[3], HostPort[0], HostPort[1]]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetStor(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'STOR';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'STOR %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetAppe(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'APPE';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'APPE %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetRetr(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'RETR';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'RETR %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetRnfr(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'RNFR';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'RNFR %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetRnto(Socket: TSocket; FileName: PAnsiChar): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'RNTO';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrFmt(nBuffer, 'RNTO %s', [FileName]);
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetAbor(Socket: TSocket): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'ABOR';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrCopy(nBuffer, 'ABOR');
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetSyst(Socket: TSocket): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'SYST';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrCopy(nBuffer, 'SYST');
  FTP_SendCommand(Socket, nBuffer);
end;

function FTP_SetQuit(Socket: TSocket): String;
var
  nBuffer: array[0..MAX_COMMAND - 1] of AnsiChar;
begin
  Result := 'QUIT';
  FillChar(nBuffer, Sizeof(nBuffer), #0);
  StrCopy(nBuffer, 'QUIT');
  FTP_SendCommand(Socket, nBuffer);
end;

end.
