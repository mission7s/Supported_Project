unit TestADCLyricMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Registry, TestADCLyricConsts;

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
    btnRead: TButton;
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
    Label11: TLabel;
    cmeData2: TEdit;
    Label12: TLabel;
    cmeData3: TEdit;
    btnEraseCLIAcute: TButton;
    btnClearFrameBuffer: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnReadClick(Sender: TObject);
    procedure btnExecuteMacrosClick(Sender: TObject);
    procedure btnReadMessageClick(Sender: TObject);
    procedure btnAddDeviceClick(Sender: TObject);
    procedure btnDeleteDeviceClick(Sender: TObject);
    procedure btnGetDeviceIDClick(Sender: TObject);
    procedure btnDeviceCountClick(Sender: TObject);
    procedure cbSelectDeviceIDClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnEraseCLIAcuteClick(Sender: TObject);
    procedure btnClearFrameBufferClick(Sender: TObject);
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

  if LyricAddDevice(D, DeviceID) = D_OK then
    cbSelectDeviceID.Items.AddObject(cmeDeviceName.Text, TObject(DeviceID));
end;

procedure TForm1.btnClearFrameBufferClick(Sender: TObject);
begin
  if LyricClearFrameBuffer(FSelectDeviceID, StrToInt(cmeFrameBuffer.Text)) = D_OK then
    mmLog.Lines.Add(Format('Device %d LyricClearFrameBuffer success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d LyricClearFrameBuffer Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  if LyricConnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Connect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Connect Fail.', [FSelectDeviceID]));

  LyricLogPath(FSelectDeviceID, PChar(ExtractFilePath(Application.ExeName) + '\Log\'));
  LyricLogExt(FSelectDeviceID, PChar('Lyric_DLL.log'));
  LyricLogEnabled(FSelectDeviceID, True);
end;

procedure TForm1.btnDeleteDeviceClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if cbSelectDeviceID.ItemIndex < 0 then exit;

  DeviceID := Integer(cbSelectDeviceID.Items.Objects[cbSelectDeviceID.ItemIndex]);
  LyricDeleteDevice(DeviceID);
end;

procedure TForm1.btnDeviceCountClick(Sender: TObject);
var
  DeviceCount: Integer;
begin
  if LyricGetDeviceCount(DeviceCount) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device count success.', []));
    mmLog.Lines.Add(Format('Device count %d.', [DeviceCount]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device count fail.', []));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if LyricDisconnect(FSelectDeviceID) = D_OK then
    mmLog.Lines.Add(Format('Device %d Disconnect success.', [FSelectDeviceID]))
  else mmLog.Lines.Add(Format('[Error] Device %d Disconnect Fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnEraseCLIAcuteClick(Sender: TObject);
begin
  if LyricErasesCLIAcute(FSelectDeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d LyricErasesCLIAcute success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d LyricErasesCLIAcute fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnExecuteMacrosClick(Sender: TObject);
var
  Bufs: TDataBufs;
begin
  SetLength(Bufs, 1);
  Bufs[0] := PChar(cmeMacroName.Text);

  if LyricExecuteMacros(FSelectDeviceID, @Bufs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d ExecuteMacros success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d ExecuteMacros fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnGetDeviceIDClick(Sender: TObject);
var
  DeviceID: Integer;
begin
  if Trim(cmeDeviceName.Text) = '' then exit;

  if LyricGetDeviceIDByName(PChar(cmeDeviceName.Text), DeviceID) = D_OK then
  begin
    mmLog.Lines.Add(Format('Get Device ID by Name %s success.', [cmeDeviceName.Text]));
    mmLog.Lines.Add(Format('Device id %d.', [DeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Get Device ID by Name %s fail.', [cmeDeviceName.Text]));
end;

procedure TForm1.btnReadClick(Sender: TObject);
var
  Bufs: TDataBufs;
begin
  SetLength(Bufs, 3);
  Bufs[0] := PChar(cmeData1.Text);
  Bufs[1] := PChar(cmeData2.Text);
  Bufs[2] := PChar(cmeData3.Text);

  if LyricRead(FSelectDeviceID, StrToInt(cmeFrameBuffer.Text), StrToInt(cmeMessageNo.Text), 0, @Bufs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d Read success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d Read fail.', [FSelectDeviceID]));
end;

procedure TForm1.btnReadMessageClick(Sender: TObject);
var
  Bufs: TDataBufs;
begin
  SetLength(Bufs, 3);
  Bufs[0] := PChar(cmeData1.Text);
  Bufs[1] := PChar(cmeData2.Text);
  Bufs[2] := PChar(cmeData3.Text);

  if LyricReadMessage(FSelectDeviceID, StrToInt(cmeFrameBuffer.Text), StrToInt(cmeMessageNo.Text), 0, @Bufs) = D_OK then
  begin
    mmLog.Lines.Add(Format('Device %d ReadMessage success.', [FSelectDeviceID]));
  end
  else mmLog.Lines.Add(Format('[Error] Device %d ReadMessage fail.', [FSelectDeviceID]));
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
