unit UnitWavDest;
{$DEFINE DEBUG}
{$IFDEF VER150}
  {$WARN UNSAFE_CODE OFF}
  {$WARN UNSAFE_TYPE OFF}
  {$WARN UNSAFE_CAST OFF}
{$ENDIF}

interface

uses WMBaseClass, ActiveX, DirectShow9, Windows, WMUtils, MMSystem;

const
  CLSID_WavDest: TGUID = '{3C78B8E2-6C4D-11d1-ADE2-0000F8754B99}';

type

  TWavDestOutputPin = class(TBCTransformOutputPin)
  public
    constructor Create(Filter: TBCTransformFilter; out hr: HResult);
    function EnumMediaTypes(out ppEnum: IEnumMediaTypes): HResult; override; stdcall;
    function CheckMediaType(pmt: PAMMediaType): HResult; override;
  end;

  TWavDestFilter = class(TBCTransformFilter)
  private
    FWavData: Cardinal;
    FHeader : Cardinal;
  public
    constructor Create(Unk: IUnKnown; out hr: HResult);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;

    function Copy(Source, dest: IMediaSample): HResult;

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


{ TWavDestOutputPin }

function TWavDestOutputPin.CheckMediaType(pmt: PAMMediaType): HResult;
begin
  if IsEqualGUID(pmt^.majortype, MEDIATYPE_Stream) and IsEqualGUID(pmt^.subtype, MEDIASUBTYPE_WAVE) then
       Result := S_OK
  else Result := S_FALSE;
end;

constructor TWavDestOutputPin.Create(Filter: TBCTransformFilter;
  out hr: HResult);
begin
  inherited Create('WavDest output pin', Filter, hr, 'Out');
end;

function TWavDestOutputPin.EnumMediaTypes(
  out ppEnum: IEnumMediaTypes): HResult;
begin
  Result := inherited EnumMediaTypes(ppEnum);
end;

{ TWavDestFilter }

function TWavDestFilter.CheckInputType(mtIn: PAMMediaType): HResult;
var
  PWfxIn, PWfxInput: PWaveFormatEx;
begin
  if (FWavData > 0) then
  begin
    Result := S_FALSE;
  end
  else if IsEqualGUID(mtIn^.formattype, FORMAT_WaveFormatEx) then
    Result := S_OK
  else
    Result := S_FALSE;

  exit;



//--- 2015.06.22 start, sb lee
  if IsEqualGUID(mtIn^.formattype, FORMAT_WaveFormatEx) then
       Result := S_OK
  else Result := S_FALSE;

  exit;
  if IsEqualGUID(mtIn^.formattype, FORMAT_WaveFormatEx) then
  begin
    PWfxIn := mtIn^.pbFormat;
    if (PWfxIn = nil) then
    begin
      Result := S_FALSE;
      exit;
    end;

    // Only accept wFormatTag in WAVE_FORMAT_PCM, WAVE_FORMAT_EXTENSIBLE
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

function TWavDestFilter.CheckTransform(mtIn,
  mtOut: PAMMediaType): HResult;
begin
  Result := CheckInputType(mtIn);
  if FAILED(Result) then exit;
  Result := NOERROR;
end;

function TWavDestFilter.CompleteConnect(direction: TPinDirection;
  ReceivePin: IPin): HResult;
begin
  Result := S_OK;
end;

function TWavDestFilter.Copy(Source, Dest: IMediaSample): HResult;
var
  SourceBuffer, DestBuffer: PBYTE;
  SourceSize: LongInt;
  TimeStart, TimeEnd: TReferenceTime;
  MediaStart, MediaEnd: int64;
  MediaType: PAMMediaType;
  DataLength: Integer;
begin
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

  if (Source.GetMediaTime(MediaStart, MediaEnd) = NOERROR) then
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

constructor TWavDestFilter.Create(Unk: IInterface; out hr: HResult);
var
  pOut: TWavDestOutputPin;
  pIn : TBCTransformInputPin;
begin
  inherited Create('WavDest filter', Unk, CLSID_WavDest);
  ASSERT(FOutput = nil);
  if SUCCEEDED(hr) then
  begin
      // Create an output pin so we can have control over the connection
      // media type.
      pOut := TWavDestOutputPin.Create(self, hr);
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
end;

constructor TWavDestFilter.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var hr: HResult;
begin
  Create(Controller, hr);
end;

function TWavDestFilter.DecideBufferSize(Alloc: IMemAllocator;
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

function TWavDestFilter.GetMediaType(Position: integer;
  out MediaType: PAMMediaType): HResult;
begin
  ASSERT((Position = 0) or (Position = 1));
  if(Position = 0) then
  begin
    MediaType.majortype := MEDIATYPE_Stream;
    MediaType.Subtype   := MEDIASUBTYPE_WAVE;
    Result := S_OK;
    exit;
  end;
  Result := VFW_S_NO_MORE_ITEMS;
end;

function TWavDestFilter.Receive(Sample: IMediaSample): HResult;
var Old: Cardinal;
begin
  Old := FWavData;
  Result := inherited Receive(Sample);
  // don't update the count if Deliver() downstream fails.
  if(Result <> S_OK) then FWavData := Old;
end;

function TWavDestFilter.StartStreaming: HResult;
begin
  // leave space for the header
  FHeader := sizeof(TRIFFLIST) +
             sizeof(TRIFFCHUNK) +
             FInput.AMMEdiaType.cbFormat +
             sizeof(TRIFFCHUNK);

  FWavData := 0;
  Result := S_OK;
end;

function TWavDestFilter.StopStreaming: HResult;
type TByteDynArray = array of Byte;
var
  Stream: IStream;
  DwnstrmInputPin: IPin;
  pb: PByte;
  RiffWave: PRIFFLIST;
  RiffFmt, RiffData : PRIFFCHUNK;
  li: Int64;
  newposition: UInt64;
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
      RiffData.cb := FWavData;

      RiffFmt.fcc := FCC('fmt ');
      RiffFmt.cb  := FInput.AMMediaType.cbFormat;
      CopyMemory(Pointer(Cardinal(RiffFmt) + SizeOf(TRIFFCHUNK)), FInput.AMMediaType.pbFormat, RiffFmt.cb);

      RiffWave.fcc := FCC('RIFF');
      RiffWave.cb  := FWavData + FHeader - sizeof(TRIFFCHUNK);
      RiffWave.fccListType := FCC('WAVE');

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

function TWavDestFilter.Transform(pIn, pOut: IMediaSample): HResult;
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

  if (FWavData + FHeader + Actual) < (FWavData + FHeader) then
  begin // overflow
    Result := E_FAIL;
    exit;
  end;

  rtStart := FWavData + FHeader;
  rtEnd   := rtStart + Actual;
  FWavData := FWavData + Actual;

  ASSERT(pOut.SetTime(@rtStart, @rtEnd) = S_OK);

  Result := S_OK;
end;

initialization
  TBCClassFactory.CreateFilter(TWavDestFilter, 'WAV Dest', CLSID_WavDest,
    CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, nil);
end.
