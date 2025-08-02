program TestADCIStore;

uses
  Vcl.Forms,
  TestADCIStoreMain in 'TestADCIStoreMain.pas' {Form1},
  TestADCIStoreConsts in 'TestADCIStoreConsts.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
