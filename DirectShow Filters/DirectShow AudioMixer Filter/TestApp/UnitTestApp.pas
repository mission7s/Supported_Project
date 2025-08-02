unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Winapi.Directshow9, Winapi.ActiveX, WMTools,
  Vcl.ExtCtrls;

const
  CLSID_AudioMixer: TGUID = '{D86A38E4-ACC5-4053-A384-E2A08D1124A6}';
  IID_IAudioMixer: TGUID = '{67F96898-3B42-4599-90C6-9B237C9D43D7}';

  MAX_SAMPLE_RATE = 96000;

  NSAMPLES = 512;
  NCHANNELS = 32;
  NSAMPLES2 = 1024;
  MAX_BUFFER_SIZE = (NSAMPLES * NCHANNELS * 8);

	MAX_INPIN_COUNT  = 8; // Max input pins amount, default to 8
	MAX_OUTPIN_COUNT = 8; // Max output pins amount, default to 8
//	NCHANNELS = 32; // Max output pins channels, default to 32

	MIN_OUTPIN_BITS = 8;  // Min output pin samples per bits, default to 8
	MAX_OUTPIN_BITS = 32; // Max output pin samples per bits, default to 32

type
  TAudioMixerDefaultMode = (
    DM_MONO,
    DM_STEREO,
    DM_5_1,
    DM_7_1,
    DM_CUSTOM
    );

  TAudioSampleMatrix = array[0..MAX_OUTPIN_COUNT - 1, 0..NCHANNELS - 1, 0..NCHANNELS - 1] of Single;

  IAudioMixer = interface(IunKnown)
  ['{67F96898-3B42-4599-90C6-9B237C9D43D7}']
    function SetDefaultMode(DefaultMode: TAudioMixerDefaultMode): HRESULT; stdcall;
    function GetDefaultMode(out DefaultMode: TAudioMixerDefaultMode): HRESULT; stdcall;

    function GetInputCount(out Pins: Integer): HRESULT; stdcall;
    function GetInputChannels(PinNum: Integer; out Channels: Word): HRESULT; stdcall;
    function QueryInputConnected(PinNum: Integer; out Connected: Boolean): HRESULT; stdcall;

    function GetOutputCount(out Pins: Integer): HRESULT; stdcall;
    function SetOutputChannels(PinNum, Channels: Word): HRESULT; stdcall;
    function GetOutputChannels(PinNum: Integer; out Channels: Word): HRESULT; stdcall;
    function SetOutputSampleRate(PinNum, SampleRate: DWORD): HRESULT; stdcall;
    function GetOutputSampleRate(PinNum: Integer; out SampleRate: DWORD): HRESULT; stdcall;
    function SetOutputBits(PinNum, Bits: Word): HRESULT; stdcall;
    function GetOutputBits(PinNum: Integer; out Bits: Word): HRESULT; stdcall;
    function QueryOutputConnected(PinNum: Integer; out Connected: Boolean): HRESULT; stdcall;

    function SetGain(InPinNum, InChannelNum, OutPinNum, OutCahnnelNum: Integer; Gain: Double): HRESULT; stdcall;
    function GetGain(InPinNum, InChannelNum, OutPinNum, OutCahnnelNum: Integer; out Gain: Double): HRESULT; stdcall;

    function SetRangeCompression(PinNum, ChannelNum: Integer; Threshold, Ratio: Double): HRESULT; stdcall;
    function GetRangeCompression(PinNum, ChannelNum: Integer; out Threshold, Ratio: Double): HRESULT; stdcall;

    function SetWaitAllEOS(WaitAll: Boolean): HRESULT; stdcall;
    function GetWaitAllEOS(out WaitAll: Boolean): HRESULT; stdcall;

    function SetDelay(DontCorecctDelay: Boolean; Delay: Word): HRESULT; stdcall;
    function GetDelay(out DontCorecctDelay: Boolean; out Delay: Word): HRESULT; stdcall;

    function SetFillGaps(Fill: Boolean; MasterPinNum: Integer): HRESULT; stdcall;
    function GetFillGaps(out Fill: Boolean; out MasterPinNum: Integer): HRESULT; stdcall;
  end;

  TForm4 = class(TForm)
    btnLoad: TButton;
    WMFilterGraph: TWMFilterGraph;
    btnPlay: TButton;
    btnStop: TButton;
    WMVideoScreen: TWMVideoScreen;
    WMTrackBar: TWMTrackBar;
    tmTest: TTimer;
    procedure btnLoadClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure tmTestTimer(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
  private
    { Private declarations }
    function BuildGraph: HResult;
  public
    { Public declarations }
  end;

var
  Form4: TForm4;

implementation

{$R *.dfm}

procedure TForm4.btnPlayClick(Sender: TObject);
begin
  WMFilterGraph.Play;
end;

procedure TForm4.btnStopClick(Sender: TObject);
begin
  WMFilterGraph.Stop;
end;

function TForm4.BuildGraph: HResult;
var
  HR: HRESULT;
  I: Integer;

  AudioMixerFilter: IBaseFilter;
  AudioMixer: IAudioMixer;

  FileName: String;

  SourceFilter: IBaseFilter;
  SourceOutPin: IPin;

  AviDec: IBaseFilter;
  TimecodeRenderer: IBaseFilter;
  StartPos, Duration: TReferenceTime;

  EnumPins: IEnumPins;
begin
  Screen.Cursor := crHourGlass;

  Result := E_FAIL;
  try
    WMFilterGraph.Active := True;
    WMVideoScreen.FilterGraph := WMFilterGraph;
    WMVideoScreen.IsVideoWindowOwner := True;

    // Audio Mixer
    HR := CoCreateInstance(CLSID_AudioMixer, nil, CLSCTX_INPROC, IID_IBaseFilter, AudioMixerFilter);
    if Failed(HR) then exit;

    HR := WMFilterGraph.FilterGraph.AddFilter(AudioMixerFilter, 'AudioMixerFilter');
    if Failed(HR) then exit;

    FileName := 'D:\Media\1박2일\08\해피선데이-1박2일.E217.090111.SDTV.XviD-Ental.avi';
    for I := 0 to 3 do
    begin
      HR := WMFilterGraph.FilterGraph.AddSourceFilter(StringToOleStr(FileName), nil, SourceFilter);
      if Failed(HR) then exit;

      // Enumerate the pins on the source filter.
      HR := SourceFilter.EnumPins(EnumPins);
      if Failed(HR) then exit;

  //    SaveGraphFile(WMFilterGraph.FilterGraph, 'C:\A3.grf');

      // Loop through all the pins
      while (EnumPins.Next(1, SourceOutPin, nil) = S_OK) do
      begin
        // Try to render this pin.
        // It's OK if we fail some pins, if at least one pin renders.
        WMFilterGraph.FilterGraph.Render(SourceOutPin);
        SourceOutPin := nil;
      end;
    end;

    HR := AudioMixerFilter.QueryInterface(IID_IAudioMixer, AudioMixer);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(0, 0, 0, 0, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(0, 1, 0, 1, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(1, 0, 0, 0, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(1, 1, 0, 1, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(2, 0, 0, 0, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(2, 1, 0, 1, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(3, 0, 0, 0, 1);
    if Failed(HR) then exit;

    HR := AudioMixer.SetGain(3, 1, 0, 1, 1);
    if Failed(HR) then exit;

    Application.ProcessMessages; // WMVideoScreenEx2를 사용할 경우 이 구문 없이 Pasue 시 Access Violation 발생
    WMFilterGraph.Pause;
  finally
    SourceFilter      := nil;
    SourceOutPin      := nil;

    Result := HR;

    Screen.Cursor := crDefault;
  end;
end;

procedure TForm4.btnLoadClick(Sender: TObject);
var
  HR: HResult;
begin
  BuildGraph;
  tmTest.Enabled := True;
end;

procedure TForm4.FormCreate(Sender: TObject);
begin
//  WMFilterGraph.Active := True;
end;

procedure TForm4.tmTestTimer(Sender: TObject);
begin
  if (WMFilterGraph.State in [gsPaused, gsStopped]) then
  begin
    btnPlay.Click;
  end
  else if (WMFilterGraph.State = gsPlaying) then
  begin
    btnStop.Click;
  end;
end;

end.
