unit TestADCVDCPMain;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Registry, Mask, TestADCVDCPConsts;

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
    btnOpenPort: TButton;
    btnSelectPort: TButton;
    btnClosePort: TButton;
    cmeDeviceName: TEdit;
    Label5: TLabel;
    Label6: TLabel;
    cbSelectDeviceID: TComboBox;
    mmLog: TMemo;
    Label7: TLabel;
    cbVDCPPort: TComboBox;
    btnPlayCueWithData: TButton;
    btnPlay: TButton;
    Label8: TLabel;
    cmeClipID: TEdit;
    Label9: TLabel;
    cmeDuration: TEdit;
    btnStop: TButton;
    btnPortStateStatus: TButton;
    btnCurrentTC: TButton;
    btnPlayCue: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnOpenPortClick(Sender: TObject);
    procedure btnSelectPortClick(Sender: TObject);
    procedure btnClosePortClick(Sender: TObject);
    procedure btnPlayCueWithDataClick(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure btnPortStateStatusClick(Sender: TObject);
    procedure btnCurrentTCClick(Sender: TObject);
    procedure btnPlayCueClick(Sender: TObject);
  private
    { Private declarations }
    FSelectDeviceID: Integer;
    FSelectVDCPPort: Integer;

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

  // 테스트 데이터
{  cbComportNum.ItemIndex  := cbComportNum.Items.IndexOfObject(TObject(21));
  cmeDeviceName.Text      := 'DEC1';
  btnAddDevice.Click;

  cbSelectDeviceID.ItemIndex  := cbSelectDeviceID.Items.IndexOfObject(TObject(0));
  cbVDCPPort.ItemIndex := 1;

  cmeClipID.Text   := 'TMID0001';
  cmeDuration.Text := '00:00:15:00'; }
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

  with D.SerialControl do
  begin
    PortNum      := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
    PortType     := ptRS422;
    PortBaudRate := br38400;
    PortParity   := ptOdd;
    PortDataBits := db8BITS;
    PortStopBits := sb1Bits;
  end;

  if VDCPAddDevice(D, DeviceID) = D_OK then
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
end;

procedure TForm1.btnDeleteDeviceClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if cbSelectDeviceID.ItemIndex < 0 then exit;

  DeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
  VDCPDeleteDevice(DeviceID);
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
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if VDCPDisconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnOpenPortClick(Sender: TObject);
begin
  FSelectVDCPPort := StrToInt(cbVDCPPort.Text);
  if VDCPOpen(FSelectDeviceID, FSelectVDCPPort, $01) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Open success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Device %d louth port number = %d.', [FSelectDeviceID, FSelectVDCPPort]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Open fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnSelectPortClick(Sender: TObject);
begin
  if VDCPSelectPort(FSelectDeviceID, FSelectVDCPPort) = D_OK then
    mmLog.Lines.Add(Format('Device %d SelectPort success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d SelectPort Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnClosePortClick(Sender: TObject);
begin
  if VDCPClosePort(FSelectDeviceID, FSelectVDCPPort) = D_OK then
    mmLog.Lines.Add(Format('Device %d ClosePort success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d ClosePort Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnPlayCueWithDataClick(Sender: TObject);
begin
  if VDCPPlayCueWithData(FSelectDeviceID, PChar(cmeClipID.Text), '00:00:00:00', PChar(cmeDuration.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d PlayCueWithData success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d PlayCueWithData Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnPlayClick(Sender: TObject);
begin
  if VDCPPlay(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Play success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Play Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnStopClick(Sender: TObject);
begin
  if VDCPStop(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Stop success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Stop Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnPortStateStatusClick(Sender: TObject);
var
  PortStateStatus: TPortStateStatus;
begin
  if VDCPGetPortStateStatus(FSelectDeviceID, PortStateStatus) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetPortStateStatus success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Idle %s.', [BoolToStr(PortStateStatus.Idle, True)]));
    mmLog.Lines.Add(Format('Cue %s.', [BoolToStr(PortStateStatus.Cue, True)]));
    mmLog.Lines.Add(Format('PlayRecord %s.', [BoolToStr(PortStateStatus.PlayRecord, True)]));
    mmLog.Lines.Add(Format('Still %s.', [BoolToStr(PortStateStatus.Still, True)]));
    mmLog.Lines.Add(Format('Jog %s.', [BoolToStr(PortStateStatus.Jog, True)]));
    mmLog.Lines.Add(Format('Shuttle %s.', [BoolToStr(PortStateStatus.Shuttle, True)]));
    mmLog.Lines.Add(Format('PortBusy %s.', [BoolToStr(PortStateStatus.PortBusy, True)]));
    mmLog.Lines.Add(Format('CueDone %s.', [BoolToStr(PortStateStatus.CueDone, True)]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetPortStateStatus Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnCurrentTCClick(Sender: TObject);
var
  TC: array[0..11] of Char;
begin
  if VDCPGetPositionRequest(FSelectDeviceID, ptCurrent, TC) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetPositionRequest success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Current TC : %s', [TC]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetPositionRequest Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnPlayCueClick(Sender: TObject);
begin
  if VDCPPlayCue(FSelectDeviceID, PChar(cmeClipID.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d PlayCue success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d PlayCue Fail.', [FSelectDeviceID]));
end;

end.
