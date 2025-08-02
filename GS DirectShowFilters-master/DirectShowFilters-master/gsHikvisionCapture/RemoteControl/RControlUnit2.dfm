object Form2: TForm2
  Left = 229
  Top = 212
  Width = 545
  Height = 309
  Caption = 'Form2'
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  DesignSize = (
    537
    280)
  PixelsPerInch = 96
  TextHeight = 13
  object Label1: TLabel
    Left = 115
    Top = 192
    Width = 93
    Height = 13
    Alignment = taRightJustify
    Caption = 'BitrateControlMode:'
  end
  object Label2: TLabel
    Left = 100
    Top = 216
    Width = 108
    Height = 13
    Alignment = taRightJustify
    Caption = 'EncoderPictureFormat:'
  end
  object LabeledEdit1: TLabeledEdit
    Left = 96
    Top = 8
    Width = 49
    Height = 21
    EditLabel.Width = 77
    EditLabel.Height = 13
    EditLabel.Caption = 'Channels count:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    ReadOnly = True
    TabOrder = 0
  end
  object LabeledEdit2: TLabeledEdit
    Left = 96
    Top = 32
    Width = 49
    Height = 21
    EditLabel.Width = 42
    EditLabel.Height = 13
    EditLabel.Caption = 'Channel:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 1
  end
  object Button1: TButton
    Left = 368
    Top = 247
    Width = 75
    Height = 25
    Anchors = [akRight, akBottom]
    Caption = 'OK'
    Default = True
    ModalResult = 1
    TabOrder = 2
  end
  object Button2: TButton
    Left = 456
    Top = 247
    Width = 75
    Height = 25
    Anchors = [akRight, akBottom]
    Caption = 'Cancel'
    ModalResult = 2
    TabOrder = 3
  end
  object LabeledEdit3: TLabeledEdit
    Left = 96
    Top = 56
    Width = 49
    Height = 21
    EditLabel.Width = 59
    EditLabel.Height = 13
    EditLabel.Caption = 'OSD Visible:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 4
  end
  object LabeledEdit4: TLabeledEdit
    Left = 96
    Top = 80
    Width = 49
    Height = 21
    EditLabel.Width = 36
    EditLabel.Height = 13
    EditLabel.Caption = 'OSD X:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 5
  end
  object LabeledEdit5: TLabeledEdit
    Left = 96
    Top = 104
    Width = 49
    Height = 21
    EditLabel.Width = 36
    EditLabel.Height = 13
    EditLabel.Caption = 'OSD Y:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 6
  end
  object LabeledEdit6: TLabeledEdit
    Left = 96
    Top = 128
    Width = 49
    Height = 21
    EditLabel.Width = 77
    EditLabel.Height = 13
    EditLabel.Caption = 'OSD brightness:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 7
  end
  object LabeledEdit7: TLabeledEdit
    Left = 256
    Top = 8
    Width = 49
    Height = 21
    EditLabel.Width = 54
    EditLabel.Height = 13
    EditLabel.Caption = 'I Quantizer:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 8
  end
  object LabeledEdit8: TLabeledEdit
    Left = 256
    Top = 32
    Width = 49
    Height = 21
    EditLabel.Width = 58
    EditLabel.Height = 13
    EditLabel.Caption = 'P Quantizer:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 9
  end
  object LabeledEdit9: TLabeledEdit
    Left = 256
    Top = 56
    Width = 49
    Height = 21
    EditLabel.Width = 58
    EditLabel.Height = 13
    EditLabel.Caption = 'B Quantizer:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 10
  end
  object LabeledEdit10: TLabeledEdit
    Left = 96
    Top = 152
    Width = 49
    Height = 21
    EditLabel.Width = 55
    EditLabel.Height = 13
    EditLabel.Caption = 'Max bitrate:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 11
  end
  object LabeledEdit11: TLabeledEdit
    Left = 256
    Top = 80
    Width = 49
    Height = 21
    EditLabel.Width = 89
    EditLabel.Height = 13
    EditLabel.Caption = 'Keyframe intervals:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 12
  end
  object LabeledEdit12: TLabeledEdit
    Left = 256
    Top = 104
    Width = 49
    Height = 21
    EditLabel.Width = 44
    EditLabel.Height = 13
    EditLabel.Caption = 'B frames:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 13
  end
  object LabeledEdit13: TLabeledEdit
    Left = 256
    Top = 128
    Width = 49
    Height = 21
    EditLabel.Width = 44
    EditLabel.Height = 13
    EditLabel.Caption = 'P frames:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 14
  end
  object LabeledEdit14: TLabeledEdit
    Left = 256
    Top = 152
    Width = 49
    Height = 21
    EditLabel.Width = 50
    EditLabel.Height = 13
    EditLabel.Caption = 'Framerate:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 15
  end
  object LabeledEdit15: TLabeledEdit
    Left = 392
    Top = 8
    Width = 49
    Height = 21
    EditLabel.Width = 52
    EditLabel.Height = 13
    EditLabel.Caption = 'Brightness:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 16
  end
  object LabeledEdit16: TLabeledEdit
    Left = 392
    Top = 32
    Width = 49
    Height = 21
    EditLabel.Width = 42
    EditLabel.Height = 13
    EditLabel.Caption = 'Contrast:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 17
  end
  object LabeledEdit17: TLabeledEdit
    Left = 392
    Top = 56
    Width = 49
    Height = 21
    EditLabel.Width = 51
    EditLabel.Height = 13
    EditLabel.Caption = 'Saturation:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 18
  end
  object LabeledEdit18: TLabeledEdit
    Left = 392
    Top = 80
    Width = 49
    Height = 21
    EditLabel.Width = 23
    EditLabel.Height = 13
    EditLabel.Caption = 'Hue:'
    LabelPosition = lpLeft
    LabelSpacing = 3
    TabOrder = 19
  end
  object ComboBox1: TComboBox
    Left = 216
    Top = 192
    Width = 89
    Height = 21
    Style = csDropDownList
    ItemHeight = 13
    TabOrder = 20
    Items.Strings = (
      'CBR'
      'VBR')
  end
  object ComboBox2: TComboBox
    Left = 216
    Top = 216
    Width = 89
    Height = 21
    Style = csDropDownList
    ItemHeight = 13
    TabOrder = 21
    Items.Strings = (
      'CIF'
      'QCIF'
      '2CIF'
      '4CIF'
      'QQCIF'
      'CIFQCIF'
      'CIFQQCIF'
      'DCIF'
      'VGA')
  end
end
