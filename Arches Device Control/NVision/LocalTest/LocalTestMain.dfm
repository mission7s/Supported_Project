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
  object Label7: TLabel
    Left = 65
    Top = 188
    Width = 37
    Height = 15
    Caption = 'Source'
  end
  object Label5: TLabel
    Left = 41
    Top = 217
    Width = 61
    Height = 15
    Caption = 'Destination'
  end
  object Label6: TLabel
    Left = 74
    Top = 159
    Width = 27
    Height = 15
    Caption = 'Level'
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
    Top = 184
    Width = 89
    Height = 25
    Caption = 'Take'
    TabOrder = 7
    OnClick = btnTakeClick
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 8
  end
  object cmeSource: TEdit
    Left = 108
    Top = 185
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 6
    Text = '1'
  end
  object cmeDestination: TEdit
    Left = 108
    Top = 214
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 9
    Text = '1'
  end
  object cmeLevel: TEdit
    Left = 107
    Top = 156
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 10
    Text = '1'
  end
  object btnDestinationStatus: TButton
    Left = 273
    Top = 248
    Width = 89
    Height = 25
    Caption = 'Dest Status'
    TabOrder = 11
    OnClick = btnDestinationStatusClick
  end
  object btnLockDestination: TButton
    Left = 273
    Top = 279
    Width = 89
    Height = 25
    Caption = 'Lock Dest'
    TabOrder = 12
    OnClick = btnLockDestinationClick
  end
  object btnProtectDestination: TButton
    Left = 273
    Top = 310
    Width = 89
    Height = 25
    Caption = 'Protect Dest'
    TabOrder = 13
    OnClick = btnProtectDestinationClick
  end
  object btnReleaseDestination: TButton
    Left = 273
    Top = 341
    Width = 89
    Height = 25
    Caption = 'Release Dest'
    TabOrder = 14
  end
  object btnReleaseSource: TButton
    Left = 368
    Top = 341
    Width = 89
    Height = 25
    Caption = 'Release Source'
    TabOrder = 15
    OnClick = btnReleaseSourceClick
  end
  object brnLevelConfiguration: TButton
    Left = 273
    Top = 372
    Width = 89
    Height = 25
    Caption = 'Level Config'
    TabOrder = 16
    OnClick = brnLevelConfigurationClick
  end
  object btnPlayItem: TButton
    Left = 273
    Top = 403
    Width = 89
    Height = 25
    Caption = 'Play Item'
    TabOrder = 17
    OnClick = btnPlayItemClick
  end
  object WMIconLogo1: TWMIconLogo
    ControlPort = 0
    EnableDTROnOpen = False
    LogEnabled = False
    FlushBuf = True
    DeviceID = 0
    PortNumber = 0
    Left = 288
    Top = 24
  end
end
