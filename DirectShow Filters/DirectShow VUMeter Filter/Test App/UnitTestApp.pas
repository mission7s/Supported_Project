unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, WMTools, WMBaseClass, WMUtils, Vcl.StdCtrls, ActiveX,
  DirectShow9, System.Actions, Vcl.ActnList, MMsystem;

const
  CLSID_GMSVUMeterDecoder: TGUID = '{F4DB22E5-5632-455C-81AB-ACA756711DB3}';
  CLSID_GMSVUMeterDecoderProp: TGUID = '{013CF328-5D33-427E-947B-05F40F72FF7A}';
  IID_IGMSVUMeterDecoder: TGUID = '{0A065C8C-E33D-458A-B1CA-7EFC0895A887}';

  CLSID_GMSVUMeterRenderer: TGUID = '{BAFFAB67-85A0-4C2F-A3E3-7835F3FA7B77}';
  CLSID_GMSVUMeterRenderCallback: TGUID = '{14AD652E-E9AC-42FB-A1F5-15A4C85550A0}';
  CLSID_GMSVUMeterRenderProp: TGUID = '{4F27D5E6-097F-47AB-B379-B513357ECEEC}';
  IID_IGMSVUMeterRenderCallback: TGUID = '{CFD7FEDC-3AC5-4189-BB21-9932F59CBC62}';
  IID_IGMSVUMeterRenderer: TGUID = '{1C85C4F3-E10C-467A-8603-46D56814C0EE}';

  MEDIATYPE_VUMeter: TGUID = '{B712CC0D-178B-41C9-94C2-6A9B546999A4}';

  MAX_CHANNELS = 8;

type
  TVUMeterSample = record
    PeakLevel: array[0..MAX_CHANNELS - 1] of Double;
    PeakLevelDB: array[0..MAX_CHANNELS - 1] of Double;
    RMSLevel: array[0..MAX_CHANNELS - 1] of Double;
    RMSLevelDB: array[0..MAX_CHANNELS - 1] of Double;
    IsClipped: array[0..MAX_CHANNELS - 1] of Byte;
    Start: Double;
    Stop: Double;
    FullScale: Double;
    FullScaleDB: Double;
    Count: Integer;
    RenderStarted: TSystemTime;
  end;
  PVUMeterSample = ^TVUMeterSample;

  TVUMeterCallbackFunc = procedure(Sample: TVUMeterSample) of object;
  PVUMeterCallbackFunc = ^TVUMeterCallbackFunc;

  IGMSVUMeterRenderCallback = interface(IunKnown)
  ['{CFD7FEDC-3AC5-4189-BB21-9932F59CBC62}']
    function RenderSample(Sample: TVUMeterSample): HRESULT; stdcall;
  end;

  IGMSVUMeterRenderer = interface(IunKnown)
  ['{1C85C4F3-E10C-467A-8603-46D56814C0EE}']
    function RegisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function UnregisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function RegisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; stdcall;
    function UnregisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; stdcall;
    function GetLastSample(out Sample: TVUMeterSample): HRESULT; stdcall;
  end;
type
  TVUMeterCallback = class;

  TForm26 = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    Button4: TButton;
    ActionList1: TActionList;
    actPlay: TAction;
    actStop: TAction;
    Button5: TButton;
    Button6: TButton;
    Button7: TButton;
    procedure Button1Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure actPlayExecute(Sender: TObject);
    procedure actStopExecute(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Button5Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
    procedure Button7Click(Sender: TObject);
  private
    { Private declarations }
    FAudioRenderEnum: TSysDevEnum;
    FAudioRenderNum: Integer;

    FFilterGraph: TWMFilterGraph;

    FVUMeterDecoder: IBaseFilter;
    FVUMeterRenderer: IBaseFilter;

    FAudioRender: TWMFilter;

    FAudioCaptureEnum: TSysDevEnum;
    FAudioCaptureNum: Integer;

    FAudioCapture: TWMFilter;


    FVUMeterCallback: TVUMeterCallback;
    procedure VUMeterCallbackFunc(Sample: TVUMeterSample);
  public
    { Public declarations }
    function RenderFile(AFileName: String): HRESULT;
  end;

  TVUMeterCallback = class(TBCUnknown, IGMSVUMeterRenderCallback)
  private
    FVUMeterRenderer: IGMSVUMeterRenderer;
    FVUMeterCallbackFunc: TVUMeterCallbackFunc;
  public
    constructor Create(Name: String; Unk: IUnknown); overload;
    destructor Destroy; override;

    function RenderSample(Sample: TVUMeterSample): HRESULT; virtual; stdcall;
  end;

var
  Form26: TForm26;

implementation

{$R *.dfm}

function TForm26.RenderFile(AFileName: String): HRESULT;
var
  SourceFilter: IBaseFilter;
  SourceOutPin: IPin;

  InfinteFilter: IBaseFilter;
  InfinteInPin, InfinteOutPin: IPin;

  VUMeterDecoderInPin, VUMeterDecoderOutPin: IPin;
  VUMeterRendererInPin: IPin;
  AudioRenderInPin: IPin;
begin
  try
    // Source Filter
    Result := FFilterGraph.FilterGraph.AddSourceFilter(StringToOleStr(AFileName), 'Source Filter', SourceFilter);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(SourceFilter, PINDIR_OUTPUT, SourceOutPin);
    if Failed(Result) then exit;

    // Infinte Pin Tee Filter
    Result := CoCreateInstance(CLSID_InfTee, nil, CLSCTX_INPROC, IID_IBaseFilter, InfinteFilter);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.AddFilter(InfinteFilter, 'Infinte Pin Tee');
    if Failed(Result) then exit;

    Result := FindPinOnFilter(InfinteFilter, PINDIR_INPUT, InfinteInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(SourceOutPin, InfinteInPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(InfinteFilter, PINDIR_OUTPUT, InfinteOutPin);
    if Failed(Result) then exit;

    // VUMeter Decoder
    Result := FFilterGraph.FilterGraph.AddFilter(FVUMeterDecoder, 'VUMeter Decoder');
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FVUMeterDecoder, PINDIR_INPUT, VUMeterDecoderInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(InfinteOutPin, VUMeterDecoderInPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FVUMeterDecoder, PINDIR_OUTPUT, VUMeterDecoderOutPin);
    if Failed(Result) then exit;

    // VUMeter Renderer
    Result := FFilterGraph.FilterGraph.AddFilter(FVUMeterRenderer, 'VUMeter Renderer');
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FVUMeterRenderer, PINDIR_INPUT, VUMeterRendererInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(VUMeterDecoderOutPin, VUMeterRendererInPin);
    if Failed(Result) then exit;

    // Audio Renderer
    Result := FindPinOnFilter(FAudioRender.Filter, PINDIR_INPUT, AudioRenderInPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(InfinteFilter, PINDIR_OUTPUT, InfinteOutPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(InfinteOutPin, AudioRenderInPin);
    if Failed(Result) then exit;


{    Result := FindPinOnFilter(FSampleGrabber.Filter, PINDIR_INPUT, SampleGrabberInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(SourceOutPin, SampleGrabberInPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FSampleGrabber.Filter, PINDIR_OUTPUT, SampleGrabberOutPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FAudioRender.Filter, PINDIR_INPUT, AudioRenderInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(SampleGrabberOutPin, AudioRenderInPin);
    if Failed(Result) then exit;

//    Result := FAudioRender.Filter.QueryInterface(IID_IReferenceClock, Clock);
//
//    Result := FFilterGraph.FilterGraph.QueryInterface(IID_IMediaFilter, MediaFilter);
//    Result := MediaFilter.SetSyncSource(nil);
//    Clock := nil;
//    MediaFilter := nil;


    FSampleGrabber.SampleGrabber.GetConnectedMediaType(FSampleGrabberMediaType); }
  finally
    SourceFilter := nil;
    SourceOutPin := nil;

    InfinteFilter := nil;
    InfinteInPin  := nil;
    InfinteOutPin := nil;

    VUMeterDecoderInPin  := nil;
    VUMeterDecoderOutPin := nil;

    VUMeterRendererInPin := nil;

    AudioRenderInPin := nil;
  end;
end;

procedure TForm26.VUMeterCallbackFunc(Sample: TVUMeterSample);
begin
//  PostMessage(Handle, WM_VUMETER_CHANGED, WParam(@Sample), 0);
//Caption := '111';
//  PaintSample(Sample);
end;

procedure TForm26.actPlayExecute(Sender: TObject);
begin
  FFilterGraph.Play;
//  ShowFilterPropertyPage(0, WMFilter1.Filter, ppDefault);
end;

procedure TForm26.actStopExecute(Sender: TObject);
var
  HR: HRESULT;
  M: IMediaSeeking;
  CurrentPosition, Duration: Int64;
begin
  FFilterGraph.Stop;

  HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, M);
  if Failed(HR) then exit;

  HR := M.GetDuration(Duration);
  if Failed(HR) then exit;

  CurrentPosition := 0;
  HR := M.SetPositions(CurrentPosition, AM_SEEKING_AbsolutePositioning,
                       Duration, AM_SEEKING_NoPositioning);
  if Failed(HR) then exit;
end;

procedure TForm26.Button1Click(Sender: TObject);
var
  HR: HRESULT;
begin
  FAudioRenderEnum := TSysDevEnum.Create(CLSID_AudioRendererCategory);
//  for I := 0 to FAudioRenderEnum.CountFilters -1 do
//    ShowMessage(FAudioRenderEnum.Filters[I].FriendlyName);
  FAudioRenderNum  := -1;

  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmNormal;
  FFilterGraph.GraphEdit := True;
  FFilterGraph.Active := True;

{  FSampleGrabber := TWMSampleGrabber.Create(Application);
  FSampleGrabber.FilterGraph := FFilterGraph;
      FSampleGrabber.MediaType.MajorType  := MEDIATYPE_Audio;
      FSampleGrabber.MediaType.SubType    := MEDIASUBTYPE_PCM;
      FSampleGrabber.MediaType.FormatType := FORMAT_WaveFormatEx; }
//  FSampleGrabber.MediaType.MajorType := MEDIATYPE_Audio;
//  FSampleGrabber.MediaType.SubType := MEDIASUBTYPE_PCM;
//  FSampleGrabber.MediaType.FormatType := FORMAT_WaveFormatEx;
//  FSampleGrabber.MediaType.Format := FORMAT_WaveFormatEx;

//  FSampleGrabber.OnBuffer := SampleGrabberBuffer;

  HR := CoCreateInstance(CLSID_GMSVUMeterDecoder, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterDecoder);
  if Failed(HR) then exit;

  HR := CoCreateInstance(CLSID_GMSVUMeterRenderer, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterRenderer);
  if Failed(HR) then exit;

  FAudioRender := TWMFilter.Create(Application);
  FAudioRender.FilterGraph := FFilterGraph;

  RenderFile('D:\User Data\Projects\2013\Supported Project\Audio Play Control Interface\Win32\Debug\650007F03_1_12-R1-01-228.wav');
  FVUMeterCallback := TVUMeterCallback.Create('VUMeter Callback', FVUMeterRenderer);
end;

procedure TForm26.Button4Click(Sender: TObject);
begin
  ShowFilterPropertyPage(0, FVUMeterRenderer, ppDefault);
end;

procedure TForm26.Button5Click(Sender: TObject);
var
  HR: HRESULT;
  M: IMediaSeeking;
  P: Int64;
begin
  HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, M);
  if Failed(HR) then exit;

  M.GetCurrentPosition(P);
  Caption := IntToStr(P);
end;

procedure TForm26.Button6Click(Sender: TObject);
begin
  ShowFilterPropertyPage(0, FVUMeterDecoder, ppDefault);
end;

procedure TForm26.Button7Click(Sender: TObject);
var
  HR: HRESULT;
  I: Integer;
  StreamConfig: IAMStreamConfig;
  PMediaType: PAMMediaType;
  PVideoHeader: PVideoInfoHeader;
  PWaveFormat: PWaveFormatEx;
begin
  FAudioCaptureEnum := TSysDevEnum.Create(CLSID_AudioInputDeviceCategory);
//  for I := 0 to FAudioCaptureEnum.CountFilters -1 do
//    ShowMessage(FAudioCaptureEnum.Filters[I].FriendlyName);
  FAudioCaptureNum  := -1;

  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmCapture;
  FFilterGraph.GraphEdit := True;

  FAudioCapture := TWMFilter.Create(Application);
  FAudioCapture.FilterGraph := FFilterGraph;

  FAudioCapture.BaseFilter.Moniker := FAudioCaptureEnum.GetMoniker(0);
  if FAudioCapture.BaseFilter.Moniker = nil then exit;

  FFilterGraph.Active := True;

//  // Audio Mediatype Setting
//  with FFilterGraph as ICaptureGraphBuilder2 do
//  begin
//    // now streamConfig
//    HR := FindInterface(@PIN_CATEGORY_CAPTURE, @MEDIATYPE_AUDIO, FAudioCapture as IBaseFilter,
//                       IID_IAMStreamConfig, StreamConfig);
//    // default capture format
//    if (StreamConfig <> nil) and (StreamConfig.GetFormat(PMediaType) = S_OK) then
//    begin
//      if IsEqualGUID(PMediaType^.formattype, FORMAT_WaveFormatEx) then
//      begin
//        PMediaType^.subtype := MEDIASUBTYPE_PCM;
//        PMediaType^.cbFormat := SizeOf(TWaveFormatEx);
//        PWaveFormat := PMediaType^.pbFormat;
//        with PWaveFormat^ do
//        begin
//          wFormatTag  := WAVE_FORMAT_PCM;
//          nChannels   := 2;
//          nSamplesPerSec := 48000;
//          wBitsPerSample := 16;
//          nBlockAlign := (wBitsPerSample div 8) * nChannels;
//          nAvgBytesPerSec := nSamplesPerSec * nBlockAlign;
//          cbSize := 0;
//        end;
//        HR := StreamConfig.SetFormat(PMediaType^);
////          ShowMessage(IntToStr(HR));
//      end;
//      StreamConfig := nil;
//    end;
//  end;


  HR := CoCreateInstance(CLSID_GMSVUMeterDecoder, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterDecoder);
  if Failed(HR) then exit;

    HR := FFilterGraph.FilterGraph.AddFilter(FVUMeterDecoder, 'VUMeter Decoder');
    if Failed(HR) then exit;

  HR := CoCreateInstance(CLSID_GMSVUMeterRenderer, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterRenderer);
  if Failed(HR) then exit;

    HR := FFilterGraph.FilterGraph.AddFilter(FVUMeterRenderer, 'VUMeter Renderer');
    if Failed(HR) then exit;

  // Render Stream Capture
  HR := FFilterGraph.RenderStream(@PIN_CATEGORY_CAPTURE, @MEDIATYPE_Audio, FAudioCapture.Filter, FVUMeterDecoder, FVUMeterRenderer);
  if Failed(HR) then exit;
end;

procedure TForm26.FormCreate(Sender: TObject);
begin
// ShowMessage(IntToStr(SizeOf(TVUMeterSample)));
//  FVUMeterCallback := TVUMeterCallback.Create('VUMeter Callback', FVUMeterRenderer);
end;

procedure TForm26.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_F1 then actPlay.Execute
  else if Key = VK_F2 then actStop.Execute;
end;

{TVUMeterCallback }

constructor TVUMeterCallback.Create(Name: String; Unk: IUnknown);
var
  HR: HRESULT;
begin
  inherited Create(Name, Unk);

  HR := Unk.QueryInterface(IID_IGMSVUMeterRenderer, FVUMeterRenderer);
  if Failed(HR) then exit;

  HR := FVUMeterRenderer.RegisterEvent(Self);
  if Failed(HR) then exit;
end;

destructor TVUMeterCallback.Destroy;
begin
  if FVUMeterRenderer <> nil then
    FVUMeterRenderer.UnregisterEvent(Self);
  inherited;
end;

function TVUMeterCallback.RenderSample(Sample: TVUMeterSample): HRESULT;
begin
//  Form26.VUMeterCallbackFunc(Sample);
//  if Assigned(FVUMeterCallbackFunc) then
//    FVUMeterCallbackFunc(Sample);
  Result := S_OK;
end;

end.
