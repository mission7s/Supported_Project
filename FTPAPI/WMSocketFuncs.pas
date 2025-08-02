unit WMSocketFuncs;

interface

uses Windows, Forms, SysUtils, FileCtrl, Dialogs, WinSock, Classes, SyncObjs,
  System.IOUtils;

resourcestring
  // Socket success strings
  SWinSockStartup = '[%s] WinSock %d.%d을 사용 할 수 있도록 성공적으로 초기화하였습니다.';
  SWinSockCleanup = '[%s] WinSock의 사용을 성공적으로 종료하였습니다.';
  SSocketInit = '[%s] [Socket %d] 소켓이 정상적으로 생성되었습니다.';
  SBindInit = '[%s] [Socket %d] [IP %s] 정상적으로 Bind 되었습니다.';
  SAsyncSelectInit = '[%s] [Socket %d] 정상적으로 AsyncSelect 되었습니다.';
  SListenInit = '[%s] [Socket %d] 정상적으로 Listen 되었습니다.';
  SAcceptInit = '[%s] [Socket %d] [IP %s] 정상적으로 Accept 되었습니다.';
  SRecvInit = '[%s] [Socket %d] [Packet %d] 정상적으로 Receive 되었습니다.';
  SRecvDataZero = '[%s] [Socket %d] Receive 데이타가 없습니다.';
  SSendInit = '[%s] [Socket %d] [Packet %d] 정상적으로 Send 되었습니다.';
  SSendDataInvalid = '[%s] [Socket %d] [Packet %d, Real %d] Send 한 Packet이 손실되었습니다.';
  SConnectInit = '[%s] [Socket %d] [IP %s] [PORT %d] 접속을 시도중 입니다.';
  SCloseSocketInit = '[%s] [Socket %d] 소켓이 정상적으로 해제되었습니다.';

  // Socket error strings
  SWSABASEERR              = '[%s] 원인을 알 수 없는 에러입니다.';

{ Windows Sockets definitions of regular Microsoft C error constants }

  SWSAEINTR                = '[%s] 블럭킹 윈속 v1.1 이 WSACancelBlockingCall 함수에서 취소되었습니다.';
  SWSAEBADF                = '';
  SWSAEACCES               = '[%s] [Socket %d] 요청된 주소가 브로트캐스트(broadcast) 주소인데, 적절한 플래그가 셋팅되어 있지 않습니다. 브로드캐스트 어드레스의 사용을 허용하기 위해 SO_BROADCAST 매개변수를 가지고, setsockopt 함수를 호출 해야 합니다.';
  SWSAEFAULT               = '[%s] 매개변수가 올바르지 않습니다. 매개변수가 너무 작거나, 매개변수가 연관된 주소체계에 대해서 잘못된 주소 형태를 포함하고 있습니다.';
  SWSAEINVAL               = '[%s] [Socket %d] 소켓이 이미 특정주소와 Bind 되어 있습니다. 또는 함수의 매개변수가 잘못 사용되었거나 리슨되지 않았습니다.';
  SWSAEMFILE               = '[%s] 사용할 수 있는 소켓기술자가 바닥 나 있어서 더 이상 소켓 기술자를 할당 할 수 없습니다.';

{ Windows Sockets definitions of regular Berkeley error constants }

  SWSAEWOULDBLOCK          = '[%s] [Socket %d] 소켓이 비동기 적으로 마킹되어 있고, 접속이 허용되지 않았습니다.';
  SWSAEINPROGRESS          = '[%s] 블럭킹 윈속 v1.1이 진행상태에 있거나, 서비스 프로바이더가 아직 콜백함수를 진행하고 있습니다.';
  SWSAEALREADY             = '[%s] [Socket %d] [IP %s] 비동기 connect 오퍼레이션 호출이 지정된 소켓에서 현재 진행 중입니다.';
  SWSAENOTSOCK             = '[%s] [Socket %d] 기술자(descriptor)가 소켓 기술자가 아닙니다.';
  SWSAEDESTADDRREQ         = '';
  SWSAEMSGSIZE             = '[%s] 수신된 메시지가 지정된 버퍼에 저장하기에 너무 커서 손실 되었습니다.';
  SWSAEPROTOTYPE           = '[%s] 지정된 프로토콜이 잘못되었거나 이 소켓에 대해서 잘못된 형식입니다.';
  SWSAENOPROTOOPT          = '';
  SWSAEPROTONOSUPPORT      = '[%s] 지정된 프로토콜이 지원되지 않는 형식입니다.';
  SWSAESOCKTNOSUPPORT      = '[%s] 지정된 소켓 타입이 지정한 어드레스 체계에서 지원되지 않는 형식입니다.';
  SWSAEOPNOTSUPP           = '[%s] [Socket %d] 소켓이 SOCK_STREAM 형태가 아니거나 리슨 연산을 지원하기에 적절한 형태의 소켓이 아닙니다.';
  SWSAEPFNOSUPPORT         = '';
  SWSAEAFNOSUPPORT         = '[%s] 지정된 어드레스 체계가 지원되지 않습니다.';
  SWSAEADDRINUSE           = '[%s] [Socket %d] 프로세스가 이미 같은 어드레스로 사용중 이거나, 소켓이 SO_REUSEADDR로 재 사용 어드레스라는 항목을 마크 하지 않았습니다. 한 예로, IP 주소와 포트가 af_inet 경우로 바운드 되어있는 경우입니다.';
  SWSAEADDRNOTAVAIL        = '[%s] [IP %s] 지정된 주소가 정확한 주소가 아닙니다.';
  SWSAENETDOWN             = '[%s] 네트웍 서브시스템에 에러가 발생했거나 서비스 프로바이더에 에러가 발생 했습니다.';
  SWSAENETUNREACH          = '[%s] [Socket %d] 네트웍이 현재 지정된 호스트로 연결될 수 없습니다.';
  SWSAENETRESET            = '[%s] 연산이 진행되고 있는 도중 접속이 끊겨버렸습니다.';
  SWSAECONNABORTED         = '[%s] 접속이 타임아웃이나 다른 에러로 인하여 터미네이트 되었습니다.';
  SWSAECONNRESET           = '[%s] 접속이 원격지 로부터 리셋 되었습니다.';
  SWSAENOBUFS              = '[%s] 사용할 수 있는 버퍼 공간이 없어서 작업을 진행할 수 없습니다.';
  SWSAEISCONN              = '[%s] [Socket %d] 소켓이 이미 접속상태에 있습니다.';
  SWSAENOTCONN             = '[%s] [Socket %d] 소켓이 접속되지 않았습니다.';
  SWSAESHUTDOWN            = '[%s] [Socket %d] 소켓이 셧다운 되었습니다.';
  SWSAETOOMANYREFS         = '';
  SWSAETIMEDOUT            = '[%s] [Socket %d] 접속이 네트웍 실패나 상대방 시스템의 응답 실패로 인하여 드랍 되어 버렸습니다.';
  SWSAECONNREFUSED         = '[%s] [Socket %d] 접속시도가 강제로 종료되었습니다.';
  SWSAELOOP                = '';
  SWSAENAMETOOLONG         = '';
  SWSAEHOSTDOWN            = '';
  SWSAEHOSTUNREACH         = '[%s] 네트웍 시스템 장애 등에 의해서 원격호스트까지 도달 할 수 없습니다.';
  SWSAENOTEMPTY            = '';
  SWSAEPROCLIM             = '[%s] 윈속이 지원하는 최대 태스크의 수치가 한계에 도달했습니다.';
  SWSAEUSERS               = '';
  SWSAEDQUOT               = '';
  SWSAESTALE               = '';
  SWSAEREMOTE              = '';

  SWSAEDISCON              = '';

{ Extended Windows Sockets error constant definitions }

  SWSASYSNOTREADY          = '[%s] 하부 네트웍 서브시스템이 아직 준비되지 않았습니다.';
  SWSAVERNOTSUPPORTED      = '[%s] [WinSock %d.%d] 요청한 윈도즈 소켓 버전이 현재 윈도즈 소켓 시스템에서 지원하지 않습니다.';
  SWSANOTINITIALISED       = '[%s] 이 함수를 사용하기 전에 성공적인 WSAStartUp 함수의 호출이 없었습니다.';

{ Error return codes from gethostbyname() and gethostbyaddr()
  (when using the resolver). Note that these errors are
  retrieved via WSAGetLastError() and must therefore follow
  the rules for avoiding clashes with error numbers from
  specific implementations or language run-time systems.
  For this reason the codes are based at SWSABASEERR+1001.
  Note also that [WSA]NO_ADDRESS is defined only for
  compatibility purposes. }

{ Authoritative Answer: Host not found }

  SWSAHOST_NOT_FOUND       = '';
//  HOST_NOT_FOUND          = SWSAHOST_NOT_FOUND;

{ Non-Authoritative: Host not found, or SERVERFAIL }

  SWSATRY_AGAIN            = '';
//  TRY_AGAIN               = SWSATRY_AGAIN;

{ Non recoverable errors, FORMERR, REFUSED, NOTIMP }

  SWSANO_RECOVERY          = '';
//  NO_RECOVERY             = SWSANO_RECOVERY;

{ Valid name, no data record of requested type }

  SWSANO_DATA              = '';
//  NO_DATA                 = SWSANO_DATA;

{ no address, look for MX record }

//  SWSANO_ADDRESS           = SWSANO_DATA;
//  NO_ADDRESS              = SWSANO_ADDRESS;

type
  TLogState = (lsNormal, lsAbnormal);

var
  SF_LastError: Integer = 0;
  SF_LogFolder: String = 'C:\WMFTPAPI\Log\';
  SF_DebugFlag: Boolean = False;
  SF_CS: TCriticalSection;

function SocketInit(AddressFamily, SocketType, Protocol: Integer): TSocket;
function BindInit(Socket: TSocket; SockAddrIn: TSockAddrIn; SockAddrInLen: Integer): Integer;
function AsyncSelectInit(Socket: TSocket; WindowHandle: HWND; WindowMessage: Cardinal; Event: Int64): Integer; 
function AsyncSelectEventError(var Socket: TSocket; SelectEvent, SelectError: Word): Integer;
function ListenInit(Socket: TSocket; QueueSize: Integer): Integer;
function AcceptInit(Socket: TSocket; SockAddrIn: PSockAddrIn; SockAddrInLen: PInteger): TSocket;
function RecvInit(Socket: TSocket; var Buffer: PAnsiChar; BufferLen, Flag: Integer): Integer;
function SendInit(Socket: TSocket; var Buffer: PAnsiChar; BufferLen, Flag: Integer): Integer;
function ConnectInit(Socket: TSocket; SockAddrIn: TSockAddrIn; SockAddrInLen: Integer): Integer;
function CloseSocketInit(var Socket: TSocket): Integer;

function WriteLog(LogState: TLogState; ResStringRec: PResStringRec; const Args: array of const): Integer;

procedure SocketFuncStartup;
procedure SocketFuncCleanup;
function SocketFuncSetLogFolder(LogFolder: String): Integer;
function SocketFuncSetDebugFlag(DebugFlag: Boolean) : Integer;

function GetLocalIPAddress: String;

implementation

function SocketInit(AddressFamily, SocketType, Protocol: Integer): TSocket;
begin
  // socket open
  Result := socket(AddressFamily, SocketType, Protocol);

  if Result = INVALID_SOCKET then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['socket']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['socket']);
        WSAEAFNOSUPPORT: WriteLog(lsAbnormal, @SWSAEAFNOSUPPORT, ['socket']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['socket']);
        WSAEMFILE: WriteLog(lsAbnormal, @SWSAEMFILE, ['socket']);
        WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['socket']);
        WSAEPROTONOSUPPORT: WriteLog(lsAbnormal, @SWSAEPROTONOSUPPORT, ['socket']);
        WSAEPROTOTYPE: WriteLog(lsAbnormal, @SWSAEPROTOTYPE, ['socket']);
        WSAESOCKTNOSUPPORT: WriteLog(lsAbnormal, @SWSAESOCKTNOSUPPORT, ['socket']);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['socket']);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sSocketInit, ['socket', Result]);
end;

function BindInit(Socket: TSocket; SockAddrIn: TSockAddrIn; SockAddrInLen: Integer): Integer;
begin
  Result := bind(Socket, SockAddrIn, SockAddrInLen);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['bind']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['bind']);
        WSAEADDRINUSE: WriteLog(lsAbnormal, @SWSAEADDRINUSE, ['bind', Socket]);
        WSAEADDRNOTAVAIL: WriteLog(lsAbnormal, @SWSAEADDRNOTAVAIL, ['bind', inet_ntoa(SockAddrIn.sin_addr)]);
        WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['bind']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['bind']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['bind', Socket]);
        WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['bind']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['bind', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['bind']);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sBindInit, ['bind', Socket, inet_ntoa(SockAddrIn.sin_addr)]);
end;

function AsyncSelectInit(Socket: TSocket; WindowHandle: HWND; WindowMessage: Cardinal; Event: Int64): Integer;
begin
  Result := WSAAsyncSelect(Socket, WindowHandle, WindowMessage, Event);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['WSAAsyncSelect']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['WSAAsyncSelect']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['WSAAsyncSelect', Socket]);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['WSAAsyncSelect']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['WSAAsyncSelect', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['WSAAsyncSelect']);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sAsyncSelectInit, ['WSAAsyncSelect', Socket]);
end;

function AsyncSelectEventError(var Socket: TSocket; SelectEvent, SelectError: Word): Integer;

  procedure ConnectError;
  begin
    case SelectError of
      WSAEAFNOSUPPORT: WriteLog(lsAbnormal, @SWSAEAFNOSUPPORT, ['FD_CONNECT']);
      WSAECONNREFUSED: WriteLog(lsAbnormal, @SWSAECONNREFUSED, ['FD_CONNECT', Socket]);
      WSAENETUNREACH: WriteLog(lsAbnormal, @SWSAENETUNREACH, ['FD_CONNECT', Socket]);
      WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['FD_CONNECT']);
      WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['FD_CONNECT', Socket]);
      WSAEISCONN: WriteLog(lsAbnormal, @SWSAEISCONN, ['FD_CONNECT', Socket]);
      WSAEMFILE: WriteLog(lsAbnormal, @SWSAEMFILE, ['FD_CONNECT']);
      WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['FD_CONNECT']);
      WSAENOTCONN: WriteLog(lsAbnormal, @SWSAENOTCONN, ['FD_CONNECT', Socket]);
      WSAETIMEDOUT: WriteLog(lsAbnormal, @SWSAETIMEDOUT, ['FD_CONNECT', Socket]);
      else WriteLog(lsAbnormal, @SWSABASEERR, ['FD_CONNECT']);
    end;
    CloseSocketInit(Socket);
  end;

  procedure CloseError;
  begin
    case SelectError of
      WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['FD_CLOSE']);
      WSAECONNRESET: WriteLog(lsAbnormal, @SWSAECONNRESET, ['FD_CLOSE']);
      WSAECONNABORTED: WriteLog(lsAbnormal, @SWSAECONNABORTED, ['FD_CLOSE']);
      else WriteLog(lsAbnormal, @SWSABASEERR, ['FD_CLOSE']);
    end;
  end;

  procedure GeneralError;
  var
    nEvent: String;
  begin
    case SelectEvent of
      FD_READ: nEvent := 'FD_READ';
      FD_WRITE: nEvent := 'FD_WRITE';
      FD_OOB: nEvent := 'FD_OOB';
      FD_ACCEPT: nEvent := 'FD_ACCEPT';
      else nEvent := 'FD_UnKnown';
    end;

    case SelectError of
      WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, [nEvent]);
      else WriteLog(lsAbnormal, @SWSABASEERR, [nEvent]);
    end;
  end;

begin
  if SelectError <> 0 then
  begin
    Result := -1;
    if SF_DebugFlag then
      case SelectEvent of
        FD_CONNECT: ConnectError;
        FD_CLOSE: CloseError;
        else GeneralError;
      end;
  end
  else Result := 0;
end;

function ListenInit(Socket: TSocket; QueueSize: Integer): Integer;
begin
  Result := listen(Socket, QueueSize);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['listen']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['listen']);
        WSAEADDRINUSE: WriteLog(lsAbnormal, @SWSAEADDRINUSE, ['listen', Socket]);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['listen']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['listen', Socket]);
        WSAEISCONN: WriteLog(lsAbnormal, @SWSAEISCONN, ['listen', Socket]);
        WSAEMFILE: WriteLog(lsAbnormal, @SWSAEMFILE, ['listen']);
        WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['listen']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['listen', Socket]);
        WSAEOPNOTSUPP: WriteLog(lsAbnormal, @SWSAEOPNOTSUPP, ['listen', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['listen']);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sListenInit, ['listen', Socket]);
end;

function AcceptInit(Socket: TSocket; SockAddrIn: PSockAddrIn; SockAddrInLen: PInteger): TSocket;
var
  nAddr: TSockAddrIn;
  nLen: Integer;
begin
  Result := accept(Socket, @SockAddrIn^, @SockAddrInLen^);

  if Result = INVALID_SOCKET then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['accept']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['accept']);
        WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['accept']);
        WSAEINTR: WriteLog(lsAbnormal, @SWSAEINTR, ['accept']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['accept']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['accept', Socket]);
        WSAEMFILE: WriteLog(lsAbnormal, @SWSAEMFILE, ['accept']);
        WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['accept']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['accept', Socket]);
        WSAEOPNOTSUPP: WriteLog(lsAbnormal, @SWSAEOPNOTSUPP, ['accept', Socket]);
        WSAEWOULDBLOCK: //WriteLog(lsAbnormal, @SWSAEWOULDBLOCK, ['accept', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['accept']);
      end;
  end
  else if SF_DebugFlag then
  begin
    nLen := SizeOf(TSockAddrIn);
    getpeername(Result, nAddr, nLen);
    WriteLog(lsNormal, @sAcceptInit, ['accept', Result, inet_ntoa(nAddr.sin_addr)]);
  end;
end;

function RecvInit(Socket: TSocket; var Buffer: PAnsiChar; BufferLen, Flag: Integer): Integer;
begin
  Result := recv(Socket, Buffer^, BufferLen, Flag);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['recv']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['recv']);
        WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['recv']);
        WSAENOTCONN: WriteLog(lsAbnormal, @SWSAENOTCONN, ['recv', Socket]);
        WSAEINTR: WriteLog(lsAbnormal, @SWSAEINTR, ['recv']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['recv']);
        WSAENETRESET: WriteLog(lsAbnormal, @SWSAENETRESET, ['recv']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['recv', Socket]);
        WSAEOPNOTSUPP: WriteLog(lsAbnormal, @SWSAEOPNOTSUPP, ['recv', Socket]);
        WSAESHUTDOWN: WriteLog(lsAbnormal, @SWSAESHUTDOWN, ['recv', Socket]);
        WSAEMSGSIZE: WriteLog(lsAbnormal, @SWSAEMSGSIZE, ['recv']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['recv', Socket]);
        WSAECONNABORTED: WriteLog(lsAbnormal, @SWSAECONNABORTED, ['recv']);
        WSAETIMEDOUT: WriteLog(lsAbnormal, @SWSAETIMEDOUT, ['recv', Socket]);
        WSAECONNRESET: WriteLog(lsAbnormal, @SWSAECONNRESET, ['recv']);
        WSAEWOULDBLOCK: //WriteLog(lsAbnormal, @SWSAEWOULDBLOCK, ['recv', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['recv']);
      end;
  end
  else if SF_DebugFlag and (Result = 0) then WriteLog(lsNormal, @sRecvDataZero, ['recv', Socket]);
//  else if SF_DebugFlag then WriteLog(lsNormal, @sRecvInit, ['recv', Socket, Result]);
end;

function SendInit(Socket: TSocket; var Buffer: PAnsiChar; BufferLen, Flag: Integer): Integer;
begin
  Result := send(Socket, Buffer^, BufferLen, Flag);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['send']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['send']);
        WSAEACCES: WriteLog(lsAbnormal, @SWSAEACCES, ['send', Socket]);
        WSAEINTR: WriteLog(lsAbnormal, @SWSAEINTR, ['send']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['send']);
        WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['send']);
        WSAENETRESET: WriteLog(lsAbnormal, @SWSAENETRESET, ['send']);
        WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['send']);
        WSAENOTCONN: WriteLog(lsAbnormal, @SWSAENOTCONN, ['send', Socket]);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['send', Socket]);
        WSAEOPNOTSUPP: WriteLog(lsAbnormal, @SWSAEOPNOTSUPP, ['send', Socket]);
        WSAESHUTDOWN: WriteLog(lsAbnormal, @SWSAESHUTDOWN, ['send', Socket]);
        WSAEMSGSIZE: WriteLog(lsAbnormal, @SWSAEMSGSIZE, ['send']);
        WSAEHOSTUNREACH: WriteLog(lsAbnormal, @SWSAEHOSTUNREACH, ['send']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['send', Socket]);
        WSAECONNABORTED: WriteLog(lsAbnormal, @SWSAECONNABORTED, ['send']);
        WSAECONNRESET: WriteLog(lsAbnormal, @SWSAECONNRESET, ['send']);
        WSAETIMEDOUT: WriteLog(lsAbnormal, @SWSAETIMEDOUT, ['send', Socket]);
        WSAEWOULDBLOCK: //WriteLog(lsAbnormal, @SWSAEWOULDBLOCK, ['send', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['send']);
      end;
  end
  else if SF_DebugFlag and (Result <> BufferLen) then WriteLog(lsNormal, @sSendDataInvalid, ['send', Socket, BufferLen, Result]);
//  else if SF_DebugFlag then WriteLog(lsNormal, @sSendInit, ['send', Socket, Result]);
end;

function ConnectInit(Socket: TSocket; SockAddrIn: TSockAddrIn; SockAddrInLen: Integer): Integer;
var
  nAddr: TSockAddrIn;
  nLen: Integer;
begin
  Result := connect(Socket, SockAddrIn, SockAddrInLen);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['connect']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['connect']);
        WSAEADDRINUSE: WriteLog(lsAbnormal, @SWSAENETDOWN, ['connect']);
        WSAEINTR: WriteLog(lsAbnormal, @SWSAEINTR, ['connect']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['connect']);
        WSAEALREADY: WriteLog(lsAbnormal, @SWSAEALREADY, ['connect', Socket, inet_ntoa(SockAddrIn.sin_addr)]);
        WSAEADDRNOTAVAIL: WriteLog(lsAbnormal, @SWSAEADDRNOTAVAIL, ['connect', inet_ntoa(SockAddrIn.sin_addr)]);
        WSAEAFNOSUPPORT: WriteLog(lsAbnormal, @SWSAEAFNOSUPPORT, ['connect']);
        WSAECONNREFUSED: WriteLog(lsAbnormal, @SWSAECONNREFUSED, ['connect', Socket]);
        WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['connect']);
        WSAEINVAL: WriteLog(lsAbnormal, @SWSAEINVAL, ['connect', Socket]);
        WSAEISCONN: WriteLog(lsAbnormal, @SWSAEISCONN, ['connect', Socket]);
        WSAENETUNREACH: WriteLog(lsAbnormal, @SWSAENETUNREACH, ['connect', Socket]);
        WSAENOBUFS: WriteLog(lsAbnormal, @SWSAENOBUFS, ['connect']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['connect', Socket]);
        WSAETIMEDOUT: WriteLog(lsAbnormal, @SWSAETIMEDOUT, ['connect', Socket]);
        WSAEACCES: WriteLog(lsAbnormal, @SWSAEACCES, ['connect', Socket]);
        WSAEWOULDBLOCK: ;//WriteLog(lsNormal, @sConnectInit, ['connect', Socket, inet_ntoa(SockAddrIn.sin_addr), ntohs(SockAddrIn.sin_port)]); // 비동기 소켓일 경우 error가 아님
        else WriteLog(lsAbnormal, @SWSABASEERR, ['connect']);
  //      WriteLog(lsAbnormal, @sDescription, [IntToHex(SF_LastError, 4)]);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sConnectInit, ['connect', Socket, inet_ntoa(SockAddrIn.sin_addr), ntohs(SockAddrIn.sin_port)]);
end;

function CloseSocketInit(var Socket: TSocket): Integer;
begin
  Result := closesocket(Socket);

  if Result = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['closesocket']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['closesocket']);
        WSAENOTSOCK: WriteLog(lsAbnormal, @SWSAENOTSOCK, ['closesocket', Socket]);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['closesocket']);
        WSAEINTR: WriteLog(lsAbnormal, @SWSAEINTR, ['closesocket']);
        WSAEWOULDBLOCK: //WriteLog(lsAbNormal, @SWSAEWOULDBLOCK, ['closesocket', Socket]);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['closesocket']);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sCloseSocketInit, ['closesocket', Socket]);
  Socket := INVALID_SOCKET;
end;

function WriteLog(LogState: TLogState; ResStringRec: PResStringRec; const Args: array of const): Integer;
var
  nFileHandle: Integer;
  nFile: TextFile;
  nLogDateTime: String;
  nLogDir, nLogFile: String;
  FileStream: TFileStream;
  LogString: AnsiString;
  Buffer: Pointer;
begin
  if (SF_CS <> nil) then SF_CS.Enter;
  try
  //  nLogDir := ExtractFilePath(Application.ExeName) + 'Log\' + FormatDateTime('YYYY-MM', Date) + '\';

//    nLogDir := SF_LogFolder + FormatDateTime('YYYY-MM', Date) + '\';
    nLogDir := TPath.Combine(SF_LogFolder, FormatDateTime('YYYY-MM', Date));
//    nLogFile := nLogDir + FormatDateTime('YYYY-MM-DD', Date) + '.log';
    nLogFile := TPath.Combine(nLogDir,  Format('%s_%s', [FormatDateTime('YYYY-MM-DD', Date), 'WMFTP.log']));
    nLogDateTime := FormatDateTime('YYYY-MM-DD tt', Now);

    // Log directory
    if not DirectoryExists(nLogDir) then
      if not ForceDirectories(nLogDir) then
      begin
//        MessageBeep(MB_ICONERROR);
//        Application.MessageBox(PChar(Format('Cannot create log directory %s', [nLogDir])), PChar(Application.Title), MB_OK or MB_ICONERROR);
        exit;
      end;

    try
      if not FileExists(nLogFile) then
        FileStream := TFileStream.Create(nLogFile, fmCreate or fmShareDenyNone)
      else FileStream := TFileStream.Create(nLogFile, fmOpenWrite or fmShareDenyNone);
      try
        FileStream.Position := FileStream.Size;
        case LogState of
          lsNormal : LogString := Format('[%s] %s'#13#10, [nLogDateTime, Format(LoadResString(ResStringRec), Args)]);
          lsAbnormal : LogString := Format('[%s] [Error] %s'#13#10, [nLogDateTime, Format(LoadResString(ResStringRec), Args)]);
          else LogString := '';
        end;
    try
        GetMem(Buffer, Length(LogString));
        try
          FillChar(Buffer^, Length(LogString), #0);
          Move(LogString[1], Buffer^, Length(LogString));
          FileStream.Write(Buffer^, Length(LogString));
        finally
          FreeMemory(Buffer);
        end;
    except
//      MessageBeep(MB_ICONERROR);
//      Application.MessageBox(PChar('Error'), PChar(Application.Title), MB_OK or MB_ICONERROR);
      exit;
    end;
      finally
        FileStream.Free;
      end;
    except
//      MessageBeep(MB_ICONERROR);
//      Application.MessageBox(PChar(Format('Cannot create or open log file %s', [nLogFile])), PChar(Application.Title), MB_OK or MB_ICONERROR);
      exit;
    end;
  finally
    if (SF_CS <> nil) then SF_CS.Leave;
  end;
end;

procedure SocketFuncStartup;
var
  wLow, wHigh: Word;
  ErrorCode: Integer;
  WSAData: TWSAData;
begin
  SF_CS := TCriticalSection.Create;
  wLow := 2;
  wHigh := 2;
  ErrorCode := WSAStartup(MakeLong(wLow, wHigh), WSAData);

  if SF_DebugFlag then
    case ErrorCode of
      0: WriteLog(lsNormal, @sWinSockStartup, ['WSAStartup', wLow, wHigh]);
      WSASYSNOTREADY: WriteLog(lsAbnormal, @SWSASYSNOTREADY, ['WSAStartup']);
      WSAVERNOTSUPPORTED: WriteLog(lsAbnormal, @SWSAVERNOTSUPPORTED, ['WSAStartup']);
      WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['WSAStartup']);
      WSAEPROCLIM: WriteLog(lsAbnormal, @SWSAEPROCLIM, ['WSAStartup']);
      WSAEFAULT: WriteLog(lsAbnormal, @SWSAEFAULT, ['WSAStartup']);
      else WriteLog(lsAbnormal, @SWSABASEERR, ['WSAStartup']);
    end;
end;

procedure SocketFuncCleanup;
var
  ErrorCode: Integer;
begin
  ErrorCode := WSACleanup;

  if ErrorCode = SOCKET_ERROR then
  begin
    SF_LastError := WSAGetLastError;
    if SF_DebugFlag then
      case SF_LastError of
        WSANOTINITIALISED: WriteLog(lsAbnormal, @SWSANOTINITIALISED, ['WSACleanup']);
        WSAENETDOWN: WriteLog(lsAbnormal, @SWSAENETDOWN, ['WSACleanup']);
        WSAEINPROGRESS: WriteLog(lsAbnormal, @SWSAEINPROGRESS, ['WSACleanup']);
        else WriteLog(lsAbnormal, @SWSABASEERR, ['WSACleanup']);
      end;
  end
  else if SF_DebugFlag then WriteLog(lsNormal, @sWinSockCleanup, ['WSACleanup']);
  SF_CS.Free;
end;

function SocketFuncSetLogFolder(LogFolder: String): Integer;
begin
  SF_LogFolder := LogFolder;
  Result := 0;
end;

function SocketFuncSetDebugFlag(DebugFlag: Boolean): Integer;
begin
  SF_DebugFlag := DebugFlag;
  Result := 0;
end;

function GetLocalIPAddress: String;
var
  WSAData: TWSAData;
  LocalName: array[0..255] of AnsiChar;
  Host: PHostEnt;
  Address: PAnsiChar;
begin
  Result := '';
  if (WSAStartup(MAKEWORD(1, 1), WSAData) <> 0) then exit;
  if (gethostname(LocalName, SizeOf(LocalName)) = SOCKET_ERROR) then exit;
  Host := gethostbyname(LocalName);
  if Host = nil then exit;
  Address := PAnsiChar(Host.h_addr_list^);
  Result := inet_ntoa(PInAddr(Address)^);
  WSACleanup();
end;

end.
