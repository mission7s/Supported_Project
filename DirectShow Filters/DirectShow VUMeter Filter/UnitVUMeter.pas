{$DEFINE PERF}       // Show Performace Counter
unit UnitVUMeter;

interface

uses
  WMBaseClass, DirectSound, ActiveX, Math, Windows, SysUtils, Classes, Contnrs,
  Vcl.AxCtrls, Winapi.Messages, DirectShow9, MMSystem, WMUtils, Forms, Dialogs;

const
  CLSID_GMSVUMeterDecoder: TGUID = '{F4DB22E5-5632-455C-81AB-ACA756711DB3}';
  IID_IGMSVUMeterDecoder: TGUID = '{0A065C8C-E33D-458A-B1CA-7EFC0895A887}';

  CLSID_GMSVUMeterRenderer: TGUID = '{BAFFAB67-85A0-4C2F-A3E3-7835F3FA7B77}';
  IID_IGMSVUMeterRenderCallback: TGUID = '{CFD7FEDC-3AC5-4189-BB21-9932F59CBC62}';
  IID_IGMSVUMeterRenderer: TGUID = '{1C85C4F3-E10C-467A-8603-46D56814C0EE}';

  MEDIATYPE_VUMeter: TGUID = '{B712CC0D-178B-41C9-94C2-6A9B546999A4}';

  MAX_CHANNELS = 8;

  SPeriodLimit = 'Period is greater then or equal 0.01';

const
  // Setup data for filter registration
  sudPinTypes: TRegPinTypes =
  (
  clsMajorType: @MEDIATYPE_Video;
  clsMinorType: @MEDIASUBTYPE_PCM
  );

  sudPinTypes2: TRegPinTypes =
  (
  clsMajorType: @MEDIATYPE_Stream;
  clsMinorType: @MEDIATYPE_VUMeter
  );

  // pins info
  sudpPins : array[0..1] of TRegFilterPins =
  (
   (
    strName: 'Input';          // Pins string name
    bRendered: False;          // Is it rendered
    bOutput: False;            // Is it an output
    bZero: False;              // Are we allowed none
    bMany: False;              // And allowed many
    oFilter: @GUID_NULL;       // Connects to filter
    strConnectsToPin: '';      // Connects to pin
    nMediaTypes: 1;            // Number of types
    lpMediaType: @sudPinTypes  // Pin information
   ),
   (
    strName: 'Output';         // Pins string name
    bRendered: True;           // Is it rendered
    bOutput: True;             // Is it an output
    bZero: False;              // Are we allowed none
    bMany: False;              // And allowed many
    oFilter: @GUID_NULL;       // Connects to filter
    strConnectsToPin: '';      // Connects to pin
    nMediaTypes: 1;            // Number of types
    lpMediaType: @sudPinTypes2 // Pin information
   )
  );

  sudpPins2 : array[0..0] of TRegFilterPins =
  (
   (
    strName: 'Input';          // Pins string name
    bRendered: False;          // Is it rendered
    bOutput: False;            // Is it an output
    bZero: False;              // Are we allowed none
    bMany: False;              // And allowed many
    oFilter: @GUID_NULL;       // Connects to filter
    strConnectsToPin: '';      // Connects to pin
    nMediaTypes: 1;            // Number of types
    lpMediaType: @sudPinTypes2 // Pin information
   )
  );

type
  TWindowMessage = record
    hWnd : HWND;
    uMsg : UINT;
  end;
  PWindowMessage = ^TWindowMessage;

  TVUMeterType = (
    vmPeak,
    vmRMS
    );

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

  IGMSVUMeterDecoder = interface(IunKnown)
  ['{0A065C8C-E33D-458A-B1CA-7EFC0895A887}']
    function SetPeriod(Period: Double): HRESULT; stdcall;
    function GetPeriod(out Period: Double): HRESULT; stdcall;
  end;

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

  TGMSVUMeterDecoder = class(TBCTransformFilter, IGMSVUMeterDecoder, IPersistStream, ISpecifyPropertyPages)
  private
    FWavData: Cardinal;
    FHeader : Cardinal;

    FIsDirty: Boolean;
    FFileVersion: Integer;

    function ProcessInputSample(Sample: IMediaSample): HRESULT;
    function FillOutputSample(OutSample: IMediaSample): HRESULT;
    function DeliverSample(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
    function DeliverCurrentBuffer(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
    procedure ResetArrays;
  protected
    // VUMeter period
    FPeriod: Double;

    // variables used in VUMeter calculations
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

    //  Delivery queue
    FOutputQueue: TBCOutputQueue;

    // Private critical section
    FParamLock: TBCCritSec;
    FEventReceive: THandle;
  public
    constructor Create(ObjectName: string; unk: IUnKnown; const clsid: TGUID);
    constructor CreateFromFactory(Factory: TBCClassFactory;
      const Controller: IUnknown); override;

    destructor Destroy; override;

    function Transform(msIn, msout: IMediaSample): HRESULT; override;
    function CheckInputType(mtIn: PAMMediaType): HRESULT; override;
    function CheckTransform(mtIn, mtOut: PAMMediaType): HRESULT; override;

    function DecideBufferSize(Allocator: IMemAllocator; prop: PAllocatorProperties): HRESULT; override;

    function GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT; override;

    function StartStreaming: HRESULT; override;
    function StopStreaming: HRESULT; override;

    function Receive(pSample: IMediaSample): HRESULT; override;

    function EndOfStream: HRESULT; override;
    function BeginFlush: HRESULT; override;
    function EndFlush: HRESULT; override;
    function NewSegment(tStart, tStop: TReferenceTime; dRate: double): HRESULT; override;

	  // IGMSVUMeterDecoder methods
    function SetPeriod(Period: Double): HRESULT; virtual; stdcall;
    function GetPeriod(out Period: Double): HRESULT; virtual; stdcall;

	  // IPersistStream methods
    function IsDirty: HRESULT; virtual; stdcall;
    function Load(const stm: IStream): HRESULT; virtual; stdcall;
    function Save(const stm: IStream; fClearDirty: BOOL): HRESULT; virtual; stdcall;
    function GetSizeMax(out cbSize: Largeint): HRESULT; virtual; stdcall;

	  // IPersist methods
    function GetClassID(out classID: TCLSID): HResult; virtual; stdcall;


    function SetDirty(Dirty: Boolean): HRESULT;
    function GetSoftwareVersion: DWORD; virtual;

    function SizeMax: Integer; virtual;
    function WriteToStream(pStream: IStream): HRESULT; virtual;
    function ReadFromStream(pStream: IStream): HRESULT; virtual;

    // ISpecifyPropertyPages method
    function GetPages(out pages: TCAGUID): HResult; virtual; stdcall;
  end;

  TGMSVUMeterRenderer = class(TBCBaseRenderer, IGMSVUMeterRenderer, ISpecifyPropertyPages)
  protected
    FEventHandlers: TList;
    FWindowsHandlers: TList;

	  FLastSample: TVUMeterSample;
    FNextSampleStart: Int64;
    FLiveCaptureMode: Boolean;

	  // Private critical section
    FParamLock: TBCCritSec;

	  function DetermineTimingMode(OutputPin: IPin; IsLiveCaptureMode: Boolean): HRESULT;
  public
    constructor Create(ObjName: String; Unk: IUnknown; out hr : HResult);
    constructor CreateFromFactory(Factory: TBCClassFactory;
      const Controller: IUnknown); override;

    destructor Destroy; override;

    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
      override; stdcall;

    function DoRenderSample(MediaSample: IMediaSample): HRESULT; override;
    function CheckMediaType(MediaType: PAMMediaType): HRESULT; override;

    function ShouldDrawSampleNow(MediaSample: IMediaSample;
      StartTime: TReferenceTime; out EndTime: TReferenceTime): HRESULT; override;

    function OnStartStreaming: HRESULT; override;

    // IGMSVUMeterRenderer methods
    function RegisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT; virtual; stdcall;
    function UnregisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT; virtual; stdcall;
    function RegisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; virtual; stdcall;
    function UnregisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; virtual; stdcall;
    function GetLastSample(out Sample: TVUMeterSample): HRESULT; virtual; stdcall;

    // -------------------
    // ISpecifyPropertyPages method
    function GetPages(out pages: TCAGUID): HResult; virtual; stdcall;
  end;


implementation

uses UnitVUMeterPropEdit;

function WriteLog(Log: String): Integer;
var
  FilePath, FileName: String;
  FileStream: TFileStream;
  S: String;
  F: TextFile;
begin
exit;
  Result := -1;

  FilePath := 'C:\VUMeter\' + FormatDateTime('YYYY-MM', SysUtils.Date);
  FileName := FilePath + '\' + FormatDateTime('yyyymmdd', SysUtils.Date) + '.log';

  // 디렉토리 있는지 확인 없으면 생성
  if not DirectoryExists(FilePath) then ForceDirectories(FilePath);

  S := FormatDateTime('[hh:nn:ss:zzz]', SysUtils.Now);
  S := S + ' ' + Log;
  try
    AssignFile(F, FileName);
    if FileExists(FileName) then Append(F)
    else Rewrite(F);
    Writeln(F, S);
  finally
    Closefile(F);
  end;
end;

procedure AssertProc(const AMessage, AFileName: String; ALineNumber: Integer; AErrorAddr: Pointer);
var
  LogStr: String;
begin
//  DbgAssert(AMessage, ExtractFileName(AFileName), ALineNumber, AErrorAddr);

//    DbgLog(format('[ASSERT] %s (%s) line: %d, adr: $%x',
//      [AMessage, ExtractFileName(AFileName), ALineNumber, Integer(AErrorAddr)]));
//  OutputDebugString(PChar(Format('%s(%dLine $%x) %s', [ExtractFileName(AFileName),
//                                                       ALineNumber,
//                                                       Integer(AErrorAddr),
//                                                       AMessage])));

//  LogStr := Format('%s %s(%dLine $%x)'#13#10, [AMessage, ExtractFileName(AFileName), ALineNumber, Integer(AErrorAddr)]);
//
//  WriteLog(LogStr);
end;

// WriteInt
//
// Writes an integer to an IStream as 11 UNICODE characters followed by one space.
// You could use this for shorts or unsigneds or anything (up to 32 bits)
// where the value isn't actually truncated by squeezing it into 32 bits.
// Values such as (unsigned) 0x80000000 would come out as -2147483648
// but would then load as 0x80000000 through ReadInt.  Cast as you please.
function WriteInt(pStream: IStream; n: Integer): Integer;
var
  Buf: array[0..12] of WCHAR; // Allows for trailing null that we don't write
begin
  wsprintf(Buf, '%011d ', n);
  Result := pStream.Write(@Buf[0], SizeOf(WCHAR) * 12, nil);
end;

// ReadInt
//
// Reads an integer from an IStream.
// Read as 4 bytes.  You could use this for shorts or unsigneds or anything
// where the value isn't actually truncated by squeezing it into 32 bits
// Striped down subset of what sscanf can do (without dragging in the C runtime)
function ReadInt(pStream: IStream; var hr: HRESULT): Integer;
var
  Sign: Integer;
  N: Longint;     // result wil be n*Sign
  Wch: WCHAR;
begin
  Sign := 1;
  N := 0;

  HR := pStream.Read(@Wch, SizeOf(WCHAR), nil);
  if (Failed(HR)) then
  begin
    Result := 0;
    exit;
  end;

  if (Wch = '-') then
  begin
    Sign := -1;
    HR := pStream.Read(@wch, SizeOf(WCHAR), nil);
    if (Failed(HR)) then
    begin
      Result := 0;
      exit;
    end;
  end;

  while True do
  begin
    if (Wch >= '0') and (Wch <= '9') then
        N := 10 * N + (Integer(wch) - 0)
    else if (Wch = ' ') or
            (Wch = '\t') or
            (Wch = '\r') or
            (Wch = '\n') or
            (Wch = '\0') then
        break
    else
    begin
      HR := VFW_E_INVALID_FILE_FORMAT;
      Result := 0;
      exit;
    end;

    HR := pStream.Read(@Wch, SizeOf(WCHAR), nil);
    if (Failed(HR)) then
    begin
      Result := 0;
      exit;
    end;
  end;

  if (N = $80000000) and (Sign = -1) then
    // This is the negative number that has no positive version!
    Result := N
  else Result := N * Sign;
end;

{ TGMSVUMeterDecoder }
constructor TGMSVUMeterDecoder.Create(ObjectName: string; unk: IUnKnown;
  const clsid: TGUID);
begin
  inherited Create(ObjectName,Unk,clsid);
  FParamLock := TBCCritSec.Create;

	FBitsPerSample := 0;
	FChannelCount := 0;
	FToCount := 0;
	FSampleStart := -1;
	FPeriod := 0.2;

  FIsDirty := False;

  {$IFDEF DEBUG}
    DbgLog('TGMSVUMeterDecoder. Created.');
  {$ENDIF}

	ResetArrays;

  FEventReceive := CreateEvent(nil, True, False, nil);
end;

constructor TGMSVUMeterDecoder.CreateFromFactory(Factory: TBCClassFactory;
  const Controller: IUnknown);
begin
  Create(Factory.Name, Controller, Factory.ClassID);
//  Create(Factory.Name, Controller, hr);
end;

destructor TGMSVUMeterDecoder.Destroy;
begin
  {$IFDEF DEBUG}
    DbgLog('TGMSVUMeterDecoder. Destroy.');
  {$ENDIF}

  FParamLock.Free;
  CloseHandle(FEventReceive);
  inherited Destroy;
end;

function TGMSVUMeterDecoder.ProcessInputSample(Sample: IMediaSample): HRESULT;
var
  pmt: PAMMediaType;
  mt: TAMMediaType;
  Start, Stop: Int64;
  DoubleStart, DoubleStop: Double;
	PBuffer: PByte;
  P: PByte;
  Len: Longint;
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  Samples, Absoluter: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  BytesPerSample: Integer;

  I, C, J: Integer;
  X: Int64;

  function AMP(Val: Integer): Integer;
  begin
    Result := Absoluter and Val;
  end;

begin
	// Look for format changes from the video renderer.
  Result := Sample.GetMediaType(pmt);
  if Succeeded(Result) and (pmt <> nil) then
  begin
    // Notify our own output pin about the new type.
    FInput.SetMediaType(pmt);
    DeleteMediaType(pmt);
    pmt := nil;
    {$IFDEF DEBUG}
      DbgLog(Self, 'ProcessInputSample. New MediaType.');
    {$ENDIF}
  end;

//	Result := FInput.ConnectionMediaType(mt);
//  if Failed(Result) then exit;

	mt := FInput.AMMediaType^;

  Result := Sample.GetTime(Start, Stop);
  if Failed(Result) then exit;

  DoubleStart := Start / UNITS;
  DoubleStop  := Stop / UNITS;

  Result := Sample.GetPointer(PBuffer);
  if Failed(Result) then exit;

  Len := Sample.GetActualDataLength;
	PWfx := mt.pbFormat;
	if (PWfx = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  FBitsPerSample := PWfx^.wBitsPerSample;
  FValidBitsPerSample := FBitsPerSample;
	if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
	begin
		PWfxExt := mt.pbFormat;
    FValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
  end;

  if not (FValidBitsPerSample in [8, 16, 20, 24, 32]) then
  begin
    Result := E_FAIL;
    exit;
  end;

  {$IFDEF DEBUG}
    DbgLog(Self, Format('ProcessInputSample. Got sample. Times(msec):%d-%d. Size:%d, Dur:%g msecm IsDisc:%s.',
                       [RefTimeToMiliSec(Start), RefTimeToMiliSec(Stop), Len, Len * 1000 / PWfx.nAvgBytesPerSec,
                        BoolToStr(Sample.IsDiscontinuity = S_OK, True)]));
  {$ENDIF}

	// reset arrays if need
  if (Sample.IsDiscontinuity = S_OK) or (FChannelCount <> PWfx^.nChannels) then
  begin
    {$IFDEF DEBUG}
      DbgLog(Self, Format('ProcessInputSample. reset arrays. FChannelCount:%d, PWfx^.nChannels:%d', [FChannelCount, PWfx^.nChannels]));
    {$ENDIF}
		FChannelCount := PWfx^.nChannels;
		DeliverCurrentBuffer(Sample, FIsBufferDiscont);
		FIsBufferDiscont := True;
  end;

	FToCount := Trunc(FPeriod * PWfx^.nSamplesPerSec);

  // Count values
{  Samples := Trunc(Len / PWfx^.nBlockAlign);
  Absoluter := 1;
  Absoluter := Absoluter shl PWfx^.wBitsPerSample;
  Absoluter := not Absoluter; }

  Samples := Len div PWfx^.nBlockAlign;
	UnsignedRange := Int64(1) shl FValidBitsPerSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

	BytesPerSample := FValidBitsPerSample div 8;
  for I := 0 to Samples - 1 do
  begin
    if (FSampleStart < 0.9) then
      FSampleStart := DoubleStart + (I / PWfx^.nSamplesPerSec);

    for C := 0 to FChannelCount - 1 do
    begin
      X := 0;
      if (FValidBitsPerSample = 8) and (FBitsPerSample = 8) then
      begin
        X := PByte(pBuffer)^;
        Inc(PByte(pBuffer));
      end
      else if (FValidBitsPerSample <= 64) and (FBitsPerSample <= 64) then
      begin
				for J := 0 to BytesPerSample - 1do
        begin
          X := X + PByte(pBuffer)^ shl (J * 8);
          Inc(PByte(pBuffer));
        end;
				if (FBitsPerSample > FValidBitsPerSample) then
				begin
        	// shift padded bits
					X := X shr (FBitsPerSample - FValidBitsPerSample);
				end;
      end;

			// restore twos-complement arithmetics
			if (X > MaxAvailableSignedValue) then
				X := UnsignedRange - X;
			X := Abs(X);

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
    end;

    Inc(FCounted);
    //	May be counted enough number of samples?
    if (FCounted >= FToCount) then
    begin
      Result := DeliverCurrentBuffer(Sample, FIsBufferDiscont);
      if Failed(Result) then exit;
    end;
  end;
  Result := S_OK;
end;

function TGMSVUMeterDecoder.FillOutputSample(OutSample: IMediaSample): HRESULT;
var
  PBuffer: PByte;
  Size: Long;
	PMeterSample: PVUMeterSample;
  FullScale, FullScaleDB: Double;
  Start, Stop: TReferenceTime;
  C: Integer;
  Level, LevelDB: Double;
	UnsignedRange, MaxAvailableSignedValue: Int64;
begin
  Assert(OutSample <> nil);
  Result := OutSample.GetPointer(PBuffer);
  if Failed(Result) then exit;

  Size := OutSample.GetActualDataLength;
  if Size < SizeOf(TVUMeterSample) then
  begin
    Result := E_FAIL;
    exit;
  end;

  PMeterSample := PVUMeterSample(PBuffer);
  PMeterSample^.Count := FChannelCount;
  PMeterSample^.Start := FSampleStart;
  PMeterSample^.Stop  := PMeterSample^.Start + FPeriod * FCounted / FToCount;

  FullScale   := Int64(1) shl FValidBitsPerSample;
  FullScaleDB := 6.02 * FValidBitsPerSample;

  PMeterSample^.FullScale   := FullScale;
  PMeterSample^.FullScaleDB := FullScaleDB;

	//	set times
  Start := Trunc(PMeterSample^.Start * UNITS);
  Stop  := Trunc(PMeterSample^.Stop * UNITS);
  Result := OutSample.SetTime(@Start, @Stop);

	UnsignedRange := Int64(1) shl FValidBitsPerSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

  for C := FChannelCount to MAX_CHANNELS - 1 do
  begin
		PMeterSample^.RMSLevel[C]    := -FullScale;
		PMeterSample^.RMSLevelDB[C]  := -FullScaleDB;
		PMeterSample^.PeakLevel[C]   := -FullScale;
		PMeterSample^.PeakLevelDB[C] := -FullScaleDB;
  end;

  for C := 0 to FChannelCount - 1 do
  begin
    // RMS level
 		PMeterSample^.RMSLevel[c] := Sqrt(FSum[C] / FCounted);
    Level   := -FullScale;
    LevelDB := -FullScaleDB;

    if (PMeterSample^.RMSLevel[C] > 0) then
    begin
      Level := PMeterSample^.RMSLevel[C];

      LevelDB := Log10(MaxAvailableSignedValue / PMeterSample^.RMSLevel[C]) * 20;
      if (LevelDB <> 0) and (not IsNan(LevelDB)) then LevelDB := -LevelDB;
    end;
    PMeterSample^.RMSLevel[C]   := Level;
    PMeterSample^.RMSLevelDB[C] := LevelDB;

    // peak level
    Level   := -FullScale;
    LevelDB := -FullScaleDB;
    if (FPeak[C] > 0) then
    begin
      Level := FPeak[C];

      LevelDB := Log10(MaxAvailableSignedValue / FPeak[C]) * 20;
      if (LevelDB <> 0) and (not IsNan(LevelDB)) then LevelDB := -LevelDB;
    end;
    PMeterSample^.PeakLevel[C]   := Level;
    PMeterSample^.PeakLevelDB[C] := LevelDB;

    //now clipping array
    PMeterSample^.IsClipped[C] := Byte(False);
    if (FClipMax[C] > 3) then
      PMeterSample^.IsClipped[C] := Byte(True);
  end;

  {$IFDEF DEBUG}
    DbgLog(Self, Format('FillOutputSample. sample [%p]. Times:%g-%g, Channels:%d.',
                        [Pointer(OutSample),
                         PMeterSample^.Start * 1000,
                         PMeterSample^.Stop * 1000,
                         PMeterSample^.Count]));
  {$ENDIF}
	Result := S_OK;
end;

function TGMSVUMeterDecoder.DeliverSample(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
var
  OutSample: IMediaSample;
  Pin: IPin;
  MemPin: IMemInputPin;
  P: Pointer;
  PBuffer: PByte;
  Size: Integer;
  PMeterSample: PVUMeterSample;
begin
  Assert(Sample <> nil);
  Assert(FOutput <> nil);

  {$IFDEF DEBUG}
    DbgLog(Self, 'DecoderDeliverSample. Data ready for new sample, will create it.');
  {$ENDIF}

	// Set up the output sample
  Result := InitializeOutputSample(Sample, OutSample);
  if Failed(Result) then exit;

	// Fill sample
	Result := FillOutputSample(OutSample);
  if Failed(Result) then exit;

	OutSample.SetDiscontinuity(IsDiscont);

  {$IFDEF DEBUG}
    DbgLog(Self, Format('DecoderDeliverSample. Output sample [%p] is ready for deliver, IsDisc:%s.',
                        [Pointer(OutSample),
                         BoolToStr(Sample.IsDiscontinuity = S_OK, True)]));
  {$ENDIF}

	// deliver using queue
	if (FOutputQueue <> nil) then
  begin
		// we need to add ref but AddRef is protected member in CComPtr, so make a trick
//    OutSample._AddRef;
    Result := OutSample.GetPointer(PBuffer);
    if Failed(Result) then exit;

    Size := OutSample.GetActualDataLength;
    if Size < SizeOf(TVUMeterSample) then
    begin
      Result := E_FAIL;
      exit;
    end;

    PMeterSample := PVUMeterSample(PBuffer);
    {$IFDEF DEBUG}
      DbgLog(Self, Format('DecoderDeliverSample. sample [%p]. Times:%g-%g, Channels:%d.',
                          [Pointer(OutSample),
                           PMeterSample^.Start * 1000,
                           PMeterSample^.Stop * 1000,
                           PMeterSample^.Count]));
    {$ENDIF}
		Result := FOutputQueue.Receive(OutSample);
	end
	else
  begin
		// deliver to downstream filter as usually
		Result := FOutput.ConnectedTo(Pin);
    if Failed(Result) then exit;

    Result := Pin.QueryInterface(IID_IMemInputPin, MemPin);
//		MemPin := IMemInputPin(Pin);
		if (MemPin = nil) then
    begin
			Result := E_POINTER; // reject
		  exit;
    end;
		Result := MemPin.Receive(OutSample);
  end;

  FSampleSkipped := False; // last thing no longer dropped

  {$IFDEF DEBUG}
    DbgLog(Self, Format('DecoderDeliverSample. Sample [%p] delivered. hr:0x%X',
                       [Pointer(OutSample),
                        Result]));
  {$ENDIF}

	// release the output buffer. If the connected pin still needs it,
	// it will have addrefed it itself.

  OutSample._Release; // we do NOT keep a reference on it.
  OutSample := nil;
end;

function TGMSVUMeterDecoder.DeliverCurrentBuffer(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
begin
  Assert(Sample <> nil);
  if (FCounted <= 0) then
  begin
		// buffer is empty
		Result := S_OK;
  end;

  Result := DeliverSample(Sample, IsDiscont);
  ResetArrays;
  FSampleStart := -1;
end;

procedure TGMSVUMeterDecoder.ResetArrays;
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

function TGMSVUMeterDecoder.Transform(msIn, msout: IMediaSample): HRESULT;
begin
//  Result := inherited Transform(msIn, msOut);
  Result := S_OK;
end;

function TGMSVUMeterDecoder.CheckInputType(mtIn: PAMMediaType): HRESULT;
var
  PWfx: PWaveFormatEx;
begin
  ASSERT(mtIn <> nil);

	if not IsEqualGUID(mtIn^.formattype, FORMAT_WaveFormatEx) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

	if (mtIn^.cbFormat <= 0) or (mtIn^.pbFormat = nil) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

	if (mtIn^.cbFormat < SizeOf(TWaveFormatEx)) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

  PWfx := PWaveFormatEx(mtIn^.pbFormat);
  if (PWfx^.wFormatTag <> WAVE_FORMAT_PCM) and (PWfx^.wFormatTag <> WAVE_FORMAT_EXTENSIBLE) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

//  if (PWfx^.wBitsPerSample <> 16) then
//  begin
//    Result := VFW_E_TYPE_NOT_ACCEPTED;
//    exit;
//  end;

  Result := S_OK;
end;

function TGMSVUMeterDecoder.CheckTransform(mtIn, mtOut: PAMMediaType): HRESULT;
begin
  ASSERT(mtIn <> nil);
  ASSERT(mtOut <> nil);

	if Failed(CheckInputType(mtIn)) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

	if (mtOut^.majortype = MEDIATYPE_Stream) and
		 (mtOut^.subtype = MEDIATYPE_VUMeter) and
		 (mtOut^.lSampleSize >= SizeOf(TVUMeterSample)) and
     (mtOut^.formattype = FORMAT_None) then
  begin
    Result := S_OK;
    exit;
  end;

	Result := VFW_E_TYPE_NOT_ACCEPTED;
end;

function TGMSVUMeterDecoder.DecideBufferSize(Allocator: IMemAllocator; prop: PAllocatorProperties): HRESULT;
var
  InProp, Actual: TAllocatorProperties;
begin
  ASSERT(Allocator <> nil);
  ASSERT(prop <> nil);

	// fill manually
	ZeroMemory(@InProp, SizeOf(TAllocatorProperties));
	InProp.cBuffers := 20;
	InProp.cbBuffer := SizeOf(TVUMeterSample);
  InProp.cbAlign  := 1;
	InProp.cbPrefix := 0;

	// select max values
  InProp.cBuffers := Max(prop^.cBuffers, InProp.cBuffers);
  InProp.cbBuffer := Max(prop^.cbBuffer, InProp.cbBuffer);
  InProp.cbPrefix := Max(prop^.cbPrefix, InProp.cbPrefix);
  InProp.cbAlign  := Max(prop^.cbAlign, InProp.cbAlign);

	// Set allocator properties.
  Result := Allocator.SetProperties(InProp, Actual);
  if (Failed(Result)) then exit;

  // Even when it succeeds, check the actual result.
  if (InProp.cbBuffer > Actual.cbBuffer) then
  begin
    Result := E_FAIL;
    exit;
  end;

	Result := S_OK;
end;

function TGMSVUMeterDecoder.GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT;
begin
	// Is the input pin connected
  if not (FInput.IsConnected) then
  begin
    Result := E_UNEXPECTED;
    exit;
  end;

  if (Position < 0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

  ASSERT(MediaType <> nil);

	if (Position > 0) then
  begin
    Result := VFW_S_NO_MORE_ITEMS;
    exit;
  end;

	// fill media type
	MediaType^.majortype				    := MEDIATYPE_Stream;
	MediaType^.subtype					    := MEDIATYPE_VUMeter;
	MediaType^.bFixedSizeSamples		:= TRUE;
	MediaType^.bTemporalCompression	:= False;
	MediaType^.lSampleSize				  := SizeOf(TVUMeterSample);
	MediaType^.formattype				    := FORMAT_None;
	MediaType^.pUnk					        := nil;
	MediaType^.cbFormat				      := 0;
	MediaType^.pbFormat				      := nil;

	Result := S_OK;
end;

function TGMSVUMeterDecoder.StartStreaming: HRESULT;
var
  HR: HRESULT;
begin
	ResetArrays;

	FSampleStart     := -1;
	FIsBufferDiscont := True;
	FCounted         := 0;

	Result := S_OK;
	// Create the output queue if we have to
	if (FOutputQueue = nil) then
  begin
//    FOutputQueue := TBCOutputQueue.Create(FOutput.GetConnected, HR, False, True);
    FOutputQueue := TBCOutputQueue.Create(Self, FOutput.GetConnected, HR, nil, False, True, 1, false, DEFAULTCACHE,
      THREAD_PRIORITY_HIGHEST);
    if (FOutputQueue = nil) then
    begin
      Result := E_OUTOFMEMORY;
      exit;
    end;

    // Make sure that the constructor did not return any error
    if Failed(HR) then
    begin
      FreeAndNil(FOutputQueue);
      Result := HR;
      exit;
    end;
  end;

	Result := S_OK;
end;

function TGMSVUMeterDecoder.StopStreaming: HRESULT;
begin
  // Delete the output queus associated with the pin.
  if (FOutputQueue <> nil) then
    FreeAndNil(FOutputQueue);

	Result := S_OK;
end;

// Override Receive because we have different samples per second rate on input and output pins
// Receive calls ProcessInputSample method
function TGMSVUMeterDecoder.Receive(pSample: IMediaSample): HRESULT;
var
  HR:	HRESULT;
  Props: PAMSample2Properties;
  Pin: IPin;
  MemPin: IMemInputPin;
begin
  // Check for other streams and pass them on
  {$IFDEF DEBUG}
    DbgLog(Self, 'TGMSVUMeterDecoder, Receive');
  {$ENDIF}
  Props := FInput.SampleProps;
  if (Props.dwStreamId <> AM_STREAM_MEDIA) then
  begin
    if (FOutputQueue <> nil) then
    begin
			// deliver using queue
//			pSample._AddRef;
			Result := FOutputQueue.Receive(pSample);
      exit;
    end
    else
    begin
			// deliver to downstream filter as usually
			HR := FOutput.ConnectedTo(Pin);
      if Failed(HR) then
      begin
        Result := HR;
        exit;
      end;

      HR := Pin.QueryInterface(IID_IMemInputPin, MemPin);
//			MemPin := IMemInputPin(Pin);
			if (MemPin = nil) then
      begin
        Result := E_FAIL; // reject
        exit;
      end;

			Result := MemPin.Receive(pSample);
      exit;
    end;
  end;

  ASSERT(pSample <> nil);

  // Start timing the transform (if PERF is defined)
//  MSR_START(FidTransform);

  // process sample. Sending output sample is inside of processing
//  ResetEvent(FEventReceive);
  HR := ProcessInputSample(pSample);
//  SetEvent(FEventReceive);
//  WaitForSingleObject(FEventReceive, INFINITE);

  // Stop the clock and log it (if PERF is defined)
//  MSR_STOP(FidTransform);

  Result := HR;
end;

function TGMSVUMeterDecoder.EndOfStream: HRESULT;
begin
	if (FOutputQueue = nil) then
	begin
    Result := inherited EndOfStream();
    exit;
  end;

	FOutputQueue.EOS;
	Result := S_OK;
end;

function TGMSVUMeterDecoder.BeginFlush: HRESULT;
begin
	ResetArrays;
	FSampleStart := -1;
	FIsBufferDiscont := True;
	FCounted := 0;

	if (FOutputQueue = nil) then
	begin
    Result := inherited BeginFlush();
    exit;
  end;

	FOutputQueue.BeginFlush();
	Result := S_OK;
end;

function TGMSVUMeterDecoder.EndFlush: HRESULT;
begin
	if (FOutputQueue = nil) then
	begin
    Result := inherited EndFlush();
    exit;
  end;

	FOutputQueue.EndFlush;
	Result := S_OK;
end;

function TGMSVUMeterDecoder.NewSegment(tStart, tStop: TReferenceTime; dRate: double): HRESULT;
begin
	if (FOutputQueue = nil) then
	begin
    Result := inherited NewSegment(tStart, tStop, dRate);
    exit;
  end;

	FOutputQueue.NewSegment(tStart, tStop, dRate);
end;

// IGMSVUMeterDecoder methods
function TGMSVUMeterDecoder.SetPeriod(Period: Double): HRESULT;
begin
  FParamLock.Lock;
  try
    if (Period < 0.01) then
    begin
      MessageBeep(MB_ICONWARNING);
      MessageBox(Application.Handle, SPeriodLimit, 'Error', MB_OK or MB_ICONWARNING);
      Result := E_FAIL;
      exit;
    end;

    if (FPeriod <> Period) then
    begin
      FPeriod := Period;
      SetDirty(True);
    end;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TGMSVUMeterDecoder.GetPeriod(out Period: Double): HRESULT;
begin
  FParamLock.Lock;
  try
	  Period := FPeriod;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TGMSVUMeterDecoder.IsDirty: HRESULT;
begin
  if FIsDirty then Result := S_OK
  else Result := S_FALSE;
end;

function TGMSVUMeterDecoder.Load(const stm: IStream): HRESULT;
var
  HR: HRESULT;
begin
  FFileVersion := ReadInt(stm, HR);
  if Failed(HR) then
  begin
    Result := HR;
    exit;
  end;
  Result := ReadFromStream(stm);
end;

function TGMSVUMeterDecoder.Save(const stm: IStream; fClearDirty: BOOL): HRESULT;
var
  OleStream : TOleStream;
  Writer: TWriter;
begin
  Result := WriteInt(stm, GetSoftwareVersion);
  if Failed(Result) then exit;

  Result := WriteToStream(stm);
  if Failed(Result) then exit;

  FIsDirty := not fClearDirty;
end;

function TGMSVUMeterDecoder.GetSizeMax(out cbSize: Largeint): HRESULT;
begin
  // Allow 24 bytes for version.
  cbSize := 12 * SizeOf(WCHAR) + SizeMax();
  Result := NOERROR;
end;

function TGMSVUMeterDecoder.GetClassID(out classID: TCLSID): HResult;
begin
  classID := CLSID_GMSVUMeterDecoder;
  Result := S_OK;
end;

function TGMSVUMeterDecoder.SetDirty(Dirty: Boolean): HRESULT;
begin
  FIsDirty := Dirty;
  Result := NOERROR;
end;

function TGMSVUMeterDecoder.GetSoftwareVersion: DWORD;
begin
  Result := 0;
end;

function TGMSVUMeterDecoder.SizeMax: Integer;
begin
  Result := SizeOf(Double);
end;

// WriteToStream
//
// Writes to the stream (default action is to write nothing)
function TGMSVUMeterDecoder.WriteToStream(pStream: IStream): HRESULT;
var
  Written: ULONG;
begin
  // You can override this to do things like
  // hr = pStream->Write(MyStructure, sizeof(MyStructure), NULL);

  FParamLock.Lock;
  try
    Assert(pStream <> nil);
    Result := pStream.Write(@FPeriod, SizeOf(FPeriod), @Written);
    if Failed(Result) then exit;

    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TGMSVUMeterDecoder.ReadFromStream(pStream: IStream): HRESULT;
var
	//	read into temp vars
  Read: ULONG;
	DoubleVar: Double;
begin
  // You can override this to do things like
  // hr = pStream->Read(MyStructure, sizeof(MyStructure), NULL);
  Assert(pStream <> nil);

	Result := pStream.Read(@DoubleVar, SizeOf(FPeriod), @Read);
  if Failed(Result) then exit;

	// set values via control interface
	Result := SetPeriod(DoubleVar);
  if Failed(Result) then exit;

  Result := S_OK;
end;

function TGMSVUMeterDecoder.GetPages(out pages: TCAGUID): HResult;
begin
  Pages.cElems := 1;
  Pages.pElems := CoTaskMemAlloc(SizeOf(TGUID) * Pages.cElems);
  if (Pages.pElems = nil) then
  begin
    Result := E_OUTOFMEMORY;
    exit;
  end;
  Pages.pElems^[0] := CLSID_GMSVUMeterDecoderProp;
  Result := S_OK;
end;

{ TGMSVUMeterRenderer }
constructor TGMSVUMeterRenderer.Create(ObjName: String; Unk: IUnknown;
  out hr: HResult);
begin
  inherited Create(CLSID_GMSVUMeterRenderer, '_GMSVUMeterRenderer', Unk, hr);
  FParamLock := TBCCritSec.Create;

	FRepaintStatus := False;
	FNextSampleStart := 0;

  FEventHandlers := TList.Create;
  FWindowsHandlers := TList.Create;

  {$IFDEF DEBUG}
    DbgLog('TGMSVUMeterRenderer. Created.');
  {$ENDIF}
end;

constructor TGMSVUMeterRenderer.CreateFromFactory(Factory: TBCClassFactory;
  const Controller: IUnknown);
var
  hr: HRESULT;
begin
  Create(Factory.Name, Controller, hr);
end;

destructor TGMSVUMeterRenderer.Destroy;
var
  I: Integer;
  RenderCallback: IGMSVUMeterRenderCallback;
  PWndHandler: PWindowMessage;
begin
	// empty list
  for I := FEventHandlers.Count - 1 downto 0 do
  begin
    RenderCallback := IGMSVUMeterRenderCallback(FEventHandlers[I]);
    RenderCallback := nil;
//    RenderCallback._Release;
  end;
  FEventHandlers.Clear;
  FreeAndNil(FEventHandlers);

  for I := FWindowsHandlers.Count - 1 downto 0 do
  begin
    PWndHandler := PWindowMessage(FWindowsHandlers[I]);
    Dispose(PWndHandler);
  end;
  FWindowsHandlers.Clear;
  FreeAndNil(FWindowsHandlers);

  {$IFDEF DEBUG}
    DbgLog('TGMSVUMeterRenderer. Destroyed.');
  {$ENDIF}

  FParamLock.Free;
  inherited Destroy;
end;

function TGMSVUMeterRenderer.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, IID_IGMSVUMeterRenderer) then
    if GetInterface(IID_IGMSVUMeterRenderer, Obj) then
      Result := S_OK
    else
      Result := E_FAIL
  else if IsEqualGUID(IID, IID_ISpecifyPropertyPages) then
    if GetInterface(IID_ISpecifyPropertyPages, Obj) then
      Result := S_OK
    else
      Result := E_FAIL
  else
    Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TGMSVUMeterRenderer.DoRenderSample(MediaSample: IMediaSample): HRESULT;
var
  PBuffer: PByte;
  Size: Long;
  PMeterSample: PVUMeterSample;
  CurTime: TReferenceTime;
  I: Integer;
  WinHandler: TWindowMessage;
  RenderCallback: IGMSVUMeterRenderCallback;
begin
  Assert(MediaSample <> nil);

  Result := MediaSample.GetPointer(PBuffer);
  if Failed(Result) then exit;

  Size := MediaSample.GetActualDataLength;
	if (Size < SizeOf(TVUMeterSample)) then
  begin
    {$IFDEF DEBUG}
      DbgLog(Self, Format('DoRenderSample. Sample [%p] too small. size:%d.',
                          [Pointer(MediaSample),
                           Size]));
    {$ENDIF}
    Result := S_OK;
    exit;
  end;

  PMeterSample := PVUMeterSample(PBuffer);

  // Check times
  CurTime := 0;
  if (FClock <> nil) then
  begin
    Result := FClock.GetTime(CurTime);
    if (Succeeded(Result)) and (FSignalTime > 0) then
    begin
      Dec(CurTime, FStart);
      if (FSignalTime < CurTime) then
      begin
				// sample is late, dropping
        {$IFDEF DEBUG}
          DbgLog(Self, Format('DoRenderSample. Sample [%p] too late. m_SignalTime:%d msec, rtTime:%d msec.',
                              [Pointer(MediaSample),
                               Size,
                               RefTimeToMiliSec(FSignalTime),
                               RefTimeToMiliSec(CurTime)]));
        {$ENDIF}
      end;
    end;
  end;

	// set render start time field
	GetLocalTime(PMeterSample^.RenderStarted);

  {$IFDEF DEBUG}
    DbgLog(Self, Format('DoRenderSample. Got sample [%p]. Times:%g-%g, Channels:%d, IsDisc:%s, rtTime:%d msec.',
                        [Pointer(MediaSample),
                         PMeterSample^.Start * 1000,
                         PMeterSample^.Stop * 1000,
                         PMeterSample^.Count,
                         BoolToStr(MediaSample.IsDiscontinuity = S_OK, True),
                         RefTimeToMiliSec(CurTime)]));
  {$ENDIF}

  // Store sample
	FParamLock.Lock;
  try
	  FLastSample := PMeterSample^;
  finally
    FParamLock.UnLock;
  end;

	// call event handlers
	// message handlers
  for I := 0 to FWindowsHandlers.Count - 1 do
  begin
    WinHandler.hWnd := PWindowMessage(FWindowsHandlers[I])^.hWnd;
    WinHandler.uMsg := PWindowMessage(FWindowsHandlers[I])^.uMsg;
    Result := HRESULT(PostMessage(WinHandler.hWnd, WinHandler.uMsg, 0, 0));
  end;

	// interface handlers
  for I := 0 to FEventHandlers.Count - 1 do
  begin
    RenderCallback := IGMSVUMeterRenderCallback(FEventHandlers[I]);
    RenderCallback.RenderSample(PMeterSample^);
  end;

  {$IFDEF DEBUG}
    DbgLog(Self, Format('"DoRenderSample. [%p] Rendered.', [Pointer(MediaSample)]));
  {$ENDIF}

	Result := S_OK;
end;

function TGMSVUMeterRenderer.CheckMediaType(MediaType: PAMMediaType): HRESULT;
begin
  Assert(MediaType <> nil);

  if IsEqualGUID(MediaType^.majortype, MEDIATYPE_Stream) and
     IsEqualGUID(MediaType^.subtype, MEDIATYPE_VUMeter) and
     IsEqualGUID(MediaType^.formattype, FORMAT_None) and
     (MediaType^.lSampleSize >= SizeOf(TVUMeterSample)) then
  begin
    Result := S_OK;
    exit;
  end;

	Result := VFW_E_TYPE_NOT_ACCEPTED;
end;

function TGMSVUMeterRenderer.ShouldDrawSampleNow(MediaSample: IMediaSample;
                                                 StartTime: TReferenceTime; out EndTime: TReferenceTime): HRESULT;
var
  CurTime: TReferenceTime;
  Diff: Int64;
begin
  if (not FLiveCaptureMode) or (FClock = nil) then
  begin
    Result := S_FALSE;
    exit;
  end;

  Assert(MediaSample <> nil);

  Result := StreamTime(CurTime);
  if Failed(Result) then
  begin
    Result := S_FALSE;
    exit;
  end;

  {$IFDEF DEBUG}
    DbgLog(Self, Format('ShouldDrawSampleNow. Sample [%p], Times: %d-%d, CurTime:%d.',
                        [Pointer(MediaSample),
                         RefTimeToMiliSec(StartTime),
                         RefTimeToMiliSec(EndTime),
                         RefTimeToMiliSec(CurTime)]));
  {$ENDIF}

  if (CurTime - EndTime > 0) then
  begin
    // sample is late
    Diff := CurTime - StartTime;
    StartTime := StartTime + Diff;
    EndTime   := EndTime + Diff;

    {$IFDEF DEBUG}
      DbgLog(Self, Format('ShouldDrawSampleNow. Sample is late, Diff:%d, New times: %d-%d.',
                          [RefTimeToMiliSec(Diff),
                           RefTimeToMiliSec(EndTime),
                           RefTimeToMiliSec(CurTime)]));
    {$ENDIF}
  end;

  if (MediaSample.IsDiscontinuity = S_OK) then
  begin
    {$IFDEF DEBUG}
      DbgLog(Self, 'ShouldDrawSampleNow. Sample is discont so reset NextSampleStart.');
    {$ENDIF}
		FNextSampleStart := 0;
  end;

  if (FNextSampleStart > 0) then
  begin
		// there was sample rendered before
		// so this sample cannot start before this time
    if (StartTime < FNextSampleStart) then
    begin
      Diff := FNextSampleStart - StartTime;
      StartTime := StartTime + Diff;
      EndTime   := EndTime + Diff;
      {$IFDEF DEBUG}
        DbgLog(Self, Format('ShouldDrawSampleNow. Sample is not first, FNextSampleStart:%d, Diff:%d, New times: %d-%d.',
                            [RefTimeToMiliSec(FNextSampleStart),
                             RefTimeToMiliSec(Diff),
                             RefTimeToMiliSec(EndTime),
                             RefTimeToMiliSec(CurTime)]));
      {$ENDIF}
    end;
  end;
  FNextSampleStart := EndTime;

  Result := S_FALSE;
end;

function TGMSVUMeterRenderer.OnStartStreaming: HRESULT;
begin
	FNextSampleStart := 0;
  if (FInputPin <> nil) and (FInputPin.GetConnected <> nil) then
  begin
    if Failed(DetermineTimingMode(FInputPin.GetConnected, FLiveCaptureMode)) then
    begin
      FLiveCaptureMode := False;
    end;
    {$IFDEF DEBUG}
      DbgLog(Self, Format('OnStartStreaming. m_LiveCaptureMode:%s.', [BoolToStr(FLiveCaptureMode, True)]));
    {$ENDIF}
  end;
  Result := S_OK;
end;

function TGMSVUMeterRenderer.DetermineTimingMode(OutputPin: IPin; IsLiveCaptureMode: Boolean): HRESULT;
var
  PinInfo: TPinInfo;
  Filter: IBaseFilter;

  MiscFlags: IAMFilterMiscFlags;
  Flags: Cardinal;
  PushSrc: IAMPushSource;

  PropsSet: IKsPropertySet;
  Returned: DWORD;
  PinCategory: TGUID;

  EnumPins: IEnumPins;
  Pin, PinUp: IPin;
  PinDir: TPinDirection;
begin
  Assert(OutputPin <> nil);

  {$IFDEF DEBUG}
    DbgLog(Self, 'DetermineTimingMode. Enter.');
  {$ENDIF}

  Result := OutputPin.QueryPinInfo(PinInfo);
  if Failed(Result) then exit;

  if (PinInfo.pFilter = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

	// Got upstream filter
  Filter := PinInfo.pFilter;
  PinInfo.pFilter := nil;

	// Check this filter on "live source"
	// A filter is considered to be a live source if either of the following are true:
	// - The filter returns the AM_FILTER_MISC_FLAGS_IS_SOURCE flag from the IAMFilterMiscFlags::GetMiscFlags method, AND at least one of its output pins exposes the IAMPushSource interface.
	// - The filter exposes the IKsPropertySet interface and has a capture pin (PIN_CATEGORY_CAPTURE). See Pin Property Set for more information.

	// First
  Filter.QueryInterface(IID_IAMFilterMiscFlags, MiscFlags);
//  MiscFlags := IAMFilterMiscFlags(Filter);
  if (MiscFlags <> nil) then
  begin
    Flags := MiscFlags.GetMiscFlags;
    if (Flags = AM_FILTER_MISC_FLAGS_IS_SOURCE) then
    begin
      PushSrc := IAMPushSource(OutputPin);
      if (PushSrc <> nil) then
      begin
				// Live source
				IsLiveCaptureMode := True;
        {$IFDEF DEBUG}
          DbgLog(Self, 'DetermineTimingMode. Mode is Live. First variant.');
        {$ENDIF}
				Result := S_OK;
        exit;
      end;
    end;
  end;

	// Second
  Filter.QueryInterface(IID_IKsPropertySet, PropsSet);
//  PropsSet := IKsPropertySet(Filter);
  if (PropsSet <> nil) then
  begin
		// Try to retrieve the pin category.
    Returned := 0;
    Result := PropsSet.Get(AMPROPSETID_Pin, AMPROPERTY_PIN_CATEGORY, nil, 0,
                           PinCategory, SizeOf(TGUID), Returned);
    if Succeeded(Result) then
    begin
		  // Live source
			IsLiveCaptureMode := True;
      {$IFDEF DEBUG}
        DbgLog(Self, 'DetermineTimingMode. Mode is Live. Second variant.');
      {$ENDIF}
      Result := S_OK;
      exit;
    end;
  end;

	//	let's enum it's pins and found input ones
  Result := Filter.EnumPins(EnumPins);
  if Failed(Result) then exit;

  while (EnumPins.Next(1, Pin, 0) = S_OK) do
  begin
    Result := Pin.QueryDirection(PinDir);
    if Failed(Result) then exit;

    if (PinDir = PINDIR_INPUT) then
    begin
      Result := Pin.ConnectedTo(PinUp);
      if (Succeeded(Result)) and (PinUp <> nil) then
      begin
				// this is input pin connected to upstream filter
				// check it recursively
				Result := DetermineTimingMode(PinUp, IsLiveCaptureMode);
				if (Succeeded(Result)) then
        begin
          {$IFDEF DEBUG}
            DbgLog(Self, 'DetermineTimingMode. Got info from upstream, returning.');
          {$ENDIF}
          Result := S_OK;
          exit;
        end;
      end;
    end;
  end;
  Pin := nil;

	// this is not live source and it has not connected input pins
	// so set playback mode

	IsLiveCaptureMode := False;
  {$IFDEF DEBUG}
    DbgLog(Self, 'DetermineTimingMode. Mode is Playback.');
  {$ENDIF}
	Result := S_OK;
end;

function TGMSVUMeterRenderer.RegisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT;
var
  PNewHandler: PWindowMessage;
begin
  FParamLock.Lock;
  try
    PNewHandler := New(PWindowMessage);
    PNewHandler^.hWnd := HWND(Window);
    PNewHandler^.uMsg := Message;
    FWindowsHandlers.Add(PNewHandler);
  finally
    FParamLock.UnLock;
  end;
	Result := S_OK;
end;

function TGMSVUMeterRenderer.UnregisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT;
var
  I: Integer;
  PNewHandler: PWindowMessage;
begin
  FParamLock.Lock;
  try
    for I := FWindowsHandlers.Count - 1 downto 0 do
    begin
      PNewHandler := FWindowsHandlers[I];
      if (PNewHandler^.hWnd = HWND(Window)) then
      begin
        FWindowsHandlers.Remove(PNewHandler);
        Dispose(PNewHandler);
        Result := S_OK;
        exit;
      end;
    end;
  finally
    FParamLock.UnLock;
  end;
	Result := E_INVALIDARG;
end;

function TGMSVUMeterRenderer.RegisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT;
begin
  Assert(EventHandler <> nil);

  FParamLock.Lock;
  try
    FEventHandlers.Add(Pointer(EventHandler));
  finally
    FParamLock.UnLock;
  end;
	Result := S_OK;
end;

function TGMSVUMeterRenderer.UnregisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT;
var
  I: Integer;
  Handler: IGMSVUMeterRenderCallback;
begin
  FParamLock.Lock;
  try
    for I := FEventHandlers.Count - 1 downto 0 do
    begin
      Handler := IGMSVUMeterRenderCallback(FEventHandlers[I]);
      if (Handler = EventHandler) then
      begin
        FEventHandlers.Remove(Pointer(Handler));
        Handler := nil;
        Result := S_OK;
        exit;
      end;
    end;
  finally
    FParamLock.UnLock;
  end;
	Result := E_INVALIDARG;
end;

function TGMSVUMeterRenderer.GetLastSample(out Sample: TVUMeterSample): HRESULT;
begin
  FParamLock.Lock;
  try
    Sample := FLastSample;
  finally
    FParamLock.UnLock;
  end;
	Result := S_OK;
end;

function TGMSVUMeterRenderer.GetPages(out pages: TCAGUID): HResult;
begin
  Pages.cElems := 1;
  Pages.pElems := CoTaskMemAlloc(SizeOf(TGUID) * Pages.cElems);
  if (Pages.pElems = nil) then
  begin
    Result := E_OUTOFMEMORY;
    exit;
  end;
  Pages.pElems^[0] := CLSID_GMSVUMeterRendererProp;
  Result := S_OK;
end;

initialization
//  AssertErrorProc := AssertProc;

  TBCClassFactory.CreateFilter(TGMSVUMeterDecoder, '_GMSVUMeterDecoder', CLSID_GMSVUMeterDecoder,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 2, @sudpPins);

  TBCClassFactory.CreateFilter(TGMSVUMeterRenderer, '_GMSVUMeterRenderer', CLSID_GMSVUMeterRenderer,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 1, @sudpPins2);

end.
