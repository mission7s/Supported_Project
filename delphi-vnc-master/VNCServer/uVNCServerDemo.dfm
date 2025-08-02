object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'VNC Server Demo'
  ClientHeight = 291
  ClientWidth = 441
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object Memo1: TMemo
    Left = 137
    Top = 0
    Width = 304
    Height = 291
    Align = alClient
    ScrollBars = ssVertical
    TabOrder = 0
    OnDblClick = Memo1DblClick
  end
  object Panel1: TPanel
    Left = 0
    Top = 0
    Width = 137
    Height = 291
    Align = alLeft
    TabOrder = 1
    object Label1: TLabel
      Left = 8
      Top = 2
      Width = 34
      Height = 13
      Caption = 'Pointer'
    end
    object Label2: TLabel
      Left = 8
      Top = 42
      Width = 18
      Height = 13
      Caption = 'Key'
    end
    object Label3: TLabel
      Left = 54
      Top = 2
      Width = 4
      Height = 13
      Caption = ':'
    end
    object Label4: TLabel
      Left = 54
      Top = 42
      Width = 4
      Height = 13
      Caption = ':'
    end
    object Label5: TLabel
      Left = 8
      Top = 22
      Width = 16
      Height = 13
      Caption = 'Btn'
    end
    object Label6: TLabel
      Left = 54
      Top = 22
      Width = 4
      Height = 13
      Caption = ':'
    end
  end
  object Timer1: TTimer
    Enabled = False
    Interval = 5000
    OnTimer = Timer1Timer
    Left = 64
    Top = 148
  end
end
