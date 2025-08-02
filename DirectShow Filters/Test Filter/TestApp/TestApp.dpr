program TestApp;

uses
  Vcl.Forms,
  UnitTestApp in 'UnitTestApp.pas' {Form26};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm26, Form26);
  Application.Run;
end.
