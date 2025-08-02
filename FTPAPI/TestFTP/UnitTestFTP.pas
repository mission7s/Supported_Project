unit UnitTestFTP;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.Buttons, Vcl.StdCtrls, Vcl.Mask,
  Vcl.ExtCtrls, Vcl.ComCtrls, System.IOUtils, System.DateUtils, UnitConsts;

const
  WMF_PLUGIN_CMD_FUNC_NAME    = 'WMFPlugInCmdCall';

  WM_TASKSTATUS_CALLBACK      = WM_USER + 9001;
  WM_TASKFILESTATUS_CALLBACK  = WM_USER + 9002;

  GC_SIZE_KB = 1024;
  GC_SIZE_MB = 1024 * 1024;
  GC_SIZE_GB = 1024 * 1024 * 1024;
  GC_SIZE_TB = 1024000000000;

type
  TfrmTestFTP = class(TForm)
    pnlDefault: TPanel;
    Label7: TLabel;
    edtServerIP: TEdit;
    Label12: TLabel;
    edtPort: TEdit;
    edtPassword: TEdit;
    Label10: TLabel;
    edtUserID: TEdit;
    Label9: TLabel;
    lblDownDstPath: TLabel;
    edtDownDstFile: TEdit;
    Label1: TLabel;
    edtDownSrcFile: TEdit;
    spSelectDownDstPath: TSpeedButton;
    SpeedButton1: TSpeedButton;
    pbTrasnmit: TProgressBar;
    Label2: TLabel;
    lblStatus: TLabel;
    lblSize: TLabel;
    btnStart: TButton;
    btnCancel: TButton;
    cbMode: TComboBox;
    Label3: TLabel;
    lblTime: TLabel;
    procedure btnStartClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
  private
    { Private declarations }
    FTaskInfo: PWMFTaskInfo;
  protected
    procedure WndProc(var Message: TMessage); override;
  public
    { Public declarations }
  end;

var
  frmTestFTP: TfrmTestFTP;

  DLLLoaded: Boolean { is DLL (dynamically) loaded already? }
    {$IFDEF WIN32} = False; {$ENDIF}
  SaveExit: Pointer;
  DLLHandle: THandle;
{$IFNDEF MSDOS}
  ErrorMode: Integer;
{$ENDIF}

  WMFPlugInCommandFunc: TWMFPlugInCommandFunc;

  procedure TaskStatusCallBackProc(ATaskID: Integer; AStatusInfo: TWMFTaskStatusInfo); stdcall;
  procedure TaskFileStatusCallBackProc(ATaskID, AIndex: Integer; AFileStatusInfo: TWMFTaskFileStatusInfo); stdcall;

  function StartTask(ATaskInfo: TWMFTaskInfo): HRESULT;
  function CancelTask(ATaskID: Integer): HRESULT;

  function GetSizeString(ASize: Int64): String; overload;
  function GetSizeString(ACopySize, AFileSize: Int64): String; overload;
  function GetFileSize(AFileName: String): Int64;

  function SecondToTime(ASecond: Integer): String;

implementation

{$R *.dfm}

procedure NewExit; far;
begin
  ExitProc := SaveExit;
  FreeLibrary(DLLHandle)
end {NewExit};

procedure LoadDLL;
begin
  if DLLLoaded then Exit;
{$IFNDEF MSDOS}
  ErrorMode := SetErrorMode($8000{SEM_NoOpenFileErrorBox});
{$ENDIF}
  DLLHandle := LoadLibrary('WMFTPApi.dll');
  if DLLHandle >= 32 then
  begin
    DLLLoaded := True;
    SaveExit := ExitProc;
    ExitProc := @NewExit;
  end
  else
  begin
    DLLLoaded := False;
    ShowMessage('Error: WMFTPApi.dll could not be loaded !!');
    { Error: WMFTPApi.dll could not be loaded !! }
  end;
{$IFNDEF MSDOS}
  SetErrorMode(ErrorMode);
{$ENDIF}

  if DLLLoaded then
  begin
    @WMFPlugInCommandFunc := GetProcAddress(DLLHandle, WMF_PLUGIN_CMD_FUNC_NAME);
  end;
end; {LoadDLL}

procedure TaskStatusCallBackProc(ATaskID: Integer; AStatusInfo: TWMFTaskStatusInfo); stdcall;
begin
  frmTestFTP.FTaskInfo.TaskStatusInfo := AStatusInfo;
  PostMessage(frmTestFTP.Handle, WM_TASKSTATUS_CALLBACK, 0, 0);
end;

procedure TaskFileStatusCallBackProc(ATaskID, AIndex: Integer; AFileStatusInfo: TWMFTaskFileStatusInfo);
var
  PFileInfo: PWMFTaskFileInfo;
begin
  PFileInfo := PWMFTaskFileInfo(frmTestFTP.FTaskInfo^.PFileInfo);
  PFileInfo^.FileStatusInfo := AFileStatusInfo;
//  PostMessage(frmTestFTP.Handle, WM_TASKFILESTATUS_CALLBACK, 0, 0);
end;

function StartTask(ATaskInfo: TWMFTaskInfo): HRESULT;
begin
  Result := S_FALSE;
  if @WMFPlugInCommandFunc <> nil then
  begin
    Result := WMFPlugInCommandFunc(WMFPlugInCmd_AddTask, @ATaskInfo, nil);
  end;
end;

function CancelTask(ATaskID: Integer): HRESULT;
begin
  Result := S_FALSE;
  if @WMFPlugInCommandFunc <> nil then
  begin
    Result := WMFPlugInCommandFunc(WMFPlugInCmd_CancelTask, @ATaskID, nil);
  end;
end;

function GetSizeString(ASize: Int64): String;
begin
  if ASize < GC_SIZE_KB then
    Result := FormatFloat('#,0 Bytes;-#,0 Bytes;', ASize)
  else if ASize < GC_SIZE_MB then
    Result := FormatFloat('#,0.00 KB;-#,0.00 KB;', ASize / GC_SIZE_KB)
  else if ASize < GC_SIZE_GB then
    Result := FormatFloat('#,0.00 MB;-#,0.00 MB;', ASize / GC_SIZE_MB)
  else if ASize < GC_SIZE_TB then
    Result := FormatFloat('#,0.00 GB;-#,0.00 GB;', ASize / GC_SIZE_GB)
  else Result := FormatFloat('#,0.00 TB;-#,0.00 TB;', ASize / GC_SIZE_TB);
end;

function GetSizeString(ACopySize, AFileSize: Int64): String;
begin
  if AFileSize < GC_SIZE_KB then
    Result := FormatFloat('#,0;-#,0;', ACopySize) + '/' +
              FormatFloat('#,0 Bytes;-#,0 Bytes;', AFileSize)
  else if AFileSize < GC_SIZE_MB then
    Result := FormatFloat('#,0.00;-#,0.00;', ACopySize / GC_SIZE_KB) + '/' +
              FormatFloat('#,0.00 KB;-#,0.00 KB;', AFileSize / GC_SIZE_KB)
  else if AFileSize < GC_SIZE_GB then
    Result := FormatFloat('#,0.00;-#,0.00;', ACopySize / GC_SIZE_MB) + '/' +
              FormatFloat('#,0.00 MB;-#,0.00 MB;', AFileSize / GC_SIZE_MB)
  else if AFileSize < GC_SIZE_TB then
    Result := FormatFloat('#,0.00;-#,0.00;', ACopySize / GC_SIZE_GB) + '/' +
              FormatFloat('#,0.00 GB;-#,0.00 GB;', AFileSize / GC_SIZE_GB)
  else
    Result := FormatFloat('#,0.00;-#,0.00;', ACopySize / GC_SIZE_TB) + '/' +
              FormatFloat('#,0.00 TB;-#,0.00 TB;', AFileSize / GC_SIZE_TB)
end;

function GetFileSize(AFileName: String): Int64;
var
  FS: TFileStream;
begin
  Result := 0;
  try
    FS := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
    try
      Result := FS.Size;
    finally
      FS.Free;
    end;
  except
    exit;
  end;
end;

function SecondToTime(ASecond: Integer): String;
var
  HH, MI, SS: Word;
begin
  HH := 0;
  MI := 0;
  SS := 0;
  if (ASecond >= 0) then
  begin
    HH := (ASecond div 3600);
    MI := (ASecond - (HH * 3600)) div 60;
    SS := (ASecond - (HH * 3600) - (MI * 60));
  end;

  if (HH < 100) then
    Result := Format('%.2d:%.2d:%.2d', [HH, MI, SS])
  else
    Result := Format('%d:%.2d:%.2d', [HH, MI, SS]);
end;

procedure TfrmTestFTP.WndProc(var Message: TMessage);
begin
  inherited;
  case Message.Msg of
    WM_TASKSTATUS_CALLBACK:
    begin
      pbTrasnmit.Position := FTaskInfo^.TaskStatusInfo.Process;

      case FTaskInfo^.TaskStatusInfo.Status of
        fsAwait: lblStatus.Caption := 'Await';
        fsReady: lblStatus.Caption := 'Ready';
        fsProcessing: lblStatus.Caption := 'Processing';
        fsCompleted: lblStatus.Caption := 'Completed';
        fsErrorAbort: lblStatus.Caption := 'Error Abort';
        fsUserAbort: lblStatus.Caption := 'User Abort';
      end;

      lblSize.Caption := Format('%s / %s (%s)', [GetSizeString(FTaskInfo^.TaskStatusInfo.CopySize),
                                                 GetSizeString(FTaskInfo^.TaskStatusInfo.FileSize),
                                                 GetSizeString(FTaskInfo^.TaskStatusInfo.Speed)]);
//      lblTime.Caption := Format('%s / %s', [SecondToTime(FTaskInfo^.TaskStatusInfo.TimeNeeded),
//                                            SecondToTime(FTaskInfo^.TaskStatusInfo.TimeNeeded)]);
      lblTime.Caption := Format('Remain Time: %s', [SecondToTime(FTaskInfo^.TaskStatusInfo.TimeNeeded)]);
    end;
  end;
end;

procedure TfrmTestFTP.btnCancelClick(Sender: TObject);
begin
  CancelTask(frmTestFTP.FTaskInfo^.TaskID);
end;

procedure TfrmTestFTP.btnStartClick(Sender: TObject);
var
  I: Integer;
  TaskFileInfos: TWMFAryTaskFileInfos;

  SumFileSize: Int64;
  FS: TFileStream;
begin
  inherited;
  FillChar(FTaskInfo^, SizeOf(TWMFTaskInfo), #0);

  SumFileSize := 0;
  SetLength(TaskFileInfos, 1);

  for I := 0 to High(TaskFileInfos) do
  begin
    FillChar(TaskFileInfos[I], SizeOf(TWMFTaskFileInfo), #0);
    with TaskFileInfos[I] do
    begin
      case cbMode.ItemIndex of
        0: ProcessType := ptFTPActive;
        1: ProcessType := ptFTPPassive;
        else ProcessType := ptFTPActive;
      end;
      StrPCopy(Server, edtServerIP.Text);
      Port := StrToIntDef(edtPort.Text, 21);
      StrPCopy(UserName, edtUserID.Text);
      StrPCopy(Password, edtPassword.Text);

      StrPCopy(SrcFilePath, TPath.GetDirectoryName(edtDownSrcFile.Text));
      StrPCopy(SrcFileName, TPath.GetFileName(edtDownSrcFile.Text));
      StrPCopy(TrgFilePath, TPath.GetDirectoryName(edtDownDstFile.Text));
      StrPCopy(TrgFileName, TPath.GetFileName(edtDownDstFile.Text));

      FileStatusInfo.FileSize := 0;
      Inc(SumFileSize, 0);
    end;

    with FTaskInfo^ do
    begin
      TaskID      := 1;
      StrPCopy(TaskName, '');
      TaskType    := ftDownload;
      TaskFileNum := High(TaskFileInfos) + 1;
//      PFileInfo   := @TaskFileInfos;
      PFileInfo   := New(PWMFAryTaskFileInfos);
      CopyMemory(PFileInfo, @TaskFileInfos, SizeOf(TWMFAryTaskFileInfos));
    end;
  end;
  StartTask(FTaskInfo^);
end;

procedure TfrmTestFTP.FormCreate(Sender: TObject);
var
  FTPLogFilePath: String;
  FTPLogDebugMode: Boolean;
begin
  if @WMFPlugInCommandFunc <> nil then
  begin
    WMFPlugInCommandFunc(WMFPlugInCmd_SetCallBackTaskStatus, @TaskStatusCallBackProc, nil);
    WMFPlugInCommandFunc(WMFPlugInCmd_SetCallBackTaskFileStatus, @TaskFileStatusCallBackProc, nil);

    FTPLogFilePath := TPath.Combine(TPath.GetDirectoryName(Application.ExeName), 'Log');
    FTPLogDebugMode := True;

    WMFPlugInCommandFunc(WMFPlugInCmd_SetLogFolder, @FTPLogFilePath, nil);
    WMFPlugInCommandFunc(WMFPlugInCmd_SetDebugFlag, @FTPLogDebugMode, nil);
  end;

  FTaskInfo := New(PWMFTaskInfo);
  ZeroMemory(FTaskInfo, SizeOf(TWMFTaskInfo));
end;

procedure TfrmTestFTP.FormDestroy(Sender: TObject);
begin
  if Assigned(FTaskInfo) then
  begin
    if Assigned(FTaskInfo^.PFileInfo) then
      Dispose(FTaskInfo^.PFileInfo);

    Dispose(FTaskInfo);
  end;
end;

begin
  LoadDLL;
end.
