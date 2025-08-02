object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Form1'
  ClientHeight = 486
  ClientWidth = 925
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 14
  object Label1: TLabel
    Left = 44
    Top = 32
    Width = 59
    Height = 14
    Caption = 'Source File'
  end
  object Label2: TLabel
    Left = 21
    Top = 67
    Width = 82
    Height = 14
    Caption = 'Destination File'
  end
  object Label3: TLabel
    Left = 70
    Top = 107
    Width = 33
    Height = 14
    Caption = 'Profile'
  end
  object edSourceFile: TEdit
    Left = 112
    Top = 29
    Width = 489
    Height = 22
    TabOrder = 0
  end
  object edDestinationFile: TEdit
    Left = 112
    Top = 64
    Width = 489
    Height = 22
    TabOrder = 1
  end
  object pbEncode: TProgressBar
    Left = 112
    Top = 256
    Width = 489
    Height = 17
    TabOrder = 2
  end
  object btnStart: TButton
    Left = 525
    Top = 177
    Width = 75
    Height = 25
    Caption = 'Start'
    TabOrder = 3
    OnClick = btnStartClick
  end
  object edProfile: TEdit
    Left = 112
    Top = 104
    Width = 489
    Height = 22
    TabOrder = 4
  end
end
