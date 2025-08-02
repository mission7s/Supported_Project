unit UnitScrollTextPushSource;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, Vcl.Graphics, Vcl.Forms, WMBaseClass, WMUtils;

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
    function SetText(Text: PChar): HRESULT; stdcall;
    function GetText(out Text: PChar): HRESULT; stdcall;
    function SetFont(FontHandle: HFont): HRESULT; stdcall;
    function GetFont(out FontHandle: HFont): HRESULT; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
    function SetScrollPixel(PixelCount: Integer): HRESULT; stdcall;
    function GetScrollPixel(out PixelCount: Integer): HRESULT; stdcall;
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
    FTextScrollSkip: Integer;

    FScreenWidth: Integer;
    FScreenHeight: Integer;
    FText: String;
    FFontHandle: HFont;
    FFontColor: TColor;
    FBackgroundColor: TColor;
    FFrameRate: double;
    FScrollPixel: Integer;
  public
    constructor Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
    destructor Destroy; override;

    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult; override; stdcall;

    function FillBuffer(Sample: IMediaSample): HRESULT; override;
    function DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT; override;
    function GetMediaType(MediaType: PAMMediaType): HRESULT; override;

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
    function SetText(Text: PChar): HRESULT; virtual; stdcall;
    function GetText(out Text: PChar): HRESULT; virtual; stdcall;
    function SetFont(FontHandle: HFONT): HRESULT; virtual; stdcall;
    function GetFont(out FontHandle: HFONT): HRESULT; virtual; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; virtual; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; virtual; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; virtual; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; virtual; stdcall;
    function SetScrollPixel(PixelCount: Integer): HRESULT; virtual; stdcall;
    function GetScrollPixel(out PixelCount: Integer): HRESULT; virtual; stdcall;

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

	  //	Control interface methods
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function SetText(Text: PChar): HRESULT; virtual; stdcall;
    function GetText(out Text: PChar): HRESULT; virtual; stdcall;
    function SetFont(FontHandle: HFONT): HRESULT; virtual; stdcall;
    function GetFont(out FontHandle: HFONT): HRESULT; virtual; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; virtual; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; virtual; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; virtual; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; virtual; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; virtual; stdcall;
    function SetScrollPixel(PixelCount: Integer): HRESULT; virtual; stdcall;
    function GetScrollPixel(out PixelCount: Integer): HRESULT; virtual; stdcall;
  end;

var
  GV_LogFolder: String = 'C:\';
  OldFont, NewFont: HFONT;

implementation

function WriteLog(Log: String): Integer;
var
  FilePath, FileName: String;
  FileStream: TFileStream;
  S: String;
  F: TextFile;
begin
  Result := -1;

  FilePath := GV_LogFolder + FormatDateTime('YYYY-MM', Date);
  FileName := FilePath + '\' + FormatDateTime('yyyymmdd', Date) + '.log';

  // 디렉토리 있는지 확인 없으면 생성
  if not DirectoryExists(FilePath) then ForceDirectories(FilePath);

  S := FormatDateTime('[hh:nn:ss:zzz]', Now);
  S := S + ' ' + Log;
  try
    AssignFile(F, FileName);
    if FileExists(FileName) then Append(F)
    else Rewrite(F);
    Writeln(F, S);
  finally
    Closefile(F);
  end;
end;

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

  FScreenWidth  := 800;
  FScreenHeight := 600;
  FFrameRate    := 60;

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
end;

destructor TScrollTextPushSourceStream.Destroy;
begin
  FreeAndNil(FTextBitmap);
  FreeAndNil(FParamLock);
  FreeAndNil(FSharedState);
  inherited Destroy;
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

  procedure SetFontSmoothing(AFont: TFont);
  var
    tagLOGFONT: TLogFont;
  begin
    GetObject(
      AFont.Handle,
      SizeOf(TLogFont),
      @tagLOGFONT);
    tagLOGFONT.lfQuality  := ANTIALIASED_QUALITY;
    AFont.Handle := CreateFontIndirect(tagLOGFONT);
  end;

begin
  FParamLock.Lock;
  try
//    FTextBitmap.Width  := 800;
//    FTextBitmap.Height := 600;
//    FTextBitmap.PixelFormat := pf24bit;
    FTextBitmap.Canvas.Font.Handle := FFontHandle;
    FTextBitmap.Canvas.Font.Color := FFontColor;

    SetFontSmoothing(FTextBitmap.Canvas.Font);

//    GetObject(FFontHandle, SizeOf(LogFont), @LogFont);
//    LogFont.lfQuality := ANTIALIASED_QUALITY;
//    FTextBitmap.Canvas.Font.Handle := CreateFontIndirect(LogFont);
//    FTextBitmap.Canvas.Font := MakeFontFromHFont(FFontHandle);

//    SelectObject(FTextBitmap.Canvas.Handle, FFontHandle);

//    FTextBitmap.PixelFormat := pf24bit;
//    FTextBitmap.Canvas.Font.Name := '맑은 고딕';
//    FTextBitmap.Canvas.Font.Size := 100;
//    FTextBitmap.Canvas.Font.Color := clWhite;

//    SetTextColor(FTextBitmap.Canvas.Handle, RGB(0, 0, 0));
    R := Rect(0, 0, FScreenWidth, FScreenHeight);
    DrawTextEx(FTextBitmap.Canvas.Handle, PChar(FText), Length(FText), R, DT_WORDBREAK or DT_LEFT or DT_TOP or DT_CALCRECT, nil);
    FTextBitmap.Width  := FScreenWidth;
    FTextBitmap.Height := R.Bottom + FScreenHeight + 1;

    R := Rect(0, 0, FTextBitmap.Width, FTextBitmap.Height);
    FTextBitmap.Canvas.Brush.Color := FBackgroundColor;
    FTextBitmap.Canvas.FillRect(R);

//    R.Top := R.Top + FScreenHeight;
    DrawTextEx(FTextBitmap.Canvas.Handle, PChar(FText), Length(FText), R, DT_WORDBREAK or DT_LEFT or DT_TOP, nil);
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

//    WriteLog(Format('%d, %d', [StartTime, FSampleTime]));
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
      if (FScreenHeight + FTextScrollSkip) < FTextBitmap.Height then
      begin
//        CopyMemory(PData, FTextBitmap.ScanLine[FScreenHeight + FTextScrollSkip], BufSize);
        Move(FTextBitmap.ScanLine[FScreenHeight + FTextScrollSkip]^, PData^, BufSize);
        Inc(FTextScrollSkip, FScrollPixel);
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

function TScrollTextPushSourceStream.SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FScreenWidth  := ScreenWidth;
    FScreenHeight := ScreenHeight;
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

function TScrollTextPushSourceStream.SetText(Text: PChar): HRESULT;
begin
  FParamLock.Lock;
  try
    FText := String(Text);
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
  DrawTextBitmap;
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
begin
  FParamLock.Lock;
  try
    FFontHandle := FontHandle;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
  DrawTextBitmap;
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
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
  DrawTextBitmap;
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

function TScrollTextPushSourceStream.SetBackgroundColor(BackgroundColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    FBackgroundColor := BackgroundColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
  DrawTextBitmap;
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

function TScrollTextPushSourceStream.SetScrollPixel(PixelCount: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FScrollPixel := PixelCount;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TScrollTextPushSourceStream.GetScrollPixel(out PixelCount: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    PixelCount := FScrollPixel;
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
  FSourceStream.Free;
  inherited Destroy;
end;

function TScrollTextPushSource.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, IScrollTextPushSource) then
  begin
    if GetInterface(IScrollTextPushSource, Obj) then
    begin
      Result := S_OK;
    end;
  end;

  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TScrollTextPushSource.SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScreenResolution(ScreenWidth, ScreenHeight);
end;

function TScrollTextPushSource.GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScreenResolution(ScreenWidth, ScreenHeight);
end;

function TScrollTextPushSource.SetText(Text: PChar): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetText(Text);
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
end;

function TScrollTextPushSource.GetFontColor(out FontColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFontColor(FontColor);
end;

function TScrollTextPushSource.SetBackgroundColor(BackgroundColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetBackgroundColor(BackgroundColor);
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

function TScrollTextPushSource.SetScrollPixel(PixelCount: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScrollPixel(PixelCount);
end;

function TScrollTextPushSource.GetScrollPixel(out PixelCount: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScrollPixel(PixelCount);
end;

initialization
  TBCClassFactory.CreateFilter(TScrollTextPushSource, '_1ScrollTextPushSource', CLSID_ScrollTextPushSource,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 1, @sudpPins);
//  TBCClassFactory.CreateFilter(TScrollTextPushSource, '_1ScrollTextPushSource', CLSID_ScrollTextPushSource,
//                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, @sudpPins);

end.
