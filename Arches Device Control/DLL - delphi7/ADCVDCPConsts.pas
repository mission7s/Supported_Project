unit ADCVDCPConsts;

interface

uses SysUtils, Classes, Dialogs, WMSerial, WMLouth, CommonConsts;

type
  TVDCPDevice = record
    Device: TDevice;
    Louth: TWMLouth;
  end;
  PVDCPDevice = ^TVDCPDevice;

var
  VDCPControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceName(ADeviceName: String): PVDCPDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

// Dll function
// Device management
function VDCPAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function VDCPDeleteDevice(ADeviceID: Integer): Integer; stdcall;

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
function VDCPGetPortStateStatus(ADeviceID: Integer; var APortStateStatus: TPortStateStatus): Integer; stdcall;
function VDCPGetPositionRequest(ADeviceID: Integer; APositionType: TPositionType; var ATC: array of Char): Integer; stdcall;

exports
  // Device management
  VDCPAddDevice name 'VDCPAddDevice',
  VDCPDeleteDevice name 'VDCPDeleteDevice',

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
  VDCPGetPortStateStatus name 'VDCPGetPortStateStatus',
  VDCPGetPositionRequest name 'VDCPGetPositionRequest';

implementation

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PVDCPDevice;
begin
  Result := -1;
  if not Assigned(VDCPControlList) then exit;

  P := New(PVDCPDevice);
  P^.Device := ADevice;
  P^.Louth  := TWMLouth.Create(nil);
  with P^.Louth, P^.Device do
  begin
    ComPort         := SerialControl.PortNum;
    ComPortBaudRate := SerialControl.PortBaudRate;
    ComPortDataBits := SerialControl.PortDataBits;
    ComPortStopBits := SerialControl.PortStopBits;
    ComPortParity   := SerialControl.PortParity;
  end;

  Result := VDCPControlList.Add(P);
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
      if String(P^.Device.Name) = ADeviceName then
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := PVDCPDevice(VDCPControlList[ADeviceID]);
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
    begin
      P^.Louth.Disconnect;
      FreeAndNil(P^.Louth);
    end;

    Dispose(P);
  end;
  VDCPControlList.Delete(ADeviceID);

  Result := 0;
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

      Dispose(P);
    end;
  end;
  VDCPControlList.Clear;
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
    ADeviceID := VDCPControlList.IndexOf(P);
    exit;
  end;

  ADeviceID := AddControlList(ADevice);
  if ADeviceID >= 0 then Result := D_OK;
end;

function VDCPDeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

// Device connect
function VDCPConnect(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Shuttle(Trunc(ASpeed));
  end;
end;

function VDCPUnfreeze(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.EEMode(AMode);
  end;
end;

// Preset/Select Commands (0X20, 0XA0)
function VDCPIDRename(ADeviceID: Integer; ASourceID, ATargetID: PChar): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.SelectPort(APortNumber);
  end;
end;

function VDCPRecordCue(ADeviceID: Integer; AID, ADurationTC: PChar): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.RecordCue(String(AID), String(ADurationTC));
  end;
end;

function VDCPPlayCue(ADeviceID: Integer; AID: PChar): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.PlayCue(String(AID));
  end;
end;

function VDCPPlayCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.PlayCueWithData(String(AID), String(AStartTC), String(ADurationTC));
  end;
end;

function VDCPRecordCueWithData(ADeviceID: Integer; AID, AStartTC, ADurationTC: PChar): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.RecordCueWithData(String(AID), String(AStartTC), String(ADurationTC));
  end;
end;

function VDCPIDDelete(ADeviceID: Integer; AID: PChar): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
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
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.Open(APortNumber, ALockMode);
  end;
end;

function VDCPGetPortStateStatus(ADeviceID: Integer; var APortStateStatus: TPortStateStatus): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetPortStateStatus(APortStateStatus);
  end;
end;

function VDCPGetPositionRequest(ADeviceID: Integer; APositionType: TPositionType; var ATC: array of Char): Integer; stdcall;
var
  P: PVDCPDevice;
  TC: String;
begin
  Result := D_FALSE;
  if ADeviceID > VDCPControlList.Count - 1 then exit;

  P := VDCPControlList[ADeviceID];
  if Assigned(P) then
  begin
    if Assigned(P^.Louth) then
      Result := P^.Louth.GetPositionRequest(APositionType, TC);
  end;

  StrPCopy(ATC, TC);
//  ATC := PAnsiChar(TC);
end;

end.
