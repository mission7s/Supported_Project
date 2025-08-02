unit ADCVDCPConsts;

{$MINENUMSIZE 4}

interface

uses SysUtils, Classes, ActiveX, Windows, WMSerial, WMLouth, CommonConsts;

type
  // Callback function
  TConnectChangedCallBackProc = procedure(ADeviceID: Integer; AConnected: Boolean); stdcall;
  PConnectChangedCallBackProc = ^TConnectChangedCallBackProc;

  TTimeCodeChangedCallBackProc = procedure(ADeviceID: Integer; ATC: PChar); stdcall;
  PTimeCodeChangedCallBackProc = ^TTimeCodeChangedCallBackProc;

  TStateStatusChangedCallBackProc = procedure(ADeviceID: Integer; APortStateStatus: TPortStateStatus); stdcall;
  PStateStatusChangedCallBackProc = ^TStateStatusChangedCallBackProc;

  // Event object
  TCallbackMgr = class(TObject)
  private
    FDeviceID: Integer;
    FConnectChangedCallBackProc: TConnectChangedCallBackProc;
    FTimeCodeChangedCallBackProc: TTimeCodeChangedCallBackProc;
    FStateStatusChangedCallBackProc: TStateStatusChangedCallBackProc;
  public
    constructor Create(ADeviceID: Integer);
    procedure ConnectChanged(Sender: TComponent; AConnected: Boolean);
    procedure TimeCodeChanged(Sender: TComponent; ATC: String);
    procedure StateStatusChanged(Sender: TComponent; APortStateStatus: TPortStateStatus);
  end;

  TVDCPDevice = record
    ID: Integer;
    Device: TDevice;
    Louth: TWMLouth;
    CallbackMgr: TCallbackMgr;
  end;
  PVDCPDevice = ^TVDCPDevice;

var
  VDCPControlList: TList;

//  TOnTimeCodeChanged = procedure(Sender: TComponent; ATC: String) of object;
//  TOnStateStatusChanged = procedure(Sender: TComponent; APortStateStatus: TPortStateStatus) of object;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceID(ADeviceID: Integer): PVDCPDevice;
function GetControlByDeviceName(ADeviceName: String): PVDCPDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

procedure SetIDs(AIDList: TStringList; var AIDs: TIDs);

// Dll function
// Device management
function VDCPAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function VDCPAddDeviceSerial(ADeviceName: PChar; ASerialControl: TSerialControl; var ADeviceID: Integer): Integer; stdcall;
function VDCPAddDeviceSocket(ADeviceName: PChar; ASocketControl: TSocketControl; var ADeviceID: Integer): Integer; stdcall;
function VDCPDeleteDevice(ADeviceID: Integer): Integer; stdcall;
function VDCPGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function VDCPGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function VDCPClearDevice: Integer; stdcall;
function VDCPLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function VDCPLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function VDCPLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function VDCPSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function VDCPSetAutoStatus(ADeviceID: Integer; AAutoStatus: Boolean): Integer; stdcall;
function VDCPSetAutoStatusInterval(ADeviceID: Integer; AInterval: Integer): Integer; stdcall;
function VDCPSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
function VDCPCallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall;
function VDCPCallbackTimeCodeChanged(ADeviceID: Integer; ACallbackFunc: PTimeCodeChangedCallBackProc): Integer; stdcall;
function VDCPCallbackStateStatusChanged(ADeviceID: Integer; ACallbackFunc: PStateStatusChangedCallBackProc): Integer; stdcall;

// Device connect
function VDCPConnect(ADeviceID: Integer): Integer; stdcall;
function VDCPDisconnect(ADeviceID: Integer): Integer; stdcall;

// Immdiate Commands (0X10)
function VDCPStop(ADeviceID: Integer): Integer; stdcall;
function VDCPPlay(ADeviceID: Integer): Integer; stdcall;
function VDCPRec(ADeviceID: Integer): Integer; stdcall;
function VDCPFreeze(ADeviceID: Integer): Integer; stdcall;
function VDCPPause(ADeviceID: Integer): Integer; stdcall;
function VDCPStep(ADeviceID: Integer): Integer; stdcall;
function VDCPContinue(ADeviceID: Integer): Integer; stdcall;
function VDCPJog(ADeviceID: Integer; AFrameOrSpeed: Double): Integer; stdcall;
function VDCPShuttle(ADeviceID: Integer; ASpeed: Double): Integer; stdcall;
function VDCPUnfreeze(ADeviceID: Integer): Integer; stdcall;
function VDCPEEMode(ADeviceID: Integer; AMode: Boolean): Integer; stdcall;

// Preset/Select Commands (0X20, 0XA0)
function VDCPIDRename(ADeviceID: Integer; ASourceID, ATargetID: PChar): Integer; stdcall;
function VDCPClosePort(ADeviceID, APortNumber: Integer): Integer; stdcall;
function VDCPSelectPort(ADeviceID, APortNumber: Integer): Integer; stdcall;
function VDCPRecordCue(ADeviceID: Integer; AID, ADurationTC: PChar): Integer; stdcall;
function VDCPPlayCue(ADeviceID: Integer; AID: PChar): Integer; stdcall;
function VDCPPlayCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer; stdcall;
function VDCPRecordCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer; stdcall;
function VDCPIDDelete(ADeviceID: Integer; AID: PChar): Integer; stdcall;

// Sense Queries (0X30, 0XB0)
function VDCPOpen(ADeviceID, APortNumber: Integer; ALockMode: Byte): Integer; stdcall;
function VDCPGetNext(ADeviceID: Integer; var ARemainIDCount: Integer; var AIDs: TIDs): Integer; stdcall;
function VDCPGetPortStateStatus(ADeviceID: Integer; var APortStateStatus: TPortStateStatus): Integer; stdcall;
function VDCPGetPositionRequest(ADeviceID: Integer; APositionType: TPositionType; var ATC: PChar): Integer; stdcall;
function VDCPGetStorageTimeRemaining(ADeviceID: Integer; var ATotalTC, AAvailableTC: PChar; AExtended: Boolean = False): Integer; stdcall;
function VDCPGetList(ADeviceID: Integer; AListType: TListType; var ARemainIDCount: Integer; var AIDs: TIDs): Integer; stdcall;
function VDCPGetSize(ADeviceID: Integer; AID: PChar; var ADurationTC: PChar): Integer; stdcall;
function VDCPGetIDRequest(ADeviceID: Integer; AID: PChar; var AIDRequest: TIDRequest): Integer; stdcall;
function VDCPGetIDsAdded(ADeviceID: Integer; var ARemainIDCount: Integer; var AIDs: TIDs): Integer; stdcall;
function VDCPGetIDsDeleted(ADeviceID: Integer; var ARemainIDCount: Integer; var AIDs: TIDs): Integer; stdcall;

exports
  // Device management
  VDCPAddDevice name 'VDCPAddDevice',
  VDCPAddDeviceSerial name 'VDCPAddDeviceSerial',
  VDCPAddDeviceSocket name 'VDCPAddDeviceSocket',
  VDCPDeleteDevice name 'VDCPDeleteDevice',
  VDCPGetDeviceIDByName name 'VDCPGetDeviceIDByName',
  VDCPGetDeviceCount name 'VDCPGetDeviceCount',
  VDCPClearDevice name 'VDCPClearDevice',
  VDCPLogEnabled name 'VDCPLogEnabled',
  VDCPLogPath name 'VDCPLogPath',
  VDCPLogExt name 'VDCPLogExt',
  VDCPSetTimeOut name 'VDCPSetTimeOut',
  VDCPSetAutoStatus name 'VDCPSetAutoStatus',
  VDCPSetFlushBuffers name 'VDCPSetFlushBuffers',
  VDCPCallbackConnectChanged name 'VDCPCallbackConnectChanged',
  VDCPCallbackTimeCodeChanged name 'VDCPCallbackTimeCodeChanged',
  VDCPCallbackStateStatusChanged name 'VDCPCallbackStateStatusChanged',

  // Device connect
  VDCPConnect name 'VDCPConnect',
  VDCPDisconnect name 'VDCPDisconnect',

  // Immdiate Commands (0X10)
  VDCPStop name 'VDCPStop',
  VDCPPlay name 'VDCPPlay',
  VDCPRec name 'VDCPRec',
  VDCPFreeze name 'VDCPFreeze',
  VDCPPause name 'VDCPPause',
  VDCPStep name 'VDCPStep',
  VDCPContinue name 'VDCPContinue',
  VDCPJog name 'VDCPJog',
  VDCPShuttle name 'VDCPShuttle',
  VDCPUnfreeze name 'VDCPUnfreeze',
  VDCPEEMode name 'VDCPEEMode',

  // Preset/Select Commands (0X20, 0XA0)
  VDCPIDRename name 'VDCPIDRename',
  VDCPClosePort name 'VDCPClosePort',
  VDCPSelectPort name 'VDCPSelectPort',
  VDCPRecordCue name 'VDCPRecordCue',
  VDCPPlayCue name 'VDCPPlayCue',
  VDCPPlayCueWithData name 'VDCPPlayCueWithData',
  VDCPRecordCueWithData name 'VDCPRecordCueWithData',
  VDCPIDDelete name 'VDCPIDDelete',

  // Sense Queries (0X30, 0XB0)
  VDCPOpen name 'VDCPOpen',
  VDCPGetNext name 'VDCPGetNext',
  VDCPGetPortStateStatus name 'VDCPGetPortStateStatus',
  VDCPGetPositionRequest name 'VDCPGetPositionRequest',
  VDCPGetStorageTimeRemaining name 'VDCPGetStorageTimeRemaining',
  VDCPGetList name 'VDCPGetList',
  VDCPGetSize name 'VDCPGetSize',
  VDCPGetIDRequest name 'VDCPGetIDRequest',
  VDCPGetIDsAdded name 'VDCPGetIDsAdded',
  VDCPGetIDsDeleted name 'VDCPGetIDsDeleted';

implementation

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

procedure TCallbackMgr.TimeCodeChanged(Sender: TComponent; ATC: String);
var
  PTC: PChar;
begin
  if Assigned(FTimeCodeChangedCallBackProc) then
  begin
//    FTimeCodeChangedCallBackProc(FDeviceID, PChar(ATC));
    PTC := StrAlloc(Length(ATC) + 1);
    try
      StrPCopy(PTC, ATC);
      FTimeCodeChangedCallBackProc(FDeviceID, PTC);
    finally
      StrDispose(PTC);
    end;
  end;
end;

procedure TCallbackMgr.StateStatusChanged(Sender: TComponent; APortStateStatus: TPortStateStatus);
begin
  if Assigned(FStateStatusChangedCallBackProc) then
    FStateStatusChangedCallBackProc(FDeviceID, APortStateStatus);
end;

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PVDCPDevice;
begin
  Result := -1;
  if not Assigned(VDCPControlList) then exit;

  // Get Device ID
  if VDCPControlList.Count > 0 then
  begin
    P := PVDCPDevice(VDCPControlList[VDCPControlList.Count - 1]);
    Result := P^.ID + 1;
  end
  else Result := 0;

  P := New(PVDCPDevice);
  P^.ID     := Result;
  P^.Device := ADevice;
  P^.Louth  := TWMLouth.Create(nil);
  P^.Louth.ControlType := P^.Device.ControlType;
  with P^.Louth, P^.Device do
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

  VDCPControlList.Add(P);
  P^.CallbackMgr := TCallbackMgr.Create(Result);
  P^.Louth.OnConnectChanged := P^.CallbackMgr.ConnectChanged;
  P^.Louth.OnTimeCodeChanged := P^.CallbackMgr.TimeCodeChanged;
  P^.Louth.OnStateStatusChanged := P^.CallbackMgr.StateStatusChanged;
end;

function GetControlByDeviceID(ADeviceID: Integer): PVDCPDevice;
var
  I: Integer;
  P: PVDCPDevice;
begin
  Result := nil;
  if not Assigned(VDCPControlList) then exit;

  for I := 0 to VDCPControlList.Count - 1 do
  begin
    P := PVDCPDevice(VDCPControlList[I]);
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

function GetControlByDeviceName(ADeviceName: String): PVDCPDevice;
var
  I: Integer;
  P: PVDCPDevice;
begin
  Result := nil;
  if not Assigned(VDCPControlList) then exit;

  for I := 0 to VDCPControlList.Count - 1 do
  begin
    P := PVDCPDevice(VDCPControlList[I]);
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
  P: PVDCPDevice;
begin
  Result := -1;
  if not Assigned(VDCPControlList) then exit;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.Disconnect;
      FreeAndNil(P^.Louth);
    end;

    if Assigned(P^.CallbackMgr) then
    begin
      FreeAndNil(P^.CallbackMgr);
    end;

    VDCPControlList.Remove(P);
    Dispose(P);

    Result := 0;
  end;
end;

procedure ClearControlList;
var
  I: Integer;
  P: PVDCPDevice;
begin
  if not Assigned(VDCPControlList) then exit;

  for I := VDCPControlList.Count - 1 downto 0 do
  begin
    P := PVDCPDevice(VDCPControlList[I]);
    if Assigned(P) then
    begin
      if Assigned(P^.Louth) then
      begin
        P^.Louth.Disconnect;
        FreeAndNil(P^.Louth);
      end;

      if Assigned(P^.CallbackMgr) then
      begin
        FreeAndNil(P^.CallbackMgr);
      end;

      Dispose(P);
    end;
  end;
  VDCPControlList.Clear;
end;

procedure SetIDs(AIDList: TStringList; var AIDs: TIDs);
var
  I: Integer;
begin
  if (AIDList = nil) then exit;

  FillChar(AIDs, SizeOf(AIDs), #0);
  for I := Low(AIDs) to High(AIDs) do
  begin
    if (I < AIDList.Count) then
      StrPCopy(AIDs[I], AIDList[I]);
  end;
end;

// Dll function
// Device management
function VDCPAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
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

function VDCPAddDeviceSerial(ADeviceName: PChar; ASerialControl: TSerialControl; var ADeviceID: Integer): Integer; stdcall;
var
  P: PVDCPDevice;
  D: TDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceName(String(ADeviceName));
  if Assigned(P) then
  begin
    ADeviceID := P^.ID;
    exit;
  end;

  ZeroMemory(@D, SizeOf(TDevice));
  StrCopy(D.Name, ADeviceName);
  D.ControlType   := ctSerial;
  D.SerialControl := ASerialControl;

  ADeviceID := AddControlList(D);
  if ADeviceID >= 0 then Result := D_OK;
end;

function VDCPAddDeviceSocket(ADeviceName: PChar; ASocketControl: TSocketControl; var ADeviceID: Integer): Integer; stdcall;
var
  P: PVDCPDevice;
  D: TDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceName(String(ADeviceName));
  if Assigned(P) then
  begin
    ADeviceID := P^.ID;
    exit;
  end;

  ZeroMemory(@D, SizeOf(TDevice));
  StrCopy(D.Name, ADeviceName);
  D.ControlType   := ctSocket;
  D.SocketControl := ASocketControl;

  ADeviceID := AddControlList(D);
  if ADeviceID >= 0 then Result := D_OK;
end;

function VDCPDeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

function VDCPGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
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

function VDCPGetDeviceCount(var ADeviceCount: Integer): Integer;
begin
  ADeviceCount := 0;
  Result := D_FALSE;

  if Assigned(VDCPControlList) then
  begin
    ADeviceCount := VDCPControlList.Count;
    Result := D_OK;
  end;
end;

function VDCPClearDevice: Integer;
begin
  ClearControlList;
  Result := D_OK;
end;

function VDCPLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.LogEnabled := AEnabled;
      Result := D_OK;
    end;
  end;
end;

function VDCPLogPath(ADeviceID: Integer; APath: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.LogPath := String(APath);
      Result := D_OK;
    end;
  end;
end;

function VDCPLogExt(ADeviceID: Integer; AExt: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.LogExt := String(AExt);
      Result := D_OK;
    end;
  end;
end;

function VDCPSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function VDCPSetAutoStatus(ADeviceID: Integer; AAutoStatus: Boolean): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.AutoStatus := AAutoStatus;
      Result := D_OK;
    end;
  end;
end;

function VDCPSetAutoStatusInterval(ADeviceID: Integer; AInterval: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.AutoStatusInterval := AInterval;
      Result := D_OK;
    end;
  end;
end;

function VDCPSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.FlushBuf  := AFlushBuf;
      Result := D_OK;
    end;
  end;
end;

function VDCPCallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FConnectChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

function VDCPCallbackTimeCodeChanged(ADeviceID: Integer; ACallbackFunc: PTimeCodeChangedCallBackProc): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FTimeCodeChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

function VDCPCallbackStateStatusChanged(ADeviceID: Integer; ACallbackFunc: PStateStatusChangedCallBackProc): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FStateStatusChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

// Device connect
function VDCPConnect(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      if P^.Louth.Connect then Result := D_OK;
  end;
end;

function VDCPDisconnect(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      if P^.Louth.Disconnect then Result := D_OK;
  end;
end;

// Immdiate Commands (0X10)
function VDCPStop(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Stop;
  end;
end;

function VDCPPlay(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Play;
  end;
end;

function VDCPRec(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Rec;
  end;
end;

function VDCPFreeze(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Freeze;
  end;
end;

function VDCPPause(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Pause;
  end;
end;

function VDCPStep(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Step;
  end;
end;

function VDCPContinue(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Continue;
  end;
end;

function VDCPJog(ADeviceID: Integer; AFrameOrSpeed: Double): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Jog(Trunc(AFrameOrSpeed));
  end;
end;

function VDCPShuttle(ADeviceID: Integer; ASpeed: Double): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Shuttle(ASpeed);
  end;
end;

function VDCPUnfreeze(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Unfreeze;
  end;
end;

function VDCPEEMode(ADeviceID: Integer; AMode: Boolean): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.EEMode(AMode);
  end;
end;

// Preset/Select Commands (0X20, 0XA0)
function VDCPIDRename(ADeviceID: Integer; ASourceID, ATargetID: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.IDRename(String(ASourceID), String(ATargetID));
  end;
end;

function VDCPClosePort(ADeviceID, APortNumber: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.ClosePort(APortNumber);
  end;
end;

function VDCPSelectPort(ADeviceID, APortNumber: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.SelectPort(APortNumber);
  end;
end;

function VDCPRecordCue(ADeviceID: Integer; AID, ADurationTC: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.RecordCue(String(AID), String(ADurationTC));
  end;
end;

function VDCPPlayCue(ADeviceID: Integer; AID: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.PlayCue(String(AID));
  end;
end;

function VDCPPlayCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.PlayCueWithData(String(AID), String(AStartTC), String(ADurationTC));
  end;
end;

function VDCPRecordCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.RecordCueWithData(String(AID), String(AStartTC), String(ADurationTC));
  end;
end;

function VDCPIDDelete(ADeviceID: Integer; AID: PChar): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.IDDelete(String(AID));
  end;
end;

// Sense Queries (0X30, 0XB0)
function VDCPOpen(ADeviceID, APortNumber: Integer; ALockMode: Byte): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Open(APortNumber, ALockMode);
  end;
end;

function VDCPGetNext(ADeviceID: Integer; var ARemainIDCount: Integer; var AIDs: TIDs): Integer;
var
  P: PVDCPDevice;
  IDList: TStringList;
begin
  Result := D_FALSE;

  ARemainIDCount := 0;
  FillChar(AIDs, SizeOf(AIDs), #0);

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      IDList := TStringList.Create;
      try
        Result := P^.Louth.GetNext(ARemainIDCount, IDList);
        if (Result = D_OK) then
        begin
          SetIDs(IDList, AIDs);
        end;
      finally
        FreeAndNil(IDList);
      end;
    end;
  end;
end;

function VDCPGetPortStateStatus(ADeviceID: Integer; var APortStateStatus: TPortStateStatus): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetPortStateStatus(APortStateStatus);
  end;
end;

function VDCPGetPositionRequest(ADeviceID: Integer; APositionType: TPositionType; var ATC: PChar): Integer;
var
  P: PVDCPDevice;
  TC: String;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetPositionRequest(APositionType, TC);
  end;

//  ATC := PChar(TC);

  StrPCopy(ATC, TC);
end;

function VDCPGetStorageTimeRemaining(ADeviceID: Integer; var ATotalTC, AAvailableTC: PChar; AExtended: Boolean = False): Integer;
var
  P: PVDCPDevice;
  TotalTC, AvailableTC: String;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetStorageTimeRemaining(TotalTC, AvailableTC, AExtended);
  end;

  StrPCopy(ATotalTC, TotalTC);
  StrPCopy(AAvailableTC, AvailableTC);
end;

function VDCPGetList(ADeviceID: Integer; AListType: TListType; var ARemainIDCount: Integer; var AIDs: TIDs): Integer;
var
  P: PVDCPDevice;
  IDList: TStringList;
begin
  Result := D_FALSE;

  ARemainIDCount := 0;
  FillChar(AIDs, SizeOf(AIDs), #0);

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      IDList := TStringList.Create;
      try
        Result := P^.Louth.GetList(AListType, ARemainIDCount, IDList);
        if (Result = D_OK) then
        begin
          SetIDs(IDList, AIDs);
        end;
      finally
        FreeAndNil(IDList);
      end;
    end;
  end;
end;

function VDCPGetSize(ADeviceID: Integer; AID: PChar; var ADurationTC: PChar): Integer;
var
  P: PVDCPDevice;
  TC: String;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetSize(AID, TC);
  end;

//  ADurationTC := PChar(TC);

  StrPCopy(ADurationTC, TC);
end;

function VDCPGetIDRequest(ADeviceID: Integer; AID: PChar; var AIDRequest: TIDRequest): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetIDRequest(String(AID), AIDRequest);
  end;
end;

function VDCPGetIDsAdded(ADeviceID: Integer; var ARemainIDCount: Integer; var AIDs: TIDs): Integer;
var
  P: PVDCPDevice;
  IDList: TStringList;
begin
  Result := D_FALSE;

  ARemainIDCount := 0;
  FillChar(AIDs, SizeOf(AIDs), #0);

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      IDList := TStringList.Create;
      try
        Result := P^.Louth.GetIDsAdded(ARemainIDCount, IDList);
        if (Result = D_OK) then
        begin
          SetIDs(IDList, AIDs);
        end;
      finally
        FreeAndNil(IDList);
      end;
    end;
  end;
end;

function VDCPGetIDsDeleted(ADeviceID: Integer; var ARemainIDCount: Integer; var AIDs: TIDs): Integer;
var
  P: PVDCPDevice;
  IDList: TStringList;
begin
  Result := D_FALSE;

  ARemainIDCount := 0;
  FillChar(AIDs, SizeOf(AIDs), #0);

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      IDList := TStringList.Create;
      try
        Result := P^.Louth.GetIDsDeleted(ARemainIDCount, IDList);
        if (Result = D_OK) then
        begin
          SetIDs(IDList, AIDs);
        end;
      finally
        FreeAndNil(IDList);
      end;
    end;
  end;
end;

end.
