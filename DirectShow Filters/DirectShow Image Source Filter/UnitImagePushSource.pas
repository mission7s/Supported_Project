unit UnitImagePushSource;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, System.Contnrs, Vcl.Graphics, Vcl.Forms, Generics.Collections, Generics.Defaults,
  WMBaseClass, WMUtils, Vcl.Dialogs,
  ImagingTypes, Imaging, ImagingClasses, ImagingComponents;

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
  CLSID_ImagePushSource: TGUID = '{AA444EA3-1C93-42E6-8930-B35AE145024E}';
  CLSID_ImagePropertyPage: TGUID = '{24C0651B-AC0E-4C6A-A01E-79E8AED46371}';

  IID_ImagePushSource: TGUID = '{0F8C0281-54FE-4BAA-AE5A-084DBE6BEA6C}';

  DEFAULT_DURATION = 7680 * UNITS;
  DEFAULT_FRAMES = 18000;

  DECODE_BUFFER_SIZE = 30;

type
  IImagePushSource = interface(IunKnown)
  ['{6C6B521C-3A92-45E1-806E-2DB72664D6F0}']
    function SetIsSequence(IsSequence: LongBool): HRESULT; stdcall;
    function GetIsSequence(out IsSequence: LongBool): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
  end;

type
  TComparison<T> = reference to function(const Left, Right: T): Integer;

  TImagePushSourceStream = class;
  TFile = class;
//  TFiles = class;
//  TFiles<T: class> = class(TObjectList<T>)
//  private
//  public
////    constructor Create(ASourceStream: TImagePushSourceStream);
////    procedure Sort;
//  end;

  TDecodeInfo = class(TObject)
  private
    FDecodeFrame: Integer;
    FDecodeBufIndex: Integer;
  public
    constructor Create(ADecodeFrame, ADecodeBufIndex: Integer);

    property DecodeFrame: Integer read FDecodeFrame;
    property DecodeBufIndex: Integer read FDecodeBufIndex;
  end;

  TDecodeThread = class(TThread)
  private
    FSourceStream: TImagePushSourceStream;
    FDecodeQueue: TObjectQueue<TDecodeInfo>;

    FExitEvent: THandle;
    FDecodeBufferEvent: THandle;

    procedure DoDecodeBuffer;
  protected
    procedure Execute; override;
  public
    constructor Create(ASourceStream: TImagePushSourceStream);
    destructor Destroy; override;

    procedure DecodeAllBuffers(AStartFrame: Integer);
    procedure DecodeBuffer(ADecodeFrame, ABufIndex: Integer);

    procedure Exit;
  end;

  TImagePushSourceSeeking = class;

  // TImagePushSourceStream class
  TImagePushSourceStream = class(TBCSourceStream)
  private
    FFirstLoaded: Boolean;

    FImgData: TImageData;
    FImgBitmap: TImagingBitmap;

    FBufIndex: Integer;
    FDataBuf: array[0..DECODE_BUFFER_SIZE - 1] of PByte;

    FDecodeThread: TDecodeThread;

    function GetDIBLineSize(BitCount, Width: Integer): Integer;

    function DecodeImage(AFileName: String; ABufIndex: Integer): HResult;
    function DecodeFillBuffer(AStartFrame: Integer): HResult;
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

    FVideoWidth: Integer;
    FVideoHeight: Integer;
    FVideoComponent: Integer;

    function UpdateFromSeek(AResetBuffer: Boolean = False): HResult;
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

  // TImagePushSourceSeeking class
  TImagePushSourceSeeking = class(TBCSourceSeeking)
  private
    FStream: TImagePushSourceStream;
    FTimeFormat: TGUID;
  protected
    // we call this to notify changes. Override to handle them
    function ChangeStart: HRESULT; override;
    function ChangeStop: HRESULT; override;
    function ChangeRate: HRESULT; override;
  public
    constructor Create(const ObjectName: string; out hr: HRESULT; Filter: TBCSource; Stream: TImagePushSourceStream; Lock: TBCCritSec);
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

  // TImagePushSource class
  TImagePushSource = class(TBCSource, IFileSourceFilter, IMediaSeeking, IImagePushSource, IPersistStream)
  private
    FSourceStream: TImagePushSourceStream;
    FSourceSeeking: TImagePushSourceSeeking;

    FFiles: TObjectList<TFile>;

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
    function Load(AFileName: PWideChar; const Amt: PAMMediaType): HResult; overload; virtual; stdcall;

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

	  // IPersistStream methods
    function IsDirty: HRESULT; virtual; stdcall;
    function Load(const stm: IStream): HRESULT; overload; virtual; stdcall;
    function Save(const stm: IStream; fClearDirty: BOOL): HRESULT; virtual; stdcall;
    function GetSizeMax(out cbSize: Largeint): HRESULT; virtual; stdcall;

	  // IPersist methods
    function GetClassID(out classID: TCLSID): HResult; virtual; stdcall;
  end;

  // Helper class to allow sorting of a TCollection
  {$HINTS OFF}
  TFileShadowedCollection = class(TPersistent)
  private
    FItemClass: TCollectionItemClass;
    FItems: TList;
  end;
  {$HINTS ON}

  TFile = class(TObject)
  private
    FFileName: String;

    procedure SetFileName(Value: String);
  protected
  public
    constructor Create(AFileName: String);
    destructor Destroy; override;
  published
    property FileName: String read FFileName write SetFileName;
  end;

  TFileClass = class of TFile;

{  TFiles = class(TCollection)
  private
    FSource: TImagePushSourceStream;
    function GetFile(Index: Integer): TFile;
    procedure SetFile(Index: Integer; Value: TFile);
  protected
    function GetOwner: TPersistent; override;
    procedure Update(Item: TCollectionItem); override;

    function Compare(Item1, Item2: TFile): Integer; virtual;
    procedure QuickSort(L, R: Integer);
  public
    constructor Create(ASource: TImagePushSourceStream; AFileClass: TFileClass);
    function Add: TFile; overload;
    function Add(AFileName: String): TFile; overload;
    procedure Delete(Index: Integer);
    procedure Sort;

    property Source: TImagePushSourceStream read FSource;
    property Items[Index: Integer]: TFile read GetFile write SetFile; Default;
  end; }

implementation

function StrCmpLogicalW(psz1, psz2: PWideChar): Integer; stdcall;
  external 'shlwapi.dll';

function DoFileCompare(const Left, Right: TFile): Integer;
var
  FileName1, FileName2: PChar;
begin
  FileName1 := PWideChar(ExtractFileName(Left.FileName));
  FileName2 := PWideChar(ExtractFileName(Right.FileName));

  Result := StrCmpLogicalW(FileName1, FileName2);
end;

// TImagePushSource class
function TImagePushSourceStream.UpdateFromSeek(AResetBuffer: Boolean = False): HResult;
begin
  if (FThread <> nil) then  // Filter is active?
  begin
    FSharedState.Lock;
    try
      if (AResetBuffer) then
        DecodeFillBuffer(FFrameNumber);
    finally
      FSharedState.UnLock;
    end;

    DeliverBeginFlush;      // Shut down the thread and stop pushing data.
    Stop;
    DeliverEndFlush;        // Restart the thread and start pushing data again.
    Pause;                  // We'll set the discontinuity flag on the next sample.
  end;
end;

constructor TImagePushSourceStream.Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
begin
  inherited Create(ObjectName, hr, Filter, Name);

  // Load image from file to TImageData record and assign it to bitmap
  InitImage(FImgData);

  // Create empty Imaging bitmap
  FImgBitmap := TImagingBitmap.Create;

  FFirstLoaded := True;

  FSharedState := TBCCritSec.Create;
  FParamLock := TBCCritSec.Create;

	FDiscontinuity := True;
	FSampleTime				    := 0;
	FDebugFillColor			  := 0;

  FBufIndex := 0;

  FFrameCount  := 0;
  FFrameNumber := 0;

  FVideoComponent := 3;
  FVideoWidth     := 1280;
  FVideoHeight    := 720;

  FFrameRate    := 29.97;
  FFrameLength  := Trunc(UNITS / FFrameRate);

  FDecodeThread := TDecodeThread.Create(Self);
  FDecodeThread.Resume;
end;

destructor TImagePushSourceStream.Destroy;
var
  I: Integer;
begin
  if (FDecodeThread <> nil) then
  begin
    FDecodeThread.Exit;
    FDecodeThread.Terminate;
    FDecodeThread.WaitFor;
    FreeAndNil(FDecodeThread);
  end;

  if (FImgBitmap <> nil) then
    FreeAndNil(FImgBitmap);

  FreeImage(FImgData);

  for I := 0 to DECODE_BUFFER_SIZE - 1 do
    if (FDataBuf[I] <> nil) then
    begin
      FreeMem(FDataBuf[I]);
      FDataBuf[I] := nil;
    end;

  FreeAndNil(FParamLock);
  FreeAndNil(FSharedState);
  inherited Destroy;
end;

function TImagePushSourceStream.GetDIBLineSize(BitCount, Width: Integer): Integer;
begin
  if BitCount = 15 then
    BitCount := 16;
  Result := ((BitCount * Width + 31) div 32) * 4;
end;

// Decode jpeg output info & data
function TImagePushSourceStream.DecodeImage(AFileName: String; ABufIndex: Integer): HResult;
var
  Stream: TFileStream;

  RowBuf: PByte;
  LineSize: Integer;
  I: Integer;
begin
  FParamLock.Lock;
  try
    Result := E_FAIL;

    if (not LoadImageFromFile(AFileName, FImgData)) then exit;
//    FImgData.Format := ifA8R8G8B8;

    FImgBitmap.AssignFromImageData(FImgData);

    if (FDataBuf[ABufIndex] <> nil) then
    begin
      FreeMem(FDataBuf[ABufIndex]);
      FDataBuf[ABufIndex] := nil;
    end;

    GetMem(FDataBuf[ABufIndex], FImgBitmap.Width * FImgBitmap.Height * FVideoComponent);

    LineSize := FImgBitmap.Width * FVideoComponent;
    for I := 0 to FImgBitmap.Height - 1 do
    begin
      CopyMemory(@FDataBuf[ABufIndex][I * LineSize], FImgBitmap.ScanLine[FImgBitmap.Height - I - 1], LineSize);
    end;

    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TImagePushSourceStream.DecodeFillBuffer(AStartFrame: Integer): HResult;
var
  I, Count: Integer;
  FileName: String;
begin
  if (FDecodeThread <> nil) then
    FDecodeThread.DecodeAllBuffers(AStartFrame);

  exit;


  FSharedState.Lock;
  try
  for I := 0 to DECODE_BUFFER_SIZE - 1 do
  begin
    if (FDataBuf[I] <> nil) then
    begin
      FreeMem(FDataBuf[I]);
      FDataBuf[I] := nil;
    end;
  end;

  if (TImagePushSource(FFilter).FIsSequence) then
    Count := DECODE_BUFFER_SIZE
  else
    Count := 1;

  for I := 0 to Count - 1 do
  begin
    if (AStartFrame + I > FFrameCount - 1) then break;

    FileName := TImagePushSource(FFilter).FFiles[AStartFrame + I].FileName;

    Result := DecodeImage(FileName, I);
    if Failed(Result) then
    begin
      exit;
    end;
  end;

  FBufIndex := 0;
  finally
    FSharedState.UnLock;
  end;

  Result := S_OK;
end;

function TImagePushSourceStream.Active: HRESULT;
begin
  // This lock must be held because the function
  // uses FSampleTime, FDiscontinuity
  // and m_llSampleMediaTimeStart.
  FSharedState.Lock;
  try
    FDiscontinuity := True;
//    FSampleTime := 0;
//    FSourceTime := 0;
//    FFrameNumber := 0;

    Result := inherited Active;
    if Failed(Result) then exit;

    Result := S_OK;
  finally
    FSharedState.UnLock;
  end;
end;

function TImagePushSourceStream.FillBuffer(Sample: IMediaSample): HRESULT;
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
  DataSize: Integer;

  DecodeFrame: Integer;
  FileName: String;
begin
  if (Sample = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  if (TImagePushSource(FFilter).FIsSequence) and
     (FFrameNumber > TImagePushSource(FFilter).FFiles.Count - 1) then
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
    Start := Trunc(FSampleTime / TImagePushSource(FFilter).FSourceSeeking.FRateSeeking);// FFrameNumber * FFrameLength;// PVI.AvgTimePerFrame; //SampleTime;
    Stop  := Start + Trunc(FFrameLength / TImagePushSource(FFilter).FSourceSeeking.FRateSeeking);//PVI.AvgTimePerFrame;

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

    if (FDataBuf[FBufIndex] <> nil) then
      CopyMemory(PData, FDataBuf[FBufIndex], BufSize)
    else exit;
//    CopyMemory(PData, TImagePushSource(FFilter).FFiles[FFrameNumber].DataBuf, BufSize);

//    if (TImagePushSource(FFilter).FIsSequence) and
//       (not FFirstLoaded) then
//    begin
//      Result := DecodeImage(TImagePushSource(FFilter).FFiles[FFrameNumber].FFileName);
//      if Failed(Result) then exit;
//    end;
//
//    CopyMemory(PData, FDataBuf, BufSize);

    FFirstLoaded := False;
    FDiscontinuity := False;

//      DbgLog(Format('FrameNumber = %d, BufferIndex = %d', [FFrameNumber, FBufIndex]));
    if (TImagePushSource(FFilter).FIsSequence) then
    begin
      DecodeFrame := FFrameNumber + DECODE_BUFFER_SIZE;
//      DbgLog(Format('DecodeFrame = %d', [DecodeFrame]));
//      DbgLog(Format('%d, %d, %d', [FFrameNumber, DecodeFrame, FBufIndex]));
      if (DecodeFrame < FFrameCount) then
      begin
//        DbgLog(Format('%s', [TImagePushSource(FFilter).FFiles[DecodeFrame].FileName]));
        FDecodeThread.DecodeBuffer(DecodeFrame, FBufIndex);

//        Result := DecodeImage(TImagePushSource(FFilter).FFiles[DecodeFrame].FileName, FBufIndex);
//        if Failed(Result) then exit;
      end;

      Inc(FFrameNumber);

      Inc(FBufIndex);
      if (FBufIndex > DECODE_BUFFER_SIZE - 1) then
        FBufIndex := 0;
    end;
  finally
    FSharedState.UnLock;
  end;
end;

function TImagePushSourceStream.DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT;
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

function TImagePushSourceStream.GetMediaType(MediaType: PAMMediaType): HRESULT;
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
      biHeight := FVideoHeight; //FVideoHeight;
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

{function TImagePushSourceStream.DoBufferProcessingLoop: HRESULT;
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

//function TImagePushSourceStream.Deliver(Sample: IMediaSample): HRESULT;
//begin
//  Result := inherited Deliver(Sample);
//end;

function TImagePushSourceStream.SetFrameRate(FrameRate: double): HRESULT;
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

function TImagePushSourceStream.GetFrameRate(out FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FrameRate := FFrameRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

//function TImagePushSourceStream.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
//begin
//  Result := inherited NonDelegatingQueryInterface(IID, Obj);
//end;

function TImagePushSourceStream.OnThreadStartPlay: HRESULT;
begin
  Result := inherited OnThreadStartPlay;

  FDiscontinuity := True; // Set the discontinuity flag on the next sample

  // Send a NewSegment call downstream.
  with TImagePushSource(FFilter).FSourceSeeking do
    DeliverNewSegment(FStart, FStop, FRateSeeking);
end;

function TImagePushSourceStream.Notify(pSelf: IBaseFilter; q: TQuality): HRESULT;
begin
//  {$IFDEF DEBUG}
//  DbgLog(Self, Format('Proportion : %d', [q.Proportion]));
//  {$ENDIF}
  Result := NOERROR;
//  Result := inherited Notify(pSelf, q);
//  Result := E_FAIL;
end;

// TImagePushSourceSeeking class
constructor TImagePushSourceSeeking.Create(const ObjectName: string; out hr: HRESULT; Filter: TBCSource; Stream: TImagePushSourceStream; Lock: TBCCritSec);
begin
  inherited Create(ObjectName, hr, Filter, Lock);
  FStream := Stream;

  FDuration := DEFAULT_DURATION;
  FStop := DEFAULT_DURATION;

  FTimeFormat := TIME_FORMAT_MEDIA_TIME;
end;

destructor TImagePushSourceSeeking.Destroy;
begin
  inherited Destroy;
end;

function TImagePushSourceSeeking.ChangeStart: HRESULT;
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

  FStream.UpdateFromSeek(True);
  Result := S_OK;
end;

function TImagePushSourceSeeking.ChangeStop: HRESULT;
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
function TImagePushSourceSeeking.ChangeRate: HRESULT;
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

function TImagePushSourceSeeking.IsFormatSupported(const pFormat: TGUID): HResult;
begin
//  CheckPointer(pFormat, E_POINTER);
  if (IsEqualGUID(pFormat, TIME_FORMAT_MEDIA_TIME)) or
     (IsEqualGUID(pFormat, TIME_FORMAT_FRAME)) then
    Result := S_OK
  else
    Result := S_FALSE;
end;

function TImagePushSourceSeeking.QueryPreferredFormat(out pFormat: TGUID): HResult;
begin
  Result := inherited QueryPreferredFormat(pFormat);
//  CheckPointer(pFormat, E_POINTER);
//  pFormat := TIME_FORMAT_MEDIA_TIME;
//  Result := S_OK;
end;

function TImagePushSourceSeeking.GetTimeFormat(out pFormat: TGUID): HResult;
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

function TImagePushSourceSeeking.IsUsingTimeFormat(const pFormat: TGUID): HResult;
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

function TImagePushSourceSeeking.SetTimeFormat(const pFormat: TGUID): HResult;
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

function TImagePushSourceSeeking.GetDuration(out pDuration: int64): HResult;
begin
  Result := inherited GetDuration(pDuration);

  if (Succeeded(Result)) then
    if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
       pDuration := Trunc(SampleTimeToFrame(pDuration / UNITS));
end;

function TImagePushSourceSeeking.GetStopPosition(out pStop: int64): HResult;
begin
  Result := inherited GetStopPosition(pStop);

  if (Succeeded(Result)) then
    if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
       pStop := Trunc(SampleTimeToFrame(pStop / UNITS));
end;

function TImagePushSourceSeeking.GetCurrentPosition(out pCurrent: int64): HResult;
begin
  Result := S_OK;

  if (IsEqualGUID(FTimeFormat, TIME_FORMAT_FRAME)) then
     pCurrent := FStream.FFrameNumber
  else if (IsEqualGUID(FTimeFormat, TIME_FORMAT_MEDIA_TIME)) then
     pCurrent := Trunc(FrameToSampleTime(FStream.FFrameNumber, FStream.FFrameRate) * UNITS)
  else
  begin
    pCurrent := 0;
    Result := E_FAIL;
    exit;
  end;
end;

function TImagePushSourceSeeking.ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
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

function TImagePushSourceSeeking.SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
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

function TImagePushSourceSeeking.SetRate(dRate: double): HResult;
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

function TImagePushSourceSeeking.GetRate(out pdRate: double): HResult;
begin
  Result := inherited GetRate(pdRate);
end;

// TImagePushSource class
function TImagePushSource.MakeSequenceFiles(AFileName: PChar): HResult;
var
  FilePath, FileName, FileExt: String;
  FileNameOfExtractExt: String;
  FilePrefix: String;
  DelimiterPos: Integer;
  SearchFileStr: String;
  SR: TSearchRec;
  IsFound: Boolean;

  I: Integer;
  F: TFile;
begin
  Result := E_FAIL;

  FFiles.Clear;

  // Sequence
  if (FIsSequence) then
  begin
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
      DelimiterPos := FindDelimiter('0123456789', FileNameOfExtractExt);
      if (DelimiterPos > 0) then
      begin
        FilePrefix := Copy(FileNameOfExtractExt, 1, DelimiterPos - 1);
      end
      else
        FilePrefix := '';
    end;

    { Build a list of the files in directory FilePath
       (not the directories!)                         }

  //  if (FilePrefix <> '') then
    begin
      SearchFileStr := Format('%s%s*%s', [FilePath, FilePrefix, FileExt]);
      IsFound := (FindFirst(SearchFileStr, faAnyFile, SR) = 0);
      while IsFound do
      begin
        if (SR.Name >= FileName) then
        begin
    F := TFile.Create(FilePath + SR.Name);
    FFiles.Add(F);
//          FFiles.Add(FilePath + SR.Name);
        end;

        IsFound := FindNext(SR) = 0;
      end;
      FindClose(SR);
    end;

//    FFiles.Sort(
FFiles.Sort(TComparer<TFile>.Construct(DoFileCompare));
  //  for I := 0 to FFiles.Count - 1 do
  //  begin
  //    ShowMessage(FFiles[I].FileName);
  //  end;
  end
  else
  begin
    F := TFile.Create(AFileName);
    FFiles.Add(F);
//    Result := FSourceStream.DecodeImage(AFileName);
//    if Failed(Result) then exit;
//
//    FSourceStream.FFrameCount := DEFAULT_FRAMES;
  end;


  Result := S_OK;
end;

function TImagePushSource.ReadTheFile(AFileName: PChar): HResult;
var
  FileStream: TFileStream;

  _BytesRead: DWord;
  _File: THandle;
  _Size: ULARGE_INTEGER;
  _Mem: PByte;
  I: Integer;
begin
  Result := E_FAIL;

  FSourceStream.FFirstLoaded := True;

  with FSourceStream do
  begin
    if (not LoadImageFromFile(AFileName, FImgData)) then exit;
//    FImgData.Format := ifA8R8G8B8;

    FImgBitmap.AssignFromImageData(FImgData);

//    FImgBitmap.PixelFormat := pf32bit;

    if (FFirstLoaded) then
    begin
      FVideoWidth     := FImgBitmap.Width;
      FVideoHeight    := FImgBitmap.Height;
      case FImgBitmap.PixelFormat of
        pf1bit,
        pf4bit,
        pf8bit: FVideoComponent := 1;
        pf15bit,
        pf16bit: FVideoComponent := 2;
        pf24bit: FVideoComponent := 3;
        pf32bit: FVideoComponent := 4;
        else FVideoComponent := 1;
      end;
//      FVideoComponent := 3;//FImgData.Size div FImgData.Width div FImgData.Height;

{      if (FDataBuf[ABufIndex] <> nil) then
        FreeMem(FDataBuf[ABufIndex]);

      GetMem(FDataBuf[ABufIndex], FVideoWidth * FVideoHeight * FVideoComponent); }
      FFirstLoaded := False;
    end;
  end;

  Result := MakeSequenceFiles(AFileName);
  if Failed(Result) then exit;

  FSourceStream.FFrameCount := FFiles.Count;

  Result := FSourceStream.DecodeFillBuffer(FSourceStream.FFrameNumber);
  if Failed(Result) then exit;

{  // Sequence
  if (FIsSequence) then
  begin
    Result := MakeSequenceFiles(AFileName);
    if Failed(Result) then exit;

    FSourceStream.FFrameCount := FFiles.Count;
  end
  else
  begin
    Result := FSourceStream.DecodeImage(AFileName);
    if Failed(Result) then exit;

    FSourceStream.FFrameCount := DEFAULT_FRAMES;
  end; }

  FSourceSeeking.FStop := Trunc(FrameToSampleTime(FSourceStream.FFrameCount - 1, FSourceStream.FFrameRate) * UNITS);
  FSourceSeeking.FDuration := FSourceSeeking.FStop;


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

{constructor TFiles<T>.Create(ASourceStream: TImagePushSourceStream);
begin
//  FSourceStream := ASourceStream;
  OwnsObjects := True;
  inherited Create;
end;}

constructor TImagePushSource.Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
begin
  inherited Create(Name, unk, clsid, hr);

  FSourceStream := TImagePushSourceStream.Create('Output', hr, Self, 'Output');
  if not Assigned(FSourceStream) then
  begin
    hr := E_OUTOFMEMORY;
  end;

  FSourceSeeking := TImagePushSourceSeeking.Create('Seeking', hr, Self, FSourceStream, FSourceStream.FSharedState);
  if not Assigned(FSourceSeeking) then
  begin
    hr := E_OUTOFMEMORY;
  end;

  FFiles := TObjectList<TFile>.Create(True);

  FIsSequence := True;
  FFileName   := nil;
end;

constructor TImagePushSource.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var
  HR: HRESULT;
begin
  Create(Factory.Name, Controller, Factory.ClassID, HR);
end;

destructor TImagePushSource.Destroy;
begin
//  WriteLog('TImagePushSource.Destroy');
  FreeAndNil(FFiles);
  FreeAndNil(FSourceSeeking);
  FreeAndNil(FSourceStream);
  inherited Destroy;
end;

function TImagePushSource.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, IID_IFileSourceFilter) then
  begin
    if GetInterface(IID_IFileSourceFilter, Obj) then
      Result := S_OK
    else
      Result := E_NOINTERFACE;
  end
  else if IsEqualGUID(IID, IID_ImagePushSource) then
  begin
    if GetInterface(IID_ImagePushSource, Obj) then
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

//  if IsEqualGUID(IID, IID_ImagePushSource) then
//  begin
//    Result := GetInterface(IImagePushSource, Obj);
//    exit;
//  end;
//
//  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TImagePushSource.Pause: HRESULT;
var
  OldState: TFilterState;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  OldState := State;
  Result := inherited Pause;

//  if (oldState = State_Running) then
//    FSourceSeeking.ChangeStart;
end;

function TImagePushSource.Run(tStart: TReferenceTime): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  Result := inherited Run(tStart);
end;

function TImagePushSource.Load(AFileName: PWideChar;
  const Amt: PAMMediaType): HResult;
var
  cch: Integer;
  {$IFNDEF UNICODE}
  _FileName: PChar;
  {$ELSE}
  _FileName: array[0..MAX_PATH - 1] of Char;
  {$ENDIF}
  _mt: TAMMediaType;

  ConnectedPin: IPin;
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

    if (FSourceStream.IsConnected) then
    begin
      ReconnectPin(FSourceStream, @Fmt);
    end;
    Result := S_OK;
  finally
    FStateLock.UnLock;
  end;
end;

function TImagePushSource.GetCurFile(out AFileName: PWideChar;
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
function TImagePushSource.GetCapabilities(out pCapabilities: DWORD): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetCapabilities(pCapabilities);
end;

function TImagePushSource.CheckCapabilities(var pCapabilities: DWORD): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.CheckCapabilities(pCapabilities);
end;

function TImagePushSource.IsFormatSupported(const pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.IsFormatSupported(pFormat);
end;

function TImagePushSource.QueryPreferredFormat(out pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.QueryPreferredFormat(pFormat);
end;

function TImagePushSource.GetTimeFormat(out pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetTimeFormat(pFormat);
end;

function TImagePushSource.IsUsingTimeFormat(const pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.IsUsingTimeFormat(pFormat);
end;

function TImagePushSource.SetTimeFormat(const pFormat: TGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.SetTimeFormat(pFormat);
end;

function TImagePushSource.GetDuration(out pDuration: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetDuration(pDuration);
end;

function TImagePushSource.GetStopPosition(out pStop: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetStopPosition(pStop);
end;

function TImagePushSource.GetCurrentPosition(out pCurrent: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetCurrentPosition(pCurrent);
end;

function TImagePushSource.ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
           Source: int64; pSourceFormat: PGUID): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.ConvertTimeFormat(pTarget, pTargetFormat, Source, pSourceFormat);
end;

function TImagePushSource.SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
           var pStop: int64; dwStopFlags: DWORD): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.SetPositions(pCurrent, dwCurrentFlags, pStop, dwStopFlags);
end;

function TImagePushSource.GetPositions(out pCurrent, pStop: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetPositions(pCurrent, pStop);
end;

function TImagePushSource.GetAvailable(out pEarliest, pLatest: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetAvailable(pEarliest, pLatest);
end;

function TImagePushSource.SetRate(dRate: double): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.SetRate(dRate);
end;

function TImagePushSource.GetRate(out pdRate: double): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetRate(pdRate);
end;

function TImagePushSource.GetPreroll(out pllPreroll: int64): HResult;
begin
  if not Assigned(FSourceSeeking) then
  begin
    Result := E_POINTER;
    exit;
  end;

  Result := FSourceSeeking.GetPreroll(pllPreroll);
end;

function TImagePushSource.SetIsSequence(IsSequence: LongBool): HRESULT;
begin
  if (FIsSequence <> IsSequence) then
  begin
    FIsSequence := IsSequence;

    Result := MakeSequenceFiles(FFileName);
    if Failed(Result) then exit;
  end;
  Result := S_OK;
end;

function TImagePushSource.GetIsSequence(out IsSequence: LongBool): HRESULT;
begin
  IsSequence := FIsSequence;

  Result := S_OK;
end;

function TImagePushSource.SetFrameRate(FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFrameRate(FrameRate);
end;

function TImagePushSource.GetFrameRate(out FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFrameRate(FrameRate);
end;

function TImagePushSource.IsDirty: HRESULT;
begin
  Result := S_OK;
end;

function TImagePushSource.Load(const stm: IStream): HRESULT;
begin
  Result := S_OK;
end;

function TImagePushSource.Save(const stm: IStream; fClearDirty: BOOL): HRESULT;
begin
  Result := S_OK;
end;

function TImagePushSource.GetSizeMax(out cbSize: Largeint): HRESULT;
begin
  Result := NOERROR;
end;

function TImagePushSource.GetClassID(out classID: TCLSID): HResult;
begin
  inherited GetClassID(classID);
//  classID := CLSID_AudioMixer;
  Result := S_OK;
end;

{ TFile }

constructor TFile.Create(AFileName: String);
begin
  inherited Create;
  FFileName := AFileName;

  SetFileName(FFileName);
end;

destructor TFile.Destroy;
begin
  inherited Destroy;
end;

procedure TFile.SetFileName(Value: String);
//var
//  JPEG: TJPEGImage;
begin
//  if (FFileName <> Value) then
  begin
    FFileName := Value;

//    FSourceStream.DecodeImage(FFileName);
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

  end;
end;

{ TFiles }

{constructor TFiles.Create(ASource: TImagePushSourceStream; AFileClass: TFileClass);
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

function StrCmpLogicalW(psz1, psz2: PWideChar): Integer; stdcall;
  external 'shlwapi.dll';

function TFiles.Compare(Item1, Item2: TFile): Integer;
var
  R: Integer;
  FileName1, FileName2: PChar;
  Len1, Len2: Integer;
begin
(*
Descendant classes would override this method and cast Item1
and Item2 to the
decendant class's collection item type perform the field
comparisions
*)
{  if Item1.FileName > Item2.FileName then
    Result := 1
  else if Item1.FileName < Item2.FileName then
    Result := -1
  else Result := 0;
}

{  FileName1 := PWideChar(ExtractFileName(Item1.FileName));
  FileName2 := PWideChar(ExtractFileName(Item2.FileName));

  Result := StrCmpLogicalW(FileName1, FileName2);

{  Len1 := StrLen(FileName1);
  Len2 := StrLen(FileName2);

  R := CompareString(LOCALE_USER_DEFAULT, NORM_IGNORECASE, FileName1, Len1, FileName2, Len2);
  if (R = CSTR_LESS_THAN) then
    Result := -1
  else if (R = CSTR_GREATER_THAN) then
    Result := 1
  else
    Result := 0; // CSTR_EQUAL }
{end;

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
end; }

{ TDecodeInfo }

constructor TDecodeInfo.Create(ADecodeFrame, ADecodeBufIndex: Integer);
begin
  FDecodeFrame := ADecodeFrame;
  FDecodeBufIndex := ADecodeBufIndex;
end;

{ TDecodeThread }

constructor TDecodeThread.Create(ASourceStream: TImagePushSourceStream);
begin
  FSourceStream := ASourceStream;

  FDecodeQueue := TObjectQueue<TDecodeInfo>.Create;

  FExitEvent         := CreateEvent(nil, False, False, nil);
  FDecodeBufferEvent := CreateEvent(nil, False, False, nil);

  FreeOnTerminate := False;

  inherited Create(False);
end;

destructor TDecodeThread.Destroy;
begin
  if (FDecodeQueue <> nil) then
    FreeAndNil(FDecodeQueue);

  CloseHandle(FExitEvent);
  CloseHandle(FDecodeBufferEvent);

  inherited Destroy;
end;

procedure TDecodeThread.DecodeAllBuffers(AStartFrame: Integer);
var
  I, Count: Integer;
  FileName: String;
  HR: HResult;
begin
  FDecodeQueue.Clear;
//  FIsCancelDecodeBuffers := False;

  with FSourceStream do
  begin
    if (TImagePushSource(FFilter).FIsSequence) then
      Count := DECODE_BUFFER_SIZE
    else
      Count := 1;

//    I := 0;
//    while (I < Count) and (not FIsCancelDecodeBuffers) do
    for I := 0 to Count - 1 do
    begin
//      if (FIsCancelDecodeBuffers) then exit;
      if (AStartFrame + I > FFrameCount - 1) then break;

      FDecodeQueue.Enqueue(TDecodeInfo.Create(AStartFrame + I, I));
    end;

    FBufIndex := 0;
  end;

//  FDecodeFrame := AStartFrame;
//  FIsCancelDecodeBuffers := True;
  SetEvent(FDecodeBufferEvent);
end;

procedure TDecodeThread.DecodeBuffer(ADecodeFrame, ABufIndex: Integer);
begin
  FDecodeQueue.Enqueue(TDecodeInfo.Create(ADecodeFrame, ABufIndex));

  SetEvent(FDecodeBufferEvent);
end;

procedure TDecodeThread.Exit;
begin
  SetEvent(FExitEvent);
end;

procedure TDecodeThread.Execute;
var
  R: Integer;
  WaitHandles: array[0..1] of THandle;
begin
  { Place thread code here }
  WaitHandles[0] := FExitEvent;
  WaitHandles[1] := FDecodeBufferEvent;

  while not Terminated do
  begin
    R := WaitForMultipleObjects(2, @WaitHandles, False, INFINITE);
    case R of
      WAIT_OBJECT_0: break;
      WAIT_OBJECT_0 + 1: DoDecodeBuffer;
    end;
  end;
end;

procedure TDecodeThread.DoDecodeBuffer;
var
  HR: HResult;
begin
  with FSourceStream do
  begin
    FSharedState.Lock;
    try
      while (FDecodeQueue.Count > 0) do
      begin
        with FDecodeQueue.Extract do
          HR := DecodeImage(TImagePushSource(FFilter).FFiles[DecodeFrame].FileName, DecodeBufIndex);
        if Failed(HR) then break;;
      end;
    finally
      FSharedState.UnLock;
    end;
  end;
end;

initialization
  // provide an entry in the CFactoryTemplate array
  TBCClassFactory.CreateFilter(TImagePushSource, '_ImagePushSource', CLSID_ImagePushSource,
                               CLSID_LegacyAmFilterCategory, MERIT_UNLIKELY, 1, @sudpPins);

end.
