unit UnitJPEGPushSource;

interface

uses Winapi.Windows, Winapi.ActiveX, Winapi.DirectShow9, System.SysUtils,
  System.Classes, Vcl.Graphics, Vcl.Imaging.jpeg, Vcl.Forms,
  WMBaseClass, WMUtils, JpegDec, Vcl.Dialogs;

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
    strConnectsToPin: 'Input'; // Connects to pin
    nMediaTypes: 1;            // Number of types
    lpMediaType: @sudPinTypes  // Pin information
   )
  );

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
  TFile = class;
  TFiles = class;

  // TJPEGPushSourceStream class
  TJPEGPushSourceStream = class(TBCSourceStream)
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

    FFrameNumber: Integer;

    FFileName: String;
    FBitmap: TBitmap;




    FTextBitmap: TBitmap;
    FTextScrollSkip: Double;

    FScreenWidth: Integer;
    FScreenHeight: Integer;
    FText: String;
    FSaveFontHandle: HFONT;
    FFontHandle: HFont;
    FFontColor: TColor;
    FBackgroundColor: TColor;
    FFrameRate: double;
    FScrollPixel: Integer;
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
    function SetScrollPixel(PixelCount: Integer): HRESULT; virtual; stdcall;
    function GetScrollPixel(out PixelCount: Integer): HRESULT; virtual; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; virtual; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; virtual; stdcall;
    function SetPosition(Position: Integer): HRESULT; virtual; stdcall;
    function GetPosition(out Position: Integer): HRESULT; virtual; stdcall;
    function GetDuration(out Duration: Integer): HRESULT; virtual; stdcall;

    // Resets the stream time to zero
    function OnThreadStartPlay: HRESULT; override;
    function GetCurrentPosition(out pCurrent: int64): HRESULT; stdcall;
  end;

  // TJPEGPushSource class
  TJPEGPushSource = class(TBCSource, IFileSourceFilter, IJPEGPushSource)
  private
    FSourceStream: TJPEGPushSourceStream;
    FFiles: TFiles;

    FIsSequence: Boolean;
    FFileName: PWideChar;
    FSize: LONGLONG;
    FData: PByte;
//    FStream: TBCMemStream;

    // Type we think our data is
    Fmt: TAMMediaType;

    function MakeSequenceFiles(AFileName: PChar): Boolean;

    function ReadTheFile(AFileName: PChar): Boolean;

  public
    constructor Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;
    destructor Destroy; override;

    function NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult; override; stdcall;

    function Pause: HRESULT; override; stdcall;
    function Run(tStart: TReferenceTime): HRESULT; virtual; stdcall;

    //  IFileSourceFilter methods
    //  Load a (new) file
    function Load(AFileName: PWideChar; const Amt: PAMMediaType): HResult; stdcall;

    // Modeled on IPersistFile::Load
    // Caller needs to CoTaskMemFree or equivalent.
    function GetCurFile(out AFileName: PWideChar; Amt: PAMMediaType): HResult;
      stdcall;


	  //	Control interface methods
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; virtual; stdcall;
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
    function SetScrollPixel(PixelCount: Integer): HRESULT; virtual; stdcall;
    function GetScrollPixel(out PixelCount: Integer): HRESULT; virtual; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; virtual; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; virtual;stdcall;
    function SetPosition(Position: Integer): HRESULT; virtual; stdcall;
    function GetPosition(out Position: Integer): HRESULT; virtual; stdcall;
    function GetDuration(out Duration: Integer): HRESULT; virtual; stdcall;
  end;

  // JPEG->Bitmap convert thread
  TConvertThread = class(TThread)
  private
    FFile: TFile;
    procedure DoControl;
  protected
    procedure Execute; override;
  public
    constructor Create(AFile: TFile); virtual;
    destructor Destroy; override;
  end;

  // Helper class to allow sorting of a TCollection
  {$HINTS OFF}
  TFileShadowedCollection = class(TPersistent)
  private
    FItemClass: TCollectionItemClass;
    FItems: TList;
  end;
  {$HINTS ON}

  TFile = class(TCollectionItem)
  private
    FFileName: String;
//    FBitmap: TBitmap;
//    FJPEG: TJPEGImage;
    FStream: TMemoryStream;
    FConvertThread: TConvertThread;
    procedure SetFileName(Value: String);
  protected
    function GetSource: IJPEGPushSource;
    procedure SetIndex(Value: Integer); override;
  public
    constructor Create(ACollection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    property FileName: String read FFileName write SetFileName;
//    property Bitmap: TBitmap read FBitmap;
//    property JPEG: TJPEGImage read FJPEG;
  end;

  TFileClass = class of TFile;

  TFiles = class(TCollection)
  private
    FSource: IJPEGPushSource;
    FA: IJPEGPushSource;
    function GetFile(Index: Integer): TFile;
    procedure SetFile(Index: Integer; Value: TFile);
  protected
    function GetOwner: TPersistent; override;
    procedure Update(Item: TCollectionItem); override;

    function Compare(Item1, Item2: TFile): Integer; virtual;
    procedure QuickSort(L, R: Integer);
  public
    constructor Create(ASource: IJPEGPushSource; AFileClass: TFileClass);
    function Add: TFile; overload;
    function Add(AFileName: String): TFile; overload;
    procedure Delete(Index: Integer);
    procedure Sort;

    property Source: IJPEGPushSource read FSource;
    property Items[Index: Integer]: TFile read GetFile write SetFile; Default;
  end;

implementation

// TJPEGPushSource class
constructor TJPEGPushSourceStream.Create(const ObjectName: string; out hr: HRESULT;
      Filter: TBCSource; const Name: WideString);
begin
  inherited Create(ObjectName, hr, Filter, Name);

  FSharedState := TBCCritSec.Create;
  FParamLock := TBCCritSec.Create;

	FFirstSampleDelivered := False;
	FSampleTime				    := 0;
	FDebugFillColor			  := 0;

  FFrameNumber := 0;

  FScreenWidth  := 1920;
  FScreenHeight := 1080;
  FFrameRate    := 29.97;

  FBitmap := TBitmap.Create;
  FBitmap.PixelFormat := pf24bit;
  FBitmap.Width := FScreenWidth;
  FBitmap.Height := FScreenHeight;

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

destructor TJPEGPushSourceStream.Destroy;
begin
//  FTextBitmap.Canvas.Font.Handle := 0;
  FreeAndNil(FBitmap);
  FreeAndNil(FTextBitmap);
  FreeAndNil(FParamLock);
  FreeAndNil(FSharedState);
  inherited;// Destroy;
end;

function TJPEGPushSourceStream.GetDIBLineSize(BitCount, Width: Integer): Integer;
begin
  if BitCount = 15 then
    BitCount := 16;
  Result := ((BitCount * Width + 31) div 32) * 4;
end;

procedure TJPEGPushSourceStream.DrawTextBitmap;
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
        if Length(AText) <> x then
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

    DrawHeight := 0;
    TempList := TStringList.Create;
    try
      TempList.Text := FText;
      DrawList := TStringList.Create;
      try
        for I := 0 to TempList.Count - 1 do
          Split(TempList[I], FScreenWidth, DrawList);

        FTextBitmap.Width  := FScreenWidth;
        FTextBitmap.Height := DrawHeight + FScreenHeight + 1;

        DrawHeight := 0;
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

function TJPEGPushSourceStream.Active: HRESULT;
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
    FFrameNumber := 0;

    Result := S_OK;
  finally
    FSharedState.UnLock;
  end;
end;

function TJPEGPushSourceStream.FillBuffer(Sample: IMediaSample): HRESULT;
var
  PData: PByte;
  PVI: PVideoInfoHeader;
  BufSize: Longint;
  Start, Stop: REFERENCE_TIME;
  ActualLength: Integer;
  MediaStart, MediaStop: REFERENCE_TIME;

  Bitmap: TBitmap;
  JPEG: TJPEGImage;

  R: TRect;
begin
  if (Sample = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  if (FFrameNumber > TJPEGPushSource(FFilter).FFiles.Count - 1) then
  begin
    Result := S_FALSE;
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

{      FTextScrollSkip := FTextScrollSkip + (FScrollPixel * FScrollRate);
//      Inc(FTextScrollSkip, Trunc(FScrollPixel / 4));
      if (FTextScrollSkip < 0) then
        FTextScrollSkip := 0
      else if (FTextScrollSkip > FTextBitmap.Height - FScreenHeight - 1) then
        FTextScrollSkip := FTextBitmap.Height - FScreenHeight - 1;

      if (FTextScrollSkip >= 0) and ((FScreenHeight + FTextScrollSkip) < FTextBitmap.Height) then
      begin
//        CopyMemory(PData, FTextBitmap.ScanLine[FScreenHeight + FTextScrollSkip], BufSize);
        Move(FTextBitmap.ScanLine[FScreenHeight + Round(FTextScrollSkip)]^, PData^, BufSize);
      end; }

//      StretchBlt(FBitmap.Canvas.Handle, 0, 0, FScreenWidth, FScreenHeight, FJPEG.Canvas.Handle, 0, 0, FJPEG.Width, FJPEG.Height, SRCCOPY);

      with TMemoryStream.Create do
      begin
        try
          LoadFromFile(TJPEGPushSource(FFilter).FFiles[FFrameNumber].FFileName);
//          JpegDraw(Memory, Size, FBitmap.Canvas, 0, 0);
          Bitmap := JpegDecode(Memory, Size);
          try
//            if (Bitmap <> nil) and (not Bitmap.Empty) then
            begin
//      Move(Bitmap.ScanLine[Bitmap.Height - 1]^, FBitmap.ScanLine[FBitmap.Height - 1]^, BufSize);
//              FBitmap.Canvas.StretchDraw(Rect(0, 0, FBitmap.Width, FBitmap.Height), TJPEGPushSource(FFilter).FFiles[FFrameNumber].Bitmap);
              BitBlt(FBitmap.Canvas.Handle, 0, 0, FBitmap.Width, FBitmap.Height, Bitmap.Canvas.Handle, 0, 0, SRCCOPY);
//              FBitmap.Canvas.Draw(0, 0, JPEG);

//      JpegDraw(Memory, Size, FBitmap.Canvas, 0, 0);

//      FBitmap.Canvas.TextOut(0, 0, TJPEGPushSource(FFilter).FFiles[FFrameNumber].FileName);
      Move(FBitmap.ScanLine[FBitmap.Height - 1]^, PData^, BufSize);

            end;
          finally
            Bitmap.Free;
          end;
        finally
          Free;
        end;
      end;

{      JPEG := TJPEGPushSource(FFilter).FFiles[FFrameNumber].JPEG;
      if (JPEG <> nil) and (not JPEG.Empty) then
      begin
//        FBitmap.Canvas.StretchDraw(Rect(0, 0, FBitmap.Width, FBitmap.Height), Bitmap);
        BitBlt(FBitmap.Canvas.Handle, 0, 0, FBitmap.Width, FBitmap.Height, JPEG.Canvas.Handle, 0, 0, SRCCOPY);
//        FBitmap.Canvas.Draw(0, 0, JPEG);
      end; }

      Result := S_OK;
    finally
      FParamLock.UnLock;
    end;

    FFirstSampleDelivered := True;
    Inc(FFrameNumber);
  finally
    FSharedState.UnLock;
  end;
end;

function TJPEGPushSourceStream.DecideBufferSize(Allocator: IMemAllocator; Properties: PAllocatorProperties): HRESULT;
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

function TJPEGPushSourceStream.GetMediaType(MediaType: PAMMediaType): HRESULT;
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

function TJPEGPushSourceStream.DoBufferProcessingLoop: HRESULT;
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

function TJPEGPushSourceStream.Deliver(Sample: IMediaSample): HRESULT;
begin
  Result := inherited Deliver(Sample);
end;

function TJPEGPushSourceStream.SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FScreenWidth  := ScreenWidth;
    FScreenHeight := ScreenHeight;

    FBitmap.Width  := FScreenWidth;
    FBitmap.Height := FScreenHeight;

    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT;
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

function TJPEGPushSourceStream.SetText(Text: PChar): HRESULT;
begin
  FParamLock.Lock;
  try
    FText := String(Text);
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetText(out Text: PChar): HRESULT;
begin
  FParamLock.Lock;
  try
    Text := PChar(FText);
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetFont(FontHandle: HFONT): HRESULT;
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

function TJPEGPushSourceStream.GetFont(out FontHandle: HFONT): HRESULT;
begin
  FParamLock.Lock;
  try
    FontHandle := FFontHandle;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetFontColor(FontColor: COLORREF): HRESULT;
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

function TJPEGPushSourceStream.GetFontColor(out FontColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    FontColor := FFontColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetLineSpacing(LineSpacing: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FLineSpacing := LineSpacing;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetLineSpacing(out LineSpacing: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    LineSpacing := FLineSpacing;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetBackgroundColor(BackgroundColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    FBackgroundColor := BackgroundColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT;
begin
  FParamLock.Lock;
  try
    BackgroundColor := FBackgroundColor;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetFrameRate(FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FFrameRate := FrameRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetFrameRate(out FrameRate: double): HRESULT;
begin
  FParamLock.Lock;
  try
    FrameRate := FFrameRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetScrollPixel(PixelCount: Integer): HRESULT;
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

function TJPEGPushSourceStream.GetScrollPixel(out PixelCount: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    PixelCount := FScrollPixel;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetScrollRate(Rate: Double): HRESULT;
begin
  FParamLock.Lock;
  try
    FScrollRate := Rate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetScrollRate(out Rate: Double): HRESULT;
begin
  FParamLock.Lock;
  try
    Rate := FScrollRate;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.SetPosition(Position: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    FTextScrollSkip := Position;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.GetPosition(out Position: Integer): HRESULT;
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

function TJPEGPushSourceStream.GetDuration(out Duration: Integer): HRESULT;
begin
  FParamLock.Lock;
  try
    Duration := FTextBitmap.Height - FScreenHeight - 1;
    Result := S_OK;
  finally
    FParamLock.UnLock;
  end;
end;

function TJPEGPushSourceStream.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TJPEGPushSourceStream.OnThreadStartPlay: HRESULT;
begin
  Result := inherited OnThreadStartPlay;

//  DrawTextBitmap;
end;

function TJPEGPushSourceStream.GetCurrentPosition(out pCurrent: int64): HRESULT;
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

function TJPEGPushSourceStream.Notify(pSelf: IBaseFilter; q: TQuality): HRESULT;
begin
  {$IFDEF DEBUG}
  DbgLog(Self, Format('Proportion : %d', [q.Proportion]));
  {$ENDIF}
  Result := NOERROR;
//  Result := inherited Notify(pSelf, q);
//  Result := E_FAIL;
end;

// TJPEGPushSource class
function TJPEGPushSource.MakeSequenceFiles(AFileName: PChar): Boolean;
var
  FilePath, FileName, FileExt, FilePrefix: String;
  DelimiterPos: Integer;
  SearchFileStr: String;
  SR: TSearchRec;
  IsFound: Boolean;

  I: Integer;
begin
  Result := False;

  FFiles.Clear;

  FilePath := ExtractFilePath(AFileName);
  FileName := ExtractFileName(AFileName);
  FileExt  := ExtractFileExt(AFileName);

  DelimiterPos := LastDelimiter(StringReplace(FileName, FileExt, '', []), '_');
  if (DelimiterPos > 0) then
    FilePrefix := Copy(FileName, 1, DelimiterPos)
  else
    FilePrefix := '';

  { Build a list of the files in directory FilePath
     (not the directories!)                         }

  SearchFileStr := Format('%s%s*%s', [FilePath, FilePrefix, FileExt]);
  IsFound := (FindFirst(SearchFileStr, faAnyFile, SR) = 0);
  while IsFound do
  begin
    FFiles.Add(FilePath + SR.Name);
    IsFound := FindNext(SR) = 0;
  end;
  FindClose(SR);

//  for I := 0 to FFiles.Count - 1 do
//  begin
//    FFiles[I].FConvertThread.WaitFor;
//  end;

  Result := True;
end;

function TJPEGPushSource.ReadTheFile(AFileName: PChar): Boolean;
var
  FileStream: TFileStream;

  _BytesRead: DWord;
  _File: THandle;
  _Size: ULARGE_INTEGER;
  _Mem: PByte;
begin
//  try
//  FileStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
//  try
//    try
//      FSourceStream.FJPEG.LoadFromStream(FileStream);
//      Result := True;
//    except
//      {$IFDEF DEBUG}
//      DbgLog(Format('Could not load jpeg stream %s', [AFileName]));
//      {$ENDIF}
//      Result := False;
//      exit;
//    end;
//  finally
//    FreeAndNil(FileStream);
//  end;
//  except
//    {$IFDEF DEBUG}
//    DbgLog(Format('Could not open %s', [AFileName]));
//    {$ENDIF}
//    Result := False;
//    exit;
//  end;





exit;
  // Open the requested file
  _File := CreateFile(AFileName, GENERIC_READ, FILE_SHARE_READ,
    nil, OPEN_EXISTING, 0, 0);
  if (_File = INVALID_HANDLE_VALUE) then
  begin
    {$IFDEF DEBUG}
    DbgLog(Format('Could not open %s', [AFileName]));
    {$ENDIF}
    Result := False;
    Exit;
  end;
  // Determine the file size
  _Size.LowPart := GetFileSize(_File, @_Size.HighPart);

  try
    _Mem := nil;
    GetMem(_Mem, _Size.LowPart);
  except
    CloseHandle(_File);
    Result := False;
    Exit;
  end;

  // Read the data from the file
  if (Not ReadFile(_File, _Mem^, _Size.LowPart, _BytesRead, nil)) or
    (_BytesRead <> _Size.LowPart) then
  begin
    {$IFDEF DEBUG}
    DbgLog(Format('Could not read %s', [AFileName]));
    {$ENDIF}

    FreeMem(_Mem);
    CloseHandle(_File);
    Result := False;
    Exit;
  end;


  // Save a pointer to the data that was read from the file
  FData := _Mem;
  FSize := _Size.QuadPart;

  // Close the file
  CloseHandle(_File);

  Result := True;
end;

constructor TJPEGPushSource.Create(const Name: string; unk: IUnknown; const clsid: TGUID; out hr: HRESULT);
begin
//  WriteLog('1');
  inherited Create(Name, unk, clsid, hr);

//  WriteLog('2');
  FSourceStream := TJPEGPushSourceStream.Create('Output', hr, Self, 'Output');
//  WriteLog('3');
  if not Assigned(FSourceStream) then
  begin
    hr := E_OUTOFMEMORY;
  end;

  FFiles := TFiles.Create(Self, TFile);

  FIsSequence := False;
  FFileName   := nil;
end;

constructor TJPEGPushSource.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
var
  HR: HRESULT;
begin
  Create(Factory.Name, Controller, Factory.ClassID, HR);
end;

destructor TJPEGPushSource.Destroy;
begin
//  WriteLog('TJPEGPushSource.Destroy');
  FreeAndNil(FFiles);
  FreeAndNil(FSourceStream);
  inherited;
end;

function TJPEGPushSource.NonDelegatingQueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, IID_IFileSourceFilter) then
  begin
    if GetInterface(IID_IFileSourceFilter, Obj) then
      Result := S_OK
    else
      Result := E_NOINTERFACE;
  end
  else if IsEqualGUID(IID, IID_JPEGPushSource) then
  begin
    if GetInterface(IID_JPEGPushSource, Obj) then
      Result := S_OK
    else
      Result := E_NOINTERFACE;
  end
  else
  begin
    Result := inherited NonDelegatingQueryInterface(IID,Obj);
  end;

//  if IsEqualGUID(IID, IID_JPEGPushSource) then
//  begin
//    Result := GetInterface(IJPEGPushSource, Obj);
//    exit;
//  end;
//
//  Result := inherited NonDelegatingQueryInterface(IID, Obj);
end;

function TJPEGPushSource.Pause: HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  Result := inherited Pause;
end;

function TJPEGPushSource.Run(tStart: TReferenceTime): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

  Result := inherited Run(tStart);
end;

function TJPEGPushSource.Load(AFileName: PWideChar;
  const Amt: PAMMediaType): HResult;
var
  cch: Integer;
  {$IFNDEF UNICODE}
  _FileName: PChar;
  {$ELSE}
  _FileName: array[0..MAX_PATH - 1] of Char;
  {$ENDIF}
  _mt: TAMMediaType;
begin
  if (AFileName = nil) then
  begin
    Result := E_POINTER;
    Exit;
  end;

  // lstrlenW is one of the few Unicode functions that works on win95
  cch := lstrlenW(AFileName) + 1;

  {$IFNDEF UNICODE}
  try
    _FileName := nil;
    GetMem(_FileName, cch * 2);
  except
    Result := E_OUTOFMEMORY;
    Exit;
  end;

  WideCharToMultiByte(GetACP, 0, AFileName, -1,
    _FileName, cch, nil, nil);
  {$ELSE}
  ZeroMemory(@_FileName[0], MAX_PATH);
  lstrcpy(_FileName, AFileName);
  {$ENDIF}

//  FSharedState.Lock;
  try
    //  Check the file type
    if (Amt = nil) then
    begin
      ZeroMemory(@_mt, SizeOf(TAMMediaType));
      _mt.majortype := MEDIATYPE_Stream;
{$IFDEF AVI}
      _mt.subtype := MEDIASUBTYPE_AVI;
{$ELSE}
      _mt.subtype := MEDIASUBTYPE_NULL;
{$ENDIF}
    end
      else
        CopyMemory(@_mt, Amt, SizeOf(TAMMediaType));

//    if Not ReadTheFile(_FileName) then
//    begin
//      {$IFNDEF UNICODE}
//        FreeMem(_FileName);
//      {$ENDIF}
//      Result := E_FAIL;
//      Exit;
//    end;
//
//    FStream.Init(FData, FSize);

    try
      GetMem(FFileName, SizeOf(WideChar) * cch);
    except
      Result := E_OUTOFMEMORY;
      Exit;
    end;

    CopyMemory(FFileName, AFileName, cch * SizeOf(WideChar));

    FSourceStream.FFileName := FFileName;

    // this is not a simple assignment... pointers and format
    // block (if any) are intelligently copied
    CopyMemory(@Fmt, @_mt, SizeOf(TAMMediaType));

    Fmt.bTemporalCompression := True;
    Fmt.lSampleSize := 1;

    // Sequence
//    if (FIsSequence) then
      MakeSequenceFiles(FFileName);

    Result := S_OK;
  finally
//    FSharedState.UnLock;
  end;
end;

function TJPEGPushSource.GetCurFile(out AFileName: PWideChar;
  Amt: PAMMediaType): HResult;
var
  n: DWord;
begin
  AFileName := nil;

  if Assigned(FFileName) then
  begin
    n := SizeOf(WideChar) * (1 + lstrlenW(FFileName));

    AFileName := CoTaskMemAlloc(n);
    if Assigned(AFileName) then
      CopyMemory(AFileName, FFileName, n);
  end;

  if Assigned(Amt) then
    CopyMemory(Amt, @Fmt, SizeOf(TAMMediaType));

  Result := NOERROR;
end;

function TJPEGPushSource.SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScreenResolution(ScreenWidth, ScreenHeight);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TJPEGPushSource.GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScreenResolution(ScreenWidth, ScreenHeight);
end;

function TJPEGPushSource.SetText(Text: PChar): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetText(Text);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TJPEGPushSource.GetText(out Text: PChar): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetText(Text);
end;

function TJPEGPushSource.SetFont(FontHandle: HFONT): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFont(FontHandle);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TJPEGPushSource.GetFont(out FontHandle: HFONT): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFont(FontHandle);
end;

function TJPEGPushSource.SetFontColor(FontColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFontColor(FontColor);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TJPEGPushSource.GetFontColor(out FontColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFontColor(FontColor);
end;

function TJPEGPushSource.SetLineSpacing(LineSpacing: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetLineSpacing(LineSpacing);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TJPEGPushSource.GetLineSpacing(out LineSpacing: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetLineSpacing(LineSpacing);
end;

function TJPEGPushSource.SetBackgroundColor(BackgroundColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetBackgroundColor(BackgroundColor);
  if FState <> State_Stopped then
    FSourceStream.DrawTextBitmap;
end;

function TJPEGPushSource.GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetBackgroundColor(BackgroundColor);
end;

function TJPEGPushSource.SetFrameRate(FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetFrameRate(FrameRate);
end;

function TJPEGPushSource.GetFrameRate(out FrameRate: double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetFrameRate(FrameRate);
end;

function TJPEGPushSource.SetScrollPixel(PixelCount: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScrollPixel(PixelCount);
end;

function TJPEGPushSource.GetScrollPixel(out PixelCount: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScrollPixel(PixelCount);
end;

function TJPEGPushSource.SetScrollRate(Rate: Double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetScrollRate(Rate);
end;

function TJPEGPushSource.GetScrollRate(out Rate: Double): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetScrollRate(Rate);
end;

function TJPEGPushSource.SetPosition(Position: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.SetPosition(Position);
end;

function TJPEGPushSource.GetPosition(out Position: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetPosition(Position);
end;

function TJPEGPushSource.GetDuration(out Duration: Integer): HRESULT;
begin
  if not Assigned(FSourceStream) then
  begin
    Result := E_POINTER;
  end;

	Result := FSourceStream.GetDuration(Duration);
end;

{ TConvertThread }

constructor TConvertThread.Create(AFile: TFile);
begin
  inherited Create(True);
  FFile := AFile;
  FreeOnTerminate := False;
end;

destructor TConvertThread.Destroy;
begin
  FFile := nil;
  inherited Destroy;
end;

procedure TConvertThread.Execute;
begin
  { Place thread code here }
  DoControl;
end;

procedure TConvertThread.DoControl;
var
  JPEG: TJPEGImage;
  Bitmap: TBitmap;
begin
  with FFile do
  begin
{    JPEG := TJPEGImage.Create;
    try
//      JPEG.Canvas.Lock;
      try
        JPEG.LoadFromFile(FFileName);
        Bitmap := TBitmap.Create;
        try
          Bitmap.Canvas.Lock;
          try
            Bitmap.Assign(JPEG);
            Bitmap.SaveToFile(ChangeFileExt(FFileName, '.bmp'));
          finally
            Bitmap.Canvas.Unlock;
          end;
        finally
          Bitmap.Free;
        end;
      finally
//        JPEG.Canvas.Unlock;
      end;
    finally
      JPEG.Free;
    end; }
//    FStream.LoadFromFile(FFileName);
  end;

{  with FFile do
  begin
    JPEG := TJPEGImage.Create;
    try
      JPEG.LoadFromFile(FFileName);
      JPEG.Performance := jpBestSpeed;
//      JPEG.Scale := jsHalf;

      FBitmap.Assign(JPEG);
//      FBitmap.Width := JPEG.Width;
//      FBitmap.Height := JPEG.Height;
//      FBitmap.Canvas.Draw(0, 0, JPEG);
    finally
      FreeAndNil(JPEG);
    end;
  end;}
end;

{ TFile }

constructor TFile.Create(ACollection: TCollection);
begin
  inherited Create(ACollection);
  FFileName := '';

  FStream := TMemoryStream.Create;

//  FBitmap := TBitmap.Create;
//  FBitmap.PixelFormat := pf24bit;

//  FJPEG := TJPEGImage.Create;
end;

destructor TFile.Destroy;
begin
//  FreeAndNil(FJPEG);

  FreeAndNil(FStream);

  if (FConvertThread <> nil) then
  begin
    FConvertThread.Terminate;
    FConvertThread.WaitFor;
    FreeAndNil(FConvertThread);
  end;

//  FreeAndNil(FBitmap);
  Changed(False);
  inherited Destroy;
end;

procedure TFile.Assign(Source: TPersistent);
begin
  if Source is TFile then
  begin
    if Assigned(Collection) then Collection.BeginUpdate;
    try
      FFileName := TFile(Source).FileName;
    finally
      if Assigned(Collection) then Collection.EndUpdate;
    end;
  end
  else
    inherited Assign(Source);
end;

procedure TFile.SetFileName(Value: String);
//var
//  JPEG: TJPEGImage;
begin
  if (FFileName <> Value) then
  begin
    FFileName := Value;
//    FStream.LoadFromFile(Value);

{    if (FConvertThread <> nil) then
    begin
      FConvertThread.Terminate;
      FConvertThread.WaitFor;
      FreeAndNil(FConvertThread);
    end;

    FConvertThread := TConvertThread.Create(Self);
    FConvertThread.Resume; }


{    JPEG := TJPEGImage.Create;
    try
      JPEG.LoadFromFile(FFileName);
      FBitmap.Assign(JPEG);
    finally
      FreeAndNil(JPEG);
    end; }

    if Assigned(Collection) then
      TFiles(Collection).Sort;
    Changed(False);
  end;
end;

function TFile.GetSource: IJPEGPushSource;
begin
  if Assigned(Collection) and (Collection is TFiles) then
    Result := TFiles(Collection).Source
  else
    Result := nil;
end;

procedure TFile.SetIndex(Value: Integer);
begin
  inherited SetIndex(Value);
end;

{ TFiles }

constructor TFiles.Create(ASource: IJPEGPushSource; AFileClass: TFileClass);
begin
  inherited Create(AFileClass);
  FSource:= ASource;
end;

function TFiles.Add: TFile;
begin
  Result := TFile(inherited Add);
end;

function TFiles.Add(AFileName: String): TFile;
begin
  Result := TFile(inherited Add);

  with Result do
  begin
    FileName := AFileName;
  end;

  Sort;
end;

procedure TFiles.Delete(Index: Integer);
begin
  inherited Delete(Index);
end;

function TFiles.GetFile(Index: Integer): TFile;
begin
  Result := TFile(inherited Items[Index]);
end;

procedure TFiles.SetFile(Index: Integer; Value: TFile);
begin
  Items[Index].Assign(Value);
end;

function TFiles.GetOwner: TPersistent;
begin
  Result := TPersistent(FSource);
end;

procedure TFiles.Update(Item: TCollectionItem);
begin
  inherited Update(Item);
end;

function TFiles.Compare(Item1, Item2: TFile): Integer;
begin
(*
Descendant classes would override this method and cast Item1
and Item2 to the
decendant class's collection item type perform the field
comparisions
*)
  if Item1.FileName > Item2.FileName then
    Result := 1
  else if Item1.FileName < Item2.FileName then
    Result := -1
  else Result := 0;
end;

procedure TFiles.QuickSort(L, R: Integer);
var
  I, J, p: Integer;
  Save: TCollectionItem;
//  Save: Pointer;
  SortList: TList;
begin
  //This cast allows us to get at the private elements in the base class
  SortList := TFileShadowedCollection(Self).FItems;
  repeat
    I := L;
    J := R;
    P := (L + R) shr 1;
    repeat
      while Compare(Items[I], Items[P]) < 0 do
        Inc(I);
      while Compare(Items[J], Items[P]) > 0 do
        Dec(J);
      if I <= J then
      begin
//        Save              := SortList.Items[I];
//        SortList.Items[I] := SortList.Items[J];
//        SortList.Items[J] := Save;
        Save             := SortList.List[I];
        SortList.List[I] := SortList.List[J];
        SortList.List[J] := Save;
        if P = I then
          P := J
        else if P = J then
          P := I;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if L < J then
      QuickSort(L, J);
    L := I;
  until I >= R;
end;

procedure TFiles.Sort;
begin
  if Count > 1 then QuickSort(0, pred(Count));
end;

initialization
  // provide an entry in the CFactoryTemplate array
  TBCClassFactory.CreateFilter(TJPEGPushSource, '_JPEGPushSource', CLSID_JPEGPushSource,
                               CLSID_LegacyAmFilterCategory, MERIT_UNLIKELY, 1, @sudpPins);

end.
