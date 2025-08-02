object Form1: TForm1
  Left = 424
  Top = 142
  Width = 879
  Height = 589
  Caption = 'Test Arches Device Control VDCP DLL'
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
    Top = 179
    Width = 88
    Height = 15
    Caption = 'Select Device ID'
  end
  object Label7: TLabel
    Left = 45
    Top = 228
    Width = 57
    Height = 15
    Caption = 'Louth Port'
  end
  object Label8: TLabel
    Left = 65
    Top = 307
    Width = 37
    Height = 15
    Caption = 'Clip ID'
  end
  object Label9: TLabel
    Left = 55
    Top = 334
    Width = 47
    Height = 15
    Caption = 'Duration'
  end
  object cbComportNum: TComboBox
    Left = 107
    Top = 45
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    ItemHeight = 15
    TabOrder = 1
  end
  object cbControlType: TComboBox
    Left = 107
    Top = 19
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    ItemHeight = 15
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
    TabOrder = 7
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
    Top = 173
    Width = 89
    Height = 25
    Caption = 'Connect'
    TabOrder = 8
    OnClick = btnConnectClick
  end
  object btnDisconnect: TButton
    Left = 368
    Top = 173
    Width = 89
    Height = 25
    Caption = 'Disconnect'
    TabOrder = 9
    OnClick = btnDisconnectClick
  end
  object btnOpenPort: TButton
    Left = 272
    Top = 224
    Width = 89
    Height = 25
    Caption = 'OpenPort'
    TabOrder = 10
    OnClick = btnOpenPortClick
  end
  object btnSelectPort: TButton
    Left = 272
    Top = 256
    Width = 89
    Height = 25
    Caption = 'SelectPort'
    TabOrder = 11
    OnClick = btnSelectPortClick
  end
  object btnClosePort: TButton
    Left = 368
    Top = 256
    Width = 89
    Height = 25
    Caption = 'ClosePort'
    TabOrder = 12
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
    Top = 173
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    ItemHeight = 15
    TabOrder = 6
    OnClick = cbSelectDeviceIDClick
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    TabOrder = 13
  end
  object cbVDCPPort: TComboBox
    Left = 107
    Top = 224
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    ItemHeight = 15
    TabOrder = 14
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
    Top = 303
    Width = 121
    Height = 25
    Caption = 'PlayCueWithData'
    TabOrder = 17
    OnClick = btnPlayCueWithDataClick
  end
  object btnPlay: TButton
    Left = 272
    Top = 367
    Width = 121
    Height = 25
    Caption = 'Play'
    TabOrder = 19
    OnClick = btnPlayClick
  end
  object cmeClipID: TEdit
    Left = 107
    Top = 303
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 15
  end
  object cmeDuration: TEdit
    Left = 107
    Top = 330
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    MaxLength = 11
    TabOrder = 16
    Text = '  :  :  :'
  end
  object btnStop: TButton
    Left = 272
    Top = 400
    Width = 121
    Height = 25
    Caption = 'Stop'
    TabOrder = 20
    OnClick = btnStopClick
  end
  object btnPortStateStatus: TButton
    Left = 272
    Top = 448
    Width = 121
    Height = 25
    Caption = 'PortStateStatus'
    TabOrder = 21
    OnClick = btnPortStateStatusClick
  end
  object btnCurrentTC: TButton
    Left = 272
    Top = 480
    Width = 121
    Height = 25
    Caption = 'CurrentTC'
    TabOrder = 22
    OnClick = btnCurrentTCClick
  end
  object btnPlayCue: TButton
    Left = 272
    Top = 335
    Width = 121
    Height = 25
    Caption = 'PlayCue'
    TabOrder = 18
    OnClick = btnPlayCueClick
  end
end
