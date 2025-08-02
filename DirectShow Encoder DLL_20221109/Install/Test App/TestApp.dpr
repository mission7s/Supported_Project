program TestApp;

uses
  Vcl.Forms,
  TestMain in 'TestMain.pas' {Form1},
  UnitDSEncoderConsts in 'UnitDSEncoderConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
