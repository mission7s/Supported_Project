object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'I-Store Control Local Test'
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
    Left = 53
    Top = 230
    Width = 48
    Height = 15
    Caption = 'Scene ID'
  end
  object Label8: TLabel
    Left = 78
    Top = 138
    Width = 23
    Height = 15
    Caption = 'User'
  end
  object Label11: TLabel
    Left = 51
    Top = 162
    Width = 50
    Height = 15
    Caption = 'Password'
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
  object btnRead: TButton
    Left = 272
    Top = 224
    Width = 89
    Height = 25
    Caption = 'Read'
    TabOrder = 9
    OnClick = btnReadClick
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 11
  end
  object btnErase: TButton
    Left = 273
    Top = 255
    Width = 89
    Height = 25
    Caption = 'Erase'
    TabOrder = 10
    OnClick = btnEraseClick
  end
  object cmeSceneID: TEdit
    Left = 107
    Top = 225
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 6
  end
  object cmeUser: TEdit
    Left = 107
    Top = 134
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 7
  end
  object cmePassword: TEdit
    Left = 107
    Top = 158
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 8
  end
  object btnDissolve: TButton
    Left = 273
    Top = 286
    Width = 89
    Height = 25
    Caption = 'Dissolve'
    TabOrder = 12
    OnClick = btnDissolveClick
  end
  object btnSlide: TButton
    Left = 272
    Top = 317
    Width = 89
    Height = 25
    Caption = 'Slide'
    TabOrder = 13
    OnClick = btnSlideClick
  end
  object btnVenetian: TButton
    Left = 273
    Top = 348
    Width = 89
    Height = 25
    Caption = 'Venetian'
    TabOrder = 14
    OnClick = btnVenetianClick
  end
  object btnUser: TButton
    Left = 273
    Top = 133
    Width = 89
    Height = 25
    Caption = 'User'
    TabOrder = 15
    OnClick = btnUserClick
  end
  object btnPassword: TButton
    Left = 273
    Top = 157
    Width = 89
    Height = 25
    Caption = 'Password'
    TabOrder = 16
    OnClick = btnPasswordClick
  end
  object WMIStore1: TWMIStore
    ControlPort = 0
    EnableDTROnOpen = False
    OnDataEvent = WMIStore1DataEvent
    LogEnabled = False
    DeviceID = 0
    Left = 280
    Top = 16
  end
end
