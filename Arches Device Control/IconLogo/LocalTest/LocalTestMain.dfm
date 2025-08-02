object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Icon Logo Control Local Test'
  ClientHeight = 550
  ClientWidth = 860
  Color = clBtnFace
  Font.Charset = ANSI_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = #47569#51008' '#44256#46357
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 15
  object Label1: TLabel
    Left = 32
    Top = 24
    Width = 69
    Height = 15
    Caption = 'Control Type'
  end
  object Label2: TLabel
    Left = 38
    Top = 50
    Width = 63
    Height = 15
    Caption = 'Port Numer'
  end
  object Label3: TLabel
    Left = 62
    Top = 76
    Width = 39
    Height = 15
    Caption = 'Host IP'
  end
  object Label4: TLabel
    Left = 50
    Top = 102
    Width = 51
    Height = 15
    Caption = 'Host Port'
  end
  object Label8: TLabel
    Left = 29
    Top = 196
    Width = 72
    Height = 15
    Caption = 'Item Number'
  end
  object Label5: TLabel
    Left = 29
    Top = 408
    Width = 72
    Height = 15
    Caption = 'Item Number'
  end
  object cbComportNum: TComboBox
    Left = 107
    Top = 45
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    Sorted = True
    TabOrder = 0
  end
  object cbControlType: TComboBox
    Left = 107
    Top = 19
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 1
  end
  object cmeHostIP: TEdit
    Left = 107
    Top = 71
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 2
  end
  object cmeHostPort: TEdit
    Left = 107
    Top = 97
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 3
  end
  object btnConnect: TButton
    Left = 273
    Top = 96
    Width = 89
    Height = 25
    Caption = 'Connect'
    TabOrder = 4
    OnClick = btnConnectClick
  end
  object btnDisconnect: TButton
    Left = 368
    Top = 96
    Width = 89
    Height = 25
    Caption = 'Disconnect'
    TabOrder = 5
    OnClick = btnDisconnectClick
  end
  object btnTake: TButton
    Left = 273
    Top = 152
    Width = 89
    Height = 25
    Caption = 'Take'
    TabOrder = 6
    OnClick = btnTakeClick
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 7
  end
  object btnQueryCurrentItem: TButton
    Left = 273
    Top = 192
    Width = 128
    Height = 25
    Caption = 'Query Current Item'
    TabOrder = 8
    OnClick = btnQueryCurrentItemClick
  end
  object btnItemInfo: TButton
    Left = 273
    Top = 223
    Width = 89
    Height = 25
    Caption = 'Item Info'
    TabOrder = 9
    OnClick = btnItemInfoClick
  end
  object btnChangeItemPlaybackParameters: TButton
    Left = 273
    Top = 254
    Width = 201
    Height = 25
    Caption = 'Change Item Playback Parameters'
    TabOrder = 10
    OnClick = btnChangeItemPlaybackParametersClick
  end
  object btnKeyerControl: TButton
    Left = 273
    Top = 285
    Width = 89
    Height = 25
    Caption = 'Keyer Control'
    TabOrder = 11
    OnClick = btnKeyerControlClick
  end
  object btnKeyerStatus: TButton
    Left = 368
    Top = 285
    Width = 89
    Height = 25
    Caption = 'Keyer Status'
    TabOrder = 12
    OnClick = btnKeyerStatusClick
  end
  object brnLevelConfiguration: TButton
    Left = 273
    Top = 404
    Width = 201
    Height = 25
    Caption = 'Change Ani Timeline Parameters'
    TabOrder = 13
    OnClick = brnLevelConfigurationClick
  end
  object btnPlayItem: TButton
    Left = 273
    Top = 435
    Width = 89
    Height = 25
    Caption = 'Play Item'
    TabOrder = 14
    OnClick = btnPlayItemClick
  end
  object edItemNumber: TEdit
    Left = 107
    Top = 193
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 15
    Text = '7'
  end
  object btnChangeKeyerMode: TButton
    Left = 273
    Top = 373
    Width = 201
    Height = 25
    Caption = 'Change Keyer Mode'
    TabOrder = 16
    OnClick = btnChangeKeyerModeClick
  end
  object edNextItemNumber: TEdit
    Left = 107
    Top = 405
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 17
    Text = '2'
  end
  object Button1: TButton
    Left = 163
    Top = 285
    Width = 89
    Height = 25
    Caption = 'Keyer Control'
    TabOrder = 18
    OnClick = Button1Click
  end
  object btnChangeTransitionAttributes: TButton
    Left = 273
    Top = 347
    Width = 201
    Height = 25
    Caption = 'Change Transition Attributes'
    TabOrder = 19
    OnClick = btnChangeTransitionAttributesClick
  end
  object btnChangeVisualKeyerAttributes: TButton
    Left = 273
    Top = 316
    Width = 201
    Height = 25
    Caption = 'Change Visual Keyer Attributes'
    TabOrder = 20
    OnClick = btnChangeVisualKeyerAttributesClick
  end
  object WMIconLogo1: TWMIconLogo
    ControlPort = 0
    ComPort = 1
    EnableDTROnOpen = False
    LogEnabled = False
    FlushBuf = True
    DeviceID = 0
    Left = 288
    Top = 24
  end
end
