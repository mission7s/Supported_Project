unit UnitTestApp;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, WMTools, WMUtils, DirectShow9, ActiveX,
  Vcl.StdCtrls;

const
  CLSID_AlphaRenderer: TGUID = '{B52DF735-551E-49F3-AC74-CE4712976758}';

type
  TForm26 = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
  private
    { Private declarations }
    FFilterGraph: TWMFilterGraph;

    FAlphaRenderer: IBaseFilter;
  public
    { Public declarations }
    function RenderFile(AFileName: String): HRESULT;
  end;

var
  Form26: TForm26;

implementation

{$R *.dfm}

procedure TForm26.Button1Click(Sender: TObject);
begin
  RenderFile('D:\User Data\Projects\2013\Supported Project\Audio Play Control Interface\Win32\Debug\63097.wmv');
  FFilterGraph.Play;
end;

procedure TForm26.Button2Click(Sender: TObject);
begin
  FFilterGraph.Stop;
  FFilterGraph.ClearGraph;
  FFilterGraph.Active := False;
end;

procedure TForm26.Button3Click(Sender: TObject);
begin
  FFilterGraph.Pause;
end;

procedure TForm26.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FFilterGraph.Stop;
  FFilterGraph.ClearGraph;
  FFilterGraph.Active := False;
end;

procedure TForm26.FormCreate(Sender: TObject);
var
  HR: HResult;
begin
  FFilterGraph := TWMFilterGraph.Create(Application);
  FFilterGraph.Mode := fgmNormal;
  FFilterGraph.GraphEdit := True;
  FFilterGraph.Active := True;

  HR := CoCreateInstance(CLSID_AlphaRenderer, nil, CLSCTX_INPROC, IID_IBaseFilter, FAlphaRenderer);
  if Failed(HR) then exit;

  HR := FFilterGraph.FilterGraph.AddFilter(FAlphaRenderer, 'FAlphaRenderer');
  if Failed(HR) then exit;
end;

function TForm26.RenderFile(AFileName: String): HRESULT;
var
  SourceFilter: IBaseFilter;
  SourceOutPin: IPin;

  InfinteFilter: IBaseFilter;
  InfinteInPin, InfinteOutPin: IPin;

  VUMeterDecoderInPin, VUMeterDecoderOutPin: IPin;
  VUMeterRendererInPin: IPin;
  AudioRenderInPin: IPin;
begin
  try
    // Source Filter
    Result := FFilterGraph.FilterGraph.AddSourceFilter(StringToOleStr(AFileName), 'Source Filter', SourceFilter);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(SourceFilter, PINDIR_OUTPUT, MEDIATYPE_Video, SourceOutPin);
    if Failed(Result) then exit;

    Result := FindPinOnFilter(FAlphaRenderer, PINDIR_INPUT, VUMeterDecoderInPin);
    if Failed(Result) then exit;

    Result := FFilterGraph.FilterGraph.Connect(SourceOutPin, VUMeterDecoderInPin);
    if Failed(Result) then exit;

  finally
    SourceFilter := nil;
    SourceOutPin := nil;

    InfinteFilter := nil;
    InfinteInPin  := nil;
    InfinteOutPin := nil;

    VUMeterDecoderInPin  := nil;
    VUMeterDecoderOutPin := nil;

    VUMeterRendererInPin := nil;

    AudioRenderInPin := nil;
  end;
end;

end.
