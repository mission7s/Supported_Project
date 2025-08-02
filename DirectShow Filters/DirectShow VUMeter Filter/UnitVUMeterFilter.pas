{$DEFINE PERF}       // Show Performace Counter
unit UnitVUMeterFilter;

interface

uses
  WMBaseClass, DirectSound, ActiveX, Math, Windows, SysUtils, Classes, Contnrs,
  Vcl.AxCtrls, DirectShow9, MMSystem, WMUtils;

const
  CLSID_GMSVUMeterDecoder: TGUID = '{F4DB22E5-5632-455C-81AB-ACA756711DB3}';
  CLSID_GMSVUMeterRenderer: TGUID = '{BAFFAB67-85A0-4C2F-A3E3-7835F3FA7B77}';

  MEDIATYPE_VUMeter: TGUID = '{B712CC0D-178B-41C9-94C2-6A9B546999A4}';

  IID_IGMSVUMeterDecoder: TGUID = '{0A065C8C-E33D-458A-B1CA-7EFC0895A887}';
  IID_IGMSVUMeterRenderCallback: TGUID = '{CFD7FEDC-3AC5-4189-BB21-9932F59CBC62}';
  IID_IGMSVUMeterRenderer: TGUID = '{1C85C4F3-E10C-467A-8603-46D56814C0EE}';

  MAX_CHANNELS = 8;

type
  // base word types
  Int24 = record
     case vType: Integer of
        0:(vtSmallInt: SmallInt; vtShortInt: ShortInt);
  end;
  PInt24 = ^Int24;

  TVUMeterSample = record
    PeakLevel: array[0..7] of Double;
    RMSLevel: array[0..7] of Double;
    IsClipped: array[0..7] of Byte;
    Start: Double;
    Stop: Double;
    FullScale: Double;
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
    function RegisterWinMessage(Window: LONG_PTR; Message: Integer): HRESULT; stdcall;
    function UnregisterWinMessage(Window: LONG_PTR; Message: Integer): HRESULT; stdcall;
    function RegisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; stdcall;
    function UnregisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; stdcall;
    function GetLastSample(out pSample: PVUMeterSample): HRESULT; stdcall;
  end;

  TGMSVUMeterDecoder = class(TBCTransformFilter, IPersistStream, {ISpecifyPropertyPages, }IGMSVUMeterDecoder)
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
    FIsBufferDiscont: Boolean;

    //  Delivery queue
    FOutputQueue: TBCOutputQueue;

    // Private critical section
    FParamLock: TBCCritSec;
  public
    constructor Create(ObjectName: string; unk: IUnKnown; const clsid: TGUID);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;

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
    function ReadFromStream(out pStream: IStream): HRESULT; virtual;

    // ISpecifyPropertyPages method
//    STDMETHODIMP GetPages(CAUUID *pPages);
  end;

implementation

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
  wsprintf(Buf, '%011d', n);
  Result := pStream.Write(@Buf, SizeOf(WCHAR) * 12, nil);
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

constructor TGMSVUMeterDecoder.Create(ObjectName: string; unk: IUnKnown;
  const clsid: TGUID);
begin
  inherited Create(ObjectName,Unk,clsid);
	FBitsPerSample := 0;
	FChannelCount := 0;
	FToCount := 0;
	FSampleStart := -1;
	FPeriod := 0.2;

  FIsDirty := False;

//	FOutputQueue := TQueue.Create;

//	LOG((_T("CgsVUMeterDecoderFilter. Created. Line:%d"), __LINE__));
	ResetArrays;
end;

constructor TGMSVUMeterDecoder.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
begin
  Create(Factory.Name, Controller, Factory.ClassID);
end;

function TGMSVUMeterDecoder.ProcessInputSample(Sample: IMediaSample): HRESULT;
var
  pmt: PAMMediaType;
  mt: TAMMediaType;
  Start, Stop: Int64;
  DoubleStart, DoubleStop: Double;
	PBuffer: Pointer;
  P: PByte;
  Len: Longint;
  PWfx: PWaveFormatEx;
  Samples, Absoluter: Integer;
  I, C: Integer;

  PX8: PByte;
  PX16: PSmallInt;
  PX24: PInt24;
  PX32: PInteger;
  PX64: PDouble;
  X: Double;

  Val: Integer;


  function AMP(Val: Integer): Integer;
  begin
    Result := Absoluter and Val;
  end;

begin
	// Look for format changes from the video renderer.
  Result := Sample.GetMediaType(pmt);
  if Succeeded(Result) then
  begin
    // Notify our own output pin about the new type.
    FInput.SetMediaType(pmt);
    DeleteMediaType(pmt);
  end;

	Result := FInput.ConnectionMediaType(mt);
  if Failed(Result) then exit;

  Result := Sample.GetTime(Start, Stop);
  if Failed(Result) then exit;

  DoubleStart := Start / UNITS;
  DoubleStop  := Stop / UNITS;

  Result := Sample.GetPointer(PByte(PBuffer));
  if Failed(Result) then exit;

  Len := Sample.GetActualDataLength;
	PWfx := mt.pbFormat;

  FBitsPerSample := PWfx^.wBitsPerSample;
	if (PWfx = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

	// reset arrays if need
  if (Sample.IsDiscontinuity = S_OK) or (FChannelCount <> PWfx^.nChannels) then
  begin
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

  case PWfx^.wBitsPerSample of
    16: Samples := Trunc(Len / SizeOf(SmallInt) / FChannelCount);
    24: Samples := Trunc(Len / SizeOf(Int24) / FChannelCount);
    32: Samples := Trunc(Len / SizeOf(Integer) / FChannelCount);
    64: Samples := Trunc(Len / SizeOf(Double) / FChannelCount);
    else exit;
  end;

  case PWfx^.wBitsPerSample of
    16: PX16 := PBuffer;
    24: PX24 := PBuffer;
    32: PX32 := PBuffer;
    64: PX64 := PBuffer;
    else exit;
  end;

  for I := 0 to Samples do
  begin
    if (FSampleStart = -1) then
      FSampleStart := DoubleStart + (I / PWfx^.nSamplesPerSec);

    for C := 0 to FChannelCount - 1 do
    begin
      case PWfx^.wBitsPerSample of
        8:
          begin
            PX8 := PByte(pBuffer);
            Inc(PX8);
            X := Abs((PX8^ - $80));
          end;
        16:
          begin
            PX16 := PSmallInt(pBuffer);
            Inc(PX16);
            X := Abs(PX16^);
          end;
        24:
          begin
            PX24 := PInt24(pBuffer);
            Inc(PX24);
            X := Abs((PX24^.vtSmallInt shl 16) + PX24^.vtShortInt);
          end;
        32:
          begin
            PX32 := PInteger(pBuffer);
            Inc(PX32);
            X := Abs(PX32^);
          end;
        64:
          begin
            PX64 := PDouble(pBuffer);
            Inc(PX64);
            X := Abs(PX64^);
          end;
      end;

//      Inc(FSum[C], X * X);
      FSum[C] := FSum[C] + X * X;

      if (X >= $7FFF) then
        Inc(FClipCur[C])
      else if (FClipCur[C] > 0) then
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
  FullScale: Double;
  Start, Stop: TReferenceTime;
  C: Integer;
  DB: Double;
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
  FullScale := 6.02 * FBitsPerSample;
  PMeterSample^.FullScale := FullScale;

	//	set times
  Start := Trunc(PMeterSample^.Start * UNITS);
  Stop  := Trunc(PMeterSample^.Stop * UNITS);
  Result := OutSample.SetTime(@Start, @Stop);

  for C := FChannelCount to MAX_CHANNELS - 1 do
  begin
		PMeterSample^.RMSLevel[C]  := -FullScale;
		PMeterSample^.PeakLevel[C] := -FullScale;
  end;

  for C := 0 to FChannelCount - 1 do
  begin
    // RMS level
 		PMeterSample^.RMSLevel[c] := Sqrt(FSum[C] / FCounted);
    DB := -FullScale;

    if (PMeterSample^.RMSLevel[C] > 0) then
    begin
      DB := Log10($7FFF / PMeterSample^.RMSLevel[C]) * 20;
      if (DB <> 0) then DB := -DB;
    end;
    PMeterSample^.RMSLevel[C] := DB;

    // peak level
    DB := -FullScale;
    if (FPeak[C] > 0) then
    begin
      DB := Log10($7FFF / FPeak[C]) * 20;
      if (DB <> 0) then DB := -DB;
    end;
    PMeterSample^.PeakLevel[C] := DB;

    //now clipping array
    PMeterSample^.IsClipped[C] := Byte(False);
    if (FClipMax[C] > 3) then
      PMeterSample^.IsClipped[C] := Byte(True);
  end;
	Result := S_OK;
end;

function TGMSVUMeterDecoder.DeliverSample(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
var
  OutSample: IMediaSample;
  Pin: IPin;
  MemPin: IMemInputPin;
begin
  Assert(Sample <> nil);
  Assert(FOutput <> nil);

	// Set up the output sample
  Result := InitializeOutputSample(Sample, OutSample);
  if Failed(Result) then exit;

	// Fill sample
	Result := FillOutputSample(OutSample);
  if Failed(Result) then exit;

	OutSample.SetDiscontinuity(IsDiscont);

	// deliver using queue
	if (FOutputQueue <> nil) then
  begin
		// we need to add ref but AddRef is protected member in CComPtr, so make a trick
//    OutSample._AddRef;
		Result := FOutputQueue.Receive(OutSample);
	end
	else
  begin
		// deliver to downstream filter as usually
		Result := FOutput.ConnectedTo(Pin);
		MemPin := IMemInputPin(Pin);
		if (MemPin = nil) then
    begin
			Result := E_POINTER; // reject
		  exit;
    end;
		Result := MemPin.Receive(OutSample);
  end;

  FSampleSkipped := False; // last thing no longer dropped

	// release the output buffer. If the connected pin still needs it,
	// it will have addrefed it itself.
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

	Result := S_OK;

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
    FOutputQueue := TBCOutputQueue.Create(FOutput.GetConnected, HR, False, True);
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
			MemPin := IMemInputPin(Pin);
			if (MemPin <> nil) then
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
  HR := ProcessInputSample(pSample);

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
  Stream: IStream;
begin
  FFileVersion := ReadInt(stm, Result);
  if Failed(Result) then exit;

  Stream := stm;
  Result := ReadFromStream(Stream);
end;

function TGMSVUMeterDecoder.Save(const stm: IStream; fClearDirty: BOOL): HRESULT;
var
  OleStream : TOleStream;
  Writer: TWriter;
  Stream: IStream;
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

function TGMSVUMeterDecoder.ReadFromStream(out pStream: IStream): HRESULT;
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

initialization
  TBCClassFactory.CreateFilter(TGMSVUMeterDecoder, '_GMSVUMeterDecoder', CLSID_GMSVUMeterDecoder,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, nil);
end.
