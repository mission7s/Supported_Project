object frmTestApp: TfrmTestApp
  Left = 0
  Top = 0
  Caption = 'Test Scroll Text Push Source'
  ClientHeight = 500
  ClientWidth = 503
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object Label1: TLabel
    Left = 49
    Top = 67
    Width = 52
    Height = 13
    Caption = 'Font Name'
  end
  object Label2: TLabel
    Left = 57
    Top = 91
    Width = 44
    Height = 13
    Caption = 'Font Size'
  end
  object Label3: TLabel
    Left = 51
    Top = 115
    Width = 50
    Height = 13
    Caption = 'Font Color'
  end
  object Label4: TLabel
    Left = 18
    Top = 142
    Width = 84
    Height = 13
    Caption = 'Background Color'
  end
  object Label5: TLabel
    Left = 46
    Top = 164
    Width = 56
    Height = 13
    Caption = 'Frame Rate'
  end
  object Label6: TLabel
    Left = 49
    Top = 19
    Width = 50
    Height = 13
    Caption = 'Resolution'
  end
  object Label7: TLabel
    Left = 153
    Top = 19
    Width = 6
    Height = 13
    Caption = 'X'
  end
  object Label8: TLabel
    Left = 52
    Top = 204
    Width = 50
    Height = 13
    Caption = 'Scroll Pixel'
  end
  object btnCreateScreen: TButton
    Left = 384
    Top = 464
    Width = 113
    Height = 25
    Caption = 'Create Screen'
    TabOrder = 10
    OnClick = btnCreateScreenClick
  end
  object btnSetFont: TButton
    Left = 404
    Top = 62
    Width = 75
    Height = 25
    Caption = 'Set Font'
    TabOrder = 3
    OnClick = btnSetFontClick
  end
  object fcbFontName: TRzFontComboBox
    Left = 105
    Top = 63
    Width = 294
    Height = 22
    FontName = #47569#51008' '#44256#46357
    TabOrder = 2
    OnClick = fcbFontNameClick
    OnSelect = fcbFontNameClick
  end
  object edtFontSize: TEdit
    Left = 105
    Top = 88
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 4
    Text = '72'
    OnChange = edtFontSizeChange
  end
  object ccbFontColor: TColorBox
    Left = 104
    Top = 112
    Width = 145
    Height = 22
    Selected = clWhite
    TabOrder = 5
    OnClick = ccbFontColorClick
  end
  object ccbBackgroundColor: TColorBox
    Left = 104
    Top = 137
    Width = 145
    Height = 22
    Selected = clWhite
    TabOrder = 6
    OnClick = ccbBackgroundColorClick
    OnSelect = ccbBackgroundColorClick
  end
  object edtFrameRate: TEdit
    Left = 105
    Top = 161
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 7
    Text = '60'
    OnChange = edtFrameRateChange
  end
  object speScrollPixel: TSpinEdit
    Left = 106
    Top = 201
    Width = 102
    Height = 22
    MaxValue = 1000
    MinValue = -1000
    TabOrder = 8
    Value = 0
    OnChange = speScrollPixelChange
  end
  object edtScreenWidth: TEdit
    Left = 105
    Top = 16
    Width = 40
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 0
    Text = '800'
    OnChange = edtScreenWidthChange
  end
  object edtScreenHeight: TEdit
    Left = 169
    Top = 16
    Width = 40
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 1
    Text = '600'
    OnChange = edtScreenHeightChange
  end
  object memText: TMemo
    Left = 16
    Top = 240
    Width = 473
    Height = 209
    ImeName = 'Microsoft IME 2010'
    ScrollBars = ssVertical
    TabOrder = 9
    OnChange = memTextChange
  end
end
