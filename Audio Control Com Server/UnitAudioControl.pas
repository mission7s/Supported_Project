unit UnitAudioControl;

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  ComObj, ActiveX, AudioControl_TLB, StdVcl, Forms, SysUtils, Variants,
  Windows, Classes, DirectShow9, MMSystem, Dialogs, Math,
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
    FAudioRenderName: String;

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
    procedure Set_AudioRenderNum(Value: Integer); safecall;
    function Get_AudioRenderName: WideString; safecall;
    procedure Set_AudioRenderName(const Value: WideString); safecall;
    function Get_CurrentTC: WideString; safecall;
    procedure Set_CurrentTC(const Value: WideString); safecall;
    function Get_DurationTC: WideString; safecall;
    function Get_Volume: Integer; safecall;
    procedure Set_Volume(Value: Integer); safecall;
    function Get_Mute: WordBool; safecall;
    procedure Set_Mute(Value: WordBool); safecall;
    function Get_VUMeterLastSample: OleVariant; safecall;
    function Get_VUMeterPeriod: Double; safecall;
    procedure Set_VUMeterPeriod(Value: Double); safecall;
    procedure PlayCue(const FileName: WideString); safecall;
    procedure PlayCueWithMuteTC(const FileName: WideString; LimitDecibel: Integer); safecall;
    procedure PlayCueWithStartTC(const FileName, StartTC: WideString); safecall;
    procedure SetVUMeterWinMsg(Window, Message: Integer); safecall;
    procedure SetVUMeterCallback(CallbackFunc: OleVariant); safecall;
    procedure Play; safecall;
    procedure Pause; safecall;
    procedure Stop; safecall;
  public
    procedure Initialize; override;
    destructor Destroy; override;
  end;

  // TAudioRecordControl class
  TAudioRecordControl = class(TAutoObject, IAudioRecordControl)
  private
    FAudioCaptureEnum: TSysDevEnum;
    FAudioCaptureNum: Integer;
    FAudioCaptureName: String;

    FAudioChannels: Word;
    FAudioSamplesPerSec: Cardinal;
    FAudioBitsPerSample: Word;

    FFilterGraph: TWMFilterGraph;

    FSampleGrabber: TWMSampleGrabber;
    FSampleGrabberMediaType: TAMMediaType;
    FVUMeterPeriod: Double;
    FVUMeterSample: TVUMeterSample;
    FVUMeterEventHandlers: TList;
    FVUMeterWindowsHandlers: TList;

    FWavDest: IBaseFilter;
    FFileWriter: IBaseFilter;
    FNullRenderer: IBaseFilter;
    FAudioCapture: TWMFilter;
    FRecordDurationPos: Int64;

    FSum: array[0..MAX_CHANNELS - 1] of Int64;
    FPeak: array[0..MAX_CHANNELS - 1] of Int64;
    FClipCur: array[0..MAX_CHANNELS - 1] of Int64;
    FClipMax: array[0..MAX_CHANNELS - 1] of Int64;
    FChannelCount: Integer;
    FCounted: Integer;
    FToCount: Integer;
    FSampleStart: Double;
    FBitsPerSample: Integer;
    FValidBitsPerSample: Integer;
    FIsBufferDiscont: Boolean;

    FVolume: Integer;
    FMute: Boolean;

    FWindowHandle: HWND;

    function ApplyRecordProperty(AChannel: Word; ASamplesPerSec: Cardinal; ABitsPerSample: Word): HRESULT;
    function CaptureFile(AFileName: String): HRESULT;
    function CaptureNoFile: HRESULT;
    function FillVUMeterSample(out Sample: TVUMeterSample): HRESULT;

    procedure ResetArrays;

    procedure SampleGrabberBuffer(sender: TObject;
      SampleTime: Double; pBuffer: Pointer; BufferLen: Integer);
  protected
    function Get_AudioCaptureNum: Integer; safecall;
    procedure Set_AudioCaptureNum(Value: Integer); safecall;
    function Get_AudioCaptureName: WideString; safecall;
    procedure Set_AudioCaptureName(const Value: WideString); safecall;
    function Get_CurrentTC: WideString; safecall;
    procedure Set_CurrentTC(const Value: WideString); safecall;
    function Get_DurationTC: WideString; safecall;
    function Get_Volume: Integer; safecall;
    procedure Set_Volume(Value: Integer); safecall;
    function Get_Mute: WordBool; safecall;
    procedure Set_Mute(Value: WordBool); safecall;
    function Get_VUMeterPeriod: Double; safecall;
    procedure Set_VUMeterPeriod(Value: Double); safecall;
    function Get_VUMeterLastSample: OleVariant; safecall;
    procedure RecordCue(const FileName: WideString); safecall;
    procedure RecordCueWithDurationTC(const FileName: WideString; const DurationTC: WideString); safecall;
    procedure RecordCueWithNoFile; safecall;
    procedure SetRecordProperty(Channels, SamplesPerSec, BitsPerSample: Integer); safecall;
    procedure SetVUMeterWinMsg(Window: Integer; Message: Integer); safecall;
    procedure SetVUMeterCallback(CallbackFunc: OleVariant); safecall;
    procedure Rec; safecall;
    procedure Pause; safecall;
    procedure Stop; safecall;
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
  Set_Mute(FMute);
  Set_Volume(FVolume);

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
  FAudioRenderName := '';

  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmNormal;
//  FFilterGraph.GraphEdit := True;

  HR := CoCreateInstance(CLSID_GMSVUMeterDecoder, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterDecoder);
  if Failed(HR) then exit;

  HR := CoCreateInstance(CLSID_GMSVUMeterRenderer, nil, CLSCTX_INPROC, IID_IBaseFilter, FVUMeterRenderer);
  if Failed(HR) then exit;

  FAudioRender := TWMFilter.Create(Application);
  FAudioRender.FilterGraph := FFilterGraph;

  FVolume := 100;
  FMute   := False;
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

procedure TAudioPlayControl.Set_AudioRenderNum(Value: Integer);
begin
  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Value < 0 then exit;
  if Value > FAudioRenderEnum.CountFilters - 1 then exit;

  FAudioRender.BaseFilter.Moniker := FAudioRenderEnum.GetMoniker(Value);
  if FAudioRender.BaseFilter.Moniker = nil then exit;

  FAudioRenderNum  := Value;
  FAudioRenderName := FAudioRenderEnum.Filters[Value].FriendlyName;
end;

function TAudioPlayControl.Get_AudioRenderName: WideString;
begin
  Result := FAudioRenderName;
end;

procedure TAudioPlayControl.Set_AudioRenderName(const Value: WideString);
var
  I: Integer;
begin
  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Value = '' then exit;

  for I := 0 to FAudioRenderEnum.CountFilters - 1 do
  begin
    if (FAudioRenderEnum.Filters[I].FriendlyName = ShortString(Value)) then
    begin
      FAudioRender.BaseFilter.Moniker := FAudioRenderEnum.GetMoniker(I);
      if FAudioRender.BaseFilter.Moniker = nil then exit;

      FAudioRenderName := Value;
      FAudioRenderNum  := I;
      break;
    end;
  end;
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

function TAudioPlayControl.Get_Volume: Integer;
begin
  Result := FVolume;
end;

procedure TAudioPlayControl.Set_Volume(Value: Integer);
begin
  FVolume := Value;
  if FMute then
    FFilterGraph.Volume := 0
  else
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

procedure TAudioPlayControl.Play;
begin
  FFilterGraph.Play;
end;

procedure TAudioPlayControl.Pause;
begin
  FFilterGraph.Pause;
end;

procedure TAudioPlayControl.Stop;
begin
  FFilterGraph.Stop;
end;

{ TAudioRecordControl }

procedure TAudioRecordControl.Initialize;
var
  I: Integer;
  HR: HRESULT;
begin
  inherited;
  FVUMeterPeriod := 0.2;
  ZeroMemory(@FVUMeterSample, SizeOf(TVUMeterSample));

  FVUMeterEventHandlers   := TList.Create;
  FVUMeterWindowsHandlers := TList.Create;

  // Audio Capture Enum Setting
  FAudioCaptureEnum := TSysDevEnum.Create(CLSID_AudioInputDeviceCategory);
//  for I := 0 to FAudioCaptureEnum.CountFilters -1 do
//    ShowMessage(FAudioCaptureEnum.Filters[I].FriendlyName);
  FAudioCaptureNum  := -1;
  FAudioCaptureName := '';

  FAudioChannels := 2;
  FAudioSamplesPerSec := 48000;
  FAudioBitsPerSample := 16;

  // FilterGraph
  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmCapture;
//  FFilterGraph.GraphEdit := True;

  // Audio Capture Device Setting
  FAudioCapture := TWMFilter.Create(Application);
  FAudioCapture.FilterGraph := FFilterGraph;

  // SampleGrabber Setting
  FSampleGrabber := TWMSampleGrabber.Create(Application);
  FSampleGrabber.FilterGraph := FFilterGraph;
  FSampleGrabber.MediaType.MajorType  := MEDIATYPE_Audio;
  FSampleGrabber.MediaType.SubType    := MEDIASUBTYPE_PCM;
  FSampleGrabber.MediaType.FormatType := FORMAT_WaveFormatEx;
//  FSampleGrabber.MediaType.MajorType := MEDIATYPE_Audio;
//  FSampleGrabber.MediaType.SubType := MEDIASUBTYPE_PCM;
//  FSampleGrabber.MediaType.FormatType := FORMAT_WaveFormatEx;
//  FSampleGrabber.MediaType.Format := FORMAT_WaveFormatEx;
  FSampleGrabber.OnBuffer := SampleGrabberBuffer;

  // WavDest
  HR := CoCreateInstance(CLSID_WavDest, nil, CLSCTX_INPROC_SERVER, IID_IBaseFilter, FWavDest);
  if Failed(HR) then exit;

  // FileWriter
  HR := CoCreateInstance(CLSID_FileWriter, nil, CLSCTX_INPROC_SERVER, IID_IBaseFilter, FFileWriter);
  if Failed(HR) then exit;

  HR := (FFileWriter as IFileSinkFilter2).SetMode(DWORD(AM_FILE_OVERWRITE));
  if Failed(HR) then exit;

  // NullRenderer
  HR := CoCreateInstance(CLSID_NullRenderer, nil, CLSCTX_INPROC_SERVER, IID_IBaseFilter, FNullRenderer);
  if Failed(HR) then exit;

  FVolume := FFilterGraph.Volume;
  FMute   := FFilterGraph.Volume <= 0;
end;

destructor TAudioRecordControl.Destroy;
var
  I: Integer;
  VUMeterCallback: PVUMeterCallbackFunc;
  PWndHandler: PWindowMessage;
begin
  for I := FVUMeterEventHandlers.Count - 1 downto 0 do
  begin
//    VUMeterCallback := FVUMeterEventHandlers[I];
//    VUMeterCallback := nil;
  end;
  FVUMeterEventHandlers.Clear;
  FreeAndNil(FVUMeterEventHandlers);

  for I := FVUMeterWindowsHandlers.Count - 1 downto 0 do
  begin
    PWndHandler := PWindowMessage(FVUMeterWindowsHandlers[I]);
    Dispose(PWndHandler);
  end;
  FVUMeterWindowsHandlers.Clear;
  FreeAndNil(FVUMeterWindowsHandlers);

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FreeAndNil(FSampleGrabber);
  FreeAndNil(FAudioCapture);
  FNullRenderer := nil;
  FFileWriter := nil;
  FWavDest := nil;
  FreeAndNil(FFilterGraph);

  inherited Destroy;
end;

function TAudioRecordControl.ApplyRecordProperty(AChannel: Word; ASamplesPerSec: Cardinal; ABitsPerSample: Word): HRESULT;
var
  StreamConfig: IAMStreamConfig;
  PMediaType: PAMMediaType;
  PWaveFormat: PWaveFormatEx;
begin
  Result := E_FAIL;

  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  // Audio Mediatype Setting
  with FFilterGraph as ICaptureGraphBuilder2 do
  begin
    // now streamConfig
    Result := FindInterface(@PIN_CATEGORY_CAPTURE, @MEDIATYPE_AUDIO, FAudioCapture as IBaseFilter,
                            IID_IAMStreamConfig, StreamConfig);
    // default capture format
    if (StreamConfig <> nil) and (StreamConfig.GetFormat(PMediaType) = S_OK) then
    begin
      if IsEqualGUID(PMediaType^.formattype, FORMAT_WaveFormatEx) then
      begin
        PMediaType^.subtype := MEDIASUBTYPE_PCM;
        PWaveFormat := PMediaType^.pbFormat;
        with PWaveFormat^ do
        begin
          wFormatTag  := WAVE_FORMAT_PCM;
          nChannels   := FAudioChannels;
          nSamplesPerSec := FAudioSamplesPerSec;
          wBitsPerSample := FAudioBitsPerSample;
          nBlockAlign := (wBitsPerSample div 8) * nChannels;
          nAvgBytesPerSec := nSamplesPerSec * nBlockAlign;
          cbSize := 0;
        end;
        Result := StreamConfig.SetFormat(PMediaType^);
//        ShowMessage(IntToStr(Result));
      end;
      StreamConfig := nil;
    end;
  end;
end;

function TAudioRecordControl.CaptureFile(AFileName: String): HRESULT;
var
  AudioOutPin: IPin;
  pBufferNegotiation: IAMBufferNegotiation;
  AudioInLatency: Integer;
  Ap: TAllocatorProperties;
  WavDestOutPin: IPin;
  FileWriterInPin: IPin;
begin
	ResetArrays;

	FSampleStart     := -1;
	FIsBufferDiscont := True;
	FCounted         := 0;

  Set_Mute(FMute);
  Set_Volume(FVolume);

  Result := ApplyRecordProperty(FAudioChannels, FAudioSamplesPerSec, FAudioBitsPerSample);
  if Failed(Result) then exit;

  Result := FindPinOnFilter(FAudioCapture.Filter, PINDIR_OUTPUT, AudioOutPin);
  if Failed(Result) then exit;

  try
    Result := AudioOutPin.QueryInterface(IID_IAMBufferNegotiation, pBufferNegotiation);
    if Succeeded(Result) then
    begin
      pBufferNegotiation.GetAllocatorProperties(Ap);
      Ap.cbBuffer := Trunc(FAudioSamplesPerSec * FAudioChannels * 0.05);
      pBufferNegotiation.SuggestAllocatorProperties(Ap);
      pBufferNegotiation := nil;
    end;

    // WavDest
    Result := FFilterGraph.FilterGraph.AddFilter(FWavDest, 'WavDest');
    if Failed(Result) then exit;

    // FileWriter
    Result := FFilterGraph.FilterGraph.AddFilter(FFileWriter, 'FileWriter');
    if Failed(Result) then exit;

    Result := (FFileWriter as IFileSinkFilter2).SetFileName(StringToOleStr(AFileName), nil);
    if Failed(Result) then exit;

    // Render Stream Capture
    Result := FFilterGraph.RenderStream(@PIN_CATEGORY_CAPTURE, @MEDIATYPE_Audio, FAudioCapture.Filter, FSampleGrabber.Filter, FWavDest);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FWavDest, PINDIR_OUTPUT, WavDestOutPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FFileWriter, PINDIR_INPUT, FileWriterInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(WavDestOutPin, FileWriterInPin);
    if Failed(Result) then exit;

    FSampleGrabber.SampleGrabber.GetConnectedMediaType(FSampleGrabberMediaType);
  finally
    AudioOutPin     := nil;
    WavDestOutPin   := nil;
    FileWriterInPin := nil;
  end;
end;

function TAudioRecordControl.CaptureNoFile: HRESULT;
var
  AudioOutPin: IPin;
  pBufferNegotiation: IAMBufferNegotiation;
  AudioInLatency: Integer;
  Ap: TAllocatorProperties;
begin
	ResetArrays;

	FSampleStart     := -1;
	FIsBufferDiscont := True;
	FCounted         := 0;

  Set_Mute(FMute);
  Set_Volume(FVolume);

  Result := ApplyRecordProperty(FAudioChannels, FAudioSamplesPerSec, FAudioBitsPerSample);
  if Failed(Result) then exit;

  Result := FindPinOnFilter(FAudioCapture.Filter, PINDIR_OUTPUT, AudioOutPin);
  if Failed(Result) then exit;

  try
    Result := AudioOutPin.QueryInterface(IID_IAMBufferNegotiation, pBufferNegotiation);
    if Succeeded(Result) then
    begin
      pBufferNegotiation.GetAllocatorProperties(Ap);
      Ap.cbBuffer := Trunc(FAudioSamplesPerSec * FAudioChannels * 0.05);
      pBufferNegotiation.SuggestAllocatorProperties(Ap);
      pBufferNegotiation := nil;
    end;

    // NullRenderer
    Result := FFilterGraph.FilterGraph.AddFilter(FNullRenderer, 'NullRenderer');
    if Failed(Result) then exit;

    // Render Stream Capture
    Result := FFilterGraph.RenderStream(@PIN_CATEGORY_CAPTURE, @MEDIATYPE_Audio, FAudioCapture.Filter, FSampleGrabber.Filter, FNullRenderer);
    if Failed(Result) then exit;

    FSampleGrabber.SampleGrabber.GetConnectedMediaType(FSampleGrabberMediaType);
  finally
    AudioOutPin := nil;
  end;
end;

function TAudioRecordControl.FillVUMeterSample(out Sample: TVUMeterSample): HRESULT;
var
  FullScale, FullScaleDB: Double;
  C: Integer;
  Level, LevelDB: Double;
begin
  ZeroMemory(@Sample, SizeOf(TVUMeterSample));

  Sample.Count := FChannelCount;
  Sample.Start := FSampleStart;
  Sample.Stop  := Sample.Start + FVUMeterPeriod * FCounted / FToCount;

  FullScale   := Int64(1) shl FBitsPerSample;
  FullScaleDB := 6.02 * FBitsPerSample;

  Sample.FullScale   := FullScale;
  Sample.FullScaleDB := FullScaleDB;

  for C := FChannelCount to MAX_CHANNELS - 1 do
  begin
		Sample.RMSLevel[C]    := -FullScale;
		Sample.RMSLevelDB[C]  := -FullScaleDB;
		Sample.PeakLevel[C]   := -FullScale;
		Sample.PeakLevelDB[C] := -FullScaleDB;
  end;

  for C := 0 to FChannelCount - 1 do
  begin
    // RMS level
 		Sample.RMSLevel[c] := Sqrt(FSum[C] / FCounted);
    Level   := -FullScale;
    LevelDB := -FullScaleDB;

    if (Sample.RMSLevel[C] > 0) then
    begin
      Level := Sample.RMSLevel[C];

      LevelDB := Log10($7FFF / Sample.RMSLevelDB[C]) * 20;
      if (LevelDB <> 0) then LevelDB := -LevelDB;
    end;
    Sample.RMSLevel[C]   := Level;
    Sample.RMSLevelDB[C] := LevelDB;

    // peak level
    Level   := -FullScale;
    LevelDB := -FullScaleDB;
    if (FPeak[C] > 0) then
    begin
      Level := FPeak[C];

      LevelDB := Log10($7FFF / FPeak[C]) * 20;
      if (LevelDB <> 0) then LevelDB := -LevelDB;
    end;
    Sample.PeakLevel[C]   := Level;
    Sample.PeakLevelDB[C] := LevelDB;

    //now clipping array
    Sample.IsClipped[C] := Byte(False);
    if (FClipMax[C] > 3) then
      Sample.IsClipped[C] := Byte(True);
  end;

	Result := S_OK;
end;

procedure TAudioRecordControl.ResetArrays;
var
  I: Integer;
begin
  for I := 0 to MAX_CHANNELS - 1 do
  begin
    FSum[I] 		:= 0;
    FPeak[I] 		:= 0;
    FClipCur[I] := 0;
    FClipMax[I] := 0;
  end;
	FCounted := 0;
	FIsBufferDiscont := False;
end;

procedure TAudioRecordControl.SampleGrabberBuffer(sender: TObject;
  SampleTime: Double; pBuffer: Pointer; BufferLen: Integer);
var
  P: PByte;
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  Samples, Absoluter: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  BytesPerSample: Integer;
  Sample: TVUMeterSample;

  I, C, J, N: Integer;
  X: Int64;
  HR: HRESULT;

  WinHandler: TWindowMessage;
  VUMeterCallback: TVUMeterCallbackFunc;
  PSample: PVUMeterSample;
begin
  if IsEqualGUID(FSampleGrabberMediaType.majortype, MEDIATYPE_Audio) then
  begin
    if (IsEqualGUID(FSampleGrabberMediaType.formattype, FORMAT_WaveFormatEx) and
       (FSampleGrabberMediaType.cbFormat > 0) and Assigned(FSampleGrabberMediaType.pbFormat)) then
    begin
      PWfx := FSampleGrabberMediaType.pbFormat;

      FBitsPerSample := PWfx^.wBitsPerSample;
      FValidBitsPerSample := FBitsPerSample;
      if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
      begin
        PWfxExt := FSampleGrabberMediaType.pbFormat;
        FValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
      end;
      BytesPerSample := FValidBitsperSample div 8;

      if not (FValidBitsPerSample in [8, 16, 20, 24, 32]) then
      begin
        exit;
      end;

      // reset arrays if need
      if (FChannelCount <> PWfx^.nChannels) then
      begin
        FChannelCount := PWfx^.nChannels;
		    FIsBufferDiscont := True;
      end;

	    FToCount := Trunc(FVUMeterPeriod * PWfx^.nSamplesPerSec);

      Samples := BufferLen div PWfx^.nBlockAlign;
      UnsignedRange := 1 shl FValidBitsPerSample;
      MaxAvailableSignedValue := UnsignedRange div 2 - 1;

      for I := 0 to Samples - 1 do
      begin
        if (FSampleStart < 0.9) then
          FSampleStart := SampleTime + (I / PWfx^.nSamplesPerSec);

        for C := 0 to FChannelCount - 1 do
        begin
          X := 0;
          if (FValidBitsPerSample = 8) and (FBitsperSample = 8) then
          begin
            X := PByte(pBuffer)^;
            Inc(PByte(pBuffer));
          end
          else if (FValidBitsPerSample <= 64) and (FBitsperSample <= 64) then
          begin
            for J := 0 to BytesPerSample - 1do
            begin
              X := X + PByte(pBuffer)^ shl (J * 8);
              Inc(PByte(pBuffer));
            end;
            if (FBitsperSample > FValidBitsperSample) then
            begin
              // shift padded bits
              X := X shr (FBitsperSample - FValidBitsperSample);
            end;
          end;

          // restore twos-complement arithmetics
          if (X > MaxAvailableSignedValue) then
            X := UnsignedRange - X;
          X := Abs(X);

    //      Inc(FSum[C], X * X);
          FSum[C] := FSum[C] + X * X;

          if (X >= MaxAvailableSignedValue) then
            Inc(FClipCur[C])
          else if (FClipCur[C] <> 0) then
          begin
            if (FClipMax[C] < FClipCur[C]) then
              FClipMax[C] := FClipCur[C];
            FClipCur[C] := 0;
          end;

          if (X > FPeak[C]) then
            FPeak[C] := X;

          HR := FillVUMeterSample(Sample);
          if Failed(HR) then exit;
//          FVUMeterSample := Sample;
        end;

        Inc(FCounted);
        if (FCounted >= FToCount) then
        begin
          HR := FillVUMeterSample(Sample);
          if Failed(HR) then exit;

          CopyMemory(@FVUMeterSample, @Sample, SizeOf(TVUMeterSample));
//          FVUMeterSample := Sample;

          for N := 0 to FVUMeterWindowsHandlers.Count - 1 do
          begin
            WinHandler.hWnd := PWindowMessage(FVUMeterWindowsHandlers[N])^.hWnd;
            WinHandler.uMsg := PWindowMessage(FVUMeterWindowsHandlers[N])^.uMsg;
            PostMessage(WinHandler.hWnd, WinHandler.uMsg, 0, 0);
          end;

          // interface handlers
          for N := 0 to FVUMeterEventHandlers.Count - 1 do
          begin
            @VUMeterCallback := FVUMeterEventHandlers[N];
            if Assigned(VUMeterCallback) then
            begin
              VUMeterCallback(@FVUMeterSample);
            end;
          end;

          ResetArrays;
          FSampleStart := -1;
        end;
      end;
    end;
  end;
end;

function TAudioRecordControl.Get_AudioCaptureNum: Integer;
begin
  Result := FAudioCaptureNum;
end;

procedure TAudioRecordControl.Set_AudioCaptureNum(Value: Integer);
begin
  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Value < 0 then exit;
  if Value > FAudioCaptureEnum.CountFilters - 1 then exit;

  FAudioCapture.BaseFilter.Moniker := FAudioCaptureEnum.GetMoniker(Value);
  if FAudioCapture.BaseFilter.Moniker = nil then exit;

  FAudioCaptureNum  := Value;
  FAudioCaptureName := FAudioCaptureEnum.Filters[Value].FriendlyName;
end;

function TAudioRecordControl.Get_AudioCaptureName: WideString;
begin
  Result := FAudioCaptureName;
end;

procedure TAudioRecordControl.Set_AudioCaptureName(const Value: WideString);
var
  I: Integer;
begin
  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Value = '' then exit;

  for I := 0 to FAudioCaptureEnum.CountFilters - 1 do
  begin
    if (FAudioCaptureEnum.Filters[I].FriendlyName = ShortString(Value)) then
    begin
      FAudioCapture.BaseFilter.Moniker := FAudioCaptureEnum.GetMoniker(I);
      if FAudioCapture.BaseFilter.Moniker = nil then exit;

      FAudioCaptureName := Value;
      FAudioCaptureNum  := I;
      break;
    end;
  end;
end;

function TAudioRecordControl.Get_CurrentTC: WideString;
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

procedure TAudioRecordControl.Set_CurrentTC(const Value: WideString);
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

function TAudioRecordControl.Get_DurationTC: WideString;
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

function TAudioRecordControl.Get_Volume: Integer;
begin
  Result := FVolume;
end;

procedure TAudioRecordControl.Set_Volume(Value: Integer);
var
  HR: HRESULT;
  AudioInPin: IPin;
  AudioInputMixer: IAMAudioInputMixer;
begin
  FVolume := Value;

  try
    HR := FindPinOnFilter(FAudioCapture.Filter, PINDIR_INPUT, AudioInPin);
    if Failed(HR) then exit;

    HR := AudioInPin.QueryInterface(IID_IAMAudioInputMixer, AudioInputMixer);
    if Failed(HR) then exit;

    HR := AudioInputMixer.put_MixLevel(FVolume / 100);
    if Failed(HR) then exit;
  finally
    AudioInPin := nil;
    AudioInputMixer := nil;
  end;
end;

function TAudioRecordControl.Get_Mute: WordBool;
begin
  Result := FMute;
end;

procedure TAudioRecordControl.Set_Mute(Value: WordBool);
var
  HR: HRESULT;
  AudioInPin: IPin;
  AudioInputMixer: IAMAudioInputMixer;
begin
  FMute := Value;

  try
    HR := FindPinOnFilter(FAudioCapture.Filter, PINDIR_INPUT, AudioInPin);
    if Failed(HR) then exit;

    HR := AudioInPin.QueryInterface(IID_IAMAudioInputMixer, AudioInputMixer);
    if Failed(HR) then exit;

    HR := AudioInputMixer.put_Enable(not FMute);
    if Failed(HR) then exit;
  finally
    AudioInPin := nil;
    AudioInputMixer := nil;
  end;
end;

function TAudioRecordControl.Get_VUMeterPeriod: Double;
begin
  Result := FVUMeterPeriod;
end;

procedure TAudioRecordControl.Set_VUMeterPeriod(Value: Double);
begin
  FVUMeterPeriod := Value;
end;

function TAudioRecordControl.Get_VUMeterLastSample: OleVariant;
begin
  Result := SampleToVariant(FVUMeterSample, SizeOf(TVUMeterSample));
end;

procedure TAudioRecordControl.RecordCue(const FileName: WideString);
var
  HR: HRESULT;
begin
  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  HR := CaptureFile(FileName);
  if Failed(HR) then exit;

  FRecordDurationPos := 0;
end;

procedure TAudioRecordControl.RecordCueWithDurationTC(const FileName: WideString; const DurationTC: WideString);
var
  HR: HRESULT;
  MediaSeeking: IMediaSeeking;
  Start, Stop, Dur: Int64;
begin
  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  HR := CaptureFile(FileName);
  if Failed(HR) then exit;

  try
    HR := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(HR) then exit;

    Dur := TimecodeToReferenceTime(String(DurationTC));

    HR  := MediaSeeking.GetCurrentPosition(Start);
    if Failed(HR) then exit;
    Stop   := Start + Dur;

    HR := FFilterGraph.ControlStream(@PIN_CATEGORY_CAPTURE, nil, nil, @Start, @Stop, 1, 2);
    if Failed(HR) then exit;

    FRecordDurationPos := Dur;
  finally
    MediaSeeking := nil;
  end;
end;

procedure TAudioRecordControl.RecordCueWithNoFile;
var
  HR: HRESULT;
begin
  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  HR := CaptureNoFile;
  if Failed(HR) then exit;

  FRecordDurationPos := 0;
end;

procedure TAudioRecordControl.SetRecordProperty(Channels, SamplesPerSec, BitsPerSample: Integer);
begin
  FAudioChannels := Channels;
  FAudioSamplesPerSec := SamplesPerSec;
  FAudioBitsPerSample := BitsPerSample;
end;

procedure TAudioRecordControl.SetVUMeterWinMsg(Window: Integer; Message: Integer);
var
  PNewHandler: PWindowMessage;
begin
  Assert(FVUMeterWindowsHandlers <> nil);
  PNewHandler := New(PWindowMessage);
  PNewHandler^.hWnd := HWND(Window);
  PNewHandler^.uMsg := Message;
  FVUMeterWindowsHandlers.Add(PNewHandler);
end;

procedure TAudioRecordControl.SetVUMeterCallback(CallbackFunc: OleVariant);
begin
  Assert(FVUMeterEventHandlers <> nil);
  FVUMeterEventHandlers.Add(TVarData(CallbackFunc).VPointer);
end;

procedure TAudioRecordControl.Rec;
begin
  FFilterGraph.Play;
end;

procedure TAudioRecordControl.Pause;
begin
  FFilterGraph.Pause;
end;

procedure TAudioRecordControl.Stop;
begin
  FFilterGraph.Stop;
end;

initialization
  TAutoObjectFactory.Create(ComServer, TAudioPlayControl, Class_AudioPlayControl,
    ciMultiInstance, tmApartment);
  TAutoObjectFactory.Create(ComServer, TAudioRecordControl, Class_AudioRecordControl,
    ciMultiInstance, tmApartment);
end.
