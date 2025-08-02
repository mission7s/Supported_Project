object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Test Arches Device Control I-Store DLL'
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
  object Label9: TLabel
    Left = 30
    Top = 127
    Width = 72
    Height = 15
    Caption = 'Device Name'
  end
  object Label10: TLabel
    Left = 14
    Top = 211
    Width = 88
    Height = 15
    Caption = 'Select Device ID'
  end
  object Label7: TLabel
    Left = 53
    Top = 363
    Width = 48
    Height = 15
    Caption = 'Scene ID'
  end
  object Label8: TLabel
    Left = 78
    Top = 271
    Width = 23
    Height = 15
    Caption = 'User'
  end
  object Label11: TLabel
    Left = 51
    Top = 295
    Width = 50
    Height = 15
    Caption = 'Password'
  end
  object Label5: TLabel
    Left = 18
    Top = 519
    Width = 84
    Height = 15
    Caption = 'User Command'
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
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 12
  end
  object cmeDeviceName: TEdit
    Left = 107
    Top = 123
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 4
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
  object cmeSceneID: TEdit
    Left = 107
    Top = 358
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 13
  end
  object cmeUser: TEdit
    Left = 107
    Top = 267
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 14
  end
  object cmePassword: TEdit
    Left = 107
    Top = 291
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 15
  end
  object btnRead: TButton
    Left = 272
    Top = 357
    Width = 89
    Height = 25
    Caption = 'Read'
    TabOrder = 16
    OnClick = btnReadClick
  end
  object btnErase: TButton
    Left = 273
    Top = 388
    Width = 89
    Height = 25
    Caption = 'Erase'
    TabOrder = 17
    OnClick = btnEraseClick
  end
  object btnDissolve: TButton
    Left = 273
    Top = 419
    Width = 89
    Height = 25
    Caption = 'Dissolve'
    TabOrder = 18
    OnClick = btnDissolveClick
  end
  object btnSlide: TButton
    Left = 272
    Top = 450
    Width = 89
    Height = 25
    Caption = 'Slide'
    TabOrder = 19
    OnClick = btnSlideClick
  end
  object btnVenetian: TButton
    Left = 273
    Top = 481
    Width = 89
    Height = 25
    Caption = 'Venetian'
    TabOrder = 20
    OnClick = btnVenetianClick
  end
  object btnUser: TButton
    Left = 273
    Top = 266
    Width = 89
    Height = 25
    Caption = 'User'
    TabOrder = 21
    OnClick = btnUserClick
  end
  object btnPassword: TButton
    Left = 273
    Top = 290
    Width = 89
    Height = 25
    Caption = 'Password'
    TabOrder = 22
    OnClick = btnPasswordClick
  end
  object cmeUserCommand: TEdit
    Left = 107
    Top = 514
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 23
  end
  object btnUserCommand: TButton
    Left = 273
    Top = 513
    Width = 89
    Height = 25
    Caption = 'User Command'
    TabOrder = 24
    OnClick = btnUserCommandClick
  end
end
