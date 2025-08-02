unit UnitTestConsts;

interface

uses Winapi.Windows, Winapi.DirectShow9;

const
  MAX_CHANNELS = 8;

type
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

  TVUMeterCallbackFunc = procedure(Sample: TVUMeterSample); stdcall;
  PVUMeterCallbackFunc = ^TVUMeterCallbackFunc;

const
  CLSID_AudioPlayControl: TGUID = '{72793810-9680-4E1A-AD8C-1297CFA85164}';
  IID_AudioPlayControl: TGUID = '{CF130D25-4AB4-4696-8715-F4A55C79338B}';

  CLSID_AudioRecordControl: TGUID = '{1063D2B3-0EC0-4DE7-9929-7FEE27C2C245}';
  IID_AudioRecordControl: TGUID = '{481B606F-C758-473F-8D94-624EB09BA590}';

type
  IAudioPlayControl = interface(IunKnown)
  ['{CF130D25-4AB4-4696-8715-F4A55C79338B}']
    function SetAudioRenderNum(Num: Integer): HRESULT; stdcall;
    function GetAudioRenderNum(out Num: Integer): HRESULT; stdcall;
    function PlayCue(FileName: PChar): HRESULT; stdcall;
    function PlayCueWithStartTC(FileName: PChar; StartTC: PChar): HRESULT; stdcall;
    function PlayCueWithMuteTC(FileName: PChar; LimitDecibel: Integer): HRESULT; stdcall;
    function Play: HRESULT; stdcall;
    function Pause: HRESULT; stdcall;
    function Stop: HRESULT; stdcall;
    function SetPosition(TC: PChar): HRESULT; stdcall;
    function GetPosition(out TC: PChar): HRESULT; stdcall;
    function GetDuration(out TC: PChar): HRESULT; stdcall;
    function SetVUMeterPeriod(Period: Double): HRESULT; stdcall;
    function GetVUMeterPeriod(out Period: Double): HRESULT; stdcall;
    function GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT; stdcall;
    function SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT; stdcall;
  end;

  IAudioRecordControl = interface(IunKnown)
  ['{481B606F-C758-473F-8D94-624EB09BA590}']
    function SetAudioCaptureNum(Num: Integer): HRESULT; stdcall;
    function GetAudioCaptureNum(out Num: Integer): HRESULT; stdcall;
    function SetAudioCaptureProperty(Channels: Word; SamplesPerSec: Cardinal; BitsPerSample: Word): HRESULT; stdcall;
    function RecordCue(FileName: PChar): HRESULT; stdcall;
    function RecordCueWithDurationTC(FileName: PChar; DurationTC: PChar): HRESULT; stdcall;
    function Rec: HRESULT; stdcall;
    function Pause: HRESULT; stdcall;
    function Stop: HRESULT; stdcall;
    function GetPosition(out TC: PChar): HRESULT; stdcall;
    function GetDuration(out TC: PChar): HRESULT; stdcall;
    function SetVUMeterPeriod(Period: Double): HRESULT; stdcall;
    function GetVUMeterPeriod(out Period: Double): HRESULT; stdcall;
    function GetVUMeterLastSample(out Sample: TVUMeterSample): HRESULT; stdcall;
    function SetVUMeterWinMsg(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function SetVUMeterCallback(CallbackFunc: PVUMeterCallbackFunc): HRESULT; stdcall;
  end;

implementation

end.
