unit LocalTestMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Registry, WMSerial, WMLyric,
  WMIStore, WMIconLogo;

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
    btnTake: TButton;
    mmLog: TMemo;
    Label7: TLabel;
    cmeSource: TEdit;
    Label5: TLabel;
    cmeDestination: TEdit;
    Label6: TLabel;
    cmeLevel: TEdit;
    btnDestinationStatus: TButton;
    btnLockDestination: TButton;
    btnProtectDestination: TButton;
    btnReleaseDestination: TButton;
    btnReleaseSource: TButton;
    brnLevelConfiguration: TButton;
    WMIconLogo1: TWMIconLogo;
    btnPlayItem: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnTakeClick(Sender: TObject);
    procedure btnDestinationStatusClick(Sender: TObject);
    procedure btnLockDestinationClick(Sender: TObject);
    procedure btnProtectDestinationClick(Sender: TObject);
    procedure btnReleaseSourceClick(Sender: TObject);
    procedure brnLevelConfigurationClick(Sender: TObject);
    procedure btnPlayItemClick(Sender: TObject);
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

procedure TForm1.brnLevelConfigurationClick(Sender: TObject);
begin
//
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  WMIconLogo1.ControlType := TControlType(cbControlType.Items.Objects[cbControlType.ItemIndex]);
  case WMIconLogo1.ControlType of
    ctSerial:
      WMIconLogo1.ComPort := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
    ctSocket:
      begin
        WMIconLogo1.ControlIP := cmeHostIP.Text;
        WMIconLogo1.ControlPort := StrToInt(cmeHostPort.Text);
      end;
  end;
  if WMIconLogo1.Connect then
    mmLog.Lines.Add(Format('Connect success.', []))
  else mmLog.Lines.Add(Format('[Error] Connect Fail.', []));
end;

procedure TForm1.btnDestinationStatusClick(Sender: TObject);
begin
//
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if WMIconLogo1.Disconnect then
    mmLog.Lines.Add(Format('Disconnect success.', []))
  else mmLog.Lines.Add(Format('[Error] Disconnect Fail.', []));
end;

procedure TForm1.btnLockDestinationClick(Sender: TObject);
begin
//
end;

procedure TForm1.btnPlayItemClick(Sender: TObject);
var
  R: Integer;
  Command: TKeyerCommand;
  Flag: TPlayItemFlags;
  PlaybackStatus: TPlaybackStatus;
begin
  Command.CutOn := True;
//  R := WMIconLogo1.PlayItem(ciPlaybackCard, ciPlaybackCard, 1, Command, );
  R := WMIconLogo1.PlayItem(2, 2, 1, Command, Flag, PlaybackStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('PlayItem success.', []));
    with PlaybackStatus do
    begin
      mmLog.Lines.Add(Format('CardID = %d', [CardID]));
      mmLog.Lines.Add(Format('ItemNumber = %d', [ItemNumber]));
//      mmLog.Lines.Add(Format('ProtectID = %d', [LockProtectID]));
//      mmLog.Lines.Add(Format('ProtectAD = %d', [LockProtectAD]));
    end;
  end
  else mmLog.Lines.Add(Format('[Error] PlayItem Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnProtectDestinationClick(Sender: TObject);
begin
//
end;

procedure TForm1.btnReleaseSourceClick(Sender: TObject);
begin
//
end;

procedure TForm1.btnTakeClick(Sender: TObject);
begin
//
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSerial));
  cbComportNum.ItemIndex := cbComportNum.Items.IndexOfObject(TObject(2));

  WMIconLogo1.LogPath := ExtractFilePath(Application.ExeName) + 'Log\';
  WMIconLogo1.LogExt  := 'NVision.log';
  WMIconLogo1.LogEnabled := True;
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
