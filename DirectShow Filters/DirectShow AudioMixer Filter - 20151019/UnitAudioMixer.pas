unit UnitAudioMixer;

interface

uses Winapi.Windows, Winapi.ActiveX, System.Classes, System.SysUtils,
  System.SyncObjs, Winapi.Messages, Vcl.Dialogs, System.Contnrs,
  MMSystem, Winapi.DirectShow9, WMBaseClass, WMUtils;

const
  CLSID_AudioMixer: TGUID = '{D86A38E4-ACC5-4053-A384-E2A08D1124A6}';
  CLSID_AudioMixerPropertyPage: TGUID = '{FDA73553-7A60-4B58-B6B0-1F753C069E98}';

  IID_IAudioMixer: TGUID = '{67F96898-3B42-4599-90C6-9B237C9D43D7}';

  MAX_SAMPLE_RATE = 96000;

  NSAMPLES = 512;
  NCHANNELS = 8;
  NSAMPLES2 = 1024;
  MAX_BUFFER_SIZE = (NSAMPLES * NCHANNELS * 8);

	MAX_INPIN_COUNT  = 8; // Max input pins amount, default to 8
	MAX_OUTPIN_COUNT = 8; // Max output pins amount, default to 8

  // Sample formats
  FORMAT_PCM16 = 0;  // PCM 16bit (default)
  FORMAT_PCM24 = 1;  // PCM 24bit
  FORMAT_PCM32 = 2;  // PCM 32bit
  FORMAT_FLOAT = 3;  // PCM Float

type
//  TAudioSampleBuffer = Int64;//array[0..NCHANNELS - 1, 0..NSAMPLES - 1] of Int64;

  TAudioMixer = class;

  TSample = record
    Start: TReferenceTime;
    Stop: TReferenceTime;
    Buffer: Int64;//TAudioSampleBuffer;
  end;
  PSample = ^TSample;

{  TAudioSample = record
    Start: TReferenceTime;
    Stop: TReferenceTime;
    Buffer: TAudioSampleBuffer;
  end;
  PAudioSample = ^TAudioSample; }

  TAudioSampleMatrix = array[0..MAX_OUTPIN_COUNT - 1, 0..NCHANNELS - 1, 0..NCHANNELS - 1] of Single;

  IAudioMixer = interface(IunKnown)
  ['{67F96898-3B42-4599-90C6-9B237C9D43D7}']
    function SetMatrix(PinNum: Integer; Matrix: TAudioSampleMatrix): HRESULT; stdcall;
    function GetMatrix(PinNum: Integer; out Matrix: TAudioSampleMatrix): HRESULT; stdcall;

    function SetOutputChannels(PinNum, Channels: Integer): HRESULT; stdcall;
  end;

  //-----------------------------------------------------------------------------
  //
  //	Audio Sample Subsystem
  //
  //-----------------------------------------------------------------------------
  //-----------------------------------------------------------------------------
  //
  //	TAudioSample class
  //
  //-----------------------------------------------------------------------------
  TAudioSample = class(TObject)
  public
    Start: REFERENCE_TIME;
    Stop: REFERENCE_TIME;
    Buffer: PInt64;
//    Buffer: TAudioSampleBuffer;

    constructor Create;
    destructor Destroy; override;
  end;

{  TAudioSample = record
    Start: TReferenceTime;
    Stop: TReferenceTime;
    Buffer: TAudioSampleBuffer;
  end;
  PAudioSample = ^TAudioSample; }

  //-----------------------------------------------------------------------------
  //
  //	TAudioSampleList Class
  //
  //-----------------------------------------------------------------------------
  TAudioSampleList = class(TThreadList)
  private
    function GetItem(AIndex: Integer): TAudioSample;
    procedure SetItem(AIndex: Integer; AItem: TAudioSample);

    function GetCount: Integer;
  public
    constructor Create; overload;
    destructor Destroy; override;

    function IndexOf(AItem: TAudioSample): Integer;
    function Add(AItem: TAudioSample): Integer;
    procedure Clear;
    procedure Delete(Index: Integer);
    procedure Insert(AIndex: Integer; AItem: TAudioSample);
    function Remove(AItem: TAudioSample): Integer;
    property Items[Index: Integer]: TAudioSample read GetItem write SetItem; default;
    property Count: Integer read GetCount;
  end;

  //-----------------------------------------------------------------------------
  //
  //	Interleaver Subsystem
  //
  //-----------------------------------------------------------------------------

  //-----------------------------------------------------------------------------
  //
  //	TInterPacket class
  //
  //-----------------------------------------------------------------------------
  TInterPacket = class(TObject)
  public
    rtStart_10mhz: REFERENCE_TIME;	// 10mhz start time
    rtStop_10mhz: REFERENCE_TIME;		// 10mhz stop time (could also be used as DTS)
    data: PByte;						        // packet payload
    size: Integer;						      // actual data size

    sync_point: Boolean;					  // sync point ?
    has_time: Boolean;					    // is time information available ?
    stream_no: Integer;					    // associated stream index
    is_eos: Boolean;						    // end of stream packet ?

    constructor Create; overload;
    constructor Create(APacket: TInterPacket); overload;
    destructor Destroy; override;

    // initialize from IMediaSample
    procedure LoadFrom(ASample: IMediaSample);
  end;

  TInterPacketList = class(TThreadList)
  private
    function GetItem(AIndex: Integer): TInterPacket;
    procedure SetItem(AIndex: Integer; AItem: TInterPacket);

    function GetCount: Integer;
  public
    constructor Create; overload;
    destructor Destroy; override;

    function IndexOf(AItem: TInterPacket): Integer;
    function Add(AItem: TInterPacket): Integer;
    procedure Clear; //override;
    procedure Delete(Index: Integer);
    procedure Insert(AIndex: Integer; AItem: TInterPacket);
    function Remove(AItem: TInterPacket): Integer;
    property Items[Index: Integer]: TInterPacket read GetItem write SetItem; default;
    property Count: Integer read GetCount;
  end;

//  typedef TInterPacketList::iterator		TInterPacketIterator;

  //-----------------------------------------------------------------------------
  //
  //	TInterStream class
  //
  //-----------------------------------------------------------------------------
  TInterStream = class(TObject)
  public
    index: Integer;						      // index of the stream in the output multiplex
    is_interleaved: Boolean;				// is this stream interleaved ?
    active: Boolean;						    // is it active (connected) ?
    size: Integer;						      // upper limit of the sample queue
    data: Pointer;						      // associated user data (pin)

    queue: TInterPacketList;			// buffer queue
    ev_can_write: TBCAMEvent;				// is the queue writable ?
    lock: TBCCritSec;						    // access lock

    constructor Create; overload;
    destructor Destroy; override;

    function Write(APacket: TInterPacket): Integer;
    function Read(var APacket: TInterPacket): Integer;
    procedure Flush;

    function GetStartTime(var ATime: REFERENCE_TIME): Integer;
    function GetPacketCount: Integer;
    function IsEOS: Boolean;
  end;

  TInterStreamList = class(TThreadList)
  private
    function GetItem(AIndex: Integer): TInterStream;
    procedure SetItem(AIndex: Integer; AItem: TInterStream);

    function GetCount: Integer;
  public
    constructor Create; overload;
    destructor Destroy; override;

    function IndexOf(AItem: TInterStream): Integer;
    function Add(AItem: TInterStream): Integer;
    procedure Clear; //override;
    procedure Delete(Index: Integer);
    procedure Insert(AIndex: Integer; AItem: TInterStream);
    function Remove(AItem: TInterStream): Integer;
    property Items[Index: Integer]: TInterStream read GetItem write SetItem; default;
    property Count: Integer read GetCount;
  end;

  //-----------------------------------------------------------------------------
  //
  //	TInterleaver class
  //
  //-----------------------------------------------------------------------------
  TInterleaver = class(TObject)
  public
    streams: TInterStreamList;

    // eventy
    lock_queue: TBCCritSec;				  // access lock
    ev_abort: TBCAMEvent;				    // abort signal ?
    ev_can_read: TBCAMEvent;			  // any new packets ?

    // 64-bit gettickcount
    offset: Int64;
    last_gt: DWORD;

    function GetTime: Int64;


    constructor Create; overload;
    destructor Destroy; override;

    // Packet I/O
    function Write(APacket: TInterPacket): Integer;
    function Read(var APacket: TInterPacket; ATimeout: DWORD = INFINITE): Integer;
    function GetPacket(var APacket: TInterPacket; AStreamNo: Integer): Integer;

    // Stream I/O
    procedure Clear;
    procedure Flush;
    procedure FlushStream(AStreamNo: Integer);
    function AddStream: TInterStream;
    procedure SetAbort(AAbort: Boolean);
  end;

  //-----------------------------------------------------------------------------
  //
  //	Muxing Subsystem
  //
  //-----------------------------------------------------------------------------
  TMixerThread = class;
  TPosPassThru = class;
  TOutputThread = class;
  TAudioMixerOutputPin = class;
  TAudioMixerInputPin = class;

  //-----------------------------------------------------------------------------
  //
  //	TPosPassThru class
  //
  //-----------------------------------------------------------------------------
  TPosPassThru = class(TBCMediaPosition, IMediaSeeking)
  private
    FAudioMixer: TAudioMixer;
    FOutput: TAudioMixerOutputPin;
    FCount: Integer;
  protected
    function GetPeer(out MP: IMediaPosition; PinNum: Integer): HRESULT;
    function GetPeerSeeking(out MS: IMediaSeeking; PinNum: Integer): HRESULT;
  public
    constructor Create(AudioMixer: TAudioMixer; name: String; Unk: IUnknown; out hr: HRESULT; Output: TAudioMixerOutputPin);
    function ForceRefresh: HRESULT;{return S_OK;}

    // override to return an accurate current position
    function GetMediaTime(out StartTime, EndTime: int64): HRESULT; virtual;

    // IMediaSeeking methods
    function GetCapabilities(out pCapabilities: DWORD): HRESULT; stdcall;
    function CheckCapabilities(var pCapabilities: DWORD): HRESULT; stdcall;
    function IsFormatSupported(const pFormat: TGUID): HRESULT; stdcall;
    function QueryPreferredFormat(out pFormat: TGUID): HRESULT; stdcall;
    function GetTimeFormat(out pFormat: TGUID): HRESULT; stdcall;
    function IsUsingTimeFormat(const pFormat: TGUID): HRESULT; stdcall;
    function SetTimeFormat(const pFormat: TGUID): HRESULT; stdcall;
    function GetDuration(out pDuration: int64): HRESULT; stdcall;
    function GetStopPosition(out pStop: int64): HRESULT; stdcall;
    function GetCurrentPosition(out pCurrent: int64): HRESULT; stdcall;
    function ConvertTimeFormat(out pTarget: int64; pTargetFormat: PGUID;
               Source: int64; pSourceFormat: PGUID): HRESULT; stdcall;
    function SetPositions(var pCurrent: int64; dwCurrentFlags: DWORD;
               var pStop: int64; dwStopFlags: DWORD): HRESULT; stdcall;
    function GetPositions(out pCurrent, pStop: int64): HRESULT; stdcall;
    function GetAvailable(out pEarliest, pLatest: int64): HRESULT; stdcall;
    function SetRate(dRate: double): HRESULT; stdcall;
    function GetRate(out pdRate: double): HRESULT; stdcall;
    function GetPreroll(out pllPreroll: int64): HRESULT; stdcall;

    // IMediaPosition properties
    function get_Duration(out plength: TRefTime): HResult; stdcall;
    function put_CurrentPosition(llTime: TRefTime): HResult; stdcall;
    function get_CurrentPosition(out pllTime: TRefTime): HResult; stdcall;
    function get_StopTime(out pllTime: TRefTime): HResult; stdcall;
    function put_StopTime(llTime: TRefTime): HResult; stdcall;
    function get_PrerollTime(out pllTime: TRefTime): HResult; stdcall;
    function put_PrerollTime(llTime: TRefTime): HResult; stdcall;
    function put_Rate(dRate: double): HResult; stdcall;
    function get_Rate(out pdRate: double): HResult; stdcall;
    function CanSeekForward(out pCanSeekForward: Longint): HResult; stdcall;
    function CanSeekBackward(out pCanSeekBackward: Longint): HResult; stdcall;
  end;

  //-----------------------------------------------------------------------------
  //
  //	TOutputThread class
  //
  //-----------------------------------------------------------------------------
  TOutputThread = class(TBCAMThread)
  private
    FOutput: TAudioMixerOutputPin;
  protected
    function ThreadProc: DWORD; override;
  end;

  //-----------------------------------------------------------------------------
  //
  //	TAudioMixerOutputPin class
  //
  //-----------------------------------------------------------------------------
  TAudioMixerOutputPin = class(TBCBaseOutputPin)
  protected
    FThread: TOutputThread;

	  FRefCount: Longint; // reference count

    FBufferSamples: Integer;

    FAudioSampleBuffer: PInt64;//TAudioSampleBuffer;
    FAudioSamples: TAudioSampleList;
    FTime: REFERENCE_TIME;
    FStartTime: REFERENCE_TIME;
    FStopTime: REFERENCE_TIME;

    ev_abort: TBCAMEvent;				    // abort signal ?
    ev_can_read: TBCAMEvent;			  // any new packets ?

    //  Delivery queue
    FOutputQueue: TBCOutputQueue;

	  FFirstDelivered: Boolean;        // First delivered Output pin.

    function GetIndex: Integer;
  public
    // parent
    mux: TAudioMixer;
//    index: Integer;					        // pin index

    constructor Create(ObjectName: string; parent: TAudioMixer;
      out hr: HRESULT; Name: WideString);
    destructor Destroy; override;

	  // Override since the life time of pins and filters are not the same
    function NonDelegatingAddRef: Integer; override; stdcall;
    function NonDelegatingRelease: Integer; override; stdcall;
    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HRESULT; override; stdcall;

    // overriden
    function CheckMediaType(pmt: PAMMediaType): HRESULT; override;
    function SetMediaType(pmt: PAMMediaType): HRESULT; override;
    function CompleteConnect(ReceivePin: IPin): HRESULT; override;
    function BreakConnect: HRESULT; override;
    function GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT; override;
    function DecideBufferSize(Alloc: IMemAllocator; Prop: PAllocatorProperties): HRESULT; override;

    // qual prop
    function Notify(Sendr: IBaseFilter; q: TQuality): HRESULT; override; stdcall;

//    CMediaType &CurrentMediaType() { return m_mt; }

    function Active: HRESULT; override;    // Starts up the worker thread
    function Inactive: HRESULT; override;  // Exits the worker thread.

    function Deliver(Sample: IMediaSample): HRESULT; override;
    function Delivers(pSamples: PIMediaSampleArray; nSamples: Longint;
        out nSamplesProcessed: Longint): HRESULT;

    function DeliverEndOfStream: HRESULT; override;
    function DeliverBeginFlush: HRESULT; override;
    function DeliverEndFlush: HRESULT; override;
    function DeliverNewSegment(Start, Stop: TReferenceTime; Rate: double): HRESULT; override;


    // output thread
{    function GetRequest: TThreadCommand;
    function CheckRequest(var com: TThreadCommand): boolean;  }

    function ThreadProc: DWORD; virtual;

{    function DoBufferProcessingLoop: HRESULT; virtual; // the loop executed whilst running }


    function OutPutBuffer(AData: Pointer; ABuffer: PInt64): HRESULT;
    function OutPutSample: HRESULT;

    procedure Reset;

    property Index: Integer read GetIndex;
  end;

  TAudioMixerOutputPinList = class(TThreadList)
  private
    function GetItem(AIndex: Integer): TAudioMixerOutputPin;
    procedure SetItem(AIndex: Integer; AItem: TAudioMixerOutputPin);

    function GetCount: Integer;
  public
    constructor Create; overload;
    destructor Destroy; override;

    function IndexOf(AItem: TAudioMixerOutputPin): Integer;
    function Add(AItem: TAudioMixerOutputPin): Integer;
    procedure Clear; //override;
    procedure Delete(Index: Integer);
    procedure Insert(AIndex: Integer; AItem: TAudioMixerOutputPin);
    function Remove(AItem: TAudioMixerOutputPin): Integer;
    property Items[Index: Integer]: TAudioMixerOutputPin read GetItem write SetItem; default;
    property Count:Integer read GetCount;
  end;

  //-----------------------------------------------------------------------------
  //
  //	TAudioMixerInputPin class
  //
  //-----------------------------------------------------------------------------
  TAudioMixerInputPin = class(TBCBaseInputPin)
  protected
	  FRefCount: Longint; // reference count

    FBufferSamples: Integer;
    FBufferPos: Integer;
    FAudioSampleBuffer: PInt64;
    FAudioSamples: TAudioSampleList;
    FAudioSampleMatrix: TAudioSampleMatrix;

	  FFirstRecevied: Boolean;        // First received Input pin.
    ev_can_receive: TBCAMEvent;			  // any new packets ?

    function GetIndex: Integer;
  public
    mux: TAudioMixer;					      // parent filter
//    index: Integer;					        // pin index
    lock_objects: TBCCritSec;			  // access lock
    stream: TInterStream;

    constructor Create(ObjectName: string; Filter: TAudioMixer;
      out hr: HRESULT; Name: WideString);
    destructor Destroy; override;

	  // Override since the life time of pins and filters are not the same
    function NonDelegatingAddRef: Integer; override; stdcall;
    function NonDelegatingRelease: Integer; override; stdcall;

    // sample I/O
    function BeginFlush: HRESULT; override; stdcall;
    function EndFlush: HRESULT; override; stdcall;
    function NewSegment(Start, Stop: TReferenceTime; Rate: double): HRESULT; override; stdcall;
    function EndOfStream: HRESULT; override; stdcall;
    function Receive(pSample: IMediaSample): HRESULT; override; stdcall;

    // connection stuff
    function CheckMediaType(mtIn: PAMMediaType): HRESULT; override;
    function SetMediaType(mt: PAMMediaType): HRESULT; override;
    function CompleteConnect(ReceivePin: IPin): HRESULT; override;
    function BreakConnect: HRESULT; override;
    function GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT; override;

      // Helper
//    IMemAllocator inline *Allocator() const { return m_pAllocator; }
//    CMediaType &CurrentMediaType() { return m_mt; }

    procedure Reset;
    procedure ClearAudioSamples;
    procedure ClearAudioSamplesBeforeRefTime(ARefTime: TReferenceTime);

    property Index: Integer read GetIndex;
  end;

  TAudioMixerInputPinList = class(TThreadList)
  private
    function GetItem(AIndex: Integer): TAudioMixerInputPin;
    procedure SetItem(AIndex: Integer; AItem: TAudioMixerInputPin);

    function GetCount: Integer;
  public
    constructor Create; overload;
    destructor Destroy; override;

    function IndexOf(AItem: TAudioMixerInputPin): Integer;
    function Add(AItem: TAudioMixerInputPin): Integer;
    procedure Clear; //override;
    procedure Delete(Index: Integer);
    procedure Insert(AIndex: Integer; AItem: TAudioMixerInputPin);
    function Remove(AItem: TAudioMixerInputPin): Integer;
    property Items[Index: Integer]: TAudioMixerInputPin read GetItem write SetItem; default;
    property Count:Integer read GetCount;
  end;

  //-----------------------------------------------------------------------------
  //
  //	TMixerThread class
  //
  //-----------------------------------------------------------------------------
  TMixerThread = class(TBCAMThread)
  private
    FFilter: TAudioMixer;
  protected
    function ThreadProc: DWORD; override;
  end;

  //-----------------------------------------------------------------------------
  //
  //	TAudioMixer class
  //
  //-----------------------------------------------------------------------------
{  TThreadCommand = (
    CMD_INIT,
    CMD_PAUSE,
    CMD_RUN,
    CMD_STOP,
    CMD_EXIT
  );

  TMuxCmdType = (
    MUX_CMD_EXIT		= 0,
    MUX_CMD_STOP		= 1,
    MUX_CMD_RUN			= 2
  );
}

  TAudioMixer = class(TBCBaseFilter, IAudioMixer)
  protected
	  FFirstInputMediaType: PAMMediaType;       // Input connection media type. Determined by first connected Input pin.
 	  FInPinNextNo: Integer;	        // Increases monotonically.
 	  FOutPinNextNo: Integer;	        // Increases monotonically.
  public
//    FLock: TBCCritSec;
    FcsReceive: TBCCritSec;
    FcsPacket: TBCCritSec;
    FcsData: TBCCritSec;
    FThread: TMixerThread;
    // Wait optimization
    FWaiting: Longint;

    position: IUnknown;			        // PosPassThru
    FPosPassThru: TPosPassThru; // seeking helper class

    InPins: TAudioMixerInputPinList;
    OutPins: TAudioMixerOutputPinList;
    interleaver: TInterleaver;

    // internals
    abort: Boolean;					        // we don't want any more data
    streaming: Boolean;				      // is streaming active ?
    eos: Boolean;					          // end of stream ?

    // output I/O
    outstream: IStream;				      // downstream IStream object
    bytes_written: Int64;

    constructor Create(ObjectName: string; unk: IUnKnown; const clsid: TGUID);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;
    destructor Destroy; override;

    // IAudioMixer methods
    function SetMatrix(PinNum: Integer; Matrix: TAudioSampleMatrix): HRESULT; virtual; stdcall;
    function GetMatrix(PinNum: Integer; out Matrix: TAudioSampleMatrix): HRESULT; virtual; stdcall;

    function SetOutputChannels(PinNum, Channels: Integer): HRESULT; virtual; stdcall;

    // overriden from CBaseFilter
    function GetPinCount: Integer; override;
    function GetPin(n: Integer): TBCBasePin; override;

    // pin instances - input
    function CreateInPin(var pin: TAudioMixerInputPin; name: string): Integer; virtual;
    function AddInPin: Integer; virtual;
    function DeleteInPin(pin: TAudioMixerInputPin): Integer; virtual;
    function RemoveInPins: Integer; virtual;

    // pin instances - output
    function CreateOutPin(var pin: TAudioMixerOutputPin; name: string): Integer; virtual;
    function AddOutPin: Integer; virtual;
    function DeleteOutPin(pin: TAudioMixerOutputPin): Integer; virtual;
    function RemoveOutPins: Integer; virtual;

    // pin connection - input
    function CheckInputType(pin: TAudioMixerInputPin; pmt: PAMMediaType): HRESULT; virtual;
    function SetInputType(pin: TAudioMixerInputPin; pmt: PAMMediaType): HRESULT; virtual;
    function CompleteInputConnect(pin: TAudioMixerInputPin; ReceivePin: IPin): HRESULT; virtual;
    function BreakInputConnect(pin: TAudioMixerInputPin): HRESULT; virtual;
    function GetInputMediaType(pos: Integer; pmt: PAMMediaType): HRESULT; virtual;

    // pin connection - output
    function CheckOutputType(pin: TAudioMixerOutputPin; pmt: PAMMediaType): HRESULT; virtual;
    function SetOutputType(pin: TAudioMixerOutputPin; pmt: PAMMediaType): HRESULT; virtual;
    function CompleteOutputConnect(ReceivePin: IPin): HRESULT; virtual;
    function BreakOutputConnect: HRESULT; virtual;
    function GetOutputMediaType(pos: Integer; pmt: PAMMediaType): HRESULT; virtual;
    function DecideBufferSize(AOutPin: TAudioMixerOutputPin; Alloc: IMemAllocator; Prop: PAllocatorProperties): HRESULT; virtual;

    // state changes
    function Stop: HRESULT; override; stdcall;
    function Pause: HRESULT; override; stdcall;
    function Run(tStart: TReferenceTime): HRESULT; override; stdcall;

    // helpers input
    function AllConnectedInPin: Boolean;
    function AllDisconnectedInPin: Boolean;
    function GetConnectedInPinCount: Integer;

    // helpers output
    function AllConnectedOutPin: Boolean;
    function AllDisconnectedOutPin: Boolean;
    function GetConnectedOutPinCount: Integer;

    // reception of packets
    function ReceivePacket(pin: TAudioMixerInputPin; sample: IMediaSample): Integer;
    function EndOfStream(pin: TAudioMixerInputPin): Integer;

    // to be overriden
    function OnStartStreaming: Integer; virtual;
    function OnStopStreaming: Integer; virtual;
    function OnMuxPacket(packet: TInterPacket; inpin: TAudioMixerInputPin): Integer; virtual;
    function IsInterleaved(mt: TBCMediaType): Boolean; virtual;

    // streaming
    procedure StartStreaming;
    procedure StopStreaming;

    // muxing thread
    function ThreadProc: DWORD; virtual;

    // binary output helper
    function WriteBinary(data: PByte; size: Integer): Integer; virtual;

    // Audio Sample
    function GetHasAudioSampleInPinCount: Integer;
    function FillAudioSample(AData: Pointer; ADataSize: Integer; inpin: TAudioMixerInputPin): Integer;
    function ProcAudioSample(packet: TInterPacket; inpin: TAudioMixerInputPin): Integer;
    function Mixing: HRESULT;

    function OutPutSample: HRESULT;

    procedure ClearAllSamplesInPin;
  end;

implementation

//-----------------------------------------------------------------------------
//
//	TAudioSample class
//
//-----------------------------------------------------------------------------
constructor TAudioSample.Create;
begin
	Start := 0;
	Stop  := 0;
  Buffer := CoTaskMemAlloc(MAX_BUFFER_SIZE);
//  GetMem(Buffer, MAX_BUFFER_SIZE);
	ZeroMemory(Buffer, MAX_BUFFER_SIZE);
end;

destructor TAudioSample.Destroy;
begin
  if (Buffer <> nil) then
  begin
//    FreeMem(Buffer);
    CoTaskMemFree(Buffer);
    Buffer := nil;
  end;
//    FreeMem(Buffer);
  inherited Destroy;
end;

//-----------------------------------------------------------------------------
//
//	TAudioSampleList class
//
//-----------------------------------------------------------------------------
constructor TAudioSampleList.Create;
begin
  inherited Create;
end;

destructor TAudioSampleList.Destroy;
begin
  Clear;
  inherited Destroy;
end;

function TAudioSampleList.GetItem(AIndex: Integer): TAudioSample;
var
  L: TList;
begin
//  Result := inherited Items[AIndex];

  L := LockList;
  try
    Result := L.Items[AIndex];
  finally
    UnlockList;
  end;
end;

procedure TAudioSampleList.SetItem(AIndex: Integer; AItem: TAudioSample);
var
  L: TList;
begin
//  inherited L.Items[AIndex] := AItem;

  L := LockList;
  try
    L.Items[AIndex] := AItem;
  finally
    UnlockList;
  end;
end;

function TAudioSampleList.GetCount: Integer;
var
  L: TList;
begin
  L := LockList;
  try
    Result := L.Count;
  finally
    UnlockList;
  end;
end;

function TAudioSampleList.IndexOf(AItem: TAudioSample): Integer;
var
  L: TList;
begin
//  Result := inherited IndexOf(AItem);

  L := LockList;
  try
    Result := L.IndexOf(AItem);
  finally
    UnlockList;
  end;
end;

function TAudioSampleList.Add(AItem: TAudioSample): Integer;
var
  L: TList;
begin
//  Result := inherited Add(AItem);

  L := LockList;
  try
    Result := L.Add(AItem);
  finally
    UnlockList;
  end;
end;

procedure TAudioSampleList.Clear;
var
  L: TList;
  A: TAudioSample;
  I: Integer;
begin
  L := LockList;
  try
    for I := 0 to L.Count - 1 do
    begin
      A := L.Items[I];
      if (A <> nil) then A.Free;
    end;
    L.Clear;
  finally
    UnlockList;
  end;
  inherited;
end;

procedure TAudioSampleList.Delete(Index: Integer);
var
  L: TList;
  A: TAudioSample;
begin
//  Items[Index].Free;
//  inherited Delete(Index);

  L := LockList;
  try
    A := L.Items[Index];
    if (A <> nil) then A.Free;
    L.Delete(Index);
  finally
    UnlockList;
  end;
end;

procedure TAudioSampleList.Insert(AIndex: Integer; AItem: TAudioSample);
var
  L: TList;
begin
//  inherited Insert(AIndex, AItem);

  L := LockList;
  try
    L.Insert(AIndex, AItem);
  finally
    UnlockList;
  end;
end;

function TAudioSampleList.Remove(AItem: TAudioSample): Integer;
var
  L: TList;
begin
//  Result := inherited Remove(AItem);
//  if Result >= 0 then AItem.Free;

  L := LockList;
  try
    Result := L.Remove(AItem);
    if Result >= 0 then AItem.Free;
  finally
    UnlockList;
  end;
end;

//-----------------------------------------------------------------------------
//
//	TInterPacket class
//
//-----------------------------------------------------------------------------
constructor TInterPacket.Create;
begin
	rtStart_10mhz := 0;
	rtStop_10mhz  := 0;
	has_time      := False;
	sync_point    := False;
	stream_no     := 0;
	is_eos        := False;
	data          := nil;
	size          := 0;
end;

constructor TInterPacket.Create(APacket: TInterPacket);
begin
	Create;
  rtStart_10mhz := APacket.rtStart_10mhz;
  rtStop_10mhz := APacket.rtStop_10mhz;
  has_time := APacket.has_time;
  sync_point := APacket.sync_point;
  stream_no := APacket.stream_no;
  is_eos := APacket.is_eos;
  size := APacket.size;

  if (APacket.Data <> nil) then
  begin
//    GetMem(Data, APacket.size);
    data := CoTaskMemAlloc(size);
//    Move(APacket.Data^, Data^, size);
    CopyMemory(Data, APacket.Data, size);
  end;
end;

destructor TInterPacket.Destroy;
begin
	if (Data <> nil) then
  begin
//    FreeMemory(Data);
//    FreeMem(Data);
    CoTaskMemFree(data);
    Data := nil;
	end;
  inherited Destroy;
end;

procedure TInterPacket.LoadFrom(ASample: IMediaSample);
var
  start, stop: REFERENCE_TIME;
  hr: HRESULT;
  lsize: Longint;
  buf: PByte;
begin
	// kick any data we might have held
	if (data <> nil) then
  begin
//    FreeMemory(data);
//    FreeMem(data);
    CoTaskMemFree(data);
    data := nil;
	end;

	is_eos := False;

	// get the timestamps
	hr := ASample.GetTime(start, stop);
	if (hr = NOERROR) then
  begin
		rtStart_10mhz := start;
		rtStop_10mhz := stop;
		has_time := True;
  end
	else
  begin
		rtStart_10mhz := 0;
		rtStop_10mhz := 0;
		has_time := False;
	end;

//  writelog(Format('111 - %d, %d', [start, stop]));

	lsize := ASample.GetActualDataLength;
	if (lsize > 0) then
  begin
		// now read the data
//    data := GetMemory(lSize);
//    GetMem(data, lSize);
    data := CoTaskMemAlloc(lSize);
		if (data = nil) then
    begin
			// not enough memory !!!
			size := 0;
			exit;
		end;

		ASample.GetPointer(buf);
//    Move(buf^, data^, lsize);
    CopyMemory(data, buf, lsize);
		size := lsize;
	end;

	// syncpoint ?
	if (ASample.IsSyncPoint() = NOERROR) then
		sync_point := True
	else
		sync_point := False;
end;

//-----------------------------------------------------------------------------
//
//	TInterPacketList class
//
//-----------------------------------------------------------------------------
constructor TInterPacketList.Create;
begin
  inherited Create;
end;

destructor TInterPacketList.Destroy;
begin
  Clear;
  inherited Destroy;
end;

function TInterPacketList.GetItem(AIndex: Integer): TInterPacket;
var
  L: TList;
begin
//  Result := inherited Items[AIndex];
  L := LockList;
  try
    Result := L.Items[AIndex];
  finally
    UnlockList;
  end;
end;

procedure TInterPacketList.SetItem(AIndex: Integer; AItem: TInterPacket);
var
  L: TList;
begin
//  inherited Items[AIndex] := AItem;

  L := LockList;
  try
    L.Items[AIndex] := AItem;
  finally
    UnlockList;
  end;
end;

function TInterPacketList.GetCount: Integer;
var
  L: TList;
begin
  L := LockList;
  try
    Result := L.Count;
  finally
    UnlockList;
  end;
end;

function TInterPacketList.IndexOf(AItem: TInterPacket): Integer;
var
  L: TList;
begin
//  Result := inherited IndexOf(AItem);

  L := LockList;
  try
    Result := L.IndexOf(AItem);
  finally
    UnlockList;
  end;
end;

function TInterPacketList.Add(AItem: TInterPacket): Integer;
var
  L: TList;
begin
//  Result := inherited Add(AItem);

  L := LockList;
  try
    Result := L.Add(AItem);
  finally
    UnlockList;
  end;
end;

procedure TInterPacketList.Clear;
var
  L: TList;
  A: TInterPacket;
  I: Integer;
begin
  L := LockList;
  try
    while (L.Count > 0) do
    begin
      A := L[0];
      if (A <> nil) then A.Free;
      L.Delete(0);
    end;
  finally
    UnlockList;
  end;
  inherited;
end;

procedure TInterPacketList.Delete(Index: Integer);
var
  L: TList;
  A: TInterPacket;
begin
//  inherited Delete(Index);

  L := LockList;
  try
    A := L.Items[Index];
    if (A <> nil) then A.Free;
    L.Delete(Index);
  finally
    UnlockList;
  end;
end;

procedure TInterPacketList.Insert(AIndex: Integer; AItem: TInterPacket);
var
  L: TList;
begin
//  inherited Insert(AIndex, AItem);

  L := LockList;
  try
    L.Insert(AIndex, AItem);
  finally
    UnlockList;
  end;
end;

function TInterPacketList.Remove(AItem: TInterPacket): Integer;
var
  L: TList;
begin
//  Result := inherited Remove(AItem);
//  if Result >= 0 then AItem.Free;

  L := LockList;
  try
    Result := L.Remove(AItem);
    if Result >= 0 then AItem.Free;
  finally
    UnlockList;
  end;
end;

//-----------------------------------------------------------------------------
//
//	TInterStream class
//
//-----------------------------------------------------------------------------
constructor TInterStream.Create;
begin
  queue := TInterPacketList.Create;

//  lock := TBCCritSec.Create;
	index := 0;
	is_interleaved := True;
	active := False;
	size := 10;
  ev_can_write := TBCAMEvent.Create(True);
	ev_can_write.SetEv;
	data := nil;
end;

destructor TInterStream.Destroy;
begin
  Flush;
  ev_can_write.Free;
  queue.Free;
//  lock.Free;
  inherited Destroy;
end;

procedure TInterStream.Flush;
var
  Packet: TInterPacket;
begin
	// delete all queued samples
{	while (queue.Count > 0) do
  begin
    Packet := queue[0];
    Packet.Free;
    queue.Delete(0);
	end; }

//  lock.Lock;
  try
  if (queue.Count > 0) then
    queue.Clear;
  finally
//    lock.UnLock;
  end;

	// since we haven't got anything - the stream is writable again
	ev_can_write.SetEv;
end;

function TInterStream.Write(APacket: TInterPacket): Integer;
begin
	// append the new packet into the queue
//  lock.Lock;
  try
	queue.Add(APacket);
  finally
//  lock.UnLock;
  end;
	if (queue.Count >= size) then ev_can_write.Reset;

	Result := 0;
end;

function TInterStream.Read(var APacket: TInterPacket): Integer;
var
  Packet: TInterPacket;
begin
	if (queue.Count = 0) then
  begin
    Result := -1;
    exit;
  end;

	// load the first packet
//	ASSERT(APacket);
//  lock.Lock;
  try
  Packet := queue[0];
  finally
//  lock.UnLock;
  end;
{  if not Assigned(Packet) then
  begin
    Result := -1;
    exit;
  end;}

	// if it's an EOS packet we won't remove it from the queue
	if (Packet.is_eos) then
  begin
    Result := -3;
    exit;
  end;

//  lock.Lock;
  try
  APacket := TInterPacket.Create(Packet);
  queue.Delete(0);
  finally
//  lock.UnLock;
  end;
//	APacket := Packet;

{  if not Assigned(APacket) then
  begin
    Result := -1;
    exit;
  end;}

	if (queue.Count < size) then ev_can_write.SetEv;
	Result := 0;
end;

function TInterStream.GetStartTime(var ATime: REFERENCE_TIME): Integer;
var
  Packet: TInterPacket;
begin
  Result := -1;

	if (queue.Count = 0) then exit;

	// get the first timestamp
	// Note: This makes only sense if the incomming packets carry timestamps
//  lock.Lock;
  try
  Packet := queue[0];
  finally
//  lock.UnLock;
  end;
//	ASSERT(ATime);

	ATime := Packet.rtStart_10mhz;
	Result := 0;
end;

function TInterStream.GetPacketCount: Integer;
begin
	Result := queue.Count;
end;

function TInterStream.IsEOS: Boolean;
var
  Packet: TInterPacket;
begin
  Result := False;

	// no packets = no EOS
	if (queue.Count = 0) then exit;

//  lock.Lock;
  try
  Packet := queue[0];
  finally
//  lock.UnLock;
  end;
	if (Packet.is_eos) then Result := True;
end;

//-----------------------------------------------------------------------------
//
//	TInterStreamList class
//
//-----------------------------------------------------------------------------
constructor TInterStreamList.Create;
begin
  inherited Create;
end;

destructor TInterStreamList.Destroy;
begin
  Clear;
  inherited Destroy;
end;

function TInterStreamList.GetItem(AIndex: Integer): TInterStream;
var
  L: TList;
begin
//  Result := inherited Items[AIndex];

  L := LockList;
  try
    Result := L.Items[AIndex];
  finally
    UnlockList;
  end;
end;

procedure TInterStreamList.SetItem(AIndex: Integer; AItem: TInterStream);
var
  L: TList;
begin
//  inherited Items[AIndex] := AItem;

  L := LockList;
  try
    L.Items[AIndex] := AItem;
  finally
    UnlockList;
  end;
end;

function TInterStreamList.GetCount: Integer;
var
  L: TList;
begin
  L := LockList;
  try
    Result := L.Count;
  finally
    UnlockList;
  end;
end;

function TInterStreamList.IndexOf(AItem: TInterStream): Integer;
var
  L: TList;
begin
//  Result := inherited IndexOf(AItem);

  L := LockList;
  try
    Result := L.IndexOf(AItem);
  finally
    UnlockList;
  end;
end;

function TInterStreamList.Add(AItem: TInterStream): Integer;
var
  L: TList;
begin
//  Result := inherited Add(AItem);

  L := LockList;
  try
    Result := L.Add(AItem);
  finally
    UnlockList;
  end;
end;

procedure TInterStreamList.Clear;
var
  L: TList;
  A: TInterStream;
  I: Integer;
begin
  L := LockList;
  try
    for I := 0 to L.Count - 1 do
    begin
      A := L.Items[I];
      if (A <> nil) then A.Free;
    end;
    L.Clear;
  finally
    UnlockList;
  end;
  inherited;

{  for I := 0 to Count - 1 do
    Items[I].Free;
  inherited; }
end;

procedure TInterStreamList.Delete(Index: Integer);
var
  L: TList;
  A: TInterStream;
begin
//  Items[Index].Free;
//  inherited Delete(Index);

  L := LockList;
  try
    A := L.Items[Index];
    if (A <> nil) then A.Free;
    L.Delete(Index);
  finally
    UnlockList;
  end;
end;

procedure TInterStreamList.Insert(AIndex: Integer; AItem: TInterStream);
var
  L: TList;
begin
//  inherited Insert(AIndex, AItem);

  L := LockList;
  try
    L.Insert(AIndex, AItem);
  finally
    UnlockList;
  end;
end;

function TInterStreamList.Remove(AItem: TInterStream): Integer;
var
  L: TList;
begin
//  Result := inherited Remove(AItem);
//  if Result >= 0 then AItem.Free;

  L := LockList;
  try
    Result := L.Remove(AItem);
    if Result >= 0 then AItem.Free;
  finally
    UnlockList;
  end;
end;

//-----------------------------------------------------------------------------
//
//	TInterleaver class
//
//-----------------------------------------------------------------------------
constructor TInterleaver.Create;
begin
  streams := TInterStreamList.Create;

  lock_queue := TBCCritSec.Create;

  ev_abort := TBCAMEvent.Create(True);
  ev_can_read := TBCAMEvent.Create(True);

	offset := 0;
	last_gt := GetTickCount;

	ev_can_read.Reset;
	ev_abort.Reset;
end;

destructor TInterleaver.Destroy;
begin
  Clear;
  streams.Free;

	ev_can_read.Free;
	ev_abort.Free;

  lock_queue.Free;
  inherited Destroy;
end;

procedure TInterleaver.Clear;
var
  I: Integer;
  Stream: TInterStream;
begin
	// delete all streams
{	for I := 0 to streams.Count - 1 do
  begin
    Stream := streams[i];
    Stream.Free;
	end; }
	streams.clear;
end;

function TInterleaver.AddStream: TInterStream;
begin
  Result := TInterStream.Create;
	Result.Index := streams.Add(Result);
  Result.lock := lock_queue;
end;

procedure TInterleaver.SetAbort(AAbort: Boolean);
begin
	if (AAbort) then
		ev_abort.SetEv
	else
		ev_abort.Reset;
end;

procedure TInterleaver.FlushStream(AStreamNo: Integer);
var
	CanRead: Boolean;
  I: Integer;
  Stream: TInterStream;
begin
  lock_queue.Lock;
  try
    if (AStreamNo < 0) or (AStreamNo >= streams.Count) then exit;

    streams[AStreamNo].Flush;

    // update the CanRead event
    CanRead := False;

    for I := 0 to streams.Count - 1 do
    begin
      Stream := streams[I];
      if (stream.queue.Count > 0) then
      begin
        CanRead := True;
        break;
      end;
    end;

    if (not CanRead) then ev_can_read.Reset;
  finally
    lock_queue.UnLock;
  end;
end;

procedure TInterleaver.Flush;
var
  I: Integer;
begin
  lock_queue.Lock;
  try
    // flush everything
    for I := 0 to streams.Count - 1 do
      streams[I].Flush;

    ev_can_read.Reset;
  finally
    lock_queue.UnLock;
  end;
end;

function TInterleaver.Write(APacket: TInterPacket): Integer;
var
  StreamNo: Integer;
  Stream: TInterStream;
begin
  lock_queue.Lock;
  try
    StreamNo := APacket.stream_no;

    if (StreamNo < 0) or (StreamNo >= streams.Count) then
    begin
      // invalid stream index - delete the packet
      APacket.Free;
      Result := - 1;
      exit;
    end;

    // append it into the queue
    Stream := streams[StreamNo];
    Result := Stream.Write(APacket);
    if (Result < 0) then exit;

    // mark as ready to read
    ev_can_read.SetEv;
  finally
    lock_queue.UnLock;
  end;
end;

function TInterleaver.Read(var APacket: TInterPacket; ATimeout: DWORD = INFINITE): Integer;
var
	StartTime, EndTime, LowestTime: Int64;
	LowestTimeIndex: Integer;
	CanDeliver: Boolean;
	IsEOS: Boolean;
  WaitHandles: array[0..1] of THandle;
	WaitResult: DWORD;
  I: Integer;
  Stream: TInterStream;
  PacketCount: Integer;
  Ret: Integer;
begin
{
  Synchronnous read operation with timeout.
  Result values:
    0: success
   -1: timeout
   -2: abort
}

  EndTime := GetTime + ATimeout;
  LowestTimeIndex := -1;
	WaitHandles[0] := ev_can_read.Handle;
  WaitHandles[1] := ev_abort.Handle;

	repeat
    Result := -1;

		// let's wait and see what happens
		WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, (EndTime - GetTime));

		// abort ?
		if (ev_abort.Check) then
    begin
      Result := -2;
      exit;
    end;

		if (WaitResult = WAIT_TIMEOUT) or (GetTime > EndTime) then
    begin
      Result := -1;
      exit;
    end;

    lock_queue.Lock;
    try
			{
				Scan through all the streams and find the one with
				lowest start time.
			}

			LowestTime := -1;
			CanDeliver := True;
			IsEOS := True;

      for I := 0 to streams.Count - 1 do
      begin
        Stream := streams[I];
        if not (Stream.active) then continue;

				// is at least one still working ?
				if (Stream.is_interleaved) and (not Stream.IsEOS) then
          IsEOS := False;

				// is there some packet in the queue ?
				Ret := Stream.GetStartTime(StartTime);
				if (Ret = 0) then
        begin
					if (LowestTimeIndex = -1) then
          begin
						// always take the first one
						LowestTimeIndex := I;
						LowestTime := StartTime;
					end
          else
          begin
						// take the others if they are lower
						if (StartTime < LowestTime) then
            begin
              LowestTimeIndex := I;
              LowestTime := StartTime;
						end;
					end;
				end;

				// all interleaved streams must have at least one
				// packet in the queue
				PacketCount := Stream.GetPacketCount;
				if (Stream.is_interleaved) and (PacketCount = 0) then
        begin
					CanDeliver := False;

					// nothing to do - wait for some more packets
					ev_can_read.Reset;
        end;
      end;

			// end of stream - all interleaved streams report EOS
			if (IsEOS) then
      begin
        Result := -3;
        exit;
      end;

			// now we've got one. so read it.
			if (LowestTimeIndex >= 0) and (CanDeliver) then
      begin
				Result := streams[LowestTimeIndex].Read(APacket);
        exit;
			end;
    finally
      lock_queue.UnLock;
		end;
	until (True);
//  Result := 0;
end;

function TInterleaver.GetPacket(var APacket: TInterPacket; AStreamNo: Integer): Integer;
var
  WaitHandles: array[0..1] of THandle;
	WaitResult: DWORD;
begin
//	ASSERT(APacket);

	WaitHandles[0] := streams[AStreamNo].ev_can_write.Handle;
  WaitHandles[1] := ev_abort.Handle;
	WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, INFINITE);

	// are we being aborted ?
	if (ev_abort.Check) then
  begin
		APacket := nil;
		Result := -1;
    exit;
	end;

	// return a new packet instance with associated stream index
  lock_queue.Lock;
  try
	APacket := TInterPacket.Create;
  APacket.stream_no := AStreamNo;
  finally
    lock_queue.UnLock;
  end;

	Result := 0;
end;

function TInterleaver.GetTime: Int64;
var
  Time: DWORD;
begin
	// 32-bit overflow counter
	Time := GetTickCount;
	if (Time < last_gt) then
    Inc(offset, $0100000000);
	last_gt := Time;
	Result := Time + offset;
end;

//-----------------------------------------------------------------------------
//
//	Muxing Subsystem
//
//-----------------------------------------------------------------------------

//-----------------------------------------------------------------------------
//
//	TPosPassThru class
//
//-----------------------------------------------------------------------------
constructor TPosPassThru.Create(AudioMixer: TAudioMixer; name: String; Unk: IUnknown; out hr: HRESULT; Output: TAudioMixerOutputPin);
begin
//  writelog('Create');
  FAudioMixer := AudioMixer;
  FOutput := Output;
  FCount := 0;
//  assert(PinsList <> nil);
  inherited Create(Name,Unk);
end;

function TPosPassThru.ForceRefresh: HRESULT;
begin
//  writelog('ForceRefresh');
  Result := S_OK;
end;

function TPosPassThru.get_CurrentPosition(out pllTime: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('get_CurrentPosition');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.get_CurrentPosition(pllTime);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.get_Duration(out plength: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('get_Duration');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.get_Duration(plength);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.get_PrerollTime(out pllTime: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('get_PrerollTime');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.get_PrerollTime(pllTime);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.get_Rate(out pdRate: double): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('get_Rate');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.get_Rate(pdRate);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.CanSeekForward(out pCanSeekForward: Integer): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('CanSeekForward');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if FAILED(Result) then exit;

      Result := MP.CanSeekForward(pCanSeekForward);
      MP := nil;
      if FAILED(Result) then exit;
    end;
  end;
end;

function TPosPassThru.CanSeekBackward(out pCanSeekBackward: Integer): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('CanSeekBackward');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if FAILED(Result) then exit;

      Result := MP.CanSeekBackward(pCanSeekBackward);
      MP := nil;
      if FAILED(Result) then exit;
    end;
  end;
end;

function TPosPassThru.get_StopTime(out pllTime: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('get_StopTime');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.get_StopTime(pllTime);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetAvailable(out pEarliest, pLatest: int64): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetAvailable');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetAvailable(pEarliest, pLatest);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetCapabilities(out pCapabilities: DWORD): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetCapabilities');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetCapabilities(pCapabilities);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.CheckCapabilities(
  var pCapabilities: DWORD): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('CheckCapabilities');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if FAILED(Result) then exit;

      Result := MS.CheckCapabilities(pCapabilities);
      MS := nil;
      if FAILED(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetCurrentPosition(out pCurrent: int64): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Stop: int64;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetCurrentPosition');
  Result := GetMediaTime(pCurrent, Stop);
  if SUCCEEDED(Result) then
    Result := NOERROR
  else
    begin
      for I := 0 to FAudioMixer.InPins.Count - 1 do
      begin
        Input := FAudioMixer.InPins[I];
        if (Input <> nil) and (Input.IsConnected) then
        begin
          Result := GetPeerSeeking(MS, I);
          if Failed(Result) then exit;

          Result := MS.GetCurrentPosition(pCurrent);
          MS := nil;
          if Failed(Result) then exit;
        end;
      end;
    end;
end;

function TPosPassThru.ConvertTimeFormat(out pTarget: int64;
  pTargetFormat: PGUID; Source: int64; pSourceFormat: PGUID): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('ConvertTimeFormat');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if FAILED(Result) then exit;

      Result := MS.ConvertTimeFormat(pTarget, pTargetFormat, Source, pSourceFormat);
      MS := nil;
      if FAILED(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetDuration(out pDuration: int64): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetDuration');
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetDuration(pDuration);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetMediaTime(out StartTime,
  EndTime: Int64): HRESULT;
begin
//  writelog('GetMediaTime');
  Result := E_FAIL;
end;

// Return the IMediaPosition interface from our peer
function TPosPassThru.GetPeer(out MP: IMediaPosition; PinNum: Integer): HRESULT;
var
  Connected: IPin;
  Pin: IPin;
begin
//  writelog('GetPeer');
  if (PinNum > FAudioMixer.InPins.Count - 1) then
  begin
    Result := E_NOTIMPL;
    exit;
  end;

  Pin := IPin(FAudioMixer.InPins[PinNum]);
  Result := Pin.ConnectedTo(Connected);
  if Failed(Result) then
    begin
      Result := E_NOTIMPL;
      exit;
    end;

  Result := Connected.QueryInterface(IID_IMediaPosition, MP);
  Connected := nil;
  if Failed(Result) then
    begin
      Result := E_NOTIMPL;
      exit;
    end;

  Result := S_OK;
end;

function TPosPassThru.GetPeerSeeking(out MS: IMediaSeeking; PinNum: Integer): HRESULT;
var
  Connected: IPin;
  Pin: IPin;
begin
//  writelog(Format('GetPeerSeeking PinNum %d', [PinNum]));
//  writelog('GetPeerSeeking');
  MS := nil;

  if (PinNum > FAudioMixer.InPins.Count - 1) then
  begin
    Result := E_NOTIMPL;
    exit;
  end;

//  writelog('GetPeerSeeking1');

  Pin := IPin(FAudioMixer.InPins[PinNum]);
//  writelog('GetPeerSeeking12');
  Result := Pin.ConnectedTo(Connected);
//  writelog('GetPeerSeeking13');
  if Failed(Result) then
    begin
      Result := E_NOTIMPL;
      exit;
    end;

//  writelog('GetPeerSeeking2');
  Result := Connected.QueryInterface(IID_IMediaSeeking, MS);
  Connected := nil;
  if Failed(Result) then
    begin
      Result := E_NOTIMPL;
      exit;
    end;

//  writelog('GetPeerSeeking3');
  Result := S_OK;
end;

function TPosPassThru.GetPositions(out pCurrent, pStop: int64): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetPositions');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetPositions(pCurrent, pStop);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetPreroll(out pllPreroll: int64): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetPreroll');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetPreroll(pllPreroll);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetRate(out pdRate: double): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetRate');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetRate(pdRate);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetStopPosition(out pStop: int64): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetStopPosition');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetStopPosition(pStop);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.GetTimeFormat(out pFormat: TGUID): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('GetTimeFormat');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.GetTimeFormat(pFormat);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.IsFormatSupported(const pFormat: TGUID): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('IsFormatSupported');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
//  writelog('IsFormatSupported1');
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.IsFormatSupported(pFormat);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.IsUsingTimeFormat(const pFormat: TGUID): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('IsUsingTimeFormat');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.IsUsingTimeFormat(pFormat);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.put_CurrentPosition(llTime: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('put_CurrentPosition');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.put_CurrentPosition(llTime);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.put_PrerollTime(llTime: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('put_PrerollTime');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.put_PrerollTime(llTime);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.put_Rate(dRate: double): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('put_Rate');
  if (dRate = 0.0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.put_Rate(dRate);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.put_StopTime(llTime: TRefTime): HResult;
var
  I: Integer;
  MP: IMediaPosition;
  Input: TAudioMixerInputPin;
begin
//  writelog('put_StopTime');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeer(MP, I);
      if Failed(Result) then exit;

      Result := MP.put_StopTime(llTime);
      MP := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.QueryPreferredFormat(out pFormat: TGUID): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('QueryPreferredFormat');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.QueryPreferredFormat(pFormat);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.SetPositions(var pCurrent: int64;
  dwCurrentFlags: DWORD; var pStop: int64; dwStopFlags: DWORD): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
  Output: TAudioMixerOutputPin;

  MediaControl: IMediaControl;
  AState: TFilterState;
begin
  Result := S_OK;

//        FAudioMixer.FLock.Lock;
//        try
  Inc(FCount);
//        finally
//          FAudioMixer.FLock.UnLock;
//        end;

//  if (FCount = FAudioMixer.GetConnectedOutPinCount) then
  begin
//FAudioMixer.FcsReceive.Lock;
try
    AState := FAudioMixer.State;
    if (AState <> State_Stopped) then
    begin
      if (FAudioMixer.FThread.ThreadExists) then
      begin
//        FAudioMixer.FThread.CallWorker(Cardinal(CMD_STOP));
//        FAudioMixer.FThread.CallWorker(Cardinal(CMD_EXIT));
//        FAudioMixer.FThread.Close;
      end;
    end;

finally
//FAudioMixer.FcsReceive.UnLock;
end;

    for I := 0 to FAudioMixer.OutPins.Count - 1 do
    begin
      Output := FAudioMixer.OutPins[I];
      if (Output <> nil) and (Output.IsConnected) then
      begin
//        OutPut.FThread.CallWorker(Cardinal(CMD_STOP));
//        OutPut.DeliverBeginFlush;
      end;
    end;

    for I := 0 to FAudioMixer.InPins.Count - 1 do
    begin
      Input := FAudioMixer.InPins[I];
      if (Input <> nil) and (Input.IsConnected) then
      begin
        Result := GetPeerSeeking(MS, I);
        if Failed(Result) then exit;

{        FAudioMixer.FcsReceive.Lock;
        try
  //        Input.ClearAudioSamplesBeforeRefTime(pCurrent);
          Input.ClearAudioSamples;
          Input.Reset;
        finally
          FAudioMixer.FcsReceive.UnLock;
        end; }

        Result := MS.SetPositions(pCurrent, dwCurrentFlags, pStop, dwStopFlags);
        MS := nil;
        if Failed(Result) then exit;
      end;
    end;
//          FAudioMixer.interleaver.Flush;


    for I := 0 to FAudioMixer.OutPins.Count - 1 do
    begin
      Output := FAudioMixer.OutPins[I];
      if (Output <> nil) and (Output.IsConnected) then
      begin
//        OutPut.DeliverEndFlush;
//        OutPut.Reset;
//        OutPut.FThread.CallWorker(Cardinal(CMD_PAUSE));
      end;
    end;

//FAudioMixer.FcsReceive.Lock;
try
    if (AState <> State_Stopped) then
    begin
      if (FAudioMixer.FThread.ThreadExists) then
      begin
//        FAudioMixer.FThread.Create_;
//        FAudioMixer.FThread.CallWorker(Cardinal(CMD_RUN));
      end;
    end;
finally
//FAudioMixer.FcsReceive.UnLock;
end;
//        FAudioMixer.FLock.Lock;
//        try
    FCount := 0;
//        finally
//          FAudioMixer.FLock.UnLock;
//        end;
  end;

  exit;

{  FAudioMixer.GRaph.QueryInterface(IMediaControl, MediaControl);
  if Assigned(MediaControl) then
  begin
    MediaControl.GetState(0, AState);
    MediaControl.Stop;
  end;

//  FAudioMixer.interleaver.Flush;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

//  WriteLog('SetPositions Start');
      FAudioMixer.FcsData.Lock;
      try
//        FAudioMixer.interleaver.streams[0].queue.Clear;
        Input.ClearAudioSamples;
        Input.Reset;
      finally
        FAudioMixer.FcsData.UnLock;
      end;
//  WriteLog('SetPositions End');

      Result := MS.SetPositions(pCurrent, dwCurrentFlags, pStop, dwStopFlags);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;

  for I := 0 to FAudioMixer.OutPins.Count - 1 do
  begin
    Output := FAudioMixer.OutPins[I];
    if Assigned(Output) and (Output.IsConnected) then
    begin
      OutPut.Reset;
//      OutPut.FTime := pCurrent;//
//      Output.ev_can_read.Reset;
//      sleep(1000);
//      FAudioMixer.FcsData.Lock;
//      FAudioMixer.FcsData.UnLock;
    end;
  end;
//      MediaControl.Run;
  if Assigned(MediaControl) then
  begin
    if AState = State_Paused then
      MediaControl.Pause
    else if AState = State_Running then
      MediaControl.Run;

    MediaControl := nil;
  end; }
end;

function TPosPassThru.SetRate(dRate: double): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('SetRate');
  if (dRate = 0.0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.SetRate(dRate);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

function TPosPassThru.SetTimeFormat(const pFormat: TGUID): HRESULT;
var
  I: Integer;
  MS: IMediaSeeking;
  Input: TAudioMixerInputPin;
begin
//  writelog('SetTimeFormat');
  Result := S_OK;
  for I := 0 to FAudioMixer.InPins.Count - 1 do
  begin
    Input := FAudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      Result := MS.SetTimeFormat(pFormat);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
end;

//-----------------------------------------------------------------------------
//
//	TOutputThread class
//
//-----------------------------------------------------------------------------
function TOutputThread.ThreadProc: DWORD;
begin
  Result := FOutput.ThreadProc;
end;

//-----------------------------------------------------------------------------
//
//	TAudioMixerOutputPin class
//
//-----------------------------------------------------------------------------
constructor TAudioMixerOutputPin.Create(ObjectName: string; parent: TAudioMixer;
      out hr: HRESULT; Name: WideString);
begin
  ev_abort := TBCAMEvent.Create(True);
  ev_can_read := TBCAMEvent.Create(True);

//  FThread := TOutputThread.Create;
//  FThread.FOutput := Self;

  inherited Create(ObjectName, parent, parent.FLock, hr, Name);
  mux := parent;
  FRefCount := 0;

  FBufferSamples := NSAMPLES;

  FAudioSampleBuffer := CoTaskMemAlloc(MAX_BUFFER_SIZE);
//  GetMem(FAudioSampleBuffer, MAX_BUFFER_SIZE);
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);
  FTime := 0;

  FAudioSamples := TAudioSampleList.Create;

	ev_can_read.Reset;
	ev_abort.Reset;

  FFirstDelivered := False;
end;

destructor TAudioMixerOutputPin.Destroy;
begin
  if (FAudioSampleBuffer <> nil) then
    CoTaskMemFree(FAudioSampleBuffer);
//    FreeMem(FAudioSampleBuffer);

  FAudioSamples.Clear;
  FAudioSamples.Free;

	ev_can_read.Free;
	ev_abort.Free;

  inherited Destroy;
//  FThread.Free;
end;

function TAudioMixerOutputPin.GetIndex: Integer;
begin
  Result := mux.OutPins.IndexOf(Self);
end;

function TAudioMixerOutputPin.NonDelegatingAddRef: Integer;
begin
//  Result := inherited NonDelegatingAddRef;

//  FLock.Lock;
  try
  ASSERT(InterlockedIncrement(FRefCount) > 0);
//  Result := FFilter._AddRef;
  Result := FRefCount;
  finally
//    FLock.UnLock;
  end;
end;

function TAudioMixerOutputPin.NonDelegatingRelease: Integer;
var
  DefaultCount: Integer;
  I: Integer;
begin
//  Result := inherited NonDelegatingRelease;

//  FLock.Lock;
  try
  InterlockedDecrement(FRefCount);
  ASSERT(FRefCount >= 0);

  if (FRefCount <= 1) then
  begin
    DefaultCount := 2; // default forces pin deletion
//    DefaultCount := 0;
    if (FRefCount = 1) then
    begin
      // Walk the list of pins, looking for count of free pins
      DefaultCount := mux.OutPins.Count - mux.GetConnectedOutPinCount;
    end;

    // If there are two free pins, delete this one.
    // NOTE: normall
    if (DefaultCount >= 2) then
    begin
      FRefCount := 0;
      Result := FRefCount;
      mux.DeleteOutPin(Self);
      exit;
    end;
  end;

  Result := FRefCount;
//  Result := FFilter._Release;
  finally
//    FLock.UnLock;
  end;
end;

function TAudioMixerOutputPin.NonDelegatingQueryInterface(
  const IID: TGUID; out Obj): HRESULT;
var
  HR: HResult;
begin
//  FLock.Lock;
  try
	if ((IsEqualGUID(IID, IID_IMediaPosition)) or (IsEqualGUID(IID, IID_IMediaSeeking))) then
  begin
		// create a PosPassThru object to work with the first input pin
      if (Index = 0) then
      begin
        if (mux.FPosPassThru = nil) then
        begin
          mux.FPosPassThru := TPosPassThru.Create(mux, 'AudioMixer PosPassThru', inherited GetOwner, HR, Self);
          Result := mux.FPosPassThru.QueryInterface(IID_IMediaSeeking, IUnknown(mux.Position));
  //        if Assigned(Position) then
  //          Position.GetDuration(Dur);
        end;
        Result := mux.FPosPassThru.QueryInterface(iid, obj);
      end
      else
        Result := inherited NonDelegatingQueryInterface(IID, Obj);

{		if not Assigned(position) then
    begin
			Result := CreatePosPassThru(GetOwner, False, mux.InPins[0], position);
			if Failed(Result) then exit;
		end;

		Result := position.QueryInterface(IID, Obj); }
	end
  else
		Result := inherited NonDelegatingQueryInterface(IID, Obj);
  finally
//    FLock.UnLock;
  end;
end;

function TAudioMixerOutputPin.CheckMediaType(pmt: PAMMediaType): HRESULT;
begin
	// forward to mux class
	Result := mux.CheckOutputType(Self, pmt);
end;

function TAudioMixerOutputPin.SetMediaType(pmt: PAMMediaType): HRESULT;
begin
	// forward to mux class
	Result := inherited SetMediaType(pmt);
	if Failed(Result) then exit;
	Result := mux.SetOutputType(Self, pmt);
end;

function TAudioMixerOutputPin.CompleteConnect(ReceivePin: IPin): HRESULT;
begin
	// forward to mux class
	Result := inherited CompleteConnect(ReceivePin);
	if Failed(Result) then exit;
	Result := mux.CompleteOutputConnect(ReceivePin);
end;

function TAudioMixerOutputPin.BreakConnect: HRESULT;
begin
	// forward to mux class
	Result := inherited BreakConnect;
	if Failed(Result) then exit;
	Result := mux.BreakOutputConnect;
end;

function TAudioMixerOutputPin.GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT;
begin
	// forward to mux class
	Result := mux.GetOutputMediaType(Position, MediaType);
end;

function TAudioMixerOutputPin.DecideBufferSize(Alloc: IMemAllocator; Prop: PAllocatorProperties): HRESULT;
begin
	// forward to mux class
	Result := mux.DecideBufferSize(Self, Alloc, Prop);
end;

// qual prop
function TAudioMixerOutputPin.Notify(Sendr: IBaseFilter; q: TQuality): HRESULT;
begin
	// right now we don't do anything ...
	Result := NOERROR;
end;

// The pin is active - start up the worker thread
function TAudioMixerOutputPin.Active: HRESULT;
var
  HR: HRESULT;
begin
  FLock.Lock;
  try
    if (FFilter.IsActive) then
    begin
      Result := S_FALSE;	// succeeded, but did not allocate resources (they already exist...)
      Exit;
    end;

    // do nothing if not connected - its ok not to connect to
    // all pins of a source filter
    if not IsConnected then
    begin
      Result := NOERROR;
      Exit;
    end;

    // Create the output queue if we have to
    if (FOutputQueue = nil) then
    begin
      FOutputQueue := TBCOutputQueue.Create(FFilter, GetConnected, HR, nil, True, False, 1, false, DEFAULTCACHE,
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

    Result := inherited Active;
    if Failed(Result) then
      Exit;

{    ASSERT(not FThread.ThreadExists);

    // start the thread
    if not FThread.Create_ then
    begin
      Result := E_FAIL;
      Exit;
    end;

    // Tell thread to initialize. If OnThreadCreate Fails, so does this.
//    Result := Init;
    Result := FThread.CallWorker(Ord(CMD_INIT));
    if Failed(Result) then
      Exit;

//    Result := Pause;
    Result := FThread.CallWorker(Ord(CMD_PAUSE)); }

    FFirstDelivered := True;
  finally
    FLock.UnLock;
  end;
end;

// Pin is inactive - shut down the worker thread
// Waits for the worker to exit before returning.
function TAudioMixerOutputPin.Inactive: HRESULT;
begin
  FLock.Lock;
  try

    // do nothing if not connected - its ok not to connect to
    // all pins of a source filter
    if not IsConnected then
    begin
      Result := NOERROR;
      Exit;
    end;

    // Delete the output queus associated with the pin.
    if (FOutputQueue <> nil) then
      FreeAndNil(FOutputQueue);

    // !!! need to do this before trying to stop the thread, because
    // we may be stuck waiting for our own allocator!!!

    Result := inherited Inactive;  // call this first to Decommit the allocator
    if Failed(Result) then
      Exit;

{    if FThread.ThreadExists then
    begin
//	    Result := Stop;
      Result := FThread.CallWorker(Ord(CMD_STOP));

    	if Failed(Result) then
        Exit;

//	    Result := Exit_;
      Result := FThread.CallWorker(Ord(CMD_EXIT));
      if Failed(Result) then
        Exit;

	    FThread.Close;	// Wait for the thread to exit, then tidy up.
    end;  }

    Result := NOERROR;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixerOutputPin.Deliver(Sample: IMediaSample): HRESULT;
begin
  if (Sample = nil) then
  begin
    Result := E_POINTER;
    exit;
  end;

  // Make sure that we have an output queue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

      {$IFDEF DEBUG}
        DbgLog(Format('TAudioMixerOutputPin, Deliver. Sample:%p', [Pointer(Sample)]));
      {$ENDIF}
  Sample._AddRef;
	Result := FOutputQueue.Receive(Sample);
//  Sample := nil;
end;

function TAudioMixerOutputPin.Delivers(pSamples: PIMediaSampleArray; nSamples: Longint;
        out nSamplesProcessed: Longint): HRESULT;
var
  I: Integer;
begin
  if (pSamples = nil) then
  begin
    Result := E_POINTER;
    exit;
  end;

  // Make sure that we have an output queue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  for I := 0 to nSamples - 1 do
  begin
//    pSamples^[I]._AddRef;
  end;

//	Result := FOutputQueue.ReceiveMultiple(pSamples, nSamples, nSamplesProcessed);
end;

function TAudioMixerOutputPin.DeliverEndOfStream: HRESULT;
begin
  // Make sure that we have an output queue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.EOS;
  Result := NOERROR;
end;

function TAudioMixerOutputPin.DeliverBeginFlush: HRESULT;
begin
  // Make sure that we have an output queue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.BeginFlush;
  Result := NOERROR;

{  Result := S_OK;
  if IsConnected and (mux.State <> State_Stopped) then
    Result := inherited DeliverBeginFlush; }
end;

function TAudioMixerOutputPin.DeliverEndFlush: HRESULT;
begin
  // Make sure that we have an output queue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.EndFlush;
  Result := NOERROR;

{  Result := S_OK;
  if IsConnected and (mux.State <> State_Stopped) then
    Result := inherited DeliverEndFlush; }
end;

function TAudioMixerOutputPin.DeliverNewSegment(Start, Stop: TReferenceTime; Rate: double): HRESULT;
begin
  // Make sure that we have an output queue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.NewSegment(Start, Stop, Rate);
  Result := NOERROR;
end;

{function TAudioMixerOutputPin.GetRequest: TThreadCommand;
begin
  Result := TThreadCommand(FThread.GetRequest);
end;

function TAudioMixerOutputPin.CheckRequest(var com: TThreadCommand): boolean;
begin
  Result := FThread.CheckRequest(@Com);
end; }

// When this returns the thread exits
// Return codes > 0 indicate an error occured
function TAudioMixerOutputPin.ThreadProc: DWORD;
var
  com, cmd: TThreadCommand;
begin
	while (True) do
  begin
		Cmd := TThreadCommand(FThread.GetRequest);
		case Cmd of
      CMD_EXIT:
      begin
        FThread.Reply(NOERROR);
        Result := 0;
        exit;
      end;
		  CMD_STOP:
      begin
        FThread.Reply(0);
      end;
		  CMD_PAUSE:
			begin
				FThread.Reply(0);
        while not (FThread.CheckRequest(nil)) do
        begin

    while (FAudioSamples.Count > 0) and not (FThread.CheckRequest(nil)) do
//        if FAudioSamples.Count > 0 then
        begin
          OutPutSample;
        end;

    Sleep(1);
        end;
      end;
		  else FThread.Reply(NOERROR);
		end;
	end;

	Result := 0;
end;

{// Grabs a buffer and calls the users processing function.
// Overridable, so that different delivery styles can be catered for.
function TAudioMixerOutputPin.DoBufferProcessingLoop: HRESULT;
var
  com: TThreadCommand;
  Sample: IMediaSample;
  WaitHandles: array[0..1] of THandle;
  WaitResult: DWORD;
begin

//  OnThreadStartPlay;
  repeat
  begin
	WaitHandles[0] := ev_can_read.Handle;
  WaitHandles[1] := ev_abort.Handle;

	  while not CheckRequest(com) do
    begin
		// let's wait and see what happens
		WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, 20);

		// abort ?
{		if (ev_abort.Check) then
    begin
      Result := -2;
      exit;
    end;

		if (WaitResult = WAIT_TIMEOUT) then //or (GetTime > EndTime) then
    begin
      Result := -1;
      exit;
    end; }

//    if (WaitResult = WAIT_OBJECT_0) then
//    while FAudioSamples.Count > 0 do
//    OutPutSample;
					// nothing to do - wait for some more packets
{          if FAudioSamples.Count <= 0 then
					ev_can_read.Reset; }

//      OutPutSample;
//      Sleep(1);
{	    Result := GetDeliveryBuffer(Sample, nil, nil, 0);
	    if Failed(Result) then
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
        {$IFDEF DEBUG}
{          DbgLog(format('Deliver() returned %08x; stopping', [Result]));
        {$ENDIF}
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
	      end; }
        // all paths release the sample
{	  end;

    // For all commands sent to us there must be a Reply call!

	  if ((com = CMD_RUN) or (com = CMD_PAUSE)) then
	    FThread.Reply(NOERROR) else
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

function TAudioMixerOutputPin.OutPutBuffer(AData: Pointer; ABuffer: PInt64): HRESULT;
var
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  Channels: Integer;
  BitsPerSample: Integer;
  ValidBitsPerSample: Integer;
  BytesPerSample: Integer;

  I, C, J: Integer;
  Buffer: PInt64;
begin
  Result := S_FALSE;
  if not IsConnected then exit;
  if (AData = nil) then exit;
  if (ABuffer = nil) then exit;

  // deinterleaving and windowing
  PWfx := AMMediaType^.pbFormat;
  Channels := PWfx^.nChannels;
  BitsPerSample := PWfx^.wBitsPerSample;
  ValidBitsPerSample := BitsPerSample;
	if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
	begin
		PWfxExt := AMMediaType^.pbFormat;
    ValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
  end;

	BytesPerSample := ValidBitsPerSample div 8;

  for I := 0 to FBufferSamples - 1 do
  begin
    for C := 0 to Channels - 1 do
    begin
      Buffer := ABuffer;
      Inc(Buffer, C * FBufferSamples + I);

      if (ValidBitsPerSample = 8) and (BitsPerSample = 8) then
      begin
        PByte(AData)^ := Buffer^;
        Inc(PByte(AData));
      end
      else if (ValidBitsPerSample <= 64) and (BitsPerSample <= 64) then
      begin
				for J := 0 to BytesPerSample - 1 do
        begin
          PByte(AData)^ := Buffer^ shr (J * 8);
          Inc(PByte(AData));
        end;
      end;
    end;
  end;

  Result := S_OK;
end;

function TAudioMixerOutputPin.OutPutSample: HRESULT;
var
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  Channels: Integer;
  BitsPerSample: Integer;
  ValidBitsPerSample: Integer;
  BytesPerSample: Integer;
  SampleSize: Integer;

  Sample: IMediaSample;
  Start, Stop: TReferenceTime;

  Data: PByte;
  HR: HResult;
  AudioSample: TAudioSample;
begin
  Result := S_FALSE;
  if not IsConnected then exit;

//  if FAudioSamples.Count <= 0 then exit;

{$IFDEF DEBUG}
    DbgLog(nil, 'GetDeliveryBuffer Start');
{$ENDIF}
//  mux.FcsReceive.Lock;
  try
//  AudioSample := FAudioSamples[0];
  // Allocate output sample
  if Failed(GetDeliveryBuffer(Sample, nil, nil, 0)) then
  begin
//  WriteLog('GetDeliveryBuffer Failed');
{$IFDEF DEBUG}
    DbgLog(nil, 'GetDeliveryBuffer Failed');
{$ENDIF}
    Sleep(1);
    Result := E_FAIL;
    exit;
  end;

{$IFDEF DEBUG}
    DbgLog(nil, 'GetDeliveryBuffer End');
{$ENDIF}
//  mux.FcsData.Lock;
  try
  PWfx := AMMediaType^.pbFormat;
  Channels := PWfx^.nChannels;
  BitsPerSample := PWfx^.wBitsPerSample;
  ValidBitsPerSample := BitsPerSample;
	if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
	begin
		PWfxExt := AMMediaType^.pbFormat;
    ValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
  end;

	BytesPerSample := ValidBitsPerSample div 8;

  SampleSize := FBufferSamples * Channels * BytesPerSample;

  if Failed(Sample.SetActualDataLength(SampleSize)) then
  begin
//  WriteLog('SetActualDataLength Failed');
    Result := E_FAIL;
    exit;
  end;

  Sample.SetSyncPoint(True);
  Sample.SetMediaTime(0, 0);
      Sample.SetTime(0, 0);
//      Sample.GetTime(Start, Stop);

  Sample.SetDiscontinuity(FFirstDelivered);

  // Timestamps
  if (FTime <> -1) then
  begin
    Stop := FTime + Trunc(FBufferSamples * (10000000 / PWfx^.nSamplesPerSec));
    Sample.SetTime(@FTime, @Stop);
//        Sample.SetMediaTime(@FTime, @Stop);
//  WriteLog(Format('FTime %d, Stop %d', [FTime, Stop]));
    FTime := Stop;
//        OutPins[I].FTime := Stop;
  end;

  // Data
  if Failed(Sample.GetPointer(Data)) then
  begin
//  WriteLog('GetPointer Failed');
    exit;
  end;
  if (Data = nil) then
  begin
//  WriteLog('Assigned(Data) Failed');
    exit;
  end;
//  if Failed(OutPutBuffer(Data, AudioSample.Buffer)) then
  if Failed(OutPutBuffer(Data, FAudioSampleBuffer)) then
  begin
//  WriteLog('OutPutBuffer Failed');
    exit;
  end;

  // Deliver sample
  Result := Deliver(Sample);
//  if Failed(Result) then
//  WriteLog('Deliver Failed');
//      Sample := nil;

//FAudioSamples.Delete(0);
  FFirstDelivered := False;
  finally
//    mux.FcsData.UnLock;
  end;
  finally
//  mux.FcsReceive.UnLock;
  end;
end;

procedure TAudioMixerOutputPin.Reset;
begin
//  FAudioSamples.Clear;
  FTime := -1;
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);
end;

//-----------------------------------------------------------------------------
//
//	TAudioMixerOutputPinList class
//
//-----------------------------------------------------------------------------
constructor TAudioMixerOutputPinList.Create;
begin
  inherited Create;
end;

destructor TAudioMixerOutputPinList.Destroy;
begin
  Clear;
  inherited Destroy;
end;

function TAudioMixerOutputPinList.GetItem(AIndex: Integer): TAudioMixerOutputPin;
var
  L: TList;
begin
//  Result := inherited Items[AIndex];

  L := LockList;
  try
    Result := L.Items[AIndex];
  finally
    UnlockList;
  end;
end;

procedure TAudioMixerOutputPinList.SetItem(AIndex: Integer; AItem: TAudioMixerOutputPin);
var
  L: TList;
begin
//  inherited Items[AIndex] := AItem;

  L := LockList;
  try
    L.Items[AIndex] := AItem;
  finally
    UnlockList;
  end;
end;

function TAudioMixerOutputPinList.GetCount: Integer;
var
  L: TList;
begin
  L := LockList;
  try
    Result := L.Count;
  finally
    UnlockList;
  end;
end;

function TAudioMixerOutputPinList.IndexOf(AItem: TAudioMixerOutputPin): Integer;
var
  L: TList;
begin
//  Result := inherited IndexOf(AItem);

  L := LockList;
  try
    Result := L.IndexOf(AItem);
  finally
    UnlockList;
  end;
end;

function TAudioMixerOutputPinList.Add(AItem: TAudioMixerOutputPin): Integer;
var
  L: TList;
begin
//  Result := inherited Add(AItem);

  L := LockList;
  try
    Result := L.Add(AItem);
  finally
    UnlockList;
  end;
end;

procedure TAudioMixerOutputPinList.Clear;
var
  L: TList;
  A: TAudioMixerOutputPin;
  I: Integer;
begin
  L := LockList;
  try
    for I := 0 to L.Count - 1 do
    begin
      A := L.Items[I];
      if (A <> nil) then A.Free;
    end;
    L.Clear;
  finally
    UnlockList;
  end;
{var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Items[I].Free;
  inherited; }
end;

procedure TAudioMixerOutputPinList.Delete(Index: Integer);
var
  L: TList;
  A: TAudioMixerOutputPin;
begin
//  Items[Index].Free;
//  inherited Delete(Index);

  L := LockList;
  try
    A := L.Items[Index];
    if (A <> nil) then A.Free;
    L.Delete(Index);
  finally
    UnlockList;
  end;
end;

procedure TAudioMixerOutputPinList.Insert(AIndex: Integer; AItem: TAudioMixerOutputPin);
var
  L: TList;
begin
//  inherited Insert(AIndex, AItem);

  L := LockList;
  try
    L.Insert(AIndex, AItem);
  finally
    UnlockList;
  end;
end;

function TAudioMixerOutputPinList.Remove(AItem: TAudioMixerOutputPin): Integer;
var
  L: TList;
begin
//  Result := inherited Remove(AItem);
//  if Result >= 0 then AItem.Free;

  L := LockList;
  try
    Result := L.Remove(AItem);
    if Result >= 0 then AItem.Free;
  finally
    UnlockList;
  end;
end;

//-----------------------------------------------------------------------------
//
//	TAudioMixerInputPin class
//
//-----------------------------------------------------------------------------
constructor TAudioMixerInputPin.Create(ObjectName: string;
  Filter: TAudioMixer; out hr: HRESULT; Name: WideString);
begin
  inherited Create(ObjectName, Filter, Filter.FLock, hr, Name);
  mux := Filter;
//  index := 0;

  lock_objects := TBCCritSec.Create;
  FRefCount  := 0;
  FBufferSamples := NSAMPLES;
  FBufferPos := 0;

//	ZeroMemory(@FAudioSampleBuffer, MAX_BUFFER_SIZE);
  FAudioSampleBuffer := CoTaskMemAlloc(MAX_BUFFER_SIZE);
//  GetMem(FAudioSampleBuffer, MAX_BUFFER_SIZE);
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);

  FAudioSamples := TAudioSampleList.Create;
  FillChar(FAudioSampleMatrix, 0, SizeOf(TAudioSampleMatrix));

  FFirstRecevied := False;

  ev_can_receive := TBCAMEvent.Create;
  ev_can_receive.SetEv;
end;

destructor TAudioMixerInputPin.Destroy;
begin
  if (FAudioSampleBuffer <> nil) then
    CoTaskMemFree(FAudioSampleBuffer);
//    FreeMem(FAudioSampleBuffer);

  FAudioSamples.Clear;
  FAudioSamples.Free;
  lock_objects.Free;
  ev_can_receive.Free;
  inherited Destroy;
end;

function TAudioMixerInputPin.GetIndex: Integer;
begin
  Result := mux.InPins.IndexOf(Self);
end;

function TAudioMixerInputPin.NonDelegatingAddRef: Integer;
begin
//  Result := inherited NonDelegatingAddRef;
//  FLock.Lock;
  try
  ASSERT(InterlockedIncrement(FRefCount) > 0);
  Result := FRefCount;
//  Result := FFilter._AddRef;
  finally
//    FLock.UnLock;
  end;
end;

function TAudioMixerInputPin.NonDelegatingRelease: Integer;
var
  DefaultCount: Integer;
  I: Integer;
begin
//  Result := inherited NonDelegatingRelease;

//  FLock.Lock;
  try
  InterlockedDecrement(FRefCount);
  ASSERT(FRefCount >= 0);

  if (FRefCount <= 1) then
  begin
    DefaultCount := 2; // default forces pin deletion
    if (FRefCount = 1) then
    begin
      // Walk the list of pins, looking for count of free pins
      DefaultCount := mux.InPins.Count - mux.GetConnectedInPinCount;
    end;

    // If there are two free pins, delete this one.
    // NOTE: normall
    if (DefaultCount >= 2) then
    begin
      FRefCount := 0;
      Result := FRefCount;
      mux.DeleteInPin(Self);
      exit;
    end;
  end;

  Result := FRefCount;
//  Result := FFilter._Release;
  finally
//    FLock.UnLock;
  end;
end;

{ Here we have to clear any stored samples we are holding. The filter's
  BeginFlush is called only when necessary by the PossPassThru.SetPositions }
function TAudioMixerInputPin.BeginFlush: HRESULT;
var
  I: Integer;
  OutPin: TAudioMixerOutputPin;
begin
  FLock.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(mux.OutPins.Count > 0);
    if ((not IsConnected) or (mux.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    // First, make sure any VideoInPin.Receive that starts from now on will
    // terminate immediately
    Result := inherited BeginFlush;
    if Failed(Result) then exit;

    // Force downstream filters to release samples. If our Receive method
    // is blocked in GetBuffer or Deliver, this will unblock it.
    for I := 0 to mux.OutPins.Count - 1 do
    begin
      OutPin := mux.OutPins[I];
      Result := OutPin.DeliverBeginFlush;
      if Failed(Result) then break;
    end;

    mux.FcsData.Lock;
    try
      ClearAudioSamples;
      Reset;
      stream.Flush;
    finally
      mux.FcsData.UnLock;
    end;
  finally
    FLock.UnLock;
  end;

  exit;

{  mux.FcsData.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(mux.OutPins.Count > 0);
    if ((not IsConnected) or (mux.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    // First, make sure any VideoInPin.Receive that starts from now on will
    // terminate immediately
    Result := inherited BeginFlush;

    // Flush our cached samples
    ClearAudioSamples;
    Reset;
  finally
    mux.FcsData.Unlock;
  end;
	Result :=  NOERROR;  }

	Result := inherited BeginFlush;
	if Failed(Result) then exit;

	// nothing more so far....
	Result :=  NOERROR;
end;

function TAudioMixerInputPin.EndFlush: HRESULT;
var
  I: Integer;
  OutPin: TAudioMixerOutputPin;
begin
  FLock.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(mux.OutPins.Count > 0);
    if ((not IsConnected) or (mux.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    for I := 0 to mux.OutPins.Count - 1 do
    begin
      OutPin := mux.OutPins[I];
      Result := OutPin.DeliverEndFlush;
      if Failed(Result) then break;

      OutPin.Reset;
    end;

    Result := inherited EndFlush;
	  if Failed(Result) then exit;
  finally
    FLock.UnLock;
  end;

  exit;

{  mux.FcsData.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(mux.OutPins.Count > 0);
    if ((not IsConnected) or (mux.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    Result := inherited EndFlush;
  finally
    mux.FcsData.UnLock;
  end;
	Result :=  NOERROR; }

	Result := inherited EndFlush;
 	if Failed(Result) then exit;

	// nothing more so far....
	Result :=  NOERROR;
end;

function TAudioMixerInputPin.NewSegment(Start, Stop: TReferenceTime; Rate: double): HRESULT;
var
  I: Integer;
  OutPin: TAudioMixerOutputPin;
begin
  FLock.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(mux.OutPins.Count > 0);
    if ((not IsConnected) or (mux.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    for I := 0 to mux.OutPins.Count - 1 do
    begin
      OutPin := mux.OutPins[I];
      Result := OutPin.DeliverNewSegment(Start, Stop, Rate);
      if Failed(Result) then break;

      OutPin.Reset;
    end;

    Result := inherited NewSegment(Start, Stop, Rate);
	  if Failed(Result) then exit;
  finally
    FLock.UnLock;
  end;

end;

function TAudioMixerInputPin.EndOfStream: HRESULT;
begin
  Result := mux.EndOfStream(Self);
end;

function TAudioMixerInputPin.Receive(pSample: IMediaSample): HRESULT;
var
  ConnectedPin: IPin;
  ConnectedMT: TAMMediaType;
  PWfxIn, PWfxInput, PWfxFirst: PWaveFormatEx;
begin
  if FFirstRecevied then
  begin
    ConnectedTo(ConnectedPin);
    if (ConnectedPin <> nil) then
    begin
      ConnectedPin.ConnectionMediaType(ConnectedMT);
      if (ConnectedMT.cbFormat <> AMMediaType^.cbFormat) then
      begin
        AMMediaType^.cbFormat := ConnectedMT.cbFormat;
        if (index = 0) and
           (mux.FFirstInputMediaType <> nil) then
          mux.FFirstInputMediaType^.cbFormat := AMMediaType^.cbFormat;
      end;

      PWfxIn := ConnectedMT.pbFormat;
      if (PWfxIn <> nil) then
      begin
        if (PWfxIn^.wFormatTag = WAVE_FORMAT_PCM) or
           (PWfxIn^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
        begin
          // if start streaming then changed wave format buf fix (eg, nSamplesPerSec) - except wFormatTag, cbSize
          if (AMMediaType^.pbFormat <> nil) then
          begin
            PWfxInput := AMMediaType^.pbFormat;

            if (PWfxIn^.nChannels <> PWfxInput^.nChannels) then
              PWfxInput^.nChannels := PWfxIn^.nChannels;

            if (PWfxIn^.nSamplesPerSec <> PWfxInput^.nSamplesPerSec) then
            begin
              PWfxInput^.nSamplesPerSec := PWfxIn^.nSamplesPerSec;
              FBufferSamples := Trunc(NSAMPLES * (PWfxInput^.nSamplesPerSec / MAX_SAMPLE_RATE));
            end;

            if (PWfxIn^.nAvgBytesPerSec <> PWfxInput^.nAvgBytesPerSec) then
              PWfxInput^.nAvgBytesPerSec := PWfxIn^.nAvgBytesPerSec;

            if (PWfxIn^.nBlockAlign <> PWfxInput^.nBlockAlign) then
              PWfxInput^.nBlockAlign := PWfxIn^.nBlockAlign;

            if (PWfxIn^.wBitsPerSample <> PWfxInput^.wBitsPerSample) then
              PWfxInput^.wBitsPerSample := PWfxIn^.wBitsPerSample;

            if (Index = 0) and
               (mux.FFirstInputMediaType <> nil) and (mux.FFirstInputMediaType^.pbFormat <> nil) then
            begin
              PWfxFirst := mux.FFirstInputMediaType^.pbFormat;
              PWfxFirst^.nChannels := PWfxInput^.nChannels;
              PWfxFirst^.nSamplesPerSec := PWfxInput^.nSamplesPerSec;
              PWfxFirst^.nAvgBytesPerSec := PWfxInput^.nAvgBytesPerSec;
              PWfxFirst^.nBlockAlign := PWfxInput^.nBlockAlign;
              PWfxFirst^.wBitsPerSample := PWfxInput^.wBitsPerSample;
            end;
          end;
        end;
      end;
    end;

    FFirstRecevied := False;
  end;

	Result := mux.ReceivePacket(Self, pSample);
	if Failed(Result) then exit;

	// nothing more so far....
	Result :=  NOERROR;
end;

function TAudioMixerInputPin.CheckMediaType(mtIn: PAMMediaType): HRESULT;
begin
	Result := mux.CheckInputType(Self, mtIn);
end;

function TAudioMixerInputPin.SetMediaType(mt: PAMMediaType): HRESULT;
begin
	Result := inherited SetMediaType(mt);
	if Failed(Result) then exit;
	Result := mux.SetInputType(Self, mt);
end;

function TAudioMixerInputPin.CompleteConnect(ReceivePin: IPin): HRESULT;
begin
	Result := inherited CompleteConnect(ReceivePin);
	if Failed(Result) then exit;

	// if all input InPins are connected, the mux will add a new pin
	Result := mux.CompleteInputConnect(Self, ReceivePin);
end;

function TAudioMixerInputPin.BreakConnect: HRESULT;
begin
	Result := inherited BreakConnect;
	if Failed(Result) then exit;

	// let the mux know
	Result := mux.BreakInputConnect(Self);
end;

function TAudioMixerInputPin.GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT;
begin
	// forward to mux class
	Result := mux.GetInputMediaType(Position, MediaType);
end;

procedure TAudioMixerInputPin.Reset;
begin
  FBufferPos := 0;
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);
end;

procedure TAudioMixerInputPin.ClearAudioSamples;
begin
//  mux.FcsData.Lock;
  try
    FAudioSamples.Clear;
  finally
//    mux.FcsData.UnLock;
  end;
end;

procedure TAudioMixerInputPin.ClearAudioSamplesBeforeRefTime(ARefTime: TReferenceTime);
var
  I: Integer;
  A: TAudioSample;
begin
  for I := FAudioSamples.Count - 1 downto 0 do
  begin
    A := FAudioSamples[I];
    if (A.Start < ARefTime) then
      FAudioSamples.Delete(I);
  end;
end;

//-----------------------------------------------------------------------------
//
//	TAudioMixerInputPinList class
//
//-----------------------------------------------------------------------------
constructor TAudioMixerInputPinList.Create;
begin
  inherited Create;
end;

destructor TAudioMixerInputPinList.Destroy;
begin
  Clear;
  inherited Destroy;
end;

function TAudioMixerInputPinList.GetItem(AIndex: Integer): TAudioMixerInputPin;
var
  L: TList;
begin
//  Result := inherited Items[AIndex];

  L := LockList;
  try
    Result := L.Items[AIndex];
  finally
    UnlockList;
  end;
end;

procedure TAudioMixerInputPinList.SetItem(AIndex: Integer; AItem: TAudioMixerInputPin);
var
  L: TList;
begin
//  inherited Items[AIndex] := AItem;

  L := LockList;
  try
    L.Items[AIndex] := AItem;
  finally
    UnlockList;
  end;
end;

function TAudioMixerInputPinList.GetCount: Integer;
var
  L: TList;
begin
  L := LockList;
  try
    Result := L.Count;
  finally
    UnlockList;
  end;
end;

function TAudioMixerInputPinList.IndexOf(AItem: TAudioMixerInputPin): Integer;
var
  L: TList;
begin
//  Result := inherited IndexOf(AItem);

  L := LockList;
  try
    Result := L.IndexOf(AItem);
  finally
    UnlockList;
  end;
end;

function TAudioMixerInputPinList.Add(AItem: TAudioMixerInputPin): Integer;
var
  L: TList;
begin
//  Result := inherited Add(AItem);

  L := LockList;
  try
    Result := L.Add(AItem);
  finally
    UnlockList;
  end;
end;

procedure TAudioMixerInputPinList.Clear;
var
  L: TList;
  A: TAudioMixerInputPin;
  I: Integer;
begin
  L := LockList;
  try
    for I := 0 to L.Count - 1 do
    begin
      A := L.Items[I];
      if (A <> nil) then A.Free;
    end;
    L.Clear;
  finally
    UnlockList;
  end;
{var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Items[I].Free;
  inherited; }
end;

procedure TAudioMixerInputPinList.Delete(Index: Integer);
var
  L: TList;
  A: TAudioMixerInputPin;
begin
//  Items[Index].Free;
//  inherited Delete(Index);

  L := LockList;
  try
    A := L.Items[Index];
    if (A <> nil) then A.Free;
    L.Delete(Index);
  finally
    UnlockList;
  end;
end;

procedure TAudioMixerInputPinList.Insert(AIndex: Integer; AItem: TAudioMixerInputPin);
var
  L: TList;
begin
//  inherited Insert(AIndex, AItem);

  L := LockList;
  try
    L.Insert(AIndex, AItem);
  finally
    UnlockList;
  end;
end;

function TAudioMixerInputPinList.Remove(AItem: TAudioMixerInputPin): Integer;
var
  L: TList;
begin
//  Result := inherited Remove(AItem);
//  if Result >= 0 then AItem.Free;

  L := LockList;
  try
    Result := L.Remove(AItem);
    if Result >= 0 then AItem.Free;
  finally
    UnlockList;
  end;
end;

//-----------------------------------------------------------------------------
//
//	TMixerThread class
//
//-----------------------------------------------------------------------------
function TMixerThread.ThreadProc: DWORD;
begin
  Result := FFilter.ThreadProc;
end;

//-----------------------------------------------------------------------------
//
//	TAudioMixer class
//
//-----------------------------------------------------------------------------
constructor TAudioMixer.Create(ObjectName: string; unk: IUnKnown; const clsid: TGUID);
begin
  FWaiting := 0;

  FThread := TMixerThread.Create;
  FThread.FFilter := Self;

//  FLock := TBCCritSec.Create;
  FLock := TBCCritSec.Create;
  FcsReceive := TBCCritSec.Create;
  FcsPacket := TBCCritSec.Create;
  FcsData := TBCCritSec.Create;

  inherited Create(ObjectName, Unk, FLock, clsid);

  position := nil;
  FPosPassThru := nil;

	abort := False;
	streaming := False;
//	output := nil;
	eos := False;

	bytes_written := 0;

  FFirstInputMediaType := nil;
  FInPinNextNo  := 0;
  FOutPinNextNo := 0;


  interleaver := TInterleaver.Create;

  InPins := TAudioMixerInputPinList.Create;
  AddInPin;

  OutPins := TAudioMixerOutputPinList.Create;
  AddOutPin;

	// note !!!! There is no pin being created in the base class !!!!!
	// you have to do it in the derived class
end;

constructor TAudioMixer.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
begin
  Create(Factory.Name, Controller, Factory.ClassID);
end;

destructor TAudioMixer.Destroy;
begin
  if (FPosPassThru <> nil) then
  begin
    Position := nil;
    FPosPassThru := nil;
  end;

  FThread.Free;

	// delete all InPins we might have
//	if Assigned(output) then
//		FreeAndNil(output);

  interleaver.Free;

	RemoveInPins;
  InPins.Free;

	RemoveOutPins;
  OutPins.Free;

  if (FFirstInputMediaType <> nil) then
  begin
    FreeMediaType(FFirstInputMediaType);
    FFirstInputMediaType := nil;
  end;

  // already tbcbasefilter free
//  FLock.Free;
//  FLock.Free;
  FcsReceive.Free;
  FcsPacket.Free;
  FcsData.Free;

  inherited Destroy;
end;

function TAudioMixer.SetMatrix(PinNum: Integer; Matrix: TAudioSampleMatrix): HRESULT;
var
  InPin: TAudioMixerInputPin;
begin
  if (PinNum < 0) or (PinNum >= InPins.Count) then
  begin
    Result := E_FAIL;
    exit;
  end;

  InPin := InPins[PinNum];
  if (InPin = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  InPin.FAudioSampleMatrix := Matrix;
  Result := NOERROR;
end;

function TAudioMixer.GetMatrix(PinNum: Integer; out Matrix: TAudioSampleMatrix): HRESULT;
var
  InPin: TAudioMixerInputPin;
begin
  ZeroMemory(@Matrix, SizeOf(TAudioSampleMatrix));

  if (PinNum < 0) or (PinNum >= InPins.Count) then
  begin
    Result := E_FAIL;
    exit;
  end;

  InPin := InPins[PinNum];
  if (InPin = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  Matrix := InPin.FAudioSampleMatrix;
  Result := NOERROR;
end;

function TAudioMixer.SetOutputChannels(PinNum, Channels: Integer): HRESULT;
begin
//  FOutput.FChannels := Channels;
//  ShowMessage(IntToStr(Channels));
  Result := NOERROR;
end;

function TAudioMixer.GetPinCount: Integer;
begin
  FLock.Lock;
  try
	  Result := InPins.Count + OutPins.Count;
//    if Assigned(output) then Inc(Result);
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.GetPin(n: Integer): TBCBasePin;
begin
  FLock.Lock;
  try
    if n < 0 then
    begin
      Result := nil;
      exit;
    end;

    // output OutPins
//    if Assigned(output) then
	  if (n < OutPins.Count) then
    begin
      Result := OutPins[n];
      exit;
    end;
    Dec(n, OutPins.Count);

    // input InPins
    if (n < 0) or (n >= InPins.Count) then
    begin
      Result := nil;
      exit;
    end;
    Result := InPins[n];
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.CreateInPin(var pin: TAudioMixerInputPin; name: string): Integer;
var
  HR: HRESULT;
begin
	// the derived class migh need to override this method
	// to provide custom InPins

//	if (!pin) return -1;

  if (InPins.Count = MAX_INPIN_COUNT) then
  begin
    Result := -1;
    exit;
  end;

	HR := NOERROR;
	pin := TAudioMixerInputPin.Create('Mixer InPin', Self, HR, name);

	if (pin = nil) then
  begin
    Result := -1;
    exit;
  end
  else Result := 0;

  pin._AddRef;
  IncrementPinVersion;
end;

function TAudioMixer.AddInPin: Integer;
var
  Pin: TAudioMixerInputPin;
  Name: String;
begin
	// prepare a name for the pin
  Name := Format('In %d', [FInPinNextNo + 1]);

	Result := CreateInPin(Pin, Name);
	if (Result < 0) then exit;

	// and append it into the list
//	Pin.index := InPins.Count;
	InPins.Add(Pin);
	Inc(FInPinNextNo);

	Result := 0;
end;

function TAudioMixer.DeleteInPin(pin: TAudioMixerInputPin): Integer;
begin
  if (pin = nil) then exit;

	InPins.Remove(Pin);
	IncrementPinVersion;
//  Pin.Free;
end;

function TAudioMixer.RemoveInPins: Integer;
var
  I: Integer;
begin
	// delete all input InPins
	for I := InPins.Count - 1 downto 0 do
    DeleteInPin(InPins[I]);

	InPins.clear();

	Result := 0;
end;

function TAudioMixer.CreateOutPin(var pin: TAudioMixerOutputPin; name: string): Integer;
var
  HR: HRESULT;
begin
	// the derived class migh need to override this method
	// to provide custom OutPins

//	if (!pin) return -1;

  if (OutPins.Count = MAX_OUTPIN_COUNT) then
  begin
    Result := -1;
    exit;
  end;

	HR := NOERROR;
	pin := TAudioMixerOutputPin.Create('Mixer OutPin', Self, HR, name);

	if (pin = nil) then
  begin
    Result := -1;
    exit;
  end
  else Result := 0;

  pin._AddRef;
	IncrementPinVersion;
end;

function TAudioMixer.AddOutPin: Integer;
var
  Pin: TAudioMixerOutputPin;
  Name: String;
begin
	// prepare a name for the pin
  Name := Format('Out %d', [FOutPinNextNo + 1]);

	Result := CreateOutPin(Pin, Name);
	if (Result < 0) then exit;

	// and append it into the list
//	Pin.index := OutPins.Count;
	OutPins.Add(Pin);
	Inc(FOutPinNextNo);

	Result := 0;
end;

function TAudioMixer.DeleteOutPin(pin: TAudioMixerOutputPin): Integer;
begin
  if (pin = nil) then exit;

	OutPins.Remove(Pin);
	IncrementPinVersion;
//  Pin.Free;
end;

function TAudioMixer.RemoveOutPins: Integer;
var
  I: Integer;
begin
	// delete all input InPins
	for I := OutPins.Count - 1 downto 0 do
    DeleteOutPin(OutPins[I]);

	OutPins.clear();

	Result := 0;
end;

function TAudioMixer.CompleteInputConnect(pin: TAudioMixerInputPin; ReceivePin: IPin): HRESULT;
begin
	// if all InPins are connected, we should add a new one
  FLock.Lock;
  try
    if (AllConnectedInPin) then
      AddInPin;
	  Result := NOERROR;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.BreakInputConnect(pin: TAudioMixerInputPin): HRESULT;
begin
	// to be overriden
  FLock.Lock;
  try
	  if (GetConnectedInPinCount <= 1) then
      if (FFirstInputMediaType <> nil) then
      begin
        FreeMediaType(FFirstInputMediaType);
        FFirstInputMediaType := nil;
      end;
  finally
    FLock.UnLock;
  end;
	Result := NOERROR;
end;

function TAudioMixer.GetInputMediaType(pos: Integer; pmt: PAMMediaType): HRESULT;
begin
	if (pos < 0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

	if (pos > 0) then
  begin
    Result := VFW_S_NO_MORE_ITEMS;
    exit;
  end;

  if (pmt = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  // Input default audio mediaType 설정
  with pmt^ do
  begin
    majortype  := MEDIATYPE_Audio;
    subtype    := MEDIASUBTYPE_PCM;
    bFixedSizeSamples := True;
    bTemporalCompression := False;
    lSampleSize := 0;
    formattype  := GUID_NULL;
    cbFormat := 0;
    pbFormat := nil;
  end;
  Result := S_OK;
end;

function TAudioMixer.CompleteOutputConnect(ReceivePin: IPin): HRESULT;
begin
  FLock.Lock;
  try
    // we require the output pin to expose IStream interface
    Result := ReceivePin.QueryInterface(IStream, outstream);
    if Failed(Result) then Result := E_FAIL
    else Result := NOERROR;

	  // if all InPins are connected, we should add a new one
    if (AllConnectedOutPin) then
      AddOutPin;
  finally
    FLock.UnLock;
	  Result := NOERROR;
  end;
end;

function TAudioMixer.BreakOutputConnect: HRESULT;
begin
	// get rid of the writer obejct
	outstream := nil;
	Result := NOERROR;
end;

function TAudioMixer.GetOutputMediaType(pos: Integer; pmt: PAMMediaType): HRESULT;
var
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
begin
	if (pos < 0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

	if (pos > 0) then
  begin
    Result := VFW_S_NO_MORE_ITEMS;
    exit;
  end;

  if (pmt = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  if (FFirstInputMediaType = nil) then
  begin
    // Output default audio mediaType 설정
    with pmt^ do
    begin
      majortype  := MEDIATYPE_Audio;
      subtype    := MEDIASUBTYPE_PCM;
      bFixedSizeSamples := True;
      bTemporalCompression := False;
      lSampleSize := 0;
      formattype  := GUID_NULL;
      cbFormat := 0;
      pbFormat := nil;
    end;
    Result := S_OK;
    exit;
  end;

  // 임시적 조치, only 2채널
  // 추후 Out 속정 지정하여 아래 코드로 반영할 수 있게 변경해야 함
  CopyMediaType(pmt, FFirstInputMediaType);
  PWfx := pmt^.pbFormat;
  if PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE then
  begin
    PWfxExt := pmt^.pbFormat;
    with PWfxExt^ do
    begin
      Format.wFormatTag := WAVE_FORMAT_EXTENSIBLE;
      Format.nChannels := 8;//FOutput.FChannels;
      Format.nSamplesPerSec := PWfx^.nSamplesPerSec;
      Format.wBitsPerSample := 24;
      Format.nBlockAlign := (Format.wBitsPerSample div 8) * Format.nChannels;  // Same as the usual
      Format.nAvgBytesPerSec := Format.nSamplesPerSec * Format.nBlockAlign;
      Format.cbSize := 22;  // After this to GUID
      Samples.wValidBitsPerSample := 24;  // All bits have data
      dwChannelMask := SPEAKER_FRONT_LEFT or
                       SPEAKER_FRONT_RIGHT or
                       SPEAKER_BACK_LEFT or
                       SPEAKER_BACK_RIGHT or
                       SPEAKER_SIDE_LEFT or
                       SPEAKER_SIDE_RIGHT or
                       SPEAKER_FRONT_CENTER or
                       SPEAKER_TOP_CENTER;
                                  // Quadraphonic = 0x00000033
      SubFormat := KSDATAFORMAT_SUBTYPE_PCM;  // Specify PCM
    end;
  end
  else
  begin
    with PWfx^ do
    begin
      nChannels := 2;
//      nSamplesPerSec := 48000;
      nBlockAlign := (wBitsPerSample div 8) * nChannels;
      nAvgBytesPerSec := nSamplesPerSec * nBlockAlign;
      cbSize := 0;
    end;
  end;
  Result := NOERROR;

  exit;
{  PWfx := FFirstInputMediaType^.pbFormat;
  PWfxt := CoTaskMemAlloc(SizeOf(TWaveFormatExtensible));

  with PWfxt^ do
  begin
    Format.wFormatTag := WAVE_FORMAT_EXTENSIBLE;
    Format.nChannels := 1;//FOutput.FChannels;
    Format.nSamplesPerSec := PWfx^.nSamplesPerSec;
    Format.wBitsPerSample := 16;
    Format.nBlockAlign := (Format.wBitsPerSample div 8) * Format.nChannels;  // Same as the usual
    Format.nAvgBytesPerSec := Format.nSamplesPerSec * Format.nBlockAlign;
    Format.cbSize := 22;  // After this to GUID
    Samples.wValidBitsPerSample := 16;  // All bits have data
    dwChannelMask := SPEAKER_FRONT_LEFT or
                     SPEAKER_FRONT_RIGHT or
                     SPEAKER_BACK_LEFT or
                     SPEAKER_BACK_RIGHT;
                                // Quadraphonic = 0x00000033
    SubFormat := KSDATAFORMAT_SUBTYPE_PCM;  // Specify PCM
  end;

  // Audio MediaType 설정
//  ZeroMemory(@pmt, SizeOf(TAMMediaType));
  with MediaType^ do
  begin
    majortype  := MEDIATYPE_Audio;
    subtype    := MEDIASUBTYPE_PCM;
    bFixedSizeSamples := True;
    bTemporalCompression := False;
    lSampleSize := PWfxt^.Format.nBlockAlign;
    formattype  := FORMAT_WaveFormatEx;
    cbFormat := SizeOf(TWaveFormatExtensible);
    pbFormat := PWfxt;
  end;
  Result := NOERROR; }


{	if (pos < 0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

	if (pos > 0) then
  begin
    Result := VFW_S_NO_MORE_ITEMS;
    exit;
  end;

	// This is a very basic implementation.
	// If you need more specific options, you should consider
	// overrriding this method

	pmt^.majortype := MEDIATYPE_Stream;
	pmt^.subtype := MEDIASUBTYPE_None;
	pmt^.formattype := MEDIASUBTYPE_None;
	pmt^.lSampleSize := 512 * 1024;

	Result := NOERROR; }
end;

function TAudioMixer.CheckInputType(pin: TAudioMixerInputPin; pmt: PAMMediaType): HRESULT;
var
  PWfx: PWaveFormatEx;
begin
	Result := E_FAIL;

  if FFirstInputMediaType = nil then  // The first success input connection
  begin
    if IsEqualGUID(pmt^.majortype, MEDIATYPE_Audio) and
       (IsEqualGUID(pmt^.subtype, MEDIASUBTYPE_WAVE) or
        IsEqualGUID(pmt^.subtype, MEDIASUBTYPE_PCM)) and
       IsEqualGUID(pmt^.formattype, FORMAT_WaveFormatEx) then
    begin
      FFirstInputMediaType := CreateMediaType(pmt);
      Result := NOERROR;
    end;
  end
  else
  begin
    // CompareMem이 IDE 상태에서는 정상동작하나 프로그램 직접 실행하면 비교가 제대로 안됨
    if IsEqualGUID(pmt^.majortype, FFirstInputMediaType^.majortype)  and
       IsEqualGUID(pmt^.subtype, FFirstInputMediaType^.subtype) and
       IsEqualGUID(pmt^.formattype, FFirstInputMediaType^.formattype) {and
       (pmt^.cbFormat = FFirstInputMediaType^.cbFormat) and
       ((pmt^.cbFormat = 0) or
        CompareMem(pmt.pbFormat, FFirstInputMediaType.pbFormat, pmt.cbFormat))} then
      Result := NOERROR;
  end;

  if (Succeeded(Result)) and (pmt^.pbFormat <> nil) then
  begin
    PWfx := pmt^.pbFormat;
    Pin.FBufferSamples := Trunc(NSAMPLES * (PWfx^.nSamplesPerSec / MAX_SAMPLE_RATE));
  end;

{	// by default we support everything
	Result := NOERROR; }
end;

function TAudioMixer.SetInputType(pin: TAudioMixerInputPin; pmt: PAMMediaType): HRESULT;
begin
  Result := CheckInputType(pin, pmt);

	// no big deal...
	Result := NOERROR;
end;

function TAudioMixer.CheckOutputType(pin: TAudioMixerOutputPin; pmt: PAMMediaType): HRESULT;
var
  PWfx: PWaveFormatEx;
begin
  if (pmt <> nil) and (pmt^.pbFormat <> nil) then
  begin
    PWfx := pmt^.pbFormat;
    Pin.FBufferSamples := Trunc(NSAMPLES * (PWfx^.nSamplesPerSec / MAX_SAMPLE_RATE));
  end;

	Result := NOERROR;
end;

function TAudioMixer.SetOutputType(pin: TAudioMixerOutputPin; pmt: PAMMediaType): HRESULT;
begin
  Result := CheckOutputType(pin, pmt);

	Result := NOERROR;
end;

function TAudioMixer.DecideBufferSize(AOutPin: TAudioMixerOutputPin; Alloc: IMemAllocator; Prop: PAllocatorProperties): HRESULT;
var
  PWfx: PWaveFormatEx;
  Actual: TAllocatorProperties;
begin
  if (AllDisconnectedInPin) then
  begin
    Result := E_UNEXPECTED;
    exit;
  end;

  ASSERT(Alloc <> nil);
  ASSERT(prop <> nil);

//  AOutPin.FSamplesRatio := PWfxIn^.nSamplesPerSec / 24000;
//  FBufferSamples := Trunc(NSAMPLES * FBufferRatio);

  PWfx := AOutPin.AMMediaType^.pbFormat;
  Prop^.cBuffers := 3;
  Prop^.cbBuffer := MAX_BUFFER_SIZE;//PWfx^.nAvgBytesPerSec div 30;//512 * 6 * 4;//MAX_BUFFER_SIZE; // stereo to 6 channels; subject to change for multichannel!
//  WriteLog(Format('PWfx^.nAvgBytesPerSec %d', [PWfx^.nAvgBytesPerSec]));

  ASSERT(Prop^.cbBuffer > 0);

  Result := Alloc.SetProperties(Prop^, Actual);
  if Failed(Result) then exit;

//  ASSERT(Actual.cBuffers = 3);

  if (Prop^.cBuffers > Prop.cBuffers) or
     (Prop^.cbBuffer > Prop.cbBuffer) then
  begin
    Result := E_FAIL;
    exit;
  end;

  Result := NOERROR;

{var
	Act: ALLOCATOR_PROPERTIES;
begin
	// by default we do something like this...
	Prop^.cbAlign	  := 1;
	Prop^.cBuffers	:= 1;
	Prop^.cbBuffer	:= OutPins[0].CurrentMediaType.MediaType.lSampleSize;
	Prop^.cbPrefix	:= 0;

	Result := Alloc.SetProperties(Prop^, Act);
	if Failed(Result) then exit;

	// make sure the allocator is OK with it.
	if ((Prop^.cBuffers > act.cBuffers) or
		  (Prop^.cbBuffer > act.cbBuffer) or
		  (Prop^.cbAlign > act.cbAlign)) then
		Result := E_FAIL
  else Result := NOERROR; }
end;

function TAudioMixer.AllConnectedInPin: Boolean;
var
  I: Integer;
begin
  Result := True;

  FLock.Lock;
  try
	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (InPins.Count = 0) then exit;

	for I := 0 to InPins.Count - 1 do
  begin
		if not (InPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.AllDisconnectedInPin: Boolean;
var
  I: Integer;
begin
  Result := True;

  FLock.Lock;
  try
	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (InPins.Count = 0) then exit;

	for I := 0 to InPins.Count - 1 do
  begin
		if (InPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.GetConnectedInPinCount: Integer;
var
  I: Integer;
begin
  Result := 0;

  FLock.Lock;
  try
  // if we don't have any InPins, we behave like all of them are connected
  // = we should create a new one
  if (InPins.Count = 0) then exit;

  for I := 0 to InPins.Count - 1 do
  begin
    if (InPins[I].IsConnected) then Inc(Result);
  end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.AllConnectedOutPin: Boolean;
var
  I: Integer;
begin
  Result := True;

  FLock.Lock;
  try
	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (OutPins.Count = 0) then exit;

	for I := 0 to OutPins.Count - 1 do
  begin
		if not (OutPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.AllDisconnectedOutPin: Boolean;
var
  I: Integer;
begin
  Result := True;

  FLock.Lock;
  try
	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (OutPins.Count = 0) then exit;

	for I := 0 to OutPins.Count - 1 do
  begin
		if (OutPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.GetConnectedOutPinCount: Integer;
var
  I: Integer;
begin
  Result := 0;

  FLock.Lock;
  try
	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (OutPins.Count = 0) then exit;

	for I := 0 to OutPins.Count - 1 do
  begin
		if (OutPins[I].IsConnected) then Inc(Result);
	end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.OnStartStreaming: Integer;
begin
	// to be overriden
	Result := 0;
end;

function TAudioMixer.OnStopStreaming: Integer;
begin
	// to be overriden
	Result := 0;
end;

function TAudioMixer.OnMuxPacket(packet: TInterPacket; inpin: TAudioMixerInputPin): Integer;
var
  I, ProcCount: Integer;
begin
//  ProcAudioSample(packet, inpin);
//  FLock.Lock;
  Result := 0;
  if ProcAudioSample(packet, inpin) > 0 then
  begin
    while (GetConnectedInPinCount = GetHasAudioSampleInPinCount) and not (FThread.CheckRequest(nil)) do
    begin
      if Succeeded(Mixing) then
      begin
        OutPutSample;
        Inc(Result);
      end;
    end;
  end;
//  FLock.UnLock;
//    Outpins[0].ev_can_read.SetEv;

//  ProcCount := ProcAudioSample(packet, inpin);
{  if ProcCount > 0 then
    for I := 0 to ProcCount - 1 do
    begin
{      if Succeeded(Mixing) then }//OutPutSample;
//    end; }

//  Result := NOERROR;

{	// to be overriden
	Result := 0; }
end;

function TAudioMixer.Stop: HRESULT;
begin
  FLock.Lock;
  try
    // Make sure there really is a state change
    if (State = State_Stopped) then
    begin
      Result := NOERROR;
      exit;
    end;

    // let the interleaver know we're about to abort
    interleaver.SetAbort(True);
    abort := True;

    Result := inherited Stop;

    eos := False;
    Result := NOERROR;
  finally
    FLock.UnLock;
  end;

    // cancel the muxing thread
    if (FThread.ThreadExists) then
    begin
      FThread.CallWorker(Cardinal(CMD_EXIT));
      FThread.Close;
    end;

//    FcsReceive.Lock;
    try
      StopStreaming;
    finally
//      FcsReceive.UnLock;
    end;

//    StopStreaming;
end;

function TAudioMixer.Pause: HRESULT;
var
  OldState: TFilterState;
begin
  FLock.Lock;
  try
    OldState := State;

    // Make sure there really is a state change
    if (State = State_Paused) then
    begin
      Result := NOERROR;
      exit;
    end;

    // cancel the abort flags
    interleaver.SetAbort(False);
    abort := False;

    // Has our input pin been connected
    if (AllDisconnectedInPin) then
    begin
      Result := NOERROR;
      exit;
    end;

    // Pause the base filter class
    Result := inherited Pause;
    if Failed(Result) then exit;

    Result := NOERROR;
  finally
    FLock.UnLock;
  end;
    if (OldState = State_Stopped) then
    begin
//      StartStreaming;
//      FcsReceive.Lock;
      try
        StartStreaming;
      finally
//        FcsReceive.UnLock;
      end;
    end;

    if (OldState = State_Stopped) then
    begin
      // start the muxing thread
      if (not FThread.ThreadExists) then
      begin
        // start the thread
        if not FThread.Create_ then
        begin
          Result := E_FAIL;
          Exit;
        end;
//        FThread.Create_;
//        FThread.CallWorker(Cardinal(CMD_INIT));
        FThread.CallWorker(Cardinal(CMD_RUN));
      end;
    end
    else if (OldState = State_Running) then
    begin
      // stop the muxing thread
      if (FThread.ThreadExists) then
      begin
        FThread.CallWorker(Cardinal(CMD_STOP));
      end;
    end;

end;

function TAudioMixer.Run(tStart: TReferenceTime): HRESULT;
var
  OldState: TFilterState;
begin
  FLock.Lock;
  try
    OldState := State;

    if (State = State_Running) then
    begin
      Result := NOERROR;
      exit;
    end;

    // just run the filter
    Result := inherited Run(tStart);
    if Failed(Result) then exit;

    Result := NOERROR;
  finally
    FLock.UnLock;
  end;

    if (OldState = State_Paused) then
    begin
      // start the muxing thread
      if (FThread.ThreadExists) then
      begin
        FThread.CallWorker(Cardinal(CMD_RUN));
      end;
    end;
end;

procedure TAudioMixer.StartStreaming;
var
  I: Integer;
  Pin: TAudioMixerInputPin;
	Stream: TInterStream;
  mt: TBCMediaType;
begin
	// scan through the InPins
  for I := 0 to InPins.Count - 1 do
  begin
		Pin := InPins[i];

		// by default there is no stream associated with the pin
		Pin.stream := nil;

		if (Pin.IsConnected) then
    begin
			Stream := nil;
			mt := Pin.CurrentMediaType;

			// apped the new stream
			Stream := interleaver.AddStream;
			if (Stream <> nil) then
      begin
				Pin.stream := Stream;
				Pin.stream.active := True;
				Pin.stream.data := Pin;	// associate it with the pin

				// ask the derived class if this stream should be interleaved
				Pin.stream.is_interleaved := IsInterleaved(mt);
      end;

      Pin.FFirstRecevied := True;
    end;
	end;

	// reset the output byte counter
	bytes_written := 0;

	// and then let the derived class do something about it
	OnStartStreaming;
end;

procedure TAudioMixer.StopStreaming;
var
  I: Integer;
  Pin: TAudioMixerInputPin;
begin
	// let the derived class know
	OnStopStreaming;

	// and remove all streams from the interleaver
	interleaver.Clear;
  for I := 0 to InPins.Count - 1 do
  begin
		Pin := InPins[i];
    Pin.ClearAudioSamples;
    Pin.Reset;
		Pin.stream := nil;
	end;
end;

function TAudioMixer.IsInterleaved(mt: TBCMediaType): Boolean;
begin
	// by default we consider everything interleaved
	REsult := True;
end;

function TAudioMixer.ReceivePacket(pin: TAudioMixerInputPin; sample: IMediaSample): Integer;
var
	Packet: TInterPacket;
  WaitHandles: array[0..1] of THandle;
  WaitResult: DWORD;
begin
	// the pin must have a valid stream
	if (pin.stream = nil) then
  begin
    Result := -1;
    exit;
  end;

	// now try to make an interleaver-packet out of it
  WaitHandles[0] := pin.stream.ev_can_write.Handle;
  WaitHandles[1] := interleaver.ev_abort.Handle;

	// wait until the stream is writable, or we're being aborted
	while (True) do
  begin
		// if the pin is flushing - we're done
		if (pin.IsFlushing) then
    begin
      Result := -1;
      exit;
    end;
    WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, 20);
		if (abort) then
    begin
      Result := -1;
      exit;
    end;
		if (WaitResult = WAIT_TIMEOUT) then Continue;
		if (WaitResult = WAIT_OBJECT_0) then
      break;

		// it must have been an abort event
		Result := -1;
    exit;
  end;

	Result := interleaver.GetPacket(Packet, pin.stream.index);
{	if not Assigned(packet) then
  begin
    Result := -1;
    exit;
	end; }
	if (Result < 0) then exit;

//  FLock.Lock;
//pin.stream.lock.Lock;
try
	// load the packet and interleave it
	Packet.LoadFrom(sample);

	// not enough memory ?
	if (packet.data = nil) then
  begin
    Packet.Free;
    Result := -1;
    exit;
	end;
finally
//  FLock.UnLock;
//  pin.stream.lock.UnLock;
end;

	// bye bye
	Result := interleaver.Write(Packet);
	if (Result < 0) then
  begin
    Packet.Free;
    Result := -1;
    exit;
	end;

	Result := 0;
end;

function TAudioMixer.EndOfStream(pin: TAudioMixerInputPin): Integer;
var
	Packet: TInterPacket;
  WaitHandles: array[0..1] of THandle;
  WaitResult: DWORD;
begin
	// the stream must be valid
	if (pin.stream = nil) then
  begin
    Result := -1;
    exit;
  end;

  WaitHandles[0] := pin.stream.ev_can_write.Handle;
  WaitHandles[1] := interleaver.ev_abort.Handle;

	// wait until the stream is writable, or we're being aborted
	while (True) do
  begin
		// if the pin is flushing - we're done
		if (pin.IsFlushing) then
    begin
      Result := -1;
      exit;
    end;
    WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, 20);
		if (abort) then
    begin
      Result := -1;
      exit;
    end;
		if (WaitResult = WAIT_TIMEOUT) then Continue;
		if (WaitResult = WAIT_OBJECT_0) then break;

		// it must have been an abort event
		Result := -1;
    exit;
  end;

//FLock.Lock;
try
	Result := interleaver.GetPacket(Packet, pin.stream.index);
	if (Result < 0) then
  begin
    Result := -1;
    exit;
  end;

	// END OF STREAM
	Packet.is_eos := True;
	Result := interleaver.Write(Packet);
	if (Result < 0) then
  begin
    Packet.Free;
    Result := -1;
    exit;
	end;

finally
//  FLock.UnLock;
end;
//	Result := 0;
end;

function TAudioMixer.ThreadProc: DWORD;
var
  Cmd: TThreadCommand;
  Done: Boolean;
	Packet: TInterPacket;
  Ret: Integer;
  Stream: TInterStream;
  Inpin: TAudioMixerInputPin;
  Outpin: TAudioMixerOutputPin;
  I: Integer;
  Wait: Boolean;
begin
	while (True) do
  begin
		Cmd := TThreadCommand(FThread.GetRequest);
		case Cmd of
      CMD_EXIT:
      begin
        FThread.Reply(NOERROR);
        Result := 0;
        exit;
      end;
		  CMD_STOP:
      begin
        FThread.Reply(0);
      end;
		  CMD_RUN:
			begin
				FThread.Reply(0);

				//**************************************************************
				//**
				//**	Muxing thread
				//**
				//**************************************************************

				Done := False;
				while not (Done) and not (FThread.CheckRequest(nil)) do
        begin
          Wait := False;
					Packet := nil;

					{
						0  - success
						-1 - timeout
						-2 - abort
						-3 - EOS
					}

					Ret := interleaver.Read(Packet, 40);
					case Ret of
					  -2:
            begin
              Done := True; // we're being aborted
            end;
					  -3:
						begin
//							NotifyEvent(EC_COMPLETE, 0, 0);
//							Done := True;
              if AllDisconnectedOutPin then
              begin
								// yell as much as we can - we're done
//								NotifyEvent(EC_COMPLETE, 0, 0);
							end
              else
              begin
                for I := 0 to OutPins.Count - 1 do
							    if (OutPins[I] <> nil) and (OutPins[I].IsConnected) then
								    OutPins[I].DeliverEndOfStream;
              end;
  					  Done := True;

{							if Assigned(OutPins[0]) and (OutPins[0].IsConnected) then
              begin
								OutPins[0].DeliverEndOfStream;
              end
							else
              begin
								// yell as much as we can - we're done
								NotifyEvent(EC_COMPLETE, 0, 0);
							end;
							Done := True; }
            end;
					  0:
            begin
							// let's do something with the packet
							Stream := interleaver.streams[Packet.stream_no];
							Inpin := TAudioMixerInputPin(Stream.data);

							if (OnMuxPacket(Packet, Inpin) > 0) then
              begin
              end;
						end;
					end;

					// get rid of the packet
  				if (Packet <> nil) then
          begin
//            interleaver.lock_queue.Lock;
            try
              FreeAndNil(Packet);//.Free;
            finally
//              interleaver.lock_queue.UnLock;
            end;
          end;

				end;
      end;
		  else FThread.Reply(NOERROR);
		end;
	end;

	Result := 0;
end;

function TAudioMixer.WriteBinary(data: PByte; size: Integer): Integer;
var
  HR: HRESULT;
  Pos: TLargeInteger;
  LibNewPosition: Largeint;
begin
  Result := -1;
	// no output pin ?
	if AllDisconnectedOutPin then exit;
	if (outstream = nil) then exit;
	if (size <= 0) then exit;

	// int64 position
//	Pos.QuadPart := bytes_written;
	Pos := bytes_written;

	// seek there
	HR := outstream.Seek(Pos, STREAM_SEEK_SET, LibNewPosition);
	if Failed(HR) then exit;

  Inc(bytes_written, size);

	// and write the data
	HR := outstream.Write(data, size, nil);
	if Failed(HR) then exit;

	Result := 0;
end;

function TAudioMixer.GetHasAudioSampleInPinCount: Integer;
var
  I: Integer;
begin
  Result := 0;

  FLock.Lock;
  try
	if (InPins.Count = 0) then exit;

	for I := 0 to InPins.Count - 1 do
  begin
		if (InPins[I].FAudioSamples.Count > 0) then Inc(Result);
	end;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.FillAudioSample(AData: Pointer; ADataSize: Integer; inpin: TAudioMixerInputPin): Integer;
var
  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  Channels: Integer;
  BitsPerSample: Integer;
  ValidBitsPerSample: Integer;

  Samples: Integer;
  BytesPerSample: Integer;

  MaxAvailableSignedValue: Int64;
  UnsignedRange: Int64;

  C, J: Integer;
  Buffer: PInt64;
//  Buffer: TAudioSampleBuffer;

  FillSize: Integer;
  X: Int64;
begin
  Result := 0;

  FcsData.Lock;
  try
  PWfx := inpin.AMMediaType^.pbFormat;
  Channels := PWfx^.nChannels;
  BitsPerSample := PWfx^.wBitsPerSample;
  ValidBitsPerSample := BitsPerSample;
	if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
	begin
		PWfxExt := inpin.AMMediaType^.pbFormat;
    ValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
  end;

  Samples := ADataSize div PWfx^.nBlockAlign;
	BytesPerSample := ValidBitsPerSample div 8;

  UnsignedRange := Int64(1) shl ValidBitsperSample;
  MaxAvailableSignedValue := UnsignedRange div 2 - 1;

//  writelog(Format('InChannel %d', [InChannel]));
//  writelog(Format('FBufPos %d', [FBufPos]));
  FillSize := 0;
//  writelog(Format('Samples %d', [Samples]));

  while (FillSize < Samples) and (inpin.FBufferPos < inpin.FBufferSamples) do
  begin
    for C := 0 to Channels - 1 do
    begin
      X := 0;
      if (ValidBitsPerSample = 8) and (BitsPerSample = 8) then
      begin
        X := PByte(AData)^;
        Inc(PByte(AData));
      end
      else if (ValidBitsPerSample <= 64) and (BitsPerSample <= 64) then
      begin
				for J := 0 to BytesPerSample - 1do
        begin
          X := X + PByte(AData)^ shl (J * 8);
          Inc(PByte(AData));
        end;
				if (BitsPerSample > ValidBitsPerSample) then
				begin
        	// shift padded bits
					X := X shr (BitsPerSample - ValidBitsPerSample);
				end;
      end;

      if (X > MaxAvailableSignedValue) then
        X := X - UnsignedRange;

      Buffer := inpin.FAudioSampleBuffer;
      Inc(Buffer, C * inpin.FBufferSamples + inpin.FBufferPos);
      Buffer^ := X;
    end;
    Inc(FillSize);
    Inc(inpin.FBufferPos);
  end;
//  writelog(Format('S %d', [S]));
//  writelog(Format('FBufPos %d', [FBufPos]));

//  CopyMemory(inpin.FAudioSampleBuffer, @Buffer, MAX_BUFFER_SIZE);
  Result := FillSize * Channels * BytesPerSample;
//  writelog(Format('Result %d', [Result]));
  finally
  FcsData.UnLock;
  end;
end;

function TAudioMixer.ProcAudioSample(packet: TInterPacket; inpin: TAudioMixerInputPin): Integer;
var
  I, J: Integer;
  PWfx: PWaveFormatEx;
  FillSize: Integer;
  Start, Stop: REFERENCE_TIME;

  AudioSample: TAudioSample;

  Sample: PSample;

  Data: PByte;
  DataSize: Integer;

  A, B: PInt64;
begin
//  inpin.stream.lock.lock;
  FcsData.Lock;
  try
  try
  Result := 0;
  PWfx := inpin.AMMediaType^.pbFormat;
  Start := packet.rtStart_10mhz;
  if packet = nil then exit;
  if packet.data = nil then exit;

  Data := packet.Data;
  DataSize := packet.Size;
//  Data := CoTaskMemAlloc(DataSize);
//  CopyMemory(Data, packet.Data, DataSize);
  while DataSize > 0 do
  begin
    FillSize := FillAudioSample(Data, DataSize, inpin);
    Inc(Data, FillSize);
    Dec(DataSize, FillSize);

    if inpin.FBufferPos = inpin.FBufferSamples then
    begin
//  FcsData.Lock;
  try
      Stop := Start + Trunc(inpin.FBufferSamples * (10000000 / PWfx^.nSamplesPerSec));

        AudioSample := TAudioSample.Create;
        AudioSample.Start := Start;
        AudioSample.Stop  := Stop;
//        GetMem(AudioSample.Buffer, MAX_BUFFER_SIZE);
{  if Assigned(AudioSample.Buffer) then
    CoTaskMemFree(AudioSample.Buffer);
        FreeAndNil(AudioSample); }
//    OutPins[0].FStartTime := Start;
//    OutPins[0].FStopTime := Stop;


//        Move(inpin.FAudioSampleBuffer^, AudioSample.Buffer^, MAX_BUFFER_SIZE);
        CopyMemory(AudioSample.Buffer, inpin.FAudioSampleBuffer, MAX_BUFFER_SIZE);
        inpin.FAudioSamples.Add(AudioSample);
        inpin.FBufferPos := 0;
        Start := Stop;

        Inc(Result);
  finally
//    FcsData.UnLock;
  end;
    end;
  end;
  finally
//    inpin.stream.lock.UnLock;
  end;
  finally
  FcsData.UnLock;
  end;
//  CoTaskMemFree(Data);
end;

function TAudioMixer.Mixing: HRESULT;
var
  NIn, NOut: Integer;
  NInChannel, NOutChannel: Integer;
  NSample: Integer;

  InPin: TAudioMixerInputPin;
  OutPin: TAudioMixerOutputPin;

  PWfx: PWaveFormatEx;
  PWfxExt: PWaveFormatExtensible;
  InChannels, OutChannels: Integer;
  OutBitsPerSample: Integer;
  OutValidBitsPerSample: Integer;

  OutUnsignedRange: Int64;
  OutMinRange, OutMaxRange: Int64;

  X: Int64;
  InBuffer: PInt64;
  InSample: TAudioSample;
  OutAudioSample: TAudioSample;
  OutBuffer: PInt64;

  SampleRatio: Double;
begin
  Result := S_FALSE;
  if GetConnectedInPinCount <> GetHasAudioSampleInPinCount then exit;

  FcsData.Lock;
  try
  for NOut := 0 to OutPins.Count - 1 do
  begin
    OutPin := OutPins[NOut];
    if (OutPin = nil) or not (OutPin.IsConnected) then Continue;

    PWfx := OutPin.AMMediaType^.pbFormat;
    OutChannels := PWfx^.nChannels;
    OutBitsPerSample := PWfx^.wBitsPerSample;
    OutValidBitsPerSample := OutBitsPerSample;
    if (PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE) then
    begin
      PWfxExt := OutPin.AMMediaType^.pbFormat;
      OutValidBitsPerSample := PWfxExt^.Samples.wValidBitsPerSample;
    end;

    OutUnsignedRange := Int64(1) shl OutValidBitsperSample;
    OutMinRange := (OutUnsignedRange div 2) * -1;
    OutMaxRange := (OutUnsignedRange div 2) - 1;

    ZeroMemory(OutPin.FAudioSampleBuffer, MAX_BUFFER_SIZE);
    OutBuffer := OutPin.FAudioSampleBuffer;
//          OutAudioSample := TAudioSample.Create;
//    OutBuffer := OutAudioSample.Buffer;

    // 추후 matrix table 이용 해야 함
    for NOutChannel := 0 to OutChannels - 1 do
      for NSample := 0 to Outpin.FBufferSamples - 1 do
        for NIn := 0 to InPins.Count - 1 do
        begin
          InPin := InPins[NIn];
          if (InPin = nil) or not (InPin.IsConnected) then Continue;

          PWfx := InPin.AMMediaType^.pbFormat;
          InChannels := PWfx^.nChannels;

//          for NInChannel := 0 to InChannels - 1 do
//            InPin.FAudioSampleMatrix[NOut, NOutChannel, NInChannel] := 1;

//if NInChannel in [6, 7] then
//
          InPin.FAudioSampleMatrix[NOut, NOutChannel, NOutChannel] := 1;
        end;

    for NOutChannel := 0 to OutChannels - 1 do
    begin
      for NSample := 0 to Outpin.FBufferSamples - 1 do
      begin
        X := 0;
        for NIn := 0 to InPins.Count - 1 do
        begin
          InPin := InPins[NIn];
          if (InPin = nil) or not (InPin.IsConnected) then Continue;

          PWfx := InPin.AMMediaType^.pbFormat;
          InChannels := PWfx^.nChannels;

          InSample := InPin.FAudioSamples[0];
          if (InSample = nil) then Continue;

          SampleRatio := InPin.FBufferSamples / OutPin.FBufferSamples;
          for NInChannel := 0 to InChannels - 1 do
          begin
            InBuffer := InSample.Buffer;
            Inc(InBuffer, NInChannel * InPin.FBufferSamples + Trunc(NSample * SampleRatio));

            X := X + Trunc(InBuffer^ * InPin.FAudioSampleMatrix[NOut, NOutChannel, NInChannel]);
            Inc(InBuffer);
          end;
        end;

        // Clipping
        if X > OutMaxRange then
          X := OutMaxRange
        else if X < OutMinRange then
          X := OutMinRange;

        OutBuffer^ := X;
        Inc(OutBuffer);
      end;
    end;
//    OutPin.FAudioSamples.Add(OutAudioSample);
  end;
  finally
    FcsData.UnLock;
  end;



//  WriteLog('Mixing Start');
{  for I := 0 to OutPins.Count - 1 do
  begin
    OutPin := OutPins[I];
    if not Assigned(OutPin) then Continue;
    if not OutPin.IsConnected then Continue;

{    FcsData.Lock;
    try }
{      OutAudioSample := TAudioSample.Create;
        OutBuffer := OutAudioSample.Buffer;
      for OutChannel := 0 to NCHANNELS - 1 do
      begin
//        Inc(OutBuffer, OutChannel * NSAMPLES);

        for J := 0 to InPins.Count - 1 do
        begin
          InPin := InPins[I];
          if not Assigned(InPin) then Continue;
          if not InPin.IsConnected then Continue;
          if InPin.FAudioSamples.Count <= 0 then Continue;

          AudioSample := InPin.FAudioSamples[0];
          if J = 0 then
          begin
            OutAudioSample.Start := AudioSample.Start;
            OutAudioSample.Stop  := AudioSample.Stop;
          end;
//          OutBuffer := OutAudioSample.Buffer;

          if J = 0 then
            InPin.FAudioSampleMatrix[I, 0, 0] := 1
          else
            InPin.FAudioSampleMatrix[I, 1, 1] := 1;

//          Buffer := AudioSample.Buffer;
//          Inc(Buffer, OutChannel * NSAMPLES);

          for Sample := 0 to NSAMPLES - 1 do
          begin
                OutBuffer := OutAudioSample.Buffer;
                Inc(OutBuffer, OutChannel * NSAMPLES + Sample);
            for Channel := 0 to NCHANNELS - 1 do
            begin
//              for Matrix := 0 to NCHANNELS - 1 do
              begin
                Buffer := AudioSample.Buffer;
                Inc(Buffer, Channel * NSAMPLES + Sample);
  //                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (Buffer^) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
                  if OutBuffer^ <> 0 then
                    OutBuffer^ := OutBuffer^;
                  OutBuffer^ := OutBuffer^ + (Buffer^) * InPin.FAudioSampleMatrix[I, OutChannel, Channel];
                  if OutBuffer^ <> 0 then
                    OutBuffer^ := OutBuffer^;
    //                Inc(Buffer);
              end;
//              Inc(Buffer);
            end;
//            Inc(OutBuffer);
          end;
        end;
      end;
      OutPin.FAudioSamples.Add(OutAudioSample);
{    finally
      FcsData.UnLock;
    end; }
{  end;

{  for I := 0 to InPins.Count - 1 do
  begin
    InPin := InPins[I];
    if not Assigned(InPin) then Continue;
    if not InPin.IsConnected then Continue;
    if InPin.FAudioSamples.Count <= 0 then Continue;

    FcsData.Lock;
    try
      InPin.FAudioSamples[0].Free;
      InPin.FAudioSamples.Delete(0);
    finally
      FcsData.UnLock;
    end;
  end;
  Result := S_OK;
  exit; }

{ FcsPacket.Lock;
  try
          OutAudioSample := TAudioSample.Create;
  finally
  FcsPacket.UnLock;
  end;
  exit; }







{      for J := 0 to OutPins.Count - 1 do
      begin
        if Assigned(OutPins[J]) and (OutPins[J].IsConnected) then
        begin
          ZeroMemory(OutPins[J].FAudioSampleBuffer, MAX_BUFFER_SIZE);

  for I := 0 to InPins.Count - 1 do
  begin
    if (Assigned(InPins[I])) and (InPins[I].IsConnected) then
    begin
          OutBuffer := OutPins[J].FAudioSampleBuffer;

      AudioSample := InPins[I].FAudioSamples[0];

          if I = 0 then
          begin
            InPins[I].FAudioSampleMatrix[J, 0, 0] := 0.1;
//            InPins[I].FAudioSampleMatrix[J, 0, 0] := 1;
          end
          else
            InPins[I].FAudioSampleMatrix[J, 1, 0] := 1;

          for Channel := 0 to 1 - 1 do
          begin
            for Sample := 0 to NSAMPLES - 1 do
            begin
              for Matrix := 0 to 1 - 1 do
              begin
              Buffer := AudioSample.Buffer;
              Inc(Buffer, Matrix * NSAMPLES + Sample);
//                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (Buffer^) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
                OutBuffer^ := OutBuffer^ + Trunc(Buffer^ * InPins[I].FAudioSampleMatrix[J, Matrix, Channel]);
//                Inc(Buffer);
              end;
//              if OutBuffer^ > 65536 then OutBuffer^ := 65536;

              Inc(OutBuffer);
            end;
          end;


//          for Sample := 0 to NSAMPLES - 1 do
//            for Channel := 0 to NCHANNELS - 1 do
//              for Matrix := 0 to NCHANNELS - 1 do
//                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (AudioSample.Buffer[Matrix, Sample]) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
//          OutPins[J].FStartTime := InPins[I].FAudioSamples[0].Start;
//          OutPins[J].FStopTime  := InPins[I].FAudioSamples[0].Stop;
//      InPins[I].FAudioSamples[0].Free;
//      InPins[I].FAudioSamples.Delete(0);//Remove(InPins[I].FAudioSamples[0]);
      Result := S_OK;
    end;
  end;
        end;
      end; }

  FcsData.Lock;
  try
  for NIn := InPins.Count - 1 downto 0 do
  begin
    InPin := InPins[NIn];
    if (InPin = nil) then Continue;
    if not InPin.IsConnected then Continue;
    if InPin.FAudioSamples.Count <= 0 then Continue;

//    FcsReceive.Lock;
    try
//      InPin.FAudioSamples[0].Free;
      InPin.FAudioSamples.Delete(0);
    finally
//      FcsReceive.UnLock;
    end;
  end;
  finally
    FcsData.UnLock;
  end;
//  WriteLog('Mixing End');

{  for I := 0 to InPins.Count - 1 do
  begin
    if (Assigned(InPins[I])) and (InPins[I].IsConnected) then
    begin
    FcsPacket.Lock;
    try
      AudioSample := InPins[I].FAudioSamples[0];

      for J := 0 to OutPins.Count - 1 do
      begin
        if Assigned(OutPins[J]) and (OutPins[J].IsConnected) then
        begin
          OutAudioSample := TAudioSample.Create;
          OutAudioSample.Start := AudioSample.Start;
          OutAudioSample.Stop  := AudioSample.Stop;

          OutBuffer := OutAudioSample.Buffer;

          if I = 0 then
            InPins[I].FAudioSampleMatrix[J, 0, 0] := 1
          else
            InPins[I].FAudioSampleMatrix[J, 0, 1] := 1;

          for Channel := 0 to NCHANNELS - 1 do
          begin
            for Sample := 0 to NSAMPLES - 1 do
            begin
              for Matrix := 0 to NCHANNELS - 1 do
              begin
              Buffer := AudioSample.Buffer;
              Inc(Buffer, Matrix * NSAMPLES + Sample);
//                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (Buffer^) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
                OutBuffer^ := OutBuffer^ + (Buffer^) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
//                Inc(Buffer);
              end;
              Inc(OutBuffer);
            end;
          end;


//          for Sample := 0 to NSAMPLES - 1 do
//            for Channel := 0 to NCHANNELS - 1 do
//              for Matrix := 0 to NCHANNELS - 1 do
//                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (AudioSample.Buffer[Matrix, Sample]) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
//          OutPins[J].FStartTime := InPins[I].FAudioSamples[0].Start;
//          OutPins[J].FStopTime  := InPins[I].FAudioSamples[0].Stop;
          OutPins[J].FAudioSamples.Add(OutAudioSample);
        end;
      end;
      InPins[I].FAudioSamples[0].Free;
      InPins[I].FAudioSamples.Delete(0);//Remove(InPins[I].FAudioSamples[0]);
    finally
    FcsPacket.UnLock;
    end;
      Result := S_OK;
    end;
  end;
}
{  // Clear outpin audio sample buffer
  for I := 0 to OutPins.Count - 1 do
  begin
    if Assigned(OutPins[I]) and (OutPins[I].IsConnected) then
      ZeroMemory(OutPins[I].FAudioSampleBuffer, MAX_BUFFER_SIZE);
  end;

  for I := 0 to InPins.Count - 1 do
  begin
    if (Assigned(InPins[I])) and (InPins[I].IsConnected) then
    begin
//  FcsPacket.Lock;
  try
      AudioSample := InPins[I].FAudioSamples[0];

      for J := 0 to OutPins.Count - 1 do
      begin
        if Assigned(OutPins[J]) and (OutPins[J].IsConnected) then
        begin
          OutBuffer := OutPins[J].FAudioSampleBuffer;

          if I = 0 then
            InPins[I].FAudioSampleMatrix[J, 0, 0] := 1
          else
            InPins[I].FAudioSampleMatrix[J, 0, 1] := 1;

          for Channel := 0 to NCHANNELS - 1 do
          begin
            for Sample := 0 to NSAMPLES - 1 do
            begin
              for Matrix := 0 to NCHANNELS - 1 do
              begin
              Buffer := AudioSample.Buffer;
              Inc(Buffer, Matrix * NSAMPLES + Sample);
//                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (Buffer^) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
                OutBuffer^ := OutBuffer^ + (Buffer^) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
//                Inc(Buffer);
              end;
              Inc(OutBuffer);
            end;
          end;


//          for Sample := 0 to NSAMPLES - 1 do
//            for Channel := 0 to NCHANNELS - 1 do
//              for Matrix := 0 to NCHANNELS - 1 do
//                OutPins[J].FAudioSampleBuffer[Channel, Sample] := OutPins[J].FAudioSampleBuffer[Channel, Sample] + (AudioSample.Buffer[Matrix, Sample]) * InPins[I].FAudioSampleMatrix[J, Matrix, Channel];
          OutPins[J].FStartTime := InPins[I].FAudioSamples[0].Start;
          OutPins[J].FStopTime  := InPins[I].FAudioSamples[0].Stop;
        end;
      end;
      InPins[I].FAudioSamples[0].Free;
      InPins[I].FAudioSamples.Delete(0);//Remove(InPins[I].FAudioSamples[0]);
    finally
//  FcsPacket.UnLock;
  end;
      Result := S_OK;
    end;
  end; }
end;

function TAudioMixer.OutPutSample: HRESULT;
var
  I: Integer;
begin
  Result := S_FALSE;

  for I := 0 to OutPins.Count - 1 do
  begin
    if (OutPins[I] <> nil) and (OutPins[I].IsConnected) then
    begin
      OutPins[I].OutPutSample;
    end;
  end;

  Result := S_OK;
end;

procedure TAudioMixer.ClearAllSamplesInPin;
var
  I: Integer;
begin
  for I := 0 to InPins.Count - 1 do
    InPins[I].ClearAudioSamples;
end;

initialization
  TBCClassFactory.CreateFilter(TAudioMixer, '_1AudioMixer', CLSID_AudioMixer,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, nil);
end.
