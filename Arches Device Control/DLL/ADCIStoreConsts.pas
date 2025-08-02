unit ADCIStoreConsts;

{$MINENUMSIZE 4}

interface

uses SysUtils, Classes, WMSerial, WMIStore, CommonConsts;

type
  TIStoreDevice = record
    ID: Integer;
    Device: TDevice;
    IStore: TWMIStore;
  end;
  PIStoreDevice = ^TIStoreDevice;

  TDataBufs = array of PChar;
  PDataBufs = ^TDataBufs;

var
  IStoreControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceID(ADeviceID: Integer): PIStoreDevice;
function GetControlByDeviceName(ADeviceName: String): PIStoreDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

// Dll function
// Device management
function IStoreAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function IStoreDeleteDevice(ADeviceID: Integer): Integer; stdcall;
function IStoreGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function IStoreGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function IStoreClearDevice: Integer; stdcall;
function IStoreLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function IStoreLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function IStoreLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function IStoreSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function IStoreSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;

// Device connect
function IStoreConnect(ADeviceID: Integer): Integer; stdcall;
function IStoreDisconnect(ADeviceID: Integer): Integer; stdcall;

// User
function IStoreUser(ADeviceID: Integer; AUserID: PChar): Integer; stdcall;

// Password
function IStorePassword(ADeviceID: Integer; APassword: PChar): Integer; stdcall;

// Y Commands
function IStoreRead(ADeviceID: Integer; ASceneID: PChar): Integer; stdcall;
function IStoreErase(ADeviceID: Integer): Integer; stdcall;
function IStoreDissolve(ADeviceID: Integer): Integer; stdcall;
function IStoreSlide(ADeviceID: Integer): Integer; stdcall;
function IStoreVenetian(ADeviceID: Integer): Integer; stdcall;
function IStoreTake(ADeviceID: Integer): Integer; stdcall;
function IStorePlay(ADeviceID: Integer): Integer; stdcall;
function IStoreUserCommand(ADeviceID: Integer; ACommand: PChar): Integer; stdcall;

exports
  // Device management
  IStoreAddDevice name 'IStoreAddDevice',
  IStoreDeleteDevice name 'IStoreDeleteDevice',
  IStoreGetDeviceIDByName name 'IStoreGetDeviceIDByName',
  IStoreGetDeviceCount name 'IStoreGetDeviceCount',
  IStoreClearDevice name 'IStoreClearDevice',
  IStoreLogEnabled name 'IStoreLogEnabled',
  IStoreLogPath name 'IStoreLogPath',
  IStoreLogExt name 'IStoreLogExt',
  IStoreSetTimeOut name 'IStoreSetTimeOut',
  IStoreSetFlushBuffers name 'IStoreSetFlushBuffers',

  // Device connect
  IStoreConnect name 'IStoreConnect',
  IStoreDisconnect name 'IStoreDisconnect',

  // User
  IStoreUser name 'IStoreUser',

  // Password
  IStorePassword name 'IStorePassword',

  // Y Commands
  IStoreRead name 'IStoreRead',
  IStoreErase name 'IStoreErase',
  IStoreDissolve name 'IStoreDissolve',
  IStoreSlide name 'IStoreSlide',
  IStoreVenetian name 'IStoreVenetian',
  IStoreTake name 'IStoreTake',
  IStorePlay name 'IStorePlay',
  IStoreUserCommand name 'IStoreUserCommand';

implementation

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PIStoreDevice;
begin
  Result := -1;
  if not Assigned(IStoreControlList) then exit;

  // Get Device ID
  if IStoreControlList.Count > 0 then
  begin
    P := PIStoreDevice(IStoreControlList[IStoreControlList.Count - 1]);
    Result := P^.ID + 1;
  end
  else Result := 0;

  P := New(PIStoreDevice);
  P^.ID     := Result;
  P^.Device := ADevice;
  P^.IStore := TWMIStore.Create(nil);
  P^.IStore.ControlType := P^.Device.ControlType;
  with P^.IStore, P^.Device do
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

  Result := IStoreControlList.Add(P);
end;

function GetControlByDeviceID(ADeviceID: Integer): PIStoreDevice;
var
  I: Integer;
  P: PIStoreDevice;
begin
  Result := nil;
  if not Assigned(IStoreControlList) then exit;

  for I := 0 to IStoreControlList.Count - 1 do
  begin
    P := PIStoreDevice(IStoreControlList[I]);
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

function GetControlByDeviceName(ADeviceName: String): PIStoreDevice;
var
  I: Integer;
  P: PIStoreDevice;
begin
  Result := nil;
  if not Assigned(IStoreControlList) then exit;

  for I := 0 to IStoreControlList.Count - 1 do
  begin
    P := PIStoreDevice(IStoreControlList[I]);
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
  P: PIStoreDevice;
begin
  Result := -1;
  if not Assigned(IStoreControlList) then exit;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
    begin
      P^.IStore.Disconnect;
      FreeAndNil(P^.IStore);
    end;

    IStoreControlList.Remove(P);
    Dispose(P);

    Result := 0;
  end;
end;

procedure ClearControlList;
var
  I: Integer;
  P: PIStoreDevice;
begin
  if not Assigned(IStoreControlList) then exit;

  for I := IStoreControlList.Count - 1 downto 0 do
  begin
    P := PIStoreDevice(IStoreControlList[I]);
    if Assigned(P) then
    begin
      if Assigned(P^.IStore) then
      begin
        P^.IStore.Disconnect;
        FreeAndNil(P^.IStore);
      end;

      Dispose(P);
    end;
  end;
  IStoreControlList.Clear;
end;

// Dll function
// Device management
function IStoreAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer;
var
  P: PIStoreDevice;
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

function IStoreDeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

function IStoreGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer;
var
  P: PIStoreDevice;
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

function IStoreGetDeviceCount(var ADeviceCount: Integer): Integer;
begin
  ADeviceCount := 0;
  Result := D_FALSE;

  if Assigned(IStoreControlList) then
  begin
    ADeviceCount := IStoreControlList.Count;
    Result := D_OK;
  end;
end;

function IStoreClearDevice: Integer;
begin
  ClearControlList;
  Result := D_OK;
end;

function IStoreLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
    begin
      P^.IStore.LogEnabled := AEnabled;
      Result := D_OK;
    end;
  end;
end;

function IStoreLogPath(ADeviceID: Integer; APath: PChar): Integer;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
    begin
      P^.IStore.LogPath := String(APath);
      Result := D_OK;
    end;
  end;
end;

function IStoreLogExt(ADeviceID: Integer; AExt: PChar): Integer;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
    begin
      P^.IStore.LogExt := String(AExt);
      Result := D_OK;
    end;
  end;
end;

function IStoreSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
    begin
      P^.IStore.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function IStoreSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
    begin
      P^.IStore.FlushBuf  := AFlushBuf;
      Result := D_OK;
    end;
  end;
end;

// Device connect
function IStoreConnect(ADeviceID: Integer): Integer;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      if P^.IStore.Connect then Result := D_OK;
  end;
end;

function IStoreDisconnect(ADeviceID: Integer): Integer;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      if P^.IStore.Disconnect then Result := D_OK;
  end;
end;

// User
function IStoreUser(ADeviceID: Integer; AUserID: PChar): Integer; stdcall;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.User(String(AUserID));
  end;
end;

// Password
function IStorePassword(ADeviceID: Integer; APassword: PChar): Integer; stdcall;
var
  P: PIStoreDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Password(String(APassword));
  end;
end;

// Y Commands
function IStoreRead(ADeviceID: Integer; ASceneID: PChar): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Read(ASceneID);
  end;
end;

function IStoreErase(ADeviceID: Integer): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Erase;
  end;
end;

function IStoreDissolve(ADeviceID: Integer): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Dissolve;
  end;
end;

function IStoreSlide(ADeviceID: Integer): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Slide;
  end;
end;

function IStoreVenetian(ADeviceID: Integer): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Venetian;
  end;
end;

function IStoreTake(ADeviceID: Integer): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Take;
  end;
end;

function IStorePlay(ADeviceID: Integer): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.Play;
  end;
end;

function IStoreUserCommand(ADeviceID: Integer; ACommand: PChar): Integer; stdcall;
var
  P: PIStoreDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.IStore) then
      Result := P^.IStore.UserCommand(ACommand);
  end;
end;

end.
