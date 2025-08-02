unit TestADCBVWConsts;

{$MINENUMSIZE 4}

interface

const
  D_OK    = 0;
  D_FALSE = 1;

	BVW_DLL_NAME = 'ADCBVW.DLL';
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

  TTimerMode = (tmTimecode, tmTimer1);
  TTapeDirection = (tdFWD, tdREV);
  TDTTraceMode = (dtField, dtFrame);

  TStatusSense = record
    // Data 0
    Local: Boolean;
    HeadError: Boolean;
    TapeTrouble: Boolean;
    RefVdMissing: Boolean;
    CassetteOut: Boolean;
    // Data 1
    Play: Boolean;
    Rec: Boolean;
    FastFoward: Boolean;
    Rewind: Boolean;
    Eject: Boolean;
    Stop: Boolean;
    TensionRelease: Boolean;
    StandBy: Boolean;
    // Data 2
    CueUpComplete: Boolean;
    Still: Boolean;
    TapeDirection: TTapeDirection;
    VarMode: Boolean;
    Jog: Boolean;
    Shuttle: Boolean;
    TsoMode: Boolean;
    ServoLock: Boolean;
    // Data 3
    InMode: Boolean;
    OutMode: Boolean;
    AudioIn: Boolean;
    AudioOut: Boolean;
    CFMode: Boolean;
    FreezeOn: Boolean;
    AutoMode: Boolean;
    // Data 4
    PrerollOrCueUp: Boolean;
    Preview: Boolean;
    AutoEdit: Boolean;
    Review: Boolean;
    Edit: Boolean;
    FullEEOn: Boolean;
    SelectEEOn: Boolean;
    // Data 5
    A1Cue: Boolean;
    A2Cue: Boolean;
    TimeCodeLTC: Boolean;
    Video: Boolean;
    Assemble: Boolean;
    Insert: Boolean;
    // Data 6
    LampREV: Boolean;
    LampFWD: Boolean;
    LampStill: Boolean;
    // Data 7
    InOutStatus: Boolean;
    SyncActive: Boolean;
    AudioSplit: Boolean;
    VarMemoryActive: Boolean;
    VarMemoryMode: Boolean;
    // Data 8
    RecInhibit: Boolean;
    SystemAlarm: Boolean;
    ServoAlarm: Boolean;
    ColorFrameLock: Boolean;
    EndOfTape: Boolean;
    NearEndOfTape: Boolean;
    LostLock: Boolean;
    BuzzerOn: Boolean;
    // Data 9
    VideoLack: Boolean;
    FunctionAbort: Boolean;
    // Data A
    FeedMode: Boolean;
    FeedReady: Boolean;
    FeedExecute: Boolean;
    // Data B
    DTTraceMode: TDTTraceMode;
    // Data C
    DA1: Boolean;
    DA2: Boolean;
    DA3: Boolean;
    DA4: Boolean;
    DA5: Boolean;
    DA6: Boolean;
    DA7: Boolean;
    DA8: Boolean;
    // Data D
    Thread: Boolean;
    TapeEnd: Boolean;
    TapeTop: Boolean;
    // Data E
    DA9: Boolean;
    DA10: Boolean;
    DA11: Boolean;
    DA12: Boolean;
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

  TTimeCodeChangedCallBackProc = procedure(ADeviceID: Integer; ADropFrame: Boolean; ATC, AUB: PChar); stdcall;
  PTimeCodeChangedCallBackProc = ^TTimeCodeChangedCallBackProc;

  TTimerModeChangedCallBackProc = procedure(ADeviceID: Integer; ATimerMode: TTimerMode); stdcall;
  PTimerModeChangedCallBackProc = ^TTimerModeChangedCallBackProc;

  TStatusChangedCallBackProc = procedure(ADeviceID: Integer; AStatusSense: TStatusSense); stdcall;
  PStatusChangedCallBackProc = ^TStatusChangedCallBackProc;

// Device management
function BVWAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWAddDevice';
function BVWDeleteDevice(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWDeleteDevice';
function BVWGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWGetDeviceIDByName';
function BVWGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWGetDeviceCount';
function BVWClearDevice: Integer; external BVW_DLL_NAME name 'BVWClearDevice';
function BVWLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall; external BVW_DLL_NAME name 'BVWLogEnabled';
function BVWLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall; external BVW_DLL_NAME name 'BVWLogPath';
function BVWLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall; external BVW_DLL_NAME name 'BVWLogExt';
function BVWSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall; external BVW_DLL_NAME name 'BVWSetTimeOut';
function BVWSetAutoStatus(ADeviceID: Integer; AAutoState: Boolean): Integer; stdcall; external BVW_DLL_NAME name 'BVWSetAutoStatus';
function BVWSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall; external BVW_DLL_NAME name 'BVWSetFlushBuffers';
function BVWCallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall; external BVW_DLL_NAME name 'BVWCallbackConnectChanged';
function BVWCallbackTimeCodeChanged(ADeviceID: Integer; ACallbackFunc: PTimeCodeChangedCallBackProc): Integer; stdcall; external BVW_DLL_NAME name 'BVWCallbackTimeCodeChanged';
function BVWCallbackTimerModeChanged(ADeviceID: Integer; ACallbackFunc: PTimerModeChangedCallBackProc): Integer; stdcall; external BVW_DLL_NAME name 'BVWCallbackTimerModeChanged';
function BVWCallbackStatusChanged(ADeviceID: Integer; ACallbackFunc: PStatusChangedCallBackProc): Integer; stdcall; external BVW_DLL_NAME name 'BVWCallbackStatusChanged';

// Device connect
function BVWConnect(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWConnect';
function BVWDisconnect(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWDisconnect';

// Transport Control (0X20)
function BVWStop(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWStop';
function BVWPlay(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWPlay';
function BVWRec(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWRec';
function BVWStandByOff(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWStandByOff';
function BVWStandByOn(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWStandByOn';
function BVWEject(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWEject';
function BVWFastFWD(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWFastFWD';
function BVWRewind(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWRewind';
function BVWJog(ADeviceID: Integer; ASpeed: Double): Integer; stdcall; external BVW_DLL_NAME name 'BVWJog'; // Speed -2 ~ +2
function BVWShuttle(ADeviceID: Integer; ASpeed: Double): Integer; stdcall; external BVW_DLL_NAME name 'BVWShuttle'; // Speed -50 ~ +50
function BVWPreroll(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWPreroll';
function BVWCueUpWithData(ADeviceID: Integer; ATC: PChar): Integer; stdcall; external BVW_DLL_NAME name 'BVWCueUpWithData';
function BVWAutoEdit(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWAutoEdit';
function BVWEEMode(ADeviceID: Integer; AMode: Boolean): Integer; stdcall; external BVW_DLL_NAME name 'BVWEEMode';

// Preset & Select Control (0X40)
function BVWInEntry(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWInEntry';
function BVWOutEntry(ADeviceID: Integer): Integer; stdcall; external BVW_DLL_NAME name 'BVWOutEntry';

// Sense Request Control (0X60)
// ADataType
// BIT-0 : LTC
// BIT-1 : VITC
// BIT-2 : TIMER-1
// BIT-3 :
// BIT-4 : LTC UB
// BIT-5 : VITC UB
// BIT-6 :
// BIT-7 :
function BVWGetCurrentTimeSense(ADeviceID: Integer; ADataType: Byte; var ADropFrame: Boolean; var ATC, AUB: PChar): Integer; stdcall; external BVW_DLL_NAME name 'BVWGetCurrentTimeSense';
function BVWGetInDataSense(ADeviceID: Integer; var ADropFrame: Boolean; var ATC: PChar): Integer; stdcall; external BVW_DLL_NAME name 'BVWGetInDataSense';
function BVWGetOutDataSense(ADeviceID: Integer; var ADropFrame: Boolean; var ATC: PChar): Integer; stdcall; external BVW_DLL_NAME name 'BVWGetOutDataSense';
function BVWGetStatusSense(ADeviceID: Integer; var AStatusSense: TStatusSense): Integer; stdcall; external BVW_DLL_NAME name 'BVWGetStatusSense';

implementation

end.
