unit UnitTestDPX2MP4;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, DirectShow9, ActiveX,
  DateUtils, WMTools, WMUtils;

const
  CLSID_DPXPushSource: TGUID = '{A8EA54D2-1968-439F-8F42-25B5B99486D6}';
  CLSID_DPXPropertyPage: TGUID = '{DBEC3F04-27FB-41C2-894D-43EA8FEECFB6}';

  IID_DPXPushSource: TGUID = '{BF790316-8431-45DF-8878-5A1A3955CDD1}';

type
  IDPXPushSource = interface(IunKnown)
  ['{BF790316-8431-45DF-8878-5A1A3955CDD1}']
    function SetIsSequence(IsSequence: LongBool): HRESULT; stdcall;
    function GetIsSequence(out IsSequence: LongBool): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
  end;

const
  CLSID_MainconceptAVCH264VideoEncoder: TGUID = '{F9D05B58-A2D6-431A-9252-1F05EA2F3364}';
  CLSID_MainConceptMP4Multiplexer: TGUID = '{0755FD77-C79A-4ED3-9E2B-8F90B1496510}';

type
  TDPX2MP4 = class(TForm)
    pbProgress: TProgressBar;
    btnSelectFile: TButton;
    Button1: TButton;
    tmProgress: TTimer;
    edtInputFile: TEdit;
    edtOutputFile: TEdit;
    lblProgress: TLabel;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    lblStartTime: TLabel;
    lblEndTime: TLabel;
    lblProgressTime: TLabel;
    btnStart: TButton;
    WMFilterGraph: TWMFilterGraph;
    procedure btnSelectFileClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure btnStartClick(Sender: TObject);
    procedure tmProgressTimer(Sender: TObject);
    procedure WMFilterGraphGraphComplete(sender: TObject; Result: HRESULT;
      Renderer: IBaseFilter);
  private
    { Private declarations }
    FStartTime: TDateTime;
    FEndTime: TDateTime;
    FProcessTime: Integer;
  public
    { Public declarations }
  end;

var
  DPX2MP4: TDPX2MP4;

implementation

{$R *.dfm}

procedure TDPX2MP4.btnSelectFileClick(Sender: TObject);
begin
  with TOpenDialog.Create(Self) do
    try
      Options := Options + [ofReadOnly, ofFileMustExist];
      DefaultExt := 'dpx';
      Filter := 'Digital Picture Exchange files (*.dpx)|*.DPX';
      if (Execute) then
      begin
        edtInputFile.Text := Files[0];
      end;
    finally
      Free;
    end;
end;

procedure TDPX2MP4.Button1Click(Sender: TObject);
begin
  with TSaveDialog.Create(Self) do
    try
      Options := Options + [ofOverwritePrompt];
      DefaultExt := 'mp4';
      Filter := 'H.264 MP4 files (*.mp4)|*.MP4';
      if (Execute) then
      begin
        edtOutputFile.Text := Files[0];
      end;
    finally
      Free;
    end;
end;

procedure TDPX2MP4.tmProgressTimer(Sender: TObject);
var
  HR: HResult;
  MediaSeeking: IMediaSeeking;
  StopPos, CurPos: Int64;
begin
  HR := WMFilterGraph.QueryInterface(IID_IMediaSeeking, MediaSeeking);
  if Failed(HR) then exit;

  if (MediaSeeking <> nil) then
  begin
    try
      HR := MediaSeeking.GetStopPosition(StopPos);
      if Failed(HR) then exit;

      HR := MediaSeeking.GetCurrentPosition(CurPos);
      if Failed(HR) then exit;

      lblProgress.Caption := Format('%f / %f', [RefTimeToSampleTime(CurPos), RefTimeToSampleTime(StopPos)]);
    finally
      MediaSeeking := nil;
    end;
  end;
end;

procedure TDPX2MP4.WMFilterGraphGraphComplete(sender: TObject; Result: HRESULT;
  Renderer: IBaseFilter);
begin
  FEndTime := Now;
  FProcessTime := SecondOf(FEndTime) - SecondOf(FStartTime);

  lblEndTime.Caption := FormatDateTime('YYYY/MM/DD hh:nn:ss', FEndTime);

  lblProgressTime.Caption := FormatDateTime('hh:nn:ss', FProcessTime / SecsPerDay);

  tmProgress.Enabled := False;
end;

procedure TDPX2MP4.btnStartClick(Sender: TObject);
var
  HR: HResult;
  DPXPushSource: IBaseFilter;
  VideoConfirm: IBaseFilter;
  VideoEncoder: IBaseFilter;
  MP4Muxer: IBaseFilter;
  FileWriter: IBaseFilter;

  InPin, OutPin: IPin;
begin
  WMFilterGraph.Active := True;

  // DPXPushSource
  HR := CoCreateInstance(CLSID_DPXPushSource, nil, CLSCTX_INPROC, IID_IBaseFilter, DPXPushSource);
  if Failed(HR) then exit;

  HR := (DPXPushSource as IDPXPushSource).SetIsSequence(True);
  if (Failed(HR)) then exit;

  HR := (DPXPushSource as IDPXPushSource).SetFrameRate(23.976);
  if (Failed(HR)) then exit;

  HR := (DPXPushSource as IFileSourceFilter).Load(StringToOleStr(edtInputFile.Text), nil);
  if (Failed(HR)) then exit;

  HR := WMFilterGraph.FilterGraph.AddFilter(DPXPushSource, 'DPXPushSource');
  if Failed(HR) then exit;

  // Video Confirming
  HR := CoCreateInstance(CLSID_GSVideoConfirming, nil, CLSCTX_INPROC, IID_IBaseFilter, VideoConfirm);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.AddFilter(VideoConfirm, 'VideoConfirming');
  if Failed(HR) then exit;

  // Mainconcept AVC H.264 Video Encoder
  HR := CoCreateInstance(CLSID_MainconceptAVCH264VideoEncoder, nil, CLSCTX_INPROC, IID_IBaseFilter, VideoEncoder);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.AddFilter(VideoEncoder, 'VideoEncoder');
  if Failed(HR) then exit;

  // Mainconcept MP4 Multiplxer
  HR := CoCreateInstance(CLSID_MainConceptMP4Multiplexer, nil, CLSCTX_INPROC, IID_IBaseFilter, MP4Muxer);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.AddFilter(MP4Muxer, 'MP4Muxer');
  if Failed(HR) then exit;

  // File Writer
  HR := CoCreateInstance(CLSID_FileWriter, nil, CLSCTX_INPROC, IID_IBaseFilter, FileWriter);
  if Failed(HR) then exit;

  HR := (FileWriter as IFileSinkFilter2).SetFileName(StringToOleStr(edtOutputFile.Text), nil);
  if Failed(HR) then exit;

  HR := (FileWriter as IFileSinkFilter2).SetMode(DWORD(AM_FILE_OVERWRITE));
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.AddFilter(FileWriter, 'FileWriter');
  if Failed(HR) then exit;

  // Filter connect
  HR := FindPinOnFilter(DPXPushSource, PINDIR_OUTPUT, OutPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(VideoConfirm, PINDIR_INPUT, InPin);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.Connect(OutPin, InPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(VideoConfirm, PINDIR_OUTPUT, OutPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(VideoEncoder, PINDIR_INPUT, InPin);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.Connect(OutPin, InPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(VideoEncoder, PINDIR_OUTPUT, OutPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(MP4Muxer, PINDIR_INPUT, InPin);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.Connect(OutPin, InPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(MP4Muxer, PINDIR_OUTPUT, OutPin);
  if Failed(HR) then exit;

  HR := FindPinOnFilter(FileWriter, PINDIR_INPUT, InPin);
  if Failed(HR) then exit;

  HR := WMFilterGraph.FilterGraph.Connect(OutPin, InPin);
  if Failed(HR) then exit;

  SaveGraphFile(WMFilterGraph.FilterGraph, 'D:\1.grf');

  FStartTime := Now;
  lblStartTime.Caption := FormatDateTime('YYYY/MM/DD hh:nn:ss', FStartTime);

  tmProgress.Enabled := True;

  WMFilterGraph.Play;
end;

end.
