{$DEFINE PERF}       // Show Performace Counter
unit UnitWaveformDest;

interface

uses WMBaseClass, ActiveX, DirectShow9, Windows, MMsystem, Math, System.Classes,
  System.SysUtils, Vcl.AxCtrls, WMUtils;

const
  CLSID_WaveformDest: TGUID = '{3487143E-1B88-408E-B517-2EF59EB367EE}';
  IID_IWaveformDest: TGUID = '{D21715D3-22F5-4E43-870B-A5E35CFBA31E}';

  MEDIASUBTYPE_Waveform: TGUID = '{AC8B6BBA-B203-44A3-825A-7B743E520CC9}';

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
  clsMinorType: @MEDIASUBTYPE_Waveform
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
  IWaveformDest = interface(IunKnown)
  ['{D21715D3-22F5-4E43-870B-A5E35CFBA31E}']
    function SetPeriod(Period: Double): HRESULT; stdcall;
    function GetPeriod(out Period: Double): HRESULT; stdcall;
  end;

  TWaveformDestOutputPin = class(TBCTransformOutputPin)
  public
    constructor Create(Filter: TBCTransformFilter; out hr: HResult);
    function EnumMediaTypes(out ppEnum: IEnumMediaTypes): HResult; override; stdcall;
    function CheckMediaType(pmt: PAMMediaType): HResult; override;
    function DeliverEndFlush: HRESULT; override;
  end;

  TWaveformDestFilter = class(TBCTransformFilter)
  private
    FWaveformData: Cardinal;
    FHeader: Cardinal;

    procedure ResetArrays;
  protected
    // Waveform period
    FWaveformFactor: Double;

    // Variables used in Waveform calculations
    FPeaks: array[0..MAX_CHANNELS - 1] of Int64;
    FPeakOrgValues: array[0..MAX_CHANNELS - 1] of UInt64;

    FChannelCount: Integer;
    FCounted: Integer;
    FToCount: Integer;
    FBitsPerSample: Integer;
    FValidBitsPerSample: Integer;

    function WriteHeader: HResult;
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

uses UnitWaveformDestPropEdit;

{ TWaveformDestOutputPin }

function TWaveformDestOutputPin.CheckMediaType(pmt: PAMMediaType): HResult;
begin
  if IsEqualGUID(pmt.majortype, MEDIATYPE_Stream) and IsEqualGUID(pmt.subtype, MEDIASUBTYPE_Waveform) then
       Result := S_OK
  else Result := S_FALSE;
end;

function TWaveformDestOutputPin.DeliverEndFlush: HRESULT;
begin
  result := S_OK;
  exit;
  // remember this is on IPin not IMemInputPin
  if (FConnected = nil) then
       result := VFW_E_NOT_CONNECTED
  else result := FConnected.EndFlush;
end;

constructor TWaveformDestOutputPin.Create(Filter: TBCTransformFilter;
  out hr: HResult);
begin
  inherited Create('WaveformDest output pin', Filter, hr, 'Out');
end;

function TWaveformDestOutputPin.EnumMediaTypes(
  out ppEnum: IEnumMediaTypes): HResult;
begin
  Result := inherited EnumMediaTypes(ppEnum);
end;

{ TWaveformDestFilter }

function TWaveformDestFilter.WriteHeader: HResult;
type TByteDynArray = array of Byte;
var
  Stream: IStream;
  DwnstrmInputPin: IPin;
  pb: PByte;
  RiffWave: PRIFFLIST;
  RiffFmt, RiffData : PRIFFCHUNK;
  PFormat: Pointer;
  li: LargeInt;
  newposition: LargeUInt;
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
//    GetMem(pb, FHeader);
    pb := CoTaskMemAlloc(FHeader);
    try
      RiffWave := PRIFFLIST(pb);
      RiffFmt  := PRIFFCHUNK(Cardinal(RiffWave) + SizeOf(TRIFFLIST));
      RiffData := PRIFFCHUNK((Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)) + FInput.ammediatype.cbFormat);

      RiffData.fcc := FCC('data');
      RiffData.cb := FWaveformData;

//      PFormat := GetMemory(FInput.AMMediaType.cbFormat);
      PFormat := CoTaskMemAlloc(FInput.AMMediaType.cbFormat);
      try
        CopyMemory(PFormat, FInput.AMMediaType.pbFormat, FInput.AMMediaType.cbFormat);
        with PWaveFormatEx(PFormat)^ do
        begin
          if wFormatTag = WAVE_FORMAT_EXTENSIBLE then
          begin
            with PWaveFormatExtensible(PFormat)^ do
            begin
              Format.nSamplesPerSec := Format.nSamplesPerSec div FToCount;
              Format.nAvgBytesPerSec := Format.nSamplesPerSec *
                                        Format.nChannels *
                                        Samples.wValidBitsPerSample div 8;
            end;
          end
          else
          begin
            nSamplesPerSec := nSamplesPerSec div FToCount;
            nAvgBytesPerSec := nSamplesPerSec *
                               nChannels *
                               wBitsPerSample div 8;
          end;
        end;

        RiffFmt.fcc := FCC('fmt ');
        RiffFmt.cb  := FInput.AMMediaType.cbFormat;
        CopyMemory(Pointer(Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)), PFormat{FInput.AMMediaType.pbFormat}, RiffFmt.cb);
      finally
//        FreeMemory(PFormat);
        CoTaskMemFree(PFormat);
      end;

      RiffWave.fcc := FCC('RIFF');
      RiffWave.cb  := FWaveformData + FHeader - sizeof(TRIFFCHUNK);
      RiffWave.fccListType := FCC('WFM1');

      ZeroMemory(@li, sizeof(li));

      newposition := 0;
      Result := Stream.Seek(li, STREAM_SEEK_SET, newposition);
      if SUCCEEDED(Result) then
        Result := Stream.Write(pb, FHeader, nil);
      Stream := nil;
    finally
//      freemem(pb);
      CoTaskMemFree(pb);
    end;
  end;
end;

function TWaveformDestFilter.CheckInputType(mtIn: PAMMediaType): HResult;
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

function TWaveformDestFilter.CheckTransform(mtIn,
  mtOut: PAMMediaType): HResult;
begin
  Result := CheckInputType(mtIn);
  if FAILED(Result) then exit;
  Result := NOERROR;
end;

function TWaveformDestFilter.CompleteConnect(direction: TPinDirection;
  ReceivePin: IPin): HResult;
begin
  Result := S_OK;
end;

function TWaveformDestFilter.FillDestBuffer(DestBuffer: Pointer; out DestSize: Cardinal): HRESULT;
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

function TWaveformDestFilter.Copy(Source, Dest: IMediaSample): HResult;
var
  SourceBuffer, DestBuffer: PBYTE;
  SourceSize, DestSize: LongInt;
  TimeStart, TimeEnd: TReferenceTime;
  MediaStart, MediaEnd: int64;
  MediaType: PAMMediaType;
  DataLength: Integer;

  Wfx: PWaveFormatEx;
  WfxExt: PWaveFormatExtensible;
  Samples, Absoluter: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  BytesPerSample: Integer;

  I, C, J: Integer;
  X, OrgX: Int64;
  S: AnsiString;
begin
  DestSize := 0;

  // Waveform the sample data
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

  if (NOERROR = Source.GetTime(TimeStart, TimeEnd)) then
    Dest.SetTime(@TimeStart, @TimeEnd);

{  Result := Source.GetMediaTime(MediaStart, MediaEnd);
  if Failed(Result) then exit;

  Result := Dest.SetMediaTime(@MediaStart, @MediaEnd);
  if Failed(Result) then exit; }

  if (Source.GetMediaTime(MediaStart,MediaEnd) = NOERROR) then
    Dest.SetMediaTime(@MediaStart, @MediaEnd);

  Result := Source.GetMediaType(MediaType);
  if Failed(Result) then exit;

  Result := Dest.SetMediaType(MediaType);
  if Failed(Result) then exit;

  if MediaType = nil then
	  MediaType := FInput.AMMediaType;

	Wfx := MediaType^.pbFormat;
	if (Wfx = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  FChannelCount  := Wfx^.nChannels;
  FBitsPerSample := Wfx^.wBitsPerSample;
  FValidBitsPerSample := FBitsPerSample;
	if (Wfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
	begin
		WfxExt := MediaType^.pbFormat;
    FValidBitsPerSample := WfxExt^.Samples.wValidBitsPerSample;
  end;

  if not (FValidBitsPerSample in [8, 16, 20, 24, 32]) then
  begin
    Result := E_FAIL;
    exit;
  end;

	FToCount := Trunc(1 / FWaveformFactor);

  Samples := SourceSize div Wfx^.nBlockAlign;
	UnsignedRange := Int64(1) shl FValidBitsPerSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

//	FToCount := 100;//Trunc(FWaveformFactor * Samples);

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
        FPeakOrgValues[C] := OrgX;
      end;
    end;

    Inc(FCounted);
    //	May be counted enough number of samples?
    if (FCounted >= FToCount) then
    begin
      for C := 0 to FChannelCount - 1 do
      begin
        if (FValidBitsPerSample = 8) and (FBitsPerSample = 8) then
        begin
          PByte(DestBuffer)^ := FPeakOrgValues[C];
          Inc(PByte(DestBuffer));
          Inc(DestSize);
        end
        else if (FValidBitsPerSample <= 64) and (FBitsPerSample <= 64) then
        begin
          for J := 0 to BytesPerSample - 1 do
          begin
            PByte(DestBuffer)^ := FPeakOrgValues[C] shr (J * 8);
            Inc(PByte(DestBuffer));
            Inc(DestSize);
          end;
        end;
      end;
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

constructor TWaveformDestFilter.Create(Unk: IInterface; out hr: HResult);
var
  pOut: TWaveformDestOutputPin;
  pIn : TBCTransformInputPin;
begin
  inherited Create('WaveformDest filter', Unk, CLSID_WaveformDest);
  ASSERT(FOutput = nil);
  if SUCCEEDED(hr) then
  begin
      // Create an output pin so we can have control over the connection
      // media type.
      pOut := TWaveformDestOutputPin.Create(self, hr);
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

  FWaveformFactor := 0.005; // 0.5%
	FCounted := 0;
	FToCount := 0;

	ResetArrays;
end;

constructor TWaveformDestFilter.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var hr: HResult;
begin
  Create(Controller, hr);
end;

procedure TWaveformDestFilter.ResetArrays;
var
  I: Integer;
begin
  for I := 0 to MAX_CHANNELS - 1 do
  begin
    FPeaks[I] := 0;
    FPeakOrgValues[I] := 0;
  end;
end;

function TWaveformDestFilter.DecideBufferSize(Alloc: IMemAllocator;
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

function TWaveformDestFilter.GetMediaType(Position: integer;
  out MediaType: PAMMediaType): HResult;
begin
  ASSERT((Position = 0) or (Position = 1));
  if(Position = 0) then
  begin
    MediaType.majortype := MEDIATYPE_Stream;
    MediaType.Subtype   := MEDIASUBTYPE_Waveform;
    Result := S_OK;
    exit;
  end;
  Result := VFW_S_NO_MORE_ITEMS;
end;

function TWaveformDestFilter.Receive(Sample: IMediaSample): HResult;
var Old: Cardinal;
begin
  Old := FWaveformData;
  Result := inherited Receive(Sample);
  // don't update the count if Deliver() downstream fails.
  if(Result <> S_OK) then FWaveformData := Old;
end;

function TWaveformDestFilter.StartStreaming: HResult;
begin
  // leave space for the header
  FHeader := sizeof(TRIFFLIST) +
             sizeof(TRIFFCHUNK) +
             FInput.AMMEdiaType.cbFormat +
             sizeof(TRIFFCHUNK);

  ResetArrays;
  FWaveformData := 0;
	FCounted := 0;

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
  PFormat: Pointer;
  li: Largeint;
  newposition: LargeUInt;
begin
  Result := WriteHeader;
  exit;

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
    try
      RiffWave := PRIFFLIST(pb);
      RiffFmt  := PRIFFCHUNK(Cardinal(RiffWave) + SizeOf(TRIFFLIST));
      RiffData := PRIFFCHUNK((Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)) + FInput.ammediatype.cbFormat);

      RiffData.fcc := FCC('data');
      RiffData.cb := FWaveformData;

      PFormat := GetMemory(FInput.AMMediaType.cbFormat);
      try
        CopyMemory(PFormat, FInput.AMMediaType.pbFormat, FInput.AMMediaType.cbFormat);
        with PWaveFormatEx(PFormat)^ do
        begin
          if wFormatTag = WAVE_FORMAT_EXTENSIBLE then
          begin
            with PWaveFormatExtensible(PFormat)^ do
            begin
              Format.nSamplesPerSec := Format.nSamplesPerSec div FToCount;
              Format.nAvgBytesPerSec := Format.nSamplesPerSec *
                                        Format.nChannels *
                                        Samples.wValidBitsPerSample div 8;
            end;
          end
          else
          begin
            nSamplesPerSec := nSamplesPerSec div FToCount;
            nAvgBytesPerSec := nSamplesPerSec *
                               nChannels *
                               wBitsPerSample div 8;
          end;
        end;

        RiffFmt.fcc := FCC('fmt ');
        RiffFmt.cb  := FInput.AMMediaType.cbFormat;
        CopyMemory(Pointer(Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)), PFormat{FInput.AMMediaType.pbFormat}, RiffFmt.cb);
      finally
        FreeMemory(PFormat);
      end;

      RiffWave.fcc := FCC('RIFF');
      RiffWave.cb  := FWaveformData + FHeader - sizeof(TRIFFCHUNK);
      RiffWave.fccListType := FCC('WFM1');

      ZeroMemory(@li, sizeof(li));

      newposition := 0;
      Result := Stream.Seek(li, STREAM_SEEK_SET, newposition);
      if SUCCEEDED(Result) then
        Result := Stream.Write(pb, FHeader, nil);
      Stream := nil;
    finally
      freemem(pb);
    end;
  end;
end;

function TWaveformDestFilter.Transform(pIn, pOut: IMediaSample): HResult;
var
  MediaType: PAMMediaType;
  rtStart, rtEnd: TReferenceTime;
  Actual: Cardinal;
begin
  // If there is a media type attached to the sample, reject the sample.
  if (pIn.GetMediaType(MediaType) = S_OK) then
  begin
    DeleteMediaType(MediaType);
    Result := VFW_E_INVALIDMEDIATYPE;
    exit;
  end;

  // First just copy the data to the output sample
  Result := Copy(pIn, pOut);
  if FAILED(Result) then exit;

  // Prepare it for writing
  Actual := pOut.GetActualDataLength;

  if (FWaveformData + FHeader + Actual) < (FWaveformData + FHeader ) then
    begin // overflow
      Result := E_FAIL;
      exit;
    end;

  rtStart := FWaveformData + FHeader;
  rtEnd   := rtStart + Actual;
  FWaveformData := FWaveformData + Actual;

  ASSERT(pOut.SetTime(@rtStart, @rtEnd) = S_OK);

  Result := S_OK;
end;

initialization
  TBCClassFactory.CreateFilter(TWaveformDestFilter, '_Waveform Dest', CLSID_WaveformDest,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 2, @sudpPins);

end.
