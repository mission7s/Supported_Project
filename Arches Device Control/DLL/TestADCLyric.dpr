program TestADCLyric;

uses
  Vcl.Forms,
  TestADCLyricMain in 'TestADCLyricMain.pas' {Form1},
  TestADCLyricConsts in 'TestADCLyricConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
