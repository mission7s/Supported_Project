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
// File generated on 2014-09-29 ¿ÀÈÄ 8:50:43 from Type Library described below.

// ************************************************************************  //
// Type Lib: D:\User Data\Projects\2013\Supported Project\Com Examples\Example Dual Interface Automation Server\ExampleServer (1)
// LIBID: {DAF61F9A-A7F7-4739-96E7-0AEE280DA4DC}
// LCID: 0
// Helpfile:
// HelpString:
// DepndLst:
//   (1) v2.0 stdole, (C:\Windows\SysWOW64\stdole2.tlb)
//   (2) v4.0 StdVCL, (C:\Windows\SysWOW64\stdvcl40.dll)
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

  LIBID_ExampleServer: TGUID = '{DAF61F9A-A7F7-4739-96E7-0AEE280DA4DC}';

  IID_ISample: TGUID = '{491919B2-C01A-4BA4-A936-42D8F69ED7F1}';
  CLASS_Sample: TGUID = '{6C9892D7-7CBC-4B6B-A7FD-1F4BC02EB006}';

// *********************************************************************//
// Declaration of Enumerations defined in Type Library
// *********************************************************************//
// Constants for enum TSampleShape
type
  TSampleShape = TOleEnum;
const
  sstRectangle = $00000000;
  sstSquare = $00000001;
  sstRoundRect = $00000002;
  sstRoundSquare = $00000003;
  sstEllipse = $00000004;
  sstCircle = $00000005;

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
// GUID:      {491919B2-C01A-4BA4-A936-42D8F69ED7F1}
// *********************************************************************//
  ISample = interface(IDispatch)
    ['{491919B2-C01A-4BA4-A936-42D8F69ED7F1}']
    function Get_Shape: TSampleShape; safecall;
    procedure Set_Shape(Value: TSampleShape); safecall;
    function Get_Width: SYSINT; safecall;
    procedure Set_Width(Value: SYSINT); safecall;
    function Get_Height: SYSINT; safecall;
    procedure Set_Height(Value: SYSINT); safecall;
    procedure Paint; safecall;
    procedure Clear; safecall;
    property Shape: TSampleShape read Get_Shape write Set_Shape;
    property Width: SYSINT read Get_Width write Set_Width;
    property Height: SYSINT read Get_Height write Set_Height;
  end;

// *********************************************************************//
// DispIntf:  ISampleDisp
// Flags:     (4416) Dual OleAutomation Dispatchable
// GUID:      {491919B2-C01A-4BA4-A936-42D8F69ED7F1}
// *********************************************************************//
  ISampleDisp = dispinterface
    ['{491919B2-C01A-4BA4-A936-42D8F69ED7F1}']
    property Shape: TSampleShape dispid 201;
    property Width: SYSINT dispid 202;
    property Height: SYSINT dispid 203;
    procedure Paint; dispid 204;
    procedure Clear; dispid 205;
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

