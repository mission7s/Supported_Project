unit ADCK4AI48Consts;

{$MINENUMSIZE 4}

interface

uses SysUtils, Classes, ActiveX, Windows, UnitBaseSerial, UnitSerialK4AI48, CommonConsts;

type
  // Callback function
  TConnectChangedCallBackProc = procedure(ADeviceID: Integer; AConnected: Boolean); stdcall;
  PConnectChangedCallBackProc = ^TConnectChangedCallBackProc;

  TStatusChangedCallBackProc = procedure(ADeviceID: Integer; APortStatus: TPortStatus); stdcall;
  PStatusChangedCallBackProc = ^TStatusChangedCallBackProc;

  // Event object
  TCallbackMgr = class(TObject)
  private
    FDeviceID: Integer;
    FConnectChangedCallBackProc: TConnectChangedCallBackProc;
    FStatusChangedCallBackProc: TStatusChangedCallBackProc;
  public
    constructor Create(ADeviceID: Integer);
    procedure ConnectChanged(Sender: TComponent; AConnected: Boolean);
    procedure StatusChanged(Sender: TComponent; APortStatus: TPortStatus);
  end;

  TK4AI48Device = record
    ID: Integer;
    Device: TDevice;
    K4AI48: TSerialK4AI48;
    CallbackMgr: TCallbackMgr;
  end;
  PK4AI48Device = ^TK4AI48Device;

var
  K4AI48ControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceID(ADeviceID: Integer): PK4AI48Device;
function GetControlByDeviceName(ADeviceName: String): PK4AI48Device;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

// Dll function
// Device management
function K4AI48AddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function K4AI48AddDeviceSerial(ADeviceName: PChar; ASerialControl: TSerialControl; var ADeviceID: Integer): Integer; stdcall;
function K4AI48AddDeviceSocket(ADeviceName: PChar; ASocketControl: TSocketControl; var ADeviceID: Integer): Integer; stdcall;
function K4AI48DeleteDevice(ADeviceID: Integer): Integer; stdcall;
function K4AI48GetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function K4AI48GetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function K4AI48ClearDevice: Integer; stdcall;
function K4AI48LogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function K4AI48LogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function K4AI48LogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function K4AI48SetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function K4AI48SetAutoStatus(ADeviceID: Integer; AAutoStatus: Boolean): Integer; stdcall;
function K4AI48SetAutoStatusInterval(ADeviceID: Integer; AInterval: Integer): Integer; stdcall;
function K4AI48SetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
function K4AI48CallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall;
function K4AI48CallbackStatusChanged(ADeviceID: Integer; ACallbackFunc: PStatusChangedCallBackProc): Integer; stdcall;

// Device connect
function K4AI48Connect(ADeviceID: Integer): Integer; stdcall;
function K4AI48Disconnect(ADeviceID: Integer): Integer; stdcall;

// Commands
function K4AI48GetSystemStatus(ADeviceID: Integer; var AModel: PChar; var ARemote: Word): Integer; stdcall;
function K4AI48GetPortStatus(ADeviceID: Integer; var APortStatus: TPortStatus): Integer; stdcall;
function K4AI48SetPort(ADeviceID: Integer; AOutPort, AInPort: Byte): Integer; stdcall;
function K4AI48SetManualMode(ADeviceID: Integer; AStatusMode: TStatusMode): Integer; stdcall;

exports
  // Device management
  K4AI48AddDevice name 'K4AI48AddDevice',
  K4AI48AddDeviceSerial name 'K4AI48AddDeviceSerial',
  K4AI48AddDeviceSocket name 'K4AI48AddDeviceSocket',
  K4AI48DeleteDevice name 'K4AI48DeleteDevice',
  K4AI48GetDeviceIDByName name 'K4AI48GetDeviceIDByName',
  K4AI48GetDeviceCount name 'K4AI48GetDeviceCount',
  K4AI48ClearDevice name 'K4AI48ClearDevice',
  K4AI48LogEnabled name 'K4AI48LogEnabled',
  K4AI48LogPath name 'K4AI48LogPath',
  K4AI48LogExt name 'K4AI48LogExt',
  K4AI48SetTimeOut name 'K4AI48SetTimeOut',
  K4AI48SetAutoStatus name 'K4AI48SetAutoStatus',
  K4AI48SetFlushBuffers name 'K4AI48SetFlushBuffers',
  K4AI48CallbackConnectChanged name 'K4AI48CallbackConnectChanged',
  K4AI48CallbackStatusChanged name 'K4AI48CallbackStatusChanged',

  // Device connect
  K4AI48Connect name 'K4AI48Connect',
  K4AI48Disconnect name 'K4AI48Disconnect',

  // Commands
  K4AI48GetSystemStatus name 'K4AI48GetSystemStatus',
  K4AI48GetPortStatus name 'K4AI48GetPortStatus',
  K4AI48SetPort name 'K4AI48SetPort',
  K4AI48SetManualMode name 'K4AI48SetManualMode';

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

procedure TCallbackMgr.StatusChanged(Sender: TComponent; APortStatus: TPortStatus);
begin
  if Assigned(FStatusChangedCallBackProc) then
    FStatusChangedCallBackProc(FDeviceID, APortStatus);
end;

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PK4AI48Device;
begin
  Result := -1;
  if not Assigned(K4AI48ControlList) then exit;

  // Get Device ID
  if K4AI48ControlList.Count > 0 then
  begin
    P := PK4AI48Device(K4AI48ControlList[K4AI48ControlList.Count - 1]);
    Result := P^.ID + 1;
  end
  else Result := 0;

  P := New(PK4AI48Device);
  P^.ID     := Result;
  P^.Device := ADevice;
  P^.K4AI48  := TSerialK4AI48.Create(nil);
//  P^.K4AI48.ControlType := P^.Device.ControlType;
  P^.K4AI48.ControlType := ctSerial;
  with P^.K4AI48, P^.Device do
  begin
    case P^.K4AI48.ControlType of
      ctSerial:
        begin
          ComPort         := SerialControl.PortNum;
          ComPortBaudRate := TComPortBaudRate(SerialControl.PortBaudRate);
          ComPortDataBits := TComPortDataBits(SerialControl.PortDataBits);
          ComPortStopBits := TComPortStopBits(SerialControl.PortStopBits);
          ComPortParity   := TComPortParity(SerialControl.PortParity);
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

  K4AI48ControlList.Add(P);
  P^.CallbackMgr := TCallbackMgr.Create(Result);
  P^.K4AI48.OnConnectChanged := P^.CallbackMgr.ConnectChanged;
  P^.K4AI48.OnStatusChanged := P^.CallbackMgr.StatusChanged;
end;

function GetControlByDeviceID(ADeviceID: Integer): PK4AI48Device;
var
  I: Integer;
  P: PK4AI48Device;
begin
  Result := nil;
  if not Assigned(K4AI48ControlList) then exit;

  for I := 0 to K4AI48ControlList.Count - 1 do
  begin
    P := PK4AI48Device(K4AI48ControlList[I]);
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

function GetControlByDeviceName(ADeviceName: String): PK4AI48Device;
var
  I: Integer;
  P: PK4AI48Device;
begin
  Result := nil;
  if not Assigned(K4AI48ControlList) then exit;

  for I := 0 to K4AI48ControlList.Count - 1 do
  begin
    P := PK4AI48Device(K4AI48ControlList[I]);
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
  P: PK4AI48Device;
begin
  Result := -1;
  if not Assigned(K4AI48ControlList) then exit;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.Disconnect;
      FreeAndNil(P^.K4AI48);
    end;

    if Assigned(P^.CallbackMgr) then
    begin
      FreeAndNil(P^.CallbackMgr);
    end;

    K4AI48ControlList.Remove(P);
    Dispose(P);

    Result := 0;
  end;
end;

procedure ClearControlList;
var
  I: Integer;
  P: PK4AI48Device;
begin
  if not Assigned(K4AI48ControlList) then exit;

  for I := K4AI48ControlList.Count - 1 downto 0 do
  begin
    P := PK4AI48Device(K4AI48ControlList[I]);
    if Assigned(P) then
    begin
      if Assigned(P^.K4AI48) then
      begin
        P^.K4AI48.Disconnect;
        FreeAndNil(P^.K4AI48);
      end;

      if Assigned(P^.CallbackMgr) then
      begin
        FreeAndNil(P^.CallbackMgr);
      end;

      Dispose(P);
    end;
  end;
  K4AI48ControlList.Clear;
end;

// Dll function
// Device management
function K4AI48AddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer;
var
  P: PK4AI48Device;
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

function K4AI48AddDeviceSerial(ADeviceName: PChar; ASerialControl: TSerialControl; var ADeviceID: Integer): Integer; stdcall;
var
  P: PK4AI48Device;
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
//  D.ControlType   := ctSerial;
  D.SerialControl := ASerialControl;

  ADeviceID := AddControlList(D);
  if ADeviceID >= 0 then Result := D_OK;
end;

function K4AI48AddDeviceSocket(ADeviceName: PChar; ASocketControl: TSocketControl; var ADeviceID: Integer): Integer; stdcall;
var
  P: PK4AI48Device;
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
//  D.ControlType   := ctSocket;
  D.SocketControl := ASocketControl;

  ADeviceID := AddControlList(D);
  if ADeviceID >= 0 then Result := D_OK;
end;

function K4AI48DeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

function K4AI48GetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer;
var
  P: PK4AI48Device;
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

function K4AI48GetDeviceCount(var ADeviceCount: Integer): Integer;
begin
  ADeviceCount := 0;
  Result := D_FALSE;

  if Assigned(K4AI48ControlList) then
  begin
    ADeviceCount := K4AI48ControlList.Count;
    Result := D_OK;
  end;
end;

function K4AI48ClearDevice: Integer;
begin
  ClearControlList;
  Result := D_OK;
end;

function K4AI48LogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.LogEnabled := AEnabled;
      Result := D_OK;
    end;
  end;
end;

function K4AI48LogPath(ADeviceID: Integer; APath: PChar): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.LogPath := String(APath);
      Result := D_OK;
    end;
  end;
end;

function K4AI48LogExt(ADeviceID: Integer; AExt: PChar): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.LogExt := String(AExt);
      Result := D_OK;
    end;
  end;
end;

function K4AI48SetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function K4AI48SetAutoStatus(ADeviceID: Integer; AAutoStatus: Boolean): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.AutoStatus := AAutoStatus;
      Result := D_OK;
    end;
  end;
end;

function K4AI48SetAutoStatusInterval(ADeviceID: Integer; AInterval: Integer): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.AutoStatusInterval := AInterval;
      Result := D_OK;
    end;
  end;
end;

function K4AI48SetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
    begin
      P^.K4AI48.FlushBuf  := AFlushBuf;
      Result := D_OK;
    end;
  end;
end;

function K4AI48CallbackConnectChanged(ADeviceID: Integer; ACallbackFunc: PConnectChangedCallBackProc): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FConnectChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

function K4AI48CallbackStatusChanged(ADeviceID: Integer; ACallbackFunc: PStatusChangedCallBackProc): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FStatusChangedCallBackProc := ACallbackFunc;
      Result := D_OK;
    end;
  end;
end;

// Device connect
function K4AI48Connect(ADeviceID: Integer): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
      if P^.K4AI48.Connect then Result := D_OK;
  end;
end;

function K4AI48Disconnect(ADeviceID: Integer): Integer;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
      if P^.K4AI48.Disconnect then Result := D_OK;
  end;
end;

// Commands
function K4AI48GetSystemStatus(ADeviceID: Integer; var AModel: PChar; var ARemote: Word): Integer; stdcall;
var
  P: PK4AI48Device;
  Model: String;
begin
  Result := D_FALSE;

  Model := '';

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
      Result := P^.K4AI48.GetSystemStatus(Model, ARemote);
  end;

  StrPCopy(AModel, Model);
end;

function K4AI48GetPortStatus(ADeviceID: Integer; var APortStatus: TPortStatus): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  ZeroMemory(@APortStatus, SizeOf(TPortStatus));

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
      Result := P^.K4AI48.GetPortStatus(APortStatus);
  end;
end;

function K4AI48SetPort(ADeviceID: Integer; AOutPort, AInPort: Byte): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
      Result := P^.K4AI48.SetPort(AOutPort, AInPort);
  end;
end;

function K4AI48SetManualMode(ADeviceID: Integer; AStatusMode: TStatusMode): Integer; stdcall;
var
  P: PK4AI48Device;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.K4AI48) then
      Result := P^.K4AI48.SetManualMode(AStatusMode);
  end;
end;

end.
