program TestADCVDCP;

uses
  Forms,
  TestADCVDCPMain in 'TestADCVDCPMain.pas' {Form1},
  TestADCVDCPConsts in 'TestADCVDCPConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
