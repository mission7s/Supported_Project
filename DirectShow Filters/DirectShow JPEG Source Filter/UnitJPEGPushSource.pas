unit UnitJPEGPushSource;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, Vcl.Graphics, Vcl.Imaging.jpeg, Vcl.Forms,
  WMBaseClass, WMUtils, Vcl.Dialogs, libJPEG;

const
  // Setup data for filter registration
  sudPinTypes : TRegPinTypes =
  (
  clsMajorType: @MEDIATYPE_Video;
  clsMinorType: @MEDIASUBTYPE_NULL;
  );

  // pins info
  sudpPins : array[0..0] of TRegFilterPins =
  (
   (
    strName: 'Output';         // Pins string name
    bRendered: False;          // Is it rendered
    bOutput: True;             // Is it an output
    bZero: False;              // Are we allowed none
    bMany: False;              // And allowed many
    oFilter: @GUID_NULL;       // Connects to filter
    strConnectsToPin: 'Input'; // Connects to pin
    nMediaTypes: 1;            // Number of types
    lpMediaType: @sudPinTypes  // Pin information
   )
  );

const
  CLSID_JPEGPushSource: TGUID = '{02669BE4-1CAD-495D-AEF5-4AB90290B6E9}';
  CLSID_JPEGPropertyPage: TGUID = '{0571AE61-5190-4442-B2FA-CDE6A19007BE}';

  IID_JPEGPushSource: TGUID = '{6C6B521C-3A92-45E1-806E-2DB72664D6F0}';

  DEFAULT_DURATION = 768 * UNITS;
  DEFAULT_FRAMES = 18000;

type
  IJPEGPushSource = interface(IunKnown)
  ['{6C6B521C-3A92-45E1-806E-2DB72664D6F0}']
    function SetIsSequence(IsSequence: LongBool): HRESULT; stdcall;
    function GetIsSequence(out IsSequence: LongBool): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
  end;

type
  PJpegSourceMGR = ^TJpegSourceMGR;
  TJpegSourceMGR = record
    Pub: jpeg_source_mgr;
    SrcStream: TStream;
    SrcBuffer: array [1..65536] of byte;
  end;

  TFile = class;
  TFiles = class;

  TJPEGPushSourceSeeking = class;

  // TJPEGPushSourceStream class
  TJPEGPushSourceStream = class(TBCSourceStream)
  private
    FFirstLoaded: Boolean;
    FDataBuf: PByte;

//    prow: PByte;

    function GetDIBLineSize(BitCount, Width: Integer): Integer;

    function DecodeJpeg(AFileName: String): HResult;
  protected
    FSharedState: TBCCritSec;
	  FParamLock: TBCCritSec;       // Private critical section
    FSampleTime: TReferenceTime;  // The time to be stamped on each sample
    FSourceTime: TReferenceTime;
    FDiscontinuity: Boolean;
    FDebugFillColor: Byte;
    FCookie: IntPtr;

    FFrameRate: Double;
    FFrameCount: Integer;

    // How many frames have been displayed
    FFrameNumber: Integer;
    // Duration of one frame
    FFrameLength: TReferenceTime;

    FVideoComponent: Integer;
    FVideoWidth: Integer;
    FVideoHeight: Integer;


    function UpdateFromSeek: HResult;
  public
    constructor Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
    destructor Destroy; override;

//    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult; override; stdcall;

    function FillBuffer(Sample: IMediaSample): HRESULT; override;
    function DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT; override;
    function GetMediaType(MediaType: PAMMediaType): HRESULT; override;
//    function DoBufferProcessingLoop: HRESULT; override;
//    function Deliver(Sample: IMediaSample): HRESULT; override;

    // resets the stream time to zero.
    function Active: HRESULT; override;

    // Quality control
	  // Not implemented because we aren't going in real time.
	  // If the file-writing filter slows the graph down, we just do nothing, which means
	  // wait until we're unblocked. No frames are ever dropped.
    function Notify(pSelf: IBaseFilter; q: TQuality): HRESULT; override; stdcall;

	  //Control interface methods
    function SetFrameRate(FrameRate: double): HRESULT; virtual; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; virtual; stdcall;

    // Resets the stream time to zero
    function OnThreadStartPlay: HRESULT; override;
  end;

  // TJPEGPushSourceSeeking class
  TJPEGPushSourceSeeking = class(TBCSourceSeeking)
  private
    FStream: TJPEGPushSourceStream;
    FTimeFormat: TGUID;
  protected
    // we call this to notify changes. Override to handle them
    function ChangeStart: HRESULT; override;
    function ChangeStop: HRESULT; override;
    function ChangeRate: HRESULT; override;
  public
    constructor Create(const ObjectName: string; out hr: HRESULT; Filter: TBCSource; Stream: TJPEGPushSourceStream; Lock: TBCCritSec);
    destructor Destroy; override;

    // IMediaSeeking methods
//    function GetCapabilities(out pCapabilities: DWORD): HResult; override; stdcall;
//    function CheckCapabilities(var pCapabilities: DWORD): HResult; override; stdcall;
    function IsFormatSupported(const pFormat: TGUID): HResult; override;
    function QueryPreferredFormat(out pFormat: TGUID): HResult; override;
    function GetTimeFormat(out pFormat: TGUID): HResult; override;
    function IsUsingTimeFormat(const pFormat: TGUID): HResult; override;
    function SetTimeFormat(const pFormat: TGUID): HResult; override;
    function GetDuration(out pDuration: int64): HResult; override;
    function GetStopPosition(out pStop: int64): HResult; override;
    function GetCurrentPosition(out pCurrent: int64): HResult; override;
    function ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
               Source: int64; pSourceFormat: PGUID): HResult; override;
    function SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
               var pStop: int64; dwStopFlags: DWORD): HResult; override;
//    function GetPositions(out pCurrent, pStop: int64): HResult; override; stdcall;
//    function GetAvailable(out pEarliest, pLatest: int64): HResult; override; stdcall;
    function SetRate(dRate: double): HResult; override;
    function GetRate(out pdRate: double): HResult; override;
//    function GetPreroll(out pllPreroll: int64): HResult; override; stdcall;
  end;

  // TJPEGPushSource class
  TJPEGPushSource = class(TBCSource, IFileSourceFilter, IMediaSeeking, IJPEGPushSource)
  private
    FSourceStream: TJPEGPushSourceStream;
    FSourceSeeking: TJPEGPushSourceSeeking;

    FFiles: TFiles;

    FIsSequence: Boolean;
    FFileName: PWideChar;

    // Type we think our data is
    Fmt: TAMMediaType;

    function MakeSequenceFiles(AFileName: PChar): HResult;

    function ReadTheFile(AFileName: PChar): HResult;
  public
    constructor Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;
    destructor Destroy; override;

    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult; override; stdcall;

    function Pause: HRESULT; override; stdcall;
    function Run(tStart: TReferenceTime): HRESULT; virtual; stdcall;

    //  IFileSourceFilter methods
    //  Load a (new) file
    function Load(AFileName: PWideChar; const Amt: PAMMediaType): HResult; stdcall;

    // Modeled on IPersistFile::Load
    // Caller needs to CoTaskMemFree or equivalent.
    function GetCurFile(out AFileName: PWideChar; Amt: PAMMediaType): HResult;
      stdcall;

    // IMediaSeeking methods
    function GetCapabilities(out pCapabilities: DWORD): HResult; virtual; stdcall;
    function CheckCapabilities(var pCapabilities: DWORD): HResult; virtual; stdcall;
    function IsFormatSupported(const pFormat: TGUID): HResult; virtual; stdcall;
    function QueryPreferredFormat(out pFormat: TGUID): HResult; virtual; stdcall;
    function GetTimeFormat(out pFormat: TGUID): HResult; virtual; stdcall;
    function IsUsingTimeFormat(const pFormat: TGUID): HResult; virtual; stdcall;
    function SetTimeFormat(const pFormat: TGUID): HResult; virtual; stdcall;
    function GetDuration(out pDuration: int64): HResult; virtual; stdcall;
    function GetStopPosition(out pStop: int64): HResult; virtual; stdcall;
    function GetCurrentPosition(out pCurrent: int64): HResult; virtual; stdcall;
    function ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
               Source: int64; pSourceFormat: PGUID): HResult; virtual; stdcall;
    function SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
               var pStop: int64; dwStopFlags: DWORD): HResult; virtual; stdcall;
    function GetPositions(out pCurrent, pStop: int64): HResult; virtual; stdcall;
    function GetAvailable(out pEarliest, pLatest: int64): HResult; virtual; stdcall;
    function SetRate(dRate: double): HResult; virtual; stdcall;
    function GetRate(out pdRate: double): HResult; virtual; stdcall;
    function GetPreroll(out pllPreroll: int64): HResult; virtual; stdcall;

	  //	Control interface methods
    function SetIsSequence(IsSequence: LongBool): HRESULT; virtual; stdcall;
    function GetIsSequence(out IsSequence: LongBool): HRESULT; virtual; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; virtual; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; virtual; stdcall;
  end;

  // JPEG->Bitmap convert thread
  TConvertThread = class(TThread)
  private
    FFile: TFile;
    procedure DoControl;
  protected
    procedure Execute; override;
  public
    constructor Create(AFile: TFile); virtual;
    destructor Destroy; override;
  end;

  // Helper class to allow sorting of a TCollection
  {$HINTS OFF}
  TFileShadowedCollection = class(TPersistent)
  private
    FItemClass: TCollectionItemClass;
    FItems: TList;
  end;
  {$HINTS ON}

  TFile = class(TCollectionItem)
  private
    FFileName: String;
//    FBitmap: TBitmap;
//    FJPEG: TJPEGImage;
    FStream: TMemoryStream;
    FConvertThread: TConvertThread;
    procedure SetFileName(Value: String);
  protected
    function GetSource: IJPEGPushSource;
    procedure SetIndex(Value: Integer); override;
  public
    constructor Create(ACollection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    property FileName: String read FFileName write SetFileName;
//    property Bitmap: TBitmap read FBitmap;
//    property JPEG: TJPEGImage read FJPEG;
  end;

  TFileClass = class of TFile;

  TFiles = class(TCollection)
  private
    FSource: IJPEGPushSource;
    function GetFile(Index: Integer): TFile;
    procedure SetFile(Index: Integer; Value: TFile);
  protected
    function GetOwner: TPersistent; override;
    procedure Update(Item: TCollectionItem); override;

    function Compare(Item1, Item2: TFile): Integer; virtual;
    procedure QuickSort(L, R: Integer);
  public
    constructor Create(ASource: IJPEGPushSource; AFileClass: TFileClass);
    function Add: TFile; overload;
    function Add(AFileName: String): TFile; overload;
    procedure Delete(Index: Integer);
    procedure Sort;

    property Source: IJPEGPushSource read FSource;
    property Items[Index: Integer]: TFile read GetFile write SetFile; Default;
  end;

implementation

procedure error_exit(cinfo: j_common_ptr); cdecl;
var
  Msg: String;
begin
  SetLength(Msg, 256);
  cinfo^.err^.format_message(cinfo, pChar(Msg));

  {$IFDEF DEBUG}
  DbgLog(Format('ERROR [%d] %s', [cinfo^.err^.msg_code, Msg]));
  {$ENDIF}

  cinfo^.global_state := 0;

  jpeg_abort(cinfo);
end;


procedure output_message(cinfo: j_common_ptr); cdecl;
var
  Msg: String;
begin
  SetLength(Msg, 256);
  cinfo^.err^.format_message(cinfo, pChar(Msg));

  {$IFDEF DEBUG}
  DbgLog(Format('OUTPUT [%d] %s', [cinfo^.err^.msg_code, Msg]));
  {$ENDIF}

  cinfo^.global_state := 0;
end;

procedure init_source(cinfo: j_decompress_ptr); cdecl;
begin
end;


function fill_input_buffer(cinfo: j_decompress_ptr): boolean; cdecl;
var
  src: PJpegSourceMGR;
  bytes: integer;
begin
  src := PJpegSourceMGR(cinfo^.src);

  bytes := src^.SrcStream.Read(src^.SrcBuffer[1], 65536);
	if (bytes <= 0) then begin
		// Insert a fake EOI marker
		src^.SrcBuffer[1] := $FF;
		src^.SrcBuffer[2] := JPEG_EOI;
		bytes := 2;
	end;

	src^.pub.next_input_byte := @(src^.SrcBuffer[1]);
	src^.pub.bytes_in_buffer := bytes;

  result := true;
end;


procedure skip_input_data(cinfo: j_decompress_ptr; num_bytes: Longint); cdecl;
var
  src: PJpegSourceMGR;
begin
  src := PJpegSourceMGR(cinfo^.src);

	{ Just a dumb implementation for now.	Could use fseek() except
	  it doesn't work on pipes.  Not clear that being smart is worth
	  any trouble anyway --- large skips are infrequent. }

	if (num_bytes > 0) then begin
    while num_bytes > src^.pub.bytes_in_buffer do begin
      num_bytes := num_bytes - src^.pub.bytes_in_buffer;
      src^.pub.fill_input_buffer(cinfo);
			{ note we assume that fill_input_buffer will never
			  return FALSE, so suspension need not be handled. }
		end;

		inc(src^.pub.next_input_byte, num_bytes);
		dec(src^.pub.bytes_in_buffer, num_bytes);
	end;
end;

procedure term_source(cinfo: j_decompress_ptr); cdecl;
begin
end;


// TJPEGPushSource class
function TJPEGPushSourceStream.UpdateFromSeek: HResult;
begin
  if (FThread <> nil) then  // Filter is active?
  begin
    DeliverBeginFlush;      // Shut down the thread and stop pushing data.
    Stop;
    DeliverEndFlush;        // Restart the thread and start pushing data again.
    Pause;                  // We'll set the discontinuity flag on the next sample.
  end;
end;

constructor TJPEGPushSourceStream.Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
begin
  inherited Create(ObjectName, hr, Filter, Name);

  // *** initialization ***
  if (not init_libJPEG) then
  begin
    {$IFDEF DEBUG}
    DbgLog(Self, 'initialization of libJPEG failed.');
//    halt;
    {$ENDIF}
  end;

  FFirstLoaded := True;

  FSharedState := TBCCritSec.Create;
  FParamLock := TBCCritSec.Create;

	FDiscontinuity := True;
	FSampleTime				    := 0;
	FDebugFillColor			  := 0;

  FFrameCount  := 0;
  FFrameNumber := 0;

  FVideoComponent := 3;
  FVideoWidth     := 1280;
  FVideoHeight    := 720;

  FFrameRate    := 29.97;
  FFrameLength  := Trunc(UNITS / FFrameRate);
end;

destructor TJPEGPushSourceStream.Destroy;
begin
  if (FDataBuf <> nil) then
    FreeMem(FDataBuf);

//  FTextBitmap.Canvas.Font.Handle := 0;


  // not really necessary
  quit_libJPEG;

  FreeAndNil(FParamLock);
  FreeAndNil(FSharedState);
  inherited;// Destroy;
end;

function TJPEGPushSourceStream.GetDIBLineSize(BitCount, Width: Integer): Integer;
begin
  if BitCount = 15 then
    BitCount := 16;
  Result := ((BitCount * Width + 31) div 32) * 4;
end;

// Decode jpeg output info & data
function TJPEGPushSourceStream.DecodeJpeg(AFileName: String): HResult;
var
  Stream: TFileStream;

  Jpeg: jpeg_decompress_struct;
  JpegErr: jpeg_error_mgr;

  RowBuf: PByte;
  DataSize: Integer;
  I: Integer;
begin
  FParamLock.Lock;
  try
    Result := E_FAIL;

    try
      Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
      try
        FillChar(Jpeg, SizeOf(jpeg_decompress_struct), $00);
        FillChar(JpegErr, SizeOf(jpeg_error_mgr), $00);

        // error managment
        Jpeg.err := jpeg_std_error(@JpegErr);
        JpegErr.error_exit := error_exit;
        JpegErr.output_message := output_message;

        // decompression struct
        jpeg_create_decompress(@Jpeg);

        if (Jpeg.src = nil) then
        begin
          // allocation space for streaming methods
          Jpeg.src := Jpeg.mem^.alloc_small(@Jpeg, JPOOL_PERMANENT, SizeOf(TJpegSourceMGR));
          if (Jpeg.src = nil) then
          begin
            {$IFDEF DEBUG}
            DbgLog(Self, Format('Could not allocate jpeg memeory %s', [AFileName]));
            {$ENDIF}
            exit;
          end;

          // seeting up custom functions
          with PJpegSourceMGR(Jpeg.src)^ do
          begin
            Pub.init_source       := init_source;
            Pub.fill_input_buffer := fill_input_buffer;
            Pub.skip_input_data   := skip_input_data;
            Pub.resync_to_restart := jpeg_resync_to_restart; // use default method
            Pub.term_source       := term_source;

            Pub.bytes_in_buffer := 0;     // forces fill_input_buffer on first read
            Pub.next_input_byte := nil;   // until buffer loaded

            SrcStream := Stream;
          end;
        end;

        // very important state
        Jpeg.global_state := DSTATE_START;

        // read header of jpeg
        jpeg_read_header(@Jpeg, False);

        // setting output parameter
        Jpeg.out_color_space := JCS_EXT_BGR;

        // Scaling
        Jpeg.scale_num := 1;
        Jpeg.scale_denom := 1; // use 2, 4, or 8 to load an scaled image

        // speedup or quality
        Jpeg.do_fancy_upsampling := 1; //False;
        Jpeg.do_block_smoothing := 1; //False;
        Jpeg.dct_method := JDCT_IFAST;

        // reading image
        jpeg_start_decompress(@Jpeg);

        if (FFirstLoaded) then
        begin
          FVideoWidth     := Jpeg.output_width;
          FVideoHeight    := Jpeg.output_height;
          FVideoComponent := Jpeg.output_components;

          if (FDataBuf = nil) then
          begin
            GetMem(FDataBuf, FVideoWidth * FVideoHeight * FVideoComponent);
          end;
        end;

        // allocate row
        GetMem(RowBuf, Jpeg.output_width * Jpeg.output_components);
        try
          DataSize := Jpeg.output_width * Jpeg.output_components;
          for I := 0 to Jpeg.output_height -1 do begin
            // reading row
            jpeg_read_scanlines(@Jpeg, @RowBuf, 1);
            CopyMemory(@FDataBuf[I * DataSize], RowBuf, DataSize);
  //            CopyMemory(FBitmap.ScanLine[Idx], PRow, data_size);
  {          for I := 0 to (data_size div jpeg.num_components) - 1 do
            begin
  //            PData[Idx*data_size + I*jpeg.num_components] := prow[I * jpeg.num_components + 2];
  //            PData[Idx*data_size + I*jpeg.num_components + 1] := prow[I * jpeg.num_components + 1];
  //            PData[Idx*data_size + I*jpeg.num_components + 2] := prow[I * jpeg.num_components];
  //          CopyMemory(@PData[Idx*data_size + I*jpeg.num_components], @prow[I * jpeg.num_components + 2], 1);
  //          CopyMemory(@PData[Idx*data_size + I*jpeg.num_components + 1], @prow[I * jpeg.num_components + 1], 1);
  //          CopyMemory(@PData[Idx*data_size + I*jpeg.num_components + 2], @prow[I * jpeg.num_components], 1);
            end;  }

            // do anything with the data
          end;
        finally
          // freeing row
          FreeMem(RowBuf);
        end;

        // finish decompression
        jpeg_finish_decompress(@Jpeg);

  // *** finallization ***
  jpeg_destroy_decompress(@Jpeg);
      finally
        Stream.Free;
      end;
    except
      {$IFDEF DEBUG}
      DbgLog(Self, Format('Could not open %s', [AFileName]));
      {$ENDIF}
      exit;
    end;

    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.Active: HRESULT;
begin
  // This lock must be held because the function
  // uses FSampleTime, FDiscontinuity
  // and m_llSampleMediaTimeStart.
  FSharedState.Lock;
  try
    FDiscontinuity := True;
    FSampleTime := 0;
    FSourceTime := 0;
    FFrameNumber := 0;

    Result := inherited Active;
    if Failed(Result) then exit;

    Result := S_OK;
  finally
    FSharedState.UnLock;
  end;
end;

function TJPEGPushSourceStream.FillBuffer(Sample: IMediaSample): HRESULT;
var
  PData: PByte;
  PVI: PVideoInfoHeader;
  BufSize: Longint;
  Start, Stop: REFERENCE_TIME;
  ActualLength: Integer;
  MediaStart, MediaStop: REFERENCE_TIME;

  Idx: Integer;

  data_size, I: Integer;

  Stream: TFileStream;
  PRow: PByte;


  R: TRect;
begin
  if (Sample = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  if (TJPEGPushSource(FFilter).FIsSequence) and
     (FFrameNumber > TJPEGPushSource(FFilter).FFiles.Count - 1) then
  begin
    Result := S_FALSE;
    Exit;
  end;

	// This lock must be held because this function uses
  // FSampleTime, FDiscontinuity and
  // m_llSampleMediaTimeStart.
  FSharedState.Lock;
  try
    Result := Sample.GetPointer(PData);
    if Failed(Result) then exit;

    BufSize := Sample.GetSize;

    PVI := AMMediaType.pbFormat;

    // Set the sample's time stamps.
    Start := Trunc(FSampleTime / TJPEGPushSource(FFilter).FSourceSeeking.FRateSeeking);// FFrameNumber * FFrameLength;// PVI.AvgTimePerFrame; //SampleTime;
    Stop  := Start + Trunc(FFrameLength / TJPEGPushSource(FFilter).FSourceSeeking.FRateSeeking);//PVI.AvgTimePerFrame;

    FSampleTime := FSampleTime + FFrameLength;
    FSourceTime := FSourceTime + FFrameLength;

//    WriteLog(Format('%d, %d', [Start, Stop]));
//    exit;

    ActualLength := BufSize;
    Result := Sample.SetTime(@Start, @Stop);
    if Failed(Result) then exit;

    //	set actual length
    Result := Sample.SetActualDataLength(ActualLength);
    if Failed(Result) then exit;

{    // Set the sample's properties.
    Result := Sample.SetPreroll(False);
    if Failed(Result) then exit;

    Result := Sample.SetMediaType(nil);
    if Failed(Result) then exit;

    Result := Sample.SetDiscontinuity(FDiscontinuity);
    if Failed(Result) then exit; }

    Result := Sample.SetSyncPoint(True);
    if Failed(Result) then exit;

    // Set media times
{    MediaStart := llMulDiv(Start, FFrameLength, UNITS, 0);	// in samples
    MediaStop  := llMulDiv(Stop, FFrameLength, UNITS, 0);	// in samples

    Result := Sample.SetMediaTime(@MediaStart, @MediaStop);
    if Failed(Result) then exit;  }

    if (TJPEGPushSource(FFilter).FIsSequence) and
       (not FFirstLoaded) then
    begin
      Result := DecodeJpeg(TJPEGPushSource(FFilter).FFiles[FFrameNumber].FFileName);
      if Failed(Result) then exit;
    end;

    CopyMemory(PData, FDataBuf, BufSize);

    FFirstLoaded := False;
    FDiscontinuity := False;
    Inc(FFrameNumber);
  finally
    FSharedState.UnLock;
  end;
end;

function TJPEGPushSourceStream.DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT;
var
  PVI: PVideoInfoHeader;
  Actual: TAllocatorProperties;
begin
  if (Allocator = nil) or (Properties = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  FFilter.StateLock.Lock;
  try
    PVI := AMMediaType.pbFormat;

    // Ensure a minimum number of buffers
    if (Properties.cBuffers = 0) then
      Properties.cBuffers := 2;
    Properties.cbBuffer := PVI.bmiHeader.biSizeImage;

    // Ask the allocator to reserve us the memory
    Result := Allocator.SetProperties(Properties^, Actual);
    if Failed(Result) then exit;

    // Is this allocator unsuitable
    if (Actual.cbBuffer < Properties.cbBuffer) then
      Result := E_FAIL
	  else Result := S_OK;
  finally
    FFilter.StateLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetMediaType(MediaType: PAMMediaType): HRESULT;
var
  PVI: PVideoInfoHeader;
begin
  FFilter.StateLock.Lock;
  try
    if (MediaType = nil) then
    begin
      Result := E_POINTER;
      Exit;
    end;

    // Allocate enough room for the VIDEOINFOHEADER and the color tables
    MediaType^.cbFormat := SizeOf(TVideoInfoHeader);
    PVI := CoTaskMemAlloc(MediaType^.cbFormat);
    if (PVI = nil) then
    begin
      Result := E_OUTOFMEMORY;
      Exit;
    end;

    ZeroMemory(PVI, MediaType^.cbFormat);
//    PVI^.AvgTimePerFrame := UNITS div 60;
    PVI^.AvgTimePerFrame := FFrameLength; //Trunc(UNITS / FFrameRate);

    with PVI^.bmiHeader do
    begin
      biCompression := BI_RGB;
      biSize := sizeof (PVI^.bmiHeader);
      biBitCount := FVideoComponent * 8;
      biPlanes := 1;
      biWidth := FVideoWidth;
      biHeight := -FVideoHeight; //FVideoHeight;
      biSizeImage := GetBitmapSize(@PVI^.bmiHeader);//GetDIBLineSize(biBitCount, biWidth) * biHeight * biPlanes;
      biClrImportant := 0;
    end;

    MediaType^.majortype := MEDIATYPE_Video;
    MediaType^.formattype := FORMAT_VideoInfo;
    // Work out the GUID for the subtype from the header info.
    MediaType^.subtype := GetBitmapSubtype(@PVI^.bmiHeader);
    MediaType^.bTemporalCompression := False;
    MediaType^.bFixedSizeSamples := True;
    MediaType^.pbFormat := PVI;
    MediaType^.lSampleSize := PVI^.bmiHeader.biSizeImage;

    Result := S_OK;
  finally
    FFilter.StateLock.UnLock;
  end;

//  Result := inherited GetMediaType(MediaType);
//  WriteLog(GUIDToString(FMediaParams^.majortype));
//  WriteLog(GUIDToString(MediaType^.majortype));
//  CopyMemory(MediaType, FMediaParams, SizeOf(TAMMediaType));
//  WriteLog(GUIDToString(MediaType^.majortype));
//  Result := S_OK;
end;

{function TJPEGPushSourceStream.DoBufferProcessingLoop: HRESULT;
var
  com: TThreadCommand;
  Sample: IMediaSample;
begin

  OnThreadStartPlay;
  repeat
  begin
	  while not CheckRequest(com) do
    begin
	    Result := GetDeliveryBuffer(Sample, nil, nil, 0);
	    if FAILED(result) then
      begin
        Sleep(1);
		    continue;	// go round again. Perhaps the error will go away
			            // or the allocator is decommited & we will be asked to
			            // exit soon.
	    end;

	    // Virtual function user will override.
	    Result := FillBuffer(Sample);

	    if (Result = S_OK) then
      begin
     		Result := Deliver(Sample);
        Sample := nil;
        // downstream filter returns S_FALSE if it wants us to
        // stop or an error if it's reporting an error.
        if (Result <> S_OK) then
        begin
{        {$IFDEF DEBUG}
{          DbgLog(format('Deliver() returned %08x; stopping', [Result]));
{        {$ENDIF}
{          Result := S_OK;
          Exit;
        end;
	    end else
        if (Result = S_FALSE) then
        begin
          // derived class wants us to stop pushing data
          Sample := nil;
		      DeliverEndOfStream;
		      Result := S_OK;
          Exit;
	      end else
        begin
          // derived class encountered an error
          Sample := nil;
          {$IFDEF DEBUG}
{            DbgLog(format('Error %08lX from FillBuffer!!!', [Result]));
          {$ENDIF}
{          DeliverEndOfStream;
          FFilter.NotifyEvent(EC_ERRORABORT, Result, 0);
          Exit;
	      end;
        // all paths release the sample
	  end;

    // For all commands sent to us there must be a Reply call!

	  if ((com = CMD_RUN) or (com = CMD_PAUSE)) then
    begin
	    FThread.Reply(NOERROR);
      end
      else
      if (com <> CMD_STOP) then
      begin
	      Fthread.Reply(DWORD(E_UNEXPECTED));
      {$IFDEF DEBUG}
{	      DbgLog('Unexpected command!!!');
      {$ENDIF}
{      end
  end until (com = CMD_STOP);
  Result := S_FALSE;
end; }

//function TJPEGPushSourceStream.Deliver(Sample: IMediaSample): HRESULT;
//begin
//  Result := inherited Deliver(Sample);
//end;

function TJPEGPushSourceStream.SetFrameRate(FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FFrameRate := FrameRate;
    FFrameLength := Trunc(UNITS / FrameRate);
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetFrameRate(out FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FrameRate := FFrameRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

//function TJPEGPushSourceStream.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
//begin
//  Result := inherited NonDelegatingQueryInterface(IID, Obj);
//end;

function TJPEGPushSourceStream.OnThreadStartPlay: HRESULT;
begin
  Result := inherited OnThreadStartPlay;

  FDiscontinuity := True; // Set the discontinuity flag on the next sample

  // Send a NewSegment call downstream.
  with TJPEGPushSource(FFilter).FSourceSeeking do
    DeliverNewSegment(FStart, FStop, FRateSeeking);
end;

function TJPEGPushSourceStream.Notify(pSelf: IBaseFilter; q: TQuality): HRESULT;
begin
//  {$IFDEF DEBUG}
//  DbgLog(Self, Format('Proportion : %d', [q.Proportion]));
//  {$ENDIF}
  Result := NOERROR;
//  Result := inherited Notify(pSelf, q);
//  Result := E_FAIL;
end;

// TJPEGPushSourceSeeking class
constructor TJPEGPushSourceSeeking.Create(const ObjectName: string; out hr: HRESULT; Filter: TBCSource; Stream: TJPEGPushSourceStream; Lock: TBCCritSec);
begin
  inherited Create(ObjectName, hr, Filter, Lock);
  FStream := Stream;

  FDuration := DEFAULT_DURATION;
  FStop := DEFAULT_DURATION;

  FTimeFormat := TIME_FORMAT_MEDIA_TIME;
end;

destructor TJPEGPushSourceSeeking.Destroy;
begin
  inherited Destroy;
end;

function TJPEGPushSourceSeeking.ChangeStart: HRESULT;
begin
  // Reset stream time to zero and the source time to m_rtStart.
  FLock.Lock;
  try
    FStream.FSampleTime  := 0;
    FStream.FSourceTime  := FStart;
    FStream.FFrameNumber := FStart div FStream.FFrameLength;
  finally
    FLock.UnLock;
  end;

  FStream.UpdateFromSeek;
  Result := S_OK;
end;

function TJPEGPushSourceSeeking.ChangeStop: HRESULT;
begin
  FLock.Lock;
  try
    if (FStream.FSourceTime < FStop) then
    begin
      Result := S_OK;
      exit;
    end;
  finally
    FLock.UnLock;
  end;

  // We're already past the new stop time. Flush the graph.
  FStream.UpdateFromSeek;
  Result := S_OK;
end;

// Because we override SetRate,
// the ChangeRate method won't ever be called. (It is only ever called by SetRate.)
// But it's pure virtual, so it needs a dummy implementation.
function TJPEGPushSourceSeeking.ChangeRate: HRESULT;
begin
  FLock.Lock;
  try
    if (FRateSeeking <= 0.0) then
    begin
      FRateSeeking := 1.0; // Reset to a reasonable value.
      Result := E_FAIL;
      exit;
    end;
  finally
    FLock.UnLock;
  end;

  // We're already past the new stop time. Flush the graph.
  FStream.UpdateFromSeek;
  Result := S_OK;
end;

function TJPEGPushSourceSeeking.IsFormatSupported(const pFormat: TGUID): HResult;
begin
//  CheckPointer(pFormat, E_POINTER);
  if (IsEqualGUID(pFormat, TIME_FORMAT_MEDIA_TIME)) or
     (IsEqualGUID(pFormat, TIME_FORMAT_FRAME)) then
    Result := S_OK
  else
    Result := S_FALSE;
end;

function TJPEGPushSourceSeeking.QueryPreferredFormat(out pFormat: TGUID): HResult;
begin
  Result := inherited QueryPreferredFormat(pFormat);
//  CheckPointer(pFormat, E_POINTER);
//  pFormat := TIME_FORMAT_MEDIA_TIME;
//  Result := S_OK;
end;

function TJPEGPushSourceSeeking.GetTimeFormat(out pFormat: TGUID): HResult;
begin
  FFilter.StateLock.Lock;
  try
//    CheckPointer(pFormat, E_POINTER);
    pFormat := FTimeFormat;
  finally
    FFilter.StateLock.UnLock;
  end;

  Result := S_OK;
end;

function TJPEGPushSourceSeeking.IsUsingTimeFormat(const pFormat: TGUID): HResult;
begin
  FFilter.StateLock.Lock;
  try
    if (IsEqualGUID(pFormat, FTimeFormat)) then
      Result := S_OK
    else
      Result := S_FALSE;
  finally
    FFilter.StateLock.UnLock;
  end;
end;

function TJPEGPushSourceSeeking.SetTimeFormat(const pFormat: TGUID): HResult;
begin
  FFilter.StateLock.Lock;
  try
//    CheckPointer(pFormat, E_POINTER);
    if (FFilter.IsActive) then
    begin
      // Cannot switch formats while running.
      Result := VFW_E_WRONG_STATE;
      exit;
    end;

    if Failed(IsFormatSupported(pFormat)) then
    begin
      // We don't support this time format.
      Result := E_INVALIDARG;
      exit;
    end;

    FTimeFormat := pFormat;
  finally
    FFilter.StateLock.UnLock;
  end;

  Result := S_OK;
end;

function TJPEGPushSourceSeeking.GetDuration(out pDuration: int64): HResult;
begin
  Result := inherited GetDuration(pDuration);

  if (Succeeded(Result)) then
    if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
       pDuration := Trunc(SampleTimeToFrame(pDuration / UNITS));
end;

function TJPEGPushSourceSeeking.GetStopPosition(out pStop: int64): HResult;
begin
  Result := inherited GetStopPosition(pStop);

  if (Succeeded(Result)) then
    if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
       pStop := Trunc(SampleTimeToFrame(pStop / UNITS));
end;

function TJPEGPushSourceSeeking.GetCurrentPosition(out pCurrent: int64): HResult;
begin
  Result := S_OK;

{  if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
     pCurrent := FStream.FFrameNumber
  else if (IsEqualGUID(FTimeFormat, TIME_FORMAT_MEDIA_TIME)) then
     pCurrent := FStream.FSourceTime
  else
  begin
    pCurrent := 0;
    Result := E_FAIL;
    exit;
  end; }
end;

function TJPEGPushSourceSeeking.ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
           Source: int64; pSourceFormat: PGUID): HResult;
var
  TargetFormat, SourceFormat: TGUID;
begin
//  CheckPointer(pTarget, E_POINTER);
  if (IsEqualGUID(pTargetFormat^, GUID_NULL)) then
    TargetFormat := FTimeFormat
  else
    TargetFormat := pTargetFormat^;

  if (IsEqualGUID(pSourceFormat^, GUID_NULL)) then
    SourceFormat := FTimeFormat
  else
    SourceFormat := pSourceFormat^;

  if (IsEqualGUID(TargetFormat, TIME_FORMAT_MEDIA_TIME)) then
  begin
    if (IsEqualGUID(SourceFormat, TIME_FORMAT_FRAME)) then
    begin
      pTarget := Trunc(FrameToSampleTime(Source) * UNITS);
      Result := S_OK;
      exit;
    end
    else if (IsEqualGUID(SourceFormat, TIME_FORMAT_MEDIA_TIME)) then
    begin
      // no operation
      pTarget := Source;
      Result := S_OK;
      exit;
    end
    else
    begin
      // Invalid source format.
      Result := E_INVALIDARG;
      exit;
    end;
  end;

  if (IsEqualGUID(TargetFormat, TIME_FORMAT_FRAME)) then
  begin
    if (IsEqualGUID(SourceFormat, TIME_FORMAT_MEDIA_TIME)) then
    begin
      pTarget := Trunc(SampleTimeToFrame(Source / UNITS));
      Result := S_OK;
      exit;
    end
    else if (IsEqualGUID(SourceFormat, TIME_FORMAT_FRAME)) then
    begin
      // no operation
      pTarget := Source;
      Result := S_OK;
      exit;
    end
    else
    begin
      // Invalid source format.
      Result := E_INVALIDARG;
      exit;
    end;
  end;

  // Invalid source format.
  Result := E_INVALIDARG;
end;

function TJPEGPushSourceSeeking.SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
           var pStop: int64; dwStopFlags: DWORD): HResult;
var
  Current, Stop: TReferenceTime;
begin
  if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
  begin
    if (pCurrent <> 0) then
      Current := Trunc(FrameToSampleTime(Current) * UNITS);

    if (pStop <> 0) then
      Stop := Trunc(FrameToSampleTime(pStop) * UNITS);

    Result := inherited SetPositions(Current, dwCurrentFlags, Stop, dwStopFlags);

    if (Succeeded(Result)) then
    begin
      // The AM_SEEKING_ReturnTime flag
      // means the caller wants the input times
      // converted to the current time format.
      if (pCurrent <> 0) and ((dwCurrentFlags and AM_SEEKING_ReturnTime) > 0) then
        pCurrent := Current;

      if (pStop <> 0) and ((dwStopFlags and AM_SEEKING_ReturnTime) > 0) then
        pStop := Stop;
    end;
  end
  else
  begin
    // Simple pass thru'
    Result := inherited SetPositions(pCurrent, dwCurrentFlags, pStop, dwStopFlags);
  end;
end;

function TJPEGPushSourceSeeking.SetRate(dRate: double): HResult;
begin
  if (dRate <= 0.0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

  FLock.Lock;
  try
    FRateSeeking := dRate;
  finally
    FLock.UnLock;
  end;

  FStream.UpdateFromSeek;
  Result := S_OK;
end;

function TJPEGPushSourceSeeking.GetRate(out pdRate: double): HResult;
begin
  Result := inherited GetRate(pdRate);
end;

// TJPEGPushSource class
function TJPEGPushSource.MakeSequenceFiles(AFileName: PChar): HResult;
var
  FilePath, FileName, FileExt: String;
  FileNameOfExtractExt: String;
  FilePrefix: String;
  DelimiterPos: Integer;
  SearchFileStr: String;
  SR: TSearchRec;
  IsFound: Boolean;

  I: Integer;
begin
  Result := E_FAIL;

  FFiles.Clear;

  FilePath := ExtractFilePath(AFileName);
  FileName := ExtractFileName(AFileName);
  FileExt  := ExtractFileExt(AFileName);

  FileNameOfExtractExt := StringReplace(FileName, FileExt, '', []);

  DelimiterPos := LastDelimiter('_-.:', FileNameOfExtractExt);
  if (DelimiterPos > 0) then
  begin
    FilePrefix := Copy(FileNameOfExtractExt, 1, DelimiterPos);
  end
  else
  begin
    FilePrefix := '';
  end;

  { Build a list of the files in directory FilePath
     (not the directories!)                         }

  if (FilePrefix <> '') then
  begin
    SearchFileStr := Format('%s%s*%s', [FilePath, FilePrefix, FileExt]);
    IsFound := (FindFirst(SearchFileStr, faAnyFile, SR) = 0);
    while IsFound do
    begin
      if (SR.Name >= FileName) then
        FFiles.Add(FilePath + SR.Name);

      IsFound := FindNext(SR) = 0;
    end;
    FindClose(SR);
  end;

//  for I := 0 to FFiles.Count - 1 do
//  begin
//    FFiles[I].FConvertThread.WaitFor;
//  end;

  Result := S_OK;
end;

function TJPEGPushSource.ReadTheFile(AFileName: PChar): HResult;
var
  FileStream: TFileStream;

  _BytesRead: DWord;
  _File: THandle;
  _Size: ULARGE_INTEGER;
  _Mem: PByte;
begin
  Result := E_FAIL;

  FSourceStream.FFirstLoaded := True;

  Result := FSourceStream.DecodeJpeg(AFileName);
  if Failed(Result) then exit;

  // Sequence
  if (FIsSequence) then
  begin
    Result := MakeSequenceFiles(AFileName);
    if Failed(Result) then exit;

    FSourceStream.FFrameCount := FFiles.Count;
  end
  else
    FSourceStream.FFrameCount := DEFAULT_FRAMES;

  FSourceSeeking.FStop := Trunc(FrameToSampleTime(FSourceStream.FFrameCount) * UNITS);


//  try
//  FileStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
//  try
//    try
//      FSourceStream.Jpeg.LoadFromStream(FileStream);
//      Result := True;
//    except
//      {$IFDEF DEBUG}
//      DbgLog(Format('Could not load jpeg stream %s', [AFileName]));
//      {$ENDIF}
//      Result := False;
//      exit;
//    end;
//  finally
//    FreeAndNil(FileStream);
//  end;
//  except
//    {$IFDEF DEBUG}
//    DbgLog(Format('Could not open %s', [AFileName]));
//    {$ENDIF}
//    Result := False;
//    exit;
//  end;





//exit;
//  // Open the requested file
//  _File := CreateFile(AFileName, GENERIC_READ, FILE_SHARE_READ,
//    nil, OPEN_EXISTING, 0, 0);
//  if (_File = INVALID_HANDLE_VALUE) then
//  begin
//    {$IFDEF DEBUG}
//    DbgLog(Format('Could not open %s', [AFileName]));
//    {$ENDIF}
//    Result := False;
//    Exit;
//  end;
//  // Determine the file size
//  _Size.LowPart := GetFileSize(_File, @_Size.HighPart);
//
//  try
//    _Mem := nil;
//    GetMem(_Mem, _Size.LowPart);
//  except
//    CloseHandle(_File);
//    Result := False;
//    Exit;
//  end;
//
//  // Read the data from the file
//  if (Not ReadFile(_File, _Mem^, _Size.LowPart, _BytesRead, nil)) or
//    (_BytesRead <> _Size.LowPart) then
//  begin
//    {$IFDEF DEBUG}
//    DbgLog(Format('Could not read %s', [AFileName]));
//    {$ENDIF}
//
//    FreeMem(_Mem);
//    CloseHandle(_File);
//    Result := False;
//    Exit;
//  end;
//
//
//  // Save a pointer to the data that was read from the file
//  FData := _Mem;
//  FSize := _Size.QuadPart;
//
//  // Close the file
//  CloseHandle(_File);
//
//  Result := True;
end;

constructor TJPEGPushSource.Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
begin
  inherited Create(Name, unk, clsid, hr);

  FSourceStream := TJPEGPushSourceStream.Create('Output', hr, Self, 'Output');
  if not Assigned(FSourceStream) then
  begin
    hr := E_OUTOFMEMORY;
  end;

  FSourceSeeking := TJPEGPushSourceSeeking.Create('Seeking', hr, Self, FSourceStream, FSourceStream.FSharedState);
  if not Assigned(FSourceSeeking) then
  begin
    hr := E_OUTOFMEMORY;
  end;

  FFiles := TFiles.Create(Self, TFile);

  FIsSequence := True;
  FFileName   := nil;
end;

constructor TJPEGPushSource.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var
  HR: HRESULT;
begin
  Create(Factory.Name, Controller, Factory.ClassID, HR);
end;

destructor TJPEGPushSource.Destroy;
begin
//  WriteLog('TJPEGPushSource.Destroy');
  FreeAndNil(FFiles);
  FreeAndNil(FSourceSeeking);
  FreeAndNil(FSourceStream);
  inherited;
end;

function TJPEGPushSource.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, IID_IFileSourceFilter) then
  begin
    if GetInterface(IID_IFileSourceFilter, Obj) then
      Result := S_OK
    else
      Result := E_NOINTERFACE;
  end
  else if IsEqualGUID(IID, IID_JPEGPushSource) then
  begin
    if GetInterface(IID_JPEGPushSource, Obj) then
      Result := S_OK
    else
      Result := E_NOINTERFACE;
  end
  else if IsEqualGUID(IID, IID_IMediaSeeking) then
  begin
    if GetInterface(IID_IMediaSeeking, Obj) then
      Result := S_OK
    else
      Result := E_NOINTERFACE;
  end
  else
  begin
    Result := inherited NonDelegatingQueryInterface(IID,Obj);
  end;

//  if IsEqualGUID(IID, IID_JPEGPushSource) then
//  begin
//    Result := GetInterface(IJPEGPushSource, Obj);
//    exit;
//  end;
//
//  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TJPEGPushSource.Pause: HRESULT;
var
  OldState: TFilterState;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  OldState := State;
  Result := inherited Pause;

  if (oldState = State_Running) then
    FSourceSeeking.ChangeStart;
end;

function TJPEGPushSource.Run(tStart: TReferenceTime): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  Result := inherited Run(tStart);
end;

function TJPEGPushSource.Load(AFileName: PWideChar;
  const Amt: PAMMediaType): HResult;
var
  cch: Integer;
  {$IFNDEF UNICODE}
  _FileName: PChar;
  {$ELSE}
  _FileName: array[0..MAX_PATH - 1] of Char;
  {$ENDIF}
  _mt: TAMMediaType;
begin
  if (AFileName = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  // lstrlenW is one of the few Unicode functions that works on win95
  cch := lstrlenW(AFileName) + 1;

  {$IFNDEF UNICODE}
  try
    _FileName := nil;
    GetMem(_FileName, cch * 2);
  except
    Result := E_OUTOFMEMORY;
    Exit;
  end;

  WideCharToMultiByte(GetACP, 0, AFileName, -1,
    _FileName, cch, nil, nil);
  {$ELSE}
  ZeroMemory(@_FileName[0], MAX_PATH);
  lstrcpy(_FileName, AFileName);
  {$ENDIF}

  FStateLock.Lock;
  try
    //  Check the file type
    if (Amt = nil) then
    begin
      ZeroMemory(@_mt, SizeOf(TAMMediaType));
      _mt.majortype := MEDIATYPE_Stream;
      _mt.subtype := MEDIASUBTYPE_NULL;
    end
      else
        CopyMemory(@_mt, Amt, SizeOf(TAMMediaType));

    Result := ReadTheFile(_FileName);
    if Failed(Result) then
    begin
      {$IFNDEF UNICODE}
        FreeMem(_FileName);
      {$ENDIF}
      Exit;
    end;

  //    FStream.Init(FData, FSize);

    try
      GetMem(FFileName, SizeOf(WideChar) * cch);
    except
      Result := E_OUTOFMEMORY;
      Exit;
    end;

    CopyMemory(FFileName, AFileName, cch * SizeOf(WideChar));

    // this is not a simple assignment... pointers and format
    // block (if any) are intelligently copied
    CopyMemory(@Fmt, @_mt, SizeOf(TAMMediaType));

    Fmt.bTemporalCompression := True;
    Fmt.lSampleSize := 1;

    Result := S_OK;
  finally
    FStateLock.UnLock;
  end;
end;

function TJPEGPushSource.GetCurFile(out AFileName: PWideChar;
  Amt: PAMMediaType): HResult;
var
  n: DWord;
begin
  AFileName := nil;

  if Assigned(FFileName) then
  begin
    n := SizeOf(WideChar) * (1 + lstrlenW(FFileName));

    AFileName := CoTaskMemAlloc(n);
    if Assigned(AFileName) then
      CopyMemory(AFileName, FFileName, n);
  end;

  if Assigned(Amt) then
    CopyMemory(Amt, @Fmt, SizeOf(TAMMediaType));

  Result := NOERROR;
end;

// IMediaSeeking methods
function TJPEGPushSource.GetCapabilities(out pCapabilities: DWORD): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetCapabilities(pCapabilities);
end;

function TJPEGPushSource.CheckCapabilities(var pCapabilities: DWORD): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.CheckCapabilities(pCapabilities);
end;

function TJPEGPushSource.IsFormatSupported(const pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.IsFormatSupported(pFormat);
end;

function TJPEGPushSource.QueryPreferredFormat(out pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.QueryPreferredFormat(pFormat);
end;

function TJPEGPushSource.GetTimeFormat(out pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetTimeFormat(pFormat);
end;

function TJPEGPushSource.IsUsingTimeFormat(const pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.IsUsingTimeFormat(pFormat);
end;

function TJPEGPushSource.SetTimeFormat(const pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.SetTimeFormat(pFormat);
end;

function TJPEGPushSource.GetDuration(out pDuration: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetDuration(pDuration);
end;

function TJPEGPushSource.GetStopPosition(out pStop: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetStopPosition(pStop);
end;

function TJPEGPushSource.GetCurrentPosition(out pCurrent: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetCurrentPosition(pCurrent);
end;

function TJPEGPushSource.ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
           Source: int64; pSourceFormat: PGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.ConvertTimeFormat(pTarget, pTargetFormat, Source, pSourceFormat);
end;

function TJPEGPushSource.SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
           var pStop: int64; dwStopFlags: DWORD): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.SetPositions(pCurrent, dwCurrentFlags, pStop, dwStopFlags);
end;

function TJPEGPushSource.GetPositions(out pCurrent, pStop: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetPositions(pCurrent, pStop);
end;

function TJPEGPushSource.GetAvailable(out pEarliest, pLatest: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetAvailable(pEarliest, pLatest);
end;

function TJPEGPushSource.SetRate(dRate: double): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.SetRate(dRate);
end;

function TJPEGPushSource.GetRate(out pdRate: double): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetRate(pdRate);
end;

function TJPEGPushSource.GetPreroll(out pllPreroll: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetPreroll(pllPreroll);
end;

function TJPEGPushSource.SetIsSequence(IsSequence: LongBool): HRESULT;
begin
  FIsSequence := IsSequence;
  if (FIsSequence) then
  begin
    Result := MakeSequenceFiles(FFileName);
    if Failed(Result) then exit;
  end
  else FFiles.Clear;

  Result := S_OK;
end;

function TJPEGPushSource.GetIsSequence(out IsSequence: LongBool): HRESULT;
begin
  IsSequence := FIsSequence;

  Result := S_OK;
end;

function TJPEGPushSource.SetFrameRate(FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFrameRate(FrameRate);
end;

function TJPEGPushSource.GetFrameRate(out FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFrameRate(FrameRate);
end;

{ TConvertThread }

constructor TConvertThread.Create(AFile: TFile);
begin
  inherited Create(True);
  FFile := AFile;
  FreeOnTerminate := False;
end;

destructor TConvertThread.Destroy;
begin
  FFile := nil;
  inherited Destroy;
end;

procedure TConvertThread.Execute;
begin
  { Place thread code here }
  DoControl;
end;

procedure TConvertThread.DoControl;
var
  JPEG: TJPEGImage;
  Bitmap: TBitmap;
begin
  with FFile do
  begin
{    JPEG := TJPEGImage.Create;
    try
//      JPEG.Canvas.Lock;
      try
        JPEG.LoadFromFile(FFileName);
        Bitmap := TBitmap.Create;
        try
          Bitmap.Canvas.Lock;
          try
            Bitmap.Assign(JPEG);
            Bitmap.SaveToFile(ChangeFileExt(FFileName, '.bmp'));
          finally
            Bitmap.Canvas.Unlock;
          end;
        finally
          Bitmap.Free;
        end;
      finally
//        JPEG.Canvas.Unlock;
      end;
    finally
      JPEG.Free;
    end; }
//    FStream.LoadFromFile(FFileName);
  end;

{  with FFile do
  begin
    JPEG := TJPEGImage.Create;
    try
      JPEG.LoadFromFile(FFileName);
      JPEG.Performance := jpBestSpeed;
//      JPEG.Scale := jsHalf;

      FBitmap.Assign(JPEG);
//      FBitmap.Width := JPEG.Width;
//      FBitmap.Height := JPEG.Height;
//      FBitmap.Canvas.Draw(0, 0, JPEG);
    finally
      FreeAndNil(JPEG);
    end;
  end;}
end;

{ TFile }

constructor TFile.Create(ACollection: TCollection);
begin
  inherited Create(ACollection);
  FFileName := '';

  FStream := TMemoryStream.Create;

//  FBitmap := TBitmap.Create;
//  FBitmap.PixelFormat := pf24bit;

//  Jpeg := TJPEGImage.Create;
end;

destructor TFile.Destroy;
begin
//  FreeAndNil(Jpeg);

  FreeAndNil(FStream);

  if (FConvertThread <> nil) then
  begin
    FConvertThread.Terminate;
    FConvertThread.WaitFor;
    FreeAndNil(FConvertThread);
  end;

//  FreeAndNil(FBitmap);
  Changed(False);
  inherited Destroy;
end;

procedure TFile.Assign(Source: TPersistent);
begin
  if Source is TFile then
  begin
    if Assigned(Collection) then Collection.BeginUpdate;
    try
      FFileName := TFile(Source).FileName;
    finally
      if Assigned(Collection) then Collection.EndUpdate;
    end;
  end
  else
    inherited Assign(Source);
end;

procedure TFile.SetFileName(Value: String);
//var
//  JPEG: TJPEGImage;
begin
  if (FFileName <> Value) then
  begin
    FFileName := Value;
//    FStream.LoadFromFile(Value);

{    if (FConvertThread <> nil) then
    begin
      FConvertThread.Terminate;
      FConvertThread.WaitFor;
      FreeAndNil(FConvertThread);
    end;

    FConvertThread := TConvertThread.Create(Self);
    FConvertThread.Resume; }


{    JPEG := TJPEGImage.Create;
    try
      JPEG.LoadFromFile(FFileName);
      FBitmap.Assign(JPEG);
    finally
      FreeAndNil(JPEG);
    end; }

    if Assigned(Collection) then
      TFiles(Collection).Sort;
    Changed(False);
  end;
end;

function TFile.GetSource: IJPEGPushSource;
begin
  if Assigned(Collection) and (Collection is TFiles) then
    Result := TFiles(Collection).Source
  else
    Result := nil;
end;

procedure TFile.SetIndex(Value: Integer);
begin
  inherited SetIndex(Value);
end;

{ TFiles }

constructor TFiles.Create(ASource: IJPEGPushSource; AFileClass: TFileClass);
begin
  inherited Create(AFileClass);
  FSource:= ASource;
end;

function TFiles.Add: TFile;
begin
  Result := TFile(inherited Add);
end;

function TFiles.Add(AFileName: String): TFile;
begin
  Result := TFile(inherited Add);

  with Result do
  begin
    FileName := AFileName;
  end;

  Sort;
end;

procedure TFiles.Delete(Index: Integer);
begin
  inherited Delete(Index);
end;

function TFiles.GetFile(Index: Integer): TFile;
begin
  Result := TFile(inherited Items[Index]);
end;

procedure TFiles.SetFile(Index: Integer; Value: TFile);
begin
  Items[Index].Assign(Value);
end;

function TFiles.GetOwner: TPersistent;
begin
  Result := TPersistent(FSource);
end;

procedure TFiles.Update(Item: TCollectionItem);
begin
  inherited Update(Item);
end;

function TFiles.Compare(Item1, Item2: TFile): Integer;
begin
(*
Descendant classes would override this method and cast Item1
and Item2 to the
decendant class's collection item type perform the field
comparisions
*)
  if Item1.FileName > Item2.FileName then
    Result := 1
  else if Item1.FileName < Item2.FileName then
    Result := -1
  else Result := 0;
end;

procedure TFiles.QuickSort(L, R: Integer);
var
  I, J, p: Integer;
  Save: TCollectionItem;
//  Save: Pointer;
  SortList: TList;
begin
  //This cast allows us to get at the private elements in the base class
  SortList := TFileShadowedCollection(Self).FItems;
  repeat
    I := L;
    J := R;
    P := (L + R) shr 1;
    repeat
      while Compare(Items[I], Items[P]) < 0 do
        Inc(I);
      while Compare(Items[J], Items[P]) > 0 do
        Dec(J);
      if I <= J then
      begin
//        Save              := SortList.Items[I];
//        SortList.Items[I] := SortList.Items[J];
//        SortList.Items[J] := Save;
        Save             := SortList.List[I];
        SortList.List[I] := SortList.List[J];
        SortList.List[J] := Save;
        if P = I then
          P := J
        else if P = J then
          P := I;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if L < J then
      QuickSort(L, J);
    L := I;
  until I >= R;
end;

procedure TFiles.Sort;
begin
  if Count > 1 then QuickSort(0, pred(Count));
end;

initialization
  // provide an entry in the CFactoryTemplate array
  TBCClassFactory.CreateFilter(TJPEGPushSource, '_JPEGPushSource', CLSID_JPEGPushSource,
                               CLSID_LegacyAmFilterCategory, MERIT_UNLIKELY, 1, @sudpPins);

end.
