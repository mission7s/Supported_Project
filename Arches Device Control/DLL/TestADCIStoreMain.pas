unit TestADCIStoreMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Registry, TestADCIStoreConsts;

const
  ControlTypeNames: array[ctSerial..ctSocket] of String =
    (
      'SERIAL',
      'SOCKET'
    );

type
  TForm1 = class(TForm)
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    cbComportNum: TComboBox;
    cbControlType: TComboBox;
    cmeHostIP: TEdit;
    cmeHostPort: TEdit;
    mmLog: TMemo;
    Label9: TLabel;
    cmeDeviceName: TEdit;
    btnAddDevice: TButton;
    btnDeleteDevice: TButton;
    btnGetDeviceID: TButton;
    btnDeviceCount: TButton;
    Label10: TLabel;
    cbSelectDeviceID: TComboBox;
    btnConnect: TButton;
    btnDisconnect: TButton;
    Label7: TLabel;
    Label8: TLabel;
    Label11: TLabel;
    cmeSceneID: TEdit;
    cmeUser: TEdit;
    cmePassword: TEdit;
    btnRead: TButton;
    btnErase: TButton;
    btnDissolve: TButton;
    btnSlide: TButton;
    btnVenetian: TButton;
    btnUser: TButton;
    btnPassword: TButton;
    Label5: TLabel;
    cmeUserCommand: TEdit;
    btnUserCommand: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnReadClick(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnUserClick(Sender: TObject);
    procedure btnPasswordClick(Sender: TObject);
    procedure btnEraseClick(Sender: TObject);
    procedure btnDissolveClick(Sender: TObject);
    procedure btnSlideClick(Sender: TObject);
    procedure btnVenetianClick(Sender: TObject);
    procedure btnUserCommandClick(Sender: TObject);
  private
    { Private declarations }
    FSelectDeviceID: Integer;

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
        PortType     := ptRS232;
        PortBaudRate := br9600;
        PortParity   := ptNone;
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

  if IStoreAddDevice(D, DeviceID) = D_OK then
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  if IStoreConnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Connect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Connect Fail.', [FSelectDeviceID]));

  IStoreLogPath(FSelectDeviceID, PChar(ExtractFilePath(Application.ExeName) + '\Log\'));
  IStoreLogExt(FSelectDeviceID, PChar('IStore_DLL.log'));
  IStoreLogEnabled(FSelectDeviceID, True);

  IStoreSetTimeOut(FSelectDeviceID, 2000);
end;

procedure TForm1.btnDeleteDeviceClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if cbSelectDeviceID.ItemIndex < 0 then exit;

  DeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
  IStoreDeleteDevice(DeviceID);
end;

procedure TForm1.btnDeviceCountClick(Sender: TObject);
var
  DeviceCount: Integer;
begin
  if IStoreGetDeviceCount(DeviceCount) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device count success.', []));
    mmLog.Lines.Add(Format('Device count %d.', [DeviceCount]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device count fail.', []));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if IStoreDisconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnDissolveClick(Sender: TObject);
begin
  if IStoreDissolve(FSelectDeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Dissolve success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Dissolve fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnEraseClick(Sender: TObject);
begin
  if IStoreErase(FSelectDeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Erase success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Erase fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnGetDeviceIDClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  if IStoreGetDeviceIDByName(PChar(cmeDeviceName.Text), DeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device ID by Name %s success.', [cmeDeviceName.Text]));
    mmLog.Lines.Add(Format('Device id %d.', [DeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device ID by Name %s fail.', [cmeDeviceName.Text]));
end;

procedure TForm1.btnPasswordClick(Sender: TObject);
begin
  if IStorePassword(FSelectDeviceID, PChar(cmePassword.Text)) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Password success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Password fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnReadClick(Sender: TObject);
var
  R: Integer;
begin
  R := IStoreRead(FSelectDeviceID, PChar(cmeSceneID.Text));
  if R = D_OK then
    mmLog.Lines.Add(Format('Read success.', []))
  else mmLog.Lines.Add(Format('[Error] Read Fail. ErrorCode=%x', [R]));
end;

procedure TForm1.btnSlideClick(Sender: TObject);
begin
  if IStoreSlide(FSelectDeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Slide success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Slide fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnUserClick(Sender: TObject);
begin
  if IStoreUser(FSelectDeviceID, PChar(cmeUser.Text)) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d User success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d User fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnUserCommandClick(Sender: TObject);
var
  R: Integer;
begin
  R := IStoreUserCommand(FSelectDeviceID, PChar(cmeUserCommand.Text));
  if R = D_OK then
    mmLog.Lines.Add(Format('User Command success.', []))
  else mmLog.Lines.Add(Format('[Error] User Command Fail. ErrorCode=%x', [R]));
end;

procedure TForm1.btnVenetianClick(Sender: TObject);
begin
  if IStoreVenetian(FSelectDeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Venetian success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Venetian fail.', [FSelectDeviceID]));
end;

procedure TForm1.cbSelectDeviceIDClick(Sender: TObject);
begin
  FSelectDeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSocket));
  cmeHostIP.Text := '127.0.0.1';
  cmeHostPort.Text := '203';
  cmeUser.Text := 'ytn';
  cmePassword.Text := 'ytn';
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
