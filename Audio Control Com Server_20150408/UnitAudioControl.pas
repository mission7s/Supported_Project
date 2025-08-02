unit UnitAudioControl;

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  ComObj, ActiveX, AudioControl_TLB, StdVcl, Forms, SysUtils, Variants,
  Windows, DirectShow9, MMSystem, Dialogs, Math,
  WMBaseClass, WMUtils, WMTools, UnitVUMeterConsts;

const
  INIT_TIMECODE = '00:00:00.000';

type
  TVUMeterCallbackFunc = procedure(Sample: PVUMeterSample); stdcall;
  PVUMeterCallbackFunc = ^TVUMeterCallbackFunc;

  TVUMeterCallback = class(TBCUnknown, IGMSVUMeterRenderCallback)
  private
    FVUMeterRenderer: IGMSVUMeterRenderer;
    FVUMeterCallbackFunc: TVUMeterCallbackFunc;
  public
    constructor Create(Name: String; Unk: IUnknown); overload;
    destructor Destroy; override;

    function RenderSample(Sample: PVUMeterSample): HRESULT; virtual; stdcall;
  end;

type
  TAudioPlayControl = class(TAutoObject, IAudioPlayControl)
  private
    FFilterGraph: TWMFilterGraph;

    FAudioRenderEnum: TSysDevEnum;
    FAudioRenderNum: Integer;

    FVUMeterDecoder: IBaseFilter;
    FVUMeterRenderer: IBaseFilter;

    FAudioRender: TWMFilter;
    FAudioStartPos: Int64;

    FVUMeterCallback: TVUMeterCallback;

    FVolume: Integer;
    FMute: Boolean;

    function GetMutePosition(AFileName: WideString; ALimitDecibel: Integer): Int64;
    function RenderFile(AFileName: WideString): HRESULT;
  protected
    function Get_AudioRenderNum: Integer; safecall;
    function Get_CurrentTC: WideString; safecall;
    function Get_DurationTC: WideString; safecall;
    procedure Set_AudioRenderNum(Value: Integer); safecall;
    procedure Set_CurrentTC(const Value: WideString); safecall;
    procedure PlayCue(const FileName: WideString); safecall;
    procedure PlayCueWithMuteTC(const FileName: WideString; LimitDecibel: Integer); safecall;

    procedure PlayCueWithStartTC(const FileName, StartTC: WideString); safecall;
    procedure Play; safecall;
    procedure Pause; safecall;
    procedure Stop; safecall;
    function Get_VUMeterLastSample: OleVariant; safecall;
    function Get_VUMeterPeriod: Double; safecall;
    procedure Set_VUMeterPeriod(Value: Double); safecall;
    procedure SetVUMeterWinMsg(Window, Message: Integer); safecall;
    procedure SetVUMeterCallback(CallbackFunc: OleVariant); safecall;
    function Get_Volume: Integer; safecall;
    procedure Set_Volume(Value: Integer); safecall;
    function Get_Mute: WordBool; safecall;
    procedure Set_Mute(Value: WordBool); safecall;
  public
    procedure Initialize; override;
    destructor Destroy; override;
  end;

implementation

uses ComServ;

function TimecodeToReferenceTime(ATC: WideString): Int64;
var
  HH, MI, SS, MS: Integer;
  A: Int64;
begin
  Result := 0;
  if Length(ATC) < 12 then exit;

  try
    HH := StrToInt(Copy(ATC, 1, 2));
    MI := StrToInt(Copy(ATC, 4, 2));
    SS := StrToInt(Copy(ATC, 7, 2));
    MS := StrToInt(Copy(ATC, 10, 3));

    Result := (HH * 3600000) + (MI * 60000) + (SS * 1000) + MS;
    Result := Result * 10000;
  except
    Result := 0;
  end;
end;

function ReferenceTimeToTimecode(ARefTime: Int64): WideString;
var
  HH, MI, SS, MS: Integer;
  MSec: Integer;
  MilliSec: Double;
begin
  MS := ARefTime div 10000;

  HH := MS div 3600000;
  MS := MS mod 3600000;
  MI := MS div 60000;
  MS := MS mod 60000;
  SS := MS div 1000;
  MS := MS mod 1000;

  Result := Format('%.2d:%.2d:%.2d.%.3d', [HH, MI, SS, MS]);
end;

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

{ TVUMeterCallback }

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

function TVUMeterCallback.RenderSample(Sample: PVUMeterSample): HRESULT;
begin
  if Assigned(FVUMeterCallbackFunc) then
    FVUMeterCallbackFunc(Sample);
  Result := S_OK;
end;

{ TAudioPlayControl }

function TAudioPlayControl.GetMutePosition(AFileName: WideString; ALimitDecibel: Integer): Int64;
var
  Wfx: TWaveFormatEx;
  WfxExt: TWaveFormatExtensible;
  PWaveData: Pointer;
  ValidBitsPerSample: Integer;

  H: HMMIO;
  MR: MMResult;
  ParentChunk, ChildChunk: MMCKINFO; // parent chunk information
  FormatData, Data: Pointer;
  FormatSize, DataSize: Integer;

  function GetUnMutePosition(APData: Pointer): Int64;
  var
    I, C, J: Integer;
    X: Int64;
    LevelDB: Double;
    Samples: Integer;
    UnsignedRange, MaxAvailableSignedValue: Int64;
    BytesPerSample: Integer;
    ReadSamples: Integer;
    ReadSampleTime: Double;
  begin
    Result := 0;
    if Wfx.nBlockAlign <> 0 then
    begin
      Samples := DataSize div Wfx.nBlockAlign;
      UnsignedRange := Int64(1) shl ValidBitsPerSample;
      MaxAvailableSignedValue := UnsignedRange div 2 - 1;

	    BytesPerSample := ValidBitsPerSample div 8;
      ReadSamples := 0;
      for I := 0 to Samples - 1 do
      begin
        Inc(ReadSamples);
        for C := 0 to Wfx.nChannels - 1 do
        begin
          X := 0;
          if (ValidBitsPerSample = 8) and (Wfx.wBitsPerSample = 8) then
          begin
            X := PByte(APData)^;
            Inc(PByte(APData));
          end
          else if (ValidBitsPerSample <= 64) and (Wfx.wBitsPerSample <= 64) then
          begin
            for J := 0 to BytesPerSample - 1 do
            begin
              X := X + PByte(APData)^ shl (J * 8);
              Inc(PByte(APData));
            end;
            if (Wfx.wBitsPerSample > ValidBitsPerSample) then
            begin
              // shift padded bits
              X := X shr (Wfx.wBitsPerSample - ValidBitsPerSample);
            end;
          end;

          // restore twos-complement arithmetics
          if (X > MaxAvailableSignedValue) then
            X := UnsignedRange - X;
          X := Abs(X);

          if X > 0 then
          begin
            LevelDB := Log10(MaxAvailableSignedValue / X) * 20;
            if (LevelDB <> 0) and (not IsNan(LevelDB)) then LevelDB := -LevelDB;
  //            ShowMessage(FloatToStr(LevelDB));
            if (LevelDB > ALimitDecibel) then
            begin
//              ShowMessage(FloatToStr(LevelDB));
              exit;
            end;
          end;
          ReadSampleTime := ReadSamples / Wfx.nSamplesPerSec;
          Result := Trunc(ReadSampleTime * 10000000);
        end;
      end;
    end;
  end;

begin
  Result := 0;

  // RIFF 파일을 연다.
  H := mmioOpen(PChar(AFileName), nil, MMIO_READ or MMIO_ALLOCBUF);
  if H = 0 then
  begin
//    MessageDlg('Failed to open file', mtError, [mbOK], 0);
    exit;
  end;

  try
    // RIFF 파일의 선두에서 seek한다.
    mmioSeek(H, 0, SEEK_SET);

    // 부모 정크를 찾기 위해서
    ParentChunk.fccType := mmioStringToFOURCC('WAVE', 0);
    // 현재 위치에서 하위 정크로 내려간다.
    MR := mmioDescend(H, @ParentChunk, nil, MMIO_FINDRIFF);
    if MR <> MMSYSERR_NOERROR then
    begin
  //    MessageDlg('Not a waveform-audio file.', mtError, [mbOK], 0);
      exit;
    end;

    // 포멧 정크를 찾기 위해서
    ChildChunk.ckid := mmioStringToFOURCC('fmt ', 0);
    // 현재 위치에서 하위 정크로 내려간다.
    MR := mmioDescend(H, @ChildChunk, @ParentChunk, MMIO_FINDCHUNK);
    if MR <> MMSYSERR_NOERROR then
    begin
  //    MessageDlg('Unable to locate fmt chunk.', mtError, [mbOK], 0);
      exit;
    end;

    // 데이터를 읽어오기 위해서
    FormatSize := ChildChunk.cksize;
    GetMem(FormatData, FormatSize);
    try
      if (mmioRead(H, FormatData, FormatSize) <> FormatSize) then
      begin
    //    MessageDlg('Error reading fmt chunk.', mtError, [mbOK], 0);
        exit;
      end;

      if FormatSize = SizeOf(TWaveFormatExtensible) then
      begin
        CopyMemory(@WfxExt, FormatData, FormatSize);
        ValidBitsPerSample := WfxExt.Samples.wValidBitsPerSample;
        Wfx := WfxExt.Format;
      end
      else
      begin
        CopyMemory(@Wfx, FormatData, FormatSize);
        ValidBitsPerSample := Wfx.wBitsPerSample;
      end;

      // 현재 위치에서 위 정크로 올라간다.
      mmioAscend(H, @ChildChunk, 0);
      // 데이터 정크로 내려가기 위해서
      ChildChunk.ckid := mmioStringToFOURCC('data', 0);
      MR := mmioDescend(H, @ChildChunk, @ParentChunk, MMIO_FINDCHUNK);
      if MR <> MMSYSERR_NOERROR then
      begin
    //    MessageDlg('Unable to locate data chunk', mtError, [mbOK], 0);
        exit;
      end;

      // 데이터를 읽어오기 위해서
      DataSize := ChildChunk.cksize;
      GetMem(PWaveData, DataSize);
      try
    //    a := mmioRead(H, FData, DataSize);
    //    ShowMessage(IntToStr(a));
        if (mmioRead(H, PWaveData, DataSize) <> DataSize) then
        begin
    //      MessageDlg('Error reading data chunk.', mtError, [mbOK], 0);
          exit;
        end;

        Result := GetUnMutePosition(PWaveData);

  {      SetLength(FWaveDataBuf, FMediaProperty.WaveFileFormat.nChannels);
        GetMem(FMediaProperty.FWaveData
        CopyMemory(@FMediaProperty.FWaveData, Data, DataSize); }
      finally
        FreeMem(PWaveData);
      end;

    finally
      FreeMem(FormatData);
    end;
  finally
    mmioClose(H, 0);
  end;
end;

function TAudioPlayControl.RenderFile(AFileName: WideString): HRESULT;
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

procedure TAudioPlayControl.Initialize;
var
  I: Integer;
  HR: HRESULT;
begin
  inherited;
  FAudioRenderEnum := TSysDevEnum.Create(CLSID_AudioRendererCategory);
//  for I := 0 to FAudioRenderEnum.CountFilters -1 do
//    ShowMessage(FAudioRenderEnum.Filters[I].FriendlyName);
  FAudioRenderNum  := -1;

  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmNormal;
  FFilterGraph.GraphEdit := True;

  HR := CoCreateInstance(CLSID_GMSVUMeterDecoder, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterDecoder);
  if Failed(HR) then exit;

  HR := CoCreateInstance(CLSID_GMSVUMeterRenderer, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterRenderer);
  if Failed(HR) then exit;

  FAudioRender := TWMFilter.Create(Application);
  FAudioRender.FilterGraph := FFilterGraph;

  FVolume := FFilterGraph.Volume;
  FMute   := FFilterGraph.Volume <= 0;
end;

destructor TAudioPlayControl.Destroy;
begin
  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FreeAndNil(FAudioRender);
  FVUMeterRenderer := nil;
  FVUMeterDecoder  := nil;
  FreeAndNil(FFilterGraph);

  if Assigned(FVUMeterCallback) then
    FreeAndNil(FVUMeterCallback);

  inherited Destroy;
end;

function TAudioPlayControl.Get_AudioRenderNum: Integer;
begin
  Result := FAudioRenderNum;
end;

function TAudioPlayControl.Get_CurrentTC: WideString;
var
  HR: HResult;
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  Result := INIT_TIMECODE;
  try
    HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(HR) then exit;

    HR := MediaSeeking.GetCurrentPosition(Pos);
    if Failed(HR) then exit;

    Result := ReferenceTimeToTimecode(Pos);
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioPlayControl.Get_DurationTC: WideString;
var
  HR: HResult;
  MediaSeeking: IMediaSeeking;
  Dur: Int64;
begin
  try
    HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(HR) then exit;

    HR := MediaSeeking.GetDuration(Dur);
    if Failed(HR) then exit;

    Result := ReferenceTimeToTimecode(Dur);
  finally
    MediaSeeking := nil;
  end;
end;

procedure TAudioPlayControl.Play;
begin
  FFilterGraph.Play;
end;

procedure TAudioPlayControl.PlayCue(const FileName: WideString);
var
  HR: HResult;
begin
  if not FileExists(FileName) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  HR := RenderFile(FileName);
  if Failed(HR) then exit;

  FAudioStartPos := 0;
end;

procedure TAudioPlayControl.Set_AudioRenderNum(Value: Integer);
begin
  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Value < 0 then exit;
  if Value > FAudioRenderEnum.CountFilters - 1 then exit;

  FAudioRender.BaseFilter.Moniker := FAudioRenderEnum.GetMoniker(Value);
  if FAudioRender.BaseFilter.Moniker = nil then exit;

  FAudioRenderNum := Value;
end;

procedure TAudioPlayControl.Set_CurrentTC(const Value: WideString);
var
  HR: HResult;
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  try
    HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(HR) then exit;

    Pos := TimecodeToReferenceTime(Value);

    HR := MediaSeeking.SetPositions(Pos, AM_SEEKING_AbsolutePositioning,
                                    Pos, AM_SEEKING_NoPositioning);
  finally
    MediaSeeking := nil;
  end;
end;

procedure TAudioPlayControl.Pause;
begin
  FFilterGraph.Pause;
end;

procedure TAudioPlayControl.PlayCueWithMuteTC(const FileName: WideString; LimitDecibel: Integer);
var
  HR: HResult;
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  HR := E_FAIL;

  if not FileExists(FileName) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  HR := RenderFile(FileName);
  if Failed(HR) then exit;

  try
    HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(HR) then exit;

    Pos := GetMutePosition(FileName, LimitDecibel);
    HR  := MediaSeeking.SetPositions(Pos, AM_SEEKING_AbsolutePositioning,
                                     Pos, AM_SEEKING_NoPositioning);
    if Failed(HR) then exit;

    FAudioStartPos := Pos;
  finally
    MediaSeeking := nil;
  end;
end;

procedure TAudioPlayControl.PlayCueWithStartTC(const FileName, StartTC: WideString);
var
  HR: HResult;
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  if not FileExists(FileName) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  HR := RenderFile(FileName);
  if Failed(HR) then exit;

  try
    HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(HR) then exit;

    Pos := TimecodeToReferenceTime(StartTC);
    HR := MediaSeeking.SetPositions(Pos, AM_SEEKING_AbsolutePositioning,
                                    Pos, AM_SEEKING_NoPositioning);
    if Failed(HR) then exit;

    FAudioStartPos := Pos;
  finally
    MediaSeeking := nil;
  end;
end;

procedure TAudioPlayControl.Stop;
begin
  FFilterGraph.Stop;
end;

function TAudioPlayControl.Get_VUMeterLastSample: OleVariant;
var
  HR: HResult;
  Renderer: IGMSVUMeterRenderer;
  Sample: TVUMeterSample;
begin
  Result := Null;
  if FVUMeterRenderer <> nil then
  begin
    HR := FVUMeterRenderer.QueryInterface(IID_IGMSVUMeterRenderer, Renderer);
    if Failed(HR) then exit;

    try
      HR := Renderer.GetLastSample(Sample);
      if Failed(HR) then exit;

      Result := SampleToVariant(Sample, SizeOf(TVUMeterSample));
    finally
      Renderer := nil;
    end;
  end;
end;

function TAudioPlayControl.Get_VUMeterPeriod: Double;
var
  HR: HResult;
  Decoder: IGMSVUMeterDecoder;
begin
  Result := 0;
  if FVUMeterDecoder <> nil then
  begin
    HR := FVUMeterDecoder.QueryInterface(IID_IGMSVUMeterDecoder, Decoder);
    if Failed(HR) then exit;

    try
      HR := Decoder.GetPeriod(Result);
    finally
      Decoder := nil;
    end;
  end;
end;

procedure TAudioPlayControl.Set_VUMeterPeriod(Value: Double);
var
  HR: HResult;
  Decoder: IGMSVUMeterDecoder;
begin
  if FVUMeterDecoder <> nil then
  begin
    HR := FVUMeterDecoder.QueryInterface(IID_IGMSVUMeterDecoder, Decoder);
    if Failed(HR) then exit;

    try
      HR := Decoder.SetPeriod(Value);
    finally
      Decoder := nil;
    end;
  end;
end;

procedure TAudioPlayControl.SetVUMeterWinMsg(Window, Message: Integer);
var
  HR: HResult;
  Renderer: IGMSVUMeterRenderer;
begin
  if FVUMeterRenderer <> nil then
  begin
    HR := FVUMeterRenderer.QueryInterface(IID_IGMSVUMeterRenderer, Renderer);
    if Failed(HR) then exit;

    try
      HR := Renderer.RegisterWinMessage(Window, Message);
      if Failed(HR) then exit;
    finally
      Renderer := nil;
    end;
  end;
end;

procedure TAudioPlayControl.SetVUMeterCallback(CallbackFunc: OleVariant);
var
  P: PVUMeterCallbackFunc;
begin
  if FVUMeterCallback = nil then
    FVUMeterCallback := TVUMeterCallback.Create('VUMeter Callback', FVUMeterRenderer);

  @FVUMeterCallback.FVUMeterCallbackFunc := TVarData(CallbackFunc).VPointer;
end;

function TAudioPlayControl.Get_Volume: Integer;
begin
  if FMute then
    Result := FVolume
  else
    Result := FFilterGraph.Volume div 100;
end;

procedure TAudioPlayControl.Set_Volume(Value: Integer);
begin
  FVolume := Value;
  FFilterGraph.Volume := Value * 100;
end;

function TAudioPlayControl.Get_Mute: WordBool;
begin
  Result := FMute;
end;

procedure TAudioPlayControl.Set_Mute(Value: WordBool);
begin
  FMute := Value;
  if FMute then
    FFilterGraph.Volume := 0
  else
    FFilterGraph.Volume := FVolume * 100;
end;

initialization
  TAutoObjectFactory.Create(ComServer, TAudioPlayControl, Class_AudioPlayControl,
    ciMultiInstance, tmApartment);
end.
