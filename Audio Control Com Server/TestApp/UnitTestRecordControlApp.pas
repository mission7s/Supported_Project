unit UnitTestRecordControlApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, ActiveX, DirectShow9, MMSystem,
  AudioControl_TLB, UnitTestConsts,
  WMTools, Vcl.ComCtrls, Vcl.Samples.Gauges, Winapi.CommCtrl, System.Math, WMUtils,
  Vcl.Buttons;

const
  WM_VUMETER_CALLBACK = WM_USER + 2001;
  WM_VUMETER_CHANGED  = WM_USER + 2002;

type
  TfrmTestRecordControlApp = class(TForm)
    edtFileName: TEdit;
    Label1: TLabel;
    btnRecordCue: TButton;
    btnRecord: TButton;
    btnRecordCueWithDurationTC: TButton;
    Label2: TLabel;
    edtDurationTC: TEdit;
    btnPause: TButton;
    btnStop: TButton;
    btnGetDuration: TButton;
    mmDesc: TMemo;
    btnGetPosition: TButton;
    WMVUMeter1: TWMVUMeter;
    WMVUMeter2: TWMVUMeter;
    WMVUMeter3: TWMVUMeter;
    WMVUMeter4: TWMVUMeter;
    WMVUMeter5: TWMVUMeter;
    WMVUMeter6: TWMVUMeter;
    WMVUMeter7: TWMVUMeter;
    WMVUMeter8: TWMVUMeter;
    Label3: TLabel;
    cbAudioCapture: TComboBox;
    Label4: TLabel;
    cbMeterType: TComboBox;
    Label5: TLabel;
    edtPeriod: TEdit;
    btnApplyPeriod: TButton;
    spbMute: TSpeedButton;
    wtbVolume: TWMTrackBar;
    btnRecordCueWithNoFile: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnRecordCueClick(Sender: TObject);
    procedure btnRecordClick(Sender: TObject);
    procedure btnRecordCueWithDurationTCClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure btnGetDurationClick(Sender: TObject);
    procedure btnGetPositionClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure cbAudioCaptureChange(Sender: TObject);
    procedure cbMeterTypeChange(Sender: TObject);
    procedure btnApplyPeriodClick(Sender: TObject);
    procedure spbMuteClick(Sender: TObject);
    procedure wtbVolumeMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure btnRecordCueWithNoFileClick(Sender: TObject);
  private
    { Private declarations }
    FAudioRecordControl: IAudioRecordControl;
    FAudioCaptureNum: Integer;
    FMeterType: TVUMeterType;
    FChannelsVisible: Integer;
//    FVUMeterCallback: I

    FCallbackLastSample: TVUMeterSample;

	  function PaintSample(Sample: TVUMeterSample): HRESULT;
	  procedure ClearMeter;
  public
    { Public declarations }
    procedure WndProc(var Message: TMessage); override;
  end;

var
  frmTestRecordControlApp: TfrmTestRecordControlApp;
  VUMeterBars: array [0..MAX_CHANNELS - 1] of TWMVUMeter;

implementation

{$R *.dfm}

function SampleToVariant(var R; SampleSize: Integer): Variant;
var
  P: Pointer;
begin
  Result := VarArrayCreate([1, SampleSize], varByte);
  P := VarArrayLock(Result);
  try
    Move(R, P^, SampleSize);
  finally
    VarArrayUnLock(Result);
  end;
end;

Procedure VariantToSample(V: Variant; var R);
var
  P: Pointer;
  I: Integer;
begin
  I := VarArrayHighBound(V, 1);
  P := VarArrayLock(V);
  try
    Move(P^, R, I);
  finally
    VarArrayUnLock(V);
  end;
end;

procedure VUMeterCallbackFunc(Sample: PVUMeterSample);
begin
  frmTestRecordControlApp.FCallbackLastSample := Sample^;
  PostMessage(frmTestRecordControlApp.Handle, WM_VUMETER_CALLBACK, 0, 0);
  exit;

  KillTimer(frmTestRecordControlApp.Handle, 1);
  frmTestRecordControlApp.PaintSample(Sample^);
  //	set clear time to 3 * sample_duration
  if (not IsNan(Sample.Stop)) and (not IsNan(Sample.Start)) then
    SetTimer(frmTestRecordControlApp.Handle, 1, Trunc((Sample.Stop - Sample.Start) * 1000 * 3), nil);
end;

function TfrmTestRecordControlApp.PaintSample(Sample: TVUMeterSample): HRESULT;
var
  I: Integer;
  Scale: Double;
  Pos: Double;
begin
	Scale := Sample.FullScale / 2;
  if Scale = 0 then Scale := 1;


	//	enable only active bars
{
  if (FChannelsVisible <> Sampe.Count) then
  begin
    for I := 0 to MAX_CHANNELS - 1 do
			FVUMeterBars[I].Visible := I < Sample.Count;

		FChannelsVisible := Sample.Count;
  end;
}
          Caption := Format('%f, %f', [Sample.PeakLevel[0], Sample.PeakLevel[1]]);

  for I := 0 to MAX_CHANNELS - 1 do
  begin
    case FMeterType of
      vmPeak: Pos := Sample.PeakLevel[I] / Scale;
      vmRMS: Pos := Sample.RMSLevel[I] / Scale;
      else Pos := 0;
    end;
    VUMeterBars[I].SetValue(Pos);
  end;

  Result := NOERROR;
  exit;

  // TProgressbar
{  for I := 0 to MAX_CHANNELS - 1 do
  begin
	  Pos := Trunc((Scale + Sample.PeakLevel[I]) * 100 / Scale);
    VUMeterBars[I].Position := Pos;
  end;
  Result := NOERROR; }
end;

procedure TfrmTestRecordControlApp.spbMuteClick(Sender: TObject);
begin
  FAudioRecordControl.Mute := spbMute.Down;
end;

procedure TfrmTestRecordControlApp.ClearMeter;
var
  I: Integer;
  Sample: TVUMeterSample;
begin
	ZeroMemory(@Sample, SizeOf(Sample));
	Sample.FullScale   := 1;
	Sample.FullScaleDB := 10;
	Sample.Count := FChannelsVisible;

  for I := 0 to MAX_CHANNELS - 1 do
  begin
    Sample.PeakLevel[I]   := -Sample.FullScale;
    Sample.PeakLevelDB[I] := -Sample.FullScaleDB;

    Sample.RMSLevel[I]    := -Sample.FullScale;
    Sample.RMSLevelDB[I]  := -Sample.FullScaleDB;
  end;

	PaintSample(Sample);
end;

procedure TfrmTestRecordControlApp.WndProc(var Message: TMessage);
var
  HR: HRESULT;
  SampleData: OleVariant;
  Sample: TVUMeterSample;
begin
  try
    case Message.Msg of
      // VU meter
      WM_VUMETER_CALLBACK:
        begin
          KillTimer(Handle, 1);
          Sample := FCallbackLastSample;
          PaintSample(Sample);
          //	set clear time to 3 * sample_duration
          if (not IsNan(Sample.Stop)) and (not IsNan(Sample.Start)) then
            SetTimer(Handle, 1, Trunc((Sample.Stop - Sample.Start) * 1000 * 3), nil);

          Message.Result := 1;
          exit;
        end;
      // VU meter
      WM_VUMETER_CHANGED:
        begin
          KillTimer(Handle, 1);
          SampleData := FAudioRecordControl.VUMeterLastSample;
          if Succeeded(HR) then
          begin
            VariantToSample(SampleData, Sample);
            PaintSample(Sample);
            //	set clear time to 3 * sample_duration
            if (not IsNan(Sample.Stop)) and (not IsNan(Sample.Start)) then
              SetTimer(Handle, 1, Trunc((Sample.Stop - Sample.Start) * 1000 * 3), nil);
          end;
          Message.Result := 1;
          exit;
        end;
      WM_TIMER:
      begin
        ClearMeter;
        KillTimer(Handle, 1);
        Message.Result := 1;
        exit;
      end;
    end;
  finally
    inherited WndProc(Message);
  end;
end;

procedure TfrmTestRecordControlApp.wtbVolumeMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FAudioRecordControl.Volume := wtbVolume.Position;
end;

procedure TfrmTestRecordControlApp.btnApplyPeriodClick(Sender: TObject);
var
  Period: Double;
begin
  if FAudioRecordControl = nil then exit;

  Period := StrToFloatDef(edtPeriod.Text, 0.2);
  FAudioRecordControl.VUMeterPeriod := Period;

  edtPeriod.Text := FloatToStr(FAudioRecordControl.VUMeterPeriod);
end;

procedure TfrmTestRecordControlApp.btnGetDurationClick(Sender: TObject);
var
  HR: HRESULT;
  TC: WideString;
begin
  TC := FAudioRecordControl.DurationTC;
  mmDesc.Lines.Add(Format('Get Duration : %s', [TC]));
end;

procedure TfrmTestRecordControlApp.btnGetPositionClick(Sender: TObject);
var
  HR: HRESULT;
  TC: WideString;
begin
  TC := FAudioRecordControl.CurrentTC;
  mmDesc.Lines.Add(Format('Get Position : %s', [TC]));
end;

procedure TfrmTestRecordControlApp.btnPauseClick(Sender: TObject);
begin
  FAudioRecordControl.Pause;
end;

procedure TfrmTestRecordControlApp.btnRecordClick(Sender: TObject);
begin
  FAudioRecordControl.Rec;
end;

procedure TfrmTestRecordControlApp.btnRecordCueClick(Sender: TObject);
begin
  FAudioRecordControl.RecordCue(WideString(ExtractFilePath(Application.ExeName) + edtFileName.Text));
end;

procedure TfrmTestRecordControlApp.btnRecordCueWithDurationTCClick(Sender: TObject);
begin
  FAudioRecordControl.RecordCueWithDurationTC(WideString(ExtractFilePath(Application.ExeName) + edtFileName.Text), WideString(edtDurationTC.Text));
end;

procedure TfrmTestRecordControlApp.btnRecordCueWithNoFileClick(Sender: TObject);
begin
  FAudioRecordControl.RecordCueWithNoFile;
end;

procedure TfrmTestRecordControlApp.btnStopClick(Sender: TObject);
begin
  FAudioRecordControl.Stop;
end;

procedure TfrmTestRecordControlApp.cbAudioCaptureChange(Sender: TObject);
var
  I: Integer;
begin
  if FAudioRecordControl = nil then exit;

  I := cbAudioCapture.ItemIndex;
  FAudioRecordControl.AudioCaptureNum := Integer(cbAudioCapture.Items.Objects[I]);
end;

procedure TfrmTestRecordControlApp.cbMeterTypeChange(Sender: TObject);
begin
  FMeterType := TVUMeterType(cbMeterType.Items.Objects[cbMeterType.ItemIndex]);
end;

procedure TfrmTestRecordControlApp.FormCreate(Sender: TObject);
var
  HR: HRESULT;
  AudioCaptureNum: TSysDevEnum;
  I: Integer;
  CallbackFunc: OleVariant;
begin
  FChannelsVisible := 8;

  VUMeterBars[0] := WMVUMeter1;
  VUMeterBars[1] := WMVUMeter2;
  VUMeterBars[2] := WMVUMeter3;
  VUMeterBars[3] := WMVUMeter4;
  VUMeterBars[4] := WMVUMeter5;
  VUMeterBars[5] := WMVUMeter6;
  VUMeterBars[6] := WMVUMeter7;
  VUMeterBars[7] := WMVUMeter8;

  AudioCaptureNum := TSysDevEnum.Create(CLSID_AudioInputDeviceCategory);
  try
    for I := 0 to AudioCaptureNum.CountFilters - 1 do
      cbAudioCapture.Items.AddObject(AudioCaptureNum.Filters[I].FriendlyName, TObject(I));
  finally
    FreeAndNil(AudioCaptureNum);
  end;
  cbAudioCapture.ItemIndex := 0;
  FAudioCaptureNum := 0;

  cbMeterType.Items.AddObject('Peak', TObject(vmPeak));
  cbMeterType.Items.AddObject('RMS', TObject(vmRMS));
  cbMeterType.ItemIndex := 0;
  FMeterType := vmPeak;

  HR := CoCreateInstance(CLASS_AudioRecordControl, nil, CLSCTX_INPROC, IID_IAudioRecordControl, FAudioRecordControl);
  if Failed(HR) then exit;

  if cbAudioCapture.Items.Count > 0 then
  begin
    FAudioRecordControl.AudioCaptureNum := FAudioCaptureNum;
    FAudioRecordControl.SetRecordProperty(2, 48000, 16);
  end;

  TVarData(CallbackFunc).VType := varByRef;
  TVarData(CallbackFunc).VPointer := @VUMeterCallbackFunc;
  FAudioRecordControl.SetVUMeterCallback(CallbackFunc);

//  FAudioRecordControl.SetVUMeterWinMsg(Handle, WM_VUMETER_CHANGED);

  spbMute.Down       := FAudioRecordControl.Mute;
  wtbVolume.Position := FAudioRecordControl.Volume;
end;

procedure TfrmTestRecordControlApp.FormShow(Sender: TObject);
var
  I: Integer;
begin
//  for I := Low(VUMeterBars) to High(VUMeterBars) do
//  begin
//    SendMessage(VUMeterBars[I - Low(VUMeterBars)].Handle, PBM_SETSTATE, WPARAM(2), 0);
//		SendMessage(VUMeterBars[I - Low(VUMeterBars)].Handle, PBM_SETRANGE, 0, LParam(MAKELPARAM (0, 100)));
//		SendMessage(VUMeterBars[I - Low(VUMeterBars)].Handle, PBM_SETBARCOLOR, 0, RGB(0, $d0, 0));
//		SendMessage(VUMeterBars[I - Low(VUMeterBars)].Handle, PBM_SETBKCOLOR, 0, RGB(0, $30, 0));
//  end;
end;

end.
