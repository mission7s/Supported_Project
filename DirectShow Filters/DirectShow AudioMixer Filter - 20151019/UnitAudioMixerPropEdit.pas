unit UnitAudioMixerPropEdit;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls,
  Vcl.Samples.Spin, Vcl.Grids, AdvObj, BaseGrid, AdvGrid, AdvCGrid, Vcl.Mask,
  AdvSpin;

type
  TfrmAudioMixerPropEdit = class(TForm)
    Label1: TLabel;
    cbMode: TComboBox;
    CheckBox1: TCheckBox;
    speDelay: TSpinEdit;
    Label2: TLabel;
    Bevel1: TBevel;
    Label3: TLabel;
    CheckBox2: TCheckBox;
    CheckBox3: TCheckBox;
    Label4: TLabel;
    ComboBox1: TComboBox;
    Bevel2: TBevel;
    Label5: TLabel;
    ComboBox2: TComboBox;
    Label6: TLabel;
    ComboBox3: TComboBox;
    Label7: TLabel;
    ComboBox4: TComboBox;
    Label8: TLabel;
    AdvColumnGrid1: TAdvColumnGrid;
    AdvSpinEdit1: TAdvSpinEdit;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  frmAudioMixerPropEdit: TfrmAudioMixerPropEdit;

implementation

{$R *.dfm}

end.
