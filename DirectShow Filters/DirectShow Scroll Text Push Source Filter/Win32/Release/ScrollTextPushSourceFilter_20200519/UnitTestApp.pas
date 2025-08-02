unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, ActiveX, Vcl.StdCtrls, Winapi.DirectShow9, WMUtils,
  WMTools, UnitTestConsts, Vcl.Samples.Spin, Vcl.ExtCtrls;

type
  TfrmTestApp = class(TForm)
    btnCreateScreen: TButton;
    btnSetFont: TButton;
    Label1: TLabel;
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
    btnSetPosition: TButton;
    memLog: TMemo;
    edtPosition: TEdit;
    btnGetPosition: TButton;
    btnGetDuration: TButton;
    edtLineSpacing: TEdit;
    btnSetLineSpacing: TButton;
    Label9: TLabel;
    edtScrollRate: TEdit;
    btnPlay: TButton;
    btnPause: TButton;
    btn200: TButton;
    btn2: TButton;
    btn_2: TButton;
    btn_200: TButton;
    btn0: TButton;
    edtFontName: TEdit;
    Label10: TLabel;
    edtDisplayPos: TEdit;
    procedure btnCreateScreenClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnSetFontClick(Sender: TObject);
    procedure edtFontSizeChange(Sender: TObject);
    procedure ccbBackgroundColorClick(Sender: TObject);
    procedure edtFrameRateChange(Sender: TObject);
    procedure edtScreenWidthChange(Sender: TObject);
    procedure edtScreenHeightChange(Sender: TObject);
    procedure speScrollPixelChange(Sender: TObject);
    procedure memTextChange(Sender: TObject);
    procedure ccbFontColorClick(Sender: TObject);
    procedure btnSetPositionClick(Sender: TObject);
    procedure btnGetPositionClick(Sender: TObject);
    procedure btnGetDurationClick(Sender: TObject);
    procedure btnSetLineSpacingClick(Sender: TObject);
    procedure edtScrollRateChange(Sender: TObject);
    procedure btnPlayClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure btn200Click(Sender: TObject);
    procedure btn2Click(Sender: TObject);
    procedure btn_2Click(Sender: TObject);
    procedure btn_200Click(Sender: TObject);
    procedure btn0Click(Sender: TObject);
    procedure edtDisplayPosChange(Sender: TObject);
  private
    { Private declarations }
    FScreenWidth: Integer;
    FScreenHeight: Integer;
    FScreenDisplayPos: Integer;
    FText: String;
    FTextFont: TFont;
    FBackgroundColor: TColor;
    FFrameRate: Double;
    FScrollPixel: Integer;
    FScrollRate: Double;
    procedure DisplayTextInfo;
    procedure ApplyFont;
    procedure SetScrollPixel(APixelCount: Integer);
  public
    { Public declarations }
    property ScreenWidth: Integer read FScreenWidth;
    property ScreenHeight: Integer read FScreenHeight;
    property ScreenDisplayPos: Integer read FScreenDisplayPos;
    property Text: String read FText;
    property TextFont: TFont read FTextFont;
    property BackgroundColor: TColor read FBackgroundColor;
    property FrameRate: Double read FFrameRate;
    property ScrollPixel: Integer read FScrollPixel;
    property ScrollRate: Double read FScrollRate;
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

procedure TfrmTestApp.btnSetLineSpacingClick(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetLineSpacing(StrToIntDef(edtLineSpacing.Text, 0));
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.btnSetPositionClick(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetPosition(StrToIntDef(edtPosition.Text, 0));
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.btn_200Click(Sender: TObject);
begin
  SetScrollPixel(-200);
end;

procedure TfrmTestApp.btn_2Click(Sender: TObject);
begin
  SetScrollPixel(-2);
end;

procedure TfrmTestApp.btn0Click(Sender: TObject);
begin
  SetScrollPixel(0);
end;

procedure TfrmTestApp.btn200Click(Sender: TObject);
begin
  SetScrollPixel(200);
end;

procedure TfrmTestApp.btn2Click(Sender: TObject);
begin
  SetScrollPixel(2);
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

procedure TfrmTestApp.btnGetDurationClick(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
  Duration: Int64;
begin
  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.GetDuration(Duration);
    if Failed(HR) then exit;

    memLog.Lines.Add(Format('%d', [Duration]));
  end;
end;

procedure TfrmTestApp.btnGetPositionClick(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
  Position: Int64;
begin
  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.GetPosition(Position);
    if Failed(HR) then exit;

    memLog.Lines.Add(Format('%d', [Position]));
  end;
end;

procedure TfrmTestApp.btnPauseClick(Sender: TObject);
begin
  if Assigned(frmTestScreen) then
  begin
    frmTestScreen.WMFilterGraph.Pause;
  end;
end;

procedure TfrmTestApp.btnPlayClick(Sender: TObject);
begin
  if Assigned(frmTestScreen) then
  begin
    frmTestScreen.WMFilterGraph.Play;
  end;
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
  FScreenDisplayPos := 0;

  FText := '##########################'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
           'Test Scroll Text Push Source Filter'#13#10 +
{           'Test Scroll Text Push Source Filter'#13#10 +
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
           'Test Scroll Text Push Source Filter'#13#10 + }
           '##########################';

  FText := '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원'#13#10 +
           '헬기추락사고로순직한강원소방 항공대소속소방대원';


  FText := '서울동부지방검찰청은'#13#10 +
           '랜섬웨어에 감염된 컴퓨터 수리 비용을 부풀려'#13#10 +
           '돈을 더 챙긴 혐의로 업체 A사'#13#10 +
           '총괄본부장 변 모 씨를 구속했습니다.'#13#10 +
           #13#10 +
           ' 랜섬웨어는 시스템을 잠그거나 데이터를 암호화해 사용하지 못하도록 한 뒤, 이를 풀어주는 대가로 금전을 요구하는 악성 프로그램입니다.'#13#10 +
           #13#10 +
           ' 구속된 변 씨는 A 업체 지사장과 직원들에게 "수리를 의뢰한 업체들 컴퓨터의 랜섬웨어 피해 정도를 부풀리라"고 지시하는 방법으로'#13#10 +
           '부당이득을 챙긴 혐의를 받고 있습니다.'#13#10 +
           #13#10 +
           '    A 업체 직원 4명은 지난해 8∼10월'#13#10 +
           '병원 등 랜섬웨어 수리를 의뢰한 업체들의'#13#10 +
           '피해 정도를 부풀려 고쳐주고'#13#10 +
           '원래 비용보다 더 많은 돈을 받아낸 것으로 조사됐습니다.'#13#10 +
           #13#10 +
           '    이들은 피해 컴퓨터에 랜섬웨어를 추가로 심거나, 해커가 요구하는 비트코인 액수를'#13#10 +
           '더 크게 조작하는 등의 수법으로 고객을 속여'#13#10 +
           '1억 원가량을 챙겼습니다.'#13#10 +
           #13#10 +
           '###'#13#10;


  FTextFont := TFont.Create;
//  FTextFont.Name  := '맑은 고딕';
  FTextFont.Name  := '-윤고딕330';
//  FTextFont.Size  := 72;
  FTextFont.Size  := 68;
  FTextFont.Color := clWhite;

  FBackgroundColor := clBlack;
  FFrameRate       := 60;
  FScrollPixel     := 0;
  FScrollRate      := 0.2;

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
begin
  SetScrollPixel(speScrollPixel.Value);
end;

procedure TfrmTestApp.DisplayTextInfo;
begin
  edtScreenWidth.Text  := IntToStr(FScreenWidth);
  edtScreenHeight.Text := IntToStr(FScreenHeight);
  edtDisplayPos.Text   := IntToStr(FScreenDisplayPos);

  edtFontName.Text         := FTextFont.Name;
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

procedure TfrmTestApp.SetScrollPixel(APixelCount: Integer);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  FScrollPixel := APixelCount;

  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetScrollPixel(APixelCount);
    if Failed(HR) then exit;
  end;
end;

procedure TfrmTestApp.edtDisplayPosChange(Sender: TObject);
var
  P: Integer;
begin
  if edtDisplayPos.Focused then
  begin
    P := StrToIntDef(edtDisplayPos.Text, 0);
    if P <= 0 then
      P := FScreenDisplayPos;

    FScreenDisplayPos := P;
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

procedure TfrmTestApp.edtScrollRateChange(Sender: TObject);
var
  HR: HRESULT;
  ScrollPushSource: IScrollTextPushSource;
begin
  FScrollRate := StrToFloatDef(edtScrollRate.Text, 0);

  if Assigned(frmTestScreen) then
  begin
    HR := frmTestScreen.ScrollTextPushSource.QueryInterface(IID_ScrollTextPushSource, ScrollPushSource);
    if Failed(HR) then exit;

    HR := ScrollPushSource.SetScrollRate(FScrollRate);
    if Failed(HR) then exit;
  end;
end;

end.
