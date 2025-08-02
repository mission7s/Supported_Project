unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Winapi.DirectShow9, WMTools, WMUtils;

const
  CLSID_JPEGPushSource: TGUID = '{02669BE4-1CAD-495D-AEF5-4AB90290B6E9}';
  CLSID_JPEGPropertyPage: TGUID = '{0571AE61-5190-4442-B2FA-CDE6A19007BE}';

  IID_JPEGPushSource: TGUID = '{6C6B521C-3A92-45E1-806E-2DB72664D6F0}';

type
  IJPEGPushSource = interface(IunKnown)
  ['{6C6B521C-3A92-45E1-806E-2DB72664D6F0}']
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; stdcall;
    function SetText(Text: PChar): HRESULT; stdcall;
    function GetText(out Text: PChar): HRESULT; stdcall;
    function SetFont(FontHandle: HFont): HRESULT; stdcall;
    function GetFont(out FontHandle: HFont): HRESULT; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; stdcall;
    function SetLineSpacing(LineSpacing: Integer): HRESULT; stdcall;
    function GetLineSpacing(out LineSpacing: Integer): HRESULT; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
    function SetScrollPixel(PixelCount: Integer): HRESULT; stdcall;
    function GetScrollPixel(out PixelCount: Integer): HRESULT; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; stdcall;
    function SetPosition(Position: Integer): HRESULT; stdcall;
    function GetPosition(out Position: Integer): HRESULT; stdcall;
    function GetDuration(out Duration: Integer): HRESULT; stdcall;
  end;

type
  TForm4 = class(TForm)
    WMFilterGraph1: TWMFilterGraph;
    WMVideoScreen1: TWMVideoScreen;
    WMFilter1: TWMFilter;
    btnLoad: TButton;
    btnPlay: TButton;
    btnPause: TButton;
    btnStop: TButton;
    Memo1: TMemo;
    WMTrackBar: TWMTrackBar;
    Button1: TButton;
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
  Source: IJPEGPushSource;
  SourceOutPin: IPin;
begin
//  WMFilterGraph1.Stop;
//  WMFilterGraph1.Active := False;
//  WMFilterGraph1.ClearGraph;
  WMFilterGraph1.Active := True;
  HR := (WMFilter1 as IFileSourceFilter).Load('D:\User Data\Projects\2013\Supported Project\DirectShow Filters\DirectShow JPEG Source Filter\JPEG Sequence Files\4482310\02_3_오혜나 환자 수술_0000.jpg', nil);
//  HR := (WMFilter1 as IFileSourceFilter).Load('D:\User Data\Projects\2013\Supported Project\DirectShow Filters\DirectShow JPEG Source Filter\JPEG Sequence Files\4459145\-항체_0000.jpg', nil);
  if (Failed(HR)) then exit;

//  WMFilterGraph1.RenderFile('D:\User Data\Projects\2013\Supported Project\DirectShow Filters\DirectShow JPEG Source Filter\JPEG Sequence Files\4482310\02_3_오혜나 환자 수술_0000.jpg');
  HR := FindPinOnFilter(WMFilter1.Filter, PINDIR_OUTPUT, SourceOutPin);
  if (Failed(HR)) then exit;

  HR := WMFilterGraph1.FilterGraph.Render(SourceOutPin);
  if (Failed(HR)) then exit;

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
