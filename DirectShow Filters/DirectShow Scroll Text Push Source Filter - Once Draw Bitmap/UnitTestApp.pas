unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, ActiveX, Vcl.StdCtrls, Winapi.DirectShow9, WMUtils,
  WMTools, UnitTestConsts, RzCmboBx, Vcl.Samples.Spin, Vcl.ExtCtrls;

type
  TfrmTestApp = class(TForm)
    btnCreateScreen: TButton;
    btnSetFont: TButton;
    Label1: TLabel;
    fcbFontName: TRzFontComboBox;
    Label2: TLabel;
    edtFontSize: TEdit;
    Label3: TLabel;
    ccbFontColor: TColorBox;
    Label4: TLabel;
    ccbBackgroundColor: TColorBox;
    Label5: TLabel;
    edtFrameRate: TEdit;
    speScrollPixel: TSpinEdit;
    Label6: TLabel;
    edtScreenWidth: TEdit;
    edtScreenHeight: TEdit;
    Label7: TLabel;
    Label8: TLabel;
    memText: TMemo;
    procedure btnCreateScreenClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnSetFontClick(Sender: TObject);
    procedure fcbFontNameClick(Sender: TObject);
    procedure edtFontSizeChange(Sender: TObject);
    procedure ccbBackgroundColorClick(Sender: TObject);
    procedure edtFrameRateChange(Sender: TObject);
    procedure edtScreenWidthChange(Sender: TObject);
    procedure edtScreenHeightChange(Sender: TObject);
    procedure speScrollPixelChange(Sender: TObject);
    procedure memTextChange(Sender: TObject);
    procedure ccbFontColorClick(Sender: TObject);
  private
    { Private declarations }
    FScreenWidth: Integer;
    FScreenHeight: Integer;
    FText: String;
    FTextFont: TFont;
    FBackgroundColor: TColor;
    FFrameRate: Double;
    FScrollPixel: Integer;
    procedure DisplayTextInfo;
    procedure ApplyFont;
  public
    { Public declarations }
    property ScreenWidth: Integer read FScreenWidth;
    property ScreenHeight: Integer read FScreenHeight;
    property Text: String read FText;
    property TextFont: TFont read FTextFont;
    property BackgroundColor: TColor read FBackgroundColor;
    property FrameRate: Double read FFrameRate;
    property ScrollPixel: Integer read FScrollPixel;
  end;

var
  frmTestApp: TfrmTestApp;

implementation

{$R *.dfm}

uses UnitTestScreen;

procedure TfrmTestApp.btnSetFontClick(Sender: TObject);
var
  F: TFontDialog;
begin
  with TFontDialog.Create(Self) do
    try
      Font.Assign(FTextFont);
      Execute;
      FTextFont.Assign(Font);
    finally
      Free;
    end;

  DisplayTextInfo;
  ApplyFont;
end;

procedure TfrmTestApp.btnCreateScreenClick(Sender: TObject);
begin
  if not Assigned(frmTestScreen) then
  begin
    frmTestScreen := TfrmTestScreen.Create(Self);
    frmTestScreen.CreateGraph;
  end;
  frmTestScreen.Show;
end;

procedure TfrmTestApp.ccbBackgroundColorClick(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  FBackgroundColor := ccbBackgroundColor.Selected;

  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetBackgroundColor(FBackgroundColor);
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.ccbFontColorClick(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  FTextFont.Color := ccbFontColor.Selected;

  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetFontColor(FTextFont.Color);
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.FormCreate(Sender: TObject);
begin
  FScreenWidth  := 800;
  FScreenHeight := 600;

  FText := 'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10;
  FTextFont := TFont.Create;
  FTextFont.Name  := '¸¼Àº °íµñ';
  FTextFont.Size  := 72;
  FTextFont.Color := clWhite;

  FBackgroundColor := clBlack;
  FFrameRate       := 60;
  FScrollPixel     := 0;

  DisplayTextInfo;
end;

procedure TfrmTestApp.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FTextFont);
end;

procedure TfrmTestApp.memTextChange(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  if memText.Focused then
  begin
    FText := memText.Text;

    if Assigned(frmTestScreen) then
    begin
      HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
      if Failed(HR) then exit;

      HR := ScrollPushSource.SetText(PChar(FText));
      if Failed(HR) then exit;
    end;
  end;
end;

procedure TfrmTestApp.speScrollPixelChange(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  FScrollPixel := speScrollPixel.Value;

  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetScrollPixel(FScrollPixel);
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.DisplayTextInfo;
begin
  edtScreenWidth.Text  := IntToStr(FScreenWidth);
  edtScreenHeight.Text := IntToStr(FScreenHeight);

  fcbFontName.SelectedFont := FTextFont;
  edtFontSize.Text         := IntToStr(FTextFont.Size);
  ccbFontColor.Selected    := FTextFont.Color;

  ccbBackgroundColor.Selected := FBackgroundColor;
  edtFrameRate.Text           := FloatToStr(FFrameRate);
  speScrollPixel.Value        := FScrollPixel;
  memText.Text                := FText;
end;

procedure TfrmTestApp.ApplyFont;
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetFont(FTextFont.Handle);
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.edtFontSizeChange(Sender: TObject);
var
  FontSize: Integer;
begin
  if edtFontSize.Focused then
  begin
    FontSize := StrToIntDef(edtFontSize.Text, 0);
    if FontSize <= 0 then
      FontSize := Font.Size;

    FTextFont.Size := FontSize;
    ApplyFont;
  end;
end;

procedure TfrmTestApp.edtFrameRateChange(Sender: TObject);
var
  FrameRate: Double;
begin
  if edtFrameRate.Focused then
  begin
    FrameRate := StrToFloatDef(edtFrameRate.Text, 0);
    if FrameRate <= 0 then
      FrameRate := FFrameRate;

    FFrameRate := FrameRate;
  end;
end;

procedure TfrmTestApp.edtScreenHeightChange(Sender: TObject);
var
  H: Integer;
begin
  if edtScreenHeight.Focused then
  begin
    H := StrToIntDef(edtScreenHeight.Text, 0);
    if H <= 0 then
      H := FScreenHeight;

    FScreenHeight := H;
  end;
end;

procedure TfrmTestApp.edtScreenWidthChange(Sender: TObject);
var
  W: Integer;
begin
  if edtScreenWidth.Focused then
  begin
    W := StrToIntDef(edtScreenWidth.Text, 0);
    if W <= 0 then
      W := FScreenWidth;

    FScreenWidth := W;
  end;
end;

procedure TfrmTestApp.fcbFontNameClick(Sender: TObject);
begin
  FTextFont.Name := fcbFontName.FontName;
  ApplyFont;
end;

end.
