object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Lyric Control Local Test'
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
    Top = 101
    Width = 51
    Height = 15
    Caption = 'Host Port'
  end
  object Label5: TLabel
    Left = 31
    Top = 364
    Width = 70
    Height = 15
    Caption = 'Macro Name'
  end
  object Label6: TLabel
    Left = 32
    Top = 156
    Width = 69
    Height = 15
    Caption = 'Frame Buffer'
  end
  object Label7: TLabel
    Left = 35
    Top = 182
    Width = 66
    Height = 15
    Caption = 'Message No'
  end
  object Label8: TLabel
    Left = 69
    Top = 209
    Width = 32
    Height = 15
    Caption = 'Data1'
  end
  object Label11: TLabel
    Left = 69
    Top = 233
    Width = 32
    Height = 15
    Caption = 'Data2'
  end
  object Label12: TLabel
    Left = 69
    Top = 257
    Width = 32
    Height = 15
    Caption = 'Data3'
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
    Left = 272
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
    Top = 253
    Width = 89
    Height = 25
    Caption = 'Read'
    TabOrder = 11
    OnClick = btnReadClick
  end
  object mmLog: TMemo
    Left = 480
    Top = 8
    Width = 377
    Height = 537
    ImeName = 'Microsoft IME 2003'
    ScrollBars = ssVertical
    TabOrder = 15
  end
  object btnExecuteMacros: TButton
    Left = 272
    Top = 359
    Width = 89
    Height = 25
    Caption = 'Execute Macros'
    TabOrder = 14
    OnClick = btnExecuteMacrosClick
  end
  object cmeMacroName: TEdit
    Left = 107
    Top = 360
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 13
  end
  object btnReadMessage: TButton
    Left = 367
    Top = 253
    Width = 89
    Height = 25
    Caption = 'Read Message'
    TabOrder = 12
    OnClick = btnReadMessageClick
  end
  object cmeFrameBuffer: TEdit
    Left = 107
    Top = 153
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 6
  end
  object cmeMessageNo: TEdit
    Left = 107
    Top = 180
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 7
  end
  object cmeData1: TEdit
    Left = 107
    Top = 206
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 8
  end
  object cmeData2: TEdit
    Left = 107
    Top = 230
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 9
  end
  object cmeData3: TEdit
    Left = 107
    Top = 254
    Width = 145
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 10
  end
  object btnEraseCLIAcute: TButton
    Left = 272
    Top = 390
    Width = 89
    Height = 25
    Caption = 'EraseCLIAcute'
    TabOrder = 16
    OnClick = btnEraseCLIAcuteClick
  end
  object btnClearFrameBuffer: TButton
    Left = 272
    Top = 421
    Width = 89
    Height = 25
    Caption = 'ClearFrameBuffer'
    TabOrder = 17
    OnClick = btnClearFrameBufferClick
  end
  object WMLyric1: TWMLyric
    ControlPort = 0
    ComPortBaudRate = br9600
    EnableDTROnOpen = False
    LogEnabled = False
    DeviceID = 0
    Left = 280
    Top = 16
  end
end
