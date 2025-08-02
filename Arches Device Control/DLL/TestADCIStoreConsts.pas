unit TestADCIStoreConsts;

{$MINENUMSIZE 4}

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	ISTORE_DLL_NAME = 'ADCIStore.DLL';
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

const
  ControlTypeNames: array[ctSerial..ctSocket] of String =
    (
      'SERIAL',
      'SOCKET'
    );

type
  TDataBufs = array of PChar;
  PDataBufs = ^TDataBufs;

// Device management
function IStoreAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreAddDevice';
function IStoreDeleteDevice(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreDeleteDevice';
function IStoreGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreGetDeviceIDByName';
function IStoreGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreGetDeviceCount';
function IStoreClearDevice: Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreClearDevice';
function IStoreLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreLogEnabled';
function IStoreLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreLogPath';
function IStoreLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreLogExt';
function IStoreSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreSetTimeOut';
function IStoreSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreSetFlushBuffers';

// Device connect
function IStoreConnect(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreConnect';
function IStoreDisconnect(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreDisconnect';

// User
function IStoreUser(ADeviceID: Integer; AUserID: PChar): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreUser';

// Password
function IStorePassword(ADeviceID: Integer; APassword: PChar): Integer; stdcall; external ISTORE_DLL_NAME name 'IStorePassword';

// Y Commands
function IStoreRead(ADeviceID: Integer; ASceneID: PChar): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreRead';
function IStoreErase(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreErase';
function IStoreDissolve(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreDissolve';
function IStoreSlide(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreSlide';
function IStoreVenetian(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreVenetian';
function IStoreTake(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreTake';
function IStorePlay(ADeviceID: Integer): Integer; stdcall; external ISTORE_DLL_NAME name 'IStorePlay';
function IStoreUserCommand(ADeviceID: Integer; ACommand: PChar): Integer; stdcall; external ISTORE_DLL_NAME name 'IStoreUserCommand';

implementation

end.
