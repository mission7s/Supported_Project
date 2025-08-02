unit AudioControl_TLB;

// ************************************************************************ //
// WARNING
// -------
// The types declared in this file were generated from data read from a
// Type Library. If this type library is explicitly or indirectly (via
// another type library referring to this type library) re-imported, or the
// 'Refresh' command of the Type Library Editor activated while editing the
// Type Library, the contents of this file will be regenerated and all
// manual modifications will be lost.
// ************************************************************************ //

// $Rev: 52393 $
// File generated on 2014-10-15 ¿ÀÈÄ 6:20:44 from Type Library described below.

// ************************************************************************  //
// Type Lib: D:\User Data\Projects\2013\Supported Project\Audio Control Com Server\AudioControl (1)
// LIBID: {74F996BB-84DE-4079-A73B-1964784C71B2}
// LCID: 0
// Helpfile:
// HelpString:
// DepndLst:
//   (1) v2.0 stdole, (C:\Windows\SysWOW64\stdole2.tlb)
//   (2) v4.0 StdVCL, (stdvcl40.dll)
// SYS_KIND: SYS_WIN32
// ************************************************************************ //
{$TYPEDADDRESS OFF} // Unit must be compiled without type-checked pointers.
{$WARN SYMBOL_PLATFORM OFF}
{$WRITEABLECONST ON}
{$VARPROPSETTER ON}
{$ALIGN 4}

interface

uses Winapi.Windows, System.Classes, System.Variants, System.Win.StdVCL, Vcl.Graphics, Vcl.OleServer, Winapi.ActiveX;


// *********************************************************************//
// GUIDS declared in the TypeLibrary. Following prefixes are used:
//   Type Libraries     : LIBID_xxxx
//   CoClasses          : CLASS_xxxx
//   DISPInterfaces     : DIID_xxxx
//   Non-DISP interfaces: IID_xxxx
// *********************************************************************//
const
  // TypeLibrary Major and minor versions
  AudioControlMajorVersion = 1;
  AudioControlMinorVersion = 0;

  LIBID_AudioControl: TGUID = '{74F996BB-84DE-4079-A73B-1964784C71B2}';

  IID_IAudioPlayControl: TGUID = '{1584BB15-3161-4F82-AD5C-9F5A254A31F6}';
  CLASS_AudioPlayControl: TGUID = '{EE557F6F-4F82-46BE-93B9-C2EF7D960917}';
type

// *********************************************************************//
// Forward declaration of types defined in TypeLibrary
// *********************************************************************//
  IAudioPlayControl = interface;
  IAudioPlayControlDisp = dispinterface;

// *********************************************************************//
// Declaration of CoClasses defined in Type Library
// (NOTE: Here we map each CoClass to its Default Interface)
// *********************************************************************//
  AudioPlayControl = IAudioPlayControl;


// *********************************************************************//
// Interface: IAudioPlayControl
// Flags:     (4416) Dual OleAutomation Dispatchable
// GUID:      {1584BB15-3161-4F82-AD5C-9F5A254A31F6}
// *********************************************************************//
  IAudioPlayControl = interface(IDispatch)
    ['{1584BB15-3161-4F82-AD5C-9F5A254A31F6}']
    function Get_AudioRenderNum: Integer; safecall;
    procedure Set_AudioRenderNum(Value: Integer); safecall;
    function Get_CurrentTC: WideString; safecall;
    procedure Set_CurrentTC(const Value: WideString); safecall;
    function Get_DurationTC: WideString; safecall;
    procedure PlayCue(const FileName: WideString); safecall;
    procedure PlayCueWithStartTC(const FileName: WideString; const StartTC: WideString); safecall;
    procedure PlayCueWithMuteTC(const FileName: WideString; LimitDecibel: Integer); safecall;
    procedure Play; safecall;
    procedure Pause; safecall;
    procedure Stop; safecall;
    function Get_VUMeterPeriod: Double; safecall;
    procedure Set_VUMeterPeriod(Value: Double); safecall;
    function Get_VUMeterLastSample: OleVariant; safecall;
    procedure SetVUMeterWinMsg(Window: Integer; Message: Integer); safecall;
    procedure SetVUMeterCallback(CallbackFunc: OleVariant); safecall;
    function Get_Volume: Integer; safecall;
    procedure Set_Volume(Value: Integer); safecall;
    function Get_Mute: WordBool; safecall;
    procedure Set_Mute(Value: WordBool); safecall;
    property AudioRenderNum: Integer read Get_AudioRenderNum write Set_AudioRenderNum;
    property CurrentTC: WideString read Get_CurrentTC write Set_CurrentTC;
    property DurationTC: WideString read Get_DurationTC;
    property VUMeterPeriod: Double read Get_VUMeterPeriod write Set_VUMeterPeriod;
    property VUMeterLastSample: OleVariant read Get_VUMeterLastSample;
    property Volume: Integer read Get_Volume write Set_Volume;
    property Mute: WordBool read Get_Mute write Set_Mute;
  end;

// *********************************************************************//
// DispIntf:  IAudioPlayControlDisp
// Flags:     (4416) Dual OleAutomation Dispatchable
// GUID:      {1584BB15-3161-4F82-AD5C-9F5A254A31F6}
// *********************************************************************//
  IAudioPlayControlDisp = dispinterface
    ['{1584BB15-3161-4F82-AD5C-9F5A254A31F6}']
    property AudioRenderNum: Integer dispid 201;
    property CurrentTC: WideString dispid 202;
    property DurationTC: WideString readonly dispid 203;
    procedure PlayCue(const FileName: WideString); dispid 301;
    procedure PlayCueWithStartTC(const FileName: WideString; const StartTC: WideString); dispid 302;
    procedure PlayCueWithMuteTC(const FileName: WideString; LimitDecibel: Integer); dispid 303;
    procedure Play; dispid 401;
    procedure Pause; dispid 402;
    procedure Stop; dispid 403;
    property VUMeterPeriod: Double dispid 211;
    property VUMeterLastSample: OleVariant readonly dispid 212;
    procedure SetVUMeterWinMsg(Window: Integer; Message: Integer); dispid 311;
    procedure SetVUMeterCallback(CallbackFunc: OleVariant); dispid 312;
    property Volume: Integer dispid 204;
    property Mute: WordBool dispid 205;
  end;

// *********************************************************************//
// The Class CoAudioPlayControl provides a Create and CreateRemote method to
// create instances of the default interface IAudioPlayControl exposed by
// the CoClass AudioPlayControl. The functions are intended to be used by
// clients wishing to automate the CoClass objects exposed by the
// server of this typelibrary.
// *********************************************************************//
  CoAudioPlayControl = class
    class function Create: IAudioPlayControl;
    class function CreateRemote(const MachineName: string): IAudioPlayControl;
  end;

implementation

uses System.Win.ComObj;

class function CoAudioPlayControl.Create: IAudioPlayControl;
begin
  Result := CreateComObject(CLASS_AudioPlayControl) as IAudioPlayControl;
end;

class function CoAudioPlayControl.CreateRemote(const MachineName: string): IAudioPlayControl;
begin
  Result := CreateRemoteComObject(MachineName, CLASS_AudioPlayControl) as IAudioPlayControl;
end;

end.

