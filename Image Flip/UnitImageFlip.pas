unit UnitImageFlip;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.Imaging.pngimage,
  Vcl.ExtCtrls;

type
  TFlipType = (ftHorizontal, ftVertical, ftBoth);

  TForm18 = class(TForm)
    Image1: TImage;
    Image2: TImage;
    btnFlipImage: TButton;
    chkbFlipHorizontal: TCheckBox;
    chkbFlipVertical: TCheckBox;
    procedure btnFlipImageClick(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  Form18: TForm18;

implementation

{$R *.dfm}


procedure FlipImage(ASourcPicture, ADestPicture: TPicture; AFlipType: TFlipType);
var
  MemBmp: TBitmap;
  Dest: TRect;
begin
  if (Assigned(ASourcPicture.Graphic)) then
  begin
    MemBmp := TBitmap.Create;
    try
      MemBmp.PixelFormat := pf24bit;
      MemBmp.HandleType := bmDIB;
      MemBmp.Width := ASourcPicture.Width;
      MemBmp.Height := ASourcPicture.Height;
      MemBmp.Canvas.Draw(0, 0, ASourcPicture.Graphic);

      case AFlipType of
        ftHorizontal:
        begin
          Dest.Left := MemBmp.Width;
          Dest.Top := 0;
          Dest.Right := -MemBmp.Width;
          Dest.Bottom := MemBmp.Height
        end;
        ftVertical:
        begin
          Dest.Left := 0;
          Dest.Top := MemBmp.Height;
          Dest.Right := MemBmp.Width;
          Dest.Bottom := -MemBmp.Height
        end;
        ftBoth:
        begin
          Dest.Left := MemBmp.Width;
          Dest.Top := MemBmp.Height;
          Dest.Right := -MemBmp.Width;
          Dest.Bottom := -MemBmp.Height
        end;
      end;

      StretchBlt(MemBmp.Canvas.Handle, Dest.Left, Dest.Top, Dest.Right, Dest.Bottom,
                 MemBmp.Canvas.Handle, 0, 0, MemBmp.Width, MemBmp.Height, SRCCOPY);

      ADestPicture.Assign(MemBmp);
    finally
      FreeAndNil(MemBmp)
    end;
  end;
end;

procedure TForm18.btnFlipImageClick(Sender: TObject);
var
  FlipType: TFlipType;
begin
  if (chkbFlipHorizontal.Checked) or (chkbFlipVertical.Checked) then
  begin
    if (chkbFlipHorizontal.Checked) and (chkbFlipVertical.Checked) then
      FlipType := ftBoth
    else if (chkbFlipHorizontal.Checked) then
      FlipType := ftHorizontal
    else
      FlipType := ftVertical;

    FlipImage(Image1.Picture, Image2.Picture, FlipType);
  end;
end;

end.
