object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Form1'
  ClientHeight = 402
  ClientWidth = 631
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
  object Label1: TLabel
    Left = 24
    Top = 16
    Width = 46
    Height = 13
    Caption = 'File Name'
  end
  object edtFileName: TEdit
    Left = 76
    Top = 13
    Width = 541
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 0
    Text = 'Dogbark.wav'
  end
  object btnPlay: TButton
    Left = 24
    Top = 112
    Width = 75
    Height = 25
    Caption = 'Play'
    TabOrder = 1
    OnClick = btnPlayClick
  end
  object Button1: TButton
    Left = 152
    Top = 120
    Width = 75
    Height = 25
    Caption = 'Button1'
    TabOrder = 2
  end
  object WMAudioOut: TWMAudioOut
    SamplesPerSec = 11025
    OnStop = WMAudioOutStop
    OnFillBuffer = WMAudioOutFillBuffer
    Left = 584
    Top = 48
  end
end
