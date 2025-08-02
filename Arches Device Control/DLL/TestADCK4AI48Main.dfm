object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Form1'
  ClientHeight = 612
  ClientWidth = 936
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = #47569#51008' '#44256#46357
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  DesignSize = (
    936
    612)
  PixelsPerInch = 96
  TextHeight = 15
  object Label6: TLabel
    Left = 14
    Top = 147
    Width = 88
    Height = 15
    Caption = 'Select Device ID'
  end
  object Label2: TLabel
    Left = 38
    Top = 49
    Width = 63
    Height = 15
    Caption = 'Port Numer'
  end
  object Label5: TLabel
    Left = 30
    Top = 79
    Width = 72
    Height = 15
    Caption = 'Device Name'
  end
  object Label3: TLabel
    Left = 54
    Top = 210
    Width = 46
    Height = 15
    Caption = 'Out Port'
  end
  object Label4: TLabel
    Left = 61
    Top = 239
    Width = 36
    Height = 15
    Caption = 'In Port'
  end
  object Label1: TLabel
    Left = 28
    Top = 315
    Width = 75
    Height = 15
    Caption = 'Manual Mode'
  end
  object cbComportNum: TComboBox
    Left = 107
    Top = 45
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 0
  end
  object cmeDeviceName: TEdit
    Left = 107
    Top = 75
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 1
  end
  object btnAddDevice: TButton
    Left = 272
    Top = 75
    Width = 89
    Height = 25
    Caption = 'Add Device'
    TabOrder = 2
    OnClick = btnAddDeviceClick
  end
  object btnDeleteDevice: TButton
    Left = 368
    Top = 75
    Width = 89
    Height = 25
    Caption = 'Delete Device'
    TabOrder = 3
    OnClick = btnDeleteDeviceClick
  end
  object btnDeviceCount: TButton
    Left = 368
    Top = 106
    Width = 89
    Height = 25
    Caption = 'Device Count'
    TabOrder = 4
    OnClick = btnDeviceCountClick
  end
  object btnGetDeviceID: TButton
    Left = 273
    Top = 106
    Width = 89
    Height = 25
    Caption = 'Get Device ID'
    TabOrder = 5
    OnClick = btnGetDeviceIDClick
  end
  object cbSelectDeviceID: TComboBox
    Left = 107
    Top = 141
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    TabOrder = 6
    OnClick = cbSelectDeviceIDClick
  end
  object btnConnect: TButton
    Left = 272
    Top = 141
    Width = 89
    Height = 25
    Caption = 'Connect'
    TabOrder = 7
    OnClick = btnConnectClick
  end
  object btnDisconnect: TButton
    Left = 368
    Top = 141
    Width = 89
    Height = 25
    Caption = 'Disconnect'
    TabOrder = 8
    OnClick = btnDisconnectClick
  end
  object mmLog: TMemo
    Left = 551
    Top = 8
    Width = 377
    Height = 596
    Anchors = [akTop, akRight, akBottom]
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 9
  end
  object edOutPort: TEdit
    Left = 107
    Top = 207
    Width = 79
    Height = 23
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 10
    Text = '1'
  end
  object edInPort: TEdit
    Left = 107
    Top = 236
    Width = 79
    Height = 23
    ImeName = 'Microsoft IME 2010'
    NumbersOnly = True
    TabOrder = 11
    Text = '1'
  end
  object cbManualMode: TComboBox
    Left = 107
    Top = 312
    Width = 145
    Height = 23
    Style = csDropDownList
    ImeName = #54620#44397#50612' '#51077#47141' '#49884#49828#53596' (IME 2000)'
    Sorted = True
    TabOrder = 12
  end
  object btnSetManualMode: TButton
    Left = 258
    Top = 310
    Width = 119
    Height = 25
    Caption = 'Set Manual Mode'
    TabOrder = 13
    OnClick = btnSetManualModeClick
  end
  object btnSetPort: TButton
    Left = 107
    Top = 265
    Width = 89
    Height = 25
    Caption = 'Set Port'
    TabOrder = 14
    OnClick = btnSetPortClick
  end
  object btnSystemStatus: TButton
    Left = 107
    Top = 365
    Width = 135
    Height = 25
    Caption = 'System Status'
    TabOrder = 15
    OnClick = btnSystemStatusClick
  end
  object btnPortStatus: TButton
    Left = 107
    Top = 413
    Width = 135
    Height = 25
    Caption = 'Port Status'
    TabOrder = 16
    OnClick = btnPortStatusClick
  end
  object btnAutoStatus: TButton
    Left = 107
    Top = 467
    Width = 135
    Height = 25
    Caption = 'AutoStatus'
    TabOrder = 17
    OnClick = btnAutoStatusClick
  end
end
