unit TestADSVDCPConsts;

{$MINENUMSIZE 4}

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	VDCP_DLL_NAME = 'ADSVDCP.DLL';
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

  TPortStateStatus = record
    Idle: Boolean;
    Cue: Boolean;
    PlayRecord: Boolean;
    Still: Boolean;
    Jog: Boolean;
    Shuttle: Boolean;
    PortBusy: Boolean;
    CueDone: Boolean;
  end;

  TPortSystemStatus = record
    IDsAdded: Boolean;
    IDsDeleted: Boolean;
    IDsAddedToPeerArch: Boolean;
    NoTimeCode: Boolean;
  end;

  TPortErrorStatus = record
    SystemError: Boolean;
    IllegalValue: Boolean;
    InvalidPort: Boolean;
    WrongPortType: Boolean;
    PortLocked: Boolean;
    NotEnoughDiskSpace: Boolean;
    CmdWhileBusy: Boolean;
    NotSupported: Boolean;
    InvalidID: Boolean;
    IDNotFound: Boolean;
    IDAleadyExists: Boolean;
    IDStillRecording: Boolean;
    IDCuedOrPlaying: Boolean;
    XFerFailed: Boolean;
    XFerComplete: Boolean;
    IDDeleteProtected: Boolean;
    NotInCueState: Boolean;
    CueNotDone: Boolean;
    PortNotIdle: Boolean;
    PortActive: Boolean;
    PortIdle: Boolean;
    OperationFailed: Boolean;
    SystemReboot: Boolean;
  end;

  TPositionType = (ptCurrent, ptRemain);

  TIDRequest = record
    InDisk: Boolean;
    InMarkedForXFer: Boolean;
    InRemoteSystem: Boolean;
    DeleteProtected: Boolean;
    InArchive: Boolean;
    ArchivePending: Boolean;
    InXFer: Boolean;
    OperationPending: Boolean;
  end;

const
  ControlTypeNames: array[ctSerial..ctSocket] of String =
    (
      'SERIAL',
      'SOCKET'
    );

type
  // Callback function
  TDataEventCallBackProc = procedure(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: PChar; ADataSize: Integer) of object;
  PDataEventCallBackProc = ^TDataEventCallBackProc;

// Device management
function VDCPAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPAddDevice';
function VDCPDeleteDevice(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPDeleteDevice';
function VDCPGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPGetDeviceIDByName';
function VDCPGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPGetDeviceCount';
function VDCPClearDevice: Integer; external VDCP_DLL_NAME name 'VDCPClearDevice';
function VDCPLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPLogEnabled';
function VDCPLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPLogPath';
function VDCPLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPLogExt';
function VDCPSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPSetTimeOut';
function VDCPSetFlushBuffers(ADeviceID: Integer; AFlushInBuf, AFlushOutBuf: Boolean): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPSetFlushBuffers';
function VDCPCallbackDataEvent(ADeviceID: Integer; ACallbackFunc: PDataEventCallBackProc): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPCallbackDataEvent';

// Device connect
function VDCPConnect(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPConnect';
function VDCPDisconnect(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPDisconnect';

// Transmit Commands
function VDCPTransmitResponse(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: PChar; ADataSize: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPTransmitResponse';
function VDCPTransmitAck(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPTransmitAck';
function VDCPTransmitNack(ADeviceID: Integer; AValue: Word): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPTransmitNack';

implementation

end.
