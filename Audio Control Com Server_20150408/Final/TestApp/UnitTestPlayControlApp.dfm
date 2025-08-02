object frmTestPlayControlApp: TfrmTestPlayControlApp
  Left = 0
  Top = 0
  Caption = 'Test Audio Play Control Interface'
  ClientHeight = 492
  ClientWidth = 629
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  StyleElements = []
  OnCreate = FormCreate
  DesignSize = (
    629
    492)
  PixelsPerInch = 96
  TextHeight = 13
  object Label1: TLabel
    Left = 48
    Top = 44
    Width = 46
    Height = 13
    Caption = 'File Name'
  end
  object Label2: TLabel
    Left = 54
    Top = 68
    Width = 40
    Height = 13
    Caption = 'Start TC'
  end
  object Label3: TLabel
    Left = 16
    Top = 16
    Width = 75
    Height = 13
    Caption = 'Audio Renderer'
  end
  object Label4: TLabel
    Left = 397
    Top = 16
    Width = 55
    Height = 13
    Caption = 'Meter Type'
  end
  object Label5: TLabel
    Left = 422
    Top = 44
    Width = 30
    Height = 13
    Caption = 'Period'
  end
  object edtFileName: TEdit
    Left = 98
    Top = 40
    Width = 271
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 1
    Text = '650007F03_1_12-R1-01-228.wav'
  end
  object btnPlayCue: TButton
    Left = 16
    Top = 112
    Width = 75
    Height = 25
    Caption = 'Play Cue'
    TabOrder = 3
    OnClick = btnPlayCueClick
  end
  object btnPlay: TButton
    Left = 16
    Top = 144
    Width = 75
    Height = 25
    Caption = 'Play'
    TabOrder = 6
    OnClick = btnPlayClick
  end
  object btnPlayCueWithStartTC: TButton
    Left = 96
    Top = 112
    Width = 137
    Height = 25
    Caption = 'Play Cue With Start TC'
    TabOrder = 4
    OnClick = btnPlayCueWithStartTCClick
  end
  object edtStartTC: TEdit
    Left = 98
    Top = 64
    Width = 79
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 2
    Text = '00:00:10.000'
  end
  object btnPause: TButton
    Left = 96
    Top = 144
    Width = 75
    Height = 25
    Caption = 'Pause'
    TabOrder = 7
    OnClick = btnPauseClick
  end
  object btnStop: TButton
    Left = 177
    Top = 145
    Width = 75
    Height = 25
    Caption = 'Stop'
    TabOrder = 8
    OnClick = btnStopClick
  end
  object btnGetDuration: TButton
    Left = 16
    Top = 176
    Width = 75
    Height = 25
    Caption = 'Get Duration'
    TabOrder = 9
    OnClick = btnGetDurationClick
  end
  object btnSetPosition: TButton
    Left = 104
    Top = 208
    Width = 75
    Height = 25
    Caption = 'Set Position'
    TabOrder = 11
    OnClick = btnSetPositionClick
  end
  object edtSetPosition: TEdit
    Left = 17
    Top = 210
    Width = 79
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 12
  end
  object mmDesc: TMemo
    Left = 16
    Top = 248
    Width = 600
    Height = 227
    Anchors = [akLeft, akTop, akRight, akBottom]
    ImeName = 'Microsoft IME 2010'
    TabOrder = 13
  end
  object btnGetPosition: TButton
    Left = 96
    Top = 176
    Width = 75
    Height = 25
    Caption = 'Get Position'
    TabOrder = 10
    OnClick = btnGetPositionClick
  end
  object btnPlayCueWithMuteTC: TButton
    Left = 240
    Top = 112
    Width = 137
    Height = 25
    Caption = 'Play Cue With Mute TC'
    TabOrder = 5
    OnClick = btnPlayCueWithMuteTCClick
  end
  object WMVUMeter1: TWMVUMeter
    Left = 552
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter2: TWMVUMeter
    Left = 560
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter3: TWMVUMeter
    Left = 568
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter4: TWMVUMeter
    Left = 576
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter5: TWMVUMeter
    Left = 584
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter6: TWMVUMeter
    Left = 592
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter7: TWMVUMeter
    Left = 600
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object WMVUMeter8: TWMVUMeter
    Left = 608
    Top = 3
    Width = 8
    Height = 240
    Anchors = [akTop, akRight]
    BevelStyle = bvLowered
    BevelWidth = 1
    GreenColor = clLime
    Greens = 44
    GreenMax = 38
    GreenBack = clGray
    YellowColor = clYellow
    Yellows = 8
    YellowMax = 6
    YellowBack = clGray
    RedColor = clRed
    Reds = 8
    RedMax = 6
    RedBack = clGray
    ShowJustOne = False
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
  end
  object cbAudioRenderer: TComboBox
    Left = 98
    Top = 12
    Width = 271
    Height = 21
    Style = csDropDownList
    ImeName = 'Microsoft IME 2010'
    TabOrder = 0
    OnChange = cbAudioRendererChange
  end
  object cbMeterType: TComboBox
    Left = 458
    Top = 13
    Width = 87
    Height = 21
    Style = csDropDownList
    ImeName = 'Microsoft IME 2010'
    TabOrder = 14
    OnClick = cbMeterTypeClick
  end
  object edtPeriod: TEdit
    Left = 458
    Top = 40
    Width = 47
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 15
    Text = '0.2'
  end
  object btnApplyPeriod: TButton
    Left = 511
    Top = 38
    Width = 35
    Height = 25
    Caption = 'Apply'
    TabOrder = 24
    OnClick = btnApplyPeriodClick
  end
  object ProgressBar1: TProgressBar
    Left = 383
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 25
  end
  object ProgressBar2: TProgressBar
    Left = 391
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 26
  end
  object ProgressBar3: TProgressBar
    Left = 399
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 27
  end
  object ProgressBar4: TProgressBar
    Left = 407
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 28
  end
  object ProgressBar5: TProgressBar
    Left = 415
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 29
  end
  object ProgressBar6: TProgressBar
    Left = 423
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 30
  end
  object ProgressBar7: TProgressBar
    Left = 431
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 31
  end
  object ProgressBar8: TProgressBar
    Left = 439
    Top = 8
    Width = 9
    Height = 226
    Orientation = pbVertical
    TabOrder = 32
  end
end
