unit TestADCBVWMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Registry, Mask, TestADCBVWConsts;

type
  TForm1 = class(TForm)
    mmLog: TMemo;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    cbComportNum: TComboBox;
    cbControlType: TComboBox;
    cmeHostIP: TEdit;
    cmeHostPort: TEdit;
    cmeDeviceName: TEdit;
    btnAddDevice: TButton;
    btnDeleteDevice: TButton;
    btnGetDeviceID: TButton;
    btnDeviceCount: TButton;
    Label6: TLabel;
    btnConnect: TButton;
    btnDisconnect: TButton;
    cbSelectDeviceID: TComboBox;
    Label9: TLabel;
    cmeCueUpTC: TEdit;
    btnCueUpWithData: TButton;
    btnPlay: TButton;
    btnStop: TButton;
    btnFastFoward: TButton;
    btnRewind: TButton;
    btnEject: TButton;
    btnStatusSense: TButton;
    btnCurrentTC: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnCueUpWithDataClick(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure btnFastFowardClick(Sender: TObject);
    procedure btnRewindClick(Sender: TObject);
    procedure btnEjectClick(Sender: TObject);
    procedure btnStatusSenseClick(Sender: TObject);
    procedure btnCurrentTCClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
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

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  if BVWConnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Connect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Connect Fail.', [FSelectDeviceID]));

  BVWLogPath(FSelectDeviceID, '.\Log\');
  BVWLogExt(FSelectDeviceID, '_Port.log');
  BVWLogEnabled(FSelectDeviceID, True);
end;

procedure TForm1.btnCueUpWithDataClick(Sender: TObject);
begin
  if BVWCueUpWithData(FSelectDeviceID, PChar(cmeCueUpTC.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d CueUpWithData success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d CueUpWithData Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnCurrentTCClick(Sender: TObject);
var
  DropFrame: Boolean;
  TC, UB: PChar;
begin
  TC := StrAlloc(12);
  UB := StrAlloc(12);
  try
    if BVWGetCurrentTimeSense(FSelectDeviceID, $11, DropFrame, TC, UB) = D_OK then
    begin
      mmLog.Lines.Add(Format('Device %d GetCurrentTimeSense success.', [FSelectDeviceID]));
      mmLog.Lines.Add(Format('DropFrame %s.', [BoolToStr(DropFrame, True)]));
      mmLog.Lines.Add(Format('Current TC : %s', [TC]));
      mmLog.Lines.Add(Format('Current UB : %s', [UB]));
    end
    else mmLog.Lines.Add(Format('[Error] Device %d GetCurrentTimeSense Fail.', [FSelectDeviceID]));
  finally
    StrDispose(TC);
    StrDispose(UB);
  end;
end;

procedure TForm1.btnDeleteDeviceClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if cbSelectDeviceID.ItemIndex < 0 then exit;

  DeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
  BVWDeleteDevice(DeviceID);
end;

procedure TForm1.btnDeviceCountClick(Sender: TObject);
var
  DeviceCount: Integer;
begin
  if BVWGetDeviceCount(DeviceCount) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device count success.', []));
    mmLog.Lines.Add(Format('Device count %d.', [DeviceCount]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device count fail.', []));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if BVWDisconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnEjectClick(Sender: TObject);
begin
  if BVWEject(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Eject success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Eject Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnFastFowardClick(Sender: TObject);
begin
  if BVWFastFWD(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Fast Foward success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Fast Foward Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnGetDeviceIDClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  if BVWGetDeviceIDByName(PChar(cmeDeviceName.Text), DeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device ID by Name %s success.', [cmeDeviceName.Text]));
    mmLog.Lines.Add(Format('Device id %d.', [DeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device ID by Name %s fail.', [cmeDeviceName.Text]));
end;

procedure TForm1.btnPlayClick(Sender: TObject);
begin
  if BVWPlay(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Play success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Play Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnRewindClick(Sender: TObject);
begin
  if BVWRewind(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Rewind success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Rewind Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnStatusSenseClick(Sender: TObject);
var
  StatusSense: TStatusSense;
begin
  if BVWGetStatusSense(FSelectDeviceID, StatusSense) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetStatusSense success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Local %s.', [BoolToStr(StatusSense.Local, True)]));
    mmLog.Lines.Add(Format('HeadError %s.', [BoolToStr(StatusSense.HeadError, True)]));
    mmLog.Lines.Add(Format('TapeTrouble %s.', [BoolToStr(StatusSense.TapeTrouble, True)]));
    mmLog.Lines.Add(Format('RefVdMissing %s.', [BoolToStr(StatusSense.RefVdMissing, True)]));
    mmLog.Lines.Add(Format('CassetteOut %s.', [BoolToStr(StatusSense.CassetteOut, True)]));
    mmLog.Lines.Add(Format('Play %s.', [BoolToStr(StatusSense.Play, True)]));
    mmLog.Lines.Add(Format('Rec %s.', [BoolToStr(StatusSense.Rec, True)]));
    mmLog.Lines.Add(Format('FastFoward %s.', [BoolToStr(StatusSense.FastFoward, True)]));
    mmLog.Lines.Add(Format('Rewind %s.', [BoolToStr(StatusSense.Rewind, True)]));
    mmLog.Lines.Add(Format('Eject %s.', [BoolToStr(StatusSense.Eject, True)]));
    mmLog.Lines.Add(Format('Stop %s.', [BoolToStr(StatusSense.Stop, True)]));
    mmLog.Lines.Add(Format('TensionRelease %s.', [BoolToStr(StatusSense.TensionRelease, True)]));
    mmLog.Lines.Add(Format('StandBy %s.', [BoolToStr(StatusSense.StandBy, True)]));
    mmLog.Lines.Add(Format('CueUpComplete %s.', [BoolToStr(StatusSense.CueUpComplete, True)]));
    mmLog.Lines.Add(Format('Still %s.', [BoolToStr(StatusSense.Still, True)]));
    mmLog.Lines.Add(Format('VarMode %s.', [BoolToStr(StatusSense.VarMode, True)]));
    mmLog.Lines.Add(Format('Jog %s.', [BoolToStr(StatusSense.Jog, True)]));
    mmLog.Lines.Add(Format('Shuttle %s.', [BoolToStr(StatusSense.Shuttle, True)]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetStatusSense Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnStopClick(Sender: TObject);
begin
  if BVWStop(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Stop success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Stop Fail.', [FSelectDeviceID]));
end;

procedure TForm1.cbSelectDeviceIDClick(Sender: TObject);
begin
  FSelectDeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSerial));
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

  if BVWAddDevice(D, DeviceID) = D_OK then
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
end;

end.
