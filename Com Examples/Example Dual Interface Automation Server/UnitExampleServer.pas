unit UnitExampleServer;

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  ComObj, ActiveX, ExampleServer_TLB, StdVcl, SysUtils, Graphics, Dialogs;

type
  TSample = class(TAutoObject, ISample)
  protected
    function Get_Height: SYSINT; safecall;
    function Get_Shape: TSampleShape; safecall;
    function Get_Width: SYSINT; safecall;
    procedure Clear; safecall;
    procedure Paint; safecall;
    procedure Set_Height(Value: SYSINT); safecall;
    procedure Set_Shape(Value: TSampleShape); safecall;
    procedure Set_Width(Value: SYSINT); safecall;

  end;

implementation

uses ComServ;

function TSample.Get_Height: SYSINT;
begin

end;

function TSample.Get_Shape: TSampleShape;
begin

end;

function TSample.Get_Width: SYSINT;
begin

end;

procedure TSample.Clear;
begin

end;

procedure TSample.Paint;
begin

end;

procedure TSample.Set_Height(Value: SYSINT);
begin

end;

procedure TSample.Set_Shape(Value: TSampleShape);
begin

end;

procedure TSample.Set_Width(Value: SYSINT);
begin

end;

initialization
  TAutoObjectFactory.Create(ComServer, TSample, Class_Sample,
    ciMultiInstance, tmApartment);
end.
