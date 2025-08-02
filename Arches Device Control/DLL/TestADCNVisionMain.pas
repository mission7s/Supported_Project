unit TestADCNVisionMain;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Registry, Mask, TestADCNVisionConsts;

type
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
    cmeDeviceName: TEdit;
    Label5: TLabel;
    Label6: TLabel;
    cbSelectDeviceID: TComboBox;
    mmLog: TMemo;
    btnGetDeviceID: TButton;
    btnDeviceCount: TButton;
    Label7: TLabel;
    Label8: TLabel;
    btnTake: TButton;
    cmeSource: TEdit;
    cmeDestination: TEdit;
    Label9: TLabel;
    cmeLevel: TEdit;
    btnDestinationStatus: TButton;
    btnLockDestination: TButton;
    btnProtectDestination: TButton;
    btnReleaseDestination: TButton;
    btnReleaseSource: TButton;
    brnLevelConfiguration: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
    procedure btnTakeClick(Sender: TObject);
    procedure btnDestinationStatusClick(Sender: TObject);
    procedure btnLockDestinationClick(Sender: TObject);
    procedure btnProtectDestinationClick(Sender: TObject);
    procedure btnReleaseDestinationClick(Sender: TObject);
    procedure btnReleaseSourceClick(Sender: TObject);
    procedure brnLevelConfigurationClick(Sender: TObject);
  private
    { Private declarations }
    FSelectDeviceID: Integer;
    FConnected: Boolean;

    function PopulateControlType: HRESULT;
    function PopulateComportNum: HRESULT;
  public
    { Public declarations }
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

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

procedure TForm1.brnLevelConfigurationClick(Sender: TObject);
var
  R: Integer;
  LevelConfiguration: TLevelConfiguration;
begin
  R := NVisionGetLevelConfigration(FSelectDeviceID, StrToInt(cmeLevel.Text), LevelConfiguration);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetLevelConfigration success.', [FSelectDeviceID]));
    with LevelConfiguration do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('SignalType = %d', [SignalType]));
      mmLog.Lines.Add(Format('SourceStart = %d', [SourceStart]));
      mmLog.Lines.Add(Format('SourceEnd = %d', [SourceEnd]));
      mmLog.Lines.Add(Format('SourceControllerOffset = %d', [SourceControllerOffset]));
      mmLog.Lines.Add(Format('SourceNull = %d', [SourceNull]));
      mmLog.Lines.Add(Format('DestinationStart = %d', [DestinationStart]));
      mmLog.Lines.Add(Format('DestinationEnd = %d', [DestinationEnd]));
      mmLog.Lines.Add(Format('DestinationControllerOffset = %d', [DestinationControllerOffset]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetLevelConfigration Fail. ErrorCode = %x', [FSelectDeviceID, R]));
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

  if NVisionAddDevice(D, DeviceID) = D_OK then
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
  NVisionDeleteDevice(DeviceID);
end;

procedure TForm1.btnDestinationStatusClick(Sender: TObject);
var
  R: Integer;
  RouterStatus: TRouterStatus;
begin
  R := NVisionGetDestinationStatus(FSelectDeviceID, StrToInt(cmeLevel.Text), StrToInt(cmeDestination.Text), RouterStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetDestinationStatus success.', [FSelectDeviceID]));
    with RouterStatus do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('Source = %d', [Source]));
      mmLog.Lines.Add(Format('Destination = %d', [Destination]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetDestinationStatus Fail. ErrorCode = %x', [FSelectDeviceID, R]));
end;

procedure TForm1.btnDeviceCountClick(Sender: TObject);
var
  DeviceCount: Integer;
begin
  if NVisionGetDeviceCount(DeviceCount) = D_OK then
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
  if NVisionConnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Connect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Connect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if NVisionDisconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnGetDeviceIDClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  if NVisionGetDeviceIDByName(PChar(cmeDeviceName.Text), DeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device ID by Name %s success.', [cmeDeviceName.Text]));
    mmLog.Lines.Add(Format('Device id %d.', [DeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device ID by Name %s fail.', [cmeDeviceName.Text]));
end;

procedure TForm1.btnLockDestinationClick(Sender: TObject);
var
  R: Integer;
  LockProtectStatus: TLockProtectStatus;
begin
  R := NVisionLockDestination(FSelectDeviceID, StrToInt(cmeLevel.Text), StrToInt(cmeDestination.Text), LockProtectStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d LockDestination success.', [FSelectDeviceID]));
    with LockProtectStatus do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('Destination = %d', [Destination]));
      mmLog.Lines.Add(Format('LockID = %d', [LockProtectID]));
      mmLog.Lines.Add(Format('LockAD = %d', [LockProtectAD]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d LockDestination Fail. ErrorCode = %x', [FSelectDeviceID, R]));
end;

procedure TForm1.btnProtectDestinationClick(Sender: TObject);
var
  R: Integer;
  LockProtectStatus: TLockProtectStatus;
begin
  R := NVisionProtectDestination(FSelectDeviceID, StrToInt(cmeLevel.Text), StrToInt(cmeDestination.Text), LockProtectStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d ProtectDestination success.', [FSelectDeviceID]));
    with LockProtectStatus do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('Destination = %d', [Destination]));
      mmLog.Lines.Add(Format('ProtectID = %d', [LockProtectID]));
      mmLog.Lines.Add(Format('ProtectAD = %d', [LockProtectAD]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d ProtectDestination Fail. ErrorCode = %x', [FSelectDeviceID, R]));
end;

procedure TForm1.btnReleaseDestinationClick(Sender: TObject);
var
  R: Integer;
  LockProtectStatus: TLockProtectStatus;
begin
  R := NVisionReleaseDestination(FSelectDeviceID, StrToInt(cmeLevel.Text), StrToInt(cmeDestination.Text), LockProtectStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d ReleaseDestination success.', [FSelectDeviceID]));
    with LockProtectStatus do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('Destination = %d', [Destination]));
      mmLog.Lines.Add(Format('LockProtectID = %d', [LockProtectID]));
      mmLog.Lines.Add(Format('LockProtectAD = %d', [LockProtectAD]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d ReleaseDestination Fail. ErrorCode = %x', [FSelectDeviceID, R]));
end;

procedure TForm1.btnReleaseSourceClick(Sender: TObject);
var
  R: Integer;
  LockProtectStatus: TLockProtectStatus;
begin
  R := NVisionReleaseSource(FSelectDeviceID, StrToInt(cmeLevel.Text), StrToInt(cmeSource.Text), LockProtectStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d ReleaseSource success.', [FSelectDeviceID]));
    with LockProtectStatus do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('Source = %d', [Source]));
      mmLog.Lines.Add(Format('LockProtectID = %d', [LockProtectID]));
      mmLog.Lines.Add(Format('LockProtectAD = %d', [LockProtectAD]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d ReleaseSource Fail. ErrorCode = %x', [FSelectDeviceID, R]));
end;

procedure TForm1.btnTakeClick(Sender: TObject);
var
  R: Integer;
  Status: TStatus;
begin
  R := NVisionTake(FSelectDeviceID, StrToInt(cmeLevel.Text), StrToInt(cmeSource.Text), StrToInt(cmeDestination.Text), Status);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Take success.', [FSelectDeviceID]));
    with Status.RouterStatus do
    begin
      mmLog.Lines.Add(Format('Level = %d', [Level]));
      mmLog.Lines.Add(Format('Source = %d', [Source]));
      mmLog.Lines.Add(Format('Destination = %d', [Destination]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Take Fail. ErrorCode = %x', [FSelectDeviceID, R]));
end;

end.
