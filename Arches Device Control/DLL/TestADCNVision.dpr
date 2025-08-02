program TestADCNVision;

uses
  Forms,
  TestADCNVisionMain in 'TestADCNVisionMain.pas' {Form1},
  TestADCNVisionConsts in 'TestADCNVisionConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
