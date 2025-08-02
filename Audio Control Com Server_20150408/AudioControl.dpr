library AudioControl;

uses
  ComServ,
  AudioControl_TLB in 'AudioControl_TLB.pas',
  UnitAudioControl in 'UnitAudioControl.pas' {AudioPlayControl: CoClass},
  UnitVUMeterConsts in 'UnitVUMeterConsts.pas';

exports
  DllGetClassObject,
  DllCanUnloadNow,
  DllRegisterServer,
  DllUnregisterServer,
  DllInstall;

{$R *.TLB}

{$R *.RES}

begin
end.
