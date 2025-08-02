unit UnitScrollTextPushSource;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, Vcl.Graphics, Vcl.Forms, WMBaseClass, WMUtils, Vcl.Dialogs;

const
  // Setup data for filter registration
  sudPinTypes : TRegPinTypes =
  (
  clsMajorType: @MEDIATYPE_Video;
  clsMinorType: @MEDIASUBTYPE_RGB24
  );

  // pins info
  sudpPins : array[0..0] of TRegFilterPins =
  (
   (
    strName: 'Output';         // Pins string name
    bRendered: False;          // Is it rendered
    bOutput: True;             // Is it an output
    bZero: False;              // Are we allowed none
    bMany: False;              // And allowed many
    oFilter: @GUID_NULL;       // Connects to filter
    strConnectsToPin: '';      // Connects to pin
    nMediaTypes: 1;            // Number of types
    lpMediaType: @sudPinTypes  // Pin information
   )
  );

const
  CLSID_ScrollTextPushSource: TGUID = '{B9D1BD49-8E1B-4E01-AC25-BDE4C11ECBE9}';
  CLSID_ScrollTextPropertyPage: TGUID = '{61CFCAA1-CEBB-4A51-BBF8-9A8DD141E08E}';

  IID_ScrollTextPushSource: TGUID = '{C460FBF4-955D-46E9-88A3-10001D5DA2ED}';

type
  IScrollTextPushSource = interface(IunKnown)
  ['{C460FBF4-955D-46E9-88A3-10001D5DA2ED}']
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; stdcall;
    function SetScreenDisplayPos(DisplayPos: Integer): HRESULT; stdcall;
    function GetScreenDisplayPos(out DisplayPos: Integer): HRESULT; stdcall;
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
    function SetScrollPixel(PixelCount: Int64): HRESULT; stdcall;
    function GetScrollPixel(out PixelCount: Int64): HRESULT; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; stdcall;
    function SetPosition(Position: Int64): HRESULT; stdcall;
    function GetPosition(out Position: Int64): HRESULT; stdcall;
    function GetDuration(out Duration: Int64): HRESULT; stdcall;
  end;

  // TScrollTextPushSourceStream class
  TScrollTextPushSourceStream = class(TBCSourceStream)
  private
    function GetDIBLineSize(BitCount, Width: Integer): Integer;
    procedure DrawTextBitmap;
  protected
    FSharedState: TBCCritSec;
	  FParamLock: TBCCritSec;       // Private critical section
    FSampleTime: TReferenceTime;  // The time to be stamped on each sample
    FFirstSampleDelivered: Boolean;
    FDebugFillColor: Byte;
    FCookie: IntPtr;

    FTextBitmap: TBitmap;
    FTextScrollSkip: Double;

    FScreenWidth: Integer;
    FScreenHeight: Integer;
    FScreenDisplayPos: Integer;
    FText: String;
    FSaveFontHandle: HFONT;
    FFontHandle: HFont;
    FFontColor: TColor;
    FBackgroundColor: TColor;
    FFrameRate: double;
    FScrollPixel: Int64;
    FScrollRate: Double;
    FLineSpacing: Integer;
  public
    constructor Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
    destructor Destroy; override;

    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult; override; stdcall;

    function FillBuffer(Sample: IMediaSample): HRESULT; override;
    function DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT; override;
    function GetMediaType(MediaType: PAMMediaType): HRESULT; override;
    function DoBufferProcessingLoop: HRESULT; override;
    function Deliver(Sample: IMediaSample): HRESULT; override;

    // resets the stream time to zero.
    function Active: HRESULT; override;

    // Quality control
	  // Not implemented because we aren't going in real time.
	  // If the file-writing filter slows the graph down, we just do nothing, which means
	  // wait until we're unblocked. No frames are ever dropped.
    function Notify(pSelf: IBaseFilter; q: TQuality): HRESULT; override; stdcall;

	  //	Control interface methods
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function SetScreenDisplayPos(DisplayPos: Integer): HRESULT; virtual; stdcall;
    function GetScreenDisplayPos(out DisplayPos: Integer): HRESULT; virtual; stdcall;
    function SetText(Text: PChar): HRESULT; virtual; stdcall;
    function GetText(out Text: PChar): HRESULT; virtual; stdcall;
    function SetFont(FontHandle: HFONT): HRESULT; virtual; stdcall;
    function GetFont(out FontHandle: HFONT): HRESULT; virtual; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; virtual; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; virtual; stdcall;
    function SetLineSpacing(LineSpacing: Integer): HRESULT; virtual; stdcall;
    function GetLineSpacing(out LineSpacing: Integer): HRESULT; virtual; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; virtual; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; virtual; stdcall;
    function SetScrollPixel(PixelCount: Int64): HRESULT; virtual; stdcall;
    function GetScrollPixel(out PixelCount: Int64): HRESULT; virtual; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; virtual; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; virtual; stdcall;
    function SetPosition(Position: Int64): HRESULT; virtual; stdcall;
    function GetPosition(out Position: Int64): HRESULT; virtual; stdcall;
    function GetDuration(out Duration: Int64): HRESULT; virtual; stdcall;

    // Resets the stream time to zero
    function OnThreadStartPlay: HRESULT; override;
    function GetCurrentPosition(out pCurrent: int64): HRESULT; stdcall;
  end;

  // TScrollTextPushSource class
  TScrollTextPushSource = class(TBCSource, IScrollTextPushSource)
  private
    FSourceStream: TScrollTextPushSourceStream;
  public
    constructor Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;
    destructor Destroy; override;

    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult; override; stdcall;

    function Pause: HRESULT; override; stdcall;
    function Run(tStart: TReferenceTime): HRESULT; virtual; stdcall;

	  //	Control interface methods
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function SetScreenDisplayPos(DisplayPos: Integer): HRESULT; virtual; stdcall;
    function GetScreenDisplayPos(out DisplayPos: Integer): HRESULT; virtual; stdcall;
    function SetText(Text: PChar): HRESULT; virtual; stdcall;
    function GetText(out Text: PChar): HRESULT; virtual; stdcall;
    function SetFont(FontHandle: HFONT): HRESULT; virtual; stdcall;
    function GetFont(out FontHandle: HFONT): HRESULT; virtual; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; virtual; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; virtual; stdcall;
    function SetLineSpacing(LineSpacing: Integer): HRESULT; virtual; stdcall;
    function GetLineSpacing(out LineSpacing: Integer): HRESULT; virtual; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; virtual; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; virtual; stdcall;
    function SetScrollPixel(PixelCount: Int64): HRESULT; virtual; stdcall;
    function GetScrollPixel(out PixelCount: Int64): HRESULT; virtual; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; virtual; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; virtual;stdcall;
    function SetPosition(Position: Int64): HRESULT; virtual; stdcall;
    function GetPosition(out Position: Int64): HRESULT; virtual; stdcall;
    function GetDuration(out Duration: Int64): HRESULT; virtual; stdcall;
  end;

implementation

// TScrollTextPushSource class
constructor TScrollTextPushSourceStream.Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
begin
  inherited Create(ObjectName, hr, Filter, Name);

  FSharedState := TBCCritSec.Create;
  FParamLock := TBCCritSec.Create;

	FFirstSampleDelivered := False;
	FSampleTime				    := 0;
	FDebugFillColor			  := 0;

  FScreenWidth      := 800;
  FScreenHeight     := 600;
  FScreenDisplayPos := 0;
  FFrameRate        := 60;

  FTextBitmap := TBitmap.Create;
  FTextBitmap.PixelFormat := pf24bit;
  FTextBitmap.Width := FScreenWidth;
  FTextBitmap.Height := FScreenHeight;

{  FTextBitmap.Canvas.Font.Name := '맑은 고딕';
  FTextBitmap.Canvas.Font.Size := 100;
  FTextBitmap.Canvas.Font.Color := clBlack; }
//  FTextBitmap.Canvas.Brush.Color := clBlack;

  FTextScrollSkip := 0;//FDrawRect.Bottom;

{  FText := '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'#13#10 +
               '동해물과 백두산이'#13#10'마르고 닳도록'#13#10'하느님이 보우하사'#13#10'우리나라 만세'; }

  FScrollPixel := 1;
  FScrollRate  := 0.2;
  FLineSpacing := 10;
end;

destructor TScrollTextPushSourceStream.Destroy;
begin
//  FTextBitmap.Canvas.Font.Handle := 0;
  FreeAndNil(FTextBitmap);
  FreeAndNil(FParamLock);
  FreeAndNil(FSharedState);
  inherited;// Destroy;
end;

function TScrollTextPushSourceStream.GetDIBLineSize(BitCount, Width: Integer): Integer;
begin
  if BitCount = 15 then
    BitCount := 16;
  Result := ((BitCount * Width + 31) div 32) * 4;
end;

procedure TScrollTextPushSourceStream.DrawTextBitmap;
var
  R: TRect;
  TempList, DrawList: TStringList;
  I, DrawHeight: Integer;
  DrawText: PChar;

  procedure Split(AText: String; AWidth: Integer; ALines: TStringList);
  var
    Line: String;
    i, j, x, y: Integer;
    Find: Boolean;
  begin
    with FTextBitmap.Canvas do
    begin
      if TextWidth(AText) > AWidth then
      begin
        x := 1; y := -1;
        for i := 0 to Length(AText) do
        begin
          y := y + 1;
          if TextWidth(Copy(AText, x, y)) > AWidth then
          begin
            Line := Copy(AText, x, y - 1);
            Find := False;
            for j := Length(Line) downto 1 do
            begin
              if (CharInSet(Line[j], [' '])) then
              begin
                Line := Copy(Line, 1, j);
                Find := True;
                break;
              end;
            end;
            ALines.Add(Line);
            Inc(DrawHeight, TextHeight(Line) + FLineSpacing);
            if Find then
            begin
              x := (y + x) - (y - j);
              y := 0;
            end
            else
            begin
              x := (y + x) - 1;
              y := 0;
            end;
          end;
        end;
//        if Length(AText) <> x then
        if Length(AText) >= x then
        begin
          for i := 0 to Length(AText) do
          begin
            y := y + 1;
            if TextWidth(Copy(AText, x, y)) > AWidth then
            begin
              Line := Copy(AText, x, y - 1);
              Find := False;
              for j := Length(Line) downto 1 do
              begin
                if (CharInSet(Line[j], [' '])) then
                begin
                  Line := Copy(Line, 1, j-1);
                  Find := True;
                  break;
                end;
              end;
              ALines.Add(Line);
              Inc(DrawHeight, TextHeight(Line) + FLineSpacing);
              if Find then
              begin
                x := (y + x) - (y - j);
                y := 0;
              end
              else
              begin
                x := (y + x) - 1;
                y := 0;
              end;
            end;
          end;
          Line := Copy(AText, x, Length(AText) - x + 1);
          ALines.Add(Line);
          Inc(DrawHeight, TextHeight(Line) + FLineSpacing);
        end;
      end
      else
      begin
        ALines.Add(AText);
        if AText = '' then
          AText := ' ';
        Inc(DrawHeight, TextHeight(AText) + FLineSpacing);
      end;
    end;
  end;

begin
  FParamLock.Lock;
  try
//    FTextBitmap.Width  := 800;
//    FTextBitmap.Height := 600;
//    FTextBitmap.PixelFormat := pf24bit;
//    SelectObject(FTextBitmap.Canvas.Font.Handle, FFontHandle);

//    FTextBitmap.Canvas.Font. := createf .Handle := FFontHandle;
//    FTextBitmap.Canvas.Font.Color := FFontColor;

//    GetObject(FFontHandle, SizeOf(LogFont), @LogFont);
//    LogFont.lfQuality := ANTIALIASED_QUALITY;
//    FTextBitmap.Canvas.Font.Handle := CreateFontIndirect(LogFont);
//    FTextBitmap.Canvas.Font := MakeFontFromHFont(FFontHandle);

//    SelectObject(FTextBitmap.Canvas.Handle, FFontHandle);

//    FTextBitmap.PixelFormat := pf24bit;
//    FTextBitmap.Canvas.Font.Name := '맑은 고딕';
//    FTextBitmap.Canvas.Font.Size := 100;
//    FTextBitmap.Canvas.Font.Color := clWhite;

    R := Rect(0, 0, FTextBitmap.Width, FTextBitmap.Height);
    FTextBitmap.Canvas.Brush.Color := FBackgroundColor;
    FTextBitmap.Canvas.FillRect(R);

    DrawHeight := FScreenDisplayPos;
    TempList := TStringList.Create;
    try
      TempList.Text := FText;
      DrawList := TStringList.Create;
      try
        for I := 0 to TempList.Count - 1 do
          Split(TempList[I], FScreenWidth, DrawList);

        FTextBitmap.Width  := FScreenWidth;
        FTextBitmap.Height := DrawHeight + FScreenHeight + 1;

        DrawHeight := FScreenDisplayPos;
        for I := 0 to DrawList.Count - 1 do
        begin
          DrawText := PChar(DrawList[I]);
          TextOut(FTextBitmap.Canvas.Handle, 0, DrawHeight, DrawText, Length(DrawList[I]));
          if DrawText = '' then
            DrawText := ' ';
          Inc(DrawHeight, FTextBitmap.Canvas.TextHeight(DrawText) + FLineSpacing);
        end;

//        ShowMessage(DrawList.Text);
      finally
        FreeAndNil(TempList);
      end;
    finally
      FreeAndNil(TempList);
    end;

{//    SetTextColor(FTextBitmap.Canvas.Handle, RGB(0, 0, 0));
//    R := Rect(0, 0, FScreenWidth, FScreenHeight);
    DrawTextEx(FTextBitmap.Canvas.Handle, PChar(FText), Length(FText), R, DT_WORDBREAK or DT_LEFT or DT_TOP or DT_CALCRECT, nil);
    FTextBitmap.Width  := FScreenWidth;
    FTextBitmap.Height := R.Bottom + FScreenHeight + 1;

//    R.Top := R.Top - FTextScrollSkip;
    DrawTextEx(FTextBitmap.Canvas.Handle, PChar(FText), Length(FText), R, DT_WORDBREAK or DT_LEFT or DT_TOP, nil); }
//    FTextBitmap.SaveToFile('C:\1.bmp');
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.Active: HRESULT;
begin
  // This lock must be held because the function
  // uses FSampleTime, FFirstSampleDelivered
  // and m_llSampleMediaTimeStart.
  FSharedState.Lock;
  try
    Result := inherited Active;
    if Failed(Result) then exit;

    FSampleTime := 0;
    FFirstSampleDelivered := False;

    Result := S_OK;
  finally
    FSharedState.UnLock;
  end;
end;

function TScrollTextPushSourceStream.FillBuffer(Sample: IMediaSample): HRESULT;
var
  PData: PByte;
  PVI: PVideoInfoHeader;
  BufSize: Longint;
  Start, Stop: REFERENCE_TIME;
  ActualLength: Integer;
  MediaStart, MediaStop: REFERENCE_TIME;

  R: TRect;
begin
  if (Sample = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

	// This lock must be held because this function uses
  // FSampleTime, FFirstSampleDelivered and
  // m_llSampleMediaTimeStart.
  FSharedState.Lock;
  try
    Result := Sample.GetPointer(PData);
    if Failed(Result) then exit;

    BufSize := Sample.GetSize;

    PVI := AMMediaType.pbFormat;

    // Set the sample's time stamps.
    Start := FSampleTime;
    Stop  := Start + PVI.AvgTimePerFrame;
    FSampleTime := Stop;

//    WriteLog(Format('%d, %d', [Start, Stop]));
//    exit;

    ActualLength := BufSize;
    Result := Sample.SetTime(@Start, @Stop);
    if Failed(Result) then exit;

    //	set actual length
    Result := Sample.SetActualDataLength(ActualLength);
    if Failed(Result) then exit;

    // Set the sample's properties.
    Result := Sample.SetPreroll(False);
    if Failed(Result) then exit;

    Result := Sample.SetMediaType(nil);
    if Failed(Result) then exit;

    Result := Sample.SetDiscontinuity(not FFirstSampleDelivered);
    if Failed(Result) then exit;

    Result := Sample.SetSyncPoint(True);
    if Failed(Result) then exit;

    // Set media times
    MediaStart := llMulDiv(Start, PVI.AvgTimePerFrame, UNITS, 0);	// in samples
    MediaStop  := llMulDiv(Stop, PVI.AvgTimePerFrame, UNITS, 0);	// in samples

    Result := Sample.SetMediaTime(@MediaStart, @MediaStop);
    if Failed(Result) then exit;

    FParamLock.Lock;
    try
//      if (m_pCallback)
//      {
//        hr = m_pCallback->FillBuffer(pSample, m_Cookie);
//      }
//      else
//      {
{        //	for debug. fill solid color
        FillMemory(PData, BufSize, FDebugFillColor);
        FDebugFillColor := 255 - FDebugFillColor;
        Result := S_OK; }
//      }

{      R := FDrawRect;
//      FTextBitmap.Canvas.FillRect(FDrawRect);

      R.Top := R.Top + FTextScrollSkip;
//      FTextBitmap.Canvas.TextRect(R, FText, [tfWordBreak]);
      DrawTextEx(FTextBitmap.Canvas.Handle, PChar(FText), Length(FText), R, DT_WORDBREAK or DT_LEFT or DT_CALCRECT, nil);
      R.Bottom := 599;
      DrawTextEx(FTextBitmap.Canvas.Handle, PChar(FText), Length(FText), R, DT_WORDBREAK or DT_LEFT, nil);
//      Move(FTextBitmap.ScanLine[FTextBitmap.Height - 1]^, PData^, BufSize);
      CopyMemory(PData, FTextBitmap.ScanLine[FTextBitmap.Height - 1], BufSize);
      Dec(FTextScrollSkip, 10); }


//      BitBlt(FTextBitmap.Canvas.Handle, 0, 0, FTextBitmap.Width - 1, FTextBitmap.Height - 1,
//             FTextBitmap.Canvas.Handle, 0, FTextScrollSkip, SRCCOPY);
//      CopyMemory(PData, FTextBitmap.ScanLine[FTextBitmap.Height - 1], BufSize);

      FTextScrollSkip := FTextScrollSkip + (FScrollPixel * FScrollRate);
//      Inc(FTextScrollSkip, Trunc(FScrollPixel / 4));
      if (FTextScrollSkip < 0) then
        FTextScrollSkip := 0
      else if (FTextScrollSkip > FTextBitmap.Height - FScreenHeight - 1) then
        FTextScrollSkip := FTextBitmap.Height - FScreenHeight - 1;

      if (FTextScrollSkip >= 0) and ((FScreenHeight + FTextScrollSkip) < FTextBitmap.Height) then
      begin
//        CopyMemory(PData, FTextBitmap.ScanLine[FScreenHeight + FTextScrollSkip], BufSize);
        Move(FTextBitmap.ScanLine[FScreenHeight + Round(FTextScrollSkip)]^, PData^, BufSize);
      end;

      Result := S_OK;
    finally
      FParamLock.UnLock;
    end;

    FFirstSampleDelivered := True;
  finally
    FSharedState.UnLock;
  end;
end;

function TScrollTextPushSourceStream.DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT;
var
  PVI: PVideoInfoHeader;
  Actual: TAllocatorProperties;
begin
  if (Allocator = nil) or (Properties = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  FFilter.StateLock.Lock;
  try
    PVI := AMMediaType.pbFormat;

    // Ensure a minimum number of buffers
    if (Properties.cBuffers = 0) then
      Properties.cBuffers := 2;
    Properties.cbBuffer := PVI.bmiHeader.biSizeImage;

    // Ask the allocator to reserve us the memory
    Result := Allocator.SetProperties(Properties^, Actual);
    if Failed(Result) then exit;

    // Is this allocator unsuitable
    if (Actual.cbBuffer < Properties.cbBuffer) then
      Result := E_FAIL
	  else Result := S_OK;
  finally
    FFilter.StateLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetMediaType(MediaType: PAMMediaType): HRESULT;
var
  PVI: PVideoInfoHeader;
begin
  FFilter.StateLock.Lock;
  try
    if (MediaType = nil) then
    begin
      Result := E_POINTER;
      Exit;
    end;

    // Allocate enough room for the VIDEOINFOHEADER and the color tables
    MediaType^.cbFormat := SizeOf(TVideoInfoHeader);
    PVI := CoTaskMemAlloc(MediaType^.cbFormat);
    if (PVI = nil) then
    begin
      Result := E_OUTOFMEMORY;
      Exit;
    end;

    ZeroMemory(PVI, MediaType^.cbFormat);
//    PVI^.AvgTimePerFrame := UNITS div 60;
    PVI^.AvgTimePerFrame := Trunc(UNITS / FFrameRate);

    with PVI^.bmiHeader do
    begin
      biSize := sizeof (PVI^.bmiHeader);
      biBitCount := 24;
      biPlanes := 1;
      biWidth := FScreenWidth;
      biHeight := FScreenHeight;
      biSizeImage := GetBitmapSize(@PVI^.bmiHeader);//GetDIBLineSize(biBitCount, biWidth) * biHeight * biPlanes;
    end;

    MediaType^.majortype := MEDIATYPE_Video;
    MediaType^.formattype := FORMAT_VideoInfo;
    // Work out the GUID for the subtype from the header info.
    MediaType^.subtype := MEDIASUBTYPE_RGB24;
    MediaType^.bTemporalCompression := False;
    MediaType^.bFixedSizeSamples := True;
    MediaType^.pbFormat := PVI;
    MediaType^.lSampleSize := PVI^.bmiHeader.biSizeImage;

    Result := S_OK;
  finally
    FFilter.StateLock.UnLock;
  end;

//  Result := inherited GetMediaType(MediaType);
//  WriteLog(GUIDToString(FMediaParams^.majortype));
//  WriteLog(GUIDToString(MediaType^.majortype));
//  CopyMemory(MediaType, FMediaParams, SizeOf(TAMMediaType));
//  WriteLog(GUIDToString(MediaType^.majortype));
//  Result := S_OK;
end;

function TScrollTextPushSourceStream.DoBufferProcessingLoop: HRESULT;
var
  com: TThreadCommand;
  Sample: IMediaSample;
begin

  OnThreadStartPlay;
  repeat
  begin
	  while not CheckRequest(com) do
    begin
	    Result := GetDeliveryBuffer(Sample, nil, nil, 0);
	    if FAILED(result) then
      begin
        Sleep(1);
		    continue;	// go round again. Perhaps the error will go away
			            // or the allocator is decommited & we will be asked to
			            // exit soon.
	    end;

	    // Virtual function user will override.
	    Result := FillBuffer(Sample);

	    if (Result = S_OK) then
      begin
     		Result := Deliver(Sample);
        Sample := nil;
        // downstream filter returns S_FALSE if it wants us to
        // stop or an error if it's reporting an error.
        if (Result <> S_OK) then
        begin
        {$IFDEF DEBUG}
          DbgLog(format('Deliver() returned %08x; stopping', [Result]));
        {$ENDIF}
          Result := S_OK;
          Exit;
        end;
	    end else
        if (Result = S_FALSE) then
        begin
          // derived class wants us to stop pushing data
          Sample := nil;
		      DeliverEndOfStream;
		      Result := S_OK;
          Exit;
	      end else
        begin
          // derived class encountered an error
          Sample := nil;
          {$IFDEF DEBUG}
            DbgLog(format('Error %08lX from FillBuffer!!!', [Result]));
          {$ENDIF}
          DeliverEndOfStream;
          FFilter.NotifyEvent(EC_ERRORABORT, Result, 0);
          Exit;
	      end;
        // all paths release the sample
	  end;

    // For all commands sent to us there must be a Reply call!

	  if ((com = CMD_RUN) or (com = CMD_PAUSE)) then
    begin
	    FThread.Reply(NOERROR);
      end
      else
      if (com <> CMD_STOP) then
      begin
	      Fthread.Reply(DWORD(E_UNEXPECTED));
      {$IFDEF DEBUG}
	      DbgLog('Unexpected command!!!');
      {$ENDIF}
      end
  end until (com = CMD_STOP);
  Result := S_FALSE;
end;

function TScrollTextPushSourceStream.Deliver(Sample: IMediaSample): HRESULT;
begin
  Result := inherited Deliver(Sample);
end;

function TScrollTextPushSourceStream.SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FScreenWidth  := ScreenWidth;
    FScreenHeight := ScreenHeight;

    FTextBitmap.Width  := FScreenWidth;
    FTextBitmap.Height := FScreenHeight;

    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    ScreenWidth  := FScreenWidth;
    ScreenHeight := FScreenHeight;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetScreenDisplayPos(DisplayPos: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FScreenDisplayPos  := DisplayPos;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetScreenDisplayPos(out DisplayPos: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    DisplayPos  := FScreenDisplayPos;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetText(Text: PChar): HRESULT;
begin
  FParamLock.Lock;
  try
    FText := String(Text);
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetText(out Text: PChar): HRESULT;
begin
  FParamLock.Lock;
  try
    Text := PChar(FText);
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetFont(FontHandle: HFONT): HRESULT;
var
  A: TFont;

  procedure SetFontSmoothing(var AFontHandle: HFont);
  var
    tagLOGFONT: TLogFont;
  begin
    GetObject(
      AFontHandle,
      SizeOf(TLogFont),
      @tagLOGFONT);
    tagLOGFONT.lfQuality  := ANTIALIASED_QUALITY;
    AFontHandle := CreateFontIndirect(tagLOGFONT);
  end;

begin
  FParamLock.Lock;
  try
    FFontHandle := FontHandle;
    SetFontSmoothing(FontHandle);
    FTextBitmap.Canvas.Font.Handle := FontHandle;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetFont(out FontHandle: HFONT): HRESULT;
begin
  FParamLock.Lock;
  try
    FontHandle := FFontHandle;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetFontColor(FontColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    FFontColor := FontColor;
    FTextBitmap.Canvas.Font.Color := FFontColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetFontColor(out FontColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    FontColor := FFontColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetLineSpacing(LineSpacing: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FLineSpacing := LineSpacing;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetLineSpacing(out LineSpacing: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    LineSpacing := FLineSpacing;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetBackgroundColor(BackgroundColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    FBackgroundColor := BackgroundColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    BackgroundColor := FBackgroundColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetFrameRate(FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FFrameRate := FrameRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetFrameRate(out FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FrameRate := FFrameRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetScrollPixel(PixelCount: Int64): HRESULT;
var
  HR: HResult;
  Sample: IMediaSample;
  PVI: PVideoInfoHeader;
begin
  FParamLock.Lock;
  try
    FScrollPixel := PixelCount;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetScrollPixel(out PixelCount: Int64): HRESULT;
begin
  FParamLock.Lock;
  try
    PixelCount := FScrollPixel;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetScrollRate(Rate: Double): HRESULT;
begin
  FParamLock.Lock;
  try
    FScrollRate := Rate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetScrollRate(out Rate: Double): HRESULT;
begin
  FParamLock.Lock;
  try
    Rate := FScrollRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.SetPosition(Position: Int64): HRESULT;
begin
  FParamLock.Lock;
  try
    FTextScrollSkip := Position;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetPosition(out Position: Int64): HRESULT;
begin
  FParamLock.Lock;
  try
    if (FTextScrollSkip < 0) then
      Position := 0
    else if (FTextScrollSkip > FTextBitmap.Height - FScreenHeight - 1) then
      Position := FTextBitmap.Height - FScreenHeight - 1
    else Position := Trunc(FTextScrollSkip);

    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetDuration(out Duration: Int64): HRESULT;
begin
  FParamLock.Lock;
  try
    Duration := FTextBitmap.Height - FScreenHeight - 1;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TScrollTextPushSourceStream.OnThreadStartPlay: HRESULT;
begin
  Result := inherited OnThreadStartPlay;
  DrawTextBitmap;
end;

function TScrollTextPushSourceStream.GetCurrentPosition(out pCurrent: int64): HRESULT;
begin
  FSharedState.Lock;
  try
		if (pCurrent > 0) then
		begin
			pCurrent := FSampleTime;
		end;
  finally
    FSharedState.UnLock;
  end;
  Result := S_OK;
end;

function TScrollTextPushSourceStream.Notify(pSelf: IBaseFilter; q: TQuality): HRESULT;
begin
  Result := inherited Notify(pSelf, q);
  Result := E_FAIL;
end;

// TScrollTextPushSource class
constructor TScrollTextPushSource.Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
begin
//  WriteLog('1');
  inherited Create(Name, unk, clsid, hr);

//  WriteLog('2');
  FSourceStream := TScrollTextPushSourceStream.Create('Output', hr, Self, 'Output');
//  WriteLog('3');
  if not Assigned(FSourceStream) then
  begin
    hr := E_OUTOFMEMORY;
  end;
end;

constructor TScrollTextPushSource.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var
  HR: HRESULT;
begin
  Create(Factory.Name, Controller, Factory.ClassID, HR);
end;

destructor TScrollTextPushSource.Destroy;
begin
//  WriteLog('TScrollTextPushSource.Destroy');
  FreeAndNil(FSourceStream);
  inherited;
end;

function TScrollTextPushSource.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, IID_ScrollTextPushSource) then
  begin
    if GetInterface(IID_ScrollTextPushSource, Obj) then Result := S_OK
    else Result := E_NOINTERFACE;
  end
  else
  begin
    Result := inherited NonDelegatingQueryInterface(IID,Obj);
  end;

//  if IsEqualGUID(IID, IID_ScrollTextPushSource) then
//  begin
//    Result := GetInterface(IScrollTextPushSource, Obj);
//    exit;
//  end;
//
//  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TScrollTextPushSource.Pause: HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  Result := inherited Pause;
end;

function TScrollTextPushSource.Run(tStart: TReferenceTime): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  Result := inherited Run(tStart);
end;

function TScrollTextPushSource.SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScreenResolution(ScreenWidth, ScreenHeight);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScreenResolution(ScreenWidth, ScreenHeight);
end;

function TScrollTextPushSource.SetScreenDisplayPos(DisplayPos: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScreenDisplayPos(DisplayPos);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetScreenDisplayPos(out DisplayPos: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScreenDisplayPos(DisplayPos);
end;

function TScrollTextPushSource.SetText(Text: PChar): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetText(Text);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetText(out Text: PChar): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetText(Text);
end;

function TScrollTextPushSource.SetFont(FontHandle: HFONT): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFont(FontHandle);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetFont(out FontHandle: HFONT): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFont(FontHandle);
end;

function TScrollTextPushSource.SetFontColor(FontColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFontColor(FontColor);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetFontColor(out FontColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFontColor(FontColor);
end;

function TScrollTextPushSource.SetLineSpacing(LineSpacing: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetLineSpacing(LineSpacing);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetLineSpacing(out LineSpacing: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetLineSpacing(LineSpacing);
end;

function TScrollTextPushSource.SetBackgroundColor(BackgroundColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetBackgroundColor(BackgroundColor);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TScrollTextPushSource.GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetBackgroundColor(BackgroundColor);
end;

function TScrollTextPushSource.SetFrameRate(FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFrameRate(FrameRate);
end;

function TScrollTextPushSource.GetFrameRate(out FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFrameRate(FrameRate);
end;

function TScrollTextPushSource.SetScrollPixel(PixelCount: Int64): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScrollPixel(PixelCount);
end;

function TScrollTextPushSource.GetScrollPixel(out PixelCount: Int64): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScrollPixel(PixelCount);
end;

function TScrollTextPushSource.SetScrollRate(Rate: Double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScrollRate(Rate);
end;

function TScrollTextPushSource.GetScrollRate(out Rate: Double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScrollRate(Rate);
end;

function TScrollTextPushSource.SetPosition(Position: Int64): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetPosition(Position);
end;

function TScrollTextPushSource.GetPosition(out Position: Int64): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetPosition(Position);
end;

function TScrollTextPushSource.GetDuration(out Duration: Int64): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetDuration(Duration);
end;

initialization
  TBCClassFactory.CreateFilter(TScrollTextPushSource, '_1ScrollTextPushSource', CLSID_ScrollTextPushSource,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 1, @sudpPins);
//  TBCClassFactory.CreateFilter(TScrollTextPushSource, '_1ScrollTextPushSource', CLSID_ScrollTextPushSource,
//                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, @sudpPins);

end.
