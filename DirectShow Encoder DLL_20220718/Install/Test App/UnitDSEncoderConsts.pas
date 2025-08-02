unit UnitDSEncoderConsts;

interface

uses System.Classes, System.SysUtils, Winapi.Windows, Winapi.DirectShow9, Winapi.ActiveX,
  WMUtils, LAVFilterCLSID;

const
  DSEDLL_MAME = 'DSEncoder.dll';

type
  TDSEErrorCode = (
    DSEError_UnKnown = -9999,
    DSEError_NotExistSrcFile,
    DSEError_NotExistProfile,
    DSEError_NotCreateDir,
    DSEError_NotCreateProfileData,
    DSEError_NotApplyVideoAdvanced,
    DSEError_NotCreateFilter,
    DSEError_NotGetMediaDuration,
    DSEError_NotGetMediaEvent,
    DSEError_NotPreprocessCompleted,
    DSEError_NotMatchAudioVideoStream,
    DSEError_NotHasVideoAndAudioStream,
    DSEError_RenderErrorAbort,
    DSEError_RenderUserAbort,
    DSEError_NoError = 0);

  // Task status
  TDSETaskStatus = (
    DSEStatus_Wait = 0,
    DSEStatus_PreProcess,
    DSEStatus_Processing,
    DSEStatus_Pause,
    DSEStatus_Error,
    DSEStatus_Canceled,
    DSEStatus_Success
    );

  // Process status of task
  TDSETaskProcess = record
    StartTime: TDateTime;                     // start time of task
    EndTime: TDateTime;                       // end time of task
    Status: TDSETaskStatus;				            // status of task
    Duration: Int64;
	  Passes: Integer;						              // multi passes
	  Process: Integer;						              // process percent
	  Elasped: Integer;						              // elasped time
    TimeNeeded: Integer;					            // remain time
    Speed: Single;						                // current process speed
    ErrorCode: TDSEErrorCode;				          // error code
  end;
  PDSETaskProcess = ^TDSETaskProcess;

  // Information of task
  TDSETask = record
    TaskID: Integer;
    SrcFileName: array[0..MAX_PATH - 1] of Char;
    DstFileName: array[0..MAX_PATH - 1] of Char;
    ProfileName: array[0..MAX_PATH - 1] of Char;
  end;
  PDSETask = ^TDSETask;

  TDSETaskProcessCallback = procedure(ATaskID: Integer; ATaskProcess: TDSETaskProcess); stdcall;
  PDSETaskProcessCallback = ^TDSETaskProcessCallback;

  // DLL functions
  function DSETaskProcessCallback(ACallbackFunc: PDSETaskProcessCallback): Integer; stdcall; external DSEDLL_MAME name 'DSETaskProcessCallback';
  function DSEAddTask(ATask: PDSETask): Integer; stdcall; external DSEDLL_MAME name 'DSEAddTask';

implementation

end.
