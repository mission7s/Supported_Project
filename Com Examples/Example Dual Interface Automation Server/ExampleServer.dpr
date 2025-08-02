program ExampleServer;

uses
  Vcl.Forms,
  ExampleServer_TLB in 'ExampleServer_TLB.pas',
  UnitExampleServer in 'UnitExampleServer.pas' {Sample: CoClass};

{$R *.TLB}

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Run;
end.
