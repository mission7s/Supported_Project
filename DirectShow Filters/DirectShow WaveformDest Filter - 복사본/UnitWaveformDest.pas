{$DEFINE PERF}       // Show Performace Counter
unit UnitWaveformDest;

interface

uses WMBaseClass, ActiveX, DirectShow9, Windows, MMsystem, Math, System.Classes,
  System.SysUtils, Vcl.AxCtrls, WMUtils;

const
  CLSID_WaveformDest: TGUID = '{3487143E-1B88-408E-B517-2EF59EB367EE}';
  IID_IWaveformDest: TGUID = '{D21715D3-22F5-4E43-870B-A5E35CFBA31E}';

  MEDIATYPE_Waveform: TGUID = '{AC8B6BBA-B203-44A3-825A-7B743E520CC9}';

  MAX_CHANNELS = 8;

const
  // Setup data for filter registration
  sudPinTypes: TRegPinTypes =
  (
  clsMajorType: @MEDIATYPE_Audio;
  clsMinorType: @MEDIASUBTYPE_PCM
  );

  sudPinTypes2: TRegPinTypes =
  (
  clsMajorType: @MEDIATYPE_Stream;
  clsMinorType: @MEDIATYPE_Waveform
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

type
  TWaveformSample = record
    PeakLevel: array[0..MAX_CHANNELS - 1] of Double;
//    Start: Double;
//    Stop: Double;
  end;
  PWaveformSample = ^TWaveformSample;

  IWaveformDest = interface(IunKnown)
  ['{D21715D3-22F5-4E43-870B-A5E35CFBA31E}']
    function SetPeriod(Period: Double): HRESULT; stdcall;
    function GetPeriod(out Period: Double): HRESULT; stdcall;
  end;

  TWaveformDestFilter = class(TBCTransformFilter, IWaveformDest, IPersistStream, ISpecifyPropertyPages)
  private
    FWaveformData: Cardinal;
    FHeader: Cardinal;

    FIsDirty: Boolean;
    FFileVersion: Integer;

    function ProcessInputSample(Sample: IMediaSample): HRESULT;
    function FillOutputSample(OutSample: IMediaSample): HRESULT;
    function DeliverSample(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
    function DeliverCurrentBuffer(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
    procedure ResetArrays;
  protected
    // Waveform period
    FPeriod: Double;

    // Variables used in Waveform calculations
    FPeak: array[0..MAX_CHANNELS - 1] of Double;

    FChannelCount: Integer;
    FCounted: Integer;
    FToCount: Integer;
    FSampleStart: Double;
    FBitsPerSample: Integer;
    FValidBitsPerSample: Integer;
    FIsBufferDiscont: Boolean;

    // Delivery queue
    FOutputQueue: TBCOutputQueue;

    // Private critical section
    FParamLock: TBCCritSec;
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

	  // IWaveformDest methods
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


implementation

uses UnitWaveformDestPropEdit;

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

{ TWaveformDestFilter }

function TWaveformDestFilter.CheckInputType(mtIn: PAMMediaType): HResult;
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

  Result := S_OK;
end;

function TWaveformDestFilter.CheckTransform(mtIn,
  mtOut: PAMMediaType): HResult;
begin
  ASSERT(mtIn <> nil);
  ASSERT(mtOut <> nil);

	if Failed(CheckInputType(mtIn)) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

	if (mtOut^.majortype = MEDIATYPE_Stream) and
		 (mtOut^.subtype = MEDIATYPE_Waveform) and
		 (mtOut^.lSampleSize >= SizeOf(TWaveformSample)) and
     (mtOut^.formattype = FORMAT_None) then
  begin
    Result := S_OK;
    exit;
  end;

	Result := VFW_E_TYPE_NOT_ACCEPTED;
end;

constructor TWaveformDestFilter.Create(ObjectName: string; unk: IUnKnown; const clsid: TGUID);
begin
  inherited Create(ObjectName, Unk, clsid);
  FParamLock := TBCCritSec.Create;

	FBitsPerSample := 0;
	FChannelCount := 0;
	FToCount := 0;
	FSampleStart := -1;
	FPeriod := 0.001;

  FIsDirty := False;

  {$IFDEF DEBUG}
    DbgLog('TWaveformDestFilter. Created.');
  {$ENDIF}

	ResetArrays;
end;

constructor TWaveformDestFilter.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
begin
  Create(Factory.Name, Controller, Factory.ClassID);
end;

destructor TWaveformDestFilter.Destroy;
begin
  {$IFDEF DEBUG}
    DbgLog('TWaveformDestFilter. Destroy.');
  {$ENDIF}

  FParamLock.Free;
  inherited Destroy;
end;

function TWaveformDestFilter.ProcessInputSample(Sample: IMediaSample): HRESULT;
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
    DbgLog(Self, Format('ProcessInputSample. Got sample. Times(msec):%d-%d. Size:%d, Dur:%g msecm IsDisc:%s',
                       [RefTimeToMiliSec(Start), RefTimeToMiliSec(Stop), Len, Len * 1000 / PWfx.nAvgBytesPerSec,
                        BoolToStr(Sample.IsDiscontinuity = S_OK, True)]));
  {$ENDIF}

		FChannelCount := PWfx^.nChannels;
	// reset arrays if need
  if (Sample.IsDiscontinuity = S_OK) or (FChannelCount <> PWfx^.nChannels) then
  begin
    {$IFDEF DEBUG}
      DbgLog(Self, Format('ProcessInputSample. reset arrays. FChannelCount:%d, PWfx^.nChannels:%d', [FChannelCount, PWfx^.nChannels]));
    {$ENDIF}
//		DeliverCurrentBuffer(Sample, FIsBufferDiscont);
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

//  {$IFDEF DEBUG}
//    DbgLog(Self, Format('ProcessInputSample. FSampleStart:%g',
//                        [FSampleStart]));
//  {$ENDIF}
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

function TWaveformDestFilter.FillOutputSample(OutSample: IMediaSample): HRESULT;
var
  PBuffer: PByte;
  Size: Long;
	PWFMSample: PWaveformSample;
  FullScale: Double;
  Start, Stop: TReferenceTime;
  C: Integer;
  Level, LevelDB: Double;
	UnsignedRange, MaxAvailableSignedValue: Int64;
begin
  Assert(OutSample <> nil);
  Result := OutSample.GetPointer(PBuffer);
  if Failed(Result) then exit;

  Size := OutSample.GetActualDataLength;
  if Size < SizeOf(TWaveformSample) then
  begin
    Result := E_FAIL;
    exit;
  end;

  PWFMSample := PWaveformSample(PBuffer);
  FullScale   := Int64(1) shl FValidBitsPerSample;

	//	set times
  if (FWaveformData + FHeader + Size) < (FWaveformData + FHeader ) then
    begin // overflow
      Result := E_FAIL;
      exit;
    end;

  Start := FWaveformData + FHeader;
  Stop   := Start + Size;
  FWaveformData := FWaveformData + Size;

//  ASSERT(pOut.SetTime(@rtStart, @rtEnd) = S_OK);
//
//
//  Start := Trunc(FSampleStart * UNITS);
//  Stop  := Trunc((FSampleStart + FPeriod * FCounted / FToCount) * UNITS);
  Result := OutSample.SetTime(@Start, @Stop);
  if Failed(Result) then exit;

	UnsignedRange := Int64(1) shl FValidBitsPerSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

  for C := FChannelCount to MAX_CHANNELS - 1 do
  begin
		PWFMSample^.PeakLevel[C]   := -FullScale;
  end;

  for C := 0 to FChannelCount - 1 do
  begin
    // peak level
    Level   := -FullScale;
    if (FPeak[C] > 0) then
    begin
      Level := FPeak[C];

      LevelDB := Log10(MaxAvailableSignedValue / FPeak[C]) * 20;
      if (LevelDB <> 0) and (not IsNan(LevelDB)) then LevelDB := -LevelDB;
    end;
    PWFMSample^.PeakLevel[C]   := Level;
  end;

  {$IFDEF DEBUG}
    DbgLog(Self, Format('FillOutputSample. Sample [%p]. Times:%d-%d',
                        [Pointer(OutSample),
                         Start,
                         Stop]));
  {$ENDIF}
	Result := S_OK;
end;

function TWaveformDestFilter.DeliverSample(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
var
  OutSample: IMediaSample;
  Pin: IPin;
  MemPin: IMemInputPin;
  P: Pointer;
  PBuffer: PByte;
  Size: Integer;
  PWFMSample: PWaveformSample;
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
    DbgLog(Self, Format('DecoderDeliverSample. Output sample [%p] is ready for deliver, IsDisc:%s',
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
    if Size < SizeOf(TWaveformSample) then
    begin
      Result := E_FAIL;
      exit;
    end;

    PWFMSample := PWaveformSample(PBuffer);
    {$IFDEF DEBUG}
      DbgLog(Self, Format('DecoderDeliverSample. Sample [%p]',
                          [Pointer(OutSample)]));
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

function TWaveformDestFilter.DeliverCurrentBuffer(Sample: IMediaSample; IsDiscont: Boolean): HRESULT;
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

procedure TWaveformDestFilter.ResetArrays;
var
  I: Integer;
begin
  for I := 0 to MAX_CHANNELS - 1 do
  begin
    FPeak[I] := 0;
  end;
	FCounted := 0;
	FIsBufferDiscont := False;
end;

function TWaveformDestFilter.DecideBufferSize(Allocator: IMemAllocator;
  prop: PAllocatorProperties): HResult;
var
  InProp, Actual: TAllocatorProperties;
begin
  ASSERT(Allocator <> nil);
  ASSERT(prop <> nil);

	// fill manually
	ZeroMemory(@InProp, SizeOf(TAllocatorProperties));
	InProp.cBuffers := 20;
	InProp.cbBuffer := SizeOf(TWaveformSample);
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

function TWaveformDestFilter.GetMediaType(Position: integer;
  out MediaType: PAMMediaType): HResult;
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
	MediaType^.subtype					    := MEDIATYPE_Waveform;
	MediaType^.bFixedSizeSamples		:= TRUE;
	MediaType^.bTemporalCompression	:= False;
	MediaType^.lSampleSize				  := SizeOf(TWaveformSample);
	MediaType^.formattype				    := FORMAT_None;
	MediaType^.pUnk					        := nil;
	MediaType^.cbFormat				      := 0;
	MediaType^.pbFormat				      := nil;

	Result := S_OK;
end;

function TWaveformDestFilter.Receive(pSample: IMediaSample): HResult;
var
  Old: Cardinal;
  HR:	HRESULT;
  Props: PAMSample2Properties;
  Pin: IPin;
  MemPin: IMemInputPin;
begin
  Old := FWaveformData;

  // Check for other streams and pass them on
  {$IFDEF DEBUG}
    DbgLog(Self, 'TWaveformDest, Receive');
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
  HR := ProcessInputSample(pSample);

  // Stop the clock and log it (if PERF is defined)
//  MSR_STOP(FidTransform);

  Result := HR;

  // don't update the count if Deliver() downstream fails.
  if(Result <> S_OK) then FWaveformData := Old;
end;

function TWaveformDestFilter.EndOfStream: HRESULT;
begin
	if (FOutputQueue = nil) then
	begin
    Result := inherited EndOfStream();
    exit;
  end;

	FOutputQueue.EOS;
	Result := S_OK;
end;

function TWaveformDestFilter.BeginFlush: HRESULT;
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

function TWaveformDestFilter.EndFlush: HRESULT;
begin
	if (FOutputQueue = nil) then
	begin
    Result := inherited EndFlush();
    exit;
  end;

	FOutputQueue.EndFlush;
	Result := S_OK;
end;

function TWaveformDestFilter.NewSegment(tStart, tStop: TReferenceTime; dRate: double): HRESULT;
begin
	if (FOutputQueue = nil) then
	begin
    Result := inherited NewSegment(tStart, tStop, dRate);
    exit;
  end;

	FOutputQueue.NewSegment(tStart, tStop, dRate);
end;

// IWaveformDest methods
function TWaveformDestFilter.SetPeriod(Period: Double): HRESULT;
begin
  FParamLock.Lock;
  try
//    if (Period < 0.01) then
//    begin
//      MessageBeep(MB_ICONWARNING);
//      MessageBox(Application.Handle, SPeriodLimit, 'Error', MB_OK or MB_ICONWARNING);
//      Result := E_FAIL;
//      exit;
//    end;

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

function TWaveformDestFilter.GetPeriod(out Period: Double): HRESULT;
begin
  FParamLock.Lock;
  try
	  Period := FPeriod;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

// IPersisStream methods
function TWaveformDestFilter.IsDirty: HRESULT;
begin
  if FIsDirty then Result := S_OK
  else Result := S_FALSE;
end;

function TWaveformDestFilter.Load(const stm: IStream): HRESULT;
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

function TWaveformDestFilter.Save(const stm: IStream; fClearDirty: BOOL): HRESULT;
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

function TWaveformDestFilter.GetSizeMax(out cbSize: Largeint): HRESULT;
begin
  // Allow 24 bytes for version.
  cbSize := 12 * SizeOf(WCHAR) + SizeMax();
  Result := NOERROR;
end;

// IPersist methods
function TWaveformDestFilter.GetClassID(out classID: TCLSID): HResult;
begin
  classID := CLSID_WaveformDest;
  Result := S_OK;
end;

function TWaveformDestFilter.SetDirty(Dirty: Boolean): HRESULT;
begin
  FIsDirty := Dirty;
  Result := NOERROR;
end;

function TWaveformDestFilter.GetSoftwareVersion: DWORD;
begin
  Result := 0;
end;

function TWaveformDestFilter.SizeMax: Integer;
begin
  Result := SizeOf(Double);
end;

// WriteToStream
//
// Writes to the stream (default action is to write nothing)
function TWaveformDestFilter.WriteToStream(pStream: IStream): HRESULT;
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

function TWaveformDestFilter.ReadFromStream(pStream: IStream): HRESULT;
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

function TWaveformDestFilter.GetPages(out pages: TCAGUID): HResult;
begin
  Pages.cElems := 1;
  Pages.pElems := CoTaskMemAlloc(SizeOf(TGUID) * Pages.cElems);
  if (Pages.pElems = nil) then
  begin
    Result := E_OUTOFMEMORY;
    exit;
  end;
  Pages.pElems^[0] := CLSID_WaveformDestProp;
  Result := S_OK;
end;

function TWaveformDestFilter.StartStreaming: HResult;
var
  HR: HRESULT;
begin
  // leave space for the header
  FHeader := sizeof(TRIFFLIST) +
             sizeof(TRIFFCHUNK) +
             FInput.AMMEdiaType.cbFormat +
             sizeof(TRIFFCHUNK);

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

function TWaveformDestFilter.StopStreaming: HResult;
type TByteDynArray = array of Byte;
var
  Stream: IStream;
  DwnstrmInputPin: IPin;
  pb: PByte;
  RiffWave: PRIFFLIST;
  RiffFmt, RiffData : PRIFFCHUNK;
  li, newposition: Int64;
begin
  if not FOutput.IsConnected then
  begin
    Result := E_FAIL;
    exit;
  end;

  DwnstrmInputPin := FOutput.GetConnected;

  if (DwnstrmInputPin = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  Result := DwnstrmInputPin.QueryInterface(IStream, Stream);
  if SUCCEEDED(Result) then
  begin
    GetMem(pb, FHeader);

    RiffWave := PRIFFLIST(pb);
    RiffFmt  := PRIFFCHUNK(Cardinal(RiffWave) + SizeOf(TRIFFLIST));
    RiffData := PRIFFCHUNK((Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)) + FInput.ammediatype.cbFormat);

    RiffData.fcc := FCC('data');
    RiffData.cb := FWaveformData;

    RiffFmt.fcc := FCC('fmt ');
    RiffFmt.cb  := FInput.AMMediaType.cbFormat;
    CopyMemory(Pointer(Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)), FInput.AMMediaType.pbFormat, RiffFmt.cb);

    RiffWave.fcc := FCC('RIFF');
    RiffWave.cb  := FWaveformData + FHeader - sizeof(TRIFFCHUNK);
    RiffWave.fccListType := FCC('WFM1');

    ZeroMemory(@li, sizeof(li));

    newposition := 0;
    Result := Stream.Seek(li, STREAM_SEEK_SET, newposition);
    if SUCCEEDED(Result) then
      Result := Stream.Write(pb, FHeader, nil);
    Stream := nil;
    freemem(pb);
  end;

  // Delete the output queus associated with the pin.
  if (FOutputQueue <> nil) then
    FreeAndNil(FOutputQueue);

  Result := S_OK;
end;

function TWaveformDestFilter.Transform(msIn, msout: IMediaSample): HResult;
begin
//  Result := inherited Transform(msIn, msOut);
  Result := S_OK;
end;

initialization
  TBCClassFactory.CreateFilter(TWaveformDestFilter, '_Waveform Dest', CLSID_WaveformDest,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 2, @sudpPins);

end.
