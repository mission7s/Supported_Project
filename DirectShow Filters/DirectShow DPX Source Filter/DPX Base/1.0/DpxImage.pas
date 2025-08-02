unit DpxImage;

{$MINENUMSIZE 4}
{$DEFINE REGISTER_TDPXIMAGE}

interface

uses Windows, Classes, Dialogs, SysUtils, Graphics, Jpeg, WinSock, DateUtils, Consts, Math;

resourcestring
{$IFNDEF REGISTER_TDPXIMAGE}
  SDPXToClipboard	= 'Clipboard operations not supported for DPX objects';
  SFailedPaste		= 'Failed to store DPX on clipboard';
{$ELSE}
  SFailedPaste = 'Failed to store DPX on clipboard';
{$ENDIF}
  SInvalidDpx = 'DPX image is not valid';
  SScanLine = 'Scan line index out of range';
  // File filter name
  SDPXImageFile		= 'DPX Image';
  SUnknownMagicNum = 'Unknown DPX magic number';

  SInvalidElement = 'Element number id not valid';

const
  SDPX_MAGIC_NUM = $58504453;
  XPDS_MAGIC_NUM = $53445058;

  MASK: array[0..31] of Cardinal =
  ( $00000000, $00000001, $00000003, $00000007, $0000000f,
    $0000001f, $0000003f, $0000007f, $000000ff, $000001ff,
    $000003ff, $000007ff, $00000fff, $00001fff, $00003fff,
    $00007fff, $0000ffff, $0001ffff, $0003ffff, $0007ffff,
    $000fffff, $001fffff, $003fffff, $007fffff, $00ffffff,
    $01ffffff, $03ffffff, $07ffffff, $0fffffff, $1fffffff,
    $3fffffff, $7fffffff );

{  MASK: array[0..31] of Cardinal =
  ( $00000000, $80000000, $c0000000, $e0000000, $f0000000,
    $f8000000, $fc000000, $fe000000, $ff000000, $ff800000,
    $ffc00000, $ffe00000, $fff00000, $fff80000, $fffc0000,
    $fffe0000, $ffff0000, $ffff8000, $ffffc000, $ffffe000,
    $fffff000, $fffff800, $fffffc00, $fffffe00, $ffffff00,
    $ffffff80, $ffffffc0, $ffffffe0, $fffffff0, $fffffff8,
    $fffffffc, $fffffffe ); }
type
  TEndianType = (etUndefined, etMSBEndian, etLSBEndian);

  TPackingType = (ptPacked, ptFilledA, ptFilledB);

  TPixelType = (
    ptUndefined,
    ptAlpha,
    ptBlack,
    ptBlue,
    ptCMYKA,
    ptCMYK,
    ptCyan,
    ptGrayAlpha,
    ptGray,
    ptGreen,
    ptIndexAlpha,
    ptIndex,
    ptMagenta,
    ptOpacity,
    ptRed,
    ptRGBA,
    ptRGBO,
    ptRGB,
    ptYellow,
    ptGrayPad,  // deprecated
    ptRGBPad,
    // 추가
    ptCbYCrY422,
    ptCbYCr444,
    ptChrominance
    );

  TColorSpaceType = (
    csUndefined,
    csRGB,
    csGRAY,
    csTransparent,
    csOHTA,
    csLab,
    csXYZ,
    csYCbCr,
    csYCC,
    csYIQ,
    csYPbPr,
    csYUV,
    csCMYK,
    cssRGB,
    csHSB,
    csHSL,
    csHWB,
    csRec601Luma,
    csRec601YCbCr,
    csRec709Luma,
    csRec709YCbCr,
    csLog,
    csCMY
    );

  T4Byte = array [0..3] of Byte;
  T4ByteArray = array [0..$effffff] of T4Byte;
  P4ByteArray = ^T4ByteArray;

  TRGBTripleArray = array [0..0] of TRGBTriple;
  PRGBTripleArray = ^TRGBTripleArray;

  TRGBQuadArray = array [0..0] of TRGBQuad;
  PRGBQuadArray = ^TRGBQuadArray;

  TRGBWord = record
    B: Word;
    G: Word;
    R: Word;
  end;

  TInt64Array = array[0..0] of Int64;
  PInt64Array = ^TInt64Array;

{  T3Word = array [0..3] of Word;
  T6ByteArray = array [0..0] of T6Byte;
  P6ByteArray = ^T6ByteArray; }

  TPixelBufferArray = array [0..0] of Word;
  PPixelBufferArray = ^TPixelBufferArray;

  TBitsPerPixel = (
    bp1Bit = 1,
    bp4Bit = 4,
    bp8Bit = 8,
    bp10Bit = 10,
    bp12Bit = 12,
    bp16Bit = 16,
    bp32Bit = 32,
    bp64Bit = 64
    );

  TColorMetric = (
    cmUserDefined = 0,
    cmPrintingDensity = 1,
    cmLinear = 2,
    cmLogarithmic = 3,
    cmUnspecifiedVideo = 4,
    cmSMTPE_240M = 5,
    cmCCIR709_1= 6,
    cmCCIR601_2_B_G= 7,
    cmCCIR601_2_M = 8,
    cmNTSCCompositeVideo = 9,
    cmPALCompositeVideo = 10,
    cmZLinear = 11,
    cmZHomogeneous = 12
    );

  TComponentType = (
    ctUndefined = 0,
    ctRed = 1,
    ctGreen = 2,
    ctBlue = 3,
    ctAlpha = 4,
    ctLuminance = 6,
    ctChrominance = 7,
    ctDepth = 8,
    ctCompositeVideo = 9,
    ctRGB = 50,
    ctRGBA = 51,
    ctABGR = 52,
    ctCbYCrY422 = 100,
    ctCbYACrYA4224 = 101,
    ctCbYCr444 = 102,
    ctCbYCrA4444 = 103,
    ctUserDef2Element = 150,
    ctUserDef3Element = 151,
    ctUserDef4Element = 152,
    ctUserDef5Element = 153,
    ctUserDef6Element = 154,
    ctUserDef7Element = 155,
    UserDef8Element = 156
    );

  // byte reversed float
  TReserveSingle = record
     case VType: Integer of
        0:(I: Cardinal);
        1:(F: Single);
  end;

  // Image 8 bit <-> 10 bit conversion parameters.
  TByteConversionParameters = record
    Gamma: Single;
    BlackPoint: Integer;
    WhitePoint: Integer;
  end;
  PByteConversionParameters = ^TByteConversionParameters;

  TDpxFileInfo = record
    MagicNum: Cardinal;                             // magic number $53445058 (SDPX) or $58504453 (XPDS)
    Offset: Cardinal;                               // offset to image data in bytes
    Vers: array[0..7] of AnsiChar;                      // which header format version is being used (v1.0)
    FileSize: Cardinal;                             // file size in bytes
    DittoKey: Cardinal;                             // read time short cut - 0 = same, 1 = new
    GenHdrSize: Cardinal;                           // generic header length in bytes
    IndHdrSize: Cardinal;                           // industry header length in bytes
    UserDataSize: Cardinal;                         // user-defined data length in bytes
    FileName: array[0..99] of AnsiChar;                 // image file name
    CreateDateTime: array[0..23] of AnsiChar;           // file creation date, yyyy:mm:dd:hh:mm:ss:LTZ
    Creator: array[0..99] of AnsiChar;                  // file creator's name
    Project: array[0..199] of AnsiChar;                 // project name
    Copyright: array[0..199] of AnsiChar;               // right to use or copyright info
    EncryptKey: Cardinal;                           // encryption key, FFFFFFF = unencrypted
    Reserved: array[0..103] of AnsiChar;                // reserved field TBD (need to pad)
  end;
  PDpxFileInfo = ^TDpxFileInfo;

  TDpxElementInfo = record
    DataSign: Cardinal;                             // data sign, 0 = unsigned, 1 = signed
                                                    // "Core set images are unsigned"
    RefLowData: Cardinal;                           // reference low data code value
    RefLowQuantity: Single;                         // reference low quantity represented
    RefHighData: Cardinal;                          // reference high data code value
    RefHighQuantity: Single;                        // reference high quantity represented
    Descriptor: Byte;                               // descriptor for image element
    Transfer: Byte;                                 // transfer characteristics for element
    Colorimetrc: Byte;                              // colormetric specification for element
    BitSize: Byte;                                  // bit size for element
    Packing: Word;                                  // packing for element
    Encoding: Word;                                 // encoding for element
    DataOffset: Cardinal;                           // offset to data of element
    EndOfLinePadding: Cardinal;                     // end of line padding used in element
    EndOfImagePadding: Cardinal;                    // end of image padding used in element
    Description: array[0..31] of AnsiChar;              // description of element
  end;
  PDpxElementInfo = ^TDpxElementInfo;

  TDpxImageInfo = record
    Orientation: Word;                              // image orientation
    NumberElements: Word;                           // number of image elements
    PixelsPerLine: Cardinal;                        // or x value
    LinesPerElement: Cardinal;                      // or y value, per element
    Elements: array[0..7] of TDpxElementInfo;       // NOTE THERE ARE EIGHT OF THESE
    Reserved: array[0..51] of AnsiChar;                 // reserved for future use (padding)
  end;
  PDpxImageInfo = ^TDpxImageInfo;

  TDpxOriginationInfo = record
    XOffset: Cardinal;                              // X offset
    YOffset: Cardinal;                              // Y offset
    XCenter: Single;                                // X center
    YCenter: Single;                                // Y center
    XOriginalSize: Cardinal;                        // X original size
    YOriginalSize: Cardinal;                        // Y original size
    FileName: array[0..99] of AnsiChar;                 // source image file name
    CreationDateTime: array[0..23] of AnsiChar;         // source image creation date and time
    InputDevice: array[0..31] of AnsiChar;              // input device name
    InputSerialNumber: array[0..31] of AnsiChar;        // input device serial number
    Border: array[0..3] of Word;                    // border validity (XL, XR, YT, YB)
    AspectRatio: array[0..1] of Cardinal;           // pixel aspect ratio (H:V)
    Reserved: array[0..27] of AnsiChar;                 // reserved for future use (padding)
  end;
  PDpxOriginationInfo = ^TDpxOriginationInfo;

  TDpxFilmInfo = record
    FilmManufacturerId: array[0..1] of AnsiChar;        // film manufacturer ID code (2 digits from film edge code)
    FilmType: array[0..1] of AnsiChar;                  // file type (2 digits from film edge code)
    Offset: array[0..1] of AnsiChar;                    // offset in perfs (2 digits from film edge code)
    Prefix: array[0..5] of AnsiChar;                    // prefix (6 digits from film edge code)
    Count: array[0..3] of AnsiChar;                     // count (4 digits from film edge code)
    Format: array[0..31] of AnsiChar;                   // format (i.e. academy)
    FramePosition: Cardinal;                        // frame position in sequence
    SequenceLen: Cardinal;                          // sequence length in frames
    HeldCount: Cardinal;                            // held count (1 = default)
    FrameRate: Single;                              // frame rate of original in frames/sec
    ShutterAngle: Single;                           // shutter angle of camera in degrees
    FrameID: array[0..31] of AnsiChar;                  // frame identification (i.e. keyframe)
    SlateInfo: array[0..99] of AnsiChar;                // slate information
    Reserved: array[0..55] of AnsiChar;                 // reserved for future use (padding)
  end;
  PDpxFilmInfo = ^TDpxFilmInfo;

  TDpxTelevisionInfo = record
    TimeCode: Cardinal;                             // SMPTE time code
    UserBits: Cardinal;                             // SMPTE user bits
    Interlace: Byte;                                // interlace ( 0 = noninterlaced, 1 = 2:1 interlace
    FieldNum: Byte;                                 // field number
    VideoSignal: Byte;                              // video signal standard (table 4)
    UnUsed: Byte;                                   // used for byte alignment only
    HorSampleRate: Single;                          // horizontal sampling rate in Hz
    VerSampleRate: Single;                          // vertical sampling rate in Hz
    FrameRate: Single;                              // temporal sampling rate or frame rate in Hz
    TimeOffset: Single;                             // time offset from sync to first pixel
    Gamma: Single;                                  // gamma value
    BlackLevel: Single;                             // black level code value
    BlackGain: Single;                              // black gain
    BreakPoint: Single;                             // breakpoint
    WhiteLevel: Single;                             // reference white level code value
    IntegrationTimes: Single;                       // integration time(s)
    Reserved: array[0..75] of Byte;                 // reserved for future use (padding)
  end;
  PDpxTelevisionInfo = ^TDpxTelevisionInfo;

  TDpxUserDefinedInfo = record
    UserID: array[0..31] of AnsiChar;                   // user defined identifacation string
    Data: PByte;                                    // user defined data
  end;
  PDpxUserDefinedInfo = ^TDpxUserDefinedInfo;

  TDpxHeader = record
    FileInfo: TDpxFileInfo;
    ImageInfo: TDpxImageInfo;
    OriginationInfo: TDpxOriginationInfo;
    FilmInfo: TDpxFilmInfo;
    TelevisionInfo: TDpxTelevisionInfo;
    UserDefinedInfo: TDpxUserDefinedInfo;
  end;
  PDpxHeader = ^TDpxHeader;

{  TBitmapImage = class(TSharedImage)
  private
    FHandle: HBITMAP;     // DDB or DIB handle, used for drawing
    FMaskHandle: HBITMAP; // DDB handle
    FPalette: HPALETTE;
    FDIBHandle: HBITMAP;  // DIB handle corresponding to TDIBSection
    FDIB: TDIBSection;
    FSaveStream: TMemoryStream; // Save original RLE stream until image is modified
    FOS2Format: Boolean;  // Write BMP file header, color table in OS/2 format
    FHalftone: Boolean;   // FPalette is halftone; don't write to file
  protected
    procedure FreeHandle; override;
  public
    destructor Destroy; override;
  end; }

  TDpxImage = class(TGraphic)
  private
    FBitmap: TBitmap;
    FHeader: TDpxHeader;
    FIsImageInfo: Boolean;
    FIsOriginationInfo: Boolean;
    FIsFilmInfo: Boolean;
    FIsTelevisionInfo: Boolean;
    FIsUserDefinedInfo: Boolean;

    FEndianType: TEndianType;
    FPackingType: array[0..7] of TPackingType;
    FBitsPerPixel: array[0..7] of TBitsPerPixel;
    FComponentType: array[0..7] of TComponentType;
    FColorMetric: array[0..7] of TColorMetric;
    FSamplesPerPixel: array[0..7] of Word;
    FPixelType: array[0..7] of TPixelType;
    FColorSpaceType: array[0..7] of TColorSpaceType;
    FNumberElements: Word;

    FElementNumber: Word;

    FBmpLineSize: Integer;
    FBmpData: Pointer;
    FBmpDataSize: Integer;

    FPixelData: array[0..7] of Pointer;
    FPixelDataSize: array[0..7] of Integer;
    FPixelLineSize: array[0..7] of Cardinal;

    FOffset: array[0..7] of Word;
    FData: array[0..7] of Pointer;
    FDataSize: array[0..7] of Integer;
    FDataLineSize: array[0..7] of Cardinal;

    FIsDrawing: Boolean;

    function GetScanline(ARow: Integer): Pointer;

    function GetBitsPerPixel(Index: Integer): TBitsPerPixel;
    function GetPackingType(Index: Integer): TPackingType;
    function GetSamplesPerPixel(Index: Integer): Word;
    function GetNumberElements: Word;

    function GetData(Index: Integer): Pointer;
    function GetDataSize(Index: Integer): Integer;

    procedure SetBitsPerPixel(Index: Integer; Value: TBitsPerPixel);
    procedure SetEndianType(Value: TEndianType);
    procedure SetPackingType(Index: Integer; Value: TPackingType);
//    procedure SetSamplesPerPixel(Index: Integer; Value: Word);
    procedure SetNumberElements(Value: Word);

    procedure ReadStream(AStream: TStream; ASize: Longint);
    procedure ReadHeader(AStream: TStream; AMagicNum: Cardinal);
    procedure Decode(AStream: TStream; AOffSet: Cardinal);

    procedure GrayFill1Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GrayFill4Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GrayFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GrayFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure GrayFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure GrayFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GrayFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GrayFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure RedFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RedFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure RedFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure RedFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RedFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RedFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure GreenFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GreenFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure GreenFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure GreenFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GreenFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure GreenFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure BlueFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure BlueFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure BlueFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure BlueFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure BlueFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure BlueFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure AlphaFill1Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure AlphaFill4Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure AlphaFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure AlphaFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure AlphaFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure AlphaFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure AlphaFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure AlphaFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure RGBFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RGBFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure RGBFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure RGBFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RGBFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RGBFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure RGBAFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RGBAFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure RGBAFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure RGBAFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RGBAFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure RGBAFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure CbYCrY422Fill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure CbYCrY422Fill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure CbYCrY422Fill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure CbYCrY422Fill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure CbYCr444Fill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure CbYCr444Fill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure CbYCr444Fill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure CbYCr444Fill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure ChrominanceFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
    procedure ChrominanceFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure ChrominanceFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
    procedure ChrominanceFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);

    procedure WriteStream(AStream: TStream; AWriteSize: Boolean);
    procedure WriteHeader(AStream: TStream);
  protected
    // pnm, tiff only
    FMinIsWhite: Boolean;


    procedure Changed(Sender: TObject); override;
//    function GetEmpty: Boolean; override;
    function GetHeight: Integer; override;
//    function GetPalette: HPALETTE; override;
    function GetWidth: Integer; override;

    function GetEmpty: Boolean; override;

    procedure Draw(ACanvas: TCanvas; const Rect: TRect); override;
    function Equals(Graphic: TGraphic): Boolean; override;

    procedure AssignTo(Dest: TPersistent); override;
    procedure ReadData(AStream: TStream); override;
    procedure SetHeight(Value: Integer); override;
//    procedure SetPalette(Value: HPALETTE); override;
    procedure SetWidth(Value: Integer); override;
    procedure WriteData(AStream: TStream); override;

    procedure NewBitmap;
    procedure FreeBitmap;

    procedure NewImage;
    procedure NewData(Index: Integer = 0);
    property SamplesPerPixel[Index: Integer]: Word read GetSamplesPerPixel;// write SetSamplesPerPixel;
  public
    constructor Create; override;
    destructor Destroy; override;
//    procedure Assign(Source: TPersistent); override;
    procedure FreeImage;
    procedure FreeData(Index: Integer = 0);

    procedure Assign(Source: TPersistent); override;

    procedure LoadFromClipboardFormat(AFormat: Word; AData: THandle;
      APalette: HPALETTE); override;
    procedure SaveToClipboardFormat(var AFormat: Word; var AData: THandle;
      var APalette: HPALETTE); override;
    procedure LoadFromStream(AStream: TStream); override;

    procedure SaveToStream(AStream: TStream); override;

    property BitsPerPixel[Index: Integer]: TBitsPerPixel read GetBitsPerPixel write SetBitsPerPixel;
    property Data[Index: Integer]: Pointer read GetData;
    property DataSize[Index: Integer]: Integer read GetDataSize;
    property EndianType: TEndianType read FEndianType write SetEndianType;

    property Empty: boolean read GetEmpty;
    property Header: TDpxHeader read FHeader;
    property PackingType[Index: Integer]: TPackingType read GetPackingType write SetPackingType;
    property ScanLine[Row: Integer]: Pointer read GetScanLine;

    property Bitmap: TBitmap read FBitmap;


    property IsImageInfo: Boolean read FIsImageInfo;
    property IsOriginationInfo: Boolean read FIsOriginationInfo;
    property IsFilmInfo: Boolean read FIsFilmInfo;
    property IsTelevisionInfo: Boolean read FIsTelevisionInfo;
    property IsUserDefinedInfo: Boolean read FIsUserDefinedInfo;
  end;

var
  CF_DPX: WORD;

implementation

{ Exception routines }

procedure InvalidOperation(Str: PResStringRec);
begin
  raise EInvalidGraphicOperation.CreateRes(Str);
end;

procedure InvalidDpx;
begin
  raise EInvalidGraphic.CreateRes(@SInvalidDpx);
end;

procedure YCbCrToRGB8Bit(Y, Cb, Cr: Byte; var R, G, B: Byte);
begin
  R := Y + Round(1.40200 * (Cr - 128));
  G := Y - Round(0.34414 * (Cb - 128) + (0.71414 * (Cr - 128)));
  B := Y + Round(1.77200 * (Cb - 128));
end;

procedure YCbCrToRGB10Bit(Y, Cb, Cr: Word; var R, G, B: Word);
begin
  R := Y + Round(1.40200 * (Cr - 512));
  G := Y - Round(0.34414 * (Cb - 512) + (0.71414 * (Cr - 512)));
  B := Y + Round(1.77200 * (Cb - 512));
end;

procedure YCbCrToRGB12Bit(Y, Cb, Cr: Word; var R, G, B: Word);
begin
  R := Y + Round(1.40200 * (Cr - 2048));
  G := Y - Round(0.34414 * (Cb - 2048) + (0.71414 * (Cr - 2048)));
  B := Y + Round(1.77200 * (Cb - 2048));
end;

procedure YCbCrToRGB16Bit(Y, Cb, Cr: Word; var R, G, B: Word);
begin
  R := Y + Round(1.40200 * (Cr - 32768));
  G := Y - Round(0.34414 * (Cb - 32768) + (0.71414 * (Cr - 32768)));
  B := Y + Round(1.77200 * (Cb - 32768));
end;

// byte reversed single
function htonf(F: Single): Single;
var
  R: TReserveSingle;
begin
  R.F := F;
  R.I := htonl(R.I);
  Result := R.F;
end;

function ntohf(F: Single): Single;
var
  R: TReserveSingle;
begin
  R.F := F;
  R.I := ntohl(R.I);
  Result := R.F;
end;

function ReadShortValue(AEndianType: TEndianType; AValue: Word): Word;
begin
  case AEndianType of
    etMSBEndian: Result := ntohs(AVAlue);
    etLSBEndian: Result := AValue;
    else Result := 0;
  end;
end;

function ReadLongValue(AEndianType: TEndianType; AValue: Cardinal): Cardinal;
begin
  case AEndianType of
    etMSBEndian: Result := ntohl(AVAlue);
    etLSBEndian: Result := AValue;
    else Result := 0;
  end;
end;

function ReadSingleValue(AEndianType: TEndianType; AValue: Single): Single;
begin
  case AEndianType of
    etMSBEndian: Result := ntohf(AVAlue);
    etLSBEndian: Result := AValue;
    else Result := 0;
  end;
end;

function WriteShortValue(AEndianType: TEndianType; AValue: Word): Word;
begin
  case AEndianType of
    etMSBEndian: Result := htons(AVAlue);
    etLSBEndian: Result := AValue;
    else Result := 0;
  end;
end;

function WriteLongValue(AEndianType: TEndianType; AValue: Cardinal): Cardinal;
begin
  case AEndianType of
    etMSBEndian: Result := htonl(AVAlue);
    etLSBEndian: Result := AValue;
    else Result := 0;
  end;
end;

function WriteSingleValue(AEndianType: TEndianType; AValue: Single): Single;
begin
  case AEndianType of
    etMSBEndian: Result := htonf(AVAlue);
    etLSBEndian: Result := AValue;
    else Result := 0;
  end;
end;

function BytesPerDpxLine(APixelsPerLine, ASamplesPerPixel: Cardinal; ABitsPerPixel: TBitsPerPixel; APackingType: TPackingType): Integer;
begin
  case ABitsPerPixel of
    bp1Bit: Result := 4 * (((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel)) + 31) div 32);
    bp8Bit: Result := 4 * (((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel)) + 31) div 32);
    bp10Bit:
      case APackingType of
//        ptPacked: Result := Round((ASamplesPerPixel * Integer(ABitsPerPixel) / 32 * APixelsPerLine) + 0.5) * 32 div 8;
        ptPacked: Result := 4 * Trunc((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel) + 31) / 32);
//        4*(((size_t) samples_per_pixel*columns*bits_per_pixel+31)/32);
//        else Result := ((((ASamplesPerPixel * Integer(ABitsPerPixel)) + 31) and not 31) * APixelsPerLine) div 8;
        else Result := 4 * Trunc(((32 * (ASamplesPerPixel * APixelsPerLine) / 3) + 31) / 32);
//        else Result := ((((ASamplesPerPixel * Integer(ABitsPerPixel)) + 31) and not 31) * APixelsPerLine) div 8;
//        else Result := 4*(((size_t) (32*((samples_per_pixel*columns)/3))+31)/32);
//        else Result := 4*(((size_t) (32*((samples_per_pixel*columns)/3))+31)/32);
      end;
    bp12Bit:
      case APackingType of
//        ptPacked: Result := Round((ASamplesPerPixel * Integer(ABitsPerPixel) / 32 * APixelsPerLine) + 0.5) * 32 div 8;
        ptPacked: Result := 4 * Trunc((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel) + 31) / 32);
        else Result := 2 * (((16 * ASamplesPerPixel * APixelsPerLine) + 15) div 16);
      end;
    bp16Bit: Result := 2 * (((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel)) + 8) div 16);
    bp32Bit: Result := 4 * (((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel)) + 31) div 32);
    bp64Bit: Result := 8 * (((ASamplesPerPixel * APixelsPerLine * Integer(ABitsPerPixel)) + 63) div 64);
  end;
//  ShowMessage(IntToStr(Result));
end;

function BytesPerPixelLine(APixelsPerLine, ASamplesPerPixel: Cardinal; ABitsPerPixel: TBitsPerPixel): Integer;
var
  SampleSize: Integer;
begin
  case ABitsPerPixel of
    bp1Bit,
    bp8Bit: SampleSize := 8;
    bp10Bit,
    bp12Bit,
    bp16Bit: SampleSize := 16;
    bp32Bit: SampleSize := 32;
    bp64Bit: SampleSize := 64;
  end;

  Result := ((ASamplesPerPixel * SampleSize) * APixelsPerLine) div 8;
end;

function BytesPerScanline(APixelsPerScanline, ABitsPerPixel, AAlignment: Longint): Longint;
begin
  // Packed
  Dec(AAlignment);
  Result := ((APixelsPerScanline * ABitsPerPixel) + AAlignment) and not AAlignment;
  Result := Result div 8;
//  ShowMessage(IntToStr(Result));
end;

procedure GetBitmapInfoHeader(Bitmap: HBITMAP; var Info: TBitmapInfoHeader;
  PixelFormat: TPixelFormat);
// From graphics.pas, "optimized" for our use
var
  DIB		: TDIBSection;
  Bytes		: Integer;
begin
  DIB.dsbmih.biSize := 0;
  Bytes := GetObject(Bitmap, SizeOf(DIB), @DIB);
  if (Bytes = 0) then InvalidOperation(@SInvalidBitmap);

  if (Bytes >= (sizeof(DIB.dsbm) + sizeof(DIB.dsbmih))) and
    (DIB.dsbmih.biSize >= sizeof(DIB.dsbmih)) then
    Info := DIB.dsbmih
  else
  begin
    FillChar(Info, sizeof(Info), 0);
    with Info, DIB.dsbm do
    begin
      biSize := SizeOf(Info);
      biWidth := bmWidth;
      biHeight := bmHeight;
    end;
  end;
  case PixelFormat of
    pf1bit: Info.biBitCount := 1;
    pf4bit: Info.biBitCount := 4;
    pf8bit: Info.biBitCount := 8;
    pf24bit: Info.biBitCount := 24;
    pf32bit: Info.biBitCount := 32;
  else
    InvalidOperation(@SInvalidPixelFormat);
    // Info.biBitCount := DIB.dsbm.bmBitsPixel * DIB.dsbm.bmPlanes;
  end;
  Info.biPlanes := 1;
  Info.biCompression := BI_RGB; // Always return data in RGB format
  Info.biSizeImage := BytesPerScanline(Info.biWidth, Info.biBitCount, 32) * Cardinal(Abs(Info.biHeight));
end;

{ TDpxImage }

constructor TDpxImage.Create;
begin
  FillChar(FHeader, SizeOf(TDpxHeader), #0);
  FIsImageInfo := False;
  FIsOriginationInfo := False;
  FIsFilmInfo := False;
  FIsTelevisionInfo := False;
  FIsUserDefinedInfo := False;

  FMinIsWhite := False;

  FBitmap := TBitmap.Create;
  FBitmap.PixelFormat := pf32bit;
  inherited Create;
end;

destructor TDpxImage.Destroy;
begin
  if (FBitmap <> nil) then
  begin
    FBitmap.Free;
    FBitmap := nil;
  end;

  FreeImage;
  inherited Destroy;
end;

function TDpxImage.GetScanLine(ARow: Integer): Pointer;
begin
//  Changing(Self);
  if (ARow < 0) or (ARow >= Height) or (FBitmap = nil) then
      InvalidOperation(@SScanLine);

  Result := FBitmap.ScanLine[ARow];

{  Integer(Result) := Integer(FBmpData) +
    ARow * BytesPerScanline(Width, Integer(FScanLineFormat), 32); }
end;

procedure TDpxImage.Changed(Sender: TObject);
begin
//  FMaskBitsValid := False;
  inherited Changed(Sender);
end;

function TDpxImage.GetHeight: Integer;
begin
  Result := FHeader.ImageInfo.LinesPerElement;
end;

function TDpxImage.GetWidth: Integer;
begin
  Result := FHeader.ImageInfo.PixelsPerLine;
end;

function TDpxImage.GetEmpty: Boolean;
begin
  Result := ((FNumberElements <= 0) or (Height = 0) or (Width = 0));
end;

function TDpxImage.GetBitsPerPixel(Index: Integer): TBitsPerPixel;
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

//  Result := TBitsPerPixel(FHeader.ImageInfo.Elements[Index].BitSize);
  Result := FBitsPerPixel[Index];
end;

function TDpxImage.GetPackingType(Index: Integer): TPackingType;
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

//  Result := TPackingType(FHeader.ImageInfo.Elements[Index].Packing);
  Result := FPackingType[Index];
end;

function TDpxImage.GetSamplesPerPixel(Index: Integer): Word;
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

  Result := FSamplesPerPixel[Index];
end;

function TDpxImage.GetNumberElements: Word;
begin
  Result := FNumberElements;
end;

function TDpxImage.GetData(Index: Integer): Pointer;
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

  Result := FData[Index];
end;

function TDpxImage.GetDataSize(Index: Integer): Integer;
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

  Result := FDataSize[Index];
end;

procedure TDpxImage.SetBitsPerPixel(Index: Integer; Value: TBitsPerPixel);
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

  if FBitsPerPixel[Index] <> Value then
  begin
    FBitsPerPixel[Index] := Value;
    FHeader.ImageInfo.Elements[Index].BitSize := Byte(Value);

    // 이미지 포인터 조절 해야 함
  end;
end;

procedure TDpxImage.SetEndianType(Value: TEndianType);
begin
  if FEndianType <> Value then
  begin
    FEndianType := Value;
    case Value of
      etMSBEndian: FHeader.FileInfo.MagicNum := SDPX_MAGIC_NUM;
      etLSBEndian: FHeader.FileInfo.MagicNum := XPDS_MAGIC_NUM;
      else InvalidOperation(@SUnknownMagicNum);
    end;

    // Endian에 따라 Header 데이터 값 다시 써야 함.
  end;
end;

procedure TDpxImage.SetPackingType(Index: Integer; Value: TPackingType);
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

  if FPackingType[Index] <> Value then
  begin
    FPackingType[Index] := Value;
    FHeader.ImageInfo.Elements[Index].Packing := Word(Value);

    // 이미지 포인터 조절 해야 함
  end;
end;

procedure TDpxImage.SetNumberElements(Value: Word);
begin
  if (Value < 0) or (Value > 7) then InvalidOperation(@SInvalidElement);

  if FNumberElements <> Value then
  begin
    FNumberElements := Value;
    FHeader.ImageInfo.NumberElements := Value;

    // 이미지 포인터 조절 해야 함
  end;
end;

{procedure TDpxImage.SetSamplesPerPixel(Index: Integer; Value: Word);
begin
  if (Index < 0) or (Index > 7) then InvalidOperation(@SInvalidElement);

  if FSamplesPerPixel[Index] <> Value then
  begin
    FSamplesPerPixel[Index] := Value;

    // 이미지 포인터 조절 해야 함
  end;
end; }

procedure TDpxImage.SetHeight(Value: Integer);
begin
  if FHeader.ImageInfo.LinesPerElement <> Value then
  begin
    FHeader.ImageInfo.LinesPerElement := Value;
    Changed(Self);
  end;
  if FBitmap <> nil then FBitmap.Height := FHeader.ImageInfo.LinesPerElement;
end;

procedure TDpxImage.SetWidth(Value: Integer);
begin
  FHeader.ImageInfo.PixelsPerLine := Value;
  if FBitmap <> nil then FBitmap.Width := Value;
  Changed(Self);
end;

procedure TDpxImage.WriteData(AStream: TStream);
begin
  WriteStream(AStream, True);
end;

procedure TDpxImage.WriteStream(AStream: TStream; AWriteSize: Boolean);
const
  PalSize: array [Boolean] of Byte = (sizeof(TRGBQuad), sizeof(TRGBTriple));
var
  I: Integer;
  Size, ColorCount: DWORD;
  HeaderSize: DWORD;
  BMF: TBitmapFileHeader;
  Save: THandle;
  BC: TBitmapCoreHeader;
  Colors: array [Byte] of TRGBQuad;
  OffSet: Cardinal;
begin
  if AWriteSize then
  begin
    OffSet := FHeader.FileInfo.Offset;
    Size := OffSet;
    for I := 0 to FNumberElements - 1 do
      Size := Size + FDataSize[I];
    AStream.WriteBuffer(Size, Sizeof(Size));
  end;

  WriteHeader(AStream);
  AStream.Seek(OffSet, soFromBeginning);
  for I := 0 to FNumberElements - 1 do
  begin
    AStream.WriteBuffer(FData[I]^, FDataSize[I]);
  end;

//  if FData <> nil then
{  begin
    OffSet := FHeader.FileInfo.Offset;
    if AWriteSize then
    begin
      Size := OffSet + FDataSize[0];
      AStream.WriteBuffer(Size, Sizeof(Size));
    end;
    WriteHeader(AStream);
    AStream.Seek(Offset, soFromBeginning);
    AStream.WriteBuffer(FData[0]^, FDataSize[0]);
  end; }
end;

procedure TDpxImage.WriteHeader(AStream: TStream);
var
  I: Integer;
  DataSize: Integer;
begin
  with FHeader do
  begin
    with FileInfo do
    begin
      Offset := WriteLongValue(FEndianType, Offset);
      FileSize := WriteLongValue(FEndianType, FileSize);
      DittoKey := WriteLongValue(FEndianType, DittoKey);
      GenHdrSize := WriteLongValue(FEndianType, GenHdrSize);
      IndHdrSize := WriteLongValue(FEndianType, IndHdrSize);
      UserDataSize := WriteLongValue(FEndianType, UserDataSize);
      EncryptKey := WriteLongValue(FEndianType, EncryptKey);
    end;
    AStream.WriteBuffer(FileInfo, SizeOf(TDpxFileInfo));

    // Image Information
    if FIsImageInfo then
    begin
      with ImageInfo do
      begin
        Orientation := WriteShortValue(FEndianType, Orientation);
        NumberElements := WriteShortValue(FEndianType, NumberElements);
        PixelsPerLine := WriteLongValue(FEndianType, PixelsPerLine);
        LinesPerElement := WriteLongValue(FEndianType, LinesPerElement);
        for I := 0 to 7 do
          with Elements[I] do
          begin
            DataSign := WriteLongValue(FEndianType, DataSign);
            RefLowData := WriteLongValue(FEndianType, RefLowData);
            RefLowQuantity := WriteSingleValue(FEndianType, RefLowQuantity);
            RefHighData := WriteLongValue(FEndianType, RefHighData);
            RefHighQuantity := WriteSingleValue(FEndianType, RefHighQuantity);
            Packing := WriteShortValue(FEndianType, Packing);
            Encoding := WriteShortValue(FEndianType, Encoding);
            DataOffset := WriteLongValue(FEndianType, DataOffset);
            EndOfLinePadding := WriteLongValue(FEndianType, EndOfLinePadding);
            EndOfImagePadding := WriteLongValue(FEndianType, EndOfImagePadding);
          end;
      end;
      AStream.WriteBuffer(ImageInfo, SizeOf(TDpxImageInfo));
    end;

    // Origination Information
    if FIsOriginationInfo then
    begin
      with OriginationInfo do
      begin
        XOffset := WriteLongValue(FEndianType, XOffset);
        YOffset := WriteLongValue(FEndianType, YOffset);
        XCenter := WriteSingleValue(FEndianType, XCenter);
        YCenter := WriteSingleValue(FEndianType, YCenter);
        XOriginalSize := WriteLongValue(FEndianType, XOriginalSize);
        YOriginalSize := WriteLongValue(FEndianType, YOriginalSize);
        for I := 0 to 3 do
          Border[I] := WriteShortValue(FEndianType, Border[I]);
        for I := 0 to 1 do
          AspectRatio[I] := WriteLongValue(FEndianType, AspectRatio[I]);
      end;
      AStream.WriteBuffer(OriginationInfo, SizeOf(TDpxOriginationInfo));
    end;

    // Film Info
    if FIsFilmInfo then
    begin
      with FilmInfo do
      begin
        FramePosition := WriteLongValue(FEndianType, FramePosition);
        SequenceLen := WriteLongValue(FEndianType, SequenceLen);
        HeldCount := WriteLongValue(FEndianType, HeldCount);
        FrameRate := WriteSingleValue(FEndianType, FrameRate);
        ShutterAngle := WriteSingleValue(FEndianType, ShutterAngle);
      end;
      AStream.WriteBuffer(FilmInfo, SizeOf(TDpxFilmInfo));
    end;

    // Television Info
    if FIsTelevisionInfo then
    begin
      with TelevisionInfo do
      begin
        TimeCode := WriteLongValue(FEndianType, TimeCode);
        UserBits := WriteLongValue(FEndianType, UserBits);
        HorSampleRate := WriteSingleValue(FEndianType, HorSampleRate);
        VerSampleRate := WriteSingleValue(FEndianType, VerSampleRate);
        FrameRate := WriteSingleValue(FEndianType, FrameRate);
        TimeOffset := WriteSingleValue(FEndianType, TimeOffset);
        Gamma := WriteSingleValue(FEndianType, Gamma);
        BlackLevel := WriteSingleValue(FEndianType, BlackLevel);
        BlackGain := WriteSingleValue(FEndianType, BlackGain);
        BreakPoint := WriteSingleValue(FEndianType, BreakPoint);
        WhiteLevel := WriteSingleValue(FEndianType, WhiteLevel);
      end;
      AStream.WriteBuffer(TelevisionInfo, SizeOf(TDpxTelevisionInfo));
    end;

    // User defined Info
    if FIsUserDefinedInfo then
    begin
      DataSize := ReadLongValue(FEndianType, FileInfo.UserDataSize) - StrLen(UserDefinedInfo.UserID);
      if DataSize > 0 then
      begin
        AStream.WriteBuffer(UserDefinedInfo.Data^, DataSize);
      end;
    end;
  end;
end;

procedure TDpxImage.NewBitmap;
begin
  FreeBitmap;
  FBitmap := TBitmap.Create;
end;

procedure TDpxImage.FreeBitmap;
begin
  if (FBitmap <> nil) then
  begin
    FBitmap.Free;
    FBitmap := nil;
  end;
end;

procedure TDpxImage.NewImage;
var
  I: Integer;
begin
  FreeImage;

  for I := 0 to FNumberElements - 1 do NewData(I);
end;

procedure TDpxImage.FreeImage;
var
  I: Integer;
begin
  for I := 0 to FNumberElements - 1 do FreeData(I);

  if (FIsUserDefinedInfo) and (Assigned(FHeader.UserDefinedInfo.Data)) then
  begin
    FreeMem(FHeader.UserDefinedInfo.Data);
    FHeader.UserDefinedInfo.Data := nil;
  end;
end;

procedure TDpxImage.NewData(Index: Integer = 0);
var
  DataSize: Integer;
  PixelSize: Integer;
//  BitmapSize: Integer;
begin
  FreeData(Index);

  FDataLineSize[Index] := BytesPerDpxLine(Width, FSamplesPerPixel[Index], FBitsPerPixel[Index], FPackingType[Index]);
  DataSize := FDataLineSize[Index] * Height;
//  if (DataSize mod 4) <> 0 then DataSize := ((DataSize div 4) + 1) * 4;
  if (DataSize <> 0) then
  begin
    GetMem(FData[Index], DataSize);
//    FillChar(FData[Index]^, DataSize, 0);
  end
  else FData[Index] := nil;
  FDataSize[Index] := DataSize;

  FPixelLineSize[Index] := BytesPerPixelLine(Width, FSamplesPerPixel[Index], FBitsPerPixel[Index]);
  PixelSize := FPixelLineSize[Index] * Height;
  if (PixelSize <> 0) then
  begin
    GetMem(FPixelData[Index], PixelSize);
//    FillChar(FPixelData[Index]^, PixelSize, 0);
  end
  else FPixelData[Index] := nil;
  FPixelDataSize[Index] := PixelSize;

{  FBmpLineSize := BytesPerScanline(Width, Integer(FScanLineFormat), 32);
  BitmapSize := FBmpLineSize * Height;
  if (BitmapSize <> 0) then
  begin
    GetMem(FBmpData, BitmapSize);
//    FillChar(FBmpData^, BitmapSize, 0);
  end
  else FBmpData := nil; }
end;

procedure TDpxImage.FreeData(Index: Integer = 0);
begin
  if (FData[Index] <> nil) then FreeMem(FData[Index]);
  FDataSize[Index] := 0;
  FDataLineSize[Index] := 0;
  FData[Index] := nil;

  if (FPixelData[Index] <> nil) then FreeMem(FPixelData[Index]);
  FPixelLineSize[Index] := 0;
  FPixelData[Index] := nil;

{  if (FBmpData <> nil) then FreeMem(FBmpData);
  FBmpLineSize := 0;
  FBmpData := nil;  }
end;

procedure TDpxImage.ReadStream(AStream: TStream; ASize: Longint);
begin
  if ASize = 0 then
  begin
    FreeImage;
  end
  else
  begin
    AStream.ReadBuffer(FHeader.FileInfo, SizeOf(TDpxFileInfo));
    if (FHeader.FileInfo.MagicNum <> SDPX_MAGIC_NUM) and
       (FHeader.FileInfo.MagicNum <> XPDS_MAGIC_NUM) then InvalidDpx;
    ReadHeader(AStream, FHeader.FileInfo.MagicNum);
    Decode(AStream, FHeader.FileInfo.Offset);
  end;
end;

procedure TDpxImage.ReadHeader(AStream: TStream; AMagicNum: Cardinal);
var
  I: Integer;
  DataSize: Integer;
begin
  case AMagicNum of
    SDPX_MAGIC_NUM: FEndianType := etMSBEndian;
    XPDS_MAGIC_NUM: FEndianType := etLSBEndian;
    else FEndianType := etUndefined;
  end;

  with FHeader do
  begin
    with FileInfo do
    begin
      Offset := ReadLongValue(FEndianType, Offset);
      FileSize := ReadLongValue(FEndianType, FileSize);
      DittoKey := ReadLongValue(FEndianType, DittoKey);
      GenHdrSize := ReadLongValue(FEndianType, GenHdrSize);
      IndHdrSize := ReadLongValue(FEndianType, IndHdrSize);
      UserDataSize := ReadLongValue(FEndianType, UserDataSize);
      EncryptKey := ReadLongValue(FEndianType, EncryptKey);
    end;

    // Image Information
    if FileInfo.GenHdrSize > SizeOf(TDpxFileInfo) then
    begin
      AStream.ReadBuffer(ImageInfo, SizeOf(TDpxImageInfo));
      with ImageInfo do
      begin
        Orientation := ReadShortValue(FEndianType, Orientation);
        NumberElements := ReadShortValue(FEndianType, NumberElements);
        PixelsPerLine := ReadLongValue(FEndianType, PixelsPerLine);
        LinesPerElement := ReadLongValue(FEndianType, LinesPerElement);
        for I := 0 to 7 do
          with Elements[I] do
          begin
            DataSign := ReadLongValue(FEndianType, DataSign);
            RefLowData := ReadLongValue(FEndianType, RefLowData);
            RefLowQuantity := ReadSingleValue(FEndianType, RefLowQuantity);
            RefHighData := ReadLongValue(FEndianType, RefHighData);
            RefHighQuantity := ReadSingleValue(FEndianType, RefHighQuantity);
            Packing := ReadShortValue(FEndianType, Packing);
            Encoding := ReadShortValue(FEndianType, Encoding);
            DataOffset := ReadLongValue(FEndianType, DataOffset);
            EndOfLinePadding := ReadLongValue(FEndianType, EndOfLinePadding);
            EndOfImagePadding := ReadLongValue(FEndianType, EndOfImagePadding);
          end;

        Width := PixelsPerLine;
        Height := LinesPerElement;
      end;
      FIsImageInfo := True;
    end;

    // Origination Information
    if FileInfo.GenHdrSize > (SizeOf(TDpxFileInfo) + SizeOf(TDpxImageInfo)) then
    begin
      AStream.ReadBuffer(OriginationInfo, SizeOf(TDpxOriginationInfo));
      with OriginationInfo do
      begin
        XOffset := ReadLongValue(FEndianType, XOffset);
        YOffset := ReadLongValue(FEndianType, YOffset);
        XCenter := ReadSingleValue(FEndianType, XCenter);
        YCenter := ReadSingleValue(FEndianType, YCenter);
        XOriginalSize := ReadLongValue(FEndianType, XOriginalSize);
        YOriginalSize := ReadLongValue(FEndianType, YOriginalSize);
        for  I := 0 to 3 do
          Border[I] := ReadShortValue(FEndianType, Border[I]);
        for  I := 0 to 1 do
          AspectRatio[I] := ReadLongValue(FEndianType, AspectRatio[I]);
      end;
      FIsOriginationInfo := True;
    end;

    // Film Info
    if FileInfo.IndHdrSize > 0 then
    begin
      AStream.ReadBuffer(FilmInfo, SizeOf(TDpxFilmInfo));
      with FilmInfo do
      begin
        FramePosition := ReadLongValue(FEndianType, FramePosition);
        SequenceLen := ReadLongValue(FEndianType, SequenceLen);
        HeldCount := ReadLongValue(FEndianType, HeldCount);
        FrameRate := ReadSingleValue(FEndianType, FrameRate);
        ShutterAngle := ReadSingleValue(FEndianType, ShutterAngle);
      end;
      FIsFilmInfo := True;
    end;

    // Television Info
    if FileInfo.IndHdrSize > SizeOf(TDpxFilmInfo) then
    begin
      AStream.ReadBuffer(TelevisionInfo, SizeOf(TDpxTelevisionInfo));
      with TelevisionInfo do
      begin
        TimeCode := ReadLongValue(FEndianType, TimeCode);
        UserBits := ReadLongValue(FEndianType, UserBits);
        HorSampleRate := ReadSingleValue(FEndianType, HorSampleRate);
        VerSampleRate := ReadSingleValue(FEndianType, VerSampleRate);
        FrameRate := ReadSingleValue(FEndianType, FrameRate);
        TimeOffset := ReadSingleValue(FEndianType, TimeOffset);
        Gamma := ReadSingleValue(FEndianType, Gamma);
        BlackLevel := ReadSingleValue(FEndianType, BlackLevel);
        BlackGain := ReadSingleValue(FEndianType, BlackGain);
        BreakPoint := ReadSingleValue(FEndianType, BreakPoint);
        WhiteLevel := ReadSingleValue(FEndianType, WhiteLevel);
      end;
      FIsTelevisionInfo := True;
    end;

    // User defined Info
    if FileInfo.UserDataSize > 0 then
    begin
      AStream.ReadBuffer(UserDefinedInfo.UserID, SizeOf(UserDefinedInfo.UserID));
      DataSize := FileInfo.UserDataSize - StrLen(UserDefinedInfo.UserID);
      if DataSize > 0 then
      begin
        UserDefinedInfo.Data := GetMemory(DataSize);
        AStream.ReadBuffer(UserDefinedInfo.Data^, DataSize);
      end;
      FIsUserDefinedInfo := True;
    end;

    FNumberElements := ImageInfo.NumberElements;
    for I := 0 to FNumberElements - 1 do
      FOffset[I] := ImageInfo.Elements[I].DataOffset;

{    FPackingType := TPackingType(ImageInfo.Elements[0].Packing);
    FBitsPerPixel := TBitsPerPixel(ImageInfo.Elements[0].BitSize);
    FComponentType := TComponentType(ImageInfo.Elements[0].Descriptor);

    FSamplesPerPixel := 1;
    FPixelType := ptGray;
		case FComponentType of
      ctCbYCrY422: FSamplesPerPixel := 2;
      ctCbYACrYA4224,
      ctCbYCr444,
      ctRGB:
        begin
          FSamplesPerPixel := 3;
          FPixelType := ptRGB;
        end;
      ctABGR,
      ctRGBA:
        begin
          FSamplesPerPixel := 4;
          FPixelType := ptRGBA;
        end;
    end;

		case FComponentType of
      ctCbYCr444: FColorSpaceType := csRec709YCbCr;
      ctLuminance: FColorSpaceType := csRGB;
      else
      begin
        FColorSpaceType := csRGB;
        if (TColorMetric(ImageInfo.Elements[0].Transfer) = cmPrintingDensity) then
          FColorSpaceType := csLog;
      end;
    end;  }
//    FDataSize := AStream.Size - FileInfo.Offset;
//    ShowMessage(IntToStr(AStream.Size - FileInfo.Offset));
{    NewImage;

    FDataLineSize := BytesPerDpxLine(Width, FSamplesPerPixel, FBitsPerPixel, FPackingType);

    FDataSize := AStream.Size - FileInfo.Offset;
    FData := GetMemory(FDataSize);
//    NewImage;
    AStream.Seek(FileInfo.Offset, soFromBeginning);
    AStream.ReadBuffer(FData^, FDataSize);

    AllocBitmapBits(Width, Height, FScanLineFormat);
    FillBitmapBits(FBitsPerPixel, FSamplesPerPixel, FComponentType); }
  end;
end;

procedure TDpxImage.Decode(AStream: TStream; AOffSet: Cardinal);
var
  I: Integer;
begin
//  NewImage;
//    ShowMessage(IntToStr(FDataSize));
  for I := 0 to FNumberElements - 1 do
  begin
    FElementNumber := I;
    FPackingType[I] := TPackingType(FHeader.ImageInfo.Elements[I].Packing);
    FBitsPerPixel[I] := TBitsPerPixel(FHeader.ImageInfo.Elements[I].BitSize);
    FComponentType[I] := TComponentType(FHeader.ImageInfo.Elements[I].Descriptor);
    FColorMetric[I] := TColorMetric(FHeader.ImageInfo.Elements[I].Transfer);

    FSamplesPerPixel[I] := 1;
    FPixelType[I] := ptGray;
		case FComponentType[I] of
      ctRed: FPixelType[I] := ptRed;
      ctGreen: FPixelType[I] := ptGreen;
      ctBlue: FPixelType[I] := ptBlue;
      ctAlpha: FPixelType[I] := ptAlpha;
      ctCbYCrY422:
        begin
          FPixelType[I] := ptCbYCrY422;
          FSamplesPerPixel[I] := 2;
        end;
      ctCbYACrYA4224,
      ctCbYCr444:
        begin
          FPixelType[I] := ptCbYCr444;
          FSamplesPerPixel[I] := 3;
        end;
      ctChrominance: // 422
        begin
          FPixelType[I] := ptChrominance;
          FSamplesPerPixel[I] := 1;
        end;
      ctRGB:
        begin
          FSamplesPerPixel[I] := 3;
          FPixelType[I] := ptRGB;
        end;
      ctABGR,
      ctRGBA:
        begin
          FSamplesPerPixel[I] := 4;
          FPixelType[I] := ptRGBA;
        end;
    end;

		case FComponentType[I] of
      ctCbYCr444: FColorSpaceType[I] := csRec709YCbCr;
      ctLuminance: FColorSpaceType[I] := csRGB;
      else
      begin
        FColorSpaceType[I] := csRGB;
        if (TColorMetric(FHeader.ImageInfo.Elements[I].Transfer) = cmPrintingDensity) then
          FColorSpaceType[I] := csLog;
      end;
    end;

    NewData(I);
    AStream.Seek(FHeader.ImageInfo.Elements[I].DataOffset, soFromBeginning);
    AStream.ReadBuffer(FData[I]^, FDataSize[I]);

    case FPixelType[I] of
      ptGray:
        case FBitsPerPixel[I] of
          bp1Bit: GrayFill1Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp4Bit: GrayFill4Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp8Bit: GrayFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: GrayFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: GrayFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: GrayFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: GrayFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp64Bit: GrayFill64Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptRed,
      ptCyan:
        case FBitsPerPixel[I] of
          bp8Bit: RedFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: RedFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: RedFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: RedFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: RedFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp64Bit: RedFill64Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptGreen,
      ptMagenta:
        case FBitsPerPixel[I] of
          bp8Bit: GreenFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: GreenFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: GreenFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: GreenFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: GreenFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp64Bit: GreenFill64Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptBlue,
      ptYellow:
        case FBitsPerPixel[I] of
          bp8Bit: BlueFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: BlueFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: BlueFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: BlueFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: BlueFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp64Bit: BlueFill64Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptAlpha:
        case FBitsPerPixel[I] of
          bp1Bit: AlphaFill1Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp4Bit: AlphaFill4Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp8Bit: AlphaFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: AlphaFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: AlphaFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: AlphaFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: AlphaFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp64Bit: AlphaFill64Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptRGB:
        case FBitsPerPixel[I] of
          bp8Bit: RGBFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: RGBFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: RGBFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: RGBFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: RGBFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptRGBA:
        case FBitsPerPixel[I] of
          bp8Bit: RGBAFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: RGBAFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: RGBAFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: RGBAFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp32Bit: RGBAFill32Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptCbYCrY422:
        case FBitsPerPixel[I] of
          bp8Bit: CbYCrY422Fill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: CbYCrY422Fill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: CbYCrY422Fill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: CbYCrY422Fill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptCbYCr444:
        case FBitsPerPixel[I] of
          bp8Bit: CbYCr444Fill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: CbYCr444Fill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: CbYCr444Fill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: CbYCr444Fill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
      ptChrominance:
        case FBitsPerPixel[I] of
          bp8Bit: ChrominanceFill8Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
          bp10Bit: ChrominanceFill10Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp12Bit: ChrominanceFill12Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I], FPackingType[I]);
          bp16Bit: ChrominanceFill16Bit(FData[I], FPixelData[I], FDataLineSize[I], FPixelLineSize[I]);
        end;
    end;
  end;

{  case FBitsPerPixel of
    bp1Bit: ;
    bp8Bit: Fill10BitFilledA(FSamplesPerPixel, FComponentType);
    bp10Bit:
      case FPackingType of
        ptPacked: Fill10BitPacked(FSamplesPerPixel, FComponentType);
        ptFilledA: Fill10BitFilledA(FSamplesPerPixel, FComponentType);
        ptFilledB: Fill10BitFilledB(FSamplesPerPixel, FComponentType);
      end;
  end; }
end;

// Gray 1bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           |                               <-PP|
procedure TDpxImage.GrayFill1Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Byte;
  DataValue: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    while X <= Width - 1 do
    begin
      DataValue := ReadLongValue(FEndianTYpe, PIntegerArray(Data)^[X div 32]);
      I := 0;
      while (I < 32) and (X <= Width - 1) do
      begin
        P := (DataValue and (1 shl (I))) shr ((I div 8) * 8);
        case P of
          0: P := 0;
          else P := 255;
        end;
        PByteArray(PixelData)^[X] := P;

        BmpData^[X].rgbBlue   := P;
        BmpData^[X].rgbGreen  := P;
        BmpData^[X].rgbRed    := P;
        Inc(I);
        Inc(X);
      end;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Gray 4bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           | P1 | P2|
// 추가적인 테스트 및 수정 필요
procedure TDpxImage.GrayFill4Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Byte;
  DataValue: Byte;
  ShrValue: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    while X <= Width - 1 do
    begin
      I := 0;
      while (I < 2) and (X <= Width - 1) do
      begin
        case X mod 2 of
          0:
            begin
              DataValue := PByteArray(Data)^[X div 2];
              ShrValue := 4;
            end;
          1: ShrValue := 0;
        end;
        P := DataValue shr ShrValue and $f;
        PByteArray(PixelData)^[X] := P;

        BmpData^[X].rgbBlue   := P;
        BmpData^[X].rgbGreen  := P;
        BmpData^[X].rgbRed    := P;
        Inc(I);
        Inc(X);
      end;
    end;

{    for X := 0 to (Width div 2) - 1 do
    begin
      DataValue := PByteArray(Data)^[X];

      PByteArray(PixelData)^[X] := DataValue shr 4 and $f;

      BmpData^[X].rgbBlue   := DataValue shr 4 and $f;
      BmpData^[X].rgbGreen  := DataValue shr 4 and $f;
      BmpData^[X].rgbRed    := DataValue shr 4 and $f;

      PByteArray(PixelData)^[X * 2 + 1] := DataValue and $f;

      BmpData^[X * 2 + 1].rgbBlue   := DataValue and $f;
      BmpData^[X * 2 + 1].rgbGreen  := DataValue and $f;
      BmpData^[X * 2 + 1].rgbRed    := DataValue and $f;
    end; }
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Gray 8bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           |   P1   |   P2   |   P3   |   P4   |
procedure TDpxImage.GrayFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  DataValue: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      DataValue := PByteArray(Data)^[X];
      if FMinIsWhite then Dec(DataValue, 255);

      PByteArray(PixelData)^[X] := DataValue;

      BmpData^[X].rgbBlue   := DataValue;
      BmpData^[X].rgbGreen  := DataValue;
      BmpData^[X].rgbRed    := DataValue;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Gray 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    P1    |    P2    |    P3    |
//           -------------------------------------------------------------------------
// Filled B     |    P1    |    P2    |    P3    |
//           -------------------------------------------------------------------------
// Packed    NP4|    P3    |    P2    |    P1    | NP7|    P6    |    P5    |   NP4
//           -------------------------------------------------------------------------
procedure TDpxImage.GrayFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0: DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X div 3]);
        end;

        P := DataValue shr (ShrValue + ((2 - (X mod 3)) * 10)) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbBlue   := P shr 2;
        BmpData^[X].rgbGreen  := P shr 2;
        BmpData^[X].rgbRed    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0:
            case Padding of
              30:
                begin
                  DataValue := RemainValue;
                  RemainValue := 0;
                  Padding := 0;
                end;
              else
                begin
                  DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                  DataValue := (DataValue shl (Padding)) or RemainValue;

                  Inc(Padding, 2);
                  RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                  Inc(I);
                end;
            end;
        end;

        P := DataValue shr ((X mod 3) * 10) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbBlue   := P shr 2;
        BmpData^[X].rgbGreen  := P shr 2;
        BmpData^[X].rgbRed    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Gray 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     P1     | BL |     P2     | BL |     P3     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     P1     | BL |     P2     | BL |     P3     |
//           -------------------------------------------------------------------------
// Packed    |   NP3  |      P2     |     P1     | NP6|     P5     |     P4     | NP3
//           -------------------------------------------------------------------------
procedure TDpxImage.GrayFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianTYpe, PWordArray(Data)^[X]);
        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbBlue   := P shr 4;
        BmpData^[X].rgbGreen  := P shr 4;
        BmpData^[X].rgbRed    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 2 of
          0:
            begin
              case Padding of
                24:
                  begin
                    DataValue := RemainValue;
                    RemainValue := 0;
                    Padding := 0;
                  end;
                else
                  begin
                    DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                    DataValue := (DataValue shl (Padding)) or RemainValue;

                    Inc(Padding, 8);
                    RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                    Inc(I);
                  end;
                end;
            end;
        end;

        case X mod 2 of
          0: ShrValue := 0;
          1: ShrValue := 12;
          else ShrValue := 0;
        end;

        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbBlue   := P shr 4;
        BmpData^[X].rgbGreen  := P shr 4;
        BmpData^[X].rgbRed    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Gray 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        P1       |        P2       |        P3       |
procedure TDpxImage.GrayFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadShortValue(FEndianType, PWordArray(Data)^[X]);

      PWordArray(PixelData)^[X] := P;

      BmpData^[X].rgbBlue   := P shr 8;
      BmpData^[X].rgbGreen  := P shr 8;
      BmpData^[X].rgbRed    := P shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Gray 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |                 P1                |
procedure TDpxImage.GrayFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);

      PIntegerArray(PixelData)^[X] := P;

      BmpData^[X].rgbBlue   := P shr 24;
      BmpData^[X].rgbGreen  := P shr 24;
      BmpData^[X].rgbRed    := P shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Gray 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                P-2                |                P-1                |
procedure TDpxImage.GrayFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2 + 1]);
      P := (P shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2]);

      PInt64Array(PixelData)^[X * 3] := P;

      BmpData^[X].rgbBlue   := P shr 56;
      BmpData^[X].rgbGreen  := P shr 56;
      BmpData^[X].rgbRed    := P shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ctRed }

// Red 8bit structure
//           |12345678|12345678|12345678|
//           ----------------------------
//           |   R1   |   R2   |   R3   |
procedure TDpxImage.RedFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  DataValue: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      DataValue := PByteArray(Data)^[X];

      PByteArray(PixelData)^[X] := DataValue;

      BmpData^[X].rgbRed := DataValue;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Red 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    R1    |    R2    |    R3    |
//           -------------------------------------------------------------------------
// Filled B     |    R1    |    R2    |    R3    |
//           -------------------------------------------------------------------------
// Packed    NR4|    R3    |    R2    |    R1    | NR7|    R6    |    R5    |   NR4
//           -------------------------------------------------------------------------
procedure TDpxImage.RedFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0: DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X div 3]);
        end;

        P := DataValue shr (ShrValue + ((2 - (X mod 3)) * 10)) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbRed    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0:
            case Padding of
              30:
                begin
                  DataValue := RemainValue;
                  RemainValue := 0;
                  Padding := 0;
                end;
              else
                begin
                  DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                  DataValue := (DataValue shl (Padding)) or RemainValue;

                  Inc(Padding, 2);
                  RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                  Inc(I);
                end;
            end;
        end;

        P := DataValue shr ((X mod 3) * 10) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbRed    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Red 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     R1     | BL |     R2     | BL |     R3     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     R1     | BL |     R2     | BL |     R3     |
//           -------------------------------------------------------------------------
// Packed    |   NP3  |      R2     |     R1     | NP6|     R5     |     R4     | NP3
//           -------------------------------------------------------------------------
procedure TDpxImage.RedFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianTYpe, PWordArray(Data)^[X]);
        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbRed    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 2 of
          0:
            begin
              case Padding of
                24:
                  begin
                    DataValue := RemainValue;
                    RemainValue := 0;
                    Padding := 0;
                  end;
                else
                  begin
                    DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                    DataValue := (DataValue shl (Padding)) or RemainValue;

                    Inc(Padding, 8);
                    RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                    Inc(I);
                  end;
                end;
            end;
        end;

        case X mod 2 of
          0: ShrValue := 0;
          1: ShrValue := 12;
          else ShrValue := 0;
        end;

        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbRed    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Red 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        R1       |        R2       |        R3       |
procedure TDpxImage.RedFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadShortValue(FEndianType, PWordArray(Data)^[X]);

      PWordArray(PixelData)^[X] := P;

      BmpData^[X].rgbRed    := P shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Red 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |                 R1                |
procedure TDpxImage.RedFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);

      PIntegerArray(PixelData)^[X] := P;

      BmpData^[X].rgbRed    := P shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Red 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                R-2                |                R-1                |
procedure TDpxImage.RedFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2 + 1]);
      P := (P shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2]);

      PInt64Array(PixelData)^[X * 3] := P;

      BmpData^[X].rgbRed    := P shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ctGreen }

// Green 8bit structure
//           |12345678|12345678|12345678|
//           ----------------------------
//           |   G1   |   G2   |   G3   |
procedure TDpxImage.GreenFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  DataValue: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      DataValue := PByteArray(Data)^[X];

      PByteArray(PixelData)^[X] := DataValue;

      BmpData^[X].rgbGreen := DataValue;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Green 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    G1    |    G2    |    G3    |
//           -------------------------------------------------------------------------
// Filled B     |    G1    |    G2    |    G3    |
//           -------------------------------------------------------------------------
// Packed    NG4|    G3    |    G2    |    G1    | NG7|    G6    |    G5    |   NG4
//           -------------------------------------------------------------------------
procedure TDpxImage.GreenFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0: DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X div 3]);
        end;

        P := DataValue shr (ShrValue + ((2 - (X mod 3)) * 10)) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbGreen    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0:
            case Padding of
              30:
                begin
                  DataValue := RemainValue;
                  RemainValue := 0;
                  Padding := 0;
                end;
              else
                begin
                  DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                  DataValue := (DataValue shl (Padding)) or RemainValue;

                  Inc(Padding, 2);
                  RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                  Inc(I);
                end;
            end;
        end;

        P := DataValue shr ((X mod 3) * 10) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbGreen    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Green 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     G1     | BL |     G2     | BL |     G3     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     G1     | BL |     G2     | BL |     G3     |
//           -------------------------------------------------------------------------
// Packed    |   NG3  |      G2     |     G1     | NG6|     G5     |     G4     | NG3
//           -------------------------------------------------------------------------
procedure TDpxImage.GreenFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianTYpe, PWordArray(Data)^[X]);
        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbGreen    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 2 of
          0:
            begin
              case Padding of
                24:
                  begin
                    DataValue := RemainValue;
                    RemainValue := 0;
                    Padding := 0;
                  end;
                else
                  begin
                    DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                    DataValue := (DataValue shl (Padding)) or RemainValue;

                    Inc(Padding, 8);
                    RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                    Inc(I);
                  end;
                end;
            end;
        end;

        case X mod 2 of
          0: ShrValue := 0;
          1: ShrValue := 12;
          else ShrValue := 0;
        end;

        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbGreen    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Green 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        G1       |        G2       |        G3       |
procedure TDpxImage.GreenFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadShortValue(FEndianType, PWordArray(Data)^[X]);

      PWordArray(PixelData)^[X] := P;

      BmpData^[X].rgbGreen    := P shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Green 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |                 G1                |
procedure TDpxImage.GreenFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);

      PIntegerArray(PixelData)^[X] := P;

      BmpData^[X].rgbGreen    := P shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Green 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                G-2                |                G-1                |
procedure TDpxImage.GreenFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2 + 1]);
      P := (P shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2]);

      PInt64Array(PixelData)^[X * 3] := P;

      BmpData^[X].rgbGreen    := P shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ctBlue }

// Blue 8bit structure
//           |12345678|12345678|12345678|
//           ----------------------------
//           |   B1   |   B2   |   B3   |
procedure TDpxImage.BlueFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  DataValue: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      DataValue := PByteArray(Data)^[X];

      PByteArray(PixelData)^[X] := DataValue;

      BmpData^[X].rgbBlue := DataValue;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Blue 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    B1    |    B2    |    B3    |
//           -------------------------------------------------------------------------
// Filled B     |    B1    |    R2    |    R3    |
//           -------------------------------------------------------------------------
// Packed    NB4|    B3    |    B2    |    B1    | NB7|    B6    |    B5    |   NB4
//           -------------------------------------------------------------------------
procedure TDpxImage.BlueFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0: DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X div 3]);
        end;

        P := DataValue shr (ShrValue + ((2 - (X mod 3)) * 10)) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbBlue    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0:
            case Padding of
              30:
                begin
                  DataValue := RemainValue;
                  RemainValue := 0;
                  Padding := 0;
                end;
              else
                begin
                  DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                  DataValue := (DataValue shl (Padding)) or RemainValue;

                  Inc(Padding, 2);
                  RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                  Inc(I);
                end;
            end;
        end;

        P := DataValue shr ((X mod 3) * 10) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbBlue    := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Blue 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     B1     | BL |     B2     | BL |     B3     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     B1     | BL |     B2     | BL |     B3     |
//           -------------------------------------------------------------------------
// Packed    |   NB3  |      B2     |     B1     | NB6|     B5     |     B4     | NB3
//           -------------------------------------------------------------------------
procedure TDpxImage.BlueFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianTYpe, PWordArray(Data)^[X]);
        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbBlue    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 2 of
          0:
            begin
              case Padding of
                24:
                  begin
                    DataValue := RemainValue;
                    RemainValue := 0;
                    Padding := 0;
                  end;
                else
                  begin
                    DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                    DataValue := (DataValue shl (Padding)) or RemainValue;

                    Inc(Padding, 8);
                    RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                    Inc(I);
                  end;
                end;
            end;
        end;

        case X mod 2 of
          0: ShrValue := 0;
          1: ShrValue := 12;
          else ShrValue := 0;
        end;

        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbBlue    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Blue 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        B1       |        B2       |        B3       |
procedure TDpxImage.BlueFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadShortValue(FEndianType, PWordArray(Data)^[X]);

      PWordArray(PixelData)^[X] := P;

      BmpData^[X].rgbBlue    := P shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Blue 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |                 B1                |
procedure TDpxImage.BlueFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);

      PIntegerArray(PixelData)^[X] := P;

      BmpData^[X].rgbBlue    := P shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Blue 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                B-2                |                B-1                |
procedure TDpxImage.BlueFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2 + 1]);
      P := (P shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2]);

      PInt64Array(PixelData)^[X * 3] := P;

      BmpData^[X].rgbBlue    := P shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ctAlpha}

// Alpha 1bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           |                               <-PP|
procedure TDpxImage.AlphaFill1Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Byte;
  DataValue: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    while X <= Width - 1 do
    begin
      DataValue := ReadLongValue(FEndianTYpe, PIntegerArray(Data)^[X div 32]);
      I := 0;
      while (I < 32) and (X <= Width - 1) do
      begin
        P := (DataValue and (1 shl (I))) shr ((I div 8) * 8);
        case P of
          0: P := 0;
          else P := 255;
        end;
        PByteArray(PixelData)^[X] := P;

        BmpData^[X].rgbReserved   := P;
        Inc(I);
        Inc(X);
      end;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Alpha 4bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           | P1 | P2|
// 추가적인 테스트 및 수정 필요
procedure TDpxImage.AlphaFill4Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Byte;
  DataValue: Byte;
  ShrValue: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    while X <= Width - 1 do
    begin
      I := 0;
      while (I < 2) and (X <= Width - 1) do
      begin
        case X mod 2 of
          0:
            begin
              DataValue := PByteArray(Data)^[X div 2];
              ShrValue := 4;
            end;
          1: ShrValue := 0;
        end;
        P := DataValue shr ShrValue and $f;
        PByteArray(PixelData)^[X] := P;

        BmpData^[X].rgbReserved   := P;
        Inc(I);
        Inc(X);
      end;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Alpha 8bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           |   P1   |   P2   |   P3   |   P4   |
procedure TDpxImage.AlphaFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  DataValue: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      DataValue := PByteArray(Data)^[X];
      if FMinIsWhite then Dec(DataValue, 255);

      PByteArray(PixelData)^[X] := DataValue;

      BmpData^[X].rgbReserved   := DataValue;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Alpha 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    P1    |    P2    |    P3    |
//           -------------------------------------------------------------------------
// Filled B     |    P1    |    P2    |    P3    |
//           -------------------------------------------------------------------------
// Packed    NP4|    P3    |    P2    |    P1    | NP7|    P6    |    P5    |   NP4
//           -------------------------------------------------------------------------
procedure TDpxImage.AlphaFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0: DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X div 3]);
        end;

        P := DataValue shr (ShrValue + ((2 - (X mod 3)) * 10)) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbReserved   := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 3 of
          0:
            case Padding of
              30:
                begin
                  DataValue := RemainValue;
                  RemainValue := 0;
                  Padding := 0;
                end;
              else
                begin
                  DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                  DataValue := (DataValue shl (Padding)) or RemainValue;

                  Inc(Padding, 2);
                  RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                  Inc(I);
                end;
            end;
        end;

        P := DataValue shr ((X mod 3) * 10) and $3ff;
        PWordArray(PixelData)^[X] := P;

        BmpData^[X].rgbReserved   := P shr 2;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Alpha 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     P1     | BL |     P2     | BL |     P3     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     P1     | BL |     P2     | BL |     P3     |
//           -------------------------------------------------------------------------
// Packed    |   NP3  |      P2     |     P1     | NP6|     P5     |     P4     | NP3
//           -------------------------------------------------------------------------
procedure TDpxImage.AlphaFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  P: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      while X <= Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianTYpe, PWordArray(Data)^[X]);
        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbReserved    := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case X mod 2 of
          0:
            begin
              case Padding of
                24:
                  begin
                    DataValue := RemainValue;
                    RemainValue := 0;
                    Padding := 0;
                  end;
                else
                  begin
                    DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
                    DataValue := (DataValue shl (Padding)) or RemainValue;

                    Inc(Padding, 8);
                    RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
                    Inc(I);
                  end;
                end;
            end;
        end;

        case X mod 2 of
          0: ShrValue := 0;
          1: ShrValue := 12;
          else ShrValue := 0;
        end;

        P := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := P;
        BmpData^[X].rgbReserved   := P shr 4;
        Inc(X);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// Alpha 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        P1       |        P2       |        P3       |
procedure TDpxImage.AlphaFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadShortValue(FEndianType, PWordArray(Data)^[X]);

      PWordArray(PixelData)^[X] := P;

      BmpData^[X].rgbReserved   := P shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Alpha 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |                 P1                |
procedure TDpxImage.AlphaFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  P: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);

      PIntegerArray(PixelData)^[X] := P;

      BmpData^[X].rgbReserved   := P shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// Gray 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                P-2                |                P-1                |
procedure TDpxImage.AlphaFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  P: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      P := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2 + 1]);
      P := (P shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 2]);

      PInt64Array(PixelData)^[X * 3] := P;

      BmpData^[X].rgbReserved   := P shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ptRGB }

// RGB 8bit structure
//           |12345678|12345678|12345678|
//           ----------------------------
//           |    R   |    G   |    B   |
procedure TDpxImage.RGBFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      B := PByteArray(Data)^[X * 3 + 2];
      G := PByteArray(Data)^[X * 3 + 1];
      R := PByteArray(Data)^[X * 3];

      PByteArray(PixelData)^[X * 3] := B;
      PByteArray(PixelData)^[X * 3 + 1] := G;
      PByteArray(PixelData)^[X * 3 + 2] := R;

      BmpData^[X].rgbBlue   := B;
      BmpData^[X].rgbGreen  := G;
      BmpData^[X].rgbRed    := R;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// RGB 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    R     |    G     |    B     |
//           -------------------------------------------------------------------------
// Filled B     |    R     |    G     |    B     |
//           -------------------------------------------------------------------------
// Packed    NR2|    B1    |    G1    |    R1    | NR3|    B2    |    G2    |   NR2
//           -------------------------------------------------------------------------
procedure TDpxImage.RGBFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      for X := 0 to Width - 1 do
      begin
        DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);
        B := DataValue shr ShrValue and $3ff;
        G := DataValue shr (ShrValue + 10) and $3ff;
        R := DataValue shr (ShrValue + 20) and $3ff;

        PWordArray(PixelData)^[X * 3] := B;
        PWordArray(PixelData)^[X * 3 + 1] := G;
        PWordArray(PixelData)^[X * 3 + 2] := R;

        BmpData^[X].rgbBlue   := B shr 2;
        BmpData^[X].rgbGreen  := G shr 2;
        BmpData^[X].rgbRed    := R shr 2;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      for X := 0 to Width - 1 do
      begin
        case Padding of
          30:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 2);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        B := DataValue shr 20 and $3ff;
        G := DataValue shr 10 and $3ff;
        R := DataValue shr 0 and $3ff;

        PWordArray(PixelData)^[X * 3] := B;
        PWordArray(PixelData)^[X * 3 + 1] := G;
        PWordArray(PixelData)^[X * 3 + 2] := R;

        BmpData^[X].rgbBlue   := B shr 2;
        BmpData^[X].rgbGreen  := G shr 2;
        BmpData^[X].rgbRed    := R shr 2;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// RGB 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     R      | BL |     G      | BL |     B      | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     R      | BL |     G      | BL |     B      |
//           -------------------------------------------------------------------------
// Packed    |   NB1  |      G1     |     R1     | NB2|     G2     |    R2      | NB1
//           -------------------------------------------------------------------------
procedure TDpxImage.RGBFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  R, G, B: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      for X := 0 to Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 2]);
        B := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 1]);
        G := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3]);
        R := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X * 3] := B;
        PWordArray(PixelData)^[X * 3 + 1] := G;
        PWordArray(PixelData)^[X * 3 + 2] := R;

        BmpData^[X].rgbBlue   := B shr 4;
        BmpData^[X].rgbGreen  := G shr 4;
        BmpData^[X].rgbRed    := R shr 4;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          24:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 8);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        for J := 0 to 1 do
        begin
          case J of
            0: ShrValue := 0;
            1: ShrValue := 12;
            else ShrValue := 0;
          end;
          case (C mod 3) of
            0: R := DataValue shr ShrValue and $fff;
            1: G := DataValue shr ShrValue and $fff;
            2:
              begin
                B := DataValue shr ShrValue and $fff;
                PWordArray(PixelData)^[X * 3] := B;
                PWordArray(PixelData)^[X * 3 + 1] := G;
                PWordArray(PixelData)^[X * 3 + 2] := R;

                BmpData^[X].rgbBlue  := B shr 4;
                BmpData^[X].rgbGreen := G shr 4;
                BmpData^[X].rgbRed   := R shr 4;
                Inc(X);
              end;
          end;
          Inc(C);
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// RGB 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        R        |        G        |        B        |
procedure TDpxImage.RGBFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      B := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 2]);
      G := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 1]);
      R := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3]);

      PWordArray(PixelData)^[X * 3] := B;
      PWordArray(PixelData)^[X * 3 + 1] := G;
      PWordArray(PixelData)^[X * 3 + 2] := R;

      BmpData^[X].rgbBlue   := B shr 8;
      BmpData^[X].rgbGreen  := G shr 8;
      BmpData^[X].rgbRed    := R shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// RGB 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                 R                 |                 G                 |
procedure TDpxImage.RGBFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      B := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 2]);
      G := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 1]);
      R := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3]);

      PIntegerArray(PixelData)^[X * 3] := B;
      PIntegerArray(PixelData)^[X * 3 + 1] := G;
      PIntegerArray(PixelData)^[X * 3 + 2] := R;

      BmpData^[X].rgbBlue   := B shr 24;
      BmpData^[X].rgbGreen  := G shr 24;
      BmpData^[X].rgbRed    := R shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// RGB 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                R-2                |                R-1                |                G-2                |                G-1                |
procedure TDpxImage.RGBFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      B := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 5]);
      B := (B shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 4]);
      G := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 3]);
      G := (G shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 2]);
      R := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3 + 1]);
      R := (R shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 3]);

      PInt64Array(PixelData)^[X * 3] := B;
      PInt64Array(PixelData)^[X * 3 + 1] := G;
      PInt64Array(PixelData)^[X * 3 + 2] := R;

      BmpData^[X].rgbBlue   := B shr 56;
      BmpData^[X].rgbGreen  := G shr 56;
      BmpData^[X].rgbRed    := R shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ptRGBA }

// RGBA 8bit structure
//           |12345678|12345678|12345678|12345678|
//           -------------------------------------
//           |    R   |    G   |    B   |    A   |
procedure TDpxImage.RGBAFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  R, G, B, A: Byte;
  DataValue: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      A := PByteArray(Data)^[X * 4 + 3];
      B := PByteArray(Data)^[X * 4 + 2];
      G := PByteArray(Data)^[X * 4 + 1];
      R := PByteArray(Data)^[X * 4];

      PByteArray(PixelData)^[X * 4] := R;
      PByteArray(PixelData)^[X * 4 + 1] := G;
      PByteArray(PixelData)^[X * 4 + 2] := B;
      PByteArray(PixelData)^[X * 4 + 3] := A;

      BmpData^[X].rgbBlue     := B;
      BmpData^[X].rgbGreen    := G;
      BmpData^[X].rgbRed      := R;
      BmpData^[X].rgbReserved := A;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// RGBA 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    R     |    G     |    B     |  |    A     |    R1    |    G1    |
//           -------------------------------------------------------------------------
// Filled B     |    R     |    G     |    B     |  |    A     |    R1    |    G1    |
//           -------------------------------------------------------------------------
// Packed    NA1|    B1    |    G1    |    R1    | NB2|    G2    |    R2    |   NA1  | NG2  |    R2    |    A2    |  NB2 |  NR3   |    A3    |    B3    | NG2
//           -------------------------------------------------------------------------
procedure TDpxImage.RGBAFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  R, G, B, A: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;

  procedure FillRGBA;
  begin
    PWordArray(PixelData)^[X * 4] := B;
    PWordArray(PixelData)^[X * 4 + 1] := G;
    PWordArray(PixelData)^[X * 4 + 2] := R;
    PWordArray(PixelData)^[X * 4 + 3] := R;

    BmpData^[X].rgbBlue     := B shr 2;
    BmpData^[X].rgbGreen    := G shr 2;
    BmpData^[X].rgbRed      := R shr 2;
    BmpData^[X].rgbReserved := A shr 2;
    Inc(X);
  end;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      for I := 0 to (DataLineSize div 4) - 1 do
      begin
        DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
        case I mod 4 of
          0:
            begin
              R := DataValue shr (ShrValue + 20) and $3ff;
              G := DataValue shr (ShrValue + 10) and $3ff;
              B := DataValue shr ShrValue and $3ff;
            end;
          1:
            begin
              A := DataValue shr (ShrValue + 20) and $3ff;
              FillRGBA;

              R := DataValue shr (ShrValue + 10) and $3ff;
              G := DataValue shr ShrValue and $3ff;
            end;
          2:
            begin
              B := DataValue shr (ShrValue + 20) and $3ff;
              A := DataValue shr (ShrValue + 10) and $3ff;
              FillRGBA;

              R := DataValue shr ShrValue and $3ff;
            end;
          3:
            begin
              G := DataValue shr (ShrValue + 10) and $3ff;
              B := DataValue shr (ShrValue + 20) and $3ff;
              A := DataValue shr ShrValue and $3ff;
              FillRGBA;
            end;
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      J := 0;
      X := 0;
      ShrValue := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          30:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 2);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        case J mod 4 of
          0:
            begin
              R := DataValue shr 0 and $3ff;
              G := DataValue shr 10 and $3ff;
              B := DataValue shr 20 and $3ff;
            end;
          1:
            begin
              A := DataValue shr 0 and $3ff;
              FillRGBA;

              R := DataValue shr 10 and $3ff;
              G := DataValue shr 20 and $3ff;
            end;
          2:
            begin
              B := DataValue shr 0 and $3ff;
              A := DataValue shr 10 and $3ff;
              FillRGBA;

              R := DataValue shr 20 and $3ff;
            end;
          3:
            begin
              G := DataValue shr 0 and $3ff;
              B := DataValue shr 10 and $3ff;
              A := DataValue shr 20 and $3ff;
              FillRGBA;
            end;
        end;
        Inc(J);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// RGBA 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     R      | BL |     G      | BL |     B      | BL |     A      | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     R      | BL |     G      | BL |     B      | BL |     A      |
//           -------------------------------------------------------------------------
// Packed    |   NB1  |      G1     |     R1     | NB2|     G2     |    R2      | NB1
//           -------------------------------------------------------------------------
procedure TDpxImage.RGBAFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  R, G, B, A: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      for X := 0 to Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4 + 3]);
        A := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4 + 2]);
        B := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4 + 1]);
        G := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4]);
        R := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X * 4] := B;
        PWordArray(PixelData)^[X * 4 + 1] := G;
        PWordArray(PixelData)^[X * 4 + 2] := R;
        PWordArray(PixelData)^[X * 4 + 3] := A;

        BmpData^[X].rgbBlue     := B shr 4;
        BmpData^[X].rgbGreen    := G shr 4;
        BmpData^[X].rgbRed      := R shr 4;
        BmpData^[X].rgbReserved := A shr 4;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          24:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 8);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        for J := 0 to 1 do
        begin
          case J of
            0: ShrValue := 0;
            1: ShrValue := 12;
            else ShrValue := 0;
          end;
          case (C mod 4) of
            0: R := DataValue shr ShrValue and $fff;
            1: G := DataValue shr ShrValue and $fff;
            2: B := DataValue shr ShrValue and $fff;
            3:
              begin
                A := DataValue shr ShrValue and $fff;
                PWordArray(PixelData)^[X * 4] := B;
                PWordArray(PixelData)^[X * 4 + 1] := G;
                PWordArray(PixelData)^[X * 4 + 2] := R;

                BmpData^[X].rgbBlue     := B shr 4;
                BmpData^[X].rgbGreen    := G shr 4;
                BmpData^[X].rgbRed      := R shr 4;
                BmpData^[X].rgbReserved := A shr 4;
                Inc(X);
              end;
          end;
          Inc(C);
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// RGBA 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |        R        |        G        |        B        |        A        |
procedure TDpxImage.RGBAFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  R, G, B, A: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      A := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4 + 3]);
      B := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4 + 2]);
      G := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4 + 1]);
      R := ReadShortValue(FEndianType, PWordArray(Data)^[X * 4]);

      PWordArray(PixelData)^[X * 4] := B;
      PWordArray(PixelData)^[X * 4 + 1] := G;
      PWordArray(PixelData)^[X * 4 + 2] := R;
      PWordArray(PixelData)^[X * 4 + 3] := A;

      BmpData^[X].rgbBlue     := B shr 8;
      BmpData^[X].rgbGreen    := G shr 8;
      BmpData^[X].rgbRed      := R shr 8;
      BmpData^[X].rgbReserved := A shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// RGBA 32bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                 R                 |                 G                 |
procedure TDpxImage.RGBAFill32Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  R, G, B, A: Cardinal;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      A := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 3]);
      B := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 2]);
      G := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 1]);
      R := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4]);

      PIntegerArray(PixelData)^[X * 4] := B;
      PIntegerArray(PixelData)^[X * 4 + 1] := G;
      PIntegerArray(PixelData)^[X * 4 + 2] := R;
      PIntegerArray(PixelData)^[X * 4 + 3] := A;

      BmpData^[X].rgbBlue     := B shr 24;
      BmpData^[X].rgbGreen    := G shr 24;
      BmpData^[X].rgbRed      := R shr 24;
      BmpData^[X].rgbReserved := A shr 24;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// RGBA 64bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |                R-2                |                R-1                |                G-2                |                G-1                |
procedure TDpxImage.RGBAFill64Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  R, G, B, A: Int64;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      A := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 7]);
      A := (A shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 6]);
      B := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 5]);
      B := (B shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 4]);
      G := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 3]);
      G := (G shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 2]);
      R := ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4 + 1]);
      R := (R shl 32) or ReadLongValue(FEndianType, PIntegerArray(Data)^[X * 4]);

      PInt64Array(PixelData)^[X * 4] := B;
      PInt64Array(PixelData)^[X * 4 + 1] := G;
      PInt64Array(PixelData)^[X * 4 + 2] := R;
      PInt64Array(PixelData)^[X * 4 + 3] := A;

      BmpData^[X].rgbBlue     := B shr 56;
      BmpData^[X].rgbGreen    := G shr 56;
      BmpData^[X].rgbRed      := R shr 56;
      BmpData^[X].rgbReserved := A shr 56;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ptCbYCrY422 }

// CbYCrY422 8bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |   Cb1  |   Y1   |   Cr1  |   Y2   |   Cb2  |   Y3   |   Cr2  |   Y4   |
procedure TDpxImage.CbYCrY422Fill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Byte;
  Y1, Y2, Cb, Cr: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    while X <= Width - 1 do
    begin
      Cb := PByteArray(Data)^[X * 2];
      Y1 := PByteArray(Data)^[X * 2 + 1];
      Cr := PByteArray(Data)^[X * 2 + 2];
      Y2 := PByteArray(Data)^[X * 2 + 3];

      PByteArray(PixelData)^[X * 2] := Cb;
      PByteArray(PixelData)^[X * 2 + 1] := Y1;
      PByteArray(PixelData)^[X * 2 + 2] := Cr;
      PByteArray(PixelData)^[X * 2 + 3] := Y2;

      YCbCrToRGB8Bit(Y1, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B;
      BmpData^[X].rgbGreen    := G;
      BmpData^[X].rgbRed      := R;
      Inc(X);

      YCbCrToRGB8Bit(Y2, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B;
      BmpData^[X].rgbGreen    := G;
      BmpData^[X].rgbRed      := R;
      Inc(X);
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// CbYCrY422 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    Cb1   |    Y1    |    Cr1   |  |    Y2    |    Cb2   |    Y3    |  |
//           -------------------------------------------------------------------------
// Filled B     |    Cb1   |    Y1    |    Cr1   |  |    Y2    |    Cb2   |    Y3    |
//           -------------------------------------------------------------------------
// Packed    NY2|    Cr1   |    Y1    |    Cb1   | NY3|    Cr2   |    Cb2   |    Y2
//           -------------------------------------------------------------------------
procedure TDpxImage.CbYCrY422Fill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  R, G, B: Word;
  Y1, Y2, Cb, Cr: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;

  procedure FillRGB(Y, Cb, Cr: Word);
  begin
    YCbCrToRGB10Bit(Y, Cb, Cr, R, G, B);

    BmpData^[X].rgbBlue     := B shr 2;
    BmpData^[X].rgbGreen    := G shr 2;
    BmpData^[X].rgbRed      := R shr 2;
    Inc(X);
  end;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      I := 0;
      X := 0;
      for I := 0 to (DataLineSize div 4) - 1 do
      begin
        DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);

        case I mod 4 of
          0:
            begin
              Cb := DataValue shr (ShrValue + 20) and $3ff;
              Y1 := DataValue shr (ShrValue + 10) and $3ff;
              Cr := DataValue shr (ShrValue) and $3ff;
            end;
          1:
            begin
              Y2 := DataValue shr (ShrValue + 20) and $3ff;

              PWordArray(PixelData)^[X * 2] := Cb;
              PWordArray(PixelData)^[X * 2 + 1] := Y1;
              FillRGB(Y1, Cb, Cr);

              PWordArray(PixelData)^[X * 2] := Cr;
              PWordArray(PixelData)^[X * 2 + 1] := Y2;
              FillRGB(Y2, Cb, Cr);

              Cb := DataValue shr (ShrValue + 10) and $3ff;
              Y1 := DataValue shr (ShrValue) and $3ff;
            end;
          2:
            begin
              Cr := DataValue shr (ShrValue + 20) and $3ff;
              Y2 := DataValue shr (ShrValue + 10) and $3ff;

              PWordArray(PixelData)^[X * 2] := Cb;
              PWordArray(PixelData)^[X * 2 + 1] := Y1;
              FillRGB(Y1, Cb, Cr);

              PWordArray(PixelData)^[X * 2] := Cr;
              PWordArray(PixelData)^[X * 2 + 1] := Y2;
              FillRGB(Y2, Cb, Cr);

              Cb := DataValue shr (ShrValue) and $3ff;
            end;
          3:
            begin
              Y1 := DataValue shr (ShrValue + 20) and $3ff;
              Cr := DataValue shr (ShrValue + 10) and $3ff;
              Y2 := DataValue shr (ShrValue) and $3ff;

              PWordArray(PixelData)^[X * 2] := Cb;
              PWordArray(PixelData)^[X * 2 + 1] := Y1;
              FillRGB(Y1, Cb, Cr);

              PWordArray(PixelData)^[X * 2] := Cr;
              PWordArray(PixelData)^[X * 2 + 1] := Y2;
              FillRGB(Y2, Cb, Cr);
            end;
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      J := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          30:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 2);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        case J mod 4 of
          0:
            begin
              Cb := DataValue and $3ff;
              Y1 := DataValue shr 10 and $3ff;
              Cr := DataValue shr 20 and $3ff;
            end;
          1:
            begin
              Y2 := DataValue  and $3ff;

              PWordArray(PixelData)^[X * 2] := Cb;
              PWordArray(PixelData)^[X * 2 + 1] := Y1;
              FillRGB(Y1, Cb, Cr);

              PWordArray(PixelData)^[X * 2] := Cr;
              PWordArray(PixelData)^[X * 2 + 1] := Y2;
              FillRGB(Y2, Cb, Cr);

              Cb := DataValue shr 10 and $3ff;
              Y1 := DataValue shr 20 and $3ff;
            end;
          2:
            begin
              Cr := DataValue and $3ff;
              Y2 := DataValue shr 10 and $3ff;

              PWordArray(PixelData)^[X * 2] := Cb;
              PWordArray(PixelData)^[X * 2 + 1] := Y1;
              FillRGB(Y1, Cb, Cr);

              PWordArray(PixelData)^[X * 2] := Cr;
              PWordArray(PixelData)^[X * 2 + 1] := Y2;
              FillRGB(Y2, Cb, Cr);

              Cb := DataValue shr 20 and $3ff;
            end;
          3:
            begin
              Y1 := DataValue and $3ff;
              Cr := DataValue shr 10 and $3ff;
              Y2 := DataValue shr 20 and $3ff;

              PWordArray(PixelData)^[X * 2] := Cb;
              PWordArray(PixelData)^[X * 2 + 1] := Y1;
              FillRGB(Y1, Cb, Cr);

              PWordArray(PixelData)^[X * 2] := Cr;
              PWordArray(PixelData)^[X * 2 + 1] := Y2;
              FillRGB(Y2, Cb, Cr);
            end;
        end;
        Inc(J);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// CbYCrY422 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     Cb1    | BL |     Y1     | BL |     Cr1    | BL |     Y2     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     Cb1    | BL |     Y1     | BL |     Cr1    | BL |     Y2     |
//           -------------------------------------------------------------------------
// Packed    |  NCr1  |      Y1     |     Cb1    | NY3|     Cb2    |    Y2      |NCr1
//           -------------------------------------------------------------------------
procedure TDpxImage.CbYCrY422Fill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  R, G, B: Word;
  Y1, Y2, Cb, Cr: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;

  procedure FillRGB(Y, Cb, Cr: Word);
  begin
    YCbCrToRGB12Bit(Y, Cb, Cr, R, G, B);

    BmpData^[X].rgbBlue     := B shr 4;
    BmpData^[X].rgbGreen    := G shr 4;
    BmpData^[X].rgbRed      := R shr 4;
    Inc(X);
  end;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      for I := 0 to (DataLineSize div 8) - 1 do
      begin
        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4]);
        Cb := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4 + 1]);
        Y1 := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4 + 2]);
        Cr := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4 + 3]);
        Y2 := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X * 2] := Cb;
        PWordArray(PixelData)^[X * 2 + 1] := Y1;
        FillRGB(Y1, Cb, Cr);

        PWordArray(PixelData)^[X * 2] := Cr;
        PWordArray(PixelData)^[X * 2 + 1] := Y2;
        FillRGB(Y2, Cb, Cr);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          24:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 8);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        for J := 0 to 1 do
        begin
          case J of
            0: ShrValue := 0;
            1: ShrValue := 12;
            else ShrValue := 0;
          end;
          case C mod 4 of
            0: Cb := DataValue shr ShrValue and $fff;
            1: Y1 := DataValue shr ShrValue and $fff;
            2: Cr := DataValue shr ShrValue and $fff;
            3:
              begin
                Y2 := DataValue shr ShrValue and $fff;

                PWordArray(PixelData)^[X * 2] := Cb;
                PWordArray(PixelData)^[X * 2 + 1] := Y1;
                FillRGB(Y1, Cb, Cr);

                PWordArray(PixelData)^[X * 2] := Cr;
                PWordArray(PixelData)^[X * 2 + 1] := Y2;
                FillRGB(Y2, Cb, Cr);
              end;
          end;
          Inc(C);
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// CbYCr422 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |       Cb1       |        Y1       |       Cr1       |
procedure TDpxImage.CbYCrY422Fill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Word;
  Y1, Y2, Cb, Cr: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    for I := 0 to (DataLineSize div 8) - 1 do
    begin
      Cb := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4]);
      Y1 := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4 + 1]);
      Cr := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4 + 2]);
      Y2 := ReadShortValue(FEndianType, PWordArray(Data)^[I * 4 + 3]);

      PWordArray(PixelData)^[X * 2] := Cb;
      PWordArray(PixelData)^[X * 2 + 1] := Y1;

      YCbCrToRGB16Bit(Y1, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B shr 8;
      BmpData^[X].rgbGreen    := G shr 8;
      BmpData^[X].rgbRed      := R shr 8;
      Inc(X);

      PWordArray(PixelData)^[X * 2] := Cb;
      PWordArray(PixelData)^[X * 2 + 1] := Y2;

      YCbCrToRGB16Bit(Y2, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B shr 8;
      BmpData^[X].rgbGreen    := G shr 8;
      BmpData^[X].rgbRed      := R shr 8;
      Inc(X);
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ptCbYCr444 }

// CbYCr444 8bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |   Cb1  |   Y1   |   Cr1  |   Cb2  |   Y2   |  Cr2   |   Cb2  |   Y3   |
procedure TDpxImage.CbYCr444Fill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  R, G, B: Byte;
  A, Cb, Cr: Byte;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    for X := 0 to Width - 1 do
    begin
      Cb := PByteArray(Data)^[X * 3];
      A  := PByteArray(Data)^[X * 3 + 1];
      Cr := PByteArray(Data)^[X * 3 + 2];

      PByteArray(PixelData)^[X * 2] := Cb;
      PByteArray(PixelData)^[X * 3 + 1] := A;
      PByteArray(PixelData)^[X * 3 + 1] := Cr;

      YCbCrToRGB8Bit(A, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B;
      BmpData^[X].rgbGreen    := G;
      BmpData^[X].rgbRed      := R;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

// CbYCr444 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |   Cb1    |    Y1    |   Cr1    |  |   Cb2    |    Y2    |   Cr2    |
//           -------------------------------------------------------------------------
// Filled B     |   Cb1    |    Y1    |   Cr1    |  |   Cb1    |    Y1    |   Cr1    |
//           -------------------------------------------------------------------------
// Packed    NC2|   Cr1    |    Y1    |   Cb1    | NC3|   Cr2    |    Y2    |  NCb2
//           -------------------------------------------------------------------------
procedure TDpxImage.CbYCr444Fill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Word;
  A, Cb, Cr: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      for X := 0 to Width - 1 do
      begin
        DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[X]);
        Cb := DataValue shr (ShrValue + 20) and $3ff;
        A  := DataValue shr (ShrValue + 10) and $3ff;
        Cr := DataValue shr (ShrValue) and $3ff;

        PWordArray(PixelData)^[X * 3] := Cb;
        PWordArray(PixelData)^[X * 3 + 1] := A;
        PWordArray(PixelData)^[X * 3 + 2] := Cr;

        YCbCrToRGB10Bit(A, Cb, Cr, R, G, B);

        BmpData^[X].rgbBlue   := B shr 2;
        BmpData^[X].rgbGreen  := G shr 2;
        BmpData^[X].rgbRed    := R shr 2;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      for X := 0 to Width - 1 do
      begin
        case Padding of
          30:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 2);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        Cb := DataValue shr (ShrValue) and $3ff;
        A  := DataValue shr (ShrValue + 10) and $3ff;
        Cr := DataValue shr (ShrValue + 20) and $3ff;

        PWordArray(PixelData)^[X * 3] := Cb;
        PWordArray(PixelData)^[X * 3 + 1] := A;
        PWordArray(PixelData)^[X * 3 + 2] := Cr;

        YCbCrToRGB10Bit(A, Cb, Cr, R, G, B);

        BmpData^[X].rgbBlue   := B shr 2;
        BmpData^[X].rgbGreen  := G shr 2;
        BmpData^[X].rgbRed    := R shr 2;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// CbYCr444 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    Cb1     | BL |     Y1     | BL |    Cr1     | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |    Cb1     | BL |     Y1     | BL |    Cr1     |
//           -------------------------------------------------------------------------
// Packed    |  NCr1  |      Y1     |    Cb1     |NCb2|     Y2     |    Cb2     |NCr1
//           -------------------------------------------------------------------------
procedure TDpxImage.CbYCr444Fill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  R, G, B: Word;
  A, Cb, Cr: Word;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;
begin
  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;

    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      for X := 0 to Width - 1 do
      begin
        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3]);
        Cb := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 1]);
        A  := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 2]);
        Cr := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X * 3] := Cb;
        PWordArray(PixelData)^[X * 3 + 1] := A;
        PWordArray(PixelData)^[X * 3 + 2] := Cr;

        YCbCrToRGB12Bit(A, Cb, Cr, R, G, B);

        BmpData^[X].rgbBlue   := B shr 4;
        BmpData^[X].rgbGreen  := G shr 4;
        BmpData^[X].rgbRed    := R shr 4;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          24:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 8);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        for J := 0 to 1 do
        begin
          case J of
            0: ShrValue := 0;
            1: ShrValue := 12;
            else ShrValue := 0;
          end;
          case (C mod 3) of
            0: Cb := DataValue shr ShrValue and $fff;
            1: A  := DataValue shr ShrValue and $fff;
            2:
              begin
                Cr := DataValue shr ShrValue and $fff;

                PWordArray(PixelData)^[X * 3] := Cb;
                PWordArray(PixelData)^[X * 3 + 1] := A;
                PWordArray(PixelData)^[X * 3 + 2] := Cr;

                YCbCrToRGB12Bit(A, Cb, Cr, R, G, B);

                BmpData^[X].rgbBlue  := B shr 4;
                BmpData^[X].rgbGreen := G shr 4;
                BmpData^[X].rgbRed   := R shr 4;
                Inc(X);
              end;
          end;
          Inc(C);
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
    end;
end;

// CbYCr444 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |       Cb        |        Y        |       Cr        |
procedure TDpxImage.CbYCr444Fill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Word;
  A, Cb, Cr: Word;
begin
  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    for X := 0 to Width - 1 do
    begin
      Cb := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3]);
      A  := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 1]);
      Cr := ReadShortValue(FEndianType, PWordArray(Data)^[X * 3 + 2]);

      PWordArray(PixelData)^[X * 3] := Cb;
      PWordArray(PixelData)^[X * 3 + 1] := A;
      PWordArray(PixelData)^[X * 3 + 2] := Cr;

      YCbCrToRGB16Bit(A, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue   := B shr 8;
      BmpData^[X].rgbGreen  := G shr 8;
      BmpData^[X].rgbRed    := R shr 8;
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
  end;
end;

{ ptChrominance }

// Chrominance 8bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
//           |   Cb1  |   Cr1  |   Cb2  |   Cr2  |
procedure TDpxImage.ChrominanceFill8Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y: Integer;
  R, G, B: Byte;
  Y1, Y2, Cb, Cr: Byte;
  LuminanceData: Pointer;
  LuminanceLineSize: Integer;
begin
  LuminanceData := nil;
  if (FElementNumber > 0) and (FElementNumber = FNumberElements - 1) then
  begin
    LuminanceData := FPixelData[FElementNumber - 1];
    LuminanceLineSize := FPixelLineSize[FElementNumber - 1];
  end;

  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    while X <= Width - 1 do
    begin
      Cb := PByteArray(Data)^[X];
      Cr := PByteArray(Data)^[X + 1];

      PByteArray(PixelData)^[X] := Cb;
      PByteArray(PixelData)^[X + 1] := Cr;

      if (FElementNumber > 0) and (FElementNumber = FNumberElements - 1) then
      begin
        Y1 := PByteArray(LuminanceData)^[X];
        Y2 := PByteArray(LuminanceData)^[X + 1];
      end
      else
      begin
        Y1 := 0;
        Y2 := 0;
      end;
      YCbCrToRGB8Bit(Y1, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B;
      BmpData^[X].rgbGreen    := G;
      BmpData^[X].rgbRed      := R;
      Inc(X);

      YCbCrToRGB8Bit(Y2, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B;
      BmpData^[X].rgbGreen    := G;
      BmpData^[X].rgbRed      := R;
      Inc(X);
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
    if LuminanceData <> nil then
      Inc(NativeInt(LuminanceData), LuminanceLineSize);
  end;
end;

// Chrominance 10bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |    Cr1   |   Cb1    |    Cr2   |  |    Cb2   |    Cr3   |    Cb3   |  |
//           -------------------------------------------------------------------------
// Filled B     |    Cr1   |   Cb1    |    Cr2   |  |    Cb2   |    Cr3   |    Cb3   |
//           -------------------------------------------------------------------------
// Packed    NC2|    Cr2   |   Cb1    |    Cr1   |NCr4|    Cb3   |    Cr3   |   Cb2
//           -------------------------------------------------------------------------
procedure TDpxImage.ChrominanceFill10Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J: Integer;
  R, G, B: Word;
  Y1, Y2, Cb, Cr: Word;
  LuminanceData: Pointer;
  LuminanceLineSize: Integer;

  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;

  procedure FillRGB(Y, Cb, Cr: Word);
  begin
    YCbCrToRGB10Bit(Y, Cb, Cr, R, G, B);

    BmpData^[X].rgbBlue     := R shr 2;
    BmpData^[X].rgbGreen    := G shr 2;
    BmpData^[X].rgbRed      := B shr 2;
    Inc(X);
  end;
begin
  LuminanceData := nil;
  if (FElementNumber > 0) and (FElementNumber = FNumberElements - 1) then
  begin
    LuminanceData := FPixelData[FElementNumber - 1];
    LuminanceLineSize := FPixelLineSize[FElementNumber - 1];
  end;

  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 2;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      I := 0;
      X := 0;
      for I := 0 to (DataLineSize div 4) - 1 do
      begin
        DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);

        case I mod 2 of
          0:
            begin
              Cr := DataValue shr (ShrValue + 20) and $3ff;
              Cb := DataValue shr (ShrValue + 10) and $3ff;

              PWordArray(PixelData)^[X] := Cb;
              PWordArray(PixelData)^[X + 1] := Cr;

              if (LuminanceData <> nil) then
              begin
                Y1 := PWordArray(LuminanceData)^[X];
                Y2 := PWordArray(LuminanceData)^[X + 1];
              end
              else
              begin
                Y1 := 0;
                Y2 := 0;
              end;
              FillRGB(Y1, Cb, Cr);
              FillRGB(Y2, Cb, Cr);

              Cr := DataValue shr (ShrValue) and $3ff;
            end;
          1:
            begin
              Cb := DataValue shr (ShrValue + 20) and $3ff;

              PWordArray(PixelData)^[X] := Cb;
              PWordArray(PixelData)^[X + 1] := Cr;
              if (LuminanceData <> nil) then
              begin
                Y1 := PWordArray(LuminanceData)^[X];
                Y2 := PWordArray(LuminanceData)^[X + 1];
              end
              else
              begin
                Y1 := 0;
                Y2 := 0;
              end;
              FillRGB(Y1, Cb, Cr);
              FillRGB(Y2, Cb, Cr);

              Cr := DataValue shr (ShrValue + 10) and $3ff;
              Cb := DataValue shr (ShrValue) and $3ff;

              PWordArray(PixelData)^[X] := Cb;
              PWordArray(PixelData)^[X + 1] := Cr;
              if (LuminanceData <> nil) then
              begin
                Y1 := PWordArray(LuminanceData)^[X];
                Y2 := PWordArray(LuminanceData)^[X + 1];
              end
              else
              begin
                Y1 := 0;
                Y2 := 0;
              end;
              FillRGB(Y1, Cb, Cr);
              FillRGB(Y2, Cb, Cr);
            end;
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
      if LuminanceData <> nil then
        Inc(NativeInt(LuminanceData), LuminanceLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      J := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          30:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 2);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        case J mod 2 of
          0:
            begin
              Cr := DataValue and $3ff;
              Cb := DataValue shr 10 and $3ff;

              PWordArray(PixelData)^[X] := Cb;
              PWordArray(PixelData)^[X + 1] := Cr;

              if (LuminanceData <> nil) then
              begin
                Y1 := PWordArray(LuminanceData)^[X];
                Y2 := PWordArray(LuminanceData)^[X + 1];
              end
              else
              begin
                Y1 := 0;
                Y2 := 0;
              end;
              FillRGB(Y1, Cb, Cr);
              FillRGB(Y2, Cb, Cr);

              Cr := DataValue shr 20 and $3ff;
            end;
          1:
            begin
              Cb := DataValue  and $3ff;

              PWordArray(PixelData)^[X] := Cb;
              PWordArray(PixelData)^[X + 1] := Cr;

              if (LuminanceData <> nil) then
              begin
                Y1 := PWordArray(LuminanceData)^[X];
                Y2 := PWordArray(LuminanceData)^[X + 1];
              end
              else
              begin
                Y1 := 0;
                Y2 := 0;
              end;
              FillRGB(Y1, Cb, Cr);
              FillRGB(Y2, Cb, Cr);

              Cr := DataValue shr 10 and $3ff;
              Cb := DataValue shr 20 and $3ff;

              PWordArray(PixelData)^[X] := Cb;
              PWordArray(PixelData)^[X + 1] := Cr;

              if (LuminanceData <> nil) then
              begin
                Y1 := PWordArray(LuminanceData)^[X];
                Y2 := PWordArray(LuminanceData)^[X + 1];
              end
              else
              begin
                Y1 := 0;
                Y2 := 0;
              end;
              FillRGB(Y1, Cb, Cr);
              FillRGB(Y2, Cb, Cr);
            end;
        end;
        Inc(J);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
      if LuminanceData <> nil then
        Inc(NativeInt(LuminanceData), LuminanceLineSize);
    end;
end;


// Chrominance 12bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------------------------
// Filled A  |     Cb1    | BL |     Cr1    | BL |     Cb1    | BL |     Cr1    | BL |
//           -------------------------------------------------------------------------
// Filled B  | BL |     Cb1    | BL |     Cr1    | BL |     Cb1    | BL |     Cr1    |
//           -------------------------------------------------------------------------
// Packed    |  NCb2  |     Cr1     |     Cb1    |NCr3|     Cb3    |     Cr2     |NCb2
//           -------------------------------------------------------------------------
procedure TDpxImage.ChrominanceFill12Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal; PackingType: TPackingType);
var
  BmpData: PRGBQuadArray;
  X, Y, I, J, C: Integer;
  R, G, B: Word;
  Y1, Y2, Cb, Cr: Word;
  LuminanceData: Pointer;
  LuminanceLineSize: Integer;
  DataValue: Cardinal;
  ShrValue: Word;

  RemainValue: Cardinal;
  Padding: Integer;

  procedure FillRGB(Y, Cb, Cr: Word);
  begin
    YCbCrToRGB12Bit(Y, Cb, Cr, R, G, B);

    BmpData^[X].rgbBlue     := B shr 4;
    BmpData^[X].rgbGreen    := G shr 4;
    BmpData^[X].rgbRed      := R shr 4;
    Inc(X);
  end;
begin
  LuminanceData := nil;
  if (FElementNumber > 0) and (FElementNumber = FNumberElements - 1) then
  begin
    LuminanceData := FPixelData[FElementNumber - 1];
    LuminanceLineSize := FPixelLineSize[FElementNumber - 1];
  end;

  if PackingType <> ptPacked then
  begin
    case PackingType of
      ptFilledA: ShrValue := 4;
      ptFilledB: ShrValue := 0;
      else ShrValue := 0;
    end;
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      X := 0;
      for I := 0 to (DataLineSize div 4) - 1 do
      begin
        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[I * 2]);
        Cb := DataValue shr ShrValue and $fff;

        DataValue := ReadShortValue(FEndianType, PWordArray(Data)^[I * 2 + 1]);
        Cr := DataValue shr ShrValue and $fff;

        PWordArray(PixelData)^[X] := Cb;
        PWordArray(PixelData)^[X + 1] := Cr;

        if (LuminanceData <> nil) then
        begin
          Y1 := PWordArray(LuminanceData)^[X];
          Y2 := PWordArray(LuminanceData)^[X + 1];
        end
        else
        begin
          Y1 := 0;
          Y2 := 0;
        end;
        FillRGB(Y1, Cb, Cr);
        FillRGB(Y2, Cb, Cr);
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
      if LuminanceData <> nil then
        Inc(NativeInt(LuminanceData), LuminanceLineSize);
    end;
  end
  else
    for Y := 0 to Height - 1 do
    begin
      BmpData := FBitmap.ScanLine[Y];
      RemainValue := 0;
      Padding := 0;
      I := 0;
      C := 0;
      X := 0;
      while X <= Width - 1 do
      begin
        case Padding of
          24:
            begin
              DataValue := RemainValue;
              RemainValue := 0;
              Padding := 0;
            end;
          else
            begin
              DataValue := ReadLongValue(FEndianType, PIntegerArray(Data)^[I]);
              DataValue := (DataValue shl (Padding)) or RemainValue;

              Inc(Padding, 8);
              RemainValue := (ReadLongValue(FEndianType, PIntegerArray(Data)^[I]) shr (32 - Padding)) and MASK[Padding];
              Inc(I);
            end;
        end;

        for J := 0 to 1 do
        begin
          case J of
            0: ShrValue := 0;
            1: ShrValue := 12;
            else ShrValue := 0;
          end;
          case C mod 2 of
            0: Cb := DataValue shr ShrValue and $fff;
            1:
              begin
                Cr := DataValue shr ShrValue and $fff;

                PWordArray(PixelData)^[X] := Cb;
                PWordArray(PixelData)^[X + 1] := Cr;
                if (LuminanceData <> nil) then
                begin
                  Y1 := PWordArray(LuminanceData)^[X];
                  Y2 := PWordArray(LuminanceData)^[X + 1];
                end
                else
                begin
                  Y1 := 0;
                  Y2 := 0;
                end;
                FillRGB(Y1, Cb, Cr);
                FillRGB(Y2, Cb, Cr);
              end;
          end;
          Inc(C);
        end;
      end;
      Inc(NativeInt(Data), DataLineSize);
      Inc(NativeInt(PixelData), PixelLineSize);
      if LuminanceData <> nil then
        Inc(NativeInt(LuminanceData), LuminanceLineSize);
    end;
end;

// Chrominance 16bit structure
//           |12345678|12345678|12345678|12345678|12345678|12345678|
//           -------------------------------------------------------
//           |       Cb1       |        Y1       |       Cr1       |
procedure TDpxImage.ChrominanceFill16Bit(Data, PixelData: Pointer; DataLineSize, PixelLineSize: Cardinal);
var
  BmpData: PRGBQuadArray;
  X, Y, I: Integer;
  R, G, B: Word;
  Y1, Y2, Cb, Cr: Word;
  LuminanceData: Pointer;
  LuminanceLineSize: Integer;
begin
  LuminanceData := nil;
  if (FElementNumber > 0) and (FElementNumber = FNumberElements - 1) then
  begin
    LuminanceData := FPixelData[FElementNumber - 1];
    LuminanceLineSize := FPixelLineSize[FElementNumber - 1];
  end;

  for Y := 0 to Height - 1 do
  begin
    BmpData := FBitmap.ScanLine[Y];
    X := 0;
    for I := 0 to (DataLineSize div 4) - 1 do
    begin
      Cb := ReadShortValue(FEndianType, PWordArray(Data)^[I * 2]);
      Cr := ReadShortValue(FEndianType, PWordArray(Data)^[I * 2 + 1]);

      PWordArray(PixelData)^[X] := Cb;
      PWordArray(PixelData)^[X + 1] := Cr;
      if (LuminanceData <> nil) then
      begin
        Y1 := PWordArray(LuminanceData)^[X];
        Y2 := PWordArray(LuminanceData)^[X + 1];
      end
      else
      begin
        Y1 := 0;
        Y2 := 0;
      end;

      YCbCrToRGB16Bit(Y1, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B shr 8;
      BmpData^[X].rgbGreen    := G shr 8;
      BmpData^[X].rgbRed      := R shr 8;
      Inc(X);

      YCbCrToRGB16Bit(Y2, Cb, Cr, R, G, B);

      BmpData^[X].rgbBlue     := B shr 8;
      BmpData^[X].rgbGreen    := G shr 8;
      BmpData^[X].rgbRed      := R shr 8;
      Inc(X);
    end;
    Inc(NativeInt(Data), DataLineSize);
    Inc(NativeInt(PixelData), PixelLineSize);
    if LuminanceData <> nil then
      Inc(NativeInt(LuminanceData), LuminanceLineSize);
  end;
end;

procedure TDpxImage.ReadData(AStream: TStream);
var
  Size: Longint;
begin
//  ShowMessage(IntToStr(Size));
  AStream.Read(Size, SizeOf(Size));
//  ShowMessage(IntToStr(Size));
  ReadStream(AStream, Size);
end;

procedure TDpxImage.LoadFromClipboardFormat(AFormat: Word; AData: THandle;
  APalette: HPALETTE);
{$IFDEF REGISTER_TDPXIMAGE}
var
  Size: Longint;
  Buffer: Pointer;
  Stream: TMemoryStream;
  Bmp: TBitmap;
begin
  if (AData = 0) then AData := GetClipboardData(AFormat);
  if (AData <> 0) and (AFormat = CF_DPX) then
  begin
    // Get size and pointer to data
    Size := GlobalSize(AData);
    Buffer := GlobalLock(AData);
    try
      Stream := TMemoryStream.Create;
      try
        // Copy data to a stream
        Stream.SetSize(Size);
        Move(Buffer^, Stream.Memory^, Size);
        // Load DPX from stream
        LoadFromStream(Stream);
      finally
        Stream.Free;
      end;
    finally
      GlobalUnlock(AData);
    end;
  end
  else if (AData <> 0) and (AFormat = CF_BITMAP) then
  begin
    // No GIF on clipboard - try loading a bitmap instead
    Bmp := TBitmap.Create;
    try
      Bmp.LoadFromClipboardFormat(AFormat, AData, APalette);
      Assign(Bmp);
    finally
      Bmp.Free;
    end;
  end
  else
    InvalidOperation(@SUnknownClipboardFormat);
end;
{$ELSE}
begin
  InvalidOperation(@SDPXToClipboard);
end;
{$ENDIF}

procedure TDpxImage.SaveToClipboardFormat(var AFormat: Word; var AData: THandle;
  var APalette: HPALETTE);
{$IFDEF REGISTER_TDPXIMAGE}
var
  Stream		: TMemoryStream;
  Data			: THandle;
  Buffer		: Pointer;
begin
  if (Empty) then
    exit;
  // First store a bitmap version on the clipboard...
  FBitmap.SaveToClipboardFormat(AFormat, AData, APalette);
  // ...then store a DPX
  Stream := TMemoryStream.Create;
  try
    // Save the DPX to a memory stream
    SaveToStream(Stream);
    Stream.Position := 0;
    // Allocate some memory for the GIF data
    Data := GlobalAlloc(HeapAllocFlags, Stream.Size);
    try
      if (Data <> 0) then
      begin
        Buffer := GlobalLock(Data);
        try
          // Copy DPX data from stream memory to clipboard memory
          Move(Stream.Memory^, Buffer^, Stream.Size);
        finally
          GlobalUnlock(Data);
        end;
        // Transfer data to clipboard
        if (SetClipboardData(CF_DPX, Data) = 0) then
          InvalidOperation(@SFailedPaste);
      end;
    except
      GlobalFree(Data);
      raise;
    end;
  finally
    Stream.Free;
  end;
end;
{$ELSE}
begin
  InvalidOperation(@SFailedPaste);
end;
{$ENDIF}

procedure TDpxImage.LoadFromStream(AStream: TStream);
begin
  ReadStream(AStream, AStream.Size - AStream.Position);
end;

procedure TDpxImage.SaveToStream(AStream: TStream);
begin
  WriteStream(AStream, False);
end;

procedure TDpxImage.AssignTo(Dest: TPersistent);
begin
  if (Dest is TBitmap) or (Dest is TJpegImage) then
    Dest.Assign(Bitmap)
  else
    inherited AssignTo(Dest);
end;

procedure TDpxImage.Assign(Source: TPersistent);
var
  I: Integer;
begin
  if (Source = Self) then exit;

  if (Source = nil) then FreeImage
  // TDPXImage import
  else if (Source is TDPXImage) then
  begin
    FreeImage;
    if (TDPXImage(Source).Empty) then exit;

    FEndianType := TDPXImage(Source).FEndianType;
    FHeader := TDPXImage(Source).FHeader;
    FNumberElements := TDPXImage(Source).FNumberElements;
    FSamplesPerPixel := TDPXImage(Source).FSamplesPerPixel;
    FBitsPerPixel := TDPXImage(Source).FBitsPerPixel;
    FPackingType := TDPXImage(Source).FPackingType;
    FPixelType := TDPXImage(Source).FPixelType;

    FIsImageInfo := TDPXImage(Source).FIsImageInfo;
    FIsOriginationInfo := TDPXImage(Source).FIsOriginationInfo;
    FIsFilmInfo := TDPXImage(Source).FIsFilmInfo;
    FIsTelevisionInfo := TDPXImage(Source).FIsTelevisionInfo;
    FIsUserDefinedInfo := TDPXImage(Source).FIsUserDefinedInfo;

    NewImage;

    for I := 0 to FNumberElements do
      if (FData[I] <> nil) and (TDPXImage(Source).FData[I] <> nil) then
        Move(TDPXImage(Source).FData[I]^, FData[I]^, FDataSize[I]);

    FBitmap.Assign(TDPXImage(Source).FBitmap);
  end
  // Bitmap import
  else if (Source is TBitmap) then
  begin
    FreeImage;
    if (TBitmap(Source).Empty) then exit;

    FillChar(FHeader, SizeOf(TDpxHeader), #0);
    FHeader.FileInfo.MagicNum := SDPX_MAGIC_NUM;
    FHeader.FileInfo.Offset := 8092;
    FHeader.ImageInfo.NumberElements := 1;
    FHeader.ImageInfo.PixelsPerLine := TBitmap(Source).Width;
    FHeader.ImageInfo.LinesPerElement := TBitmap(Source).Height;

    FillChar(FBitsPerPixel, 7, #0);
    FillChar(FPackingType, 7, #0);
    FBitsPerPixel[0] := bp8Bit;
    FPackingType[0] := ptFilledA;
    case TBitmap(Source).PixelFormat of
      pf32bit:
        begin
          FSamplesPerPixel[0] := 4;
          FPixelType[0] := ptRGBA;
        end;
      else
        begin
          FSamplesPerPixel[0] := 3;
          FPixelType[0] := ptRGB;
        end;
    end;

    FIsImageInfo := True;
    FIsOriginationInfo := False;
    FIsFilmInfo := False;
    FIsTelevisionInfo := False;
    FIsUserDefinedInfo := False;

    NewImage;

    FBitmap.Assign(TBitmap(Source));

{        // Copy pixels
        case (PixelFormat) of
          pf8bit: Import8Bit(Fdata);
          pf4bit: Import4Bit(Fdata);
          pf1bit: Import1Bit(Fdata);
        else
//        Error(sUnsupportedBitmap);
          Import24Bit(Fdata);
        end; }
  end;
end;

procedure TDpxImage.Draw(ACanvas: TCanvas; const Rect: TRect);
var
  OldPalette: HPalette;
  RestorePalette: Boolean;
  DoHalftone: Boolean;
  Pt: TPoint;
  BPP: Integer;
  MaskDC: HDC;
  Save: THandle;

  Info: TBitmapInfoHeader;
begin
  with Rect, FBitmap do
  begin
    GetBitmapInfoHeader(Handle, Info, PixelFormat);

    if Palette <> 0 then
    begin
      OldPalette := SelectPalette(ACanvas.Handle, Palette, True);
      RealizePalette(ACanvas.Handle);
      RestorePalette := True;
    end;
    BPP := GetDeviceCaps(ACanvas.Handle, BITSPIXEL) * GetDeviceCaps(ACanvas.Handle, PLANES);
    DoHalftone := (BPP <= 8) and (BPP < (Info.biBitCount * Info.biPlanes));
    if DoHalftone then
    begin
      GetBrushOrgEx(ACanvas.Handle, pt);
      SetStretchBltMode(ACanvas.Handle, HALFTONE);
      SetBrushOrgEx(ACanvas.Handle, pt.x, pt.y, @pt);
    end
    else if not Monochrome then
      SetStretchBltMode(ACanvas.Handle, STRETCH_DELETESCANS);
    try
      if Transparent then
      begin
        Save := 0;
        MaskDC := 0;
        try
          MaskDC := CreateCompatibleDC(0);
          Save := SelectObject(MaskDC, MaskHandle);
          TransparentStretchBlt(ACanvas.Handle, Left, Top, Right - Left,
            Bottom - Top, Canvas.Handle, 0, 0, Info.biWidth,
            Info.biHeight, MaskDC, 0, 0);
        finally
          if Save <> 0 then SelectObject(MaskDC, Save);
          if MaskDC <> 0 then DeleteDC(MaskDC);
        end;
      end
      else
        StretchBlt(ACanvas.Handle, Left, Top, Right - Left, Bottom - Top,
          Canvas.Handle, 0, 0, Info.biWidth,
          Info.biHeight, ACanvas.CopyMode);
    finally
      if RestorePalette then
        SelectPalette(ACanvas.Handle, OldPalette, True);
    end;
  end;
end;

function TDpxImage.Equals(Graphic: TGraphic): Boolean;
begin
  Result := (Graphic = self);
end;

initialization
{$IFDEF REGISTER_TDPXIMAGE}
  TPicture.RegisterFileFormat('DPX', SDPXImageFile, TDPXImage);
  CF_DPX := RegisterClipboardFormat(PChar(SDPXImageFile));
  TPicture.RegisterClipboardFormat(CF_DPX, TDPXImage);
{$ENDIF}

finalization
{$IFDEF REGISTER_TDPXIMAGE}
  TPicture.UnregisterGraphicClass(TDPXImage);
{$ENDIF}
end.
