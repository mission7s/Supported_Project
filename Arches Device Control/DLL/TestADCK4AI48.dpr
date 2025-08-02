program TestADCK4AI48;

uses
  Vcl.Forms,
  TestADCK4AI48Main in 'TestADCK4AI48Main.pas' {Form1};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
