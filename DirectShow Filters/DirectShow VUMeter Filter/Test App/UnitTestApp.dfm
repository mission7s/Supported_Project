object Form26: TForm26
  Left = 0
  Top = 0
  Caption = 'Form26'
  ClientHeight = 438
  ClientWidth = 743
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnCreate = FormCreate
  OnKeyDown = FormKeyDown
  PixelsPerInch = 96
  TextHeight = 13
  object Button1: TButton
    Left = 72
    Top = 216
    Width = 75
    Height = 25
    Caption = 'Button1'
    TabOrder = 0
    OnClick = Button1Click
  end
  object Button2: TButton
    Left = 232
    Top = 216
    Width = 75
    Height = 25
    Action = actPlay
    TabOrder = 1
  end
  object Button3: TButton
    Left = 72
    Top = 264
    Width = 75
    Height = 25
    Action = actStop
    TabOrder = 2
  end
  object Button4: TButton
    Left = 232
    Top = 264
    Width = 75
    Height = 25
    Caption = 'Button4'
    TabOrder = 3
    OnClick = Button4Click
  end
  object Button5: TButton
    Left = 232
    Top = 312
    Width = 75
    Height = 25
    Caption = 'Button5'
    TabOrder = 4
    OnClick = Button5Click
  end
  object Button6: TButton
    Left = 368
    Top = 264
    Width = 75
    Height = 25
    Caption = 'Button4'
    TabOrder = 5
    OnClick = Button6Click
  end
  object Button7: TButton
    Left = 72
    Top = 104
    Width = 75
    Height = 25
    Caption = 'Live'
    TabOrder = 6
    OnClick = Button7Click
  end
  object ActionList1: TActionList
    Left = 80
    Top = 32
    object actPlay: TAction
      Caption = '&Play'
      ShortCut = 112
      OnExecute = actPlayExecute
    end
    object actStop: TAction
      Caption = '&Stop'
      ShortCut = 113
      OnExecute = actStopExecute
    end
  end
end
