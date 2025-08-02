unit UnitAudioMixerPropEdit;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls,
  Vcl.Samples.Spin, Vcl.Grids, AdvObj, BaseGrid, AdvGrid, AdvCGrid, Vcl.Mask,
  AdvSpin, WMBaseClass;

const
  CLSID_AudioMixerPropertyPage: TGUID = '{FDA73553-7A60-4B58-B6B0-1F753C069E98}';

type
  TfrmAudioMixerPropEdit = class(TFormPropertyPage)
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
    function OnConnect(Unknown: IUnknown): HRESULT; override;
    function OnDisconnect: HRESULT; override;
    function OnApplyChanges: HRESULT; override;
  end;

var
  frmAudioMixerPropEdit: TfrmAudioMixerPropEdit;

implementation

uses UnitAudioMixer;

{$R *.dfm}

function TfrmAudioMixerPropEdit.OnConnect(Unknown: IInterface): HRESULT;
var
  Filter: IAudioMixer;
begin
  Unknown.QueryInterface(IAudioMixer, Filter);
//  Filter.get_IPin(pin);
  result := NOERROR;
end;

function TfrmAudioMixerPropEdit.OnDisconnect: HRESULT;
begin
//  Pin := nil;
  result := NOERROR;
end;

function TfrmAudioMixerPropEdit.OnApplyChanges: HRESULT;
begin
  result := NOERROR;
end;

initialization
  TBCClassFactory.CreatePropertyPage(TfrmAudioMixerPropEdit, CLSID_AudioMixerPropertyPage);

end.
