unit TestADCNVisionConsts;

{$MINENUMSIZE 4}

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	NVISION_DLL_NAME = 'ADCNVision.DLL';
  IP_LEN = 40;
  DEVICENAME_LEN = 40;

type
  // Control Type
  TControlType = (ctSerial, ctSocket);

  // COM Port Type
  TComPortType = (ptRS232, ptRS422, ptRS485);

  // COM Port Baud Rates
  TComPortBaudRate = (br2400, br4800, br9600, br14400, br19200,
                      br38400, br56000, br57600, br115200);

  // COM Port Data Bits
  TComPortDataBits = (db5Bits, db6Bits, db7BITS, db8BITS);

  // COM Port Stop Bits
  TComPortStopBits = (sb1Bits, sb1HalfBits, sb2Bits );

  // COM Port Parity
  TComPortParity = (ptNone, ptOdd, ptEven, ptMark, ptSpace);

  // COM Port Hardware Handshaking
  TComPortHwHandshaking = (hhNone, hhNoneRtsOn, hhRtsCts);

  // COM Port Software Handshaing
  TComPortSwHandshaking = (shNone, shXOnXOff);

type
  TSerialControl = record
    PortNum: Word;
    PortType: TComPortType;
    PortBaudRate: TComPortBaudRate;
    PortParity: TComPortParity;
    PortDataBits: TComPortDataBits;
    PortStopBits: TComPortStopBits;
//    PortFrameDelay: Word;
  end;
  PSerialControl = ^TSerialControl;

  TSocketControl = record
    HostIP: array[0..IP_LEN] of Char;
    HostPort: Word;
  end;
  PSocketControl = ^TSocketControl;

  TDevice = record
    Name: array[0..DEVICENAME_LEN] of Char;
    ControlType: TControlType;
    case TControlType of
      ctSerial: (SerialControl: TSerialControl);
      ctSocket: (SocketControl: TSocketControl);
  end;

  TLockStatus = packed record
    Level: Byte;              // Level
    LockID: Byte;
    LockAD: Byte;
    case vType: Byte of       // 0X00: Source
                              // 0X01: Destnation
        0: (Source: Word);
        1: (Destnation: Word);
  end;

  TProtectStatus = packed record
    Level: Byte;              // Level
    ProtectID: Byte;
    ProtectAD: Byte;
    case vType: Byte of       // 0X00: Source
                              // 0X01: Destnation
        0: (Source: Word);
        1: (Destnation: Word);
  end;

  TLockProtectStatus = packed record
    Level: Byte;              // Level
    LockProtectID: Byte;
    LockProtectAD: Byte;
    case vType: Byte of       // 0X00: Source
                              // 0X01: Destnation
        0: (Source: Word);
        1: (Destination: Word);
  end;

  TRouterStatus = packed record
    Level: Byte;              // Level
    Source: Word;             // Source
    Destination: Word;        // Destination
    LockProtectFlag: Byte;    // Locked & Protected Flag
                              // Bit 0: 0 = source unlocked, 1 = source locked
                              // Bit 1: 0 = source unprotected, 1 = source protected
                              // Bit 2: 0 = destination unlocked, 1 = destination locked
                              // Bit 3: 0 = destination unprotected, 1 = destination protected
                              // Bit 4: reserved
                              // Bit 5: reserved
                              // Bit 6: reserved
                              // Bit 7: reserved
  end;

  TStatus = packed record
     case vType: Byte of      // 0XD0: Status
                              // 0XD3: Source Lock
                              // 0XD4: Source Protect
                              // 0XD5: Destination Lock
                              // 0XD6: Destination Protect
        0: (RouterStatus: TRouterStatus);
        1: (SourceLock: Boolean;
            SourceLockStatus: TLockProtectStatus);
        2: (SourceProtect: Boolean;
            SourceProtectStatus: TLockProtectStatus);
        3: (DestinationLock: Boolean;
            DestinationLockStatus: TLockProtectStatus;);
        4: (DestinationProtect: Boolean;
            DestinationProtectStatus: TLockProtectStatus);
  end;

  TLevelConfiguration = packed record
    Level: Byte;
    SignalType: Byte;
    SourceStart: Word;
    SourceEnd: Word;
    SourceControllerOffset: Word;
    SourceNull: Word;
    DestinationStart: Word;
    DestinationEnd: Word;
    DestinationControllerOffset: Word;
  end;

const
  ControlTypeNames: array[ctSerial..ctSocket] of String =
    (
      'SERIAL',
      'SOCKET'
    );

// Device management
function NVisionAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionAddDevice';
function NVisionDeleteDevice(ADeviceID: Integer): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionDeleteDevice';
function NVisionGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionGetDeviceIDByName';
function NVisionGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionGetDeviceCount';
function NVisionClearDevice: Integer; external NVISION_DLL_NAME name 'NVisionClearDevice';
function NVisionLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionLogEnabled';
function NVisionLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionLogPath';
function NVisionLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionLogExt';
function NVisionSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionSetTimeOut';
function NVisionSetFlushBuffers(ADeviceID: Integer; AFlushInBuf, AFlushOutBuf: Boolean): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionSetFlushBuffers';

// Device connect
function NVisionConnect(ADeviceID: Integer): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionConnect';
function NVisionDisconnect(ADeviceID: Integer): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionDisconnect';

// Router Control Command Messages
function NVisionTake(ADeviceID: Integer; ALevel: Byte; ASource, ADestination: Word; var AStatus: TStatus): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionTake';
function NVisionGetDestinationStatus(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ARouterStatus: TRouterStatus): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionGetDestinationStatus';
function NVisionLockDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionLockDestination';
function NVisionProtectDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionProtectDestination';
function NVisionReleaseSource(ADeviceID: Integer; ALevel: Byte; ASource: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionReleaseSource';
function NVisionReleaseDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionReleaseDestination';
function NVisionGetLevelConfigration(ADeviceID: Integer; ALevel: Byte; var ALevelConfiguration: TLevelConfiguration): Integer; stdcall; external NVISION_DLL_NAME name 'NVisionGetLevelConfigration';

implementation

end.
