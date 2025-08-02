unit UnitTestPlayControlApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, ActiveX, DirectShow9, MMSystem,
  AudioControl_TLB, UnitTestConsts,
  WMTools, Vcl.ComCtrls, Vcl.Samples.Gauges, Winapi.CommCtrl, System.Types, System.Math, WMUtils,
  Vcl.Buttons;

const
  WM_VUMETER_CALLBACK = WM_USER + 2001;
  WM_VUMETER_CHANGED  = WM_USER + 2002;

type
  TfrmTestPlayControlApp = class(TForm)
    edtFileName: TEdit;
    Label1: TLabel;
    btnPlayCue: TButton;
    btnPlay: TButton;
    btnPlayCueWithStartTC: TButton;
    Label2: TLabel;
    edtStartTC: TEdit;
    btnPause: TButton;
    btnStop: TButton;
    btnGetDuration: TButton;
    btnSetPosition: TButton;
    edtSetPosition: TEdit;
    mmDesc: TMemo;
    btnGetPosition: TButton;
    btnPlayCueWithMuteTC: TButton;
    WMVUMeter1: TWMVUMeter;
    WMVUMeter2: TWMVUMeter;
    WMVUMeter3: TWMVUMeter;
    WMVUMeter4: TWMVUMeter;
    WMVUMeter5: TWMVUMeter;
    WMVUMeter6: TWMVUMeter;
    WMVUMeter7: TWMVUMeter;
    WMVUMeter8: TWMVUMeter;
    Label3: TLabel;
    cbAudioRenderer: TComboBox;
    Label4: TLabel;
    cbMeterType: TComboBox;
    Label5: TLabel;
    edtPeriod: TEdit;
    btnApplyPeriod: TButton;
    ProgressBar1: TProgressBar;
    ProgressBar2: TProgressBar;
    ProgressBar3: TProgressBar;
    ProgressBar4: TProgressBar;
    ProgressBar5: TProgressBar;
    ProgressBar6: TProgressBar;
    ProgressBar7: TProgressBar;
    ProgressBar8: TProgressBar;
    wtbVolume: TWMTrackBar;
    spbMute: TSpeedButton;
    procedure FormCreate(Sender: TObject);
    procedure btnPlayCueClick(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure btnPlayCueWithStartTCClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure btnGetDurationClick(Sender: TObject);
    procedure btnPlayCueWithMuteTCClick(Sender: TObject);
    procedure btnGetPositionClick(Sender: TObject);
    procedure btnSetPositionClick(Sender: TObject);
    procedure cbAudioRendererChange(Sender: TObject);
    procedure btnApplyPeriodClick(Sender: TObject);
    procedure cbMeterTypeClick(Sender: TObject);
    procedure spbMuteClick(Sender: TObject);
    procedure wtbVolumeMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  private
    { Private declarations }
    FAudioPlayControl: IAudioPlayControl;
    FAudioRenderNum: Integer;
    FMeterType: TVUMeterType;
    FChannelsVisible: Integer;

    FCallbackLastSample: TVUMeterSample;

//    procedure VUMeterCallbackFunc(Sample: TVUMeterSample);
	  function PaintSample(Sample: TVUMeterSample): HRESULT;
	  procedure ClearMeter;
  public
    { Public declarations }
    procedure WndProc(var Message: TMessage); override;
  end;

var
  frmTestPlayControlApp: TfrmTestPlayControlApp;
  VUMeterBars: array [0..MAX_CHANNELS - 1] of TWMVUMeter;
  VUMeterProgressBars: array [0..MAX_CHANNELS - 1] of TProgressBar;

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
  frmTestPlayControlApp.FCallbackLastSample := Sample^;
  PostMessage(frmTestPlayControlApp.Handle, WM_VUMETER_CALLBACK, 0, 0);
  exit;

//  KillTimer(frmTestPlayControlApp.Handle, 1);
//  frmTestPlayControlApp.PaintSample(Sample);
//  //	set clear time to 3 * sample_duration
//  if (not IsNan(Sample.Stop)) and (not IsNan(Sample.Start)) then
//    SetTimer(frmTestPlayControlApp.Handle, 1, Trunc((Sample.Stop - Sample.Start) * 1000 * 3), nil);
end;

function TfrmTestPlayControlApp.PaintSample(Sample: TVUMeterSample): HRESULT;
var
  I: Integer;
  Scale: Double;
  Pos: Double;
begin
{	Scale := Sample.FullScaleDB / 2;
  for I := 0 to MAX_CHANNELS - 1 do
  begin
    case FMeterType of
      vmPeak: Pos := Trunc((Scale + Sample.PeakLevelDB[I]) * 100 / Scale);
      vmRMS: Pos := Trunc((Scale + Sample.RMSLevelDB[I]) * 100 / Scale);
      else Pos := 0;
    end;
    VUMeterProgressBars[I].Position := Trunc(Pos);
//		SendMessage(VUMeterProgressBars[I].Handle, PBM_SETPOS, Trunc(Pos), 0);

    //if (pSample->IsClipped[c])
    //{
    //	m_ClipBars[c]->MaxValue = 3. / GetLength();
    //	m_ClipBars[c]->Position = 0;
    //}
    //else if (m_ClipBars[c]->Position < m_ClipBars[c]->MaxValue)
    //{
    //	m_ClipBars[c]->Position ++;
    //}
{  end;

exit;}
	Scale := Sample.FullScale / 2;

	//	enable only active bars
{
  if (FChannelsVisible <> Sampe.Count) then
  begin
    for I := 0 to MAX_CHANNELS - 1 do
			FVUMeterBars[I].Visible := I < Sample.Count;

		FChannelsVisible := Sample.Count;
  end;
}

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

procedure TfrmTestPlayControlApp.spbMuteClick(Sender: TObject);
begin
  FAudioPlayControl.Mute := spbMute.Down;
end;

procedure TfrmTestPlayControlApp.ClearMeter;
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

procedure TfrmTestPlayControlApp.WndProc(var Message: TMessage);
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
          SampleData := FAudioPlayControl.VUMeterLastSample;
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

procedure TfrmTestPlayControlApp.wtbVolumeMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FAudioPlayControl.Volume := wtbVolume.Position;
end;

procedure TfrmTestPlayControlApp.btnApplyPeriodClick(Sender: TObject);
var
  Period: Double;
begin
  if FAudioPlayControl = nil then exit;

  Period := StrToFloatDef(edtPeriod.Text, 0.2);
  FAudioPlayControl.VUMeterPeriod := Period;

  edtPeriod.Text := FloatToStr(FAudioPlayControl.VUMeterPeriod);
end;

procedure TfrmTestPlayControlApp.btnGetDurationClick(Sender: TObject);
var
  HR: HRESULT;
  TC: WideString;
begin
  TC := FAudioPlayControl.DurationTC;
  mmDesc.Lines.Add(Format('Get Duration : %s', [TC]));
end;

procedure TfrmTestPlayControlApp.btnGetPositionClick(Sender: TObject);
var
  HR: HRESULT;
  TC: WideString;
begin
  TC := FAudioPlayControl.CurrentTC;
  mmDesc.Lines.Add(Format('Get Position : %s', [TC]));
end;

procedure TfrmTestPlayControlApp.btnPauseClick(Sender: TObject);
begin
  FAudioPlayControl.Pause;
end;

procedure TfrmTestPlayControlApp.btnPlayClick(Sender: TObject);
begin
  FAudioPlayControl.Play;
end;

procedure TfrmTestPlayControlApp.btnPlayCueClick(Sender: TObject);
begin
  FAudioPlayControl.PlayCue(WideString(ExtractFilePath(Application.ExeName) + edtFileName.Text));
end;

procedure TfrmTestPlayControlApp.btnPlayCueWithMuteTCClick(Sender: TObject);
begin
  FAudioPlayControl.PlayCueWithMuteTC(WideString(ExtractFilePath(Application.ExeName) + edtFileName.Text), -60);
end;

procedure TfrmTestPlayControlApp.btnPlayCueWithStartTCClick(Sender: TObject);
begin
  FAudioPlayControl.PlayCueWithStartTC(WideString(ExtractFilePath(Application.ExeName) + edtFileName.Text), PChar(edtStartTC.Text));
end;

procedure TfrmTestPlayControlApp.btnSetPositionClick(Sender: TObject);
var
  TC: WideString;
begin
  TC := WideString(edtSetPosition.Text);
  FAudioPlayControl.CurrentTC := TC;
end;

procedure TfrmTestPlayControlApp.btnStopClick(Sender: TObject);
begin
  FAudioPlayControl.Stop;
end;

procedure TfrmTestPlayControlApp.cbAudioRendererChange(Sender: TObject);
var
  I: Integer;
begin
  if FAudioPlayControl = nil then exit;

  I := cbAudioRenderer.ItemIndex;
  FAudioPlayControl.AudioRenderNum := Integer(cbAudioRenderer.Items.Objects[I]);
end;

procedure TfrmTestPlayControlApp.cbMeterTypeClick(Sender: TObject);
begin
  FMeterType := TVUMeterType(cbMeterType.Items.Objects[cbMeterType.ItemIndex]);
end;

procedure TfrmTestPlayControlApp.FormCreate(Sender: TObject);
var
  HR: HRESULT;
  AudioRenderEnum: TSysDevEnum;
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

  VUMeterProgressBars[0] := ProgressBar1;
  VUMeterProgressBars[1] := ProgressBar2;
  VUMeterProgressBars[2] := ProgressBar3;
  VUMeterProgressBars[3] := ProgressBar4;
  VUMeterProgressBars[4] := ProgressBar5;
  VUMeterProgressBars[5] := ProgressBar6;
  VUMeterProgressBars[6] := ProgressBar7;
  VUMeterProgressBars[7] := ProgressBar8;

  AudioRenderEnum := TSysDevEnum.Create(CLSID_AudioRendererCategory);
  try
    for I := 0 to AudioRenderEnum.CountFilters - 1 do
      cbAudioRenderer.Items.AddObject(AudioRenderEnum.Filters[I].FriendlyName, TObject(I));
  finally
    FreeAndNil(AudioRenderEnum);
  end;
  cbAudioRenderer.ItemIndex := 0;
  FAudioRenderNum := 0;

  cbMeterType.Items.AddObject('Peak', TObject(vmPeak));
  cbMeterType.Items.AddObject('RMS', TObject(vmRMS));
  cbMeterType.ItemIndex := 0;
  FMeterType := vmPeak;

  HR := CoCreateInstance(CLASS_AudioPlayControl, nil, CLSCTX_INPROC, IID_IAudioPlayControl, FAudioPlayControl);
  if Failed(HR) then exit;

  if cbAudioRenderer.Items.Count > 0 then
  begin
    FAudioPlayControl.AudioRenderNum := FAudioRenderNum;
    if Failed(HR) then exit;
  end;

  TVarData(CallbackFunc).VType := varByRef;
  TVarData(CallbackFunc).VPointer := @VUMeterCallbackFunc;
  FAudioPlayControl.SetVUMeterCallback(CallbackFunc);

//  FAudioPlayControl.SetVUMeterWinMsg(Handle, WM_VUMETER_CHANGED);

  spbMute.Down       := FAudioPlayControl.Mute;
  wtbVolume.Position := FAudioPlayControl.Volume;
end;

end.
