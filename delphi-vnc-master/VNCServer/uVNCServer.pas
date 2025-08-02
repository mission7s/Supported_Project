unit uVNCServer;

interface

uses
  Classes, OverbyteIcsWndControl, Windows, Graphics, Types,
  OverbyteIcsWSocket, OverbyteIcsWSocketS, uVNCHeaders;

const
  ft : array [boolean] of string = ('FALSE', 'TRUE');

type
  TVNCSocket = class;
  TVNCServer = class;

  TVNCMonEvent = procedure (Sender : TObject; Client : TVNCSocket; aStr : string) of object;
  TVNCPointerEvent = procedure (Sender : TObject; Client : TVNCSocket; x, y : TCard16; BtnMask : TCard8) of object;
  TVNCKeyEvent = procedure (Sender : TObject; Client : TVNCSocket; Key : TCard32; Down : boolean) of object;

  TVNCResponse = class (TThread)
    FOwner : TVNCSocket;
//    FBitmap : TBitmap;
    Stream : TMemoryStream;
    Rects : array of TRect;
    Back : TCard32;
    BackValid : boolean;
    function TestColours (aRect : TRect; var bg : TCard32) : boolean;
    procedure EncodeRect (aRect : TRect); // this maybe same as Rects size or a subrectangle if Rects is large
    procedure Execute; override;
    constructor Create;
    destructor Destroy; override;
  end;

  TVNCSocket = class (TWSocketClient)
  private
    FOwner : TVNCServer;
    FCanHextile, FCanResize : boolean;
    FBitmap : TBitmap;
  public
    State : integer;
    Shared : boolean;
    VMajor, VMinor : integer;
    Response : TVNCResponse;
    PixelFormat : TPixelFormat;
    procedure Mon (aStr : string);
    procedure DataAvailable (Sender: TObject; ErrCode: Word);
    procedure ResponseReady (Sender : TObject);
    constructor Create (anOwner : TComponent); override;
    destructor Destroy; override;
  end;

  TVNCServer = class
    Server : TWSocketServer;
    FOnMon : TVNCMonEvent;
    FOnPointer : TVNCPointerEvent;
    FOnKey : TVNCKeyEvent;
    FTitle : String;
    FHeight, FWidth : integer;
    FVerMajor, FVerMinor : integer;
  private
    procedure SetHeight (const Value: integer);
    procedure SetTitle (const Value: string);
    procedure SetWidth (const Value: integer);
    procedure ClientCreated (Sender: TObject; Client: TWSocketClient);
    procedure ClientConnected (Sender: TObject; Client: TWSocketClient;
      Error: Word);
    procedure ClientDisconnected (Sender: TObject; Client: TWSocketClient;
      Error: Word);
    procedure Mon (aStr : string);
  public
    Bitmap : TBitmap;
    constructor Create;
    destructor Destroy; override;
    procedure Start;
    procedure Stop;
    property OnMon : TVNCMonEvent read FOnMon write FOnMon;
    property OnPointer : TVNCPointerEvent read FOnPointer write FOnPointer;
    property OnKey : TVNCKeyEvent read FOnKey write FOnKey;
    property Width : integer read FWidth write SetWidth;
    property Height : integer read FHeight write SetHeight;
    property Title : string read FTitle write SetTitle;
  end;

function xColour (aColour : TColor) : TColor;

implementation

uses SysUtils, Dialogs;

function PixFormatOf (aBitmap : TBitmap) : AnsiString;
begin
  Result := '';
end;

function xColour (aColour : TColor) : TColor;
begin
  Result :=
    (aColour and $ff) shl 16 +
    (aColour and $ff00) +
    (aColour and $ff0000) shr 16;
end;


{ TVNCServer }

procedure TVNCServer.ClientConnected (Sender: TObject; Client: TWSocketClient;
  Error: Word);
var
  aClient : TVNCSocket;
  tmp : AnsiString;
begin
  aClient := TVNCSocket (Client);
  Mon ('Client Connect');
  aClient.State := siProtocol;
  tmp := AnsiString (format ('RFB %.3d.%.3d'#10, [FVerMajor, FVerMinor]));
  aClient.SendStr (tmp);
end;

procedure TVNCServer.ClientCreated (Sender: TObject; Client: TWSocketClient);
begin
  with TVNCSocket (Client) do
    begin
      FOwner := Self;
      State := siOffline;
      FBitmap.Assign (Bitmap);
    end;
end;

procedure TVNCServer.ClientDisconnected (Sender: TObject; Client: TWSocketClient;
  Error: Word);
var
  aClient : TVNCSocket;
begin
  Mon ('Client Disconnect');
  aClient := TVNCSocket (Client);
  if aClient.Response <> nil then
    begin
      aClient.Response.FOwner := nil;
      TerminateThread (aClient.Response.Handle, 0);
      aClient.Response := nil;
    end;
end;

constructor TVNCServer.Create;
begin
  Bitmap := TBitmap.Create;
  Bitmap.PixelFormat := pf32Bit;
  FWidth := 600;
  FHeight := 480;
  Server := TWSocketServer.Create (nil);
  Server.OnClientConnect := ClientConnected;
  Server.OnClientCreate := ClientCreated;
  Server.OnClientDisconnect := ClientDisconnected;
  FTitle := 'VNC Server';
  FVerMajor := 3;
  FVerMinor := 3;
end;

destructor TVNCServer.Destroy;
begin
  Stop;
  Server.Free;
  Bitmap.Free;
  inherited;
end;

procedure TVNCServer.Mon (aStr: string);
begin
  if Assigned (FOnMon) then FOnMon (Self, nil, aStr);
end;

procedure TVNCServer.SetHeight (const Value: integer);
begin
  FHeight := Value;
end;

procedure TVNCServer.SetTitle (const Value: string);
begin
  FTitle := Value;
end;

procedure TVNCServer.SetWidth (const Value: integer);
begin
  FWidth := Value;
end;

procedure TVNCServer.Start;
begin
  with Server do
    begin
      Port := '5900';
      Addr := '0.0.0.0';
      Proto := 'tcp';
      ClientClass := TVNCSocket;
      Banner := '';
      try
        Listen;
        Mon ('Server Listening on ' + Server.Port);
      except
        Mon (format ('Error Server Listening (%d).', [Server.LastError]));
      end;
    end;
end;

procedure TVNCServer.Stop;
var
  i : integer;
begin
  for i := 0 to Server.ClientCount - 1 do
    try
      TVNCSocket (Server.Client[i]).Close;
    except
    end;
  try
    Server.Close;
  except
  end;
end;

{ TVNCSocket }

constructor TVNCSocket.Create (anOwner: TComponent);
begin
  inherited;
  FOwner := nil;
  FCanHextile := false;
  FCanResize := false;
  FBitmap := TBitmap.Create;
  OnDataAvailable := DataAvailable;
  Response := nil;
end;

destructor TVNCSocket.Destroy;
begin
  if Response <> nil then
    begin
      Response.FOwner := nil;
      TerminateThread (Response.Handle, 0);
      Response.Free;
    end;
  Response := nil;
  FBitmap.Free;
  FBitmap := nil;
  inherited;
end;

procedure TVNCSocket.DataAvailable (Sender: TObject; ErrCode: Word);
var
  Data, Pixs, tmp : AnsiString;
  i : integer;
  a, b : TCard16;
  x, y, w, h : TCard16;
  BtnMask : TCard8;
  aClient : TVNCSocket;
  KeyDown : boolean;
  Key : TCard32;
begin
  aClient := TVNCSocket (Sender);
  Data := ReceiveStrA;
  if FOwner = nil then exit;
//  Mon (Display (string (Data)));
  while Length (Data) > 0 do
    case aClient.State of
      siProtocol :
        begin
          if (Length (Data) = 12) and (Copy (Data, 1, 3) = 'RFB') then
            begin
              aClient.State := siAuthenticate;
              aClient.VMajor := StrToIntDef (Copy (string (Data), 5, 3), 0);
              aClient.VMinor := StrToIntDef (Copy (string (Data), 9, 3), 0);
              Mon (format ('Version %d.%d', [aClient.VMajor, aClient.VMinor]));
              aClient.SendStr (#0#0#0#1);
            end
          else
            begin
              Mon ('Protocol failed');
              aClient.CloseDelayed;
            end;
          Data := '';
        end;
      siAuthenticate :
        begin
          if Length (Data) = 1 then
            begin
              aClient.Shared := Data <> '0';
              aClient.State := siConnected;
          (*  1 U8 bits-per-pixel
              1 U8 depth
              1 U8 big-endian-flag
              1 U8 true-colour-flag
              2 U16 red-max
              2 U16 green-max
              2 U16 blue-max
              1 U8 red-shift
              1 U8 green-shift
              1 U8 blue-shift
              3 padding   *)
              Pixs := #32#24#0#1#0#255#0#255#0#255#16#8#0#0#0#0;
          (*  No. of bytes Type [Value] Description
              2 U16 framebuffer-width
              2 U16 framebuffer-height
              16 PIXEL_FORMAT server-pixel-format
              4 U32 name-length
              name-length U8 array name-string  *)
              tmp := Str16 (FOwner.FWidth) +
                     Str16 (FOwner.FHeight) +
                     Pixs +
                     Str32 (length (FOwner.FTitle)) +
                     AnsiString (FOwner.FTitle);
  //            Mon (display (string(tmp)));
              aClient.SendStr (tmp);
            end
          else
            begin
              Mon ('Authorisation Failed');
              aClient.CloseDelayed;
            end;
          Data := '';
        end;
      siConnected :
        begin
          case Card8 (Data, 1) of
             0 :
                begin
                  Mon ('Set Pixel Format');
                  with aClient.PixelFormat do
                    begin
                      BitsPerPixel := Card8 (Data, 5);
                      Depth := Card8 (Data, 6);
                      BigEndian := Card8 (Data, 7) <> 0;
                      TrueColour := Card8 (Data, 8) <> 0;
                      RedMax := Card16 (Data, 9);
                      GreenMax := Card16 (Data, 11);
                      BlueMax := Card16 (Data, 13);
                      RedShift := Card8 (Data, 15);
                      GreenShift := Card8 (Data, 16);
                      BlueShift := Card8 (Data, 17);

                      Mon ('  BitsPerPixel'#9': ' + IntToStr (BitsPerPixel));
                      Mon ('  Depth       '#9': ' + IntToStr (Depth));
                      Mon ('  Big Endian  '#9': ' + ft[BigEndian]);
                      Mon ('  True Colour '#9': ' + ft[TrueColour]);
                      Mon ('  Red Max     '#9': ' + IntToStr (RedMax));
                      Mon ('  Green Max   '#9': ' + IntToStr (GreenMax));
                      Mon ('  Blue Max    '#9': ' + IntToStr (BlueMax));
                      Mon ('  Red Shift   '#9': ' + IntToStr (RedShift));
                      Mon ('  Green Shift '#9': ' + IntToStr (GreenShift));
                      Mon ('  Blue Shift  '#9': ' + IntToStr (BlueShift));
                    end;
                  Data := Copy (Data, 21, Length (Data));
                end;
              1 :
                begin
                  Mon ('Fix Color Map Entries');
                  Data := '';
                end;
              2 :
                begin
                  Mon ('Set Encodings');
                  a := card16 (Data, 3);
                  Mon ('  Nos encodings : ' + IntToStr (a));
                  for b := 1 to a do
                    begin
                      i := integer (card32 (Data, 5 + ((b - 1) * 4)));
                      mon('  Encoding ' + IntToStr (b) + #9': ' + EncoderName (i));
                      if i = rfbEncodingHextile then FCanHextile := true;
                      if i = rfbEncodingDesktopSize then FCanResize := true;

                    end;
                  Mon ('  Can Hextile '#9': ' + ft[FCanHextile]);
                  Mon ('  Can Resize  '#9': ' + ft[FCanResize]);
                  Data := Copy (Data, 5 + (4 * a), Length (Data));
                end;
              3 :
                begin
                  if aClient.Response = nil then
                    begin
                      aClient.Response := TVNCResponse.Create;
                      with aClient.Response do
                        begin
                          OnTerminate := ResponseReady;
                          FOwner := aClient;
                        end;
                    end;
         //     incremental := Card8(str, 2);
                  x := Card16 (Data, 3);
                  y := Card16 (Data, 5);
                  w := Card16 (Data, 7);
                  h := Card16 (Data, 9);
                  if (w = FOwner.Width) and (h = FOwner.Height) then
                    a := 1
                  else
                    a := Length (aClient.Response.Rects) + 1;
                  SetLength (aClient.Response.Rects, a);
                  with aClient.Response.Rects[a - 1] do
                    begin
                      Left := x;
                      Top := y;
                      Right := w;
                      Bottom := h;
                    end;
                  Mon ('Rects Pending'#9': ' + IntToStr (a));
                  Data := Copy (Data, 11, Length (Data));
                end;
              4 :   // key event
                begin      // 8 bytes
                  KeyDown := Card8 (Data, 2) = 1;
                  Key := Card32 (Data, 5);
                  if Assigned (FOwner.FOnKey) then
                    FOwner.FOnKey (FOwner, Self, Key, KeyDown);
                  Data := Copy (Data, 9, Length (Data));
                end;
              5 :  // pointer event
                begin   //  6 bytes long
                  BtnMask := Card8 (Data, 2);
                  a := Card16 (Data, 3);
                  b := Card16 (Data, 5);
                  if Assigned (FOwner.FOnPointer) then
                    FOwner.FOnPointer (FOwner, Self, a, b, BtnMask);
                  Data := Copy (Data, 7, Length (Data));
                 end;
             6 :  // client cut text
                begin   //  6 bytes long
                  Mon ('Client Cut Text');
                  a := Card32 (Data, 3);
                  Data := Copy (Data, 9 + a, Length (Data));
                end;
              else
                begin
                  Mon ('Garbage');
                  Data := '';
                end;
            end;
        end;  // connected
      end;  // case / while
end;

procedure TVNCSocket.Mon (aStr: string);
begin
  if FOwner = nil then exit;
  if not Assigned (FOwner.FOnMon) then exit;
  FOwner.FOnMon (FOwner, Self, aStr);
end;

procedure TVNCSocket.ResponseReady (Sender: TObject);
begin
  Mon ('Response Sent');
  if (Response <> nil) and (FOwner <> nil) then
    begin
      if Response.Stream.Size > 0 then
        Send (Response.Stream.Memory, Response.Stream.Size);
      Response.Stream.Clear;
      Response.FOwner := nil;
    end;
  Response := nil;
end;

{ TVNCResponse }

constructor TVNCResponse.Create;
begin
  inherited Create (true);
  FreeOnTerminate := true;
  FOwner := nil;
  Back := 0;
  BackValid := false;
  SetLength (Rects, 0);
  Stream := TMemoryStream.Create;
end;

destructor TVNCResponse.Destroy;
begin
  Stream.Free;
  inherited;
end;

procedure Add8 (aStream : TStream; aByte : TCard8);
begin
  aStream.Write (aByte, 1);
end;

procedure Add16 (aStream : TStream; aWord : TCard16);
var
  bWord : TCard16;
begin
  bWord := Swap16 (aWord);
  aStream.Write (bWord, 2);
end;

procedure Add32 (aStream : TStream; aDWord : TCard32);
var
  bDWord : TCard32;
begin
  bDWord := Swap32 (aDWord);
  aStream.Write (bDWord, 4);
end;

procedure AddPix (aStream : TStream; aPix : TCard32);  // translator added here
begin
  aStream.Write (aPix, 4);
end;

(*  No. of bytes Type [Value] Description
    1 U8 0 message-type
    1 padding
    2 U16 number-of-rectangles
        This is followed by number-of-rectangles rectangles of pixel data. Each rectangle
        consists of:
    No. of bytes Type [Value] Description
    2 U16 x-position
    2 U16 y-position
    2 U16 width
    2 U16 height
    4 S32 encoding-type     *)

procedure TVNCResponse.EncodeRect (aRect: TRect);
var
  i, j : integer;
  w, h : TCard16;
  x, y : TCard16;
  xRect : TRect;
  bg : TCard32;
  aRow : PTable32;
begin
  FOwner.mon ('encoding');
  if FOwner = nil then exit;
  if FOwner.FBitmap = nil then exit;
  FOwner.mon ('encoding2');
  Add16 (Stream, aRect.Left);         //  X - Position
  Add16 (Stream, aRect.Top);          //  Y - Position
  Add16 (Stream, aRect.Right);        //  Width
  Add16 (Stream, aRect.Bottom);       //  Height
  Add32 (Stream, rfbEncodingHextile); // hextile encoding
  y := aRect.Top;
  while y < aRect.Top + aRect.Bottom do
    begin
      if y + 16 < aRect.Top + aRect.Bottom then
        h := 16
      else
        h := aRect.Top + aRect.Bottom - y;
      x := aRect.Left;
      while x < aRect.Left + aRect.Right do
        begin
          if x + 16 < aRect.Left + aRect.Right then
            w := 16
          else
            w := aRect.Left + aRect.Right - x;
          xRect := Rect (x, y, w, h);
          if TestColours (xRect, bg) then
            begin
              if (bg <> back) or (not BackValid) then
                begin
                  back := bg;
                  BackValid := true;
                  // this is encoded with new back colour
                  Add8 (Stream, rfbHextileBackgroundSpecified);  // background
                  AddPix (Stream, back);  // background colour
                end
              else
                begin
                  // this is encoded using existing back colour
                  Add8 (Stream, 0);   // no background specified
                end;
            end
          else
            begin
              // this is encoded as raw
              BackValid := false;
              Add8 (Stream, rfbHextileRaw);                 // raw encoded
              for j := y to y + h - 1 do
                begin
                  aRow := FOwner.FBitmap.ScanLine[j];
                  for i := x to x + w - 1 do
                    AddPix (Stream, aRow[i]);    // needs translation
                end;
            end;
          x := x + 16;
        end;  // while x
      y := y + 16;
    end;    // while y
end;

procedure TVNCResponse.Execute;
var
  k : integer;
begin
  inherited;
  if FOwner = nil then exit;
  Add8 (Stream, 0);                 // Msg Type
  Add8 (Stream, 0);                 // padding
  Add16 (Stream, length (Rects));   // nos rect
  for k := 0 to length (Rects) - 1 do EncodeRect (Rects[k]);
//  FOwner.Mon (Displays (Stream));
(*  No. of bytes Type [Value] Description
    1 U8 0 message-type
    1 padding
    2 U16 number-of-rectangles
        This is followed by number-of-rectangles rectangles of pixel data. Each rectangle
        consists of:
    No. of bytes Type [Value] Description
    2 U16 x-position
    2 U16 y-position
    2 U16 width
    2 U16 height
    4 S32 encoding-type     *)
end;

function TVNCResponse.TestColours (aRect: TRect; var bg: TCard32) : boolean;
var
  i, j : integer;
  first : boolean;
  aRow : PTable32;
begin
  first := true;
  Result := true;
  if FOwner = nil then exit;
  if FOwner.FBitmap = nil then exit;
  for j := aRect.Top to aRect.Top + aRect.Bottom - 1 do
    begin
      aRow := FOwner.FBitmap.ScanLine[j];
      for i := aRect.Left to aRect.Left + aRect.Right - 1 do
        begin
          if first then bg := aRow[i];
          first := false;
          if aRow[i] = bg then continue;
          Result := false;
          exit;
        end;
    end;
end;

end.
