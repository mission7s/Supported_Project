object Form1: TForm1
  Left = 229
  Top = 138
  Width = 349
  Height = 175
  Caption = 'Remote Control for Hikvision Capture Filter'
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  PixelsPerInch = 96
  TextHeight = 13
  object Button1: TButton
    Left = 24
    Top = 24
    Width = 75
    Height = 25
    Caption = 'Config'
    TabOrder = 0
    Visible = False
    OnClick = Button1Click
  end
  object Button2: TButton
    Left = 112
    Top = 24
    Width = 75
    Height = 25
    Caption = 'Config'
    TabOrder = 1
    OnClick = Button2Click
  end
end
