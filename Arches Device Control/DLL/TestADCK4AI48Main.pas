unit TestADCK4AI48Main;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, System.Win.Registry, TestADCK4AI48Consts;

const
  WM_CONNECT_CHANGED  = WM_USER + 2001;
  WM_STATUS_CHANGED   = WM_USER + 2002;

type
  TForm1 = class(TForm)
    cbComportNum: TComboBox;
    cmeDeviceName: TEdit;
    btnAddDevice: TButton;
    btnDeleteDevice: TButton;
    btnDeviceCount: TButton;
    btnGetDeviceID: TButton;
    Label6: TLabel;
    Label2: TLabel;
    Label5: TLabel;
    cbSelectDeviceID: TComboBox;
    btnConnect: TButton;
    btnDisconnect: TButton;
    mmLog: TMemo;
    Label3: TLabel;
    Label4: TLabel;
    Label1: TLabel;
    edOutPort: TEdit;
    edInPort: TEdit;
    cbManualMode: TComboBox;
    btnSetManualMode: TButton;
    btnSetPort: TButton;
    btnSystemStatus: TButton;
    btnPortStatus: TButton;
    btnAutoStatus: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnAutoStatusClick(Sender: TObject);
    procedure btnPortStatusClick(Sender: TObject);
    procedure btnSystemStatusClick(Sender: TObject);
    procedure btnSetManualModeClick(Sender: TObject);
    procedure btnSetPortClick(Sender: TObject);
  private
    { Private declarations }
    FSelectDeviceID: Integer;
    FSelectVDCPPort: Integer;
    FConnected: Boolean;
    FCurrentDeviceID: Integer;
    FCurrentPortStatus: TPortStatus;
    FAutoStatus: Boolean;

    function PopulateComportNum: HRESULT;
    procedure WndProc(var Message: TMessage); override;
  public
    { Public declarations }
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

procedure TForm1.WndProc(var Message: TMessage);
begin
  try
    case Message.Msg of
      WM_CONNECT_CHANGED: mmLog.Lines.Add(Format('DeviceID:%d, Connecte Changed = %s', [FCurrentDeviceID, BoolToStr(FConnected, True)]));
      WM_STATUS_CHANGED:
      begin
        mmLog.Lines.Add(Format('DeviceID:%d, Get Status', [FCurrentDeviceID]));
      end;
    end;
  finally
    inherited WndProc(Message);
  end;
end;

procedure ConnectChanged(ADeviceID: Integer; AConnected: Boolean); stdcall;
begin
  Form1.FConnected := AConnected;
  PostMessage(Form1.Handle, WM_CONNECT_CHANGED, 0, 0);
end;

procedure StatusChanged(ADeviceID: Integer; APortStatus: TPortStatus); stdcall;
begin
  Form1.FCurrentDeviceID := ADeviceID;
  Form1.FCurrentPortStatus := APortStatus;
  PostMessage(Form1.Handle, WM_STATUS_CHANGED, 0, 0);
end;

// 현재 인스톨된 COM포트 목록을 구한다.
procedure TForm1.btnAddDeviceClick(Sender: TObject);
var
  D: TDevice;
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  FillChar(D, SizeOf(TDevice), #0);

  StrPCopy(D.Name, cmeDeviceName.Text);
  D.ControlType := ctSerial;
  with D.SerialControl do
  begin
    PortNum      := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
    PortType     := ptRS422;
    PortBaudRate := br38400;
    PortParity   := ptOdd;
    PortDataBits := db8BITS;
    PortStopBits := sb1Bits;
  end;

  if (K4AI48AddDevice(D, DeviceID) = D_OK) then
  begin
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
    K4AI48CallbackConnectChanged(DeviceID, @ConnectChanged);
    K4AI48CallbackStatusChanged(DeviceID, @StatusChanged);
  end;
end;

procedure TForm1.btnAutoStatusClick(Sender: TObject);
begin
  if K4AI48SetAutoStatus(FSelectDeviceID, not FAutoStatus) = D_OK then
  begin
    FAutoStatus := not FAutoStatus;
    mmLog.Lines.Add(Format('Device %d SetAutoStatus success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d SetAutoStatus Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  if K4AI48Connect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Connect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Connect Fail.', [FSelectDeviceID]));

  K4AI48LogPath(FSelectDeviceID, PChar(ExtractFilePath(Application.ExeName) + 'log\Client\'));
  K4AI48LogExt(FSelectDeviceID, PChar(Format('%d_PORT.log', [FSelectDeviceID])));
  K4AI48LogEnabled(FSelectDeviceID, True);
end;

procedure TForm1.btnDeleteDeviceClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if cbSelectDeviceID.ItemIndex < 0 then exit;

  DeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
  K4AI48DeleteDevice(DeviceID);
  cbSelectDeviceID.Items.Delete(cbSelectDeviceID.ItemIndex);
  FSelectDeviceID := cbSelectDeviceID.ItemIndex;
end;

procedure TForm1.btnDeviceCountClick(Sender: TObject);
var
  DeviceCount: Integer;
begin
  if K4AI48GetDeviceCount(DeviceCount) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device count success.', []));
    mmLog.Lines.Add(Format('Device count %d.', [DeviceCount]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device count fail.', []));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if K4AI48Disconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnGetDeviceIDClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  if K4AI48GetDeviceIDByName(PChar(cmeDeviceName.Text), DeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device ID by Name %s success.', [cmeDeviceName.Text]));
    mmLog.Lines.Add(Format('Device id %d.', [DeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device ID by Name %s fail.', [cmeDeviceName.Text]));
end;

procedure TForm1.btnPortStatusClick(Sender: TObject);
var
  PortStatus: TPortStatus;
begin
  if (K4AI48GetPortStatus(FSelectDeviceID, PortStatus) = D_OK) then
  begin
    mmLog.Lines.Add(Format('Device %d GetPortStatus success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('In1 = %d', [Integer(PortStatus.In1)]));
    mmLog.Lines.Add(Format('In2 = %d', [Integer(PortStatus.In2)]));
    mmLog.Lines.Add(Format('In3 = %d', [Integer(PortStatus.In3)]));
    mmLog.Lines.Add(Format('In4 = %d', [Integer(PortStatus.In4)]));
    mmLog.Lines.Add(Format('Out1 = %d', [PortStatus.Out1]));
    mmLog.Lines.Add(Format('Out2 = %d', [PortStatus.Out2]));
    mmLog.Lines.Add(Format('StatusMode = %d', [Integer(PortStatus.StatusMode)]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetPortStatus Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnSetManualModeClick(Sender: TObject);
var
  StatusMode: TStatusMode;
begin
  StatusMode := TStatusMode(cbManualMode.Items.Objects[cbManualMode.ItemIndex]);

  if (K4AI48SetManualMode(FSelectDeviceID, StatusMode) = D_OK) then
  begin
    mmLog.Lines.Add(Format('Device %d SetManualMode success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('StatusMode = %d', [Integer(StatusMode)]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d SetManualMode Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnSetPortClick(Sender: TObject);
var
  OutPort: Byte;
  InPort: Byte;
begin
  OutPort := StrToIntDef(edOutPort.Text, 0);
  InPort := StrToIntDef(edInPort.Text, 0);

  if (K4AI48SetPort(FSelectDeviceID, OutPort, InPort) = D_OK) then
  begin
    mmLog.Lines.Add(Format('Device %d SetPort success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('OutPort = %d', [OutPort]));
    mmLog.Lines.Add(Format('InPort = %d', [InPort]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d SetPort Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnSystemStatusClick(Sender: TObject);
var
  Model: PChar;
  Remote: Word;
begin
  Model := StrAlloc(16);
  try
    if (K4AI48GetSystemStatus(FSelectDeviceID, Model, Remote) = D_OK) then
    begin
      mmLog.Lines.Add(Format('Device %d GetSystemStatus success.', [FSelectDeviceID]));
      mmLog.Lines.Add(Format('Model = %s', [Model]));
      mmLog.Lines.Add(Format('Remote = %d', [Remote]));
    end
    else mmLog.Lines.Add(Format('[Error] Device %d GetSystemStatus Fail.', [FSelectDeviceID]));
  finally
    StrDispose(Model);
  end;
end;

procedure TForm1.cbSelectDeviceIDClick(Sender: TObject);
begin
  FSelectDeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateComportNum;

  FAutoStatus := False;
end;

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

end.
