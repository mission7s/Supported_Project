unit TestADSVDCPMain;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Registry, Mask, WMSerial, TestADSVDCPConsts;

const
  WM_CALLBACK_EVENT = WM_USER + 2001;

type
  TCallbackRec = record
    DeviceID: Integer;
    CMD1: Byte;
    CMD2: Byte;
    DataBuf: PChar;
    DataSize: Integer;
  end;
  PCallbackRec = ^TCallbackRec;

  TForm1 = class(TForm)
    cbComportNum: TComboBox;
    Label1: TLabel;
    Label2: TLabel;
    cbControlType: TComboBox;
    Label3: TLabel;
    Label4: TLabel;
    btnAddDevice: TButton;
    btnDeleteDevice: TButton;
    cmeHostIP: TEdit;
    cmeHostPort: TEdit;
    btnConnect: TButton;
    btnDisconnect: TButton;
    btnDataEvent: TButton;
    cmeDeviceName: TEdit;
    Label5: TLabel;
    Label6: TLabel;
    cbSelectDeviceID: TComboBox;
    mmLog: TMemo;
    btnGetDeviceID: TButton;
    btnDeviceCount: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
  private
    { Private declarations }
    FSelectDeviceID: Integer;
    FSelectVDCPPort: Integer;
    FConnected: Boolean;
    FCurrentTC: String;

    function PopulateControlType: HRESULT;
    function PopulateComportNum: HRESULT;
  public
    { Public declarations }
    procedure WndProc(var Message: TMessage); override;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

function PCharToHexCode(AValue: PChar; ADataSize: Integer): AnsiString;
var
  I: Integer;
begin
  for I := 0 to ADataSize - 1 do
  begin
    Result := Result + Format('0X%0.2x ', [Ord(AValue[I])]);
  end;
end;

procedure DataEvent(ADeviceID: Integer; ACMD1, ACMD2: Byte; ADataBuf: PChar; ADataSize: Integer); stdcall;
var
  P: PCallbackRec;
  A: PChar;
  B: String;
begin
  P := New(PCallbackRec);
  P^.DeviceID := ADeviceID;
  P^.CMD1 := ACMD1;
  P^.CMD2 := ACMD2;
{$IFDEF UNICODE}
  GetMem(P^.DataBuf, ADataSize * 2);
  CopyMemory(P^.DataBuf, ADataBuf, ADataSize * 2);
{$ELSE}
  GetMem(P^.DataBuf, ADataSize);
  CopyMemory(P^.DataBuf, ADataBuf, ADataSize);
{$ENDIF}
  P^.DataSize := ADataSize;

  PostMessage(Form1.Handle, WM_CALLBACK_EVENT, 0, LParam(P));
  exit;

  Form1.mmLog.Lines.Add(String(ADataBuf));
  Form1.mmLog.Lines.Add(Format('DataEvent Device = %d, CMD1 = %0.2x, CMD2 = %0.2x, DataBuf = %s, DataSize = %d',
                               [ADeviceID,
                                ACMD1,
                                ACMD2,
                                PCharToHexCode(ADataBuf, ADataSize),
                                ADataSize]));

  case ACMD1 of
    $30:
      case ACMD2 of
        $06:
      end;
  end;

  VDCPTransmitResponse(Form1.FSelectDeviceID, $30, $81, #1, 1);

{  A := '00:01:29:19';
  SetLength(B, 4);
  B[4] := Char(IntToBCD(StrToInt(Copy(A, 1, 2))));
  B[3] := Char(IntToBCD(StrToInt(Copy(A, 4, 2))));
  B[2] := Char(IntToBCD(StrToInt(Copy(A, 7, 2))));
  B[1] := Char(IntToBCD(StrToInt(Copy(A, 10, 2))));
  VDCPTransmitResponse(ADeviceID, ACMD1, ACMD2, PChar(B), 4); }
end;

procedure TForm1.WndProc(var Message: TMessage);
var
  P: PCallbackRec;
begin
  inherited;
  case Message.Msg of
      WM_CALLBACK_EVENT:
      begin
        P := PCallbackRec(Message.LParam);
        try
  //        Form1.mmLog.Lines.Add(String(P^.DataBuf));
          Form1.mmLog.Lines.Add(Format('DataEvent Device = %d, CMD1 = %0.2x, CMD2 = %0.2x, DataBuf = %s, DataSize = %d',
                                       [P^.DeviceID,
                                        P^.CMD1,
                                        P^.CMD2,
                                        PCharToHexCode(P^.DataBuf, P^.DataSize),
                                        P^.DataSize]));
          VDCPTransmitResponse(Form1.FSelectDeviceID, $30, $81, #1, 1);
        finally
          FreeMemory(P^.DataBuf);
          Dispose(P);
        end;
      end;
  end;
end;

function TForm1.PopulateControlType: HRESULT;
var
  I: TControlType;
begin
  Result := S_OK;
  if cbControlType.Items.Count > 0 then exit;

  for I := ctSerial to ctSocket do
  begin
    cbControlType.Items.AddObject(ControlTypeNames[I], TObject(I));
  end;
end;

// 현재 인스톨된 COM포트 목록을 구한다.
function TForm1.PopulateComportNum: HRESULT;
var
  RegFile: TRegistry;
  DeviceList: TStrings;
  I: Integer;
  CurrentPort: string;
begin
  Result := S_OK;
  if cbComportNum.Items.Count > 0 then exit;

  RegFile := TRegistry.Create;
  try
    RegFile.RootKey := HKEY_LOCAL_MACHINE;
    RegFile.OpenKeyReadOnly('hardware\devicemap\serialcomm');
    DeviceList := TStringList.Create;
    try
      RegFile.GetValueNames(DeviceList);
      cbComportNum.Items.Clear;
      for I := 0 to DeviceList.Count - 1 do
      begin
        CurrentPort := RegFile.ReadString(DeviceList.Strings[I]);
        cbComportNum.Items.AddObject(CurrentPort, TObject(StrToInt(Copy(CurrentPort, 4, Length(CurrentPort)))));
      end;
    finally
      FreeAndNil(DeviceList);
    end;
    RegFile.CloseKey;
  finally
    FreeAndNil(RegFile);
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSerial));

{  // 테스트 데이터
  cbComportNum.ItemIndex  := cbComportNum.Items.IndexOfObject(TObject(21));
  cmeDeviceName.Text      := 'DEC1';
  btnAddDevice.Click;

  cbSelectDeviceID.ItemIndex  := cbSelectDeviceID.Items.IndexOfObject(TObject(0));
  cbVDCPPort.ItemIndex := 1;

  cmeClipID.Text   := 'TMID0001';
  cmeDuration.Text := '00:00:15:00';

  btnConnect.Click;
  btnOpenPort.Click; }
end;

procedure TForm1.btnAddDeviceClick(Sender: TObject);
var
  D: TDevice;
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  FillChar(D, SizeOf(TDevice), #0);

  StrPCopy(D.Name, cmeDeviceName.Text);
  D.ControlType := TControlType(cbControlType.Items.Objects[cbControlType.ItemIndex]);
  case D.ControlType of
    ctSerial:
      with D.SerialControl do
      begin
        PortNum      := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
        PortType     := ptRS422;
        PortBaudRate := br38400;
        PortParity   := ptOdd;
        PortDataBits := db8BITS;
        PortStopBits := sb1Bits;
      end;
    ctSocket:
      with D.SocketControl do
      begin
        StrPCopy(HostIP, cmeHostIP.Text);
        HostPort := StrToInt(cmeHostPort.Text);
      end;
  end;

  if VDCPAddDevice(D, DeviceID) = D_OK then
  begin
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
  end;
end;

procedure TForm1.btnDeleteDeviceClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if cbSelectDeviceID.ItemIndex < 0 then exit;

  DeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
  VDCPDeleteDevice(DeviceID);
  cbSelectDeviceID.Items.Delete(cbSelectDeviceID.ItemIndex);
  FSelectDeviceID := cbSelectDeviceID.ItemIndex;
end;

procedure TForm1.btnDeviceCountClick(Sender: TObject);
var
  DeviceCount: Integer;
begin
  if VDCPGetDeviceCount(DeviceCount) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device count success.', []));
    mmLog.Lines.Add(Format('Device count %d.', [DeviceCount]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device count fail.', []));
end;

procedure TForm1.cbSelectDeviceIDClick(Sender: TObject);
begin
  FSelectDeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  if VDCPConnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Connect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Connect Fail.', [FSelectDeviceID]));
    VDCPCallbackDataEvent(FSelectDeviceID, @DataEvent);

  VDCPLogPath(FSelectDeviceID, PChar(ExtractFilePath(Application.ExeName) + 'log\Server\'));
  VDCPLogExt(FSelectDeviceID, PChar(Format('%d_PORT.log', [FSelectDeviceID])));
  VDCPLogEnabled(FSelectDeviceID, True);
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if VDCPDisconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnGetDeviceIDClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  if VDCPGetDeviceIDByName(PChar(cmeDeviceName.Text), DeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device ID by Name %s success.', [cmeDeviceName.Text]));
    mmLog.Lines.Add(Format('Device id %d.', [DeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device ID by Name %s fail.', [cmeDeviceName.Text]));
end;

end.
