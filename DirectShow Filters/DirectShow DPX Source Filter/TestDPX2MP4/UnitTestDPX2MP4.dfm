object DPX2MP4: TDPX2MP4
  Left = 0
  Top = 0
  Caption = 'DPX2MP4'
  ClientHeight = 270
  ClientWidth = 856
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = #47569#51008' '#44256#46357
  Font.Style = []
  OldCreateOrder = False
  PixelsPerInch = 96
  TextHeight = 15
  object lblProgress: TLabel
    Left = 821
    Top = 138
    Width = 4
    Height = 15
    Alignment = taRightJustify
  end
  object Label1: TLabel
    Left = 52
    Top = 192
    Width = 55
    Height = 15
    Caption = 'Start Time'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = []
    ParentFont = False
  end
  object Label2: TLabel
    Left = 57
    Top = 213
    Width = 50
    Height = 15
    Caption = 'End Time'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = []
    ParentFont = False
  end
  object Label3: TLabel
    Left = 32
    Top = 234
    Width = 75
    Height = 15
    Caption = 'Progress Time'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = []
    ParentFont = False
  end
  object lblStartTime: TLabel
    Left = 128
    Top = 192
    Width = 4
    Height = 15
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = []
    ParentFont = False
  end
  object lblEndTime: TLabel
    Left = 128
    Top = 213
    Width = 4
    Height = 15
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = []
    ParentFont = False
  end
  object lblProgressTime: TLabel
    Left = 128
    Top = 234
    Width = 4
    Height = 15
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = []
    ParentFont = False
  end
  object pbProgress: TProgressBar
    Left = 32
    Top = 152
    Width = 793
    Height = 17
    TabOrder = 0
  end
  object btnSelectFile: TButton
    Left = 32
    Top = 24
    Width = 137
    Height = 25
    Caption = 'Select Input File'
    TabOrder = 1
    OnClick = btnSelectFileClick
  end
  object Button1: TButton
    Left = 32
    Top = 64
    Width = 137
    Height = 25
    Caption = 'Select Output File'
    TabOrder = 2
    OnClick = Button1Click
  end
  object edtInputFile: TEdit
    Left = 175
    Top = 25
    Width = 650
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 3
    Text = 'D:\A015C001_160316WQ.00086400.dpx'
  end
  object edtOutputFile: TEdit
    Left = 175
    Top = 65
    Width = 650
    Height = 23
    ImeName = 'Microsoft IME 2010'
    TabOrder = 4
    Text = 'D:\A015C001_160316WQ.00086400.mp4'
  end
  object btnStart: TButton
    Left = 32
    Top = 104
    Width = 137
    Height = 25
    Caption = 'Start'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = #47569#51008' '#44256#46357
    Font.Style = [fsBold]
    ParentFont = False
    TabOrder = 5
    OnClick = btnStartClick
  end
  object tmProgress: TTimer
    Enabled = False
    OnTimer = tmProgressTimer
    Left = 784
    Top = 8
  end
  object WMFilterGraph: TWMFilterGraph
    GraphEdit = True
    LinearVolume = True
    OnGraphComplete = WMFilterGraphGraphComplete
    Left = 704
    Top = 8
  end
end
