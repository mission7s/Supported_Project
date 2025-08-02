unit ADCLyricConsts;

{$MINENUMSIZE 4}

interface

uses SysUtils, Classes, WMSerial, WMLyric, CommonConsts;

type
  TLyricDevice = record
    ID: Integer;
    Device: TDevice;
    Lyric: TWMLyric;
  end;
  PLyricDevice = ^TLyricDevice;

  TDataBufs = array of PChar;
  PDataBufs = ^TDataBufs;

var
  LyricControlList: TList;

// Local function
function AddControlList(ADevice: TDevice): Integer;
function GetControlByDeviceID(ADeviceID: Integer): PLyricDevice;
function GetControlByDeviceName(ADeviceName: String): PLyricDevice;
function DeleteControlList(ADeviceID: Integer): Integer;
procedure ClearControlList;

// Dll function
// Device management
function LyricAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer; stdcall;
function LyricDeleteDevice(ADeviceID: Integer): Integer; stdcall;
function LyricGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer; stdcall;
function LyricGetDeviceCount(var ADeviceCount: Integer): Integer; stdcall;
function LyricClearDevice: Integer; stdcall;
function LyricLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer; stdcall;
function LyricLogPath(ADeviceID: Integer; APath: PChar): Integer; stdcall;
function LyricLogExt(ADeviceID: Integer; AExt: PChar): Integer; stdcall;
function LyricSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer; stdcall;
function LyricSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer; stdcall;

// Device connect
function LyricConnect(ADeviceID: Integer): Integer; stdcall;
function LyricDisconnect(ADeviceID: Integer): Integer; stdcall;

// E Commands - Send and Execute Macros
function LyricExecuteMacros(ADeviceID: Integer; AMacroBufs: PDataBufs): Integer; stdcall;

// V Commands - Special Effects and Control
function LyricRead(ADeviceID: Integer; AFrameBuffer: Byte; AMsgNo: Integer; ADisplayMode: Byte; ADataBufs: PDataBufs): Integer; stdcall;
function LyricReadMessage(ADeviceID: Integer; AFrameBuffer: Byte; AMsgNo: Integer; ADisplayMode: Byte; ADataBufs: PDataBufs): Integer; stdcall;

// Y Commands - Assorted
function LyricErasesCLIAcute(ADeviceID: Integer): Integer; stdcall;
function LyricClearFrameBuffer(ADeviceID: Integer; AFrameBuffer: Byte): Integer; stdcall;

exports
  // Device management
  LyricAddDevice name 'LyricAddDevice',
  LyricDeleteDevice name 'LyricDeleteDevice',
  LyricGetDeviceIDByName name 'LyricGetDeviceIDByName',
  LyricGetDeviceCount name 'LyricGetDeviceCount',
  LyricClearDevice name 'LyricClearDevice',
  LyricLogEnabled name 'LyricLogEnabled',
  LyricLogPath name 'LyricLogPath',
  LyricLogExt name 'LyricLogExt',
  LyricSetTimeOut name 'LyricSetTimeOut',
  LyricSetFlushBuffers name 'LyricSetFlushBuffers',

  // Device connect
  LyricConnect name 'LyricConnect',
  LyricDisconnect name 'LyricDisconnect',

  // E Commands - Send and Execute Macros
  LyricExecuteMacros name 'LyricExecuteMacros',

  // V Commands - Special Effects and Control
  LyricRead name 'LyricRead',
  LyricReadMessage name 'LyricReadMessage',

  // Y Commands - Assorted
  LyricErasesCLIAcute name 'LyricErasesCLIAcute',
  LyricClearFrameBuffer name 'LyricClearFrameBuffer';

implementation

// Local functuon
function AddControlList(ADevice: TDevice): Integer;
var
  P: PLyricDevice;
begin
  Result := -1;
  if not Assigned(LyricControlList) then exit;

  // Get Device ID
  if LyricControlList.Count > 0 then
  begin
    P := PLyricDevice(LyricControlList[LyricControlList.Count - 1]);
    Result := P^.ID + 1;
  end
  else Result := 0;

  P := New(PLyricDevice);
  P^.ID     := Result;
  P^.Device := ADevice;
  P^.Lyric  := TWMLyric.Create(nil);
  P^.Lyric.ControlType := P^.Device.ControlType;
  with P^.Lyric, P^.Device do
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

  LyricControlList.Add(P);
end;

function GetControlByDeviceID(ADeviceID: Integer): PLyricDevice;
var
  I: Integer;
  P: PLyricDevice;
begin
  Result := nil;
  if not Assigned(LyricControlList) then exit;

  for I := 0 to LyricControlList.Count - 1 do
  begin
    P := PLyricDevice(LyricControlList[I]);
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

function GetControlByDeviceName(ADeviceName: String): PLyricDevice;
var
  I: Integer;
  P: PLyricDevice;
begin
  Result := nil;
  if not Assigned(LyricControlList) then exit;

  for I := 0 to LyricControlList.Count - 1 do
  begin
    P := PLyricDevice(LyricControlList[I]);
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
  P: PLyricDevice;
begin
  Result := -1;
  if not Assigned(LyricControlList) then exit;

  P := PLyricDevice(LyricControlList[ADeviceID]);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      P^.Lyric.Disconnect;
      FreeAndNil(P^.Lyric);
    end;

    LyricControlList.Remove(P);
    Dispose(P);

    Result := 0;
  end;
end;

procedure ClearControlList;
var
  I: Integer;
  P: PLyricDevice;
begin
  if not Assigned(LyricControlList) then exit;

  for I := LyricControlList.Count - 1 downto 0 do
  begin
    P := PLyricDevice(LyricControlList[I]);
    if Assigned(P) then
    begin
      if Assigned(P^.Lyric) then
      begin
        P^.Lyric.Disconnect;
        FreeAndNil(P^.Lyric);
      end;

      Dispose(P);
    end;
  end;
  LyricControlList.Clear;
end;

// Dll function
// Device management
function LyricAddDevice(ADevice: TDevice; var ADeviceID: Integer): Integer;
var
  P: PLyricDevice;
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

function LyricDeleteDevice(ADeviceID: Integer): Integer;
begin
  Result := DeleteControlList(ADeviceID);
end;

function LyricGetDeviceIDByName(ADeviceName: PChar; var ADeviceID: Integer): Integer;
var
  P: PLyricDevice;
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

function LyricGetDeviceCount(var ADeviceCount: Integer): Integer;
begin
  ADeviceCount := 0;
  Result := D_FALSE;

  if Assigned(LyricControlList) then
  begin
    ADeviceCount := LyricControlList.Count;
    Result := D_OK;
  end;
end;

function LyricClearDevice: Integer;
begin
  ClearControlList;
  Result := D_OK;
end;

function LyricLogEnabled(ADeviceID: Integer; AEnabled: Boolean): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      P^.Lyric.LogEnabled := AEnabled;
      Result := D_OK;
    end;
  end;
end;

function LyricLogPath(ADeviceID: Integer; APath: PChar): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      P^.Lyric.LogPath := String(APath);
      Result := D_OK;
    end;
  end;
end;

function LyricLogExt(ADeviceID: Integer; AExt: PChar): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      P^.Lyric.LogExt := String(AExt);
      Result := D_OK;
    end;
  end;
end;

function LyricSetTimeOut(ADeviceID: Integer; ATimeOut: Word): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      P^.Lyric.TimeOut := ATimeOut;
      Result := D_OK;
    end;
  end;
end;

function LyricSetFlushBuffers(ADeviceID: Integer; AFlushBuf: Boolean): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      P^.Lyric.FlushBuf  := AFlushBuf;
      Result := D_OK;
    end;
  end;
end;

// Device connect
function LyricConnect(ADeviceID: Integer): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
      if P^.Lyric.Connect then Result := D_OK;
  end;
end;

function LyricDisconnect(ADeviceID: Integer): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
      if P^.Lyric.Disconnect then Result := D_OK;
  end;
end;

// Immdiate Commands (0X10)
function LyricExecuteMacros(ADeviceID: Integer; AMacroBufs: PDataBufs): Integer; stdcall;
var
  P: PLyricDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      SetLength(Bufs, Length(AMacroBufs^));
      for I := Low(AMacroBufs^) to High(AMacroBufs^) do
        Bufs[I] := String(AMacroBufs^[I]);

      Result := P^.Lyric.ExecuteMacros(Bufs);
    end;
  end;
end;

// V Commands - Special Effects and Control
function LyricRead(ADeviceID: Integer; AFrameBuffer: Byte; AMsgNo: Integer; ADisplayMode: Byte; ADataBufs: PDataBufs): Integer;
var
  P: PLyricDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      if Assigned(ADataBufs) then
      begin
        SetLength(Bufs, Length(ADataBufs^));
        for I := Low(ADataBufs^) to High(ADataBufs^) do
          Bufs[I] := String(ADataBufs^[I]);
      end;

      Result := P^.Lyric.Read(AFrameBuffer, AMsgNo, ADisplayMode, Bufs);
    end;
  end;
end;

function LyricReadMessage(ADeviceID: Integer; AFrameBuffer: Byte; AMsgNo: Integer; ADisplayMode: Byte; ADataBufs: PDataBufs): Integer;
var
  P: PLyricDevice;
  Bufs: array of String;
  I: Integer;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      SetLength(Bufs, Length(ADataBufs^));
      for I := Low(ADataBufs^) to High(ADataBufs^) do
        Bufs[I] := String(ADataBufs^[I]);

      Result := P^.Lyric.ReadMessage(AFrameBuffer, AMsgNo, ADisplayMode, Bufs);
    end;
  end;
end;

// Y Commands - Assorted
function LyricErasesCLIAcute(ADeviceID: Integer): Integer;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
      Result := P^.Lyric.ErasesCLIAcute;
    end;
  end;
end;

function LyricClearFrameBuffer(ADeviceID: Integer; AFrameBuffer: Byte): Integer; stdcall;
var
  P: PLyricDevice;
begin
  Result := D_FALSE;

  P := GetControlByDeviceID(ADeviceID);
  if Assigned(P) then
  begin
    if Assigned(P^.Lyric) then
    begin
     Result := P^.Lyric.ClearFrameBuffer(AFrameBuffer);
    end;
  end;
end;

end.
