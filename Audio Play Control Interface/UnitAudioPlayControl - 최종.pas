{$DEFINE PERF}       // Show Performace Counter
unit UnitAudioPlayControl;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, Vcl.Graphics, Vcl.Forms, Vcl.Dialogs, ComObj, MMSystem,
  WMTools, WMBaseClass, WMUtils, UnitVUMeterConsts;

const
  CLSID_AudioPlayControl: TGUID = '{72793810-9680-4E1A-AD8C-1297CFA85164}';
  IID_AudioPlayControl: TGUID = '{CF130D25-4AB4-4696-8715-F4A55C79338B}';

type
  TVUMeterCallbackFunc = procedure(Sample: TVUMeterSample) of object;
  PVUMeterCallbackFunc = ^TVUMeterCallbackFunc;

  TVUMeterCallback = class;

  IAudioPlayControl = interface(IunKnown)
  ['{CF130D25-4AB4-4696-8715-F4A55C79338B}']
    function SetAudioRenderNum(Num: Integer): HRESULT; stdcall;
    function GetAudioRenderNum(out Num: Integer): HRESULT; stdcall;
    function PlayCue(FileName: PChar): HRESULT; stdcall;
    function PlayCueWithStartTC(FileName: PChar; StartTC: PChar): HRESULT; stdcall;
    function PlayCueWithMuteTC(FileName: PChar; LimitDecibel: Integer): HRESULT; stdcall;
    function Play: HRESULT; stdcall;
    function Pause: HRESULT; stdcall;
    function Stop: HRESULT; stdcall;
    function SetPosition(TC: PChar): HRESULT; stdcall;
    function GetPosition(out TC: PChar): HRESULT; stdcall;
    function GetDuration(out TC: PChar): HRESULT; stdcall;
    function SetVUMeterPeriod(Period: Double): HRESULT; stdcall;
    function GetVUMeterPeriod(out Period: Double): HRESULT; stdcall;
    function GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT; stdcall;
    function SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT; stdcall;
  end;

  // TAudioPlayControl class
  TAudioPlayControl = class(TComObject, IAudioPlayControl)
  private
    FAudioRenderEnum: TSysDevEnum;
    FAudioRenderNum: Integer;

    FFilterGraph: TWMFilterGraph;

    FVUMeterDecoder: IBaseFilter;
    FVUMeterRenderer: IBaseFilter;

    FAudioRender: TWMFilter;
    FPlayStartPos: Int64;

    FVUMeterCallback: TVUMeterCallback;

    function TimecodeToReferenceTime(ATC: String): Int64;
    function ReferenceTimeToTimecode(ARefTime: Int64): String;

    function GetWaveData(FileName: String): Pointer;
    function GetMutePosition(AFileName: String; ALimitDecibel: Integer): Int64;

    function RenderFile(AFileName: String): HRESULT;
  public
    destructor Destroy; override;
    procedure Initialize; override;

	  //	Control interface methods
    function SetAudioRenderNum(Num: Integer): HRESULT; virtual; stdcall;
    function GetAudioRenderNum(out Num: Integer): HRESULT; virtual; stdcall;
    function PlayCue(FileName: PChar): HRESULT; virtual; stdcall;
    function PlayCueWithStartTC(FileName: PChar; StartTC: PChar): HRESULT; virtual; stdcall;
    function PlayCueWithMuteTC(FileName: PChar; LimitDecibel: Integer): HRESULT; virtual; stdcall;
    function Play: HRESULT; virtual; stdcall;
    function Pause: HRESULT; virtual; stdcall;
    function Stop: HRESULT; virtual; stdcall;
    function SetPosition(TC: PChar): HRESULT; virtual; stdcall;
    function GetPosition(out TC: PChar): HRESULT; virtual; stdcall;
    function GetDuration(out TC: PChar): HRESULT; virtual; stdcall;
    function SetVUMeterPeriod(Period: Double): HRESULT; virtual; stdcall;
    function GetVUMeterPeriod(out Period: Double): HRESULT; virtual; stdcall;
    function GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT; virtual; stdcall;
    function SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT; virtual; stdcall;
    function SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT; virtual; stdcall;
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

implementation

uses ComServ, Math;

{ TAudioPlayControl }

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

procedure TAudioPlayControl.Initialize;
var
  I: Integer;
  HR: HRESULT;
  A: IGMSVUMeterRenderer;
begin
  inherited;

  FAudioRenderEnum := TSysDevEnum.Create(CLSID_AudioRendererCategory);
//  for I := 0 to FAudioRenderEnum.CountFilters -1 do
//    ShowMessage(FAudioRenderEnum.Filters[I].FriendlyName);
  FAudioRenderNum  := -1;

  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmNormal;
  FFilterGraph.GraphEdit := True;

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
end;

function TAudioPlayControl.TimecodeToReferenceTime(ATC: String): Int64;
var
  HH, MI, SS, MS: Integer;
begin
  Result := 0;
  if Length(ATC) < 12 then exit;

  try
    HH := StrToInt(Copy(ATC, 1, 2));
    MI := StrToInt(Copy(ATC, 4, 2));
    SS := StrToInt(Copy(ATC, 7, 2));
    MS := StrToInt(Copy(ATC, 10, 3));

    Result := ((HH * 3600000) + (MI * 60000) + (SS * 1000) + MS) * 10000;
  except
    Result := 0;
  end;
end;

function TAudioPlayControl.ReferenceTimeToTimecode(ARefTime: Int64): String;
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

function TAudioPlayControl.GetWaveData(FileName: String): Pointer;
var
  WaveFileFormat: TWaveFormatEx;
  WaveDuration: Double;

  NewAttributes: Word;
  H: HMMIO;
  MR: MMResult;
  ParentChunk, ChildChunk: MMCKINFO; //parent chunk information
  FormatData, Data: Pointer;
  FormatSize, DataSize: Integer;

  function ReadWaveData(APData: Pointer; AChannel, ABlock: Integer): Double;
  var
    PX8: PByte;
    PX16: PSmallInt;
    PX24: PInt24;
    PX32: PInteger;
    PX64: PDouble;
  begin
    Result := 0;
    // APData : DATAchunk의 어드레스
    if APData = nil then exit;

    case WaveFileFormat.wBitsPerSample of
      8:
        begin
//            Result := (Byte(APData[ABlock * FWaveFileFormat.nChannels + AChannel]) - $80) shl 8
          PX8 := PByte(APData);
          Inc(PX8, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := (PX8^ - $80) shl 24;
        end;
      16:
        begin
          PX16 := PSmallInt(APData);
          Inc(PX16, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := PX16^ shl 16;
        end;
      24:
        begin
          PX24 := PInt24(APData);
          Inc(PX24, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := Abs(((PX24^.vtSmallInt shl 16) + (PX24^.vtShortInt)) / $7FFFFF);
        end;
      32:
        begin
          PX32 := PInteger(APData);
          Inc(PX32, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := PX32^;
        end;
       64:
        begin
          PX64 := PDouble(APData);
          Inc(PX64, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := PX64^;
        end;
      else Result := 0;
    end;

//    if Result > $7FFF then Result := $7FFF;
//    if Result < -$8000 then Result := -$8000;
  end;

  procedure SetWaveData(APData: Pointer);
  var
    I, J: Integer;
    X: Double;
    SamplesPerBlock: Integer;
  begin
//    with FMediaProperty do
    begin
//      SetLength(FWaveData, FWaveFileFormat.nChannels);
      if WaveFileFormat.nBlockAlign <> 0 then
      begin
        WaveDuration := DataSize / (WaveFileFormat.wBitsPerSample * WaveFileFormat.nChannels * WaveFileFormat.nSamplesPerSec / 8);
        SamplesPerBlock := Round(DataSize / WaveFileFormat.nBlockAlign);
        for I := 0 to WaveFileFormat.nChannels - 1 do
        begin
          for J := 0 to SamplesPerBlock - 1 do
          begin
            X := ReadWaveData(APData, I, J);
          end;
        end;
      end
      else SamplesPerBlock := 0;

{      for i:=0 to ch do
        with FPaintGraph[0] do
        begin
          WaveData := FWaveViewBuf[i];
          DrawGraph;
          Repaint;
        end; }
    end;
  end;

begin
  Result := nil;

  // RIFF 파일을 연다.
  H := mmioOpen(PChar(FileName), nil, MMIO_READ or MMIO_ALLOCBUF);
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

      CopyMemory(@WaveFileFormat, FormatData, FormatSize);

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
      GetMem(Result, DataSize);
      try
    //    a := mmioRead(H, FData, DataSize);
    //    ShowMessage(IntToStr(a));
        if (mmioRead(H, Result, DataSize) <> DataSize) then
        begin
    //      MessageDlg('Error reading data chunk.', mtError, [mbOK], 0);
          exit;
        end;

        SetWaveData(Result);

  {      SetLength(FWaveDataBuf, FMediaProperty.WaveFileFormat.nChannels);
        GetMem(FMediaProperty.FWaveData
        CopyMemory(@FMediaProperty.FWaveData, Data, DataSize); }
      finally
  //      FreeMem(Data);
      end;

    finally
      FreeMem(FormatData);
    end;
  finally
    mmioClose(H, 0);
  end;
end;

function TAudioPlayControl.GetMutePosition(AFileName: String; ALimitDecibel: Integer): Int64;
var
  WaveFileFormat: TWaveFormatEx;
  WaveDuration: Double;
  PWaveData: Pointer;

  H: HMMIO;
  MR: MMResult;
  ParentChunk, ChildChunk: MMCKINFO; // parent chunk information
  FormatData, Data: Pointer;
  FormatSize, DataSize: Integer;

  function ReadWaveData(APData: Pointer; ABlock, AChannel: Integer): Double;
  var
    PX8: PByte;
    PX16: PSmallInt;
    PX24: PInt24;
    PX32: PInteger;
    PX64: PDouble;
  begin
    Result := 0;
    // APData : DATAchunk의 어드레스
    if APData = nil then exit;

    case WaveFileFormat.wBitsPerSample of
      8:
        begin
//            Result := (Byte(APData[ABlock * FWaveFileFormat.nChannels + AChannel]) - $80) shl 8
          PX8 := PByte(APData);
          Inc(PX8, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := Abs(PX8^ - $80) / MAXCHAR;
        end;
      16:
        begin
          PX16 := PSmallInt(APData);
          Inc(PX16, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := Abs(PX16^) / MAXSHORT;
        end;
      24:
        begin
          PX24 := PInt24(APData);
          Inc(PX24, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := (Abs(PX24^.vtSmallInt shl 16) + Abs(PX24^.vtShortInt)) / $7FFFFF;
        end;
      32:
        begin
          PX32 := PInteger(APData);
          Inc(PX32, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := Abs(PX32^) / MAXLONG;
        end;
       64:
        begin
          PX64 := PDouble(APData);
          Inc(PX64, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := Abs(PX64^) / MaxDouble;
        end;
      else Result := 0;
    end;

//    if Result > $7FFF then Result := $7FFF;
//    if Result < -$8000 then Result := -$8000;
  end;

  function GetUnMutePosition(APData: Pointer): Int64;
  var
    I, J: Integer;
    X: Double;
    SamplesPerBlock: Integer;
    ReadSampleCount: Integer;
    ReadSampleTime: Double;
  begin
    Result := 0;
    if WaveFileFormat.nBlockAlign <> 0 then
    begin
      WaveDuration := DataSize / (WaveFileFormat.wBitsPerSample * WaveFileFormat.nChannels * WaveFileFormat.nSamplesPerSec / 8);
      SamplesPerBlock := Round(DataSize / WaveFileFormat.nBlockAlign);
      ReadSampleCount := 0;
      for I := 0 to SamplesPerBlock - 1 do
      begin
        Inc(ReadSampleCount);//, WaveFileFormat.wBitsPerSample);
        for J := 0 to WaveFileFormat.nChannels - 1 do
        begin

          X := ReadWaveData(APData, I, J);
//            ShowMessage(FloatToStr(X));

          if X = 0 then Continue;

          X := 20 * Log10(X);

          if (X > ALimitDecibel) then
          begin
//            ShowMessage(IntToStr(Result));
            exit;
          end;
          ReadSampleTime := ReadSampleCount / WaveFileFormat.nSamplesPerSec;
          Result := Trunc(ReadSampleTime * 10000000);
        end;
      end;
    end
    else SamplesPerBlock := 0;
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

      CopyMemory(@WaveFileFormat, FormatData, FormatSize);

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

function TAudioPlayControl.RenderFile(AFileName: String): HRESULT;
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

function TAudioPlayControl.SetAudioRenderNum(Num: Integer): HRESULT;
begin
  Result := E_FAIL;

  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Num < 0 then exit;
  if Num > FAudioRenderEnum.CountFilters - 1 then exit;

  FAudioRender.BaseFilter.Moniker := FAudioRenderEnum.GetMoniker(Num);
  if FAudioRender.BaseFilter.Moniker = nil then exit;

  FAudioRenderNum := Num;
  Result := S_OK;
end;

function TAudioPlayControl.GetAudioRenderNum(out Num: Integer): HRESULT;
begin
  Num := FAudioRenderNum;
  Result := S_OK;
end;

function TAudioPlayControl.PlayCue(FileName: PChar): HRESULT;
var
  F: String;
  PMediaType: PAMMediaType;
  PVideoHeader: PVideoInfoHeader;
  PWaveFormat: PWaveFormatEx;
begin
  Result := E_FAIL;

  F := String(FileName);
  if not FileExists(F) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  Result := RenderFile(FileName);
  if Failed(Result) then exit;

  FPlayStartPos := 0;
end;

function TAudioPlayControl.PlayCueWithStartTC(FileName: PChar; StartTC: PChar): HRESULT;
var
  F: String;
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  Result := E_FAIL;

  F := String(FileName);
  if not FileExists(F) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  Result := RenderFile(FileName);
  if Failed(Result) then exit;

  try
    Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(Result) then exit;

    Pos := TimecodeToReferenceTime(String(StartTC));
    Result := MediaSeeking.SetPositions(Pos, AM_SEEKING_AbsolutePositioning,
                                        Pos, AM_SEEKING_NoPositioning);
    FPlayStartPos := Pos;
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioPlayControl.PlayCueWithMuteTC(FileName: PChar; LimitDecibel: Integer): HRESULT;
var
  F: String;
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  Result := E_FAIL;

  F := String(FileName);
  if not FileExists(F) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  Result := RenderFile(FileName);
  if Failed(Result) then exit;

  try
    Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(Result) then exit;

    Pos := GetMutePosition(FileName, LimitDecibel);
    Result := MediaSeeking.SetPositions(Pos, AM_SEEKING_AbsolutePositioning,
                                        Pos, AM_SEEKING_NoPositioning);
    FPlayStartPos := Pos;
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioPlayControl.Play: HRESULT;
begin
  Result := E_FAIL;
  if FFilterGraph.Play then Result := S_OK;
end;

function TAudioPlayControl.Pause: HRESULT;
begin
  Result := E_FAIL;
  if FFilterGraph.Pause then Result := S_OK;
end;

function TAudioPlayControl.Stop: HRESULT;
var
  MediaSeeking: IMediaSeeking;
begin
  Result := E_FAIL;
  if FFilterGraph.Stop then
  begin
    try
      Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
      if Failed(Result) then exit;

      Result := MediaSeeking.SetPositions(FPlayStartPos, AM_SEEKING_AbsolutePositioning,
                                          FPlayStartPos, AM_SEEKING_NoPositioning);
    finally
      MediaSeeking := nil;
    end;
  end;
end;

function TAudioPlayControl.SetPosition(TC: PChar): HRESULT;
var
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  try
    Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(Result) then exit;

    Pos := TimecodeToReferenceTime(String(TC));
    Result := MediaSeeking.SetPositions(Pos, AM_SEEKING_AbsolutePositioning,
                                        Pos, AM_SEEKING_NoPositioning);
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioPlayControl.GetPosition(out TC: PChar): HRESULT;
var
  MediaSeeking: IMediaSeeking;
  Pos: Int64;
begin
  try
    Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(Result) then exit;

    Result := MediaSeeking.GetCurrentPosition(Pos);
    TC := PChar(ReferenceTimeToTimecode(Pos));
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioPlayControl.GetDuration(out TC: PChar): HRESULT;
var
  MediaSeeking: IMediaSeeking;
  Dur: Int64;
begin
  try
    Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(Result) then exit;

    Result := MediaSeeking.GetDuration(Dur);
    TC := PChar(ReferenceTimeToTimecode(Dur));
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioPlayControl.SetVUMeterPeriod(Period: Double): HRESULT;
var
  Decoder: IGMSVUMeterDecoder;
begin
  Result := E_FAIL;
  if FVUMeterDecoder <> nil then
  begin
    Result := FVUMeterDecoder.QueryInterface(IID_IGMSVUMeterDecoder, Decoder);
    if Failed(Result) then exit;

    try
      Result := Decoder.SetPeriod(Period);
    finally
      Decoder := nil;
    end;
  end;
end;

function TAudioPlayControl.GetVUMeterPeriod(out Period: Double): HRESULT;
var
  Decoder: IGMSVUMeterDecoder;
begin
  Result := E_FAIL;
  if FVUMeterDecoder <> nil then
  begin
    Result := FVUMeterDecoder.QueryInterface(IID_IGMSVUMeterDecoder, Decoder);
    if Failed(Result) then exit;

    try
      Result := Decoder.GetPeriod(Period);
    finally
      Decoder := nil;
    end;
  end;
end;

function TAudioPlayControl.GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT;
var
  Renderer: IGMSVUMeterRenderer;
begin
  Result := E_FAIL;
  if FVUMeterRenderer <> nil then
  begin
    Result := FVUMeterRenderer.QueryInterface(IID_IGMSVUMeterRenderer, Renderer);
    if Failed(Result) then exit;

    try
      Result := Renderer.GetLastSample(Sample);
      if Failed(Result) then exit;
    finally
      Renderer := nil;
    end;
  end;
end;

function TAudioPlayControl.SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT;
var
  Renderer: IGMSVUMeterRenderer;
begin
  Result := E_FAIL;
  if FVUMeterRenderer <> nil then
  begin
    Result := FVUMeterRenderer.QueryInterface(IID_IGMSVUMeterRenderer, Renderer);
    if Failed(Result) then exit;

    try
      Result := Renderer.RegisterWinMessage(Window, Message);
      if Failed(Result) then exit;
    finally
      Renderer := nil;
    end;
  end;
end;

function TAudioPlayControl.SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT;
begin
  if FVUMeterCallback = nil then
    FVUMeterCallback := TVUMeterCallback.Create('VUMeter Callback', FVUMeterRenderer);

  @FVUMeterCallback.FVUMeterCallbackFunc := CallbackFunc;

  Result := S_OK;
end;

{ TVUMeterCallback }

constructor TVUMeterCallback.Create(Name: String; Unk: IUnknown);
var
  HR: HRESULT;
begin
  inherited Create(Name, Unk);

  HR := Unk.QueryInterface(IID_IGMSVUMeterRenderer, FVUMeterRenderer);
  if Failed(HR) then exit;
////
//  FVUMeterRenderer := Unk as IGMSVUMeterRenderer;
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
  if Assigned(FVUMeterCallbackFunc) then
    FVUMeterCallbackFunc(Sample);
  Result := S_OK;
end;

initialization
  TComObjectFactory.Create(ComServer, TAudioPlayControl, CLSID_AudioPlayControl,
                           'Audio Play Control', 'Geminisoft Audio Play Control Interface', ciMultiInstance, tmSingle);
end.
