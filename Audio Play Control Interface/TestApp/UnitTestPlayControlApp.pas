unit UnitTestPlayControlApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, ActiveX, DirectShow9, MMSystem, UnitTestConsts,
  WMTools, Vcl.ComCtrls, Vcl.Samples.Gauges, Winapi.CommCtrl, System.Math, WMUtils;

const
  WM_VUMETER_CHANGED = WM_USER + 2001;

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
    procedure FormShow(Sender: TObject);
    procedure cbAudioRendererChange(Sender: TObject);
    procedure btnApplyPeriodClick(Sender: TObject);
    procedure cbMeterTypeClick(Sender: TObject);
  private
    { Private declarations }
    FAudioPlayControl: IAudioPlayControl;
    FAudioRenderNum: Integer;
    FMeterType: TVUMeterType;
    FChannelsVisible: Integer;
//    FVUMeterCallback: I

	  function PaintSample(Sample: TVUMeterSample): HRESULT;
	  procedure ClearMeter;
  public
    { Public declarations }
    procedure WndProc(var Message: TMessage); override;
  end;

var
  frmTestPlayControlApp: TfrmTestPlayControlApp;
  VUMeterBars: array [0..MAX_CHANNELS - 1] of TWMVUMeter;

implementation

{$R *.dfm}

procedure VUMeterCallbackFunc(Sample: TVUMeterSample);
begin
//  PostMessage(Handle, WM_VUMETER_CHANGED, WParam(@Sample), 0);
//  PaintSample(Sample);

  KillTimer(frmTestPlayControlApp.Handle, 1);
  frmTestPlayControlApp.PaintSample(Sample);
  //	set clear time to 3 * sample_duration
  if (not IsNan(Sample.Stop)) and (not IsNan(Sample.Start)) then
    SetTimer(frmTestPlayControlApp.Handle, 1, Trunc((Sample.Stop - Sample.Start) * 1000 * 3), nil);
end;

function TfrmTestPlayControlApp.PaintSample(Sample: TVUMeterSample): HRESULT;
var
  I: Integer;
  Scale: Double;
  Pos: Double;
begin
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
  Sample: TVUMeterSample;
begin
  try
    case Message.Msg of
      // VU meter
      WM_VUMETER_CHANGED:
        begin
          KillTimer(Handle, 1);
          HR := FAudioPlayControl.GetVUMeterLastSample(Sample);
          if Succeeded(HR) then
          begin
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

procedure TfrmTestPlayControlApp.btnApplyPeriodClick(Sender: TObject);
var
  Period: Double;
begin
  if FAudioPlayControl = nil then exit;

  Period := StrToFloatDef(edtPeriod.Text, 0.2);
  FAudioPlayControl.SetVUMeterPeriod(Period);
  edtPeriod.Text := FloatToStr(Period);
end;

procedure TfrmTestPlayControlApp.btnGetDurationClick(Sender: TObject);
var
  HR: HRESULT;
  TC: PChar;
begin
  HR := FAudioPlayControl.GetDuration(TC);
  if Failed(HR) then exit;

  mmDesc.Lines.Add(Format('Get Duration : %s', [TC]));
end;

procedure TfrmTestPlayControlApp.btnGetPositionClick(Sender: TObject);
var
  HR: HRESULT;
  TC: PChar;
begin
  HR := FAudioPlayControl.GetPosition(TC);
  if Failed(HR) then exit;

  mmDesc.Lines.Add(Format('Get Position : %s', [TC]));
end;

procedure TfrmTestPlayControlApp.btnPauseClick(Sender: TObject);
var
  HR: HRESULT;
begin
  HR := FAudioPlayControl.Pause;
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.btnPlayClick(Sender: TObject);
var
  HR: HRESULT;
begin
  HR := FAudioPlayControl.Play;
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.btnPlayCueClick(Sender: TObject);
var
  HR: HRESULT;
begin
  HR := FAudioPlayControl.PlayCue(PChar(edtFileName.Text));
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.btnPlayCueWithMuteTCClick(Sender: TObject);
var
  HR: HRESULT;
begin
  HR := FAudioPlayControl.PlayCueWithMuteTC(PChar(edtFileName.Text), -60);
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.btnPlayCueWithStartTCClick(Sender: TObject);
var
  HR: HRESULT;
begin
  HR := FAudioPlayControl.PlayCueWithStartTC(PChar(edtFileName.Text), PChar(edtStartTC.Text));
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.btnSetPositionClick(Sender: TObject);
var
  HR: HRESULT;
  TC: PChar;
begin
  TC := PChar(edtSetPosition.Text);
  HR := FAudioPlayControl.SetPosition(TC);
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.btnStopClick(Sender: TObject);
var
  HR: HRESULT;
begin
  HR := FAudioPlayControl.Stop;
  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.cbAudioRendererChange(Sender: TObject);
var
  HR: HRESULT;
  N: Integer;
begin
  if FAudioPlayControl = nil then exit;

  N := cbAudioRenderer.ItemIndex;
  HR := FAudioPlayControl.SetAudioRenderNum(Integer(cbAudioRenderer.Items.Objects[N]));
  if Failed(HR) then
  begin
    cbAudioRenderer.ItemIndex := N;
    exit;
  end;

  FAudioRenderNum := N;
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

  HR := CoCreateInstance(CLSID_AudioPlayControl, nil, CLSCTX_INPROC, IID_AudioPlayControl, FAudioPlayControl);
  if Failed(HR) then exit;

  if cbAudioRenderer.Items.Count > 0 then
  begin
    HR := FAudioPlayControl.SetAudioRenderNum(FAudioRenderNum);
    if Failed(HR) then exit;
  end;

  HR := FAudioPlayControl.SetVUMeterCallback(@VUMeterCallbackFunc);
  if Failed(HR) then exit;

//  HR := FAudioPlayControl.SetVUMeterWinMsg(Handle, WM_VUMETER_CHANGED);
//  if Failed(HR) then exit;
end;

procedure TfrmTestPlayControlApp.FormShow(Sender: TObject);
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
