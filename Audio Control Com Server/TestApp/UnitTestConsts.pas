unit UnitTestConsts;

interface

uses Winapi.Windows, Winapi.DirectShow9, System.Types, System.Variants;

const
  MAX_CHANNELS = 8;

type
  TVUMeterType = (
    vmPeak,
    vmRMS
    );

  TVUMeterSample = record
    PeakLevel: array[0..MAX_CHANNELS - 1] of Double;
    PeakLevelDB: array[0..MAX_CHANNELS - 1] of Double;
    RMSLevel: array[0..MAX_CHANNELS - 1] of Double;
    RMSLevelDB: array[0..MAX_CHANNELS - 1] of Double;
    IsClipped: array[0..MAX_CHANNELS - 1] of Byte;
    Start: Double;
    Stop: Double;
    FullScale: Double;
    FullScaleDB: Double;
    Count: Integer;
    RenderStarted: TSystemTime;
  end;
  PVUMeterSample = ^TVUMeterSample;

  TVUMeterCallbackFunc = procedure(Sample: PVUMeterSample); stdcall;
  PVUMeterCallbackFunc = ^TVUMeterCallbackFunc;

implementation

end.
