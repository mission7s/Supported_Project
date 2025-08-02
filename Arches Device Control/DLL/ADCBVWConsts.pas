unit ADCBVWConsts;

{$MINENUMSIZE 4}

interface

uses SysUtils, Classes, WMSerial, WMSonyVCR, CommonConsts;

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

  // Event object
  TCallbackMgr = class(TObject)
  private
    FDeviceID: Integer;
    FConnectChangedCallBackProc: TConnectChangedCallBackProc;
    FTimeCodeChangedCallBackProc: TTimeCodeChangedCallBackProc;
    FTimerModeChangedCallBackProc: TTimerModeChangedCallBackProc;
    FStatusChangedCallBackProc: TStatusChangedCallBackProc;
  public
    constructor Create(ADeviceID: Integer);
    procedure ConnectChanged(Sender: TComponent; AConnected: Boolean);
    procedure TimeCodeChanged(Sender: TComponent; ADropFrame: Boolean; ATC, AUB: String);
    procedure TimerModeChanged(Sender: TComponent; ATimerMode: TTimerMode);
    procedure StatusChanged(Sender: TComponent; AStatusSense: TStatusSense);
  end;

  TBVWDevice = record
    ID: Integer;
    Device: TDevice;
    SonyVCR: TWMSonyVCR;
    CallbackMgr: TCallbackMgr;
  end;
  PBVWDevice = ^TBVWDevice;

var
  BVWControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceID(ADeviceID: Integer): PBVWDevice;
function GetControlByDeviceName(ADeviceName: String): PBVWDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

// Dll function
// Device management
function BVWAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function BVWDeleteDevice(ADeviceID: Integer): Integer; stdcall;
function BVWGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function BVWGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function BVWClearDevice: Integer; stdcall;
function BVWLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function BVWLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function BVWLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function BVWSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function BVWSetAutoStatus(ADeviceID: Integer; AAutoState: Boolean): Integer; stdcall;
function BVWSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
function BVWCallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall;
function BVWCallbackTimeCodeChanged(ADeviceID: Integer; ACallbackFunc: PTimeCodeChangedCallBackProc): Integer; stdcall;
function BVWCallbackTimerModeChanged(ADeviceID: Integer; ACallbackFunc: PTimerModeChangedCallBackProc): Integer; stdcall;
function BVWCallbackStatusChanged(ADeviceID: Integer; ACallbackFunc: PStatusChangedCallBackProc): Integer; stdcall;

// Device connect
function BVWConnect(ADeviceID: Integer): Integer; stdcall;
function BVWDisconnect(ADeviceID: Integer): Integer; stdcall;

// Transport Control (0X20)
function BVWStop(ADeviceID: Integer): Integer; stdcall;
function BVWPlay(ADeviceID: Integer): Integer; stdcall;
function BVWRec(ADeviceID: Integer): Integer; stdcall;
function BVWStandByOff(ADeviceID: Integer): Integer; stdcall;
function BVWStandByOn(ADeviceID: Integer): Integer; stdcall;
function BVWEject(ADeviceID: Integer): Integer; stdcall;
function BVWFastFWD(ADeviceID: Integer): Integer; stdcall;
function BVWRewind(ADeviceID: Integer): Integer; stdcall;
function BVWJog(ADeviceID: Integer; ASpeed: Double): Integer; stdcall; // Speed -2 ~ +2
function BVWShuttle(ADeviceID: Integer; ASpeed: Double): Integer; stdcall; // Speed -50 ~ +50
function BVWPreroll(ADeviceID: Integer): Integer; stdcall;
function BVWCueUpWithData(ADeviceID: Integer; ATC: PChar): Integer; stdcall;
function BVWAutoEdit(ADeviceID: Integer): Integer; stdcall;
function BVWEEMode(ADeviceID: Integer; AMode: Boolean): Integer; stdcall;

// Preset & Select Control (0X40)
function BVWInEntry(ADeviceID: Integer): Integer; stdcall;
function BVWOutEntry(ADeviceID: Integer): Integer; stdcall;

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
function BVWGetCurrentTimeSense(ADeviceID: Integer; ADataType: Byte; var ADropFrame: Boolean; var ATC, AUB: PChar): Integer; stdcall;
function BVWGetInDataSense(ADeviceID: Integer; var ADropFrame: Boolean; var ATC: PChar): Integer; stdcall;
function BVWGetOutDataSense(ADeviceID: Integer; var ADropFrame: Boolean; var ATC: PChar): Integer; stdcall;
function BVWGetStatusSense(ADeviceID: Integer; var AStatusSense: TStatusSense): Integer; stdcall;

exports
  // Device management
  BVWAddDevice name 'BVWAddDevice',
  BVWDeleteDevice name 'BVWDeleteDevice',
  BVWGetDeviceIDByName name 'BVWGetDeviceIDByName',
  BVWGetDeviceCount name 'BVWGetDeviceCount',
  BVWClearDevice name 'BVWClearDevice',
  BVWLogEnabled name 'BVWLogEnabled',
  BVWLogPath name 'BVWLogPath',
  BVWLogExt name 'BVWLogExt',
  BVWSetTimeOut name 'BVWSetTimeOut',
  BVWSetAutoStatus name 'BVWSetAutoStatus',
  BVWSetFlushBuffers name 'BVWSetFlushBuffers',
  BVWCallbackConnectChanged name 'BVWCallbackConnectChanged',
  BVWCallbackTimeCodeChanged name 'BVWCallbackTimeCodeChanged',
  BVWCallbackTimerModeChanged name 'BVWCallbackTimerModeChanged',
  BVWCallbackStatusChanged name 'BVWCallbackStatusChanged',

  // Device connect
  BVWConnect name 'BVWConnect',
  BVWDisconnect name 'BVWDisconnect',

  // Transport Control (0X20)
  BVWStop name 'BVWStop',
  BVWPlay name 'BVWPlay',
  BVWRec name 'BVWRec',
  BVWStandByOff name 'BVWStandByOff',
  BVWStandByOn name 'BVWStandByOn',
  BVWEject name 'BVWEject',
  BVWFastFWD name 'BVWFastFWD',
  BVWRewind name 'BVWRewind',
  BVWJog name 'BVWJog',
  BVWShuttle name 'BVWShuttle',
  BVWPreroll name 'BVWPreroll',
  BVWCueUpWithData name 'BVWCueUpWithData',
  BVWAutoEdit name 'BVWAutoEdit',
  BVWEEMode name 'BVWEEMode',

  // Preset & Select Control (0X40)
  BVWInEntry name 'BVWInEntry',
  BVWOutEntry name 'BVWOutEntry',

  // Sense Request Control (0X60)
  BVWGetCurrentTimeSense name 'BVWGetCurrentTimeSense',
  BVWGetInDataSense name 'BVWGetInDataSense',
  BVWGetOutDataSense name 'BVWGetOutDataSense',
  BVWGetStatusSense name 'BVWGetStatusSense';

implementation

uses Math;

// Event function
constructor TCallbackMgr.Create(ADeviceID: Integer);
begin
  FDeviceID := ADeviceID;
end;

procedure TCallbackMgr.ConnectChanged(Sender: TComponent; AConnected: Boolean);
begin
  if Assigned(FConnectChangedCallBackProc) then
    FConnectChangedCallBackProc(FDeviceID, AConnected);
end;

procedure TCallbackMgr.TimeCodeChanged(Sender: TComponent; ADropFrame: Boolean; ATC, AUB: String);
var
  PTC, PUB: PChar;
begin
  if Assigned(FTimeCodeChangedCallBackProc) then
  begin
//    FTimeCodeChangedCallBackProc(FDeviceID, ADropFrame, PChar(ATC), PChar(AUB));
    PTC := StrAlloc(Length(ATC) + 1);
    PUB := StrAlloc(Length(ATC) + 1);
    try
      StrPCopy(PTC, ATC);
      FTimeCodeChangedCallBackProc(FDeviceID, ADropFrame, PTC, PUB);
    finally
      StrDispose(PTC);
      StrDispose(PUB);
    end;
  end;
end;

procedure TCallbackMgr.TimerModeChanged(Sender: TComponent; ATimerMode: TTimerMode);
begin
  if Assigned(FTimeCodeChangedCallBackProc) then
    FTimerModeChangedCallBackProc(FDeviceID, ATimerMode);
end;

procedure TCallbackMgr.StatusChanged(Sender: TComponent; AStatusSense: TStatusSense);
begin
  if Assigned(FStatusChangedCallBackProc) then
    FStatusChangedCallBackProc(FDeviceID, AStatusSense);
end;

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PBVWDevice;
begin
  Result := -1;
  if not Assigned(BVWControlList) then exit;

  // Get Device ID
  if BVWControlList.Count > 0 then
  begin
    P := PBVWDevice(BVWControlList[BVWControlList.Count - 1]);
    Result := P^.ID + 1;
  end
  else Result := 0;

  P := New(PBVWDevice);
  P^.ID      := Result;
  P^.Device  := ADevice;
  P^.SonyVCR := TWMSonyVCR.Create(nil);
  P^.SonyVCR.ControlType := P^.Device.ControlType;
  with P^.SonyVCR, P^.Device do
  begin
    case ControlType of
      ctSerial:
        begin
          ComPort         := SerialControl.PortNum;
          ComPortBaudRate := SerialControl.PortBaudRate;
          ComPortDataBits := SerialControl.PortDataBits;
          ComPortStopBits := SerialControl.PortStopBits;
          ComPortParity   := SerialControl.PortParity;
        end;
      ctSocket:
        begin
          ControlIP       := String(SocketControl.HostIP);
          ControlPort     := SocketControl.HostPort;
        end;
    end;
//    LogEnabled := True;
//    LogPath := 'C:\Temp\';
  end;

  BVWControlList.Add(P);
  P^.CallbackMgr := TCallbackMgr.Create(Result);
  P^.SonyVCR.OnConnectChanged := P^.CallbackMgr.ConnectChanged;
  P^.SonyVCR.OnTimeCodeChanged := P^.CallbackMgr.TimeCodeChanged;
  P^.SonyVCR.OnTimerModeChanged := P^.CallbackMgr.TimerModeChanged;
  P^.SonyVCR.OnStatusChanged := P^.CallbackMgr.StatusChanged;
end;

function GetControlByDeviceID(ADeviceID: Integer): PBVWDevice;
var
  I: Integer;
  P: PBVWDevice;
begin
  Result := nil;
  if not Assigned(BVWControlList) then exit;

  for I := 0 to BVWControlList.Count - 1 do
  begin
    P := PBVWDevice(BVWControlList[I]);
    if Assigned(P) then
    begin
      if (P^.ID = ADeviceID) then
      begin
        Result := P;
        break;
      end;
    end;
  end;
end;

function GetControlByDeviceName(ADeviceName: String): PBVWDevice;
var
  I: Integer;
  P: PBVWDevice;
begin
  Result := nil;
  if not Assigned(BVWControlList) then exit;

  for I := 0 to BVWControlList.Count - 1 do
  begin
    P := PBVWDevice(BVWControlList[I]);
    if Assigned(P) then
    begin
      if UpperCase(String(P^.Device.Name)) = UpperCase(ADeviceName) then
      begin
        Result := P;
        break;
      end;
    end;
  end;
end;

function DeleteControlList(ADeviceID: Integer): Integer;
var
  I: Integer;
  P: PBVWDevice;
begin
  Result := -1;
  if not Assigned(BVWControlList) then exit;

  P := PBVWDevice(BVWControlList[ADeviceID]);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.Disconnect;
      FreeAndNil(P^.SonyVCR);
    end;

    if Assigned(P^.CallbackMgr) then
    begin
      FreeAndNil(P^.CallbackMgr);
    end;

    BVWControlList.Remove(P);
    Dispose(P);

    Result := 0;
  end;
end;

procedure ClearControlList;
var
  I: Integer;
  P: PBVWDevice;
begin
  if not Assigned(BVWControlList) then exit;

  for I := BVWControlList.Count - 1 downto 0 do
  begin
    P := PBVWDevice(BVWControlList[I]);
    if Assigned(P) then
    begin
      if Assigned(P^.SonyVCR) then
      begin
        P^.SonyVCR.Disconnect;
        FreeAndNil(P^.SonyVCR);
      end;

      if Assigned(P^.CallbackMgr) then
      begin
        FreeAndNil(P^.CallbackMgr);
      end;

      Dispose(P);
    end;
  end;
  BVWControlList.Clear;
end;

// Dll function
// Device management
function BVWAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceName(String(ADevice.Name));
  if Assigned(P) then
  begin
    ADeviceID := P^.ID;
    exit;
  end;

  ADeviceID := AddControlList(ADevice);
  if ADeviceID >= 0 then Result := D_OK;
end;

function BVWDeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

function BVWGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  ADeviceID := -1;
  Result := D_FALSE;

  P := GetControlByDeviceName(String(ADeviceName));
  if Assigned(P) then
  begin
    ADeviceID := P^.ID;
    Result := D_OK;
  end;
end;

function BVWGetDeviceCount(var ADeviceCount: Integer): Integer;
begin
  ADeviceCount := 0;
  Result := D_FALSE;

  if Assigned(BVWControlList) then
  begin
    ADeviceCount := BVWControlList.Count;
    Result := D_OK;
  end;
end;

function BVWClearDevice: Integer;
begin
  ClearControlList;
  Result := D_OK;
end;

function BVWLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.LogEnabled := AEnabled;
      Result := D_OK;
    end;
  end;
end;

function BVWLogPath(ADeviceID: Integer; APath: PChar): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.LogPath := String(APath);
      Result := D_OK;
    end;
  end;
end;

function BVWLogExt(ADeviceID: Integer; AExt: PChar): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.LogExt := String(AExt);
      Result := D_OK;
    end;
  end;
end;

function BVWSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function BVWSetAutoStatus(ADeviceID: Integer; AAutoState: Boolean): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.AutoStatus := AAutoState;
      Result := D_OK;
    end;
  end;
end;

function BVWSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      P^.SonyVCR.FlushBuf := AFlushBuf;
      Result := D_OK;
    end;
  end;
end;

function BVWCallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FConnectChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

function BVWCallbackTimeCodeChanged(ADeviceID: Integer; ACallbackFunc: PTimeCodeChangedCallBackProc): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FTimeCodeChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

function BVWCallbackTimerModeChanged(ADeviceID: Integer; ACallbackFunc: PTimerModeChangedCallBackProc): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FTimerModeChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

function BVWCallbackStatusChanged(ADeviceID: Integer; ACallbackFunc: PStatusChangedCallBackProc): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FStatusChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

// Device connect
function BVWConnect(ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      if P^.SonyVCR.Connect then Result := D_OK;
  end;
end;

function BVWDisconnect(ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      if P^.SonyVCR.Disconnect then Result := D_OK;
  end;
end;

// Transport Control (0X20)
function BVWStop(ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.Stop;
  end;
end;

function BVWPlay(ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.Play;
  end;
end;

function BVWRec(ADeviceID: Integer): Integer;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.Rec;
  end;
end;

function BVWStandByOff(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.StandByOFF;
  end;
end;

function BVWStandByOn(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.StandByON;
  end;
end;

function BVWEject(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.Eject;
  end;
end;

function BVWFastFWD(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.FastFWD;
  end;
end;

function BVWRewind(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.Rewind;
  end;
end;

function BVWJog(ADeviceID: Integer; ASpeed: Double): Integer; stdcall;
var
  P: PBVWDevice;
  Data: Byte;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      if (ASpeed >= -2) and (ASpeed <= 2) then ASpeed := 0;

      if ASpeed = 0 then Data := 0
      else Data := Round((Log10(Abs(ASpeed)) + 2) * 32);

      if ASpeed >= 0 then
        Result := P^.SonyVCR.JogFWD(Data)
      else
        Result := P^.SonyVCR.JogREV(Data);
    end;
  end;
end;

function BVWShuttle(ADeviceID: Integer; ASpeed: Double): Integer; stdcall;
var
  P: PBVWDevice;
  Data: Byte;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
    begin
      if (ASpeed >= -50) and (ASpeed <= 50) then ASpeed := 0;

      if ASpeed = 0 then Data := 0
      else Data := Round((Log10(Abs(ASpeed)) + 2) * 32);

      if ASpeed >= 0 then
        Result := P^.SonyVCR.ShuttleFWD(Data)
      else
        Result := P^.SonyVCR.ShuttleFWD(Data);
    end;
  end;
end;

function BVWPreroll(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.Preroll;
  end;
end;

function BVWCueUpWithData(ADeviceID: Integer; ATC: PChar): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.CueUpwithData(String(ATC));
  end;
end;

function BVWAutoEdit(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.AutoEdit;
  end;
end;

function BVWEEMode(ADeviceID: Integer; AMode: Boolean): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      if AMode then
        Result := P^.SonyVCR.FullEEOn
      else
        Result := P^.SonyVCR.FullEEOff;
  end;
end;

// Preset/Select Control (0X40)
function BVWInEntry(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.InEntry;
  end;
end;

function BVWOutEntry(ADeviceID: Integer): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.OutEntry;
  end;
end;

// Sense Request Control (0X60)
function BVWGetCurrentTimeSense(ADeviceID: Integer; ADataType: Byte; var ADropFrame: Boolean; var ATC, AUB: PChar): Integer; stdcall;
var
  P: PBVWDevice;
  TC, UB: String;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.GetCurrentTimeSense(ADataType, ADropFrame, TC, UB);
  end;

//  ATC := PChar(TC);
//  AUB := PChar(UB);

  StrPCopy(ATC, TC);
  StrPCopy(AUB, UB);
end;

function BVWGetInDataSense(ADeviceID: Integer; var ADropFrame: Boolean; var ATC: PChar): Integer; stdcall;
var
  P: PBVWDevice;
  TC: String;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.GetInDataSense(ADropFrame, TC);
  end;

//  ATC := PChar(TC);

  StrPCopy(ATC, TC);
end;

function BVWGetOutDataSense(ADeviceID: Integer; var ADropFrame: Boolean; var ATC: PChar): Integer; stdcall;
var
  P: PBVWDevice;
  TC: String;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.GetOutDataSense(ADropFrame, TC);
  end;

//  ATC := PChar(TC);

  StrPCopy(ATC, TC);
end;

function BVWGetStatusSense(ADeviceID: Integer; var AStatusSense: TStatusSense): Integer; stdcall;
var
  P: PBVWDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.SonyVCR) then
      Result := P^.SonyVCR.GetStatusSense(AStatusSense);
  end;
end;

end.
