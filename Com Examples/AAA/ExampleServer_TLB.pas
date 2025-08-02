unit ExampleServer_TLB;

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
// File generated on 2014-09-29 ¿ÀÈÄ 9:01:06 from Type Library described below.

// ************************************************************************  //
// Type Lib: D:\User Data\Projects\2013\Supported Project\Com Examples\AAA\ExsampleServer (1)
// LIBID: {D14EBB88-AB65-4E61-A3A3-4856DB228A83}
// LCID: 0
// Helpfile:
// HelpString:
// DepndLst:
//   (1) v2.0 stdole, (C:\Windows\SysWOW64\stdole2.tlb)
//   (2) v4.0 StdVCL, (C:\Windows\SysWOW64\stdvcl40.dll)
//   (3) v4.0 StdVCL, (C:\Windows\SysWOW64\stdvcl40.dll)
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
  ExampleServerMajorVersion = 1;
  ExampleServerMinorVersion = 0;

  LIBID_ExampleServer: TGUID = '{D14EBB88-AB65-4E61-A3A3-4856DB228A83}';

  IID_ISample: TGUID = '{22D38490-71AD-423D-9493-52B036149461}';
  CLASS_Sample: TGUID = '{8EB93B02-2F09-4C03-BEAE-2D2B350C638D}';

// *********************************************************************//
// Declaration of Enumerations defined in Type Library
// *********************************************************************//
// Constants for enum TSampleShape
type
  TSampleShape = TOleEnum;
const
  sstRectangle = $00000000;

type

// *********************************************************************//
// Forward declaration of types defined in TypeLibrary
// *********************************************************************//
  ISample = interface;
  ISampleDisp = dispinterface;

// *********************************************************************//
// Declaration of CoClasses defined in Type Library
// (NOTE: Here we map each CoClass to its Default Interface)
// *********************************************************************//
  Sample = ISample;


// *********************************************************************//
// Interface: ISample
// Flags:     (4416) Dual OleAutomation Dispatchable
// GUID:      {22D38490-71AD-423D-9493-52B036149461}
// *********************************************************************//
  ISample = interface(IDispatch)
    ['{22D38490-71AD-423D-9493-52B036149461}']
    function Get_Shape: TSampleShape; safecall;
    procedure Set_Shape(Value: TSampleShape); safecall;
    property Shape: TSampleShape read Get_Shape write Set_Shape;
  end;

// *********************************************************************//
// DispIntf:  ISampleDisp
// Flags:     (4416) Dual OleAutomation Dispatchable
// GUID:      {22D38490-71AD-423D-9493-52B036149461}
// *********************************************************************//
  ISampleDisp = dispinterface
    ['{22D38490-71AD-423D-9493-52B036149461}']
    property Shape: TSampleShape dispid 201;
  end;

// *********************************************************************//
// The Class CoSample provides a Create and CreateRemote method to
// create instances of the default interface ISample exposed by
// the CoClass Sample. The functions are intended to be used by
// clients wishing to automate the CoClass objects exposed by the
// server of this typelibrary.
// *********************************************************************//
  CoSample = class
    class function Create: ISample;
    class function CreateRemote(const MachineName: string): ISample;
  end;

implementation

uses System.Win.ComObj;

class function CoSample.Create: ISample;
begin
  Result := CreateComObject(CLASS_Sample) as ISample;
end;

class function CoSample.CreateRemote(const MachineName: string): ISample;
begin
  Result := CreateRemoteComObject(MachineName, CLASS_Sample) as ISample;
end;

end.

