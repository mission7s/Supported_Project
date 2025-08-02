object frmTestRecordControlApp: TfrmTestRecordControlApp
  Left = 0
  Top = 0
  Caption = 'Test Audio Control Interface'
  ClientHeight = 492
  ClientWidth = 629
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  OnShow = FormShow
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
    Left = 37
    Top = 67
    Width = 57
    Height = 13
    Caption = 'Duration TC'
  end
  object Label3: TLabel
    Left = 25
    Top = 16
    Width = 69
    Height = 13
    Caption = 'Audio Capture'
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
    Text = 'TestRecord1.wav'
  end
  object btnRecordCue: TButton
    Left = 16
    Top = 112
    Width = 75
    Height = 25
    Caption = 'Record Cue'
    TabOrder = 3
    OnClick = btnRecordCueClick
  end
  object btnRecord: TButton
    Left = 16
    Top = 144
    Width = 75
    Height = 25
    Caption = 'Record'
    TabOrder = 5
    OnClick = btnRecordClick
  end
  object btnRecordCueWithDurationTC: TButton
    Left = 96
    Top = 112
    Width = 177
    Height = 25
    Caption = 'Record Cue With Duration TC'
    TabOrder = 4
    OnClick = btnRecordCueWithDurationTCClick
  end
  object edtDurationTC: TEdit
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
    TabOrder = 6
    OnClick = btnPauseClick
  end
  object btnStop: TButton
    Left = 176
    Top = 144
    Width = 75
    Height = 25
    Caption = 'Stop'
    TabOrder = 7
    OnClick = btnStopClick
  end
  object btnGetDuration: TButton
    Left = 16
    Top = 176
    Width = 75
    Height = 25
    Caption = 'Get Duration'
    TabOrder = 8
    OnClick = btnGetDurationClick
  end
  object mmDesc: TMemo
    Left = 16
    Top = 248
    Width = 600
    Height = 227
    Anchors = [akLeft, akTop, akRight, akBottom]
    ImeName = 'Microsoft IME 2010'
    TabOrder = 10
  end
  object btnGetPosition: TButton
    Left = 96
    Top = 176
    Width = 75
    Height = 25
    Caption = 'Get Position'
    TabOrder = 9
    OnClick = btnGetPositionClick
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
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
    SepMode = True
    SepWidth = 1
    SepColor = clSilver
    Style = vusVertical
    Direction = vudLeftUp
    Position = 0
    MaxDelayDisplay = False
    MaxDelayInterval = 500
  end
  object cbAudioCapture: TComboBox
    Left = 98
    Top = 12
    Width = 271
    Height = 21
    Style = csDropDownList
    ImeName = 'Microsoft IME 2010'
    TabOrder = 0
    OnChange = cbAudioCaptureChange
  end
  object cbMeterType: TComboBox
    Left = 458
    Top = 12
    Width = 87
    Height = 21
    Style = csDropDownList
    ImeName = 'Microsoft IME 2010'
    TabOrder = 11
    OnChange = cbMeterTypeChange
  end
  object edtPeriod: TEdit
    Left = 458
    Top = 40
    Width = 47
    Height = 21
    ImeName = 'Microsoft IME 2010'
    TabOrder = 12
    Text = '0.2'
  end
  object btnApplyPeriod: TButton
    Left = 511
    Top = 38
    Width = 35
    Height = 25
    Caption = 'Apply'
    TabOrder = 21
    OnClick = btnApplyPeriodClick
  end
end
