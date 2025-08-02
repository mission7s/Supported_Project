object frmTestFTP: TfrmTestFTP
  Left = 0
  Top = 0
  Caption = 'frmTestFTP'
  ClientHeight = 375
  ClientWidth = 609
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = #47569#51008' '#44256#46357
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 15
  object pnlDefault: TPanel
    Left = 0
    Top = 0
    Width = 609
    Height = 375
    Align = alClient
    TabOrder = 0
    ExplicitHeight = 367
    object Label7: TLabel
      Left = 55
      Top = 26
      Width = 50
      Height = 15
      Caption = 'Server IP:'
    end
    object Label12: TLabel
      Left = 80
      Top = 53
      Width = 25
      Height = 15
      Caption = 'Port:'
    end
    object Label10: TLabel
      Left = 53
      Top = 107
      Width = 53
      Height = 15
      Caption = 'Password:'
    end
    object Label9: TLabel
      Left = 63
      Top = 80
      Width = 42
      Height = 15
      Caption = 'User ID:'
    end
    object lblDownDstPath: TLabel
      Left = 23
      Top = 189
      Width = 83
      Height = 15
      Caption = 'Destnation File:'
      Transparent = True
    end
    object Label1: TLabel
      Left = 44
      Top = 162
      Width = 62
      Height = 15
      Caption = 'Source File:'
      Transparent = True
    end
    object spSelectDownDstPath: TSpeedButton
      Left = 565
      Top = 190
      Width = 23
      Height = 18
      Glyph.Data = {
        4E010000424D4E01000000000000760000002800000012000000120000000100
        040000000000D800000000000000000000001000000010000000000000000000
        80000080000000808000800000008000800080800000C0C0C000808080000000
        FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00666666666666
        6666660000006666666666666666660000006666666666666666660000006666
        66666666666666000000666888888888888666000000668F7F7F7F7F7F866600
        0000668FF7F7F7F7F78666000000668F7F7F7F7F7F8666000000668FF7F7F7F7
        F78666000000668F7F7F7F7F7F8666000000668FF7F7F7F7F78666000000668F
        7F7F7F7F7F8666000000668FFFFFFFFFFF86660000006687F7F7F88888666600
        000066687F7F8666666666000000666688886666666666000000666666666666
        666666000000666666666666666666000000}
      Transparent = False
    end
    object SpeedButton1: TSpeedButton
      Left = 565
      Top = 163
      Width = 23
      Height = 18
      Glyph.Data = {
        4E010000424D4E01000000000000760000002800000012000000120000000100
        040000000000D800000000000000000000001000000010000000000000000000
        80000080000000808000800000008000800080800000C0C0C000808080000000
        FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00666666666666
        6666660000006666666666666666660000006666666666666666660000006666
        66666666666666000000666888888888888666000000668F7F7F7F7F7F866600
        0000668FF7F7F7F7F78666000000668F7F7F7F7F7F8666000000668FF7F7F7F7
        F78666000000668F7F7F7F7F7F8666000000668FF7F7F7F7F78666000000668F
        7F7F7F7F7F8666000000668FFFFFFFFFFF86660000006687F7F7F88888666600
        000066687F7F8666666666000000666688886666666666000000666666666666
        666666000000666666666666666666000000}
      Transparent = False
    end
    object Label2: TLabel
      Left = 8
      Top = 295
      Width = 98
      Height = 15
      Caption = 'Transmit Progress:'
      Transparent = True
    end
    object lblStatus: TLabel
      Left = 526
      Top = 316
      Width = 33
      Height = 15
      Alignment = taRightJustify
      Caption = 'Status'
      Transparent = True
    end
    object lblSize: TLabel
      Left = 537
      Top = 332
      Width = 22
      Height = 15
      Alignment = taRightJustify
      Caption = 'Size'
      Transparent = True
    end
    object Label3: TLabel
      Left = 72
      Top = 134
      Width = 34
      Height = 15
      Caption = 'Mode:'
    end
    object lblTime: TLabel
      Left = 533
      Top = 349
      Width = 26
      Height = 15
      Alignment = taRightJustify
      Caption = 'Time'
      Transparent = True
    end
    object edtServerIP: TEdit
      Left = 112
      Top = 23
      Width = 105
      Height = 23
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clBlack
      Font.Height = -12
      Font.Name = #47569#51008' '#44256#46357
      Font.Style = []
      ImeName = 'Microsoft Korean IME 2002'
      ParentFont = False
      TabOrder = 0
      Text = '10.160.114.138'
    end
    object edtPort: TEdit
      Left = 112
      Top = 50
      Width = 105
      Height = 23
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clBlack
      Font.Height = -12
      Font.Name = #47569#51008' '#44256#46357
      Font.Style = []
      ImeName = 'Microsoft Korean IME 2002'
      MaxLength = 8
      NumbersOnly = True
      ParentFont = False
      TabOrder = 1
      Text = '2098'
    end
    object edtPassword: TEdit
      Left = 112
      Top = 104
      Width = 105
      Height = 23
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clBlack
      Font.Height = -12
      Font.Name = #47569#51008' '#44256#46357
      Font.Style = []
      ImeName = 'Microsoft Korean IME 2002'
      ParentFont = False
      TabOrder = 2
      Text = 'aaa'
    end
    object edtUserID: TEdit
      Left = 112
      Top = 77
      Width = 105
      Height = 23
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clBlack
      Font.Height = -12
      Font.Name = #47569#51008' '#44256#46357
      Font.Style = []
      ImeName = 'Microsoft Korean IME 2002'
      ParentFont = False
      TabOrder = 3
      Text = 'aaa'
    end
    object edtDownDstFile: TEdit
      Left = 112
      Top = 187
      Width = 447
      Height = 23
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clBlack
      Font.Height = -12
      Font.Name = #47569#51008' '#44256#46357
      Font.Style = []
      ImeName = #54620#44397#50612'('#54620#44544') (MS-IME98)'
      ParentFont = False
      TabOrder = 4
      Text = 'D:\TEST1.mxf'
    end
    object edtDownSrcFile: TEdit
      Left = 112
      Top = 160
      Width = 447
      Height = 23
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clBlack
      Font.Height = -12
      Font.Name = #47569#51008' '#44256#46357
      Font.Style = []
      ImeName = #54620#44397#50612'('#54620#44544') (MS-IME98)'
      ParentFont = False
      TabOrder = 5
      Text = '/MXFXD/TEST1.mxfxd'
    end
    object pbTrasnmit: TProgressBar
      Left = 112
      Top = 293
      Width = 447
      Height = 17
      TabOrder = 6
    end
    object btnStart: TButton
      Left = 403
      Top = 230
      Width = 75
      Height = 25
      Caption = 'Start'
      TabOrder = 7
      OnClick = btnStartClick
    end
    object btnCancel: TButton
      Left = 484
      Top = 230
      Width = 75
      Height = 25
      Caption = 'Cancel'
      TabOrder = 8
      OnClick = btnCancelClick
    end
    object cbMode: TComboBox
      Left = 112
      Top = 131
      Width = 145
      Height = 23
      Style = csDropDownList
      ImeName = 'Microsoft IME 2010'
      ItemIndex = 1
      TabOrder = 9
      Text = 'Passive'
      Items.Strings = (
        'Active'
        'Passive')
    end
  end
end
