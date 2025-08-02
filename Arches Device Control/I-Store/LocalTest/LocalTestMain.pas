unit LocalTestMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Registry, WMSerial, WMLyric,
  WMIStore;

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
    btnConnect: TButton;
    btnDisconnect: TButton;
    btnRead: TButton;
    mmLog: TMemo;
    btnErase: TButton;
    Label7: TLabel;
    cmeSceneID: TEdit;
    Label8: TLabel;
    cmeUser: TEdit;
    Label11: TLabel;
    cmePassword: TEdit;
    WMIStore1: TWMIStore;
    btnDissolve: TButton;
    btnSlide: TButton;
    btnVenetian: TButton;
    btnUser: TButton;
    btnPassword: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnReadClick(Sender: TObject);
    procedure btnEraseClick(Sender: TObject);
    procedure btnDissolveClick(Sender: TObject);
    procedure btnSlideClick(Sender: TObject);
    procedure btnVenetianClick(Sender: TObject);
    procedure btnUserClick(Sender: TObject);
    procedure btnPasswordClick(Sender: TObject);
    procedure WMIStore1DataEvent(Sender: TObject);
  private
    { Private declarations }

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

procedure TForm1.WMIStore1DataEvent(Sender: TObject);
begin

end;

// 현재 인스톨된 COM포트 목록을 구한다.
procedure TForm1.btnConnectClick(Sender: TObject);
begin
  WMIStore1.ControlType := TControlType(cbControlType.Items.Objects[cbControlType.ItemIndex]);
  case WMIStore1.ControlType of
    ctSerial:
      WMIStore1.ComPort := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
    ctSocket:
      begin
        WMIStore1.ControlIP := cmeHostIP.Text;
        WMIStore1.ControlPort := StrToInt(cmeHostPort.Text);
      end;
  end;
  if WMIStore1.Connect then
    mmLog.Lines.Add(Format('Connect success.', []))
  else mmLog.Lines.Add(Format('[Error] Connect Fail.', []));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if WMIStore1.Disconnect then
    mmLog.Lines.Add(Format('Disconnect success.', []))
  else mmLog.Lines.Add(Format('[Error] Disconnect Fail.', []));
end;

procedure TForm1.btnDissolveClick(Sender: TObject);
begin
  if WMIStore1.Dissolve = D_OK then
    mmLog.Lines.Add(Format('Dissolve success.', []))
  else mmLog.Lines.Add(Format('[Error] Dissolve Fail.', []));
end;

procedure TForm1.btnReadClick(Sender: TObject);
var
  R: Integer;
begin
  R := WMIStore1.Read(StrToInt(cmeSceneID.Text));
  if R = D_OK then
    mmLog.Lines.Add(Format('Read success.', []))
  else mmLog.Lines.Add(Format('[Error] Read Fail. ErrorCode=%x', [R]));
end;

procedure TForm1.btnSlideClick(Sender: TObject);
begin
  if WMIStore1.Dissolve = D_OK then
    mmLog.Lines.Add(Format('Slide success.', []))
  else mmLog.Lines.Add(Format('[Error] Slide Fail.', []));
end;

procedure TForm1.btnUserClick(Sender: TObject);
begin
  if WMIStore1.User(cmeUser.Text) = D_OK then
    mmLog.Lines.Add(Format('User success.', []))
  else mmLog.Lines.Add(Format('[Error] User Fail.', []));
end;

procedure TForm1.btnVenetianClick(Sender: TObject);
begin
  if WMIStore1.Venetian = D_OK then
    mmLog.Lines.Add(Format('Venetian success.', []))
  else mmLog.Lines.Add(Format('[Error] Venetian Fail.', []));
end;

procedure TForm1.btnEraseClick(Sender: TObject);
begin
  if WMIStore1.Erase = D_OK then
    mmLog.Lines.Add(Format('Erase success.', []))
  else mmLog.Lines.Add(Format('[Error] Erase Fail.', []));
end;

procedure TForm1.btnPasswordClick(Sender: TObject);
begin
  if WMIStore1.Password(cmePassword.Text) = D_OK then
    mmLog.Lines.Add(Format('Password success.', []))
  else mmLog.Lines.Add(Format('[Error] Password Fail.', []));
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSocket));
  cmeHostIP.Text := '192.168.0.105';
  cmeHostPort.Text := '23';
  cmeUser.Text := 'ytn';
  cmePassword.Text := '1234';

  WMIStore1.LogPath := ExtractFilePath(Application.ExeName) + 'Log\';
  WMIStore1.LogExt  := 'IStore.log';
  WMIStore1.LogEnabled := True;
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
