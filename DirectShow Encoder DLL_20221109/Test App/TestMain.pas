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

  procedure TaskProcessCallback(ATaskID: Integer; ATaskProcess: TDSETaskProcess); stdcall;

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
//  edSourceFile.Text      := 'D:\Media\XDCAM MXF\EBS\인코딩테스트1_5213093.mxf';
//  edDestinationFile.Text := 'D:\Media\XDCAM MXF\EBS\인코딩테스트1_5213093.mxf.wmv';
  edSourceFile.Text      := 'D:\Media\XDCAM MXF\EBS\등록테스트1_6098133.mxf';
  edDestinationFile.Text := 'D:\Media\XDCAM MXF\EBS\등록테스트1_6098133.mxf.wmv';
  edProfile.Text         := '..\..\Profiles\WMV\EBS_WMV.wep';

  DSETaskProcessCallback(@TaskProcessCallback);
end;

end.
