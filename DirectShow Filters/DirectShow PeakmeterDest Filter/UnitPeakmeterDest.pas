{$DEFINE PERF}       // Show Performace Counter
unit UnitPeakmeterDest;

interface

uses WMBaseClass, ActiveX, DirectShow9, Windows, MMsystem, Math, System.Classes,
  System.SysUtils, Vcl.AxCtrls, WMUtils;

const
  CLSID_PeakmeterDest: TGUID = '{AB6B3560-BA1B-496A-8587-EE9BBB7DE9D3}';
  IID_IPeakmeterDest: TGUID = '{19577B93-12EB-4C2D-AF9D-718C912D9A3F}';

  MEDIASUBTYPE_Peakmeter: TGUID = '{E5A5B2E5-63B7-40D2-BA91-75A5B90B7EDE}';

  MAX_CHANNELS = 8;

  DELIMETER_HEADER = '{';
  DELIMETER_FOOTER = '}';
  DELIMETER_DATA_HEADER = '[';
  DELIMETER_DATA_FOOTER = ']';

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
  clsMinorType: @MEDIASUBTYPE_Peakmeter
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
  IPeakmeterDest = interface(IunKnown)
  ['{D21715D3-22F5-4E43-870B-A5E35CFBA31E}']
    function SetPeriod(Period: Double): HRESULT; stdcall;
    function GetPeriod(out Period: Double): HRESULT; stdcall;
  end;

  TPeakmeterDestOutputPin = class(TBCTransformOutputPin)
  public
    constructor Create(Filter: TBCTransformFilter; out hr: HResult);
    function EnumMediaTypes(out ppEnum: IEnumMediaTypes): HResult; override; stdcall;
    function CheckMediaType(pmt: PAMMediaType): HResult; override;
  end;

  TPeakmeterDestFilter = class(TBCTransformFilter)
  private
    FHeaderSize: Cardinal;
    FPeakmeterData: Cardinal;

    procedure ResetArrays;
  protected
    // Peakmeter period
    FPeriod: Double;
//    FPeakmeterFactor: Double;

    // Variables used in Peakmeter calculations
    FPeaks: array[0..MAX_CHANNELS - 1] of Int64;
//    FPeakOrgValues: array[0..MAX_CHANNELS - 1] of UInt64;

    PeakLevel: array[0..MAX_CHANNELS - 1] of Double;
    PeakLevelDB: array[0..MAX_CHANNELS - 1] of Double;

    FChannelCount: DWORD;
    FSamplesPerSec: DWORD;
    FBitsPerSample: Word;
    FValidBitsPerSample: Word;
    FBlockAlign: Word;
//    FFullScaleDb: Double;
    FFullScale: Int64;

    FCounted: Integer;
    FToCount: Integer;

    function WriteHeader: HResult;
    function WriteFooter: HResult;
  public
    constructor Create(Unk: IUnKnown; out hr: HResult);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;

    function FillDestBuffer(DestBuffer: Pointer; out DestSize: Cardinal): HRESULT;
    function Copy(Source, Dest: IMediaSample): HResult;

    function Transform(pIn, pOut: IMediaSample): HResult; overload; override;
    function Receive(Sample: IMediaSample): HResult; override;

    function CheckInputType(mtIn: PAMMediaType): HResult; override;
    function CheckTransform(mtIn, mtOut: PAMMediaType): HResult; override;
    function GetMediaType(Position: integer; out MediaType: PAMMediaType): HResult; override;

    function DecideBufferSize(Alloc: IMemAllocator; Properties: PAllocatorProperties): HResult; override;

    function StartStreaming: HResult; override;
    function StopStreaming: HResult; override;

    function CompleteConnect(direction: TPinDirection; ReceivePin: IPin): HResult; override;
  end;

implementation

uses UnitPeakmeterDestPropEdit;

{ TPeakmeterDestOutputPin }

function TPeakmeterDestOutputPin.CheckMediaType(pmt: PAMMediaType): HResult;
begin
  if IsEqualGUID(pmt.majortype, MEDIATYPE_Stream) and IsEqualGUID(pmt.subtype, MEDIASUBTYPE_Peakmeter) then
       Result := S_OK
  else Result := S_FALSE;
end;

constructor TPeakmeterDestOutputPin.Create(Filter: TBCTransformFilter;
  out hr: HResult);
begin
  inherited Create('PeakmeterDest output pin', Filter, hr, 'Out');
end;

function TPeakmeterDestOutputPin.EnumMediaTypes(
  out ppEnum: IEnumMediaTypes): HResult;
begin
  Result := inherited EnumMediaTypes(ppEnum);
end;

{ TPeakmeterDestFilter }

function TPeakmeterDestFilter.WriteHeader: HResult;
var
  Stream: IStream;
  DwnstrmInputPin: IPin;
  pb: PByte;
  HeaderString: AnsiString;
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
    HeaderString := DELIMETER_HEADER +
                    Format('"Channel":%d', [FChannelCount]) + ',' +
//                    Format('"FullScaleDb":%f', [FFullScaleDb]) + ',';
                    Format('"FullScale":%d', [FFullScale]) + ',';
    FHeaderSize := Length(HeaderString);

    GetMem(pb, FHeaderSize);
    try
      CopyMemory(pb, PAnsiChar(HeaderString), FHeaderSize);

      ZeroMemory(@li, sizeof(li));

      newposition := 0;
      Result := Stream.Seek(li, STREAM_SEEK_SET, newposition);
      if SUCCEEDED(Result) then
        Result := Stream.Write(pb, FHeaderSize, nil);
      Stream := nil;
    finally
      freemem(pb);
    end;

    DwnstrmInputPin := nil;
  end;
end;

function TPeakmeterDestFilter.WriteFooter: HResult;
var
  Stream: IStream;
  DwnstrmInputPin: IPin;
  pb: PByte;
  FooterString: AnsiString;
  FooterSize: Cardinal;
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
    FooterString := DELIMETER_DATA_FOOTER + DELIMETER_FOOTER;
    FooterSize := Length(FooterString);

    GetMem(pb, FooterSize);
    try
      CopyMemory(pb, PAnsiChar(FooterString), FooterSize);

      ZeroMemory(@li, sizeof(li));

      newposition := 0;
      Result := Stream.Seek(li, STREAM_SEEK_END, newposition);
      if SUCCEEDED(Result) then
        Result := Stream.Write(pb, FooterSize, nil);
      Stream := nil;
    finally
      freemem(pb);
    end;

    DwnstrmInputPin := nil;
  end;
end;

function TPeakmeterDestFilter.CheckInputType(mtIn: PAMMediaType): HResult;
var
  PWfxIn, PWfxInput: PWaveFormatEx;
begin
//--- 2015.06.22 start, sb lee
//  if IsEqualGUID(mtIn^.formattype, FORMAT_WaveFormatEx) then
//       Result := S_OK
//  else Result := S_FALSE;

  if IsEqualGUID(mtIn^.formattype, FORMAT_WaveFormatEx) then
  begin
    PWfxIn := mtIn^.pbFormat;
    if (PWfxIn = nil) then
    begin
      Result := S_FALSE;
      exit;
    end;

    if (PWfxIn^.wFormatTag = WAVE_FORMAT_PCM) or
       (PWfxIn^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
    begin
      // if start streaming then changed wave format buf fix (eg, nSamplesPerSec) - except wFormatTag, cbSize
      if (FInput.AMMediaType^.pbFormat <> nil) then
      begin
        PWfxInput := FInput.AMMediaType^.pbFormat;

        if (PWfxIn^.nChannels <> PWfxInput^.nChannels) then
          PWfxInput^.nChannels := PWfxIn^.nChannels;

        if (PWfxIn^.nSamplesPerSec <> PWfxInput^.nSamplesPerSec) then
          PWfxInput^.nSamplesPerSec := PWfxIn^.nSamplesPerSec;

        if (PWfxIn^.nAvgBytesPerSec <> PWfxInput^.nAvgBytesPerSec) then
          PWfxInput^.nAvgBytesPerSec := PWfxIn^.nAvgBytesPerSec;

        if (PWfxIn^.nBlockAlign <> PWfxInput^.nBlockAlign) then
          PWfxInput^.nBlockAlign := PWfxIn^.nBlockAlign;

        if (PWfxIn^.wBitsPerSample <> PWfxInput^.wBitsPerSample) then
          PWfxInput^.wBitsPerSample := PWfxIn^.wBitsPerSample;
      end;

      Result := S_OK;
    end
    else
      Result := S_FALSE;
  end
  else Result := S_FALSE;
//--- 2015.06.22 end, sb lee
end;

function TPeakmeterDestFilter.CheckTransform(mtIn,
  mtOut: PAMMediaType): HResult;
begin
  Result := CheckInputType(mtIn);
  if FAILED(Result) then exit;
  Result := NOERROR;
end;

function TPeakmeterDestFilter.CompleteConnect(direction: TPinDirection;
  ReceivePin: IPin): HResult;
begin
  Result := S_OK;
end;

function TPeakmeterDestFilter.FillDestBuffer(DestBuffer: Pointer; out DestSize: Cardinal): HRESULT;
var
  PBuffer: PByte;
  Size: Long;
  FullScale, FullScaleDB: Double;
  Start, Stop: TReferenceTime;
  C: Integer;
  Level, LevelDB: Double;
	UnsignedRange, MaxAvailableSignedValue: Int64;
begin
//  PDouble(DestBuffer)^.

//  {$IFDEF DEBUG}
//    DbgLog(Self, Format('FillOutputSample. sample [%p]. Times:%g-%g, Channels:%d.',
//                        [Pointer(OutSample),
//                         PWFMSample^.Start * 1000,
//                         PWFMSample^.Stop * 1000,
//                         PWFMSample^.Count]));
//  {$ENDIF}
	Result := S_OK;
end;

function TPeakmeterDestFilter.Copy(Source, Dest: IMediaSample): HResult;
var
  SourceBuffer, DestBuffer: PBYTE;
  SourceSize, DestSize: LongInt;
  TimeStart, TimeEnd: TReferenceTime;
  MediaStart, MediaEnd: int64;
  MediaType: PAMMediaType;
  DataLength: Integer;

//  PWfx: PWaveFormatEx;
//  PWfxExt: PWaveFormatExtensible;
  Samples, Absoluter: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  BytesPerSample: Integer;

  I, C, J: Integer;
  X, OrgX: Int64;
  S: AnsiString;

  LevelDB: Double;
  DestString: AnsiString;
begin
//  // Copy the sample data
//  SourceSize := Source.GetActualDataLength;
//
//{$ifdef DEBUG}
//  ASSERT(Dest.GetSize >= SourceSize);
//{$endif}
//
//  Source.GetPointer(SourceBuffer);
//  Dest.GetPointer(DestBuffer);
//
//  CopyMemory(DestBuffer, SourceBuffer, SourceSize);
//
//  // Copy the sample times
//
//  if (NOERROR = Source.GetTime(TimeStart, TimeEnd)) then
//    Dest.SetTime(@TimeStart, @TimeEnd);
//
//  if (Source.GetMediaTime(MediaStart,MediaEnd) = NOERROR) then
//    Dest.SetMediaTime(@MediaStart, @MediaEnd);
//
//  // Copy the media type
//  Source.GetMediaType(MediaType);
//  Dest.SetMediaType(MediaType);
//  DeleteMediaType(MediaType);
//
//  // Copy the actual data length
//  DataLength := Source.GetActualDataLength;
//  Dest.SetActualDataLength(DataLength);
//  result := NOERROR;
//
//  exit;
//
  DestSize := 0;

  // Peakmeter the sample data
  SourceSize := Source.GetActualDataLength;

{$ifdef DEBUG}
  ASSERT(Dest.GetSize >= SourceSize);
{$endif}

  Result := Source.GetPointer(SourceBuffer);
  if Failed(Result) then exit;

  Result := Dest.GetPointer(DestBuffer);
  if Failed(Result) then exit;

{  Result := Source.GetTime(TimeStart, TimeEnd);
  if Failed(Result) then exit;

  Result := Dest.SetTime(@TimeStart, @TimeEnd);
  if Failed(Result) then exit; }

{  if (NOERROR = Source.GetTime(TimeStart, TimeEnd)) then
    Dest.SetTime(@TimeStart, @TimeEnd); }

{  Result := Source.GetMediaTime(MediaStart, MediaEnd);
  if Failed(Result) then exit;

  Result := Dest.SetMediaTime(@MediaStart, @MediaEnd);
  if Failed(Result) then exit; }

{  if (Source.GetMediaTime(MediaStart,MediaEnd) = NOERROR) then
    Dest.SetMediaTime(@MediaStart, @MediaEnd); }

{  Result := Source.GetMediaType(MediaType);
  if Failed(Result) then exit;

  if MediaType = nil then
	  MediaType := FInput.AMMediaType;

	PWfx := MediaType^.pbFormat;
	if (PWfx = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  FChannelCount  := PWfx^.nChannels;
  FBitsPerSample := PWfx^.wBitsPerSample;
  FValidBitsPerSample := FBitsPerSample;
	if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
	begin
		PWfxExt := MediaType.pbFormat;
    FValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
  end;

  if not (FValidBitsPerSample in [8, 16, 20, 24, 32]) then
  begin
    Result := E_FAIL;
    exit;
  end;

//	FToCount := Trunc(1 / FPeakmeterFactor);
	FToCount := Trunc(FPeriod * PWfx^.nSamplesPerSec); }

	FToCount := Trunc(FPeriod * FSamplesPerSec);

  Samples := SourceSize div FBlockAlign;
	UnsignedRange := Int64(1) shl FValidBitsPerSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

//	FToCount := 100;//Trunc(FPeakmeterFactor * Samples);

	BytesPerSample := FValidBitsPerSample div 8;
  for I := 0 to Samples - 1 do
  begin
{    if (FSampleStart < 0.9) then
      FSampleStart := DoubleStart + (I / PWfx^.nSamplesPerSec); }

    for C := 0 to FChannelCount - 1 do
    begin
      X := 0;
      if (FValidBitsPerSample = 8) and (FBitsPerSample = 8) then
      begin
        X := PByte(SourceBuffer)^;
        Inc(PByte(SourceBuffer));
      end
      else if (FValidBitsPerSample <= 64) and (FBitsPerSample <= 64) then
      begin
				for J := 0 to BytesPerSample - 1 do
        begin
          X := X + PByte(SourceBuffer)^ shl (J * 8);
          Inc(PByte(SourceBuffer));
        end;
				if (FBitsPerSample > FValidBitsPerSample) then
				begin
        	// shift padded bits
					X := X shr (FBitsPerSample - FValidBitsPerSample);
				end;
      end;

      OrgX := X;
			// restore twos-complement arithmetics
			if (X > MaxAvailableSignedValue) then
				X := UnsignedRange - X;
			X := Abs(X);

      if (X > FPeaks[C]) then
      begin
        FPeaks[C] := X;
//        FPeakOrgValues[C] := OrgX;
      end;
    end;

    Inc(FCounted);
    //	May be counted enough number of samples?
    if (FCounted >= FToCount) then
    begin
      DestString := '';
//      if (FPeakmeterData > 0) then DestString := DELIMETER;

      for C := 0 to FChannelCount - 1 do
      begin
{        LevelDB := -FFullScaleDB;
        if (FPeaks[C] > 0) then
        begin
          LevelDB := Log10(MaxAvailableSignedValue / FPeaks[C]) * 20;
          if (LevelDB <> 0) and (not IsNan(LevelDB)) then LevelDB := -LevelDB;
        end;

        if (FPeakmeterData = 0) and (C = 0) then
          DestString := '"Data":' + DELIMETER_DATA_HEADER + Format('%f', [LevelDB])
        else
          DestString := DestString + Format(',%f', [LevelDB]); }

        if (FPeakmeterData = 0) and (C = 0) then
          DestString := '"Data":' + DELIMETER_DATA_HEADER + Format('%d', [FPeaks[C]])
        else
          DestString := DestString + Format(',%d', [FPeaks[C]]);
      end;
      DestSize := Length(DestString);
      CopyMemory(DestBuffer, PAnsiChar(DestString), DestSize);
      ResetArrays;
      FCounted := 0;
    end;
  end;

  // Copy the media type
//  Source.GetMediaType(MediaType);
//  Dest.SetMediaType(MediaType);
//  DeleteMediaType(MediaType);

  // Copy the actual data length
//  DataLength := Source.GetActualDataLength;
  Result := Dest.SetActualDataLength(DestSize);
  Result := NOERROR;








  exit;
  // Copy the sample data
  SourceSize := Source.GetActualDataLength;

{$ifdef DEBUG}
  ASSERT(Dest.GetSize >= SourceSize);
{$endif}

  Source.GetPointer(SourceBuffer);
  Dest.GetPointer(DestBuffer);

  CopyMemory(DestBuffer, SourceBuffer, SourceSize);

  // Copy the sample times

  if (NOERROR = Source.GetTime(TimeStart, TimeEnd)) then
    Dest.SetTime(@TimeStart, @TimeEnd);

  if (Source.GetMediaTime(MediaStart,MediaEnd) = NOERROR) then
    Dest.SetMediaTime(@MediaStart, @MediaEnd);

  // Copy the media type
  Source.GetMediaType(MediaType);
  Dest.SetMediaType(MediaType);
  DeleteMediaType(MediaType);

  // Copy the actual data length
  DataLength := Source.GetActualDataLength;
  Dest.SetActualDataLength(DataLength);
  Result := NOERROR;
end;

constructor TPeakmeterDestFilter.Create(Unk: IInterface; out hr: HResult);
var
  pOut: TPeakmeterDestOutputPin;
  pIn : TBCTransformInputPin;
begin
  inherited Create('PeakmeterDest filter', Unk, CLSID_PeakmeterDest);
  ASSERT(FOutput = nil);
  if SUCCEEDED(hr) then
  begin
      // Create an output pin so we can have control over the connection
      // media type.
      pOut := TPeakmeterDestOutputPin.Create(self, hr);
      if(pOut <> nil) then
        begin
          if SUCCEEDED(hr) then
               FOutput := pOut
          else pOut.Free;
        end
      else
        hr := E_OUTOFMEMORY;
      //
      // NOTE!: If we've created our own output pin we must also create
      // the input pin ourselves because the CTransformFilter base class
      // will create an extra output pin if the input pin wasn't created.
      //
      pIn := TBCTransformInputPin.Create('Transform input pin',
                                          self,  // Owner filter
                                          hr,    // Result code
                                          'In'); // Pin name
      // a failed return code should delete the object
      if (pIn <> nil) then
        begin
          if SUCCEEDED(hr) then
               FInput := pIn
          else pIn.Free;
        end
      else
        hr := E_OUTOFMEMORY;
  end;

//  FPeakmeterFactor := 0.005; // 0.5%
  FPeriod  := 0.07;
	FCounted := 0;
	FToCount := 0;

	ResetArrays;
end;

constructor TPeakmeterDestFilter.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var hr: HResult;
begin
  Create(Controller, hr);
end;

procedure TPeakmeterDestFilter.ResetArrays;
var
  I: Integer;
begin
  for I := 0 to MAX_CHANNELS - 1 do
  begin
    FPeaks[I] := 0;
//    FPeakOrgValues[I] := 0;
  end;
end;

function TPeakmeterDestFilter.DecideBufferSize(Alloc: IMemAllocator;
  Properties: PAllocatorProperties): HResult;
var
  InProps, Actual: TAllocatorProperties;
  InAlloc: IMemAllocator;
begin
  // Is the input pin connected
  if not FInput.IsConnected then
    begin
      Result := E_UNEXPECTED;
      exit;
    end;

  ASSERT(Alloc <> nil);
  ASSERT(Properties <> nil);

  Properties.cBuffers := 1;
  Properties.cbAlign  := 1;

  // Get input pin's allocator size and use that
  Result := FInput.GetAllocator(InAlloc);
  if SUCCEEDED(Result) then
  begin
    Result := InAlloc.GetProperties(InProps);
    if SUCCEEDED(Result) then
      Properties.cbBuffer := InProps.cbBuffer;
    InAlloc := nil;
  end;

  if FAILED(Result) then exit;

  ASSERT(Properties.cbBuffer <> 0);

  // Ask the allocator to reserve us some sample memory, NOTE the function
  // can succeed (that is return NOERROR) but still not have allocated the
  // memory that we requested, so we must check we got whatever we wanted

  Result := Alloc.SetProperties(Properties^, Actual);
  if FAILED(Result) then exit;

  ASSERT(Actual.cBuffers = 1);

  if (Properties.cBuffers > Actual.cBuffers) or
     (Properties.cbBuffer > Actual.cbBuffer) then
  Result := E_FAIL else
  Result := NOERROR;
end;

function TPeakmeterDestFilter.GetMediaType(Position: integer;
  out MediaType: PAMMediaType): HResult;
begin
  ASSERT((Position = 0) or (Position = 1));
  if(Position = 0) then
  begin
    MediaType.majortype := MEDIATYPE_Stream;
    MediaType.Subtype   := MEDIASUBTYPE_Peakmeter;
    Result := S_OK;
    exit;
  end;
  Result := VFW_S_NO_MORE_ITEMS;
end;

function TPeakmeterDestFilter.Receive(Sample: IMediaSample): HResult;
var Old: Cardinal;
begin
  Old := FPeakmeterData;
  Result := inherited Receive(Sample);
  // don't update the count if Deliver() downstream fails.
  if(Result <> S_OK) then FPeakmeterData := Old;
end;

function TPeakmeterDestFilter.StartStreaming: HResult;
var
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
begin
  Result := inherited StartStreaming;
  if (Failed(Result)) then exit;

  if (not FInput.IsConnected) then
  begin
    Result := E_FAIL;
    exit;
  end;

  if (FInput.AMMediaType = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  PWfx := FInput.AMMediaType^.pbFormat;
  if (PWfx = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  FChannelCount  := PWfx^.nChannels;
  FSamplesPerSec := PWfx^.nSamplesPerSec;
  FBitsPerSample := PWfx^.wBitsPerSample;
  FValidBitsPerSample := FBitsPerSample;
  if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
  begin
    PWfxExt := FInput.AMMediaType^.pbFormat;
    FValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
  end;

  if not (FValidBitsPerSample in [8, 16, 20, 24, 32]) then
  begin
    Result := E_FAIL;
    exit;
  end;

  FBlockAlign := PWfx^.nBlockAlign;

//  FFullScaleDb := 6.02 * FValidBitsPerSample;
  FFullScale := Int64(1) shl FValidBitsPerSample;;

  ResetArrays;
  FHeaderSize := 0;
  FPeakmeterData := 0;
	FCounted := 0;

  Result := WriteHeader;
  if (Failed(Result)) then exit;

  Result := S_OK;
end;

function TPeakmeterDestFilter.StopStreaming: HResult;
begin
  Result := inherited StopStreaming;
  if (Failed(Result)) then exit;

  Result := WriteFooter;
  Result := S_OK;
end;

function TPeakmeterDestFilter.Transform(pIn, pOut: IMediaSample): HResult;
var
  rtStart, rtEnd: TReferenceTime;
  Actual: Cardinal;
begin
  // First just copy the data to the output sample
  Result := Copy(pIn, pOut);
  if FAILED(Result) then exit;

  // Prepare it for writing
  Actual := pOut.GetActualDataLength;

  if (FPeakmeterData + FHeaderSize + Actual) < (FPeakmeterData + FHeaderSize) then
  begin // overflow
    Result := E_FAIL;
    exit;
  end;

  rtStart := FPeakmeterData + FHeaderSize;
  rtEnd   := rtStart + Actual;
  FPeakmeterData := FPeakmeterData + Actual;

  ASSERT(pOut.SetTime(@rtStart, @rtEnd) = S_OK);

  Result := S_OK;
end;

initialization
  TBCClassFactory.CreateFilter(TPeakmeterDestFilter, '_Peakmeter Dest', CLSID_PeakmeterDest,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 2, @sudpPins);

end.
