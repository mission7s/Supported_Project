{$DEFINE PERF}       // Show Performace Counter
unit UnitAudioPlayControl;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, Vcl.Graphics, Vcl.Forms, Vcl.Dialogs, Vcl.Controls,
  Winapi.Messages, ComObj, MMSystem,
  WMTools, WMBaseClass, WMUtils, UnitVUMeterConsts;

const
  WM_VUMETER_CALLBACK = WM_USER + 2001;

type
  TVUMeterCallbackFunc = procedure(Sample: TVUMeterSample); stdcall;
  PVUMeterCallbackFunc = ^TVUMeterCallbackFunc;

  TVUMeterCallback = class(TBCUnknown, IGMSVUMeterRenderCallback)
  private
    FVUMeterRenderer: IGMSVUMeterRenderer;
    FVUMeterCallbackFunc: TVUMeterCallbackFunc;
  public
    constructor Create(Name: String; Unk: IUnknown); overload;
    destructor Destroy; override;

    function RenderSample(Sample: TVUMeterSample): HRESULT; virtual; stdcall;
  end;

const
  CLSID_AudioPlayControl: TGUID = '{72793810-9680-4E1A-AD8C-1297CFA85164}';
  IID_AudioPlayControl: TGUID = '{CF130D25-4AB4-4696-8715-F4A55C79338B}';

type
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

const
  CLSID_AudioRecordControl: TGUID = '{1063D2B3-0EC0-4DE7-9929-7FEE27C2C245}';
  IID_AudioRecordControl: TGUID = '{481B606F-C758-473F-8D94-624EB09BA590}';

type
  IAudioRecordControl = interface(IunKnown)
  ['{481B606F-C758-473F-8D94-624EB09BA590}']
    function SetAudioCaptureNum(Num: Integer): HRESULT; stdcall;
    function GetAudioCaptureNum(out Num: Integer): HRESULT; stdcall;
    function SetAudioCaptureProperty(Channels: Word; SamplesPerSec: Cardinal; BitsPerSample: Word): HRESULT; stdcall;
    function RecordCue(FileName: PChar): HRESULT; stdcall;
    function RecordCueWithDurationTC(FileName: PChar; DurationTC: PChar): HRESULT; stdcall;
    function Rec: HRESULT; stdcall;
    function Pause: HRESULT; stdcall;
    function Stop: HRESULT; stdcall;
    function GetPosition(out TC: PChar): HRESULT; stdcall;
    function GetDuration(out TC: PChar): HRESULT; stdcall;
    function SetVUMeterPeriod(Period: Double): HRESULT; stdcall;
    function GetVUMeterPeriod(out Period: Double): HRESULT; stdcall;
    function GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT; stdcall;
    function SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT; stdcall;
  end;

  TAudioInputVUMeterThread = class;

  // TAudioRecordControl class
  TAudioRecordControl = class(TComObject, IAudioRecordControl)
  private
    FAudioCaptureEnum: TSysDevEnum;
    FAudioCaptureNum: Integer;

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
    FAudioCapture: TWMFilter;
    FRecordDurationPos: Int64;

    FSum: array[0..MAX_CHANNELS - 1] of Double;
    FPeak: array[0..MAX_CHANNELS - 1] of Double;
    FClipCur: array[0..MAX_CHANNELS - 1] of Integer;
    FClipMax: array[0..MAX_CHANNELS - 1] of Integer;
    FChannelCount: Integer;
    FCounted: Integer;
    FToCount: Integer;
    FSampleStart: Double;
    FBitsPerSample: Integer;
    FValidBitsPerSample: Integer;
    FIsBufferDiscont: Boolean;

//    FVUMeterThread: TAudioInputVUMeterThread;

    function TimecodeToReferenceTime(ATC: String): Int64;
    function ReferenceTimeToTimecode(ARefTime: Int64): String;

    function CaptureProperty(AChannel: Word; ASamplesPerSec: Cardinal; ABitsPerSample: Word): HRESULT;
    function CaptureFile(AFileName: String): HRESULT;
    function FillVUMeterSample(out Sample: TVUMeterSample): HRESULT;

    procedure ResetArrays;

    procedure FilterGraphEvent(sender: TComponent; Event, Param1, Param2: Integer);
    procedure SampleGrabberBuffer(sender: TObject;
      SampleTime: Double; pBuffer: Pointer; BufferLen: Integer);
  public
    destructor Destroy; override;
    procedure Initialize; override;

	  //	Control interface methods
    function SetAudioCaptureNum(Num: Integer): HRESULT; virtual; stdcall;
    function GetAudioCaptureNum(out Num: Integer): HRESULT; virtual; stdcall;
    function SetAudioCaptureProperty(Channels: Word; SamplesPerSec: Cardinal; BitsPerSample: Word): HRESULT; virtual; stdcall;

    function RecordCue(FileName: PChar): HRESULT; virtual; stdcall;
    function RecordCueWithDurationTC(FileName: PChar; DurationTC: PChar): HRESULT; virtual; stdcall;
    function Rec: HRESULT; virtual; stdcall;
    function Pause: HRESULT; virtual; stdcall;
    function Stop: HRESULT; virtual; stdcall;
    function GetPosition(out TC: PChar): HRESULT; virtual; stdcall;
    function GetDuration(out TC: PChar): HRESULT; virtual; stdcall;
    function SetVUMeterPeriod(Period: Double): HRESULT; virtual; stdcall;
    function GetVUMeterPeriod(out Period: Double): HRESULT; virtual; stdcall;
    function GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT; virtual; stdcall;
    function SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT; virtual; stdcall;
    function SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT; virtual; stdcall;
  end;

  TAudioInputVUMeterThread = class(TThread)
  private
    FControl: TAudioRecordControl;
    procedure DoControl;
  protected
    procedure Execute; override;
  public
    constructor Create(AAudioRecordControl: TAudioRecordControl);
    destructor Destroy; override;
  end;

implementation

uses ComServ, Math;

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

    Result := (HH * 3600000) + (MI * 60000) + (SS * 1000) + MS;
    Result := Result * 10000;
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
//    PX24: PInt24;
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
{      24:
        begin
          PX24 := PInt24(APData);
          Inc(PX24, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := Abs(((PX24^.vtSmallInt shl 16) + (PX24^.vtShortInt)) / $7FFFFF);
        end;}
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
//    PX24: PInt24;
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
{      24:
        begin
          PX24 := PInt24(APData);
          Inc(PX24, ABlock * WaveFileFormat.nChannels + AChannel);
          Result := (Abs(PX24^.vtSmallInt shl 16) + Abs(PX24^.vtShortInt)) / $7FFFFF;
        end; }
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

{ TAudioRecordControl }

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
  FFileWriter := nil;
  FWavDest := nil;
  FreeAndNil(FFilterGraph);

  inherited Destroy;
end;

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

  FAudioChannels := 2;
  FAudioSamplesPerSec := 48000;
  FAudioBitsPerSample := 16;

  // FilterGraph
  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmCapture;
  FFilterGraph.GraphEdit := True;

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
end;

function TAudioRecordControl.TimecodeToReferenceTime(ATC: String): Int64;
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

    Result := (HH * 3600000) + (MI * 60000) + (SS * 1000) + MS;
    Result := Result * 10000;
  except
    Result := 0;
  end;
end;

function TAudioRecordControl.ReferenceTimeToTimecode(ARefTime: Int64): String;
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

function TAudioRecordControl.CaptureProperty(AChannel: Word; ASamplesPerSec: Cardinal; ABitsPerSample: Word): HRESULT;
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
  WavDestOutPin: IPin;
  FileWriterInPin: IPin;
  SampleGrabberInPin: IPin;
  pBufferNegotiation: IAMBufferNegotiation;
  AudioInLatency: Integer;
  Ap: TAllocatorProperties;
  PWfx: PWaveFormatEx;
begin
	ResetArrays;

	FSampleStart     := -1;
	FIsBufferDiscont := True;
	FCounted         := 0;

  Result := CaptureProperty(FAudioChannels, FAudioSamplesPerSec, FAudioBitsPerSample);
  if Failed(Result) then exit;

    Result := FindPinOnFilter(FAudioCapture.Filter, PINDIR_OUTPUT, SampleGrabberInPin);
    if Failed(Result) then exit;

    Result := SampleGrabberInPin.QueryInterface(IID_IAMBufferNegotiation,pBufferNegotiation);
                              if not FAILED(Result) then
                              begin
//
//  if IsEqualGUID(FSampleGrabberMediaType.majortype, MEDIATYPE_Audio) then
//  begin
//    if (IsEqualGUID(FSampleGrabberMediaType.formattype, FORMAT_WaveFormatEx) and
//       (FSampleGrabberMediaType.cbFormat > 0) and Assigned(FSampleGrabberMediaType.pbFormat)) then
//    begin
//      PWfx := FSampleGrabberMediaType.pbFormat;
//    end;
//  end;

                              pBufferNegotiation.GetAllocatorProperties(ap);
//                              ShowMessage(Format('%d, %d, %d, %d', [ap.cBuffers, ap.cbBuffer, ap.cbAlign, ap.cbPrefix]));
                              // welche Audio-Latenz wird ben?tigt ?
{// Find number of bytes in one second
long lBytesPerSecond = (long) (nBytesPerSample * nFrequency * nChannels);

// Set to 50ms worth of data
long lBufferSize = AudioBufferAlloc(nFrequency, (nBytesPerSample * nChannels));;

    // Find number of bytes in one second
    long lBytesPerSecond = (long) (nBytesPerSample * nFrequency * nChannels);

    // Set to 50ms worth of data
    long lBufferSize = (long) ((float) lBytesPerSecond * 0.05/*DEFAULT_BUFFER_TIME*/); }


//  ap.cBuffers := 12;
  ap.cbBuffer := Trunc(FAudioSamplesPerSec * FAudioChannels * 0.05);
// ap.cbAlign := -1;  // -1 means no preference.
//  ap.cbPrefix := -1;
{                              AudioInLatency := 10;//config.GetAudioInLatency();
//                               ap.cBuffers := 16;
                               ap.cbBuffer := 22050;//pWave.nAvgBytesPerSec * AudioInLatency div 1000;
//                               ap.cbAlign  := -1;
//                               ap.cbPrefix := -1; }
//                              ShowMessage(Format('%d, %d, %d, %d', [ap.cBuffers, ap.cbBuffer, ap.cbAlign, ap.cbPrefix]));
                               Result := pBufferNegotiation.SuggestAllocatorProperties(ap);
                              end;

  try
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
    WavDestOutPin   := nil;
    FileWriterInPin := nil;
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

procedure TAudioRecordControl.FilterGraphEvent(sender: TComponent; Event, Param1, Param2: Integer);
var
  I: Integer;
  WinHandler: TWindowMessage;
  VUMeterCallback: PVUMeterCallbackFunc;
begin
  ResetArrays;
  FSampleStart := -1;

  for I := 0 to FVUMeterWindowsHandlers.Count - 1 do
  begin
    WinHandler.hWnd := PWindowMessage(FVUMeterWindowsHandlers[I])^.hWnd;
    WinHandler.uMsg := PWindowMessage(FVUMeterWindowsHandlers[I])^.uMsg;
    PostMessage(WinHandler.hWnd, WinHandler.uMsg, 0, 0);
  end;

  // interface handlers
  for I := 0 to FVUMeterEventHandlers.Count - 1 do
  begin
    VUMeterCallback := FVUMeterEventHandlers[I];
    if Assigned(VUMeterCallback^) then
      VUMeterCallback^(FVUMeterSample);
  end;
end;

procedure TAudioRecordControl.SampleGrabberBuffer(sender: TObject;
  SampleTime: Double; pBuffer: Pointer; BufferLen: Integer);
var
  P: PByte;
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  Samples, Absoluter: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  Sample: TVUMeterSample;

  I, C, N: Integer;
  X: Double;
  HR: HRESULT;

  WinHandler: TWindowMessage;
  VUMeterCallback: TVUMeterCallbackFunc;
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
          case PWfx^.wBitsPerSample of
            8:
              begin
                X := PByte(pBuffer)^;
                Inc(PByte(pBuffer));
              end;
            16:
              begin
                X := PSmallInt(pBuffer)^;
                Inc(PSmallInt(pBuffer));
              end;
{            24:
              begin
                X := (PInt24(pBuffer)^.vtSmallInt shl 16) + PInt24(pBuffer)^.vtShortInt;
                Inc(PInt24(pBuffer));
              end; }
            32:
              begin
                X := PInteger(pBuffer)^;
                Inc(PInteger(pBuffer));
              end;
            64:
              begin
                X := PDouble(pBuffer)^;
                Inc(PDouble(pBuffer));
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
          FVUMeterSample := Sample;
        end;

        Inc(FCounted);
        if (FCounted >= FToCount) then
        begin
          HR := FillVUMeterSample(Sample);
          if Failed(HR) then exit;

          FVUMeterSample := Sample;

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
              VUMeterCallback(FVUMeterSample);
          end;

          ResetArrays;
          FSampleStart := -1;
        end;
      end;
    end;
  end;
end;
{var
  HR: HRESULT;
//  MediaType: TAMMediaType;
  PWaveFormat: PWaveFormatEx;

	DataSize: Integer;
  SamplesPerBlock: Integer;
  I, J: Integer;
  X: Double;

  PX8: PByte;
  PX16: PSmallInt;
  PX24: PInt24;
  PX32: PInteger;
  PX64: PDouble;

  LData, RData: Double;
  LAvgPeak, RAvgPeak: Double;
  LPeak, RPeak: Double;
begin
  inherited;
//  FCriticalSection.Enter;
  try
  try
//  if Self <> frmWIChannelMonitor2 then exit;
//  frmWIMain.lblClientID.Caption := FloatToStr(SampleTime);

//  exit;
{  HR := (Sender as TWMSampleGrabber).SampleGrabber.GetConnectedMediaType(MediaType);
  if Failed(HR) then exit; }

{  if IsEqualGUID(FSampleGrabberMediaType.majortype, MEDIATYPE_Audio) then
  begin
    if (IsEqualGUID(FSampleGrabberMediaType.formattype, FORMAT_WaveFormatEx) and
       (FSampleGrabberMediaType.cbFormat > 0) and Assigned(FSampleGrabberMediaType.pbFormat)) then
    begin
      PWaveFormat := PWaveFormatEx(FSampleGrabberMediaType.pbFormat);

//      Size := BufferLen div PWaveFormat^.nChannels;
      DataSize        := BufferLen div PWaveFormat^.nChannels;
      SamplesPerBlock := DataSize div (PWaveFormat^.wBitsPerSample div 8);

      LPeak := 0;
      RPeak := 0;
      LAvgPeak := 0;
      RAvgPeak := 0;
      for I := 0 to SamplesPerBlock - 1 do
      begin
        X := 0;
        LData := 0;
        RData := 0;
        for J := 0 to PWaveFormat^.nChannels - 1 do
        begin
          case PWaveFormat^.wBitsPerSample of
            8:
              begin
                PX8 := PByte(pBuffer);
                Inc(PX8, I * PWaveFormat^.nChannels + J);
                X := Abs((PX8^ - $80));// shl 24);
              end;
            16:
              begin
                PX16 := PSmallInt(pBuffer);
                Inc(PX16, I * PWaveFormat^.nChannels + J);
                X := Abs(PX16^);// shl 16);
              end;
            24:
              begin
                PX24 := PInt24(pBuffer);
                Inc(PX24, I * PWaveFormat^.nChannels + J);
                X := Abs((PX24^.vtSmallInt shl 16) + PX24^.vtShortInt);
              end;
            32:
              begin
                PX32 := PInteger(pBuffer);
                Inc(PX32, I * PWaveFormat^.nChannels + J);
                X := Abs(PX32^);
              end;
            64:
              begin
                PX64 := PDouble(pBuffer);
                Inc(PX64, I * PWaveFormat^.nChannels + J);
                X := Abs(PX64^);
              end;
          end;

          case J of
            0: LData := X;
            1: RData := X;
          end;
        end;
        LAvgPeak := LAvgPeak + LData;
        RAvgPeak := RAvgPeak + RData;

        if (LPeak < LData) then LPeak := LData;
        if (RPeak < RData) then RPeak := RData;
      end;

{      for I := 0 to Size - 1 do
      begin
        if PWaveFormat^.wBitsPerSample = 8 then
        begin
          PX8 := PByte(pBuffer);
          LData := Abs((PX8^ - $80) shl 24);
          Inc(PX8, SizeOf(Byte));

          if PWaveFormat^.nChannels >= 2 then
          begin
            RData := Abs((PX8^ - $80) shl 24);
            Inc(PX8, SizeOf(Byte) * (PWaveFormat^.nChannels - 1));
          end
          else RData := LData;
        end
        else if PWaveFormat^.wBitsPerSample = 16 then
        begin
          PX16 := PSmallInt(pBuffer);
          LData := Abs(PX16^ shl 16);
          Inc(PX16, SizeOf(SmallInt));

          if PWaveFormat^.nChannels >= 2 then
          begin
            RData := Abs(PX16^ shl 16);
            Inc(PX16, SizeOf(SmallInt) * (PWaveFormat^.nChannels - 1));
          end
          else RData := LData;
        end;

        LAvgPeak := LAvgPeak + LData;
        RAvgPeak := RAvgPeak + RData;

        if (LPeak < LData) then LPeak := LData;
        if (RPeak < RData) then RPeak := RData;
      end; }

{      FLAvgPeak := 0;
      FRAvgPeak := 0;
      FLPeak    := 0;
      FRPeak    := 0;
      case PWaveFormat^.wBitsPerSample of
        8:
          begin
            if LAvgPeak <> 0 then
              FLAvgPeak := (LAvgPeak / SamplesPerBlock) / MAXBYTE;

            if FRAvgPeak <> 0 then
              FRAvgPeak := (RAvgPeak / SamplesPerBlock) / MAXBYTE;

            if LPeak <> 0 then
              FLPeak    := LPeak / MAXBYTE;

            if RPeak <> 0 then
              FRPeak    := RPeak / MAXBYTE;
          end;
        16:
          begin
            if LAvgPeak <> 0 then
              FLAvgPeak := (LAvgPeak / SamplesPerBlock) / MAXSHORT;

            if FRAvgPeak <> 0 then
              FRAvgPeak := (RAvgPeak / SamplesPerBlock) / MAXSHORT;

            if LPeak <> 0 then
              FLPeak    := LPeak / MAXSHORT;

            if RPeak <> 0 then
              FRPeak    := RPeak / MAXSHORT;
          end;
        else
        begin
          FLAvgPeak := 0;
          FRAvgPeak := 0;
          FLPeak    := 0;
          FRPeak    := 0;
        end;
      end;
    end;
  end;
  except
  end;
  finally
//  FCriticalSection.Leave;
  end;
end; }

function TAudioRecordControl.SetAudioCaptureNum(Num: Integer): HRESULT;
begin
  Result := E_FAIL;

  if FFilterGraph.State in [gsPaused, gsPlaying] then exit;

  if Num < 0 then exit;
  if Num > FAudioCaptureEnum.CountFilters - 1 then exit;

  FAudioCapture.BaseFilter.Moniker := FAudioCaptureEnum.GetMoniker(Num);
  if FAudioCapture.BaseFilter.Moniker = nil then exit;

  FAudioCaptureNum := Num;
  Result := S_OK;
end;

function TAudioRecordControl.GetAudioCaptureNum(out Num: Integer): HRESULT;
begin
  Num := FAudioCaptureNum;
  Result := S_OK;
end;

function TAudioRecordControl.SetAudioCaptureProperty(Channels: Word; SamplesPerSec: Cardinal; BitsPerSample: Word): HRESULT;
begin
  Result := E_FAIL;

  FAudioChannels := Channels;
  FAudioSamplesPerSec := SamplesPerSec;
  FAudioBitsPerSample := BitsPerSample;

  Result := S_OK;
end;

function TAudioRecordControl.RecordCue(FileName: PChar): HRESULT;
var
  F: String;
begin
  Result := E_FAIL;

//  F := String(FileName);
//  if not FileExists(F) then exit;

  FFilterGraph.Stop;
  FFilterGraph.Active := False;
  FFilterGraph.ClearGraph;

  FFilterGraph.Active := True;

  Result := CaptureFile(String(FileName));
  if Failed(Result) then exit;

  FRecordDurationPos := 0;
end;

function TAudioRecordControl.RecordCueWithDurationTC(FileName: PChar; DurationTC: PChar): HRESULT;
var
  F: String;
  MediaSeeking: IMediaSeeking;
  Start, Stop, Dur: Int64;
begin
  Result := RecordCue(FileName);
//  if not FileExists(F) then exit;

  try
    Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
    if Failed(Result) then exit;

    Dur    := TimecodeToReferenceTime(String(DurationTC));
    Result := MediaSeeking.GetCurrentPosition(Start);
    Stop   := Start + Dur;

    Result := FFilterGraph.ControlStream(@PIN_CATEGORY_CAPTURE, nil, nil, @Start, @Stop, 1, 2);
    if not FileExists(F) then exit;

    FRecordDurationPos := Dur;
  finally
    MediaSeeking := nil;
  end;
end;

function TAudioRecordControl.Rec: HRESULT;
begin
  Result := E_FAIL;

//  FVUMeterThread := TAudioInputVUMeterThread.Create(Self);
//  FVUMeterThread.Resume;

  if FFilterGraph.Play then Result := S_OK;
end;

function TAudioRecordControl.Pause: HRESULT;
begin
  Result := E_FAIL;
  if FFilterGraph.Pause then Result := S_OK;
end;

function TAudioRecordControl.Stop: HRESULT;
var
  MediaSeeking: IMediaSeeking;
begin
  Result := E_FAIL;
  if FFilterGraph.Stop then
  begin
    try
      Result := FFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
      if Failed(Result) then exit;
    finally
      MediaSeeking := nil;
    end;
  end;

//  FVUMeterThread.Terminate;
//  FVUMeterThread.WaitFor;
end;

function TAudioRecordControl.GetPosition(out TC: PChar): HRESULT;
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

function TAudioRecordControl.GetDuration(out TC: PChar): HRESULT;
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

function TAudioRecordControl.SetVUMeterPeriod(Period: Double): HRESULT;
begin
  FVUMeterPeriod := Period;
  Result := S_OK;
end;

function TAudioRecordControl.GetVUMeterPeriod(out Period: Double): HRESULT;
begin
  Period := FVUMeterPeriod;
  Result := S_OK;
end;

function TAudioRecordControl.GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT;
begin
  Sample := FVUMeterSample;
  Result := S_OK;
end;

function TAudioRecordControl.SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT;
var
  PNewHandler: PWindowMessage;
begin
//  FParamLock.Lock;
  try
    PNewHandler := New(PWindowMessage);
    PNewHandler^.hWnd := HWND(Window);
    PNewHandler^.uMsg := Message;
    FVUMeterWindowsHandlers.Add(PNewHandler);
  finally
//    FParamLock.UnLock;
  end;
	Result := S_OK;
end;

function TAudioRecordControl.SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT;
begin
  Assert(FVUMeterEventHandlers <> nil);

//  FParamLock.Lock;
  try
    FVUMeterEventHandlers.Add(CallbackFunc);
  finally
//    FParamLock.UnLock;
  end;
	Result := S_OK;
end;

{ TAudioInputVUMeterThread }
constructor TAudioInputVUMeterThread.Create(AAudioRecordControl: TAudioRecordControl);
begin
  FControl := AAudioRecordControl;
  FreeOnTerminate := True;

  inherited Create(True);
end;

destructor TAudioInputVUMeterThread.Destroy;
begin
  FControl := nil;
  inherited Destroy;
end;

procedure TAudioInputVUMeterThread.DoControl;
var
  I: Integer;
  HR: HRESULT;
  WinHandler: TWindowMessage;
  VUMeterCallback: PVUMeterCallbackFunc;
begin
  with FControl do
  begin
//    HR := FillVUMeterSample(FVUMeterSample);
//    if Failed(HR) then exit;
  OutputDebugString(PChar(Format('%f', [FVUMeterSample.PeakLevel[0]])));

    for I := 0 to FVUMeterWindowsHandlers.Count - 1 do
    begin
      WinHandler.hWnd := PWindowMessage(FVUMeterWindowsHandlers[I])^.hWnd;
      WinHandler.uMsg := PWindowMessage(FVUMeterWindowsHandlers[I])^.uMsg;
      PostMessage(WinHandler.hWnd, WinHandler.uMsg, 0, 0);
    end;

    // interface handlers
    for I := 0 to FVUMeterEventHandlers.Count - 1 do
    begin
      VUMeterCallback := FVUMeterEventHandlers[I];
      if Assigned(VUMeterCallback^) then
        VUMeterCallback^(FVUMeterSample);
    end;

//    ResetArrays;
//    FSampleStart := -1;
  end;
end;

procedure TAudioInputVUMeterThread.Execute;
begin
  while not Terminated do
  begin
//    Synchronize(DoControl);
//    DoControl;
    Sleep(Trunc(FControl.FVUMeterPeriod * 1000));
  end;
end;

initialization
  TComObjectFactory.Create(ComServer, TAudioPlayControl, CLSID_AudioPlayControl,
                           'Audio Play Control', 'Geminisoft Audio Play Control Interface', ciMultiInstance, tmSingle);
  TComObjectFactory.Create(ComServer, TAudioRecordControl, CLSID_AudioRecordControl,
                           'Audio Record Control', 'Geminisoft Audio Record Control Interface', ciMultiInstance, tmSingle);
end.
