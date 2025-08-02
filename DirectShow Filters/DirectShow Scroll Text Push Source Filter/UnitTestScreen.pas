unit UnitTestScreen;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Winapi.DirectShow9, Winapi.ActiveX, WMTools, WMUtils, UnitTestConsts,
  Vcl.StdCtrls;

type
  TfrmTestScreen = class(TForm)
    WMVideoScreen: TWMVideoScreen;
    WMFilterGraph: TWMFilterGraph;
    procedure FormShow(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
  private
    { Private declarations }
    FScrollTextPushSource: IBaseFilter;
  public
    { Public declarations }
    procedure CreateGraph;
    procedure DestroyGraph;
//    procedure ReCreateGraph;

    property ScrollTextPushSource: IBaseFilter read FScrollTextPushSource;
  end;

var
  frmTestScreen: TfrmTestScreen;

implementation

uses UnitTestApp;

{$R *.dfm}

procedure TfrmTestScreen.CreateGraph;
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
  Output, Input: IPin;
begin
  WMVideoScreen.FilterGraph := WMFilterGraph;
  WMFilterGraph.Active := True;

  HR := CoCreateInstance(CLSID_ScrollTextPushSource, nil, CLSCTX_INPROC_SERVER, IID_IBaseFilter, FScrollTextPushSource);
  if Failed(HR) then exit;

  HR := FScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetScreenResolution(frmTestApp.ScreenWidth, frmTestApp.ScreenHeight);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetScreenDisplayPos(frmTestApp.ScreenDisplayPos);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetText(PChar(frmTestApp.Text));
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetFont(frmTestApp.TextFont.Handle);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetFontColor(frmTestApp.TextFont.Color);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetBackgroundColor(frmTestApp.BackgroundColor);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetFrameRate(frmTestApp.FrameRate);
  if Failed(HR) then exit;

  HR := ScrollPushSource.SetScrollPixel(frmTestApp.ScrollPixel);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.AddFilter(FScrollTextPushSource, 'ScrollTextPushSource');
  if Failed(HR) then exit;

  HR := FindPinOnFilter(FScrollTextPushSource, PINDIR_OUTPUT, Output);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(WMVideoScreen.Filter, PINDIR_INPUT, Input);
  if Failed(HR) then exit;

  WMFilterGraph.FilterGraph.Connect(Output, Input);
  WMFilterGraph.Play;
end;

procedure TfrmTestScreen.DestroyGraph;
begin
  WMFilterGraph.Stop;
  WMFilterGraph.ClearGraph;
  WMFilterGraph.Active := False;

  WMVideoScreen.FilterGraph := nil;

  FScrollTextPushSource := nil;
end;

procedure TfrmTestScreen.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  DestroyGraph;
  frmTestScreen := nil;
  Action := caFree;
end;

procedure TfrmTestScreen.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  ScrollPushSource: IScrollTextPushSource;
  PixelCount: Int64;
begin
  FScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
  if not Assigned(ScrollPushSource) then exit;

  ScrollPushSource.GetScrollPixel(PixelCount);
  case Key of
    VK_SPACE:
      if ssShift in Shift then Dec(PixelCount)
      else Inc(PixelCount);
    VK_UP: Inc(PixelCount);
    VK_DOWN: Dec(PixelCount);
    else exit;
  end;
  ScrollPushSource.SetScrollPixel(PixelCount)
end;

procedure TfrmTestScreen.FormShow(Sender: TObject);
begin
//  CreateGraph;
end;

end.
