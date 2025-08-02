unit WMFTPConsts;

interface

uses WinSock, Sysutils, Classes, Windows, Messages, SyncObjs;//, WMSocketFuncs;

resourcestring
  // Socket number
  sSendSocket                           = 'Send Socket = %d, IP = %s';
  sRecvSocket                           = 'Recv Socket = %d, IP = %s';

  sDescription                          = '%s';

  // Connect Success
  sConnectSuccess                       = 'Connect Success, IP = %s, Port = %d';

  // Login Success
  sLoginSuccess                         = 'Login Success, IP = %s, Port = %d';
  // Pinnacle ConnectPlus Connect Fail
  sELoginFailed                         = 'Login Failed, IP = %s, Port = %d';
  // User Process Cancel
  sUSerProcessCancel                    = 'User Process Canceled, TaskID = %d';

  // Cannot Change Directory
  sECannotChangeDirectory               = 'Cannot Change Directory, TaksID = %d, Directory Name = %s';
  // Cannot Make Directory
  sECannotMakeDirectory                 = 'Cannot Make Directory, TaksID = %d, Directory Name = %s';

  // Server File Info Success
  sServerFileInfoSuccess                = 'Get Server File Infomation Success, TaskID = %d';
  // Server File Info Fail
  sEServerFileInfoFailed                = 'Get Server File Infomation Failed, TaskID = %d';

  // Upload Start
  sUploadStart                          = 'Upload Start, TaskID = %d, FileName = %s';
  // Upload Success
  sUploadSuccess                        = 'Upload Success, TaskID = %d, FileName = %s, FileSize = %d, CopySize = %d';
  // Upload Fail
  sEUploadFailed                        = 'Upload Failed, TaskID = %d, FileName = %s';

  // Download Start
  sDownloadStart                        = 'Download Start, TaskID = %d, FileName = %s';
  // Download Success
  sDownloadSuccess                      = 'Download Success, TaskID = %d, FileName = %s, FileSize = %d, CopySize = %d';
  // Download Fail
  sEDownloadFailed                      = 'Download Failed, TaskID = %d, FileName = %s';

  // Download Start
  sFileListDownloadStart                = 'File List Download Start, FilePath = %s';
  // Download Success
  sFileListDownloadSuccess              = 'File List Download Success, FilePath = %s';
  // Download Fail
  sEFileListDownloadFailed              = 'File List Download Failed, FilePath = %s';

  // Move Start
  sMoveStart                            = 'Move Start, TaskID = %d, FileName = %s';
  // Download Success
  sMoveSuccess                          = 'Move Success, TaskID = %d, FileName = %s, FileSize = %d, CopySize = %d';
  // Download Fail
  sEMoveFailed                          = 'Move Failed, TaskID = %d, FileName = %s';

  // Rename success
  sRenameSuccess                        = 'Rename File Success, TaskID = %d, FileName = %s';
  // Rename error
  sERenameFailed                        = 'Rename File Failed, TaskID = %d, FileName = %s';

  // Delete File Start
  sDeleteFileSuccess                    = 'Delete File Success, TaskID = %d, FileName = %s';
  // Delete File error
  sEDeleteFileFailed                    = 'Delete File Failed, TaskID = %d, FileName = %s';

  // Delete Folder Start
  sDeleteFolderSuccess                  = 'Delete Folder Success, TaskID = %d, FolderName = %s';
  // Delete Folder error
  sEDeleteFolderFailed                  = 'Delete Folder Failed, TaskID = %d, FolderName = %s';

  // File open error
  sEFileOpen                            = 'File cannot open [FileName %s]';
  // File create error
  sEFileCreate                          = 'File cannot create or open [FileName %s]';
  // File create error
  sENotExist                            = 'File not exist, TaskID = %d, FileName = %s]';
  // Directory create error
  sENotCreateDirectory                  = 'Directory not create [Directory %s]';

  // File copy start
  sFileCopyStart                        = 'File copy start, Soruce File = %s, Target File %s';
  // File copy success
  sFileCopySuccess                      = 'File copy success, Soruce File = %s, Target File %s';

  sFileDeleteSuccess                    = 'File delete success, File = %s';
  sFileDeleteFailed                     = 'File delete failed, File = %s';

const
  WM_FTPSERVERMESSAGE = WM_USER + $0004;
  WM_FTPLOCALMESSAGE  = WM_USER + $0005;

  OS_WINDOWS_NT = 'WINDOWS_NT';
  OS_UNIX_L8 = 'UNIX TYPE: L8';

  MONTH_NAMES: array[1..12] of String = ('JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
                                         'JUL', 'AUG', 'SET', 'OCT', 'NOV', 'DEC');

type
  TWMFOSType = (osUnknown, osWindowsNT, osUnixL8);

  // Error code
  TWMFErrorCode = (
    WMFError_UnKnown = -9999,
    WMFError_SocketOpenFailed,
    WMFError_AsyncSelectFailed,
    WMFError_ConnectFailed,
    WMFError_DisconnectFailed,
    WMFError_ConnectSelectEvent,
    WMFError_CloseSelectEvent,
    WMFError_AcceptSelectEvent,
    WMFError_ReadSelectEvent,
    WMFError_WriteSelectEvent,
    WMFError_InvalidDirectory,
    WMFError_NoCreateDirectory,
    WMFError_InvalidFileCount,
    WMFError_InvalidFileIndex,
    WMFError_NoGetFileInfo,
    WMFError_NoFileOpen,
    WMFError_NoFileCreate,
    WMFError_NoCompleteDownload,
    WMFError_NoMoveFile,
    WMFError_NoRenameFile,
    WMFError_NoDeleteFile,
    WMFError_NoDeleteFolder,
    WMFSuccess = 0);

  TWMFPlugInCommandType = (
    // Set status callback function after add task
    // IN : Pointer of callback function
    // OUT: None
    WMFPlugInCmd_SetCallBackTaskStatus,

    // Set status callback function after add task file
    // IN : Pointer of callback function
    // OUT: None
    WMFPlugInCmd_SetCallBackTaskFileStatus,

    // Set log folder
    // IN : Pointer of char
    // OUT: None
    WMFPlugInCmd_SetLogFolder,

    // Set log debug
    // IN : Pointer of Boolean
    // OUT: None
    WMFPlugInCmd_SetDebugFlag,

    // Set log debug
    // IN : Pointer of dword
    // OUT: None
    WMFPlugInCmd_SetBufferSize,

    // Add task start FTP
    // IN : Pointer of TWMFTaskInfo
    // OUT: None
    WMFPlugInCmd_AddTask,

    // Add task start FTP
    // IN : Pointer of TWMFTaskInfo
    // OUT: None
    WMFPlugInCmd_CancelTask,

    // Add task start FTP
    // IN : Pointer of TWMFileListInfo
    // OUT: Pointer of TWMFAryFileInfo
    WMFPlugInCmd_GetFileList,

    // Get task status
    // IN : Pointer of TWMFTaskTypes
    // OUT: Pointer of Integer
    WMFPlugInCmd_GetTaskStatus,

    // Get tasking count
    // IN : Pointer of TWMFTaskTypes
    // OUT: Pointer of Integer
    WMFPlugInCmd_GetTaskingCount
    );

  TWMFTaskType = (ftUpload, ftDownload, ftMove, ftRename, ftDelete, ftDirMove, ftDelPath);
  TWMFTaskTypes = set of TWMFTaskType;
  TWMFProcessType = (ptFTPActive, ptFTPPassive, ptStream);
  TWMFStatus = (fsAwait, fsReady, fsProcessing, fsCompleted, fsErrorAbort, fsUserAbort);
  TWMFStatuses = set of TWMFStatus;

  // process status of task's file
  TWMFTaskFileStatusInfo = record
    StartTime: TDateTime;
    EndTime: TDateTime;
    Status: TWMFStatus;				        // status of task
    FileSize: Int64;
    CopySize: Int64;
	  Process: Integer;						      // process percent
    TimeNeeded: Integer;					    // remain time
    Speed: Integer;						        // current process speed
    ErrorCode: TWMFErrorCode;				  // error code
  end;
  PWMFTaskFileStatusInfo = ^TWMFTaskFileStatusInfo;

  TWMFTaskFileInfo = record
    ProcessType: TWMFProcessType;
    Server: array[0..255] of AnsiChar;	  // server address, such as IP or machine name
    Port: Integer;							          // port
    UserName: array[0..49] of AnsiChar;	  // user name
    Password: array[0..49] of AnsiChar;	  // password
    SrcFilePath: array[0..MAX_PATH - 1] of AnsiChar;
    SrcFileName: array[0..MAX_PATH - 1] of AnsiChar;
    TrgFilePath: array[0..MAX_PATH - 1] of AnsiChar;
    TrgFileName: array[0..MAX_PATH - 1] of AnsiChar;
    FileStatusInfo: TWMFTaskFileStatusInfo;
  end;
  PWMFTaskFileInfo = ^TWMFTaskFileInfo;

  TWMFAryTaskFileInfos = array of TWMFTaskFileInfo;
  PWMFAryTaskFileInfos = ^TWMFAryTaskFileInfos;

  // process status of task
  TWMFTaskStatusInfo = record
    StartTime: TDateTime;
    EndTime: TDateTime;
    Status: TWMFStatus;				        // status of task
    FileSize: Int64;
    CopySize: Int64;
	  Process: Integer;						      // process percent
    TimeNeeded: Integer;					    // remain time
    Speed: Integer;						        // current process speed
    ErrorCode: TWMFErrorCode;				  // error code
  end;
  PWMFTaskStatusInfo = ^TWMFTaskStatusInfo;

  TWMFTaskInfo = record
    TaskID: Integer;
    TaskName: array [0..255] of AnsiChar;
    TaskType: TWMFTaskType;
    TaskFileNum: Integer;
    PFileInfo: PWMFAryTaskFileInfos;
    TaskStatusInfo: TWMFTaskStatusInfo;
//    TaskFileInfo: TWMFTaskFileInfo;
  end;
  PWMFTaskInfo = ^TWMFTaskInfo;

  TWMFFileListParam = record
    ProcessType: TWMFProcessType;
    Server: array[0..255] of AnsiChar;	  // server address, such as IP or machine name
    Port: Integer;							          // port
    UserName: array[0..49] of AnsiChar;	  // user name
    Password: array[0..49] of AnsiChar;	  // password
    FilePath: array[0..MAX_PATH - 1] of AnsiChar;
  end;
  PWMFFileListParam = ^TWMFFileListParam;

  TWMFFileInfo = record
    IsDirectory: Boolean;
    FileName: array[0..MAX_PATH - 1] of AnsiChar;
    FileSize: Int64;
    FileDate: TDateTime;
  end;
  PWMFFileInfo = ^TWMFFileInfo;

  TWMFAryFileInfos = array of TWMFFileInfo;
  PWMFAryFileInfos = ^TWMFAryFileInfos;

  TWMFFileListInfo = record
    FileNum: Integer;
    PFileInfo: PWMFAryFileInfos;
  end;
  PWMFFileListInfo = ^TWMFFileListInfo;

  // Export fuction of API
  TWMFPlugInCommandFunc = function (CmdType: TWMFPlugInCommandType; PDataIn, PDataOut: Pointer): HRESULT; stdcall;

  // Callback function - task status
  TWMFTaskStatusCallBackProc = procedure (TaskID: Integer; TaskStatusInfo: TWMFTaskStatusInfo); stdcall;
  PWMFTaskStatusCallBackProc = ^TWMFTaskStatusCallBackProc;

  // Callback function - task file status
  TWMFTaskFileStatusCallBackProc = procedure (TaskID, Index: Integer; TaskFileStatusInfo: TWMFTaskFileStatusInfo); stdcall;
  PWMFTaskFileStatusCallBackProc = ^TWMFTaskFileStatusCallBackProc;

  TWMSocketMessage = record
    Msg: Cardinal;
    Socket: TSocket;
    SelectEvent: Word;
    SelectError: Word;
    Result: Longint;
  end;

var
  FTPBufferSize: Cardinal = 1024;
//  FTPBufferSize: Cardinal = 8192;
//  FTPBufferSize: Cardinal = 819200; //DMI 加档 Up
//  FTPBufferSize: Cardinal = 65536; // 背烹规价 加档 Up
  FTPThreadList: TThreadList;
  WMFTaskStatusCallBackProc: TWMFTaskStatusCallBackProc;
  WMFTaskFileStatusCallBackProc: TWMFTaskFileStatusCallBackProc;
  WMFCriticalSection: TCriticalSection;

  procedure ProcessFTPMessage(AWndHandle: THandle);

implementation

procedure ProcessFTPMessage(AWndHandle: THandle);
var
  Msg: TMsg;
begin
//                  WriteLog(lsAbnormal, @sDescription, ['bbb']);
  if PeekMessage(Msg, AWndHandle, WM_FTPSERVERMESSAGE, WM_FTPLOCALMESSAGE, PM_REMOVE) then
//  if GetMessage(Msg, AWndHandle, WM_FTPSERVERMESSAGE, WM_FTPLOCALMESSAGE) then
  begin
    TranslateMessage(Msg);
    DispatchMessage(Msg);
  end;
//                  WriteLog(lsAbnormal, @sDescription, ['ddd']);
end;

end.
