unit UnitAudioMixer;

interface

uses Winapi.Windows, Winapi.ActiveX, System.Classes, System.SysUtils,
  System.SyncObjs, Winapi.Messages, Vcl.Dialogs, System.Contnrs,
  MMSystem, Winapi.DirectShow9, WMBaseClass, WMUtils, UnitAudioMixerPropEdit;

const
  CLSID_AudioMixer: TGUID = '{D86A38E4-ACC5-4053-A384-E2A08D1124A6}';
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
  TAudioMixer = class;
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
  private
    FStart: TReferenceTime;
    FStop: TReferenceTime;
    FBuffer: PInt64;
  public
    constructor Create;
    destructor Destroy; override;

    property Start: TReferenceTime read FStart write FStart;
    property Stop: TReferenceTime read FStop write FStop;
    property Buffer: PInt64 read FBuffer;
  end;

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
  private
    FStart: TReferenceTime;	        // 10mhz start time
    FStop: TReferenceTime;		      // 10mhz stop time (could also be used as DTS)
    FHasTime: Boolean;					    // is time information available ?
    FIsSync: Boolean;					      // sync point ?
    FStreamNo: Integer;					    // associated stream index
    FIsEOS: Boolean;						    // end of stream packet ?

    FDataBuf: PByte;						    // packet payload
    FDataSize: Integer;						  // actual data size
  public
    constructor Create; overload;
    constructor Create(APacket: TInterPacket); overload;
    destructor Destroy; override;

    // initialize from IMediaSample
    procedure LoadFrom(ASample: IMediaSample);

    property Start: TReferenceTime read FStart;
    property Stop: TReferenceTime read FStop;
    property HasTime: Boolean read FHasTime;
    property IsSync: Boolean read FIsSync;
    property StreamNo: Integer read FStreamNo write FStreamNo;
    property IsEOS: Boolean read FIsEOS write FIsEOS;

    property DataBuf: PByte read FDataBuf;
    property DataSize: Integer read FDataSize;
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
  private
    FIndex: Integer;						    // index of the stream in the output multiplex

    FIsInterleaved: Boolean;				// is this stream interleaved ?
    FActive: Boolean;						    // is it active (connected) ?
    FQueueSize: Integer;						// upper limit of the sample queue
    FData: Pointer;						      // associated user data (pin)

    FQueue: TInterPacketList;			  // buffer queue
    FLock: TBCCritSec;						  // access lock
    FEventCanWrite: TBCAMEvent;			// is the queue writable ?
  public

    constructor Create; overload;
    destructor Destroy; override;

    function Write(APacket: TInterPacket): Integer;
    function Read(var APacket: TInterPacket): Integer;
    procedure Flush;

    function GetStartTime(var ATime: TReferenceTime): Integer;
    function GetPacketCount: Integer;
    function IsEOS: Boolean;

    property Index: Integer read FIndex write FIndex;
    property IsInterleaved: Boolean read FIsInterleaved write FIsInterleaved;
    property Active: Boolean read FActive write FActive;
    property Data: Pointer read FData write FData;

    property EventCanWrite: TBCAMEvent read FEventCanWrite;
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
  private
    FStreams: TInterStreamList;

    FQueueLock: TBCCritSec;				  // access lock
    FEventAbort: TBCAMEvent;				    // abort signal ?
    FEventCanRead: TBCAMEvent;			  // any new packets ?

    // 64-bit gettickcount
    FTimeOffset: Int64;
    FLastGlobalTime: DWORD;

    function GetTime: Int64;
  public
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

    property Streams: TInterStreamList read FStreams;
    property EventAbort: TBCAMEvent read FEventAbort;
    property EventCanRead: TBCAMEvent read FEventCanRead;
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

    property AudioMixer: TAudioMixer read FAudioMixer;
    property Output: TAudioMixerOutputPin read FOutput;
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
    // parent
    FAudioMixer: TAudioMixer;

    FThread: TOutputThread;

	  FRefCount: Longint; // reference count

    FBufferSamples: Integer;

    FAudioSampleBuffer: PInt64;//TAudioSampleBuffer;
    FAudioSamples: TAudioSampleList;
    FTime: TReferenceTime;

//    FEventAbort: TBCAMEvent;				    // abort signal ?
    FEventCanDeliver: TBCAMEvent;			  // any new packets ?

    //  Delivery queue
    FOutputQueue: TBCOutputQueue;

	  FFirstDelivered: Boolean;        // First delivered Output pin.

    function GetIndex: Integer;

    // *
    // * Data Source
    // *
    // * The following three functions: FillBuffer, OnThreadCreate/Destroy, are
    // * called from within the ThreadProc. They are used in the creation of
    // * the media samples this pin will provide
    // *

    // Override this to provide the worker thread a means
    // of processing a buffer
    function FillBuffer(AData: Pointer; ABuffer: PInt64): HRESULT; virtual;
    function OutPutSample(AAudioSample: TAudioSample): HRESULT; virtual;

    // Called as the thread is created/destroyed - use to perform
    // jobs such as start/stop streaming mode
    // If OnThreadCreate returns an error the thread will exit.
    function OnThreadCreate: HRESULT; virtual;
    function OnThreadDestroy: HRESULT; virtual;
    function OnThreadStartPlay: HRESULT; virtual;
  public
//    index: Integer;					        // pin index

    constructor Create(ObjectName: String; Parent: TAudioMixer;
      out HR: HRESULT; Name: WideString);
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

    // Worker Thread
    function Active: HRESULT; override;    // Starts up the worker thread
    function Inactive: HRESULT; override;  // Exits the worker thread.

    // thread commands
    function Init: HRESULT;
    function Exit_: HRESULT;
    function Run: HRESULT; reintroduce;
    function Pause: HRESULT;
    function Stop: HRESULT;

    function Deliver(Sample: IMediaSample): HRESULT; override;
    function DeliverEndOfStream: HRESULT; override;
    function DeliverBeginFlush: HRESULT; override;
    function DeliverEndFlush: HRESULT; override;
    function DeliverNewSegment(Start, Stop: TReferenceTime; Rate: double): HRESULT; override;

    // Local
//    procedure SetAbort(AAbort: Boolean);
    procedure Reset;
    procedure ClearAudioSamples;

    property Index: Integer read GetIndex;
    property AudioMixer: TAudioMixer read FAudioMixer;
    property AudioSamples: TAudioSampleList read FAudioSamples;
    property EventCanDeliver: TBCAMEvent read FEventCanDeliver;
  protected
    // output thread
    function GetRequest: TThreadCommand;
    function CheckRequest(var Com: TThreadCommand): Boolean;

    function ThreadProc: DWORD; virtual;

    function DoBufferProcessingLoop: HRESULT; virtual; // the loop executed whilst running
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
    FAudioMixer: TAudioMixer;					      // parent filter
	  FRefCount: Longint; // reference count

    FObjectLock: TBCCritSec;			  // access lock
    FStream: TInterStream;

    FBufferSamples: Integer;
    FBufferPos: Integer;
    FAudioSampleBuffer: PInt64;
    FAudioSamples: TAudioSampleList;
    FAudioSampleMatrix: TAudioSampleMatrix;

	  FFirstRecevied: Boolean;        // First received Input pin.
    FIsEOS: Boolean;

    function GetIndex: Integer;
  public
//    index: Integer;					        // pin index

    constructor Create(ObjectName: string; Filter: TAudioMixer;
      out hr: HRESULT; Name: WideString);
    destructor Destroy; override;

	  // Override since the life time of pins and filters are not the same
    function NonDelegatingAddRef: Integer; override; stdcall;
    function NonDelegatingRelease: Integer; override; stdcall;

    // sample I/O
    function BeginFlush: HRESULT; override; stdcall;
    function EndFlush: HRESULT; override; stdcall;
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

    // Local
    function IsEOS: Boolean;

    procedure Reset;
    procedure ClearAudioSamples;

    property Index: Integer read GetIndex;
    property AudioMixer: TAudioMixer read FAudioMixer;
    property AudioSamples: TAudioSampleList read FAudioSamples;
    property Stream: TInterStream read FStream write FStream;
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

  TAudioMixer = class(TBCBaseFilter, IAudioMixer, ISpecifyPropertyPages)
  protected
//    FLock: TBCCritSec;
    FSamplesLock: TBCCritSec;
    FThread: TMixerThread;

    FPosPassThru: TPosPassThru;       // seeking helper class
    FPosition: IUnknown;			        // PosPassThru

	  FFirstInputMediaType: PAMMediaType;       // Input connection media type. Determined by first connected Input pin.
 	  FInPinNextNo: Integer;	        // Increases monotonically.
 	  FOutPinNextNo: Integer;	        // Increases monotonically.

    FInPins: TAudioMixerInputPinList;
    FOutPins: TAudioMixerOutputPinList;
    FInterleaver: TInterleaver;

    // internals
    FAbort: Boolean;					      // we don't want any more data
    FStreaming: Boolean;				    // is streaming active ?
    FIsEOS: Boolean;					      // end of stream ?

    // output I/O
    FOutStream: IStream;				      // downstream IStream object
    FBytesWritten: Int64;

    // Called as the thread is created/destroyed - use to perform
    // jobs such as start/stop streaming mode
    // If OnThreadCreate returns an error the thread will exit.
    function OnThreadCreate: HRESULT; virtual;
    function OnThreadDestroy: HRESULT; virtual;
    function OnThreadStartPlay: HRESULT; virtual;
  public
    constructor Create(ObjectName: string; unk: IUnKnown; const clsid: TGUID);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;
    destructor Destroy; override;

    // IAudioMixer methods
    function SetMatrix(PinNum: Integer; Matrix: TAudioSampleMatrix): HRESULT; virtual; stdcall;
    function GetMatrix(PinNum: Integer; out Matrix: TAudioSampleMatrix): HRESULT; virtual; stdcall;

    function SetOutputChannels(PinNum, Channels: Integer): HRESULT; virtual; stdcall;

    // ISpecifyPropertyPages
    function GetPages(out pages: TCAGUID): HResult; stdcall;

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

    // thread command & state changes
    function Init: HRESULT;
    function Exit_: HRESULT;
    function Stop: HRESULT; override; stdcall;
    function Pause: HRESULT; override; stdcall;
    function Run(tStart: TReferenceTime): HRESULT; override; stdcall;

    // helpers input
    function AllConnectedInPin: Boolean;
    function AllDisconnectedInPin: Boolean;
    function GetConnectedInPinCount: Integer;
    function GetReceiveInPinCount: Integer;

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

    // binary output helper
    function WriteBinary(data: PByte; size: Integer): Integer; virtual;

    // Audio Sample
    function GetHasAudioSampleInPinCount: Integer;
    function FillAudioSample(AData: Pointer; ADataSize: Integer; inpin: TAudioMixerInputPin): Integer;
    function ProcAudioSample(packet: TInterPacket; inpin: TAudioMixerInputPin): Integer;
    function Mixing: HRESULT;

    function OutPutSample: HRESULT;

    property InPins: TAudioMixerInputPinList read FInPins;
    property OutPins: TAudioMixerOutputPinList read FOutPins;
    property Interleaver: TInterleaver read FInterleaver;
  protected
    function GetRequest: TThreadCommand;
    function CheckRequest(var com: TThreadCommand): boolean;

    // muxing thread
    // override these if you want to add thread commands
    function ThreadProc: DWORD; virtual; // the thread function
  end;

implementation

//-----------------------------------------------------------------------------
//
//	TAudioSample class
//
//-----------------------------------------------------------------------------
constructor TAudioSample.Create;
begin
	FStart := 0;
	FStop  := 0;
  FBuffer := CoTaskMemAlloc(MAX_BUFFER_SIZE);
//  GetMem(FBuffer, MAX_BUFFER_SIZE);
	ZeroMemory(FBuffer, MAX_BUFFER_SIZE);
end;

destructor TAudioSample.Destroy;
begin
  if Assigned(FBuffer) then
  begin
    CoTaskMemFree(FBuffer);
    FBuffer := nil;
  end;
//    FreeMem(FBuffer);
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
      if Assigned(A) then A.Free;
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
    if Assigned(A) then A.Free;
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
	FStart := 0;
	FStop  := 0;
	FHasTime  := False;
	FIsSync   := False;
	FStreamNo := 0;
	FIsEOS    := False;

	FDataBuf  := nil;
	FDataSize := 0;
end;

constructor TInterPacket.Create(APacket: TInterPacket);
begin
	Create;
  FStart    := APacket.Start;
  FStop     := APacket.Stop;
  FHasTime  := APacket.HasTime;
  FIsSync   := APacket.IsSync;
  FStreamNo := APacket.StreamNo;
  FIsEOS    := APacket.IsEOS;
  FDatasize := APacket.DataSize;

  if Assigned(APacket.DataBuf) then
  begin
//    GetMem(FData, APacket.DataSize);
    FDataBuf := CoTaskMemAlloc(DataSize);
//    Move(APacket.Data^, FData^, DataSize);
    CopyMemory(FDataBuf, APacket.DataBuf, DataSize);
  end;
end;

destructor TInterPacket.Destroy;
begin
	if Assigned(FDataBuf) then
  begin
//    FreeMemory(FDataBuf);
//    FreeMem(FDataBuf);
    CoTaskMemFree(FDataBuf);
    FDataBuf := nil;
	end;
  inherited Destroy;
end;

procedure TInterPacket.LoadFrom(ASample: IMediaSample);
var
  Start, Stop: TReferenceTime;
  DataSize: Longint;
  DataBuf: PByte;
begin
	// kick any data we might have held
	if Assigned(FDataBuf) then
  begin
//    FreeMemory(FDataBuf);
//    FreeMem(FDataBuf);
    CoTaskMemFree(FDataBuf);
    FDataBuf := nil;
	end;

	FIsEOS := False;

	// get the timestamps
	if (Succeeded(ASample.GetTime(Start, Stop))) then
  begin
		FStart   := Start;
		FStop    := Stop;
		FHasTime := True;
  end
	else
  begin
		FStart   := 0;
		FStop    := 0;
		FHasTime := False;
	end;

//  writelog(Format('111 - %d, %d', [Start, Stop]));

	DataSize := ASample.GetActualDataLength;
	if (DataSize > 0) then
  begin
		// now read the data
//    FData := GetMemory(lSize);
//    GetMem(FData, lSize);
    FDataBuf := CoTaskMemAlloc(DataSize);
		if not Assigned(FDataBuf) then
    begin
			// not enough memory !!!
			FDataSize := 0;
			exit;
		end;

		ASample.GetPointer(DataBuf);
//    Move(buf^, FData^, lsize);
    CopyMemory(FDataBuf, DataBuf, DataSize);
		FDataSize := DataSize;
	end;

	// syncpoint ?
	if (Succeeded(ASample.IsSyncPoint)) then
		FIsSync := True
	else
		FIsSync := False;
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
    for I := 0 to L.Count - 1 do
    begin
      A := L.Items[I];
      if Assigned(A) then A.Free;
    end;
    L.Clear;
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
    if Assigned(A) then A.Free;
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
	FIndex := 0;

	FIsInterleaved := True;
	FActive        := False;
	FQueueSize     := 10;
	FData          := nil;

  FQueue := TInterPacketList.Create;
  FLock  := TBCCritSec.Create;

  FEventCanWrite := TBCAMEvent.Create(True);
	FEventCanWrite.SetEv;
end;

destructor TInterStream.Destroy;
begin
  Flush;

  FEventCanWrite.Free;
  FQueue.Free;
  FLock.Free;
  inherited Destroy;
end;

procedure TInterStream.Flush;
var
  Packet: TInterPacket;
begin
	// delete all FQueued samples
{	while (FQueue.Count > 0) do
  begin
    Packet := FQueue[0];
    Packet.Free;
    FQueue.Delete(0);
	end; }

  FLock.Lock;
  try
  if (FQueue.Count > 0) then
    FQueue.Clear;
  finally
    FLock.UnLock;
  end;

	// since we haven't got anything - the stream is writable again
	FEventCanWrite.SetEv;
end;

function TInterStream.Write(APacket: TInterPacket): Integer;
begin
	// append the new packet into the FQueue
  FLock.Lock;
  try
	FQueue.Add(APacket);
  finally
  FLock.UnLock;
  end;
	if (FQueue.Count >= FQueueSize) then FEventCanWrite.Reset;

	Result := 0;
end;

function TInterStream.Read(var APacket: TInterPacket): Integer;
var
  Packet: TInterPacket;
begin
	if (FQueue.Count = 0) then
  begin
    Result := -1;
    exit;
  end;

	// load the first packet
//	ASSERT(APacket);
  FLock.Lock;
  try
  Packet := FQueue[0];
  finally
  FLock.UnLock;
  end;
{  if not Assigned(Packet) then
  begin
    Result := -1;
    exit;
  end;}

	// if it's an EOS packet we won't remove it from the FQueue
	if (Packet.FIsEOS) then
  begin
    Result := -3;
    exit;
  end;

  FLock.Lock;
  try
  APacket := TInterPacket.Create(Packet);
  FQueue.Delete(0);
  finally
  FLock.UnLock;
  end;
//	APacket := Packet;

{  if not Assigned(APacket) then
  begin
    Result := -1;
    exit;
  end;}

	if (FQueue.Count < FQueueSize) then FEventCanWrite.SetEv;
	Result := 0;
end;

function TInterStream.GetStartTime(var ATime: TReferenceTime): Integer;
var
  Packet: TInterPacket;
begin
  Result := -1;

	if (FQueue.Count = 0) then exit;

	// get the first timestamp
	// Note: This makes only sense if the incomming packets carry timestamps
  FLock.Lock;
  try
  Packet := FQueue[0];
  finally
  FLock.UnLock;
  end;
//	ASSERT(ATime);


	ATime := Packet.FStart;

  if (Packet.IsEOS) then
  begin
    TAudioMixerInputPin(Data).FIsEOS := True;
    Result := -1;
    exit;
  end;

	Result := 0;
end;

function TInterStream.GetPacketCount: Integer;
begin
	Result := FQueue.Count;
end;

function TInterStream.IsEOS: Boolean;
var
  Packet: TInterPacket;
begin
  Result := False;

	// no packets = no EOS
	if (FQueue.Count = 0) then exit;

  FLock.Lock;
  try
  Packet := FQueue[0];
  finally
  FLock.UnLock;
  end;
	if (Packet.FIsEOS) then Result := True;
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
      if Assigned(A) then A.Free;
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
    if Assigned(A) then A.Free;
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
  FStreams := TInterStreamList.Create;

  FQueueLock := TBCCritSec.Create;

  FEventAbort := TBCAMEvent.Create(True);
  FEventCanRead := TBCAMEvent.Create(True);

	FTimeOffset := 0;
	FLastGlobalTime := GetTickCount;

	FEventCanRead.Reset;
	FEventAbort.Reset;
end;

destructor TInterleaver.Destroy;
begin
  Clear;
  FStreams.Free;

	FEventCanRead.Free;
	FEventAbort.Free;

  FQueueLock.Free;
  inherited Destroy;
end;

procedure TInterleaver.Clear;
var
  I: Integer;
  Stream: TInterStream;
begin
	// delete all streams
{	for I := 0 to FStreams.Count - 1 do
  begin
    Stream := FStreams[i];
    Stream.Free;
	end; }
	FStreams.clear;
end;

function TInterleaver.AddStream: TInterStream;
begin
  Result := TInterStream.Create;
	Result.Index := FStreams.Add(Result);
end;

procedure TInterleaver.SetAbort(AAbort: Boolean);
begin
	if (AAbort) then
		FEventAbort.SetEv
	else
		FEventAbort.Reset;
end;

procedure TInterleaver.FlushStream(AStreamNo: Integer);
var
	CanRead: Boolean;
  I: Integer;
  Stream: TInterStream;
begin
  FQueueLock.Lock;
  try
    if (AStreamNo < 0) or (AStreamNo >= FStreams.Count) then exit;

    FStreams[AStreamNo].Flush;

    // update the CanRead event
    CanRead := False;

    for I := 0 to FStreams.Count - 1 do
    begin
      Stream := FStreams[I];
      if (stream.FQueue.Count > 0) then
      begin
        CanRead := True;
        break;
      end;
    end;

    if (not CanRead) then FEventCanRead.Reset;
  finally
    FQueueLock.UnLock;
  end;
end;

procedure TInterleaver.Flush;
var
  I: Integer;
begin
  FQueueLock.Lock;
  try
    // flush everything
    for I := 0 to FStreams.Count - 1 do
      FStreams[I].Flush;

    FEventCanRead.Reset;
  finally
    FQueueLock.UnLock;
  end;
end;

function TInterleaver.Write(APacket: TInterPacket): Integer;
var
  StreamNo: Integer;
  Stream: TInterStream;
begin
  FQueueLock.Lock;
  try
    StreamNo := APacket.StreamNo;

    if (StreamNo < 0) or (StreamNo >= FStreams.Count) then
    begin
      // invalid stream index - delete the packet
      APacket.Free;
      Result := - 1;
      exit;
    end;

    // append it into the FQueue
    Stream := FStreams[StreamNo];
    Result := Stream.Write(APacket);
    if (Result < 0) then exit;

    // mark as ready to read
    FEventCanRead.SetEv;
  finally
    FQueueLock.UnLock;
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
	WaitHandles[0] := FEventCanRead.Handle;
  WaitHandles[1] := FEventAbort.Handle;

	repeat
    Result := -1;

		// let's wait and see what happens
		WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, (EndTime - GetTime));

		// abort ?
		if (FEventAbort.Check) then
    begin
      Result := -2;
      exit;
    end;

		if (WaitResult = WAIT_TIMEOUT) or (GetTime > EndTime) then
    begin
      Result := -1;
      exit;
    end;

    FQueueLock.Lock;
    try
			{
				Scan through all the streams and find the one with
				lowest start time.
			}

			LowestTime := -1;
			CanDeliver := True;
			IsEOS := True;

      for I := 0 to FStreams.Count - 1 do
      begin
        Stream := FStreams[I];
        if not (Stream.Active) then continue;

				// is at least one still working ?
				if (Stream.IsInterleaved) and (not Stream.IsEOS) then
          IsEOS := False;

				// is there some packet in the FQueue ?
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
				// packet in the FQueue
				PacketCount := Stream.GetPacketCount;
				if (Stream.IsInterleaved) and (PacketCount = 0) then
        begin
					CanDeliver := False;

					// nothing to do - wait for some more packets
					FEventCanRead.Reset;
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
				Result := FStreams[LowestTimeIndex].Read(APacket);
        exit;
			end;
    finally
      FQueueLock.UnLock;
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

	WaitHandles[0] := FStreams[AStreamNo].EventCanWrite.Handle;
  WaitHandles[1] := FEventAbort.Handle;
	WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, INFINITE);

	// are we being aborted ?
	if (FEventAbort.Check) then
  begin
		APacket := nil;
		Result := -1;
    exit;
	end;

	// return a new packet instance with associated stream index
  FQueueLock.Lock;
  try
	APacket := TInterPacket.Create;
  APacket.StreamNo := AStreamNo;
  finally
    FQueueLock.UnLock;
  end;

	Result := 0;
end;

function TInterleaver.GetTime: Int64;
var
  Time: DWORD;
begin
	// 32-bit overflow counter
	Time := GetTickCount;
	if (Time < FLastGlobalTime) then
    Inc(FTimeOffset, $0100000000);
	FLastGlobalTime := Time;
	Result := Time + FTimeOffset;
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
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
      for I := 0 to AudioMixer.InPins.Count - 1 do
      begin
        Input := AudioMixer.InPins[I];
        if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  if (PinNum > AudioMixer.InPins.Count - 1) then
  begin
    Result := E_NOTIMPL;
    exit;
  end;

  Pin := IPin(AudioMixer.InPins[PinNum]);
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

  if (PinNum > AudioMixer.InPins.Count - 1) then
  begin
    Result := E_NOTIMPL;
    exit;
  end;

//  writelog('GetPeerSeeking1');

  Pin := IPin(AudioMixer.InPins[PinNum]);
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  Duration: Int64;
begin
//  writelog('SetPositions');
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if (Input <> nil) and (Input.IsConnected) then
    begin
      Result := GetPeerSeeking(MS, I);
      if Failed(Result) then exit;

      // Stream duration checking
      Result := MS.GetDuration(Duration);
      if Failed(Result) then exit;
      Input.FIsEOS := pCurrent > Duration;

      if (Input.Stream <> nil) then
        Input.Stream.Active := (not Input.FIsEOS);
        
      if (not Input.FIsEOS) then
        Result := MS.SetPositions(pCurrent, dwCurrentFlags, pStop, dwStopFlags);
      MS := nil;
      if Failed(Result) then exit;
    end;
  end;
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
  for I := 0 to AudioMixer.InPins.Count - 1 do
  begin
    Input := AudioMixer.InPins[I];
    if Assigned(Input) and (Input.IsConnected) then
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
constructor TAudioMixerOutputPin.Create(ObjectName: String; Parent: TAudioMixer;
      out HR: HRESULT; Name: WideString);
begin
//  FEventAbort := TBCAMEvent.Create(True);
  FEventCanDeliver := TBCAMEvent.Create(True);

  FThread := TOutputThread.Create;
  FThread.FOutput := Self;

  inherited Create(ObjectName, Parent, Parent.FLock, HR, Name);
  FAudioMixer := Parent;
  FRefCount := 0;

  FBufferSamples := NSAMPLES;

  FAudioSampleBuffer := CoTaskMemAlloc(MAX_BUFFER_SIZE);
//  GetMem(FAudioSampleBuffer, MAX_BUFFER_SIZE);
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);
  FTime := 0;

  FAudioSamples := TAudioSampleList.Create;

	FEventCanDeliver.Reset;
//	FEventAbort.Reset;
end;

destructor TAudioMixerOutputPin.Destroy;
begin
  if Assigned(FAudioSampleBuffer) then
    CoTaskMemFree(FAudioSampleBuffer);
//    FreeMem(FAudioSampleBuffer);

  FAudioSamples.Clear;
  FAudioSamples.Free;

	FEventCanDeliver.Free;
//	FEventAbort.Free;

  inherited Destroy;
  FThread.Free;
end;

function TAudioMixerOutputPin.GetIndex: Integer;
begin
  Result := AudioMixer.OutPins.IndexOf(Self);
end;

function TAudioMixerOutputPin.NonDelegatingAddRef: Integer;
begin
//  Result := inherited NonDelegatingAddRef;
  ASSERT(InterlockedIncrement(FRefCount) > 0);
  Result := FRefCount;
end;

function TAudioMixerOutputPin.NonDelegatingRelease: Integer;
var
  DefaultCount: Integer;
  I: Integer;
begin
//  Result := inherited NonDelegatingRelease;

  InterlockedDecrement(FRefCount);
  ASSERT(FRefCount >= 0);

  if (FRefCount <= 1) then
  begin
    DefaultCount := 2; // default forces pin deletion
//    DefaultCount := 0;
    if (FRefCount = 1) then
    begin
      // Walk the list of pins, looking for count of free pins
      DefaultCount := AudioMixer.OutPins.Count - AudioMixer.GetConnectedOutPinCount;
    end;

    // If there are two free pins, delete this one.
    // NOTE: normall
    if (DefaultCount >= 2) then
    begin
      FRefCount := 0;
      Result := FRefCount;
      AudioMixer.DeleteOutPin(Self);
      exit;
    end;
  end;

  Result := FRefCount;
end;

function TAudioMixerOutputPin.NonDelegatingQueryInterface(
  const IID: TGUID; out Obj): HRESULT;
var
  HR: HResult;
begin
	if ((IsEqualGUID(IID, IID_IMediaPosition)) or (IsEqualGUID(IID, IID_IMediaSeeking))) then
  begin
		// create a PosPassThru object to work with the first input pin
      if (Index = 0) then
      begin
        if (AudioMixer.FPosPassThru = nil) then
        begin
          AudioMixer.FPosPassThru := TPosPassThru.Create(AudioMixer, 'AudioMixer PosPassThru', inherited GetOwner, HR, Self);
          Result := AudioMixer.FPosPassThru.QueryInterface(IID_IMediaSeeking, IUnknown(AudioMixer.FPosition));
  //        if Assigned(Position) then
  //          Position.GetDuration(Dur);
        end;
        Result := AudioMixer.FPosPassThru.QueryInterface(iid, obj);
      end
      else
        Result := inherited NonDelegatingQueryInterface(IID, Obj);

{		if not Assigned(position) then
    begin
			Result := CreatePosPassThru(GetOwner, False, AudioMixer.InPins[0], position);
			if Failed(Result) then exit;
		end;

		Result := position.QueryInterface(IID, Obj); }
	end
  else
		Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TAudioMixerOutputPin.CheckMediaType(pmt: PAMMediaType): HRESULT;
begin
	// forward to FAudioMixer class
	Result := AudioMixer.CheckOutputType(Self, pmt);
end;

function TAudioMixerOutputPin.SetMediaType(pmt: PAMMediaType): HRESULT;
begin
	// forward to FAudioMixer class
	Result := inherited SetMediaType(pmt);
	if Failed(Result) then exit;
	Result := AudioMixer.SetOutputType(Self, pmt);
end;

function TAudioMixerOutputPin.CompleteConnect(ReceivePin: IPin): HRESULT;
begin
	// forward to FAudioMixer class
	Result := inherited CompleteConnect(ReceivePin);
	if Failed(Result) then exit;
	Result := AudioMixer.CompleteOutputConnect(ReceivePin);
end;

function TAudioMixerOutputPin.BreakConnect: HRESULT;
begin
	// forward to FAudioMixer class
	Result := inherited BreakConnect;
	if Failed(Result) then exit;
	Result := AudioMixer.BreakOutputConnect;
end;

function TAudioMixerOutputPin.GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT;
begin
	// forward to FAudioMixer class
	Result := AudioMixer.GetOutputMediaType(Position, MediaType);
end;

function TAudioMixerOutputPin.DecideBufferSize(Alloc: IMemAllocator; Prop: PAllocatorProperties): HRESULT;
begin
	// forward to FAudioMixer class
	Result := AudioMixer.DecideBufferSize(Self, Alloc, Prop);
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
//  FLock.Lock;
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

    // Create the output FQueue if we have to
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

    // start the output thread
//    SetAbort(False);

    ASSERT(not FThread.ThreadExists);

    if not FThread.Create_ then
    begin
      Result := E_FAIL;
      Exit;
    end;

    // Tell thread to initialize. If OnThreadCreate Fails, so does this.
    Result := Init;
    if Failed(Result) then Exit;

    Result := Pause;
    if Failed(Result) then Exit;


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
//    FLock.UnLock;
  end;
end;

// Pin is inactive - shut down the worker thread
// Waits for the worker to exit before returning.
function TAudioMixerOutputPin.Inactive: HRESULT;
begin
//  FLock.Lock;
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

    // cancel the output thread
//    SetAbort(True);

    if FThread.ThreadExists then
    begin
	    Result := Stop;

    	if Failed(Result) then
        Exit;

	    Result := Exit_;
      if Failed(Result) then
        Exit;

	    FThread.Close;	// Wait for the thread to exit, then tidy up.
    end;

    ClearAudioSamples;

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
//    FLock.UnLock;
  end;
end;

function TAudioMixerOutputPin.Init: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_INIT));
end;

function TAudioMixerOutputPin.Exit_: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_EXIT));
end;

function TAudioMixerOutputPin.OnThreadCreate: HRESULT;
begin
  Result := NOERROR;
end;

function TAudioMixerOutputPin.OnThreadDestroy: HRESULT;
begin
  Result := NOERROR;
end;

function TAudioMixerOutputPin.OnThreadStartPlay: HRESULT;
begin
  Result := NOERROR;
end;

function TAudioMixerOutputPin.Stop: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_STOP));
end;

function TAudioMixerOutputPin.Pause: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_PAUSE));
end;

function TAudioMixerOutputPin.Run: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_RUN));
end;

function TAudioMixerOutputPin.Deliver(Sample: IMediaSample): HRESULT;
begin
  if (Sample = nil) then
  begin
    Result := E_POINTER;
    exit;
  end;

  // Make sure that we have an output FQueue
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

function TAudioMixerOutputPin.DeliverEndOfStream: HRESULT;
begin
  // Make sure that we have an output FQueue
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
  // Make sure that we have an output FQueue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.BeginFlush;
  Result := NOERROR;

{  Result := S_OK;
  if IsConnected and (AudioMixer.State <> State_Stopped) then
    Result := inherited DeliverBeginFlush; }
end;

function TAudioMixerOutputPin.DeliverEndFlush: HRESULT;
begin
  // Make sure that we have an output FQueue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.EndFlush;
  Result := NOERROR;

{  Result := S_OK;
  if IsConnected and (AudioMixer.State <> State_Stopped) then
    Result := inherited DeliverEndFlush; }
end;

function TAudioMixerOutputPin.DeliverNewSegment(Start, Stop: TReferenceTime; Rate: double): HRESULT;
begin
  // Make sure that we have an output FQueue
  if (FOutputQueue = nil) then
  begin
    Result := NOERROR;
    exit;
  end;

  FOutputQueue.NewSegment(Start, Stop, Rate);
  Result := NOERROR;
end;

function TAudioMixerOutputPin.GetRequest: TThreadCommand;
begin
  Result := TThreadCommand(FThread.GetRequest);
end;

function TAudioMixerOutputPin.CheckRequest(var Com: TThreadCommand): boolean;
begin
  Result := FThread.CheckRequest(@Com);
end;

// When this returns the thread exits
// Return codes > 0 indicate an error occured
function TAudioMixerOutputPin.ThreadProc: DWORD;
var
  com, cmd: TThreadCommand;
begin
  repeat
	  com := GetRequest;
  	if (com <> CMD_INIT) then
    begin
    {$IFDEF DEBUG}
	    DbgLog(self, 'Thread expected init command');
    {$ENDIF}
	    FThread.Reply(DWORD(E_UNEXPECTED));
	  end;
  until (com = CMD_INIT);
  {$IFDEF DEBUG}
    DbgLog(self, 'Worker thread initializing');
  {$ENDIF}

  Result := OnThreadCreate; // perform set up tasks
  if FAILED(Result) then
  begin
  {$IFDEF DEBUG}
    DbgLog(Self, 'OnThreadCreate failed. Aborting thread.');
  {$ENDIF}
    OnThreadDestroy();
    FThread.Reply(Result);	// send failed return code from OnThreadCreate
    Result := 1;
    Exit;
  end;

  // Initialisation suceeded
  FThread.Reply(NOERROR);

  repeat
    cmd := GetRequest;
    // nev: changed 02/17/04
    // "repeat..until false" ensures, that if cmd = CMD_RUN
    // the next executing block will be CMD_PAUSE handler block.
    // This corresponds to the original C "switch" functionality
    repeat
      case cmd of
        CMD_EXIT, CMD_STOP:
          begin
            FThread.Reply(NOERROR);
            Break;
          end;
        CMD_RUN:
          begin
          {$IFDEF DEBUG}
            DbgLog(Self, 'CMD_RUN received before a CMD_PAUSE???');
          {$ENDIF}
            // !!! fall through???
            cmd := CMD_PAUSE;
          end;
        CMD_PAUSE:
          begin
            FThread.Reply(NOERROR);
            DoBufferProcessingLoop;
            Break;
          end;
      else
      {$IFDEF DEBUG}
        DbgLog(self, format('Unknown command %d received!', [Integer(cmd)]));
      {$ENDIF}
        FThread.Reply(DWORD(E_NOTIMPL));
        Break;
      end;
    until False;
  until (cmd = CMD_EXIT);

  Result := OnThreadDestroy;	// tidy up.
  if FAILED(Result) then
  begin
  {$IFDEF DEBUG}
    DbgLog(self, 'OnThreadDestroy failed. Exiting thread.');
  {$ENDIF}
    Result := 1;
    Exit;
  end;
{$IFDEF DEBUG}
  DbgLog(Self, 'worker thread exiting');
{$ENDIF}
  Result := 0;
end;

// Grabs a buffer and calls the users processing function.
// Overridable, so that different delivery styles can be catered for.
function TAudioMixerOutputPin.DoBufferProcessingLoop: HRESULT;
var
  Com: TThreadCommand;
//  WaitHandles: array[0..1] of THandle;
  WaitResult: DWORD;

  AudioSample: TAudioSample;
begin

  OnThreadStartPlay;
  repeat
//    WaitHandles[0] := FEventCanDeliver.Handle;
//    WaitHandles[1] := FEventAbort.Handle;

	  while not CheckRequest(Com) do
    begin
      // let's wait and see what happens
//      WaitResult := WaitForMultipleObjects(2, @WaitHandles, False, 20);
      WaitResult := WaitForSingleObject(FEventCanDeliver.Handle, 20);

      // abort ?
//      if (FEventAbort.Check) then
//      begin
//        Result := -2;
//        exit;
//      end;

      if (WaitResult = WAIT_TIMEOUT) then //or (GetTime > EndTime) then
      begin
        Result := -1;
        Continue;
      end;

      if (WaitResult = WAIT_OBJECT_0) then
      begin
        AudioMixer.FSamplesLock.Lock;
        try
          if (AudioSamples.Count > 0) then
          begin
            AudioSample := AudioSamples[0];
            try
              OutPutSample(AudioSample);
            finally
              AudioSamples.Delete(0);
            end;
          end;

          // nothing to do - wait for some more packets
          if AudioSamples.Count <= 0 then
            FEventCanDeliver.Reset;
        finally
          AudioMixer.FSamplesLock.UnLock;
        end;
      end;
    end;

    // For all commands sent to us there must be a Reply call!

	  if ((Com = CMD_RUN) or (Com = CMD_PAUSE)) then
	    FThread.Reply(NOERROR)
    else if (Com <> CMD_STOP) then
    begin
      Fthread.Reply(DWORD(E_UNEXPECTED));
    {$IFDEF DEBUG}
      DbgLog('Unexpected command!!!');
    {$ENDIF}
    end
  until (Com = CMD_STOP);
  Result := S_FALSE;
end;

function TAudioMixerOutputPin.FillBuffer(AData: Pointer; ABuffer: PInt64): HRESULT;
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
  if not Assigned(AData) then exit;
  if not Assigned(ABuffer) then exit;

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

function TAudioMixerOutputPin.OutPutSample(AAudioSample: TAudioSample): HRESULT;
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
begin
  Result := S_FALSE;
  if not IsConnected then exit;

  HR := E_FAIL;
  repeat
    // Allocate output sample
    HR := GetDeliveryBuffer(Sample, nil, nil, 0);
    if Failed(HR) then
    begin
  //  WriteLog('GetDeliveryBuffer Failed');
      Sleep(1);
  //    continue;
      Result := E_FAIL;
      exit;
    end;
  until (HR = S_OK);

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
      Sample.SetDiscontinuity(FFirstDelivered);
//      Sample.GetTime(Start, Stop);

  // Timestamps
//  if (FTime <> -1) then
  begin
    Stop := FTime + Trunc(FBufferSamples * (10000000 / PWfx^.nSamplesPerSec));
    Sample.SetTime(@FTime, @Stop);
//    Sample.SetMediaTime(@FTime, @Stop);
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
  if not Assigned(Data) then
  begin
//  WriteLog('Assigned(Data) Failed');
    exit;
  end;
  if Failed(FillBuffer(Data, AAudioSample.Buffer)) then
  begin
//  WriteLog('OutPutBuffer Failed');
    exit;
  end;

  // Deliver sample
  Result := Deliver(Sample);
//  if Failed(Result) then
//  WriteLog('Deliver Failed');
//      Sample := nil;
  FFirstDelivered := False;
end;

{procedure TAudioMixerOutputPin.SetAbort(AAbort: Boolean);
begin
	if (AAbort) then
		FEventAbort.SetEv
	else
		FEventAbort.Reset;
end; }

procedure TAudioMixerOutputPin.Reset;
begin
  FTime := 0;
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);
end;

procedure TAudioMixerOutputPin.ClearAudioSamples;
begin
  FAudioSamples.Clear;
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
      if Assigned(A) then A.Free;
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
    if Assigned(A) then A.Free;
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
  FAudioMixer := Filter;
//  index := 0;

  FObjectLock := TBCCritSec.Create;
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
  FIsEOS := False;
end;

destructor TAudioMixerInputPin.Destroy;
begin
  if Assigned(FAudioSampleBuffer) then
    CoTaskMemFree(FAudioSampleBuffer);
//    FreeMem(FAudioSampleBuffer);

  FAudioSamples.Clear;
  FAudioSamples.Free;
  FObjectLock.Free;
  inherited Destroy;
end;

function TAudioMixerInputPin.GetIndex: Integer;
begin
  Result := AudioMixer.InPins.IndexOf(Self);
end;

function TAudioMixerInputPin.NonDelegatingAddRef: Integer;
begin
//  Result := inherited NonDelegatingAddRef;

  ASSERT(InterlockedIncrement(FRefCount) > 0);
  Result := FRefCount;
end;

function TAudioMixerInputPin.NonDelegatingRelease: Integer;
var
  DefaultCount: Integer;
  I: Integer;
begin
//  Result := inherited NonDelegatingRelease;

  InterlockedDecrement(FRefCount);
  ASSERT(FRefCount >= 0);

  if (FRefCount <= 1) then
  begin
    DefaultCount := 2; // default forces pin deletion
    if (FRefCount = 1) then
    begin
      // Walk the list of pins, looking for count of free pins
      DefaultCount := AudioMixer.InPins.Count - AudioMixer.GetConnectedInPinCount;
    end;

    // If there are two free pins, delete this one.
    // NOTE: normall
    if (DefaultCount >= 2) then
    begin
      FRefCount := 0;
      Result := FRefCount;
      AudioMixer.DeleteInPin(Self);
      exit;
    end;
  end;

  Result := FRefCount;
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
    ASSERT(AudioMixer.OutPins.Count > 0);
    if ((not IsConnected) or (AudioMixer.GetConnectedOutPinCount <= 0)) then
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
    if (Index = 0) then
    begin
      for I := 0 to AudioMixer.OutPins.Count - 1 do
      begin
        OutPin := AudioMixer.OutPins[I];
        if (OutPin <> nil) and (OutPin.IsConnected) then
        begin
          Result := OutPin.DeliverBeginFlush;
          if Failed(Result) then break;
        end;
      end;
    end;
  finally
    FLock.UnLock;
  end;

{  AudioMixer.FSamplesLock.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(AudioMixer.OutPins.Count > 0);
    if ((not IsConnected) or (AudioMixer.GetConnectedOutPinCount <= 0)) then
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
    AudioMixer.FSamplesLock.Unlock;
  end;
	Result :=  NOERROR;  }

{	Result := inherited BeginFlush;
	if Failed(Result) then exit;

	// nothing more so far....
	Result :=  NOERROR; }
end;

function TAudioMixerInputPin.EndFlush: HRESULT;
var
  I: Integer;
  OutPin: TAudioMixerOutputPin;
begin
  FLock.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(AudioMixer.OutPins.Count > 0);
    if ((not IsConnected) or (AudioMixer.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    if (Index = 0) then
    begin
      for I := 0 to AudioMixer.OutPins.Count - 1 do
      begin
        OutPin := AudioMixer.OutPins[I];
        if (OutPin <> nil) and (OutPin.IsConnected) then
        begin
          Result := OutPin.DeliverEndFlush;
          if Failed(Result) then break;

          AudioMixer.FSamplesLock.Lock;
          try
            OutPin.ClearAudioSamples;
            Outpin.Reset;
          finally
            AudioMixer.FSamplesLock.UnLock;
          end;
        end;
      end;
    end;

    AudioMixer.FSamplesLock.Lock;
    try
      ClearAudioSamples;
      Reset;
      if (FStream <> nil) then FStream.Flush;
    finally
      AudioMixer.FSamplesLock.UnLock;
    end;

    Result := inherited EndFlush;
	  if Failed(Result) then exit;
  finally
    FLock.UnLock;
  end;

{  AudioMixer.FSamplesLock.Lock;
  try
    //  Are we actually doing anything?
    ASSERT(AudioMixer.OutPins.Count > 0);
    if ((not IsConnected) or (AudioMixer.GetConnectedOutPinCount <= 0)) then
    begin
      result := VFW_E_NOT_CONNECTED;
      exit;
    end;

    Result := inherited EndFlush;
  finally
    AudioMixer.FSamplesLock.UnLock;
  end;
	Result :=  NOERROR; }

{	Result := inherited EndFlush;
 	if Failed(Result) then exit;

	// nothing more so far....
	Result :=  NOERROR; }
end;

function TAudioMixerInputPin.EndOfStream: HRESULT;
begin
  Result := AudioMixer.EndOfStream(Self);
end;

function TAudioMixerInputPin.Receive(pSample: IMediaSample): HRESULT;
var
  ConnectedPin: IPin;
  ConnectedMT: TAMMediaType;
  PWfxIn, PWfxInput, PWfxFirst: PWaveFormatEx;
begin
  if (FFirstRecevied) then
  begin
    ConnectedTo(ConnectedPin);
    if (ConnectedPin <> nil) then
    begin
      ConnectedPin.ConnectionMediaType(ConnectedMT);
      if (ConnectedMT.cbFormat <> AMMediaType^.cbFormat) then
      begin
        AMMediaType^.cbFormat := ConnectedMT.cbFormat;
        if (index = 0) and
           (AudioMixer.FFirstInputMediaType <> nil) then
          AudioMixer.FFirstInputMediaType^.cbFormat := AMMediaType^.cbFormat;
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
               (AudioMixer.FFirstInputMediaType <> nil) and (AudioMixer.FFirstInputMediaType^.pbFormat <> nil) then
            begin
              PWfxFirst := AudioMixer.FFirstInputMediaType^.pbFormat;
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

	Result := AudioMixer.ReceivePacket(Self, pSample);
	if Failed(Result) then exit;

	// nothing more so far....
	Result :=  NOERROR;
end;

function TAudioMixerInputPin.CheckMediaType(mtIn: PAMMediaType): HRESULT;
begin
	Result := AudioMixer.CheckInputType(Self, mtIn);
end;

function TAudioMixerInputPin.SetMediaType(mt: PAMMediaType): HRESULT;
begin
	Result := inherited SetMediaType(mt);
	if Failed(Result) then exit;
	Result := AudioMixer.SetInputType(Self, mt);
end;

function TAudioMixerInputPin.CompleteConnect(ReceivePin: IPin): HRESULT;
begin
	Result := inherited CompleteConnect(ReceivePin);
	if Failed(Result) then exit;

	// if all input InPins are connected, the FAudioMixer will add a new pin
	Result := AudioMixer.CompleteInputConnect(Self, ReceivePin);
end;

function TAudioMixerInputPin.BreakConnect: HRESULT;
begin
	Result := inherited BreakConnect;
	if Failed(Result) then exit;

	// let the FAudioMixer know
	Result := AudioMixer.BreakInputConnect(Self);
end;

function TAudioMixerInputPin.GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT;
begin
	// forward to FAudioMixer class
	Result := AudioMixer.GetInputMediaType(Position, MediaType);
end;

function TAudioMixerInputPin.IsEOS: Boolean;
begin
  Result := FIsEOS;
end;

procedure TAudioMixerInputPin.Reset;
begin
  FBufferPos := 0;
	ZeroMemory(FAudioSampleBuffer, MAX_BUFFER_SIZE);
end;

procedure TAudioMixerInputPin.ClearAudioSamples;
begin
  FAudioSamples.Clear;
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
      if Assigned(A) then A.Free;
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
    if Assigned(A) then A.Free;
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
  FThread := TMixerThread.Create;
  FThread.FFilter := Self;

//  FLock := TBCCritSec.Create;
  FLock := TBCCritSec.Create;
  FSamplesLock := TBCCritSec.Create;

  inherited Create(ObjectName, Unk, FLock, clsid);

  FPosPassThru := nil;
  FPosition    := nil;

	FAbort := False;
	FStreaming := False;
	FIsEOS := False;

	FBytesWritten := 0;

  FFirstInputMediaType := nil;
  FInPinNextNo  := 0;
  FOutPinNextNo := 0;


  FInterleaver := TInterleaver.Create;

  FInPins := TAudioMixerInputPinList.Create;
  AddInPin;

  FOutPins := TAudioMixerOutputPinList.Create;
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
    FPosPassThru := nil;
    FPosition    := nil;
  end;

  FThread.Free;

	// delete all InPins we might have
//	if Assigned(output) then
//		FreeAndNil(output);

  FInterleaver.Free;

	RemoveInPins;
  FInPins.Free;

	RemoveOutPins;
  FOutPins.Free;

  if Assigned(FFirstInputMediaType) then
  begin
    FreeMediaType(FFirstInputMediaType);
    FFirstInputMediaType := nil;
  end;

  // already tbcbasefilter free
//  FLock.Free;
  FSamplesLock.Free;

  inherited Destroy;
end;

function TAudioMixer.SetMatrix(PinNum: Integer; Matrix: TAudioSampleMatrix): HRESULT;
var
  InPin: TAudioMixerInputPin;
begin
  if (PinNum < 0) or (PinNum >= FInPins.Count) then
  begin
    Result := E_FAIL;
    exit;
  end;

  InPin := FInPins[PinNum];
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

  if (PinNum < 0) or (PinNum >= FInPins.Count) then
  begin
    Result := E_FAIL;
    exit;
  end;

  InPin := FInPins[PinNum];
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

function TAudioMixer.GetPages(out pages: TCAGUID): HResult;
begin
    Pages.cElems := 1;
    Pages.pElems := CoTaskMemAlloc(sizeof(TGUID));
    if (Pages.pElems = nil) then
      begin
        result := E_OUTOFMEMORY;
        exit;
      end;
   Pages.pElems^[0] := CLSID_AudioMixerPropertyPage;
   result := NOERROR;
end;

function TAudioMixer.GetPinCount: Integer;
begin
  FLock.Lock;
  try
    Result := FInPins.Count + FOutPins.Count;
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
    if (n < FOutPins.Count) then
    begin
      Result := FOutPins[n];
      exit;
    end;
    Dec(n, FOutPins.Count);

    // input InPins
    if (n < 0) or (n >= FInPins.Count) then
    begin
      Result := nil;
      exit;
    end;
    Result := FInPins[n];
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

  if (FInPins.Count = MAX_INPIN_COUNT) then
  begin
    Result := -1;
    exit;
  end;

	HR := NOERROR;
	pin := TAudioMixerInputPin.Create('Mixer InPin', Self, HR, name);

	if not Assigned(pin) then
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
	FInPins.Add(Pin);
	Inc(FInPinNextNo);

	Result := 0;
end;

function TAudioMixer.DeleteInPin(pin: TAudioMixerInputPin): Integer;
begin
  if (pin = nil) then exit;

	FInPins.Remove(Pin);
	IncrementPinVersion;
//  Pin.Free;
end;

function TAudioMixer.RemoveInPins: Integer;
var
  I: Integer;
begin
	// delete all input InPins
	for I := FInPins.Count - 1 downto 0 do
    DeleteInPin(FInPins[I]);

	FInPins.clear();

	Result := 0;
end;

function TAudioMixer.CreateOutPin(var pin: TAudioMixerOutputPin; name: string): Integer;
var
  HR: HRESULT;
begin
	// the derived class migh need to override this method
	// to provide custom OutPins

//	if (!pin) return -1;

  if (FOutPins.Count = MAX_OUTPIN_COUNT) then
  begin
    Result := -1;
    exit;
  end;

	HR := NOERROR;
	pin := TAudioMixerOutputPin.Create('Mixer OutPin', Self, HR, name);

	if not Assigned(pin) then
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
//	Pin.index := FOutPins.Count;
	FOutPins.Add(Pin);
	Inc(FOutPinNextNo);

	Result := 0;
end;

function TAudioMixer.DeleteOutPin(pin: TAudioMixerOutputPin): Integer;
begin
  if (pin = nil) then exit;

	FOutPins.Remove(Pin);
	IncrementPinVersion;
//  Pin.Free;
end;

function TAudioMixer.RemoveOutPins: Integer;
var
  I: Integer;
begin
	// delete all input OutPins
	for I := FOutPins.Count - 1 downto 0 do
    DeleteOutPin(FOutPins[I]);

	FOutPins.clear();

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
      if Assigned(FFirstInputMediaType) then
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
    Result := ReceivePin.QueryInterface(IStream, FOutStream);
    if Failed(Result) then Result := E_FAIL
    else Result := NOERROR;

	  // if all OutPins are connected, we should add a new one
    if (AllConnectedOutPin) then
      AddOutPin;

	  Result := NOERROR;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.BreakOutputConnect: HRESULT;
begin
  FLock.Lock;
  try
    // get rid of the writer obejct
    FOutStream := nil;
    Result := NOERROR;
  finally
    FLock.UnLock;
  end;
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

  if not Assigned(FFirstInputMediaType) then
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
{  if PWfx^.wFormatTag = WAVE_FORMAT_EXTENSIBLE then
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
  else }
  begin
    with PWfx^ do
    begin
      wFormatTag := WAVE_FORMAT_PCM;
      nChannels := 2;
      nSamplesPerSec := 48000;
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
    if IsEqualGUID(pmt^.majortype, FFirstInputMediaType^.majortype)  and
       IsEqualGUID(pmt^.subtype, FFirstInputMediaType^.subtype) and
       IsEqualGUID(pmt^.formattype, FFirstInputMediaType^.formattype) {and
       (pmt^.cbFormat = FFirstInputMediaType^.cbFormat) and
       ((pmt^.cbFormat = 0) or
        CompareMem(pmt^.pbFormat, FFirstInputMediaType^.pbFormat, pmt^.cbFormat))} then Result := NOERROR;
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

  ASSERT(Actual.cBuffers = 3);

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

	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (FInPins.Count = 0) then exit;

	for I := 0 to FInPins.Count - 1 do
  begin
		if not (FInPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
end;

function TAudioMixer.AllDisconnectedInPin: Boolean;
var
  I: Integer;
begin
  Result := True;

	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (FInPins.Count = 0) then exit;

	for I := 0 to FInPins.Count - 1 do
  begin
		if (FInPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
end;

function TAudioMixer.GetConnectedInPinCount: Integer;
var
  I: Integer;
begin
  Result := 0;

  // if we don't have any InPins, we behave like all of them are connected
  // = we should create a new one
  if (FInPins.Count = 0) then exit;

  for I := 0 to FInPins.Count - 1 do
  begin
    if (FInPins[I].IsConnected) then Inc(Result);
  end;
end;

function TAudioMixer.GetReceiveInPinCount: Integer;
var
  I: Integer;
begin
  Result := 0;

  // if we don't have any InPins, we behave like all of them are connected
  // = we should create a new one
  if (FInPins.Count = 0) then exit;

  for I := 0 to FInPins.Count - 1 do
  begin
    if (FInPins[I].IsConnected) and
       (not FInPins[I].IsEOS) then Inc(Result);
  end;
end;

function TAudioMixer.AllConnectedOutPin: Boolean;
var
  I: Integer;
begin
  Result := True;

	// if we don't have any InPins, we behave like all of them are connected
	// = we should create a new one
	if (FOutPins.Count = 0) then exit;

	for I := 0 to FOutPins.Count - 1 do
  begin
		if not (FOutPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
end;

function TAudioMixer.AllDisconnectedOutPin: Boolean;
var
  I: Integer;
begin
  Result := True;

	// if we don't have any OutPins, we behave like all of them are connected
	// = we should create a new one
	if (FOutPins.Count = 0) then exit;

	for I := 0 to FOutPins.Count - 1 do
  begin
		if (FOutPins[I].IsConnected) then
    begin
      Result := False;
      break;
    end;
	end;
end;

function TAudioMixer.GetConnectedOutPinCount: Integer;
var
  I: Integer;
begin
  Result := 0;

	// if we don't have any OutPins, we behave like all of them are connected
	// = we should create a new one
	if (FOutPins.Count = 0) then exit;

	for I := 0 to FOutPins.Count - 1 do
  begin
		if (FOutPins[I].IsConnected) then Inc(Result);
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
begin
  Result := 0;
  if ProcAudioSample(packet, inpin) > 0 then
  begin
    while GetConnectedInPinCount = GetHasAudioSampleInPinCount do
    begin
      if Succeeded(Mixing) then
      begin
      end;
    end;
  end;
        OutPutSample;

	// to be overriden
	Result := 0;
end;

function TAudioMixer.Init: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_INIT));
end;

function TAudioMixer.Exit_: HRESULT;
begin
  Result := FThread.CallWorker(Ord(CMD_EXIT));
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
    FInterleaver.SetAbort(True);
    FAbort := True;

    Result := inherited Stop;
    if Failed(Result) then exit;

    // cancel the muxing thread
    if (FThread.ThreadExists) then
    begin
      Result := FThread.CallWorker(Cardinal(CMD_STOP));
      if Failed(Result) then Exit;

      Result := Exit_;
      if Failed(Result) then Exit;

      FThread.Close;
    end;

    StopStreaming;

    FIsEOS := False;
    Result := NOERROR;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.Pause: HRESULT;
var
  OldState: TFilterState;
  I: Integer;
  OutPin: TAudioMixerOutputPin;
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
    FInterleaver.SetAbort(False);
    FAbort := False;

    // Has our input pin been connected
    if (AllDisconnectedInPin) then
    begin
      Result := NOERROR;
      exit;
    end;

    // Pause the base filter class
    Result := inherited Pause;
    if Failed(Result) then exit;

    // Has our input pin been connected
    if (AllDisconnectedOutPin) then
    begin
      Result := NOERROR;
      exit;
    end;

    if (OldState = State_Stopped) then
    begin
      StartStreaming;
    end;

    if (OldState = State_Stopped) then
    begin
//      StartStreaming;

      // start the mixing thread
      if (not FThread.ThreadExists) then
      begin
        // start the thread
        if not FThread.Create_ then
        begin
          Result := E_FAIL;
          Exit;
        end;

        Result := Init;
        if Failed(Result) then Exit;

        Result := FThread.CallWorker(Cardinal(CMD_PAUSE));
        if Failed(Result) then Exit;
      end;
    end
    else if (OldState = State_Running) then
    begin
      // setposition on playing - stop the mixing thread
      if (FThread.ThreadExists) then
      begin
        Result := FThread.CallWorker(Cardinal(CMD_STOP));
        if Failed(Result) then Exit;
      end;

      for I := 0 to FOutPins.Count - 1 do
      begin
        OutPin := FOutPins[I];
        if (OutPin <> nil) and (OutPin.IsConnected) and
           (OutPin.FThread.ThreadExists) then
        begin
          Result := OutPin.Stop;
          if Failed(Result) then Exit;
        end;
      end;
    end;

    Result := NOERROR;
  finally
    FLock.UnLock;
  end;
end;

function TAudioMixer.Run(tStart: TReferenceTime): HRESULT;
var
  OldState: TFilterState;
  I: Integer;
  OutPin: TAudioMixerOutputPin;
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

    if (OldState = State_Paused) then
    begin
      // setposition on playing - start the mixing thread
      if (FThread.ThreadExists) and (FThread.GetRequestParam = Cardinal(CMD_STOP)) then
      begin
        Result := FThread.CallWorker(Cardinal(CMD_RUN));
        if Failed(Result) then Exit;
      end;

      for I := 0 to FOutPins.Count - 1 do
      begin
        OutPin := FOutPins[I];
        if (OutPin <> nil) and (OutPin.IsConnected) and
           (OutPin.FThread.ThreadExists) and (OutPin.FThread.GetRequestParam = Cardinal(CMD_STOP))  then
        begin
          Result := OutPin.Run;
          if Failed(Result) then Exit;
        end;
      end;
    end;

    Result := NOERROR;
  finally
    FLock.UnLock;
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
  for I := 0 to FInPins.Count - 1 do
  begin
		Pin := FInPins[i];

		// by default there is no stream associated with the pin
		Pin.Stream := nil;

		if (Pin.IsConnected) then
    begin
			Stream := nil;
			mt := Pin.CurrentMediaType;

			// apped the new stream
			Stream := FInterleaver.AddStream;
			if Assigned(Stream) then
      begin
				Pin.Stream := Stream;
				Pin.Stream.Active := (not Pin.FIsEOS);
				Pin.Stream.Data   := Pin;	// associate it with the pin

				// ask the derived class if this stream should be interleaved
				Pin.Stream.IsInterleaved := IsInterleaved(mt);
      end;

      Pin.FFirstRecevied := True;
    end;
	end;

  FStreaming := True;

	// reset the output byte counter
	FBytesWritten := 0;

	// and then let the derived class do something about it
	OnStartStreaming;
end;

procedure TAudioMixer.StopStreaming;
var
  I: Integer;
  Pin: TAudioMixerInputPin;
begin
  FStreaming := False;

	// let the derived class know
	OnStopStreaming;

	// and remove all streams from the interleaver
	FInterleaver.Clear;
  for I := 0 to FInPins.Count - 1 do
  begin
		Pin := FInPins[i];
    Pin.ClearAudioSamples;
    Pin.Reset;
		Pin.Stream := nil;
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
	if not Assigned(pin.stream) then
  begin
    Result := -1;
    exit;
  end;

	// now try to make an interleaver-packet out of it
  WaitHandles[0] := pin.stream.EventCanWrite.Handle;
  WaitHandles[1] := FInterleaver.EventAbort.Handle;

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
		if (FAbort) then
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

	Result := FInterleaver.GetPacket(Packet, pin.Stream.Index);
{	if not Assigned(packet) then
  begin
    Result := -1;
    exit;
	end; }
	if (Result < 0) then exit;

	// load the packet and interleave it
	Packet.LoadFrom(sample);

	// not enough memory ?
	if not Assigned(packet.DataBuf) then
  begin
    Packet.Free;
    Result := -1;
    exit;
	end;

	// bye bye
	Result := FInterleaver.Write(Packet);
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
	if not Assigned(pin.stream) then
  begin
    Result := -1;
    exit;
  end;

  WaitHandles[0] := pin.stream.EventCanWrite.Handle;
  WaitHandles[1] := FInterleaver.EventAbort.Handle;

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
		if (FAbort) then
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

	Result := FInterleaver.GetPacket(Packet, pin.Stream.Index);
	if (Result < 0) then
  begin
    Result := -1;
    exit;
  end;

	// END OF STREAM
	Packet.FIsEOS := True;
	Result := FInterleaver.Write(Packet);
	if (Result < 0) then
  begin
    Packet.Free;
    Result := -1;
    exit;
	end;
//	Result := 0;
end;

function TAudioMixer.OnThreadCreate: HRESULT;
begin
  Result := NOERROR;
end;

function TAudioMixer.OnThreadDestroy: HRESULT;
begin
  Result := NOERROR;
end;

function TAudioMixer.OnThreadStartPlay: HRESULT;
begin
  Result := NOERROR;
end;

function TAudioMixer.GetRequest: TThreadCommand;
begin
  Result := TThreadCommand(FThread.GetRequest);
end;

function TAudioMixer.CheckRequest(var Com: TThreadCommand): boolean;
begin
  Result := FThread.CheckRequest(@Com);
end;

function TAudioMixer.ThreadProc: DWORD;
var
  Com: TThreadCommand;
  Done: Boolean;
	Packet: TInterPacket;
  Ret: Integer;
  Stream: TInterStream;
  Inpin: TAudioMixerInputPin;
  Outpin: TAudioMixerOutputPin;
  I: Integer;
begin
  repeat
	  com := GetRequest;
  	if (com <> CMD_INIT) then
    begin
    {$IFDEF DEBUG}
	    DbgLog(self, 'Thread expected init command');
    {$ENDIF}
	    FThread.Reply(DWORD(E_UNEXPECTED));
	  end;
  until (com = CMD_INIT);
  {$IFDEF DEBUG}
    DbgLog(self, 'Worker thread initializing');
  {$ENDIF}

  Result := OnThreadCreate; // perform set up tasks
  if FAILED(Result) then
  begin
  {$IFDEF DEBUG}
    DbgLog(Self, 'OnThreadCreate failed. Aborting thread.');
  {$ENDIF}
    OnThreadDestroy();
    FThread.Reply(Result);	// send failed return code from OnThreadCreate
    Result := 1;
    Exit;
  end;

  // Initialisation suceeded
  FThread.Reply(NOERROR);

	repeat
		Com := GetRequest;
    repeat
      case Com of
        CMD_EXIT, CMD_STOP:
        begin
          FThread.Reply(NOERROR);
          Break;
        end;
        CMD_RUN:
        begin
          {$IFDEF DEBUG}
            DbgLog(Self, 'CMD_RUN received before a CMD_PAUSE???');
          {$ENDIF}
            // !!! fall through???
            Com := CMD_PAUSE;
        end;
        CMD_PAUSE:
        begin
          FThread.Reply(NOERROR);

          //**************************************************************
          //**
          //**	Mixing thread
          //**
          //**************************************************************

          OnThreadStartPlay;
          Done := False;
          while not (Done) and not (CheckRequest(Com)) do
          begin
            Packet := nil;

            {
              0  - success
              -1 - timeout
              -2 - abort
              -3 - EOS
            }

            Ret := FInterleaver.Read(Packet, 40);
            case Ret of
              -2:
              begin
                Done := True; // we're being aborted
              end;
              -3:
              begin
                if AllDisconnectedOutPin then
                begin
                  // yell as much as we can - we're done
  								NotifyEvent(EC_COMPLETE, 0, 0);
                end
                else
                begin
                  for I := 0 to FOutPins.Count - 1 do
                    if Assigned(FOutPins[I]) and (FOutPins[I].IsConnected) then
                      FOutPins[I].DeliverEndOfStream;

                  for I := 0 to FInPins.Count - 1 do
                    if Assigned(FInPins[I]) and (FInPins[I].IsConnected) and
                       (FInPins[I].Stream <> nil) and (not FInPins[I].Stream.Active) then
                    begin
                      // yell as much as we can - we're done
                      NotifyEvent(EC_COMPLETE, 0, 0);
                      break;
                    end;
                end;
                Done := True;
                FIsEOS := True;

  {							if Assigned(FOutPins[0]) and (FOutPins[0].IsConnected) then
                begin
                  FOutPins[0].DeliverEndOfStream;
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
                Stream := FInterleaver.Streams[Packet.StreamNo];
                Inpin := TAudioMixerInputPin(Stream.Data);

                OnMuxPacket(Packet, Inpin);
              end;
            end;

            // get rid of the packet
            if Assigned(Packet) then
            begin
              FInterleaver.FQueueLock.Lock;
              try
                Packet.Free;
              finally
                FInterleaver.FQueueLock.UnLock;
              end;
            end;

          end;
          break;
        end;
        else
        {$IFDEF DEBUG}
          DbgLog(self, format('Unknown command %d received!', [Integer(Com)]));
        {$ENDIF}
          FThread.Reply(DWORD(E_NOTIMPL));
          Break;
      end;
    until False;
  until (Com = CMD_EXIT);

  Result := OnThreadDestroy;	// tidy up.
  if FAILED(Result) then
  begin
  {$IFDEF DEBUG}
    DbgLog(self, 'OnThreadDestroy failed. Exiting thread.');
  {$ENDIF}
    Result := 1;
    Exit;
  end;
{$IFDEF DEBUG}
  DbgLog(Self, 'worker thread exiting');
{$ENDIF}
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
	if not Assigned(FOutStream) then exit;
	if (size <= 0) then exit;

	// int64 position
//	Pos.QuadPart := FBytesWritten;
	Pos := FBytesWritten;

	// seek there
	HR := FOutStream.Seek(Pos, STREAM_SEEK_SET, LibNewPosition);
	if Failed(HR) then exit;

  Inc(FBytesWritten, size);

	// and write the data
	HR := FOutStream.Write(data, size, nil);
	if Failed(HR) then exit;

	Result := 0;
end;

function TAudioMixer.GetHasAudioSampleInPinCount: Integer;
var
  I: Integer;
begin
  FSamplesLock.Lock;
  try
    Result := 0;

    if (FInPins.Count = 0) then exit;

    for I := 0 to FInPins.Count - 1 do
    begin
      if (FInPins[I].IsConnected) and
         ((FInPins[I].AudioSamples.Count > 0) or
          (FInPins[I].IsEOS)) then Inc(Result);
    end;
  finally
    FSamplesLock.UnLock;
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
//  FSamplesLock.Lock;
  try
  Result := 0;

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
//  FSamplesLock.UnLock;
  end;
end;

function TAudioMixer.ProcAudioSample(packet: TInterPacket; inpin: TAudioMixerInputPin): Integer;
var
  I, J: Integer;
  PWfx: PWaveFormatEx;
  FillSize: Integer;
  Start, Stop: TReferenceTime;

  AudioSample: TAudioSample;

  DataBuf: PByte;
  DataSize: Integer;

  A, B: PInt64;
begin
  Result := 0;
  PWfx := inpin.AMMediaType^.pbFormat;
  Start := packet.FStart;
  if packet = nil then exit;
  if packet.DataBuf = nil then exit;

  DataBuf := packet.DataBuf;
  DataSize := packet.DataSize;
//  Data := CoTaskMemAlloc(DataSize);
//  CopyMemory(Data, packet.Data, DataSize);
  while DataSize > 0 do
  begin
    FillSize := FillAudioSample(DataBuf, DataSize, inpin);
    Inc(DataBuf, FillSize);
    Dec(DataSize, FillSize);

    if inpin.FBufferPos = inpin.FBufferSamples then
    begin
      FSamplesLock.Lock;
      try
        Stop := Start + Trunc(inpin.FBufferSamples * (10000000 / PWfx^.nSamplesPerSec));

        AudioSample := TAudioSample.Create;
        AudioSample.Start := Start;
        AudioSample.Stop  := Stop;
//        GetMem(AudioSample.Buffer, MAX_BUFFER_SIZE);
{  if Assigned(AudioSample.Buffer) then
    CoTaskMemFree(AudioSample.Buffer);
        FreeAndNil(AudioSample); }
//    FOutPins[0].FStartTime := Start;
//    FOutPins[0].FStopTime := Stop;


//        Move(inpin.FAudioSampleBuffer^, AudioSample.Buffer^, MAX_BUFFER_SIZE);
        CopyMemory(AudioSample.Buffer, inpin.FAudioSampleBuffer, MAX_BUFFER_SIZE);
        inpin.AudioSamples.Add(AudioSample);
        inpin.FBufferPos := 0;
        Start := Stop;

        Inc(Result);
      finally
      FSamplesLock.UnLock;
      end;
    end;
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
  InSample, OutSample: TAudioSample;
  OutBuffer: PInt64;

  SampleRatio: Double;
begin
  FSamplesLock.Lock;
  try
    Result := S_FALSE;
    if GetConnectedInPinCount <> GetHasAudioSampleInPinCount then exit;

    for NOut := 0 to FOutPins.Count - 1 do
    begin
      OutPin := FOutPins[NOut];
      if not Assigned(OutPin) or not (OutPin.IsConnected) then Continue;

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

      OutSample := TAudioSample.Create;
      OutBuffer := OutSample.Buffer;
  //    ZeroMemory(OutPin.FAudioSampleBuffer, MAX_BUFFER_SIZE);
  //    OutBuffer := OutPin.FAudioSampleBuffer;

      // 추후 matrix table 이용 해야 함
      for NOutChannel := 0 to OutChannels - 1 do
        for NSample := 0 to Outpin.FBufferSamples - 1 do
          for NIn := 0 to FInPins.Count - 1 do
          begin
            InPin := FInPins[NIn];
            if not Assigned(InPin) or not (InPin.IsConnected) then Continue;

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
          for NIn := 0 to FInPins.Count - 1 do
          begin
            InPin := FInPins[NIn];
            if not Assigned(InPin) or (not InPin.IsConnected) or (InPin.IsEOS) then Continue;

            PWfx := InPin.AMMediaType^.pbFormat;
            InChannels := PWfx^.nChannels;

            InSample := InPin.AudioSamples[0];
            if not Assigned(InSample) then Continue;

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
      OutPin.AudioSamples.Add(OutSample);
    end;

    for NIn := FInPins.Count - 1 downto 0 do
    begin
      InPin := FInPins[NIn];
      if not Assigned(InPin) then Continue;
      if not InPin.IsConnected then Continue;
//      if InPin.IsEOS then Continue;
      if InPin.AudioSamples.Count <= 0 then Continue;

  //      InPin.AudioSamples[0].Free;
        InPin.AudioSamples.Delete(0);
    end;

    Result := NOERROR;
  finally
    FSamplesLock.UnLock;
  end;
//  WriteLog('Mixing End');

end;

function TAudioMixer.OutPutSample: HRESULT;
var
  I: Integer;
begin
  FSamplesLock.Lock;
  try
    Result := S_FALSE;

    for I := 0 to FOutPins.Count - 1 do
    begin
      if Assigned(FOutPins[I]) and (FOutPins[I].IsConnected) and
         (FOutPins[i].AudioSamples.Count > 0) then
      begin
        FOutPins[I].EventCanDeliver.SetEv;// OutPutSample;
      end;
    end;

    Result := S_OK;
  finally
    FSamplesLock.UnLock;
  end;
end;

initialization
  TBCClassFactory.CreateFilter(TAudioMixer, '_1AudioMixer', CLSID_AudioMixer,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, nil);
end.
