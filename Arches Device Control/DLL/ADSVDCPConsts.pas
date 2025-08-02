unit ADSVDCPConsts;

{$MINENUMSIZE 4}

interface

uses Winapi.Windows, System.SysUtils, System.Classes, ActiveX, WMSerial, WMLouth, CommonConsts;

type
  // Callback function
  TDataEventCallBackProc = procedure(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: PChar; ADataSize: Integer); stdcall;
  PDataEventCallBackProc = ^TDataEventCallBackProc;

  // Event object
  TCallbackMgr = class(TObject)
  private
    FDeviceID: Integer;
    FDataEventCallBackProc: TDataEventCallBackProc;
  public
    constructor Create(ADeviceID: Integer);
    procedure DataEvent(Sender: TObject);
  end;

  TVDCPDevice = record
    ID: Integer;
    Device: TDevice;
    Serial: TWMSerial;
    CallbackMgr: TCallbackMgr;
  end;
  PVDCPDevice = ^TVDCPDevice;

var
  VDCPControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceID(ADeviceID: Integer): PVDCPDevice;
function GetControlByDeviceName(ADeviceName: String): PVDCPDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

function SendResponse(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: String; ADataSize: Integer): Integer;
function CheckSum(ADeviceID: Integer; AValue: AnsiString; ALen: Integer): Boolean;

// Dll function
// Device management
function VDCPAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function VDCPDeleteDevice(ADeviceID: Integer): Integer; stdcall;
function VDCPGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function VDCPGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function VDCPClearDevice: Integer; stdcall;
function VDCPLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function VDCPLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function VDCPLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function VDCPSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function VDCPSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
function VDCPCallbackDataEvent(ADeviceID: Integer; ACallbackFunc: PDataEventCallBackProc): Integer; stdcall;

// Device connect
function VDCPConnect(ADeviceID: Integer): Integer; stdcall;
function VDCPDisconnect(ADeviceID: Integer): Integer; stdcall;

// Transmit Commands
function VDCPTransmitResponse(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: PChar; ADataSize: Integer): Integer; stdcall;
function VDCPTransmitAck(ADeviceID: Integer): Integer; stdcall;
function VDCPTransmitNack(ADeviceID: Integer; AValue: Word): Integer; stdcall;

exports
  // Device management
  VDCPAddDevice name 'VDCPAddDevice',
  VDCPDeleteDevice name 'VDCPDeleteDevice',
  VDCPGetDeviceIDByName name 'VDCPGetDeviceIDByName',
  VDCPGetDeviceCount name 'VDCPGetDeviceCount',
  VDCPClearDevice name 'VDCPClearDevice',
  VDCPLogEnabled name 'VDCPLogEnabled',
  VDCPLogPath name 'VDCPLogPath',
  VDCPLogExt name 'VDCPLogExt',
  VDCPSetTimeOut name 'VDCPSetTimeOut',
  VDCPSetFlushBuffers name 'VDCPSetFlushBuffers',
  VDCPCallbackDataEvent name 'VDCPCallbackDataEvent',

  // Device connect
  VDCPConnect name 'VDCPConnect',
  VDCPDisconnect name 'VDCPDisconnect',

  // Transmit Commands
  VDCPTransmitResponse name 'VDCPTransmitResponse',
  VDCPTransmitAck name 'VDCPTransmitAck',
  VDCPTransmitNack name 'VDCPTransmitNack';

implementation

// Event function
constructor TCallbackMgr.Create(ADeviceID: Integer);
begin
  FDeviceID := ADeviceID;
end;

procedure TCallbackMgr.DataEvent(Sender: TObject);
var
  P: PVDCPDevice;

  ByteCount: Integer;
  CMD1, CMD2: Byte;
  ReceivedData: String;
  PDataBuf: PChar;
begin
  if Assigned(FDataEventCallBackProc) then
  begin
    if not Assigned(VDCPControlList) then exit;

    P := GetControlByDeviceID(FDeviceID);
    if Assigned(P) then
    begin
      if Length(P^.Serial.ReceivedBuffer) < 1 then exit;

      case P^.Serial.ReceivedBuffer[1] of
        #2: // Command
          begin
            if Length(P^.Serial.ReceivedBuffer) < 2 then exit;
            ByteCount := Ord(P^.Serial.ReceivedBuffer[2]);

            if Length(P^.Serial.ReceivedBuffer) < 4 then exit;
            CMD1 := Ord(P^.Serial.ReceivedBuffer[3]);
            CMD2 := Ord(P^.Serial.ReceivedBuffer[4]);

            if Length(P^.Serial.ReceivedBuffer) >= ByteCount + 3 then
            begin
              if CheckSum(FDeviceID, P^.Serial.ReceivedBuffer, ByteCount + 3) then
              begin
                P^.Serial.ReceivedData := System.Copy(P^.Serial.ReceivedBuffer, 3, ByteCount);
                ReceivedData := System.Copy(P^.Serial.ReceivedData, 3, ByteCount - 2);
//                PDataBuf := PChar(ReceivedData);
//                FDataEventCallBackProc(FDeviceID, CMD1, CMD2, PDataBuf, ByteCount - 2);
//                GetMem(PDataBuf, Length(ReceivedData));
                PDataBuf := CoTaskMemAlloc(Length(ReceivedData) * 2 + 1);
                try
                  StrPCopy(PDataBuf, ReceivedData);
                  FDataEventCallBackProc(FDeviceID, CMD1, CMD2, PDataBuf, Length(ReceivedData));
                finally
//                  FreeMem(PDataBuf);
                  CoTaskMemFree(PDataBuf);
                end;
              end
              else
              begin
                VDCPTransmitNack(FDeviceID, E_NAK_CHECKSUM);
              end;
              P^.Serial.ReceivedBuffer := '';
            end
            else if (ByteCount <= 0) or (Length(P^.Serial.ReceivedBuffer) > ByteCount + 3) then
            begin
              VDCPTransmitNack(FDeviceID, E_NAK_SYNTAX);
              P^.Serial.ReceivedBuffer := '';
            end;
          end;
        else
          begin
            VDCPTransmitNack(FDeviceID, E_NAK_SYNTAX);
            P^.Serial.ReceivedBuffer := '';
          end;
      end;
    end;
  end;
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
  P^.Serial := TWMSerial.Create(nil);
  P^.Serial.ControlType := P^.Device.ControlType;
  with P^.Serial, P^.Device do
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
  P^.Serial.OnDataEvent := P^.CallbackMgr.DataEvent;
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
    if Assigned(P^.Serial) then
    begin
      P^.Serial.Disconnect;
      FreeAndNil(P^.Serial);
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
      if Assigned(P^.Serial) then
      begin
        P^.Serial.Disconnect;
        FreeAndNil(P^.Serial);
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

function SendResponse(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: String; ADataSize: Integer): Integer;
var
  P: PVDCPDevice;

  Buffer: PByte;
  CheckSum: Byte;
  I: Integer;
  ErrCnt: Integer;
begin
  Result := D_FALSE;
  if not Assigned(VDCPControlList) then exit;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    Buffer := GetMemory(ADataSize + 5);
    try
      Buffer[0] := Ord($02);
      Buffer[1] := Ord($02 + ADataSize);
      Buffer[2] := Ord(ACMD1);
      Buffer[3] := Ord(ACMD2);
      for I := 4 to ADataSize + 4 do
        Buffer[I] := Ord(ADataBuf[I - 3]);

      CheckSum := ACMD1 + ACMD2;
      for I := 1 to ADataSize do
        CheckSum := CheckSum + Ord(ADataBuf[I]);

      CheckSum := 0 - CheckSum;
      Buffer[ADataSize + 4] := CheckSum;

      ErrCnt := 0;
      while ErrCnt < MAX_RETRY do
      begin
        if P^.Serial.SendData(Pointer(Buffer), ADataSize + 5) = D_FALSE then
        begin
          Inc(ErrCnt);
          Continue;
        end
        else
        begin
          Result := D_OK;
          break;
        end;
      end;
    finally
      FreeMemory(Buffer);
    end;
  end;
end;

function CheckSum(ADeviceID: Integer; AValue: AnsiString; ALen: Integer): Boolean;
var
  P: PVDCPDevice;

  I, Len: Integer;
  CRC: Byte;
begin
  Result := False;
  if not Assigned(VDCPControlList) then exit;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    CRC := 0;
    for I := 3 to ALen - 1 do
      CRC := CRC + Ord(AValue[I]);
    CRC := not (CRC) + 1;

    Result := (CRC = Ord(AValue[ALen]));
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
    if Assigned(P^.Serial) then
    begin
      P^.Serial.LogEnabled := AEnabled;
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
    if Assigned(P^.Serial) then
    begin
      P^.Serial.LogPath := String(APath);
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
    if Assigned(P^.Serial) then
    begin
      P^.Serial.LogExt := String(AExt);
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
    if Assigned(P^.Serial) then
    begin
      P^.Serial.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function VDCPSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Serial) then
    begin
      P^.Serial.FlushBuf := AFlushBuf;
      Result := D_OK;
    end;
  end;
end;

function VDCPCallbackDataEvent(ADeviceID: Integer; ACallbackFunc: PDataEventCallBackProc): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Serial) and Assigned(P^.CallbackMgr) then
    begin
      @P^.CallbackMgr.FDataEventCallBackProc := ACallbackFunc;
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
    if Assigned(P^.Serial) then
      if P^.Serial.Connect then Result := D_OK;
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
    if Assigned(P^.Serial) then
      if P^.Serial.Disconnect then Result := D_OK;
  end;
end;

// Transmit Commands
function VDCPTransmitResponse(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: PChar; ADataSize: Integer): Integer;
var
  Buffer: String;
  I: Integer;
begin
  Buffer := String(ADataBuf);
  if Length(Buffer) < ADataSize then
    for I := Length(Buffer) to ADataSize - 1 do
      Buffer := Buffer + #0;

  Result := SendResponse(ADeviceID, ACMD1, ACMD2, Buffer, ADataSize);
end;

function VDCPTransmitAck(ADeviceID: Integer): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    Result := P^.Serial.SendString(#4);
  end;
end;

function VDCPTransmitNack(ADeviceID: Integer; AValue: Word): Integer;
var
  P: PVDCPDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    Result := P^.Serial.SendString(#5 + WordToAnsiString(AValue));
  end;
end;

end.
