unit ufrmMain;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs,  SyncObjs, uGlobal, uLogThread,IniFiles, uCGThread, StdCtrls,
  Grids, OleServer, ExcelXP, ExtCtrls, OleCtrls, ExtDlgs;
  //FPSpreadADO_TLB
type
  TfrmMain = class(TForm)
    Button5: TButton;
    Button6: TButton;
    Button8: TButton;
    Label7: TLabel;
    Edit3: TEdit;
    Button1: TButton;
    Edit1: TEdit;
    Button2: TButton;
    Button3: TButton;
    Edit2: TEdit;
    Edit4: TEdit;
    Edit5: TEdit;
    Button4: TButton;
    Button7: TButton;
    Button9: TButton;
    Button10: TButton;
    Button11: TButton;
    Edit6: TEdit;
    Button12: TButton;
    Button13: TButton;
    Button14: TButton;
    Button15: TButton;
    Button16: TButton;
    Button17: TButton;
    Button18: TButton;
    Button19: TButton;


    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    
    procedure Button5Click(Sender: TObject);
    procedure Button7Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure Button9Click(Sender: TObject);
    procedure Button10Click(Sender: TObject);
    procedure Button11Click(Sender: TObject);
    procedure Button12Click(Sender: TObject);
    procedure Button13Click(Sender: TObject);
    procedure Button14Click(Sender: TObject);
    procedure Button15Click(Sender: TObject);
    procedure Button16Click(Sender: TObject);
    procedure Button18Click(Sender: TObject);
    procedure Button17Click(Sender: TObject);
    procedure Button19Click(Sender: TObject);



  private
    { Private declarations }
    FLogList: TStrings;
    FLogThread: TLogThread;

    FComPort_CG: string;

    FCGThread: TCGThread;
    procedure udp_Delay(millisecs: Integer);
    function ReadSetupFile(aFileName: string): Boolean;

  public
    { Public declarations }
    property LogList: TStrings read FLogList;

    procedure udp_AddLog(iClass: integer; sSubStr: string);
    procedure udp_SaveLog(str: string);
    procedure Delay(TickTime : Integer);
  end;

var

  frmMain: TfrmMain;
  c: oleVariant;
  r: oleVariant;
  c2: oleVariant;
  r2: oleVariant;


  LOG_SECTION: TCriticalSection;

implementation

{$R *.dfm}

function TfrmMain.ReadSetupFile(aFileName: string): Boolean;
var
  xIni: TIniFile;
begin
  Result := False;
  xIni := TIniFile.Create(aFileName);
  try
    FComPort_CG := xIni.ReadString('PORT INFO', 'PORT', 'COM1');

    udp_AddLog(LOG_INFO, 'Read Setup File Complete!');
    xIni.Free;
    Result := True;
  except
    on E: Exception do
    begin
      MessageDlg('Read Setup File Failed', mtWarning, [mbOK], 0);
      udp_AddLog(LOG_ERROR, 'Read Setup File Failed');
      xIni.Free;
    end;
  end;
end;

procedure TfrmMain.FormCreate(Sender: TObject);
begin
  gExePath := ExtractFilePath(Application.ExeName);
  gLogPath := gExePath;

  LOG_SECTION := TCriticalSection.Create;

  FLogList := TStringList.Create;

  FLogThread := TLogThread.Create;

  //Memo1.Lines.Clear;

  udp_AddLog(LOG_INFO, 'Program Start!');

  if not ReadSetupFile(gExePath + 'RS232.ini') then
  begin
    PostMessage(Handle, WM_CLOSE, 0, 0);
  end;

  FCGThread := TCGThread.Create(FComPort_CG);
end;

procedure TfrmMain.FormDestroy(Sender: TObject);
var
  endTime: longint;
begin
  udp_AddLog(LOG_INFO, 'Program Close!');

  endTime := GetCurrentTime;
  while (FLogList.Count > 0) and (Abs(endTime - GetCurrentTime) < 5000) do
  begin
    Application.ProcessMessages;
    Sleep(1);
  end;

  FLogThread.Terminate;
  FCGThread.Terminate;

  FLogList.Free;

  LOG_SECTION.Free;
end;

procedure TfrmMain.udp_AddLog(iClass: integer; sSubStr: string);
var
  ls_Log: string;
begin
  ls_Log := FormatDateTime('YYYY-MM-DD HH:NN:SS', Now) + ', ';

  case iClass of
    LOG_INFO: ls_Log := ls_Log + '[INFO] - ';
    LOG_WARNING: ls_Log := ls_Log + '[WARN] - ';
    LOG_ERROR: ls_Log := ls_Log + '[EROR] - ';
    else Exit;
  end;

  ls_Log := ls_Log + sSubStr;

  if Assigned(Log_Section) then
  begin
    Log_Section.Acquire;
    try
      FLogList.Add(ls_Log);
    finally
      Log_Section.Release;
    end;
  end
  else
    FLogList.Add(ls_Log);
end;

procedure TfrmMain.udp_SaveLog(str: string);
var
  ls_FileName: string;
  lh_File: TextFile;
  ls_Time: string;
  ls_Month: string;
  ls_Day: string;
begin
  ls_Time := FormatDateTime('YYYYMMDD', Now);
  ls_Month := Copy(ls_Time, 1, 6);
  ls_Day := Copy(ls_Time, 7, 2);
  if not DirectoryExists(gLogPath + 'System Log\') then
  begin
    if not ForceDirectories(gLogPath + 'System Log\') then
    begin
      Exception.Create('Cannot Create ' + gLogPath + 'System Log\');
      Exit;
    end;
  end;

  ls_FileName := gLogPath + 'System Log\' + ls_Time + '.log';
  AssignFile(lh_File, ls_FileName);
  if FileExists(ls_FileName) then
    Append(lh_File)
  else
    Rewrite(lh_File);

  WriteLn(lh_File, str);
  CloseFile(lh_File);
end;

procedure TfrmMain.udp_Delay(millisecs: Longint);
var
  endTime: longint;
begin
  endTime := GetCurrentTime;
  while Abs(endTime - GetCurrentTime) < millisecs do
  begin
    Application.ProcessMessages;
    Sleep(1);
  end;end;



procedure TfrmMain.Button5Click(Sender: TObject);
begin
  Label7.Caption := '수동송출중';
  //FCGThread.MakeCommand('V\6\1\1\\'+ #13#10);
  FCGThread.MakeCommand('E\Activecanvas.scene.play 1,0\\'+ #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button7Click(Sender: TObject);
begin
  //Label7.Caption := '';
  //FCGThread.MakeCommand('U\@' + Edit1.Text + '\N\2D Crawl 1\0\A\D\\trans Effect Out;\\' +  #13#10#10);
  //FCGThread.MakeCommand('U\@800001\N\2D Crawl 1\0\A\D\\trans Effect Out;\\' +  #13#10);
 FCGThread.MakeCommand('E\FrameBuffer(1).SceneByFilename("1").TransitionByName("Effect Out").Activate\\' +  #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button6Click(Sender: TObject);

begin

   //E좌휴헤프너 V015
  FCGThread.MakeCommand('V\5\3\1\1\'+ Edit3.Text +'\1\\' + #13#10);

  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;



procedure TfrmMain.Delay(TickTime : Integer);
var
  Past,Now: Integer;
begin
  Past := GetTickCount;
  repeat
  Now := GetTickCount;
  Application.ProcessMessages;
Until Now > Past + TickTime;
end;


procedure TfrmMain.Button1Click(Sender: TObject);
begin

  //FCGThread.MakeCommand('U\@12\N\2D Crawl 1\0\A\F\c:\tiker\rtf\'+ Edit3.Text +'.rtf\\'+ #13#10);
  FCGThread.MakeCommand('U\@12\N\2D Crawl 1\0\A\F\c:\1.rtf\\'+ #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button2Click(Sender: TObject);
begin

  FCGThread.MakeCommand('V\5\13\1\0\'+ Edit1.Text +'\0\'+ Edit2.Text + '\\' + #13#10);
  //FCGThread.MakeCommand('V\5\3\1\1\'+ Edit1.Text +'\1\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button3Click(Sender: TObject);
begin
  FCGThread.MakeCommand('E\Activecanvas.scene.play 1,0\\' + #13#10);
   // FCGThread.MakeCommand('Y\' + #213#243 + '1\\' + #13#10);
  //FCGThread.MakeCommand('Y\' + #249 + '\\' + #13#10);
  //FCGThread.MakeCommand('Y\' + #68 + #70#51 + '1\\' + #13#10);
  //FCGThread.MakeCommand('V\6\1\1\\'+ #13#10);
  //FCGThread.MakeCommand('V\5\13\1\0\'+ Edit1.Text +'\0\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button4Click(Sender: TObject);
begin
  FCGThread.MakeCommand('V\5\3\1\1\'+ Edit4.Text +'\1\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button9Click(Sender: TObject);
begin
  //FCGThread.MakeCommand('U\@' +Edit3.Text + '\N\Control\0\A\D\\trans Effect Out;\\' +  #13#10);
  //E\FrameBuffer(1).SceneByFilename("36").TransitionByName("Effect Out").Activate\\
  FCGThread.MakeCommand('E\set fb=FrameBuffer(ActiveFrameBuffer)~set n=fb.SceneByFilename('+ Edit1.Text +')~set p=n.TransitionByName("Effect Out")~p.Activate\\' +  #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button10Click(Sender: TObject);
begin
 FCGThread.MakeCommand('E\Activecanvas.scene.play 1,0\\'+ #13#10);
  //FCGThread.MakeCommand('V\6\1\1\\'+ #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button11Click(Sender: TObject);
begin
     FCGThread.MakeCommand('E\set WshShell=CreateObject ("WScript.Shell")~WshShell.SendKeys "%CD"~wait(0) ~WshShell.SendKeys "{tab}{tab}{tab}{tab}" ~WshShell.SendKeys "{right}" ~WshShell.SendKeys "{tab}{tab}{tab}{tab}{tab}{tab}{tab}{tab}{tab}{tab}{tab}" ~WshShell.SendKeys "{enter}"'
     + '~WshShell.SendKeys "{tab}{tab}{tab}{tab}{tab}" ~WshShell.SendKeys "' + Edit6.text  + '" ~WshShell.SendKeys "{enter}" ~WshShell.SendKeys "{tab}" ~WshShell.SendKeys "{enter}"\\'+ #13#10);
     FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button12Click(Sender: TObject);
begin

  FCGThread.MakeCommand('V\5\13\1\0\28\0\나토, 작전 지휘권 전면 행사\\' + #13#10);

  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button13Click(Sender: TObject);
begin

  FCGThread.MakeCommand('E\set scene = ActiveCanvas.Scene~set node = scene.Element("3D TEXT_1 LINE")~set template = node.Element(-1)~set templatetext = template.Text'
+ '~lstart=5 ~lend=10 ~set selection = templatetext.Selection~selection.Min lstart-1~selection.Max lend'
+ '~templatetext.Selection = selection~set selectionfont = templatetext.SelectionFont~selectionfont.Color = RGB(255,240,110)~templatetext.SelectionFont = selectionfont\\'
  + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button14Click(Sender: TObject);
begin

  FCGThread.MakeCommand('V\5\13\1\0\1\0\나토, 작전 지휘권'  + #9 + '[f3]asdas' +#9 + '[f0]' + '전면 행사\멕스라인\23456\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button15Click(Sender: TObject);
begin
FCGThread.MakeCommand('U\@1\N\3D\0\A\D\\cb3\speed7{ {\bkgx-25\bkgy0\fs35 \img D:/sbs golf.jpg;\y15경찰 관계자는 앞서 김씨가 현행범이 아니라 강제수사할 근거가 없어 철수했지만 오전 중으로 압수수색 영장을 청구해 수사할 방침이라고 말했다.}}{ {\img D:/sbs golf.jpg;\y15}}\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button16Click(Sender: TObject);
begin
  FCGThread.MakeCommand('V\5\13\1\0\4\0\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button18Click(Sender: TObject);
begin
  FCGThread.MakeCommand('E\FrameBuffer(1).SceneByFilename("4").TransitionByName("Effect Out").Activate\\' +  #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button17Click(Sender: TObject);
begin
  FCGThread.MakeCommand('U\@4\N\2D Crawl 1\0\A\D\{안녕하세요 장인중입니다 멕스라인에 왔습니다\loff \trans Effect Out;}\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

procedure TfrmMain.Button19Click(Sender: TObject);
begin
   FCGThread.MakeCommand('Y\Oþ1\\' + #13#10);
  FCGThread.ControlCode := CG_CONTROL_CODE_PLAY;
end;

End.
