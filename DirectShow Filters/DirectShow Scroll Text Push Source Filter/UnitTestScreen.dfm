object frmTestScreen: TfrmTestScreen
  Left = 0
  Top = 0
  Caption = 'frmTestScreen'
  ClientHeight = 600
  ClientWidth = 800
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnClose = FormClose
  OnKeyDown = FormKeyDown
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 13
  object WMVideoScreen: TWMVideoScreen
    Left = 0
    Top = 0
    Width = 800
    Height = 600
    Mode = vmVMR9
    VMROptions.Mode = vmrWindowed
    VMROptions.Preferences = [vpForceMixer, vpDoNotRenderColorKeyAndBorder]
    Color = clBlack
    Align = alClient
  end
  object WMFilterGraph: TWMFilterGraph
    GraphEdit = True
    LinearVolume = True
    Left = 56
    Top = 24
  end
end
