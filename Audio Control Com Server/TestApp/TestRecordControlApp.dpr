program TestRecordControlApp;

uses
  Vcl.Forms,
  UnitTestRecordControlApp in 'UnitTestRecordControlApp.pas' {frmTestRecordControlApp},
  UnitTestConsts in 'UnitTestConsts.pas',
  AudioControl_TLB in 'AudioControl_TLB.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmTestRecordControlApp, frmTestRecordControlApp);
  Application.Run;
end.
