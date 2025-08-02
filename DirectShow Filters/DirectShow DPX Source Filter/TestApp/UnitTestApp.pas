unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Winapi.DirectShow9, WMTools, WMUtils;

const
  CLSID_DPXPushSource: TGUID = '{A8EA54D2-1968-439F-8F42-25B5B99486D6}';
  CLSID_DPXPropertyPage: TGUID = '{DBEC3F04-27FB-41C2-894D-43EA8FEECFB6}';

  IID_DPXPushSource: TGUID = '{BF790316-8431-45DF-8878-5A1A3955CDD1}';

type
  IDPXPushSource = interface(IunKnown)
  ['{BF790316-8431-45DF-8878-5A1A3955CDD1}']
    function SetIsSequence(IsSequence: LongBool): HRESULT; stdcall;
    function GetIsSequence(out IsSequence: LongBool): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
  end;

type
  TForm4 = class(TForm)
    WMFilterGraph1: TWMFilterGraph;
    WMVideoScreen1: TWMVideoScreen;
    btnLoad: TButton;
    btnPlay: TButton;
    btnPause: TButton;
    btnStop: TButton;
    Memo1: TMemo;
    WMTrackBar: TWMTrackBar;
    Button1: TButton;
    WMFilter1: TWMFilter;
    procedure btnLoadClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure WMFilterGraph1GraphComplete(sender: TObject; Result: HRESULT;
      Renderer: IBaseFilter);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  Form4: TForm4;

implementation

{$R *.dfm}

procedure TForm4.btnLoadClick(Sender: TObject);
var
  HR: HResult;
  Source: IDPXPushSource;
  SourceOutPin: IPin;
begin
//  WMFilterGraph1.Stop;
//  WMFilterGraph1.Active := False;
//  WMFilterGraph1.ClearGraph;
  WMFilterGraph1.Active := True;
  HR := (WMFilter1 as IFileSourceFilter).Load('D:\A015C001_160316WQ.00086400.dpx', nil);
//  HR := (WMFilter1 as IFileSourceFilter).Load('D:\User Data\Projects\2013\Supported Project\DirectShow Filters\DirectShow JPEG Source Filter\JPEG Sequence Files\4459145\-항체_0000.jpg', nil);
  if (Failed(HR)) then exit;

  HR := (WMFilter1 as IDPXPushSource).SetFrameRate(23.976);
  if (Failed(HR)) then exit;

//  WMFilterGraph1.RenderFile('D:\User Data\Projects\2013\Supported Project\DirectShow Filters\DirectShow JPEG Source Filter\JPEG Sequence Files\4482310\02_3_오혜나 환자 수술_0000.jpg');
  HR := FindPinOnFilter(WMFilter1.Filter, PINDIR_OUTPUT, SourceOutPin);
  if (Failed(HR)) then exit;

  HR := WMFilterGraph1.FilterGraph.Render(SourceOutPin);
  if (Failed(HR)) then exit;

//  SaveGraphFile(WMFilterGraph1.FilterGraph, 'D:\1.grf');

  WMFilterGraph1.Pause;
end;

procedure TForm4.btnPauseClick(Sender: TObject);
begin
  WMFilterGraph1.Pause;
end;

procedure TForm4.btnPlayClick(Sender: TObject);
begin
  WMFilterGraph1.Play;
  Memo1.Lines.Add(Format('Start : %s', [FormatDateTime('hh:nn:ss:zzz', Now)]));
end;

procedure TForm4.btnStopClick(Sender: TObject);
begin
  WMFilterGraph1.Stop;
end;

procedure TForm4.Button1Click(Sender: TObject);
var
  MS: IMediaSeeking;
  Rate: Double;
begin
  WMFilterGraph1.QueryInterface(IMediaSeeking, MS);
  MS.SetRate(0.5);

  MS.GetRate(Rate);


{  if WMFilterGraph1.State = gsStopped then
    Memo1.Lines.Add('FilterGraph state is Stopped');
  if WMFilterGraph1.State = gsPaused then
    Memo1.Lines.Add('FilterGraph state is Paused');
  if WMFilterGraph1.State = gsPlaying then
    Memo1.Lines.Add('FilterGraph state is Playing'); }
end;

procedure TForm4.FormDestroy(Sender: TObject);
begin
  WMFilterGraph1.Stop;
  WMFilterGraph1.Active := False;
  WMFilterGraph1.ClearGraph;
end;

procedure TForm4.WMFilterGraph1GraphComplete(sender: TObject; Result: HRESULT;
  Renderer: IBaseFilter);
begin
  Memo1.Lines.Add(Format('End : %s', [FormatDateTime('hh:nn:ss:zzz', Now)]));
end;

end.
