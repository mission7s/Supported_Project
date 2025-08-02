unit TestADCK4AI48Consts;

{$MINENUMSIZE 4}

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	K4AI48_DLL_NAME = 'ADCK4AI48.DLL';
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

  TStatusMode = (
    smAuto,
    smManual
    );

  TPortState = (
    psNormal = 0,
    psNoCarrier = 1,
    psCrcError = 2,
    psSilence = 3,
    psClip = 4
    );

  TPortStatus = record
    In1: TPortState;
    In2: TPortState;
    In3: TPortState;
    In4: TPortState;
    Out1: Byte;
    Out2: Byte;
    StatusMode: TStatusMode;
  end;

const
  ControlTypeNames: array[ctSerial..ctSocket] of String =
    (
      'SERIAL',
      'SOCKET'
    );

type
  // Callback function
  TConnectChangedCallBackProc = procedure(ADeviceID: Integer; AConnected: Boolean); stdcall;
  PConnectChangedCallBackProc = ^TConnectChangedCallBackProc;

  TStatusChangedCallBackProc = procedure(ADeviceID: Integer; APortStatus: TPortStatus); stdcall;
  PStatusChangedCallBackProc = ^TStatusChangedCallBackProc;

// Device management
function K4AI48AddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48AddDevice';
function K4AI48AddDeviceSerial(ADeviceName: PChar; ASerialControl: TSerialControl; var ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48AddDeviceSerial';
function K4AI48AddDeviceSocket(ADeviceName: PChar; ASocketControl: TSocketControl; var ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48AddDeviceSocket';
function K4AI48DeleteDevice(ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48DeleteDevice';
function K4AI48GetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48GetDeviceIDByName';
function K4AI48GetDeviceCount(var ADeviceCount: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48GetDeviceCount';
function K4AI48ClearDevice: Integer; external K4AI48_DLL_NAME name 'K4AI48ClearDevice';
function K4AI48LogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48LogEnabled';
function K4AI48LogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48LogPath';
function K4AI48LogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48LogExt';
function K4AI48SetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48SetTimeOut';
function K4AI48SetAutoStatus(ADeviceID: Integer; AAutoStatus: Boolean): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48SetAutoStatus';
function K4AI48SetAutoStatusInterval(ADeviceID: Integer; AInterval: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48SetAutoStatusInterval';
function K4AI48SetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48SetFlushBuffers';
function K4AI48CallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48CallbackConnectChanged';
function K4AI48CallbackStatusChanged(ADeviceID: Integer; ACallbackFunc: PStatusChangedCallBackProc): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48CallbackStatusChanged';

// Device connect
function K4AI48Connect(ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48Connect';
function K4AI48Disconnect(ADeviceID: Integer): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48Disconnect';

// Commands
function K4AI48GetSystemStatus(ADeviceID: Integer; var AModel: PChar; var ARemote: Word): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48GetSystemStatus';
function K4AI48GetPortStatus(ADeviceID: Integer; var APortStatus: TPortStatus): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48GetPortStatus';
function K4AI48SetPort(ADeviceID: Integer; AOutPort, AInPort: Byte): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48SetPort';
function K4AI48SetManualMode(ADeviceID: Integer; AStatusMode: TStatusMode): Integer; stdcall; external K4AI48_DLL_NAME name 'K4AI48SetManualMode';

implementation

end.
