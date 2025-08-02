program TestFTP;

uses
  Vcl.Forms,
  UnitTestFTP in 'UnitTestFTP.pas' {frmTestFTP},
  UnitConsts in 'UnitConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmTestFTP, frmTestFTP);
  Application.Run;
end.
