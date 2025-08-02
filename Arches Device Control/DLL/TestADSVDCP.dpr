program TestADSVDCP;

uses
  Forms,
  TestADSVDCPMain in 'TestADSVDCPMain.pas' {Form1},
  TestADSVDCPConsts in 'TestADSVDCPConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
