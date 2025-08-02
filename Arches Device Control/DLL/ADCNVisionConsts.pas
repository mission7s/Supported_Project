unit ADCNVisionConsts;

{$MINENUMSIZE 4}

interface

uses SysUtils, Classes, WMSerial, WMNVision, CommonConsts;

type
  TNVisionDevice = record
    ID: Integer;
    Device: TDevice;
    NVision: TWMNVision;
  end;
  PNVisionDevice = ^TNVisionDevice;

var
  NVisionControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceName(ADeviceName: String): PNVisionDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

// Dll function
// Device management
function NVisionAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function NVisionDeleteDevice(ADeviceID: Integer): Integer; stdcall;
function NVisionGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function NVisionGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function NVisionClearDevice: Integer; stdcall;
function NVisionLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function NVisionLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function NVisionLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function NVisionSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function NVisionSetFlushBuffers(ADeviceID: Integer; AFlushInBuf, AFlushOutBuf: Boolean): Integer; stdcall;

// Device connect
function NVisionConnect(ADeviceID: Integer): Integer; stdcall;
function NVisionDisconnect(ADeviceID: Integer): Integer; stdcall;

// Router Control Command Messages
function NVisionTake(ADeviceID: Integer; ALevel: Byte; ASource, ADestination: Word; var AStatus: TStatus): Integer; stdcall;
function NVisionGetDestinationStatus(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ARouterStatus: TRouterStatus): Integer; stdcall;
function NVisionLockDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall;
function NVisionProtectDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall;
function NVisionReleaseSource(ADeviceID: Integer; ALevel: Byte; ASource: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall;
function NVisionReleaseDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer; stdcall;
function NVisionGetLevelConfigration(ADeviceID: Integer; ALevel: Byte; var ALevelConfiguration: TLevelConfiguration): Integer; stdcall;

exports
  // Device management
  NVisionAddDevice name 'NVisionAddDevice',
  NVisionDeleteDevice name 'NVisionDeleteDevice',
  NVisionGetDeviceIDByName name 'NVisionGetDeviceIDByName',
  NVisionGetDeviceCount name 'NVisionGetDeviceCount',
  NVisionClearDevice name 'NVisionClearDevice',
  NVisionLogEnabled name 'NVisionLogEnabled',
  NVisionLogPath name 'NVisionLogPath',
  NVisionLogExt name 'NVisionLogExt',
  NVisionSetTimeOut name 'NVisionSetTimeOut',
  NVisionSetFlushBuffers name 'NVisionSetFlushBuffers',

  // Device connect
  NVisionConnect name 'NVisionConnect',
  NVisionDisconnect name 'NVisionDisconnect',

  // Router Control Command Messages
  NVisionTake name 'NVisionTake',
  NVisionGetDestinationStatus name 'NVisionGetDestinationStatus',
  NVisionLockDestination name 'NVisionLockDestination',
  NVisionProtectDestination name 'NVisionProtectDestination',
  NVisionReleaseSource name 'NVisionReleaseSource',
  NVisionReleaseDestination name 'NVisionReleaseDestination',
  NVisionGetLevelConfigration name 'NVisionGetLevelConfigration';

implementation

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PNVisionDevice;
begin
  Result := -1;
  if not Assigned(NVisionControlList) then exit;

  // Get Device ID
  if NVisionControlList.Count > 0 then
  begin
    P := PNVisionDevice(NVisionControlList[NVisionControlList.Count - 1]);
    Result := P^.ID + 1;
  end
  else Result := 0;

  P := New(PNVisionDevice);
  P^.ID      := Result;
  P^.Device  := ADevice;
  P^.NVision := TWMNVision.Create(nil);
  P^.NVision.ControlType := P^.Device.ControlType;
  with P^.NVision, P^.Device do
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

  NVisionControlList.Add(P);
end;

function GetControlByDeviceID(ADeviceID: Integer): PNVisionDevice;
var
  I: Integer;
  P: PNVisionDevice;
begin
  Result := nil;
  if not Assigned(NVisionControlList) then exit;

  for I := 0 to NVisionControlList.Count - 1 do
  begin
    P := PNVisionDevice(NVisionControlList[I]);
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

function GetControlByDeviceName(ADeviceName: String): PNVisionDevice;
var
  I: Integer;
  P: PNVisionDevice;
begin
  Result := nil;
  if not Assigned(NVisionControlList) then exit;

  for I := 0 to NVisionControlList.Count - 1 do
  begin
    P := PNVisionDevice(NVisionControlList[I]);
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
  P: PNVisionDevice;
begin
  Result := -1;
  if not Assigned(NVisionControlList) then exit;

  P := PNVisionDevice(NVisionControlList[ADeviceID]);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
    begin
      P^.NVision.Disconnect;
      FreeAndNil(P^.NVision);
    end;

    NVisionControlList.Remove(P);
    Dispose(P);

    Result := 0;
  end;
end;

procedure ClearControlList;
var
  I: Integer;
  P: PNVisionDevice;
begin
  if not Assigned(NVisionControlList) then exit;

  for I := NVisionControlList.Count - 1 downto 0 do
  begin
    P := PNVisionDevice(NVisionControlList[I]);
    if Assigned(P) then
    begin
      if Assigned(P^.NVision) then
      begin
        P^.NVision.Disconnect;
        FreeAndNil(P^.NVision);
      end;

      Dispose(P);
    end;
  end;
  NVisionControlList.Clear;
end;

// Dll function
// Device management
function NVisionAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer;
var
  P: PNVisionDevice;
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

function NVisionDeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

function NVisionGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer;
var
  P: PNVisionDevice;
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

function NVisionGetDeviceCount(var ADeviceCount: Integer): Integer;
begin
  ADeviceCount := 0;
  Result := D_FALSE;

  if Assigned(NVisionControlList) then
  begin
    ADeviceCount := NVisionControlList.Count;
    Result := D_OK;
  end;
end;

function NVisionClearDevice: Integer;
begin
  ClearControlList;
  Result := D_OK;
end;

function NVisionLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
    begin
      P^.NVision.LogEnabled := AEnabled;
      Result := D_OK;
    end;
  end;
end;

function NVisionLogPath(ADeviceID: Integer; APath: PChar): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
    begin
      P^.NVision.LogPath := String(APath);
      Result := D_OK;
    end;
  end;
end;

function NVisionLogExt(ADeviceID: Integer; AExt: PChar): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
    begin
      P^.NVision.LogExt := String(AExt);
      Result := D_OK;
    end;
  end;
end;

function NVisionSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
    begin
      P^.NVision.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function NVisionSetFlushBuffers(ADeviceID: Integer; AFlushInBuf, AFlushOutBuf: Boolean): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
    begin
      P^.NVision.FlushInBuf  := AFlushInBuf;
      P^.NVision.FlushOutBuf := AFlushOutBuf;
      Result := D_OK;
    end;
  end;
end;

// Device connect
function NVisionConnect(ADeviceID: Integer): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      if P^.NVision.Connect then Result := D_OK;
  end;
end;

function NVisionDisconnect(ADeviceID: Integer): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      if P^.NVision.Disconnect then Result := D_OK;
  end;
end;

// Immdiate Commands (0X10)
function NVisionTake(ADeviceID: Integer; ALevel: Byte; ASource, ADestination: Word; var AStatus: TStatus): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.Take(ALevel, ASource, ADestination, AStatus);
  end;
end;

function NVisionGetDestinationStatus(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ARouterStatus: TRouterStatus): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.GetDestinationStatus(ALevel, ADestination, ARouterStatus);
  end;
end;

function NVisionLockDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.LockDestination(ALevel, ADestination, ALockProtectStatus);
  end;
end;

function NVisionProtectDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.ProtectDestination(ALevel, ADestination, ALockProtectStatus);
  end;
end;

function NVisionReleaseSource(ADeviceID: Integer; ALevel: Byte; ASource: Word; var ALockProtectStatus: TLockProtectStatus): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.ReleaseSource(ALevel, ASource, ALockProtectStatus);
  end;
end;

function NVisionReleaseDestination(ADeviceID: Integer; ALevel: Byte; ADestination: Word; var ALockProtectStatus: TLockProtectStatus): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.ReleaseDestination(ALevel, ADestination, ALockProtectStatus);
  end;
end;

function NVisionGetLevelConfigration(ADeviceID: Integer; ALevel: Byte; var ALevelConfiguration: TLevelConfiguration): Integer;
var
  P: PNVisionDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.NVision) then
      Result := P^.NVision.GetLevelConfigration(ALevel, ALevelConfiguration);
  end;
end;

end.
