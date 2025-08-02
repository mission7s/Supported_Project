unit ScrollTextFilter;

interface

uses Winapi.Windows, Winapi.ActiveX, System.SysUtils, Winapi.DirectShow9,
     WMBaseClass, WMUtils;

const
  CLSID_ScrollText: TGUID = '{0CECD058-2F9E-4B0A-B2ED-D123884EA632}';
  CLSID_ScrollTextPropertyPage: TGUID = '{E794F88E-CA0D-4387-89D8-D390F23FC485}';

  IID_IScrollText: TGUID = '{66B0382B-16FA-4975-A2F0-E6011A9F2682}';

type
  IScrollText = interface(IunKnown)
  ['{1085E68E-0A24-4805-AE19-CE74668AAEF9}']
//    function SetVertScrollSpeed(ASpeed: Double): HRESULT; stdcall;
  end;

  TScrollTextFilter = class;

  // TScrollTextInputPin class
  TScrollTextInputPin = class(TBCTransformInputPin)
  protected
  public
    constructor Create(ObjectName: string; TransformFilter: TScrollTextFilter;
      out hr: HRESULT; Name: WideString);
    destructor Destroy; override;
  end;

  // TScrollTextOutputPin class
  TScrollTextOutputPin = class(TBCTransformOutputPin)
  protected
  public
    constructor Create(ObjectName: string; TransformFilter: TScrollTextFilter;
      out hr: HRESULT; Name: WideString);
    destructor Destroy; override;
  end;

  // TScrollTextFilter class
  TScrollTextFilter = class(TBCTransformFilter, IScrollText)
  private
	  function CopySample(msSource, msDest: IMediaSample): HRESULT;
	  function ScrollTransform(msIn, msOut: IMediaSample): HRESULT;
  public
    constructor Create(ObjectName: string; Unk: IUnknown; const clsid: TGUID);
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown); override;
    destructor Destroy; override;

    // These must be supplied in a derived class
    function Transform(msIn, msout: IMediaSample): HRESULT; override;
    // check if you can support mtIn
    function CheckInputType(mtIn: PAMMediaType): HRESULT; override;
    // check if you can support the transform from this input to this output
    function CheckTransform(mtIn, mtOut: PAMMediaType): HRESULT; override;
    // call the SetProperties function with appropriate arguments
    function DecideBufferSize(Allocator: IMemAllocator; prop: PAllocatorProperties): HRESULT; override;
    // override to suggest OUTPUT pin media types
    function GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT; override;
  end;

implementation

// TScrollTextInputPin class
constructor TScrollTextInputPin.Create(ObjectName: string; TransformFilter: TScrollTextFilter;
      out hr: HRESULT; Name: WideString);
begin
  inherited Create(ObjectName, TransformFilter, hr, Name);
end;

destructor TScrollTextInputPin.Destroy;
begin
  inherited Destroy;
end;

// TScrollTextOutputPin class
constructor TScrollTextOutputPin.Create(ObjectName: string; TransformFilter: TScrollTextFilter;
      out hr: HRESULT; Name: WideString);
begin
  inherited Create(ObjectName, TransformFilter, hr, Name);
end;

destructor TScrollTextOutputPin.Destroy;
begin
  inherited Destroy;
end;

// TScrollTextFilter class
constructor TScrollTextFilter.Create(ObjectName: string; Unk: IUnknown; const clsid: TGUID);
var
  HR: HRESULT;
  Output: TScrollTextOutputPin;
  Input: TScrollTextInputPin;
begin
  inherited Create(ObjectName, Unk, clsid);

  // Create an output pin
	Output := TScrollTextOutputPin.Create('ScrollText Output Pin', Self, HR, 'Output');
  if Assigned(Output) then
  begin
    FOutput := Output;
  end;

  // Create an input pin
	Input := TScrollTextInputPin.Create('ScrollText Input Pin', Self, HR, 'Input');
  if Assigned(Input) then
  begin
    FInput := Input;
  end;
end;

constructor TScrollTextFilter.CreateFromFactory(Factory: TBCClassFactory; const Controller: IUnknown);
begin
  Create(Factory.Name, Controller, Factory.ClassID);
end;

destructor TScrollTextFilter.Destroy;
begin

end;

function TScrollTextFilter.Transform(msIn, msout: IMediaSample): HRESULT;
begin
  // Copy IMediaSample data except for data
  Result := CopySample(msIn, msOut);
  if Failed(Result) then exit;

  // transform input data to output data
  Result := ScrollTransform(msIn, msOut);
  if Failed(Result) then exit;

  Result := S_OK;
end;

function TScrollTextFilter.CheckInputType(mtIn: PAMMediaType): HRESULT;
begin
  // TEXT format
  if IsEqualGUID(mtIn^.majortype, MEDIATYPE_Text) then
  begin
    Result := S_OK;
    exit;
  end;

  Result := E_FAIL;
end;

function TScrollTextFilter.CheckTransform(mtIn, mtOut: PAMMediaType): HRESULT;
begin
  // TEXT format enough
  if Failed(CheckInputType(mtIn)) then
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

  // RGB format and VIDEOINFO are needed...
  if IsEqualGUID(mtOut.majortype, MEDIATYPE_Video) then
  begin
    if IsEqualGUID(mtOut.subtype, MEDIASUBTYPE_RGB24) then
    begin
      if not IsEqualGUID(mtOut.formattype, FORMAT_VideoInfo) then
      begin
        Result := VFW_E_TYPE_NOT_ACCEPTED;
        exit;
      end
      else Result := S_OK;
    end;
  end
  else
  begin
    Result := VFW_E_TYPE_NOT_ACCEPTED;
    exit;
  end;

  Result := E_FAIL;
end;

function TScrollTextFilter.DecideBufferSize(Allocator: IMemAllocator; prop: PAllocatorProperties): HRESULT;
var
  mt: TAMMediaType;
  pvi: PVideoInfo;
  Actual: TAllocatorProperties;
begin
  FcsFilter.Lock;
  try
    ASSERT(Assigned(Allocator));
    ASSERT(Assigned(prop));

    // TODO: set the properties
    begin
      if Failed(FOutput.ConnectionMediaType(mt)) then
      begin
        Result := E_FAIL;
        exit;
      end;

      pvi := mt.pbFormat;
      prop^.cBuffers := 3;
      prop^.cbBuffer := pvi.bmiHeader.biSizeImage;
    end;

    // Ask the allocator to reserve us some sample memory, NOTE the function
    // can succeed (that is return NOERROR) but still not have allocated the
    // memory that we requested, so we must check we got whatever we wanted

    Result := Allocator.SetProperties(prop^, Actual);
    if Failed(Result) then exit;

    // Is this allocator unsuitable
    if (Actual.cbBuffer < prop^.cbBuffer) then
    begin
      Result := E_FAIL;
      exit;
    end;

    Result := S_OK;
  finally
    FcsFilter.UnLock;
  end;
end;

function TScrollTextFilter.GetMediaType(Position: integer; out MediaType: PAMMediaType): HRESULT;
var
  pvi: PVideoInfo;
begin
  // This should never happen
  if (Position < 0) then
  begin
    Result := E_INVALIDARG;
    exit;
  end;

  // TODO: modify this option
  case Position of
    0:
    begin
      ZeroMemory(MediaType, SizeOf(TAMMediaType));

      pvi := TMediaType(MediaType).AllocFormatBuffer(SizeOf(TVideoInfo));
      if not Assigned(pvi) then
      begin
        Result := E_OUTOFMEMORY;
        exit;
      end;

      ZeroMemory(pvi, SizeOf(TVideoInfo));

      pvi^.bmiHeader.biCompression  := BI_RGB;
      pvi^.bmiHeader.biBitCount     := 24;
      pvi^.bmiHeader.biSize         := SizeOf(TBitmapInfoHeader);
      pvi^.bmiHeader.biWidth        := 320;
      pvi^.bmiHeader.biHeight       := 240;
      pvi^.bmiHeader.biPlanes       := 1;
      pvi^.bmiHeader.biSizeImage    := GetBitmapSize(@pvi^.bmiHeader);
      pvi^.bmiHeader.biClrImportant := 0;

      SetRectEmpty(pvi^.rcSource);  // we want the whole image area rendered.
      SetRectEmpty(pvi^.rcTarget);  // no particular destination rectangle

      MediaType^.majortype := MEDIATYPE_Video;
      MediaType^.subtype := GetBitmapSubtype(@pvi^.bmiHeader);
      MediaType^.formattype := FORMAT_VideoInfo;
      MediaType^.bTemporalCompression := False;
      MediaType^.lSampleSize := pvi^.bmiHeader.biSizeImage;
    end;
    else
    begin
      Result := VFW_S_NO_MORE_ITEMS;
      exit;
    end;
  end;

  Result := S_OK;
end;

function TScrollTextFilter.CopySample(msSource, msDest: IMediaSample): HRESULT;
var
  TimeStart, TimeEnd: TReferenceTime;
  MediaStart, MediaEnd: Int64;
  HR: HResult;
begin
  // Copy the sample times
  if (msSource.GetTime(TimeStart, TimeEnd) = NOERROR) then
      msDest.SetTime(@TimeStart, @TimeEnd);

  if (msSource.GetMediaTime(MediaStart, MediaEnd) = NOERROR) then
      msDest.SetMediaTime(@MediaStart, @MediaEnd);

  // Copy the Sync point property
  HR := msSource.IsSyncPoint();
  if (HR = S_OK) then
    msDest.SetSyncPoint(True)
  else if (HR = S_FALSE) then
    msDest.SetSyncPoint(False)
  else    // an unexpected error has occured...
  begin
    Result := E_UNEXPECTED;
    exit;
  end;

  // Copy the preroll property
  HR := msSource.IsPreroll();
  if (HR = S_OK) then
    msDest.SetPreroll(True)
  else if (HR = S_FALSE) then
    msDest.SetPreroll(False)
  else    // an unexpected error has occured...
  begin
    Result := E_UNEXPECTED;
    exit;
  end;

  // Copy the discontinuity property
  HR := msSource.IsDiscontinuity;
  if (HR = S_OK) then
    msDest.SetDiscontinuity(True)
  else if (HR = S_FALSE) then
    msDest.SetDiscontinuity(False)
  else    // an unexpected error has occured...
  begin
    Result := E_UNEXPECTED;
    exit;
  end;

  Result := S_OK;
end;

function TScrollTextFilter.ScrollTransform(msIn, msOut: IMediaSample): HRESULT;
var
  pmt: PAMMediaType;
  pvi: PVideoInfo;
  Width, Height: Integer;
  BitCount, ScanLine: Integer;
  DesktopHandle: HWND;
  DC, CompatibleDC: HDC;
  BitmapHandle: HBITMAP;
  Brush: HBRUSH;
  Font: HFONT;

  DataIn: PByte; // Pointer to input data
  R: TRect; // window rectangle

  StrText: PChar;
  Dest: PChar;
  Length: Integer;

  DataOut: PByte; // Pointer to output data
  Success: Integer;
  DataLength: Cardinal;

  Bmi: TBitmapInfo;
begin
  // get graphic infomation
  pmt := FOutput.CurrentMediaType.MediaType;

  // confirm format in CheckTransform()
  pvi := pmt^.pbFormat;

  Width    := pvi^.bmiHeader.biWidth;
  Height   := pvi^.bmiHeader.biHeight;
  BitCount := pvi^.bmiHeader.biBitCount;
  ScanLine := (((Width * BitCount) + 31) and not 31) div 8;

  // create canvas
  DesktopHandle := GetDesktopWindow;
  DC := GetDC(DesktopHandle);
  CompatibleDC := CreateCompatibleDC(DC);
  BitmapHandle := CreateCompatibleBitmap(DC, Width, Height); // from DC

  // set transparent mode (bacuase of DrawText())
  SetBkMode(CompatibleDC, TRANSPARENT);

  // background ("color key")
  Brush := CreateSolidBrush(RGB(16, 0, 16));

  // 폰트 생성 "Font Size"
  Font := CreateFont(11, 0, 0,  0, FW_NORMAL, 0, 0, 0,
      HANGEUL_CHARSET, OUT_STROKE_PRECIS, CLIP_STROKE_PRECIS,
      DRAFT_QUALITY, VARIABLE_PITCH or FF_SWISS, '바탕');

  try
    // get input text

    SetRect(R, 0, 0, Width, Height);

    if Failed(msIn.GetPointer(DataIn)) then
      raise Exception.Create('GetPointer Error');

    // select bitmap
    if SelectObject(CompatibleDC, BitmapHandle) = 0 then
      raise Exception.Create('SelectObject Bitmap Error');

    // select brush
    if SelectObject(CompatibleDC, Brush) = 0 then
      raise Exception.Create('SelectObject Brush Error');

    // erase canvas with "color key"
    FillRect(CompatibleDC, R, Brush);

    // draw text to canvas
    // Ignore zero length samples
    if (msIn.GetActualDataLength() > 0) then
    begin
      StrText := PChar(DataIn);

      // Trim <P> tag
//      Dest := strrchr((char *)pDataIn, '>');
//      if (pdest)
//          pstrText = (strcmp(pdest+1, " ") == 0 ? " " : pdest+1);
//
      Length := lstrlen(StrText);

      // select font
      if SelectObject(CompatibleDC, Font) = 0  then
        raise Exception.Create('SelectObject Font Error');

      // draw text
//{$IFDEF DEGREE 1}
      // 검은색 글자 테두리
      SetTextColor(CompatibleDC, RGB(0, 0, 0));

      OffsetRect(R, -1, -1);
      DrawText(CompatibleDC, StrText, Length, R,
          DT_CENTER or DT_BOTTOM or DT_NOPREFIX or DT_SINGLELINE);

      OffsetRect(R, 2, 0);
      DrawText(CompatibleDC, StrText, Length, R,
          DT_CENTER or DT_BOTTOM or DT_NOPREFIX or DT_SINGLELINE);

      OffsetRect(R, 0, 2);
      DrawText(CompatibleDC, StrText, Length, R,
          DT_CENTER or DT_BOTTOM or DT_NOPREFIX or DT_SINGLELINE);

      OffsetRect(R, -2, 0);
      DrawText(CompatibleDC, StrText, Length, R,
          DT_CENTER or DT_BOTTOM or DT_NOPREFIX or DT_SINGLELINE);

      // 흰색 글자, select "Font Color"
      SetTextColor(CompatibleDC, RGB(255, 255, 255));

      OffsetRect(R, 1, -1);
      DrawText(CompatibleDC, StrText, Length, R,
          DT_CENTER or DT_BOTTOM or DT_NOPREFIX or DT_SINGLELINE);
//{$ENDIF}

      GdiFlush();
    end;

    // get output data
    if Failed(msOut.GetPointer(DataOut)) then
      raise Exception.Create('GetPointer DataOut Error');

    FillChar(Bmi, SizeOf(BitmapInfo), 0);
    Bmi.bmiHeader.biSize := Sizeof(pvi^.bmiHeader);
    Bmi.bmiHeader.biHeight := Height;
    Bmi.bmiHeader.biWidth := Width;
    Bmi.bmiHeader.biPlanes := 1;
    Bmi.bmiHeader.biBitCount := 24;

    // retrieve DIB bitmap data
    Success := GetDIBits(CompatibleDC, BitmapHandle,
        0,                  // the first scan line to retrieve
        Height,            // the number of scan lines to retrieve
        DataOut,   // Pointer to a buffer to receive the bitmap data
        Bmi,   // Pointer to a BITMAPINFO structure
        DIB_RGB_COLORS      // the format of the bmiColors member
        );
    if (Success = 0) then
      raise Exception.Create('GetDIBits Error');
  except
    // release objects
    DeleteObject(Font);
    DeleteObject(Brush);
    DeleteObject(BitmapHandle);
    DeleteDC(CompatibleDC);
    ReleaseDC(DesktopHandle, DC);

    Result := E_FAIL;
    exit;
  end;

  // release objects
  DeleteObject(Font);
  DeleteObject(Brush);
  DeleteObject(BitmapHandle);
  DeleteDC(CompatibleDC);
  ReleaseDC(DesktopHandle, DC);

  // Copy the actual data length
  DataLength := SizeOf(TBitmapInfoHeader) + SizeOf(RGBQUAD) * 256 + Width * Height;
  msOut.SetActualDataLength(DataLength);

  Result := S_OK;
end;

initialization
  TBCClassFactory.CreateFilter(TScrollTextFilter, '_ScrollText', CLSID_ScrollText,
                               CLSID_LegacyAmFilterCategory, MERIT_DO_NOT_USE, 0, nil);
end.
