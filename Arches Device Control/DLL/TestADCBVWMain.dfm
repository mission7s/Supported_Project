object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Test Arches Device Control BVW DLL'
  ClientHeight = 563
  ClientWidth = 863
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
  object Label9: TLabel
    Left = 43
    Top = 269
    Width = 58
    Height = 15
    Caption = 'Cue Up TC'
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 0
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
    Top = 19
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 2
  end
  object cmeHostIP: TEdit
    Left = 107
    Top = 71
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 3
  end
  object cmeHostPort: TEdit
    Left = 107
    Top = 97
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 4
  end
  object cmeDeviceName: TEdit
    Left = 107
    Top = 123
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 5
  end
  object btnAddDevice: TButton
    Left = 272
    Top = 123
    Width = 89
    Height = 25
    Caption = 'Add Device'
    TabOrder = 6
    OnClick = btnAddDeviceClick
  end
  object btnDeleteDevice: TButton
    Left = 368
    Top = 123
    Width = 89
    Height = 25
    Caption = 'Delete Device'
    TabOrder = 7
    OnClick = btnDeleteDeviceClick
  end
  object btnGetDeviceID: TButton
    Left = 273
    Top = 154
    Width = 89
    Height = 25
    Caption = 'Get Device ID'
    TabOrder = 8
    OnClick = btnGetDeviceIDClick
  end
  object btnDeviceCount: TButton
    Left = 368
    Top = 154
    Width = 89
    Height = 25
    Caption = 'Device Count'
    TabOrder = 9
    OnClick = btnDeviceCountClick
  end
  object btnConnect: TButton
    Left = 272
    Top = 205
    Width = 89
    Height = 25
    Caption = 'Connect'
    TabOrder = 11
    OnClick = btnConnectClick
  end
  object btnDisconnect: TButton
    Left = 368
    Top = 205
    Width = 89
    Height = 25
    Caption = 'Disconnect'
    TabOrder = 12
    OnClick = btnDisconnectClick
  end
  object cbSelectDeviceID: TComboBox
    Left = 107
    Top = 205
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 10
    OnClick = cbSelectDeviceIDClick
  end
  object cmeCueUpTC: TEdit
    Left = 107
    Top = 266
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    MaxLength = 11
    TabOrder = 13
    Text = '01:00:00:00'
  end
  object btnCueUpWithData: TButton
    Left = 273
    Top = 265
    Width = 121
    Height = 25
    Caption = 'CueUpWithData'
    TabOrder = 14
    OnClick = btnCueUpWithDataClick
  end
  object btnPlay: TButton
    Left = 273
    Top = 296
    Width = 121
    Height = 25
    Caption = 'Play'
    TabOrder = 15
    OnClick = btnPlayClick
  end
  object btnStop: TButton
    Left = 273
    Top = 327
    Width = 121
    Height = 25
    Caption = 'Stop'
    TabOrder = 16
    OnClick = btnStopClick
  end
  object btnFastFoward: TButton
    Left = 273
    Top = 358
    Width = 121
    Height = 25
    Caption = 'Fast Foward'
    TabOrder = 17
    OnClick = btnFastFowardClick
  end
  object btnRewind: TButton
    Left = 272
    Top = 389
    Width = 121
    Height = 25
    Caption = 'Rewind'
    TabOrder = 18
    OnClick = btnRewindClick
  end
  object btnEject: TButton
    Left = 272
    Top = 420
    Width = 121
    Height = 25
    Caption = 'Eject'
    TabOrder = 19
    OnClick = btnEjectClick
  end
  object btnStatusSense: TButton
    Left = 273
    Top = 471
    Width = 121
    Height = 25
    Caption = 'StatusSense'
    TabOrder = 20
    OnClick = btnStatusSenseClick
  end
  object btnCurrentTC: TButton
    Left = 273
    Top = 503
    Width = 121
    Height = 25
    Caption = 'CurrentTC'
    TabOrder = 21
    OnClick = btnCurrentTCClick
  end
end
