program TestPlayControlApp;

uses
  Vcl.Forms,
  UnitTestPlayControlApp in 'UnitTestPlayControlApp.pas' {frmTestPlayControlApp},
  UnitTestConsts in 'UnitTestConsts.pas',
  AudioControl_TLB in 'AudioControl_TLB.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmTestPlayControlApp, frmTestPlayControlApp);
  Application.Run;
end.
