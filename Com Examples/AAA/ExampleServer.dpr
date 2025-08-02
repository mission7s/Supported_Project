library ExampleServer;

uses
  ComServ,
  ExampleServer_TLB in 'ExampleServer_TLB.pas',
  UnitExampleServer in 'UnitExampleServer.pas' {Sample: CoClass};

exports
  DllGetClassObject,
  DllCanUnloadNow,
  DllRegisterServer,
  DllUnregisterServer,
  DllInstall;

{$R *.TLB}

{$R *.RES}

begin
end.
