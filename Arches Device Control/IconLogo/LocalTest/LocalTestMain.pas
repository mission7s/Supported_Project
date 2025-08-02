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
    btnQueryCurrentItem: TButton;
    btnItemInfo: TButton;
    btnChangeItemPlaybackParameters: TButton;
    btnKeyerControl: TButton;
    btnKeyerStatus: TButton;
    brnLevelConfiguration: TButton;
    WMIconLogo1: TWMIconLogo;
    btnPlayItem: TButton;
    edItemNumber: TEdit;
    Label8: TLabel;
    btnChangeKeyerMode: TButton;
    Label5: TLabel;
    edNextItemNumber: TEdit;
    Button1: TButton;
    btnChangeTransitionAttributes: TButton;
    btnChangeVisualKeyerAttributes: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnDisconnectClick(Sender: TObject);
    procedure btnTakeClick(Sender: TObject);
    procedure btnQueryCurrentItemClick(Sender: TObject);
    procedure btnItemInfoClick(Sender: TObject);
    procedure btnChangeItemPlaybackParametersClick(Sender: TObject);
    procedure btnKeyerStatusClick(Sender: TObject);
    procedure brnLevelConfigurationClick(Sender: TObject);
    procedure btnPlayItemClick(Sender: TObject);
    procedure btnKeyerControlClick(Sender: TObject);
    procedure btnChangeKeyerModeClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure btnChangeTransitionAttributesClick(Sender: TObject);
    procedure btnChangeVisualKeyerAttributesClick(Sender: TObject);
  private
    { Private declarations }

    function PopulateControlType: HRESULT;
    function PopulateComportNum: HRESULT;

    procedure DisplayPlaybackStatus(APlaybackStatus: TPlaybackStatus);
    procedure DisplayKeyerMode(AKeyerMode: TKeyerMode);
    procedure DisplayAniTimelineStatus(AniTimelineStatus: TAniTimelineStatus);
    procedure DisplayKeyerStatus(AKeyerStatus: TKeyerStatus);
    procedure DisplayItemInfo(AItemInfo: TItemInfo);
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
var
  R: Integer;
  AniTimelineStatus: TAniTimelineStatus;
  MotionFlags: TMotionFlags;
begin
  ZeroMemory(@MotionFlags, SizeOf(TMotionFlags));
  MotionFlags.MotionLogo := mlMotionLogo;
  MotionFlags.MotionSequenceCommand := msRunCueNextImage;
  MotionFlags.ItemTimeAndTempSettings := itHasSettings;
  MotionFlags.FadeOffAfterRun := True;

  ZeroMemory(@AniTimelineStatus, SizeOf(TAniTimelineStatus));

  R := WMIconLogo1.ChangeAnimationTimelineParameters($20, StrToInt(edItemNumber.Text),
          0, 0, StrToInt(edNextItemNumber.Text), MotionFlags, AniTimelineStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('ChangeAnimationTimelineParameters success.', []));
    DisplayAniTimelineStatus(AniTimelineStatus);
  end
  else mmLog.Lines.Add(Format('[Error] ChangeAnimationTimelineParameters Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnConnectClick(Sender: TObject);
begin
  WMIconLogo1.ControlType := TControlType(cbControlType.Items.Objects[cbControlType.ItemIndex]);
  case WMIconLogo1.ControlType of
    ctSerial:
      begin
        WMIconLogo1.ComPort := Integer(cbComportNum.Items.Objects[cbComportNum.ItemIndex]);
        WMIconLogo1.ComPortBaudRate := br38400;
        WMIconLogo1.ComPortDataBits := db8BITS;
        WMIconLogo1.ComPortStopBits := sb1Bits;
        WMIconLogo1.ComPortParity := ptNone;
      end;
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

procedure TForm1.btnQueryCurrentItemClick(Sender: TObject);
var
  R: Integer;
  PlaybackStatus: TPlaybackStatus;
  KeyerMode: TKeyerMode;
  AniStatus: TAniTimelineStatus;
  KeyerStatus: TKeyerStatus;
begin
  R := WMIconLogo1.QueryCurrentItem($20, PlaybackStatus, KeyerMode, AniStatus, KeyerStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('QueryCurrentItem success.', []));
    DisplayPlaybackStatus(PlaybackStatus);
    DisplayKeyerMode(KeyerMode);
    DisplayAniTimelineStatus(AniStatus);
    DisplayKeyerStatus(KeyerStatus);
  end
  else mmLog.Lines.Add(Format('[Error] QueryCurrentItem Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnDisconnectClick(Sender: TObject);
begin
  if WMIconLogo1.Disconnect then
    mmLog.Lines.Add(Format('Disconnect success.', []))
  else mmLog.Lines.Add(Format('[Error] Disconnect Fail.', []));
end;

procedure TForm1.btnItemInfoClick(Sender: TObject);
var
  R: Integer;
  ItemInfo: TItemInfo;
begin
//  R := WMIconLogo1.ItemInfoRequest($20, StrToInt(edItemNumber.Text), 50, ItemInfo);
  R := WMIconLogo1.ItemInfoRequest($20, StrToInt(edItemNumber.Text), ItemInfo);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('ItemInfoRequest success.', []));
    DisplayItemInfo(ItemInfo);
  end
  else mmLog.Lines.Add(Format('[Error] ItemInfoRequest Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnPlayItemClick(Sender: TObject);
var
  R: Integer;
  Command: TKeyerCommand;
  Flag: TPlayItemFlags;
  PlaybackStatus: TPlaybackStatus;
  KeyerMode: TKeyerMode;
  AniStatus: TAniTimelineStatus;
  KeyerStatus: TKeyerStatus;
begin
  ZeroMemory(@Command, SizeOf(TKeyerCommand));
//  Command.FadeOn := True;

  ZeroMemory(@Flag, SizeOf(TPlayItemFlags));
  Flag.ReloadImage := True;
  Flag.RunImmediately := True;
//  Flag.KeyerCmdAbove := True;
//  Flag.StoredMotion := True;

//  R := WMIconLogo1.PlayItem(ciPlaybackCard, ciPlaybackCard, 1, Command, );
  R := WMIconLogo1.PlayItem($20, $20, StrToInt(edItemNumber.Text), Command, Flag, PlaybackStatus, KeyerMode, AniStatus, KeyerStatus);
//  R := WMIconLogo1.PlayItem($20, $20, StrToInt(edItemNumber.Text), Command, Flag, PlaybackStatus, KeyerMode, AniStatus, KeyerStatus);
//  R := WMIconLogo1.PlayItem($20, $20, StrToInt(edNextItemNumber.Text), Command, Flag, PlaybackStatus, KeyerMode, AniStatus, KeyerStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('PlayItem success.', []));
    DisplayPlaybackStatus(PlaybackStatus);
    DisplayKeyerMode(KeyerMode);
    DisplayAniTimelineStatus(AniStatus);
    DisplayKeyerStatus(KeyerStatus);
  end
  else mmLog.Lines.Add(Format('[Error] PlayItem Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnChangeItemPlaybackParametersClick(Sender: TObject);
var
  R: Integer;
  Flags: TChangeItemFlags;
  PlaybackStatus: TPlaybackStatus;
begin
  ZeroMemory(@Flags, SizeOf(TChangeItemFlags));
  Flags.PosMode := cpAbsolutePos;
  Flags.SaveMode := csSavePosition;

  R := WMIconLogo1.ChangeItemPlaybackParameters($20, StrToInt(edItemNumber.Text), 0, 406, Flags, PlaybackStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('ChangeItemPlaybackParameters success.', []));
    DisplayPlaybackStatus(PlaybackStatus);
  end
  else mmLog.Lines.Add(Format('[Error] ChangeItemPlaybackParameters Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnChangeKeyerModeClick(Sender: TObject);
var
  R: Integer;
  KeyerMode: TKeyerMode;
begin
  R := WMIconLogo1.ChangeKeyerMode($20, kcSave, koPgmPvw, KeyerMode);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('ChangeKeyerMode success.', []));
    DisplayKeyerMode(KeyerMode);
  end
  else mmLog.Lines.Add(Format('[Error] ChangeKeyerMode Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnChangeTransitionAttributesClick(Sender: TObject);
var
  R: Integer;
  KeyerStatus: TKeyerStatus;
begin
  R := WMIconLogo1.ChangeTransitionAttributes($20, StrToInt(edItemNumber.Text), 14, 14, 0, kcSave, KeyerStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('ChangeTransitionAttributes success.', []));
    DisplayKeyerStatus(KeyerStatus);
  end
  else mmLog.Lines.Add(Format('[Error] ChangeTransitionAttributes Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnChangeVisualKeyerAttributesClick(Sender: TObject);
var
  R: Integer;
  KeyerAttributes: TChangeVisualKeyerAttributes;
  KeyerStatus: TKeyerStatus;
begin
  ZeroMemory(@KeyerAttributes, SizeOf(TChangeVisualKeyerAttributes));
  KeyerAttributes.AdditiveKey := False;
  KeyerAttributes.SelfKey := True;
  KeyerAttributes.ChangeMode := kcSave;

  R := WMIconLogo1.ChangeVisualKeyerAttributes($20, StrToInt(edItemNumber.Text), 20, 31, 255, KeyerAttributes, KeyerStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('ChangeVisualKeyerAttributes success.', []));
    DisplayKeyerStatus(KeyerStatus);
  end
  else mmLog.Lines.Add(Format('[Error] ChangeVisualKeyerAttributes Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnKeyerControlClick(Sender: TObject);
var
  R: Integer;
  KeyerStatus: TKeyerStatus;
  Command: TKeyerCommand;
begin
  ZeroMemory(@Command, SizeOf(TKeyerCommand));
  Command.CutOn := True;

  R := WMIconLogo1.KeyerControl($20, Command, KeyerStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('KeyerControl success.', []));
    DisplayKeyerStatus(KeyerStatus);
  end
  else mmLog.Lines.Add(Format('[Error] KeyerControl Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnKeyerStatusClick(Sender: TObject);
var
  R: Integer;
  KeyerStatus: TKeyerStatus;
  KeyerMode: TKeyerMode;
begin
  R := WMIconLogo1.QueryKeyerStatus($20, StrToInt(edItemNumber.Text), KeyerStatus, KeyerMode);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('QueryKeyerStatus success.', []));
    DisplayKeyerStatus(KeyerStatus);
    DisplayKeyerMode(KeyerMode);
  end
  else mmLog.Lines.Add(Format('[Error] QueryKeyerStatus Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.btnTakeClick(Sender: TObject);
begin
//
end;

procedure TForm1.Button1Click(Sender: TObject);
var
  R: Integer;
  KeyerStatus: TKeyerStatus;
  Command: TKeyerCommand;
begin
  ZeroMemory(@Command, SizeOf(TKeyerCommand));
  Command.ToggleCut := True;

  R := WMIconLogo1.KeyerControl($20, Command, KeyerStatus);
  R := WMIconLogo1.KeyerControl($20, Command, KeyerStatus);
  if R = D_OK then
  begin
    mmLog.Lines.Add(Format('KeyerControl success.', []));
    DisplayKeyerStatus(KeyerStatus);
  end
  else mmLog.Lines.Add(Format('[Error] KeyerControl Fail. ErrorCode = %x', [R]));
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  PopulateControlType;
  PopulateComportNum;

  cbControlType.ItemIndex := cbControlType.Items.IndexOfObject(TObject(ctSerial));
  cbComportNum.ItemIndex := cbComportNum.Items.IndexOfObject(TObject(35));

  WMIconLogo1.LogPath := ExtractFilePath(Application.ExeName) + 'Log\';
  WMIconLogo1.LogExt  := 'IconLogo.log';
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

procedure TForm1.DisplayPlaybackStatus(APlaybackStatus: TPlaybackStatus);
begin
  mmLog.Lines.Add('--- Playback Status ---');
  with APlaybackStatus do
  begin
    mmLog.Lines.Add(Format('CardID = %d', [CardID]));
    mmLog.Lines.Add(Format('ItemNumber = %d', [ItemNumber]));

    with vtLogoStatus do
    begin
      mmLog.Lines.Add(Format('LogoNumber = %d', [LogoNumber]));
      mmLog.Lines.Add(Format('NumFrames = %d', [NumFrames]));
      mmLog.Lines.Add(Format('HPos = %d', [HPos]));
      mmLog.Lines.Add(Format('VPos = %d', [VPos]));
      mmLog.Lines.Add(Format('Size = %d', [Size]));
      mmLog.Lines.Add(Format('HPixels = %d', [HPixels]));
      mmLog.Lines.Add(Format('VLines = %d', [VLines]));
    end;
  end;
end;

procedure TForm1.DisplayKeyerMode(AKeyerMode: TKeyerMode);
begin
  mmLog.Lines.Add('--- Keyer Mode ---');
  with AKeyerMode do
  begin
    mmLog.Lines.Add(Format('CardID = %d', [CardID]));
    mmLog.Lines.Add(Format('ExternalMode = %s', [BoolToStr(ExternalMode, True)]));
  end;
end;

procedure TForm1.DisplayAniTimelineStatus(AniTimelineStatus: TAniTimelineStatus);
begin
  mmLog.Lines.Add('--- Animation Timeline Status ---');
  with AniTimelineStatus do
  begin
    mmLog.Lines.Add(Format('PlaybackID = %d', [PlaybackID]));
    mmLog.Lines.Add(Format('ItemNumber = %d', [ItemNumber]));
    mmLog.Lines.Add(Format('Delay = %d', [Delay]));
    mmLog.Lines.Add(Format('Pause = %d', [Pause]));
    mmLog.Lines.Add(Format('NextImage = %d', [NextImage]));
  end;
end;

procedure TForm1.DisplayKeyerStatus(AKeyerStatus: TKeyerStatus);
begin
  mmLog.Lines.Add('--- Keyer Status ---');
  with AKeyerStatus do
  begin
    mmLog.Lines.Add(Format('KeyerID = %d', [KeyerID]));
    mmLog.Lines.Add(Format('ItemNumber = %d', [ItemNumber]));
    mmLog.Lines.Add(Format('Offset = %d', [Offset]));
    mmLog.Lines.Add(Format('Gain = %d', [Gain]));
    mmLog.Lines.Add(Format('Transparency = %d', [Transparency]));
    mmLog.Lines.Add(Format('InRate = %d', [InRate]));
    mmLog.Lines.Add(Format('OutRate = %d', [OutRate]));
    mmLog.Lines.Add(Format('RampAmp = %d', [RampAmp]));
  end;
end;

procedure TForm1.DisplayItemInfo(AItemInfo: TItemInfo);
begin
  mmLog.Lines.Add('--- Item Info ---');
  with AItemInfo do
  begin
    mmLog.Lines.Add(Format('CardID = %d', [CardID]));
    mmLog.Lines.Add(Format('ItemNumber = %d', [ItemNumber]));

    with vtLogoItemInfo do
    begin
      mmLog.Lines.Add(Format('LogoNumber = %d', [LogoNumber]));
      mmLog.Lines.Add(Format('NumFrames = %d', [NumFrames]));
      mmLog.Lines.Add(Format('HPos = %d', [HPos]));
      mmLog.Lines.Add(Format('VPos = %d', [VPos]));
      mmLog.Lines.Add(Format('Size = %d', [Size]));
      mmLog.Lines.Add(Format('HPixels = %d', [HPixels]));
      mmLog.Lines.Add(Format('VLines = %d', [VLines]));
    end;
  end;
end;

end.
