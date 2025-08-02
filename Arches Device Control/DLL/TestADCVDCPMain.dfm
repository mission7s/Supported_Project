object Form1: TForm1
  Left = 424
  Top = 142
  Caption = 'Test Arches Device Control VDCP DLL'
  ClientHeight = 754
  ClientWidth = 1121
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = #47569#51008' '#44256#46357
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  DesignSize = (
    1121
    754)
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
    Left = 45
    Top = 260
    Width = 57
    Height = 15
    Caption = 'Louth Port'
  end
  object Label8: TLabel
    Left = 65
    Top = 339
    Width = 37
    Height = 15
    Caption = 'Clip ID'
  end
  object Label9: TLabel
    Left = 55
    Top = 474
    Width = 47
    Height = 15
    Caption = 'Duration'
  end
  object Label10: TLabel
    Left = 47
    Top = 506
    Width = 54
    Height = 15
    Caption = 'CurrentTC'
  end
  object Label11: TLabel
    Left = 43
    Top = 538
    Width = 58
    Height = 15
    Caption = 'Connected'
  end
  object Label12: TLabel
    Left = 11
    Top = 693
    Width = 90
    Height = 15
    Caption = 'Frames or Speed'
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
  object btnOpenPort: TButton
    Left = 272
    Top = 256
    Width = 89
    Height = 25
    Caption = 'OpenPort'
    TabOrder = 13
    OnClick = btnOpenPortClick
  end
  object btnSelectPort: TButton
    Left = 272
    Top = 288
    Width = 89
    Height = 25
    Caption = 'SelectPort'
    TabOrder = 14
    OnClick = btnSelectPortClick
  end
  object btnClosePort: TButton
    Left = 368
    Top = 288
    Width = 89
    Height = 25
    Caption = 'ClosePort'
    TabOrder = 15
    OnClick = btnClosePortClick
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
    Left = 736
    Top = 8
    Width = 377
    Height = 738
    Anchors = [akTop, akRight, akBottom]
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 26
  end
  object cbVDCPPort: TComboBox
    Left = 107
    Top = 256
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 12
    Items.Strings = (
      '0'
      '1'
      '2'
      '3'
      '4'
      '5'
      '6'
      '7'
      '8'
      '9'
      '10')
  end
  object btnPlayCueWithData: TButton
    Left = 272
    Top = 470
    Width = 121
    Height = 25
    Caption = 'PlayCueWithData'
    TabOrder = 20
    OnClick = btnPlayCueWithDataClick
  end
  object btnPlay: TButton
    Left = 272
    Top = 534
    Width = 121
    Height = 25
    Caption = 'Play'
    TabOrder = 22
    OnClick = btnPlayClick
  end
  object cmeClipID: TEdit
    Left = 107
    Top = 335
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 16
  end
  object cmeDuration: TEdit
    Left = 107
    Top = 470
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    MaxLength = 11
    TabOrder = 17
    Text = '01:00:00:00'
  end
  object btnStop: TButton
    Left = 272
    Top = 627
    Width = 121
    Height = 25
    Caption = 'Stop'
    TabOrder = 23
    OnClick = btnStopClick
  end
  object btnPortStateStatus: TButton
    Left = 544
    Top = 534
    Width = 121
    Height = 25
    Caption = 'PortStateStatus'
    TabOrder = 24
    OnClick = btnPortStateStatusClick
  end
  object btnCurrentTC: TButton
    Left = 544
    Top = 335
    Width = 121
    Height = 25
    Caption = 'CurrentTC'
    TabOrder = 25
    OnClick = btnCurrentTCClick
  end
  object btnPlayCue: TButton
    Left = 272
    Top = 502
    Width = 121
    Height = 25
    Caption = 'PlayCue'
    TabOrder = 21
    OnClick = btnPlayCueClick
  end
  object btnGetDeviceID: TButton
    Left = 272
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
  object btnIDRequest: TButton
    Left = 272
    Top = 335
    Width = 121
    Height = 25
    Caption = 'ID Request'
    TabOrder = 18
    OnClick = btnIDRequestClick
  end
  object btnIDSize: TButton
    Left = 272
    Top = 366
    Width = 121
    Height = 25
    Caption = 'ID Size'
    TabOrder = 19
    OnClick = btnIDSizeClick
  end
  object cmeCurrentTC: TEdit
    Left = 107
    Top = 503
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    MaxLength = 11
    TabOrder = 27
  end
  object cmeConnected: TEdit
    Left = 107
    Top = 535
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    MaxLength = 11
    TabOrder = 28
  end
  object btnAutoStatus: TButton
    Left = 544
    Top = 502
    Width = 121
    Height = 25
    Caption = 'AutoStatus'
    TabOrder = 29
    OnClick = btnAutoStatusClick
  end
  object btnAddDeviceSerial: TButton
    Left = 272
    Top = 91
    Width = 113
    Height = 25
    Caption = 'Add Device Serial'
    TabOrder = 30
    OnClick = btnAddDeviceSerialClick
  end
  object btnLogEnabled: TButton
    Left = 272
    Top = 19
    Width = 112
    Height = 25
    Caption = 'Log Enabled'
    TabOrder = 31
    OnClick = btnLogEnabledClick
  end
  object btnRecordCueWithData: TButton
    Left = 400
    Top = 470
    Width = 121
    Height = 25
    Caption = 'RecordCueWithData'
    TabOrder = 32
    OnClick = btnRecordCueWithDataClick
  end
  object btnRecordCue: TButton
    Left = 400
    Top = 502
    Width = 121
    Height = 25
    Caption = 'RecordCue'
    TabOrder = 33
    OnClick = btnRecordCueClick
  end
  object btnRecord: TButton
    Left = 400
    Top = 534
    Width = 121
    Height = 25
    Caption = 'Record'
    TabOrder = 34
    OnClick = btnRecordClick
  end
  object btnStill: TButton
    Left = 272
    Top = 565
    Width = 121
    Height = 25
    Caption = 'Still'
    TabOrder = 35
    OnClick = btnStillClick
  end
  object btnStep: TButton
    Left = 272
    Top = 596
    Width = 121
    Height = 25
    Caption = 'Step'
    TabOrder = 36
    OnClick = btnStepClick
  end
  object btnContinue: TButton
    Left = 272
    Top = 658
    Width = 121
    Height = 25
    Caption = 'Continue'
    TabOrder = 37
    OnClick = btnContinueClick
  end
  object btnJog: TButton
    Left = 272
    Top = 689
    Width = 121
    Height = 25
    Caption = 'Jog'
    TabOrder = 38
    OnClick = btnJogClick
  end
  object btnShuttle: TButton
    Left = 272
    Top = 720
    Width = 121
    Height = 25
    Caption = 'Shuttle'
    TabOrder = 39
    OnClick = btnShuttleClick
  end
  object cmeFramesOrSpeed: TEdit
    Left = 107
    Top = 690
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    MaxLength = 11
    TabOrder = 40
  end
  object btnIDDelete: TButton
    Left = 399
    Top = 335
    Width = 121
    Height = 25
    Caption = 'ID Delete'
    TabOrder = 41
    OnClick = btnIDDeleteClick
  end
  object btnRemainTC: TButton
    Left = 544
    Top = 366
    Width = 121
    Height = 25
    Caption = 'RemainTC'
    TabOrder = 42
    OnClick = btnRemainTCClick
  end
  object Button1: TButton
    Left = 544
    Top = 565
    Width = 121
    Height = 25
    Caption = 'Storage Time Remain'
    TabOrder = 43
    OnClick = Button1Click
  end
  object btnIDList: TButton
    Left = 272
    Top = 397
    Width = 121
    Height = 25
    Caption = 'ID List'
    TabOrder = 44
    OnClick = btnIDListClick
  end
  object btnIDNext: TButton
    Left = 272
    Top = 428
    Width = 121
    Height = 25
    Caption = 'ID Next'
    TabOrder = 45
    OnClick = btnIDNextClick
  end
  object btnIDAddsList: TButton
    Left = 399
    Top = 397
    Width = 121
    Height = 25
    Caption = 'ID Add'#39's List'
    TabOrder = 46
    OnClick = btnIDAddsListClick
  end
  object btnIDDeletedsList: TButton
    Left = 399
    Top = 428
    Width = 121
    Height = 25
    Caption = 'ID Deleted'#39's List'
    TabOrder = 47
    OnClick = btnIDDeletedsListClick
  end
end
