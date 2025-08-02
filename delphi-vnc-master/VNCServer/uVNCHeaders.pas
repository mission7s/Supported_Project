unit uVNCHeaders;

interface

uses Classes;

const
  siOffline      = 1;  // socket is offline
  siConnected    = 2;  // socket has connected
  siProtocol     = 3;  // socket deciding protocol
  siAuthenticate = 4;  // socket deciding authentication
  siOnline       = 5;  // socket communicating
  siClientInit   = 6;
  siServerInit   = 7;

  rfbConnFailed = 0;
  rfbNoAuth = 1;
  rfbVncAuth = 2;

  rfbVncAuthOK = 0;
  rfbVncAuthFailed = 1;
  rfbVncAuthTooMany = 2;

  rfbFramebufferUpdate = 0;
  rfbSetColourMapEntries = 1;
  (* server -> client *)
  rfbBell = 2;
  rfbServerCutText = 3;
  (* client -> server *)
  rfbSetPixelFormat = 0;
  rfbFixColourMapEntries = 1; (* not currently supported *)
  rfbSetEncodings = 2;
  rfbFramebufferUpdateRequest = 3;
  rfbKeyEvent = 4;
  rfbPointerEvent = 5;
  rfbClientCutText = 6;

  // encoding types
  rfbEncodingRaw          = 0;
  rfbEncodingCopyRect     = 1;
  rfbEncodingRRE          = 2;
  rfbEncodingCoRRE        = 4;
  rfbEncodingHextile      = 5;
  rfbEncodingZRLE         = 16;
  rfbEncodingCursor       = -239;   // pseudo
  rfbEncodingDesktopSize  = -223;  // pseudo

  rfbHextileRaw	                = 1 shl 0;
  rfbHextileBackgroundSpecified	= 1 shl 1;
  rfbHextileForegroundSpecified	= 1 shl 2;
  rfbHextileAnySubrects	        = 1 shl 3;
  rfbHextileSubrectsColoured    = 1 shl 4;

type

  TCard8 = byte;          // 8 bit cardinal
  PCard8 = ^TCard8;
  TCard16 = word;         // 16 bit cardinal
  PCard16 = ^TCard16;
  TCard32 = Cardinal;     // 32 bit cardinal
  PCard32 = ^TCard32;

  TTable8 = array [word] of TCard8;
  TTable16 = array [word] of TCard16;
  TTable32 = array [word] of TCard32;

  PTable8 = ^TTable8;
  PTable16 = ^TTable16;
  PTable32 = ^TTable32;

  TRectangle = record
    x, y : TCard16;
    w, h : TCard16;
  end;

  TFramebufferUpdateRectHeader = record
    r : TRectangle;
    encoding : TCard32;
  end;

  PFramebufferUpdateRectHeader = ^TFramebufferUpdateRectHeader;

  TPixelFormat = record
    BitsPerPixel : TCard8;
    Depth : TCard8;
    BigEndian : Boolean;
    TrueColour : Boolean;
    RedMax : TCard16;
    GreenMax : TCard16;
    BlueMax : TCard16;
    RedShift : TCard8;
    GreenShift : TCard8;
    BlueShift : TCard8;
  end;
  PPixelFormat = ^TPixelFormat;

  TTransFunc = procedure (Table : Pointer; InFormat, OutFormat : TPixelFormat;
                                iptr, optr : PByte;  BytesBetweenInputLines,  Width, Height : integer);


  TClientInitMsg = record
    shared : TCard8;
  end;

  TServerInitMsg = record
    FrameBufferWidth : TCard16;
    FrameBufferHeight : TCard16;
    PixFormat : TPixelFormat;
    NameLength : TCard32;
    (* followed by char name[nameLength] *)
  end;

  rfbCopyRect = record
    srcX,srcY : TCard16;
  end;

  rfbRREHeader = record
    nSubrects : TCard32;
  end;

  TFramebufferUpdateMsg = record
   msgType : TCard8; (* always rfbFramebufferUpdate *)
   pad : TCard8;
   nRects : TCard16;
  (* followed by nRects rectangles *)
  end;

  TSetPixelFormatMsg = record
    msgType : TCard8; (* always rfbSetPixelFormat *)
    pad1 : TCard8;
    pad2: TCard16;
    pixFormat : TPixelFormat;
    end;

  TFramebufferUpdateRequestMsg = record
    msgType : TCard8; (* always rfbFramebufferUpdateRequest *)
    incremental : TCard8;
    x : TCard16;
    y : TCard16;
    w : TCard16;
    h : TCard16;
  end;

  TPointerEventMsg = record
    msgType : TCard8; (* always rfbPointerEvent *)
    buttonMask: TCard8; (* bits 0-7 are buttons 1-8, 0=up, 1=down *)
    x : TCard16;
    y : TCard16;
  end;

  TKeyEventMsg = record
    msgType : TCard8; (* always rfbKeyEvent *)
    down : TCard8; (* true if down (press), false if up *)
    pad : TCard16;
    key : TCard32; (* key is specified as an X keysym *)
  end;

const
  SRectangle = SizeOf (TRectangle);
  SFramebufferUpdateRectHeader = SizeOf (TFrameBufferUpdateRectHeader);

function Display (a: string): string;
function DisplayS (a: TStream): string;
function EncoderName (aType : integer) : string;

function Card8 (a : AnsiString; Index : integer) : TCard8;
function Card16 (a : AnsiString; Index : integer) : TCard16;
function Card32 (a : AnsiString; Index : integer) : TCard32;

function Str16 (Value: integer): AnsiString;
function Str32 (Value: cardinal): AnsiString;
function Str8 (Value: integer): AnsiString;

function Swap16IfLE (s : TCard16) : TCard16;
function Swap32IfLE (l : TCard32) : TCard32;

function Swap16 (Value : TCard16) : TCard16;
function Swap32 (Value: TCard32): TCard32;

implementation


uses SysUtils;

function Display (a: string): string;
var
  i : integer;
begin
  Result := '';
  for i := 1 to length(a) do
    begin
      if CharInSet (a[i], [' '..'z']) then
        Result := Result + a[i]
      else
        Result := Result + '<' + inttostr(ord(a[i])) + '>';
   end;
end;

function DisplayS (a: TStream): string;
var
//  i : integer;
  b : AnsiChar;
  x : int64;
begin
  Result := '';
  x := a.Position;
  a.Seek (0, soFromBeginning);
  while a.Position <> a.Size do
    begin
      a.read (b, 1);
//      if CharInSet (b, [' '..'z']) then
  //      Result := Result + b
    //  else
        Result := Result + '<' + inttostr (ord (b)) + '>';
    end;
  a.Seek (x, soFromBeginning);
end;

function EncoderName (aType : integer) : string;
begin
  case aType of
    rfbEncodingRaw         : Result := 'Raw';
    rfbEncodingCopyRect    : Result := 'Copy Rect';
    rfbEncodingRRE         : Result := 'RRE';
    rfbEncodingCoRRE       : Result := 'CoRRE';
    rfbEncodingHextile     : Result := 'Hextile';
    rfbEncodingZRLE        : Result := 'ZRLE';
    rfbEncodingCursor      : Result := 'Cursor (pseudo)';
    rfbEncodingDeskTopSize : Result := 'DeskTopSize (pseudo)';
    else                     Result := 'Unknown (' + IntToStr (aType) + ')';
  end;
end;

function Card16 (a: AnsiString; Index: integer): TCard16;
begin
  if Index + 1 > Length (a) then
    Result := 0
  else
   Result := (ord (a[index]) * $100) + ord (a[index + 1]);
end;

function Card32 (a: AnsiString; Index: integer): TCard32;
begin
  if Index + 3 > Length(a) then
    Result := 0
  else
    Result := (ord (a[index]) * $1000000) + (ord (a[index + 1]) * $10000) +
              (ord (a[index + 2]) * $100) + ord (a[index + 3]);
end;

function Card8 (a: AnsiString; Index: integer): TCard8;
begin
 if Index > Length (a) then
    Result := 0
 else
  Result := ord (a[index]);
end;

function Str16 (Value: integer): AnsiString;
begin
  Result := AnsiChar (Value div $100) + AnsiChar (Value mod $100);
end;

function Str32 (Value: cardinal): AnsiString;
var
  i : integer;
  reduce : cardinal;
begin
  Result := '';
  Reduce := Value;
  for i := 1 to 4 do
    begin
      Result := AnsiChar (Reduce mod $100) + Result;
      Reduce := Reduce div $100;
    end;
end;

function Str8 (Value: integer): AnsiString;
begin
  Result := AnsiChar (Value);
end;

function Swap16IfLE (s : TCard16) : TCard16;
begin
  Result := ((s and $ff) shl 8) or ((s shl 8) and $ff);
end;

function  Swap32IfLE (l : TCard32) : TCard32;
begin
  Result := ((l and $ff000000) shl 24) or
            ((l and $00ff0000) shl 8) or
            ((l and $0000ff00) shr 8) or
            ((l and $000000ff) shr 24);
end;

function Swap16 (Value : TCard16) : TCard16;
asm
  xchg al,ah
end;

function Swap32 (Value: TCard32): TCard32;
asm
  bswap eax
end;


end.
