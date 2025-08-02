unit UnitVUMeterConsts;

interface

uses Winapi.Windows, Winapi.DirectShow9;

const
  CLSID_GMSVUMeterDecoder: TGUID = '{F4DB22E5-5632-455C-81AB-ACA756711DB3}';
  CLSID_GMSVUMeterDecoderProp: TGUID = '{013CF328-5D33-427E-947B-05F40F72FF7A}';
  IID_IGMSVUMeterDecoder: TGUID = '{0A065C8C-E33D-458A-B1CA-7EFC0895A887}';

  CLSID_GMSVUMeterRenderer: TGUID = '{BAFFAB67-85A0-4C2F-A3E3-7835F3FA7B77}';
  CLSID_GMSVUMeterRenderCallback: TGUID = '{14AD652E-E9AC-42FB-A1F5-15A4C85550A0}';
  CLSID_GMSVUMeterRenderProp: TGUID = '{4F27D5E6-097F-47AB-B379-B513357ECEEC}';
  IID_IGMSVUMeterRenderCallback: TGUID = '{CFD7FEDC-3AC5-4189-BB21-9932F59CBC62}';
  IID_IGMSVUMeterRenderer: TGUID = '{1C85C4F3-E10C-467A-8603-46D56814C0EE}';

  MEDIATYPE_VUMeter: TGUID = '{B712CC0D-178B-41C9-94C2-6A9B546999A4}';

  MAX_CHANNELS = 8;

type
  TWindowMessage = record
    hWnd : HWND;
    uMsg : UINT;
  end;
  PWindowMessage = ^TWindowMessage;

  TVULevelType = (
    vlDB,
    vlPCM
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
    function RegisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function UnregisterWinMessage(Window: LONG_PTR; Message: Longint): HRESULT; stdcall;
    function RegisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; stdcall;
    function UnregisterEvent(EventHandler: IGMSVUMeterRenderCallback): HRESULT; stdcall;
    function GetLastSample(out Sample: TVUMeterSample): HRESULT; stdcall;
  end;

implementation

end.
