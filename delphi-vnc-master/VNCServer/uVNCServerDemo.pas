unit uVNCServerDemo;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, uVNCHeaders, uVNCServer, ExtCtrls, StdCtrls;

type
  TForm1 = class(TForm)
    Memo1: TMemo;
    Panel1: TPanel;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Timer1: TTimer;
    procedure Memo1DblClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    { Private declarations }
    procedure DoMon (Sender : TObject; Client : TVNCSocket; s : string);
    procedure DoPointer (Sender : TObject; Client : TVNCSocket; x, y : TCard16; BtnMask : TCard8);
    procedure DoKey (Sender : TObject; Client : TVNCSocket; Key : TCard32; Down : boolean);
    procedure Mon (s : string);
  public
    { Public declarations }
    VNCServer : TVNCServer;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

procedure TForm1.DoKey(Sender: TObject; Client: TVNCSocket; Key: TCard32;
  Down: boolean);
begin
  if Down then
    Label4.Caption := format (': %d DOWN', [Key])
  else
    Label4.Caption := format (': %d UP', [Key]);
end;

procedure TForm1.DoMon (Sender: TObject; Client : TVNCSocket; s: string);
begin
  Mon (s);
end;

procedure TForm1.DoPointer (Sender: TObject; Client: TVNCSocket; x, y: TCard16;
  BtnMask: TCard8);
begin
  Label3.Caption := format (': %d,%d', [x, y]);
  case BtnMask of
    0 : Label6.Caption := ': NONE';
    1 : Label6.Caption := ': LEFT';
    2 : Label6.Caption := ': CENTRE';
    4 : Label6.Caption := ': RIGHT';
    end;
end;

procedure TForm1.FormCreate (Sender: TObject);
begin
  VNCServer := TVNCServer.Create;
  VNCServer.Width := 640;
  VNCServer.Height := 480;
  VNCServer.Bitmap.SetSize (640, 480);
  with VNCServer.Bitmap.Canvas do     // create random canvas
    begin
      Brush.Color := clNavy;
      FillRect(Rect (0, 0, 640, 480));
      Brush.Color := clWhite;
      FillRect (Rect (100, 100, 300, 200));
      Brush.Color := clYellow;
      FillRect (Rect (200, 300, 400, 400));
      Brush.Color := clGreen;
      FillRect (Rect (350, 50, 600, 200));
      Brush.Color := clRed;
      FillRect (Rect (500, 300, 600, 350));
    end;
  VNCServer.OnMon := DoMon;
  VNCServer.OnPointer := DoPointer;
  VNCServer.OnKey := DoKey;
  VNCServer.Title := 'VNC Server Demo';
  VNCServer.Start;
  Timer1.Enabled := true;
end;

procedure TForm1.FormDestroy (Sender: TObject);
begin
  Timer1.Enabled := false;
  VNCServer.Stop;
  VNCServer.Free;
end;

procedure TForm1.Memo1DblClick (Sender: TObject);
begin
  Memo1.Lines.Clear;
end;

procedure TForm1.Mon (s: string);
begin
  Memo1.Lines.Add (s);
end;

procedure TForm1.Timer1Timer (Sender: TObject);
var
  i, x, y, r, b : integer;
begin
  with VNCServer.Bitmap.Canvas do     // create random canvas
    begin
      Brush.Color := Random (MaxInt);
      x := Random (640);
      y := Random (480);
      r := x + Random (400);
      b := y + Random (240);
      if r > 640 then r := 640;
      if b > 480 then b := 480;
      FillRect (Rect (x, y, r, b));
    end;
  for i := 0 to VNCServer.Server.ClientCount - 1 do
    TVNCSocket (VNCServer.Server.Client[i]).FBitmap.Assign (VNCServer.Bitmap);
    
end;

end.
