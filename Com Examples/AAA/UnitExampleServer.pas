unit UnitExampleServer;

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  ComObj, ActiveX, ExampleServer_TLB, StdVcl;

type
  TSample = class(TAutoObject, ISample)
  private
    FShape: TSampleShape;
  protected
    function Get_Shape: TSampleShape; safecall;
    procedure Set_Shape(Value: TSampleShape); safecall;

  end;

implementation

uses ComServ;

function TSample.Get_Shape: TSampleShape;
begin
  Result := FShape;
end;

procedure TSample.Set_Shape(Value: TSampleShape);
begin
  FShape := Value;
end;

initialization
  TAutoObjectFactory.Create(ComServer, TSample, Class_Sample,
    ciMultiInstance, tmApartment);
end.
