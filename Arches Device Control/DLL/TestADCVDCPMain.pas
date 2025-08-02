unit TestADCVDCPMain;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Registry, Mask, TestADCVDCPConsts;

const
  WM_CONNECT_CHANGED  = WM_USER + 2001;
  WM_TIMECODE_CHANGED = WM_USER + 2002;
  WM_STATUS_CHANGED   = WM_USER + 2003;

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
    btnGetDeviceID: TButton;
    btnDeviceCount: TButton;
    btnIDRequest: TButton;
    btnIDSize: TButton;
    Label10: TLabel;
    cmeCurrentTC: TEdit;
    Label11: TLabel;
    cmeConnected: TEdit;
    btnAutoStatus: TButton;
    btnAddDeviceSerial: TButton;
    btnLogEnabled: TButton;
    btnRecordCueWithData: TButton;
    btnRecordCue: TButton;
    btnRecord: TButton;
    btnStill: TButton;
    btnStep: TButton;
    btnContinue: TButton;
    btnJog: TButton;
    btnShuttle: TButton;
    cmeFramesOrSpeed: TEdit;
    Label12: TLabel;
    btnIDDelete: TButton;
    btnRemainTC: TButton;
    Button1: TButton;
    btnIDList: TButton;
    btnIDNext: TButton;
    btnIDAddsList: TButton;
    btnIDDeletedsList: TButton;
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
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
    procedure btnIDRequestClick(Sender: TObject);
    procedure btnIDSizeClick(Sender: TObject);
    procedure btnAutoStatusClick(Sender: TObject);
    procedure btnAddDeviceSerialClick(Sender: TObject);
    procedure btnLogEnabledClick(Sender: TObject);
    procedure btnRecordCueWithDataClick(Sender: TObject);
    procedure btnRecordCueClick(Sender: TObject);
    procedure btnRecordClick(Sender: TObject);
    procedure btnStepClick(Sender: TObject);
    procedure btnStillClick(Sender: TObject);
    procedure btnContinueClick(Sender: TObject);
    procedure btnJogClick(Sender: TObject);
    procedure btnShuttleClick(Sender: TObject);
    procedure btnIDDeleteClick(Sender: TObject);
    procedure btnRemainTCClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure btnIDListClick(Sender: TObject);
    procedure btnIDNextClick(Sender: TObject);
    procedure btnIDAddsListClick(Sender: TObject);
    procedure btnIDDeletedsListClick(Sender: TObject);
  private
    { Private declarations }
    FSelectDeviceID: Integer;
    FSelectVDCPPort: Integer;
    FConnected: Boolean;
    FCurrentDeviceID: Integer;
    FCurrentTC: String;
    FCurrentPortStatus: TPortStateStatus;
    FAutoStatus: Boolean;

    function PopulateControlType: HRESULT;
    function PopulateComportNum: HRESULT;
    function PopulateLouthPort: HRESULT;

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
      WM_CONNECT_CHANGED: cmeConnected.Text := BoolToStr(FConnected, True);
      WM_TIMECODE_CHANGED:
      begin
//        cmeCurrentTC.Text := FCurrentTC;
//        mmLog.Lines.Add(Format('DeviceID:%d, Current TC:%s', [FCurrentDeviceID, FCurrentTC]));
      end;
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

procedure TimeCodeChanged(ADeviceID: Integer; ATC: PChar); stdcall;
begin
  Form1.FCurrentDeviceID := ADeviceID;
  Form1.FCurrentTC := String(ATC);
  PostMessage(Form1.Handle, WM_TIMECODE_CHANGED, 0, 0);
end;

procedure StateStatusChanged(ADeviceID: Integer; APortStateStatus: TPortStateStatus); stdcall;
begin
  Form1.FCurrentDeviceID := ADeviceID;
  Form1.FCurrentPortStatus := APortStateStatus;
  PostMessage(Form1.Handle, WM_STATUS_CHANGED, 0, 0);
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

function TForm1.PopulateLouthPort: HRESULT;
var
  I: Integer;
begin
  Result := S_OK;

  cbVDCPPort.Clear;

  for I := -10 to 10 do
  begin
    cbVDCPPort.Items.AddObject(IntToStr(I), TObject(I));
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;
  PopulateLouthPort;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSerial));

  FAutoStatus := False;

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
    VDCPCallbackConnectChanged(DeviceID, @ConnectChanged);
    VDCPCallbackTimeCodeChanged(DeviceID, @TimeCodeChanged);
    VDCPCallbackStateStatusChanged(DeviceID, @StateStatusChanged);
//    VDCPSetAutoStatus(DeviceID, True);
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

  VDCPLogPath(FSelectDeviceID, PChar(ExtractFilePath(Application.ExeName) + 'log\Client\'));
  VDCPLogExt(FSelectDeviceID, PChar(Format('%d_PORT.log', [FSelectDeviceID])));
  VDCPLogEnabled(FSelectDeviceID, True);
end;

procedure TForm1.btnContinueClick(Sender: TObject);
begin
  if VDCPContinue(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Continue success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Continue Fail.', [FSelectDeviceID]));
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

procedure TForm1.btnIDRequestClick(Sender: TObject);
var
  IDRequest: TIDRequest;
begin
  mmLog.Lines.Add(Format('%s', [FormatDateTime('[hh:nn:ss:zzz]', Now)]));
  if VDCPGetIDRequest(FSelectDeviceID, PChar(cmeClipID.Text), IDRequest) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetIDRequest success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('InDisk %s.', [BoolToStr(IDRequest.InDisk, True)]));
    mmLog.Lines.Add(Format('InMarkedForXFer %s.', [BoolToStr(IDRequest.InMarkedForXFer, True)]));
    mmLog.Lines.Add(Format('InRemoteSystem %s.', [BoolToStr(IDRequest.InRemoteSystem, True)]));
    mmLog.Lines.Add(Format('DeleteProtected %s.', [BoolToStr(IDRequest.DeleteProtected, True)]));
    mmLog.Lines.Add(Format('InArchive %s.', [BoolToStr(IDRequest.InArchive, True)]));
    mmLog.Lines.Add(Format('ArchivePending %s.', [BoolToStr(IDRequest.ArchivePending, True)]));
    mmLog.Lines.Add(Format('InXFer %s.', [BoolToStr(IDRequest.InXFer, True)]));
    mmLog.Lines.Add(Format('OperationPending %s.', [BoolToStr(IDRequest.OperationPending, True)]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetIDRequest Fail.', [FSelectDeviceID]));
  mmLog.Lines.Add(Format('%s', [FormatDateTime('[hh:nn:ss:zzz]', Now)]));
end;

procedure TForm1.btnIDSizeClick(Sender: TObject);
var
  DurationTC: PChar;
begin
  DurationTC := StrAlloc(12);
  try
    if VDCPGetSize(FSelectDeviceID, PChar(cmeClipID.Text), DurationTC) = D_OK then
    begin
      mmLog.Lines.Add(Format('Device %d GetSize success.', [FSelectDeviceID]));
      mmLog.Lines.Add(Format('Duration TC %s.', [DurationTC]));
    end
    else mmLog.Lines.Add(Format('[Error] Device %d GetSize Fail.', [FSelectDeviceID]));
  finally
    StrDispose(DurationTC);
  end;
end;

procedure TForm1.btnJogClick(Sender: TObject);
begin
  if VDCPJog(FSelectDeviceID, StrToFloatDef(cmeFramesOrSpeed.Text, 0)) = D_OK then
    mmLog.Lines.Add(Format('Device %d Jog success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Jog Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnLogEnabledClick(Sender: TObject);
begin
  if VDCPLogPath(FSelectDeviceID, 'D:\Log\') = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d LogPath success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d LogPath Fail.', [FSelectDeviceID]));

  if VDCPLogExt(FSelectDeviceID, 'log') = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d LogExt success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d LogExt Fail.', [FSelectDeviceID]));

  if VDCPLogEnabled(FSelectDeviceID, True) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d LogEnabled success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d LogEnabled Fail.', [FSelectDeviceID]));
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

procedure TForm1.btnAddDeviceSerialClick(Sender: TObject);
var
  S: TSerialControl;
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  ZeroMemory(@S, SizeOf(TSerialControl));

  with S do
  begin
    PortNum      := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
    PortType     := ptRS422;
    PortBaudRate := br38400;
    PortParity   := ptOdd;
    PortDataBits := db8BITS;
    PortStopBits := sb1Bits;
  end;

  if VDCPAddDeviceSerial(PChar(cmeDeviceName.Text), S, DeviceID) = D_OK then
  begin
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
    VDCPCallbackConnectChanged(DeviceID, @ConnectChanged);
    VDCPCallbackTimeCodeChanged(DeviceID, @TimeCodeChanged);
    VDCPCallbackStateStatusChanged(DeviceID, @StateStatusChanged);
//    VDCPSetAutoStatus(DeviceID, True);
  end;
end;

procedure TForm1.btnAutoStatusClick(Sender: TObject);
begin
  if VDCPSetAutoStatus(FSelectDeviceID, not FAutoStatus) = D_OK then
  begin
    FAutoStatus := not FAutoStatus;
    mmLog.Lines.Add(Format('Device %d SetAutoStatus success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d SetAutoStatus Fail.', [FSelectDeviceID]));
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

procedure TForm1.btnStepClick(Sender: TObject);
begin
  if VDCPStep(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Step success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Step Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnStillClick(Sender: TObject);
begin
  if VDCPPause(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Still success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Still Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnStopClick(Sender: TObject);
begin
  if VDCPStop(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Stop success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Stop Fail.', [FSelectDeviceID]));
end;

procedure TForm1.Button1Click(Sender: TObject);
var
  TotalTC, AvailableTC: PChar;
begin
  TotalTC := StrAlloc(15);
  AvailableTC := StrAlloc(15);
  try
    if VDCPGetStorageTimeRemaining(FSelectDeviceID, TotalTC, AvailableTC) = D_OK then
    begin
      mmLog.Lines.Add(Format('Device %d GetStorageTimeRemaining success.', [FSelectDeviceID]));
      mmLog.Lines.Add(Format('Total Time Remaining : %s', [TotalTC]));
      mmLog.Lines.Add(Format('Largest Available Chunk : %s', [AvailableTC]));
    end
    else mmLog.Lines.Add(Format('[Error] Device %d GetStorageTimeRemaining Fail.', [FSelectDeviceID]));
  finally
    StrDispose(AvailableTC);
    StrDispose(TotalTC);
  end;
end;

procedure TForm1.btnIDAddsListClick(Sender: TObject);
var
  IDs: TIDs;
  RemainIDCount: Integer;
  I: Integer;
begin
  if VDCPGetIDsAdded(FSelectDeviceID, RemainIDCount, IDs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetIDsAdded success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Remian ID Count %d.', [RemainIDCount]));
    for I := Low(IDs) to High(IDs) do
      mmLog.Lines.Add(Format('ID %d : %s', [I, IDs[I]]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetIDsAdded Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnIDDeleteClick(Sender: TObject);
begin
  if VDCPIDDelete(FSelectDeviceID, PChar(cmeClipID.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d IDDelete success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d IDDelete Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnIDDeletedsListClick(Sender: TObject);
var
  IDs: TIDs;
  RemainIDCount: Integer;
  I: Integer;
begin
  if VDCPGetIDsDeleted(FSelectDeviceID, RemainIDCount, IDs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetIDsDeleted success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Remian ID Count %d.', [RemainIDCount]));
    for I := Low(IDs) to High(IDs) do
      mmLog.Lines.Add(Format('ID %d : %s', [I, IDs[I]]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetIDsDeleted Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnIDListClick(Sender: TObject);
var
  IDs: TIDs;
  RemainIDCount: Integer;
  I: Integer;
begin
  if VDCPGetList(FSelectDeviceID, ltAlphanumeric, RemainIDCount, IDs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetList success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Remian ID Count %d.', [RemainIDCount]));
    for I := Low(IDs) to High(IDs) do
      mmLog.Lines.Add(Format('ID %d : %s', [I, IDs[I]]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetList Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnIDNextClick(Sender: TObject);
var
  IDs: TIDs;
  RemainIDCount: Integer;
  I: Integer;
begin
  if VDCPGetNext(FSelectDeviceID, RemainIDCount, IDs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d GetNext success.', [FSelectDeviceID]));
    mmLog.Lines.Add(Format('Remian ID Count %d.', [RemainIDCount]));
    for I := Low(IDs) to High(IDs) do
      mmLog.Lines.Add(Format('ID %d : %s', [I, IDs[I]]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d GetNext Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnShuttleClick(Sender: TObject);
begin
  if VDCPShuttle(FSelectDeviceID, StrToFloatDef(cmeFramesOrSpeed.Text, 0)) = D_OK then
    mmLog.Lines.Add(Format('Device %d Shuttle success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Shuttle Fail.', [FSelectDeviceID]));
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

procedure TForm1.btnRecordClick(Sender: TObject);
begin
  if VDCPRec(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Record success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Record Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnRecordCueClick(Sender: TObject);
begin
  if VDCPRecordCue(FSelectDeviceID, PChar(cmeClipID.Text), PChar(cmeDuration.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d RecordCue success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d RecordCue Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnRecordCueWithDataClick(Sender: TObject);
begin
  if VDCPRecordCueWithData(FSelectDeviceID, PChar(cmeClipID.Text), '00:00:00:00', PChar(cmeDuration.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d RecordCueWithData success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d RecordCueWithData Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnRemainTCClick(Sender: TObject);
var
  TC: PChar;
begin
  TC := StrAlloc(12);
  try
    if VDCPGetPositionRequest(FSelectDeviceID, ptRemain, TC) = D_OK then
    begin
      mmLog.Lines.Add(Format('Device %d GetPositionRequest Remain TC success.', [FSelectDeviceID]));
      mmLog.Lines.Add(Format('Remain TC : %s', [TC]));
    end
    else mmLog.Lines.Add(Format('[Error] Device %d GetPositionRequest Remain TC Fail.', [FSelectDeviceID]));
  finally
    StrDispose(TC);
  end;
end;

procedure TForm1.btnCurrentTCClick(Sender: TObject);
var
  TC: PChar;
begin
  TC := StrAlloc(12);
  try
    if VDCPGetPositionRequest(FSelectDeviceID, ptCurrent, TC) = D_OK then
    begin
      mmLog.Lines.Add(Format('Device %d GetPositionRequest Current TC success.', [FSelectDeviceID]));
      mmLog.Lines.Add(Format('Current TC : %s', [TC]));
    end
    else mmLog.Lines.Add(Format('[Error] Device %d GetPositionRequest Current TC Fail.', [FSelectDeviceID]));
  finally
    StrDispose(TC);
  end;
end;

procedure TForm1.btnPlayCueClick(Sender: TObject);
begin
  if VDCPPlayCue(FSelectDeviceID, PChar(cmeClipID.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d PlayCue success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d PlayCue Fail.', [FSelectDeviceID]));
end;

end.
