program TestADCBVW;

uses
  Vcl.Forms,
  TestADCBVWMain in 'TestADCBVWMain.pas' {Form1},
  TestADCBVWConsts in 'TestADCBVWConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
