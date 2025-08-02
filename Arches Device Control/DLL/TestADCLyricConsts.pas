unit TestADCLyricConsts;

{$MINENUMSIZE 4}

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	LYRIC_DLL_NAME = 'ADCLyric.DLL';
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
function LyricAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricAddDevice';
function LyricDeleteDevice(ADeviceID: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricDeleteDevice';
function LyricGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricGetDeviceIDByName';
function LyricGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricGetDeviceCount';
function LyricClearDevice: Integer; stdcall; external LYRIC_DLL_NAME name 'LyricClearDevice';
function LyricLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricLogEnabled';
function LyricLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricLogPath';
function LyricLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricLogExt';
function LyricSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricSetTimeOut';
function LyricSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricSetFlushBuffers';

// Device connect
function LyricConnect(ADeviceID: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricConnect';
function LyricDisconnect(ADeviceID: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricDisconnect';

// E Commands - Send and Execute Macros
function LyricExecuteMacros(ADeviceID: Integer; AMacroBufs: PDataBufs): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricExecuteMacros';

// V Commands - Special Effects and Control
function LyricRead(ADeviceID: Integer; AFrameBuffer: Byte; AMsgNo: Integer; ADisplayMode: Byte; ADataBufs: PDataBufs): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricRead';
function LyricReadMessage(ADeviceID: Integer; AFrameBuffer: Byte; AMsgNo: Integer; ADisplayMode: Byte; ADataBufs: PDataBufs): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricReadMessage';

// Y Commands - Assorted
function LyricErasesCLIAcute(ADeviceID: Integer): Integer; stdcall; external LYRIC_DLL_NAME name 'ErasesCLIAcute';
function LyricClearFrameBuffer(ADeviceID: Integer; AFrameBuffer: Byte): Integer; stdcall; external LYRIC_DLL_NAME name 'LyricClearFrameBuffer';

implementation

end.
