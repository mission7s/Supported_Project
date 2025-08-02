object Form1: TForm1
  Left = 424
  Top = 142
  Caption = 'Test Arches Device Control NVision Router DLL'
  ClientHeight = 620
  ClientWidth = 863
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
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
    Top = 49
    Width = 63
    Height = 15
    Caption = 'Port Numer'
  end
  object Label3: TLabel
    Left = 62
    Top = 75
    Width = 39
    Height = 15
    Caption = 'Host IP'
  end
  object Label4: TLabel
    Left = 50
    Top = 100
    Width = 51
    Height = 15
    Caption = 'Host Port'
  end
  object Label5: TLabel
    Left = 30
    Top = 127
    Width = 72
    Height = 15
    Caption = 'Device Name'
  end
  object Label6: TLabel
    Left = 14
    Top = 211
    Width = 88
    Height = 15
    Caption = 'Select Device ID'
  end
  object Label7: TLabel
    Left = 65
    Top = 284
    Width = 37
    Height = 15
    Caption = 'Source'
  end
  object Label8: TLabel
    Left = 41
    Top = 313
    Width = 61
    Height = 15
    Caption = 'Destination'
  end
  object Label9: TLabel
    Left = 74
    Top = 255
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
    TabOrder = 1
  end
  object cbControlType: TComboBox
    Left = 107
    Top = 20
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 0
  end
  object btnAddDevice: TButton
    Left = 272
    Top = 123
    Width = 89
    Height = 25
    Caption = 'Add Device'
    TabOrder = 5
    OnClick = btnAddDeviceClick
  end
  object btnDeleteDevice: TButton
    Left = 368
    Top = 123
    Width = 89
    Height = 25
    Caption = 'Delete Device'
    TabOrder = 6
    OnClick = btnDeleteDeviceClick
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
    Left = 272
    Top = 205
    Width = 89
    Height = 25
    Caption = 'Connect'
    TabOrder = 10
    OnClick = btnConnectClick
  end
  object btnDisconnect: TButton
    Left = 368
    Top = 205
    Width = 89
    Height = 25
    Caption = 'Disconnect'
    TabOrder = 11
    OnClick = btnDisconnectClick
  end
  object cmeDeviceName: TEdit
    Left = 107
    Top = 123
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 4
  end
  object cbSelectDeviceID: TComboBox
    Left = 107
    Top = 205
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 9
    OnClick = cbSelectDeviceIDClick
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 12
  end
  object btnGetDeviceID: TButton
    Left = 273
    Top = 154
    Width = 89
    Height = 25
    Caption = 'Get Device ID'
    TabOrder = 7
    OnClick = btnGetDeviceIDClick
  end
  object btnDeviceCount: TButton
    Left = 368
    Top = 154
    Width = 89
    Height = 25
    Caption = 'Device Count'
    TabOrder = 8
    OnClick = btnDeviceCountClick
  end
  object btnTake: TButton
    Left = 273
    Top = 280
    Width = 89
    Height = 25
    Caption = 'Take'
    TabOrder = 13
    OnClick = btnTakeClick
  end
  object cmeSource: TEdit
    Left = 108
    Top = 281
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 14
    Text = '1'
  end
  object cmeDestination: TEdit
    Left = 108
    Top = 310
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 15
    Text = '1'
  end
  object cmeLevel: TEdit
    Left = 107
    Top = 252
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 16
    Text = '1'
  end
  object btnDestinationStatus: TButton
    Left = 273
    Top = 344
    Width = 89
    Height = 25
    Caption = 'Dest Status'
    TabOrder = 17
    OnClick = btnDestinationStatusClick
  end
  object btnLockDestination: TButton
    Left = 273
    Top = 375
    Width = 89
    Height = 25
    Caption = 'Lock Dest'
    TabOrder = 18
    OnClick = btnLockDestinationClick
  end
  object btnProtectDestination: TButton
    Left = 273
    Top = 406
    Width = 89
    Height = 25
    Caption = 'Protect Dest'
    TabOrder = 19
    OnClick = btnProtectDestinationClick
  end
  object btnReleaseDestination: TButton
    Left = 273
    Top = 437
    Width = 89
    Height = 25
    Caption = 'Release Dest'
    TabOrder = 20
    OnClick = btnReleaseDestinationClick
  end
  object btnReleaseSource: TButton
    Left = 368
    Top = 437
    Width = 89
    Height = 25
    Caption = 'Release Source'
    TabOrder = 21
    OnClick = btnReleaseSourceClick
  end
  object brnLevelConfiguration: TButton
    Left = 273
    Top = 468
    Width = 89
    Height = 25
    Caption = 'Level Config'
    TabOrder = 22
    OnClick = brnLevelConfigurationClick
  end
end
