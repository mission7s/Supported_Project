program TestDPX2MP4;

uses
  Vcl.Forms,
  UnitTestDPX2MP4 in 'UnitTestDPX2MP4.pas' {DPX2MP4};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TDPX2MP4, DPX2MP4);
  Application.Run;
end.
