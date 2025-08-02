unit TestADCVDCPConsts;

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	VDCP_DLL_NAME = 'ADCVDCP.DLL';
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

const
  ControlTypeNames: array[ctSerial..ctSocket] of String =
    (
      'SERIAL',
      'SOCKET'
    );

// Device management
function VDCPAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPAddDevice';
function VDCPDeleteDevice(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPDeleteDevice';

// Device connect
function VDCPConnect(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPConnect';
function VDCPDisconnect(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPDisconnect';

// Immdiate Commands (0X10)
function VDCPStop(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPStop';
function VDCPPlay(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPPlay';
function VDCPRec(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPRec';
function VDCPFreeze(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPFreeze';
function VDCPPause(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPPause';
function VDCPStep(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPStep';
function VDCPContinue(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPContinue';
function VDCPJog(ADeviceID: Integer; AFrameOrSpeed: Double): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPJog';
function VDCPShuttle(ADeviceID: Integer; ASpeed: Double): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPShuttle';
function VDCPUnfreeze(ADeviceID: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPUnfreeze';
function VDCPEEMode(ADeviceID: Integer; AMode: Boolean): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPEEMode';

// Preset/Select Commands (0X20, 0XA0)
function VDCPIDRename(ADeviceID: Integer; ASourceID, ATargetID: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPIDRename';
function VDCPClosePort(ADeviceID, APortNumber: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPClosePort';
function VDCPSelectPort(ADeviceID, APortNumber: Integer): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPSelectPort';
function VDCPRecordCue(ADeviceID: Integer; AID, ADurationTC: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPRecordCue';
function VDCPPlayCue(ADeviceID: Integer; AID: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPPlayCue';
function VDCPPlayCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPPlayCueWithData';
function VDCPRecordCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPRecordCueWithData';
function VDCPIDDelete(ADeviceID: Integer; AID: PChar): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPIDDelete';

// Sense Queries (0X30, 0XB0)
function VDCPOpen(ADeviceID, APortNumber: Integer; ALockMode: Byte): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPOpen';
function VDCPGetPortStateStatus(ADeviceID: Integer; var APortStateStatus: TPortStateStatus): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPGetPortStateStatus';
function VDCPGetPositionRequest(ADeviceID: Integer; APositionType: TPositionType; var ATC: array of Char): Integer; stdcall; external VDCP_DLL_NAME name 'VDCPGetPositionRequest';

implementation

end.
