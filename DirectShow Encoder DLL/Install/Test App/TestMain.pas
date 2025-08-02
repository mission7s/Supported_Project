unit TestMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ComCtrls,
  UnitDSEncoderConsts;

type
  TForm1 = class(TForm)
    edSourceFile: TEdit;
    edDestinationFile: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    pbEncode: TProgressBar;
    btnStart: TButton;
    Label3: TLabel;
    edProfile: TEdit;
    procedure FormCreate(Sender: TObject);
    procedure btnStartClick(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  Form1: TForm1;

  procedure TaskProcessCallback(ATaskID: Integer; ATaskProcess: TDSETaskProcess);

implementation

{$R *.dfm}

procedure TaskProcessCallback(ATaskID: Integer; ATaskProcess: TDSETaskProcess);
begin
  with Form1 do
  begin
    pbEncode.Position := ATaskProcess.Process;
  end;
end;

procedure TForm1.btnStartClick(Sender: TObject);
var
  Task: TDSETask;
begin
  FillChar(Task, SizeOf(TDSETask), #0);
  with Task do
  begin
    TaskID := 1;

    StrPCopy(SrcFileName, edSourceFile.Text);
    StrPCopy(DstFileName, edDestinationFile.Text);
    StrPCopy(ProfileName, edProfile.Text);
  end;

  DSEAddTask(@Task);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  edSourceFile.Text      := 'D:\Media\XDCAM MXF\테스트\20130311_108107.MXF';
  edDestinationFile.Text := 'D:\Media\XDCAM MXF\테스트\20130311_108107.wmv';
  edProfile.Text         := '..\..\Profiles\WMV\Custom.wep';

  DSETaskProcessCallback(@TaskProcessCallback);
end;

end.
