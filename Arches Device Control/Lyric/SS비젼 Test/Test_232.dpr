program Test_232;

uses
  Forms,
  ufrmMain in 'ufrmMain.pas' {frmMain},
  uGlobal in 'uGlobal.pas',
  uLogThread in 'uLogThread.pas',
  uCGThread in 'uCGThread.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TfrmMain, frmMain);
  Application.Run;
end.
