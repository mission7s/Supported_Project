program TestApp;

uses
  Vcl.Forms,
  UnitTestApp in 'UnitTestApp.pas' {frmTestApp},
  UnitTestScreen in 'UnitTestScreen.pas' {frmTestScreen},
  UnitTestConsts in 'UnitTestConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmTestApp, frmTestApp);
  Application.Run;
end.
