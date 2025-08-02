unit LocalTestMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Registry, WMSerial, WMLyric;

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
    WMLyric1: TWMLyric;
    mmLog: TMemo;
    btnExecuteMacros: TButton;
    cmeMacroName: TEdit;
    Label5: TLabel;
    btnReadMessage: TButton;
    Label6: TLabel;
    cmeFrameBuffer: TEdit;
    Label7: TLabel;
    cmeMessageNo: TEdit;
    Label8: TLabel;
    cmeData1: TEdit;
    Label11: TLabel;
    cmeData2: TEdit;
    Label12: TLabel;
    cmeData3: TEdit;
    btnEraseCLIAcute: TButton;
    btnClearFrameBuffer: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnReadClick(Sender: TObject);
    procedure btnExecuteMacrosClick(Sender: TObject);
    procedure btnReadMessageClick(Sender: TObject);
    procedure btnEraseCLIAcuteClick(Sender: TObject);
    procedure btnClearFrameBufferClick(Sender: TObject);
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

// 현재 인스톨된 COM포트 목록을 구한다.
procedure TForm1.btnClearFrameBufferClick(Sender: TObject);
begin
  if WMLyric1.ClearFrameBuffer(StrToInt(cmeFrameBuffer.Text)) = D_OK then
    mmLog.Lines.Add(Format('ClearFrameBuffer success.', []))
  else mmLog.Lines.Add(Format('[Error] ClearFrameBuffer Fail.', []));
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  WMLyric1.ControlType := TControlType(cbControlType.Items.Objects[cbControlType.ItemIndex]);
  case WMLyric1.ControlType of
    ctSerial:
      WMLyric1.ComPort := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
    ctSocket:
      begin
        WMLyric1.ControlIP := cmeHostIP.Text;
        WMLyric1.ControlPort := StrToInt(cmeHostPort.Text);
      end;
  end;
  if WMLyric1.Connect then
    mmLog.Lines.Add(Format('Connect success.', []))
  else mmLog.Lines.Add(Format('[Error] Connect Fail.', []));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if WMLyric1.Disconnect then
    mmLog.Lines.Add(Format('Disconnect success.', []))
  else mmLog.Lines.Add(Format('[Error] Disconnect Fail.', []));
end;

procedure TForm1.btnEraseCLIAcuteClick(Sender: TObject);
begin
  if WMLyric1.ErasesCLIAcute = D_OK then
    mmLog.Lines.Add(Format('ErasesCLIAcute success.', []))
  else mmLog.Lines.Add(Format('[Error] ErasesCLIAcute Fail.', []));
end;

procedure TForm1.btnExecuteMacrosClick(Sender: TObject);
begin
  if WMLyric1.ExecuteMacros([cmeMacroName.Text]) = D_OK then
    mmLog.Lines.Add(Format('ExecuteMacros success.', []))
  else mmLog.Lines.Add(Format('[Error] ExecuteMacros Fail.', []));
end;

procedure TForm1.btnReadClick(Sender: TObject);
begin
  if WMLyric1.Read(StrToInt(cmeFrameBuffer.Text), StrToInt(cmeMessageNo.Text), 0, [cmeData1.Text, cmeData2.Text, cmeData3.Text]) = D_OK then
    mmLog.Lines.Add(Format('Read success.', []))
  else mmLog.Lines.Add(Format('[Error] Read Fail.', []));
end;

procedure TForm1.btnReadMessageClick(Sender: TObject);
begin
  if WMLyric1.ReadMessage(StrToInt(cmeFrameBuffer.Text), StrToInt(cmeMessageNo.Text), 0, [cmeData1.Text, cmeData2.Text, cmeData3.Text]) = D_OK then
    mmLog.Lines.Add(Format('ReadMessage success.', []))
  else mmLog.Lines.Add(Format('[Error] ReadMessage Fail.', []));
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSerial));

  WMLyric1.LogPath := ExtractFilePath(Application.ExeName) + 'Log\';
  WMLyric1.LogExt  := 'Lyric.log';
  WMLyric1.LogEnabled := True;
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
