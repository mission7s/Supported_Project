object frmTestApp: TfrmTestApp
  Left = 0
  Top = 0
  Caption = 'Test Scroll Text Push Source'
  ClientHeight = 608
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
    Top = 188
    Width = 50
    Height = 13
    Caption = 'Scroll Pixel'
  end
  object Label9: TLabel
    Left = 52
    Top = 212
    Width = 51
    Height = 13
    Caption = 'Scroll Rate'
  end
  object Label10: TLabel
    Left = 25
    Top = 43
    Width = 74
    Height = 13
    Caption = 'Display Position'
  end
  object btnCreateScreen: TButton
    Left = 378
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
    TabOrder = 2
    OnClick = btnSetFontClick
  end
  object edtFontSize: TEdit
    Left = 105
    Top = 88
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 3
    Text = '72'
    OnChange = edtFontSizeChange
  end
  object ccbFontColor: TColorBox
    Left = 105
    Top = 112
    Width = 145
    Height = 22
    Selected = clWhite
    TabOrder = 4
    OnClick = ccbFontColorClick
  end
  object ccbBackgroundColor: TColorBox
    Left = 105
    Top = 137
    Width = 145
    Height = 22
    Selected = clWhite
    TabOrder = 5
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
    TabOrder = 6
    Text = '60'
    OnChange = edtFrameRateChange
  end
  object speScrollPixel: TSpinEdit
    Left = 105
    Top = 185
    Width = 102
    Height = 22
    MaxValue = 1000
    MinValue = -1000
    TabOrder = 7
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
    Height = 185
    ImeName = 'Microsoft IME 2010'
    ScrollBars = ssVertical
    TabOrder = 9
    OnChange = memTextChange
  end
  object btnSetPosition: TButton
    Left = 120
    Top = 464
    Width = 75
    Height = 25
    Caption = 'Set Position'
    TabOrder = 14
    OnClick = btnSetPositionClick
  end
  object memLog: TMemo
    Left = 16
    Top = 528
    Width = 473
    Height = 73
    ImeName = 'Microsoft IME 2010'
    ScrollBars = ssVertical
    TabOrder = 17
    OnChange = memTextChange
  end
  object edtPosition: TEdit
    Left = 17
    Top = 465
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 13
    OnChange = edtFrameRateChange
  end
  object btnGetPosition: TButton
    Left = 16
    Top = 496
    Width = 75
    Height = 25
    Caption = 'Get Position'
    TabOrder = 15
    OnClick = btnGetPositionClick
  end
  object btnGetDuration: TButton
    Left = 96
    Top = 496
    Width = 75
    Height = 25
    Caption = 'Get Duration'
    TabOrder = 16
    OnClick = btnGetDurationClick
  end
  object edtLineSpacing: TEdit
    Left = 17
    Top = 441
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 11
    OnChange = edtFrameRateChange
  end
  object btnSetLineSpacing: TButton
    Left = 120
    Top = 440
    Width = 89
    Height = 25
    Caption = 'Set LineSpacing'
    TabOrder = 12
    OnClick = btnSetLineSpacingClick
  end
  object edtScrollRate: TEdit
    Left = 105
    Top = 209
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 8
    Text = '0.2'
    OnChange = edtScrollRateChange
  end
  object btnPlay: TButton
    Left = 336
    Top = 496
    Width = 75
    Height = 25
    Caption = 'Play'
    TabOrder = 18
    OnClick = btnPlayClick
  end
  object btnPause: TButton
    Left = 416
    Top = 496
    Width = 75
    Height = 25
    Caption = 'Pause'
    TabOrder = 19
    OnClick = btnPauseClick
  end
  object btn200: TButton
    Left = 280
    Top = 440
    Width = 41
    Height = 25
    Caption = '200'
    TabOrder = 20
    OnClick = btn200Click
  end
  object btn2: TButton
    Left = 320
    Top = 440
    Width = 41
    Height = 25
    Caption = '2'
    TabOrder = 21
    OnClick = btn2Click
  end
  object btn_2: TButton
    Left = 409
    Top = 440
    Width = 41
    Height = 25
    Caption = '-2'
    TabOrder = 22
    OnClick = btn_2Click
  end
  object btn_200: TButton
    Left = 449
    Top = 440
    Width = 42
    Height = 25
    Caption = '-200'
    TabOrder = 24
    OnClick = btn_200Click
  end
  object btn0: TButton
    Left = 365
    Top = 440
    Width = 41
    Height = 25
    Caption = '0'
    TabOrder = 23
    OnClick = btn0Click
  end
  object edtFontName: TEdit
    Left = 105
    Top = 64
    Width = 121
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 25
  end
  object edtDisplayPos: TEdit
    Left = 105
    Top = 39
    Width = 102
    Height = 21
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 26
    Text = '100'
    OnChange = edtDisplayPosChange
  end
end
