unit UnitVUMeterPropEdit;

interface

uses
  WMBaseClass, Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Winapi.CommCtrl, Winapi.ActiveX, System.Math, WMTools, UnitVUMeter;

const
  CLSID_GMSVUMeterDecoderProp: TGUID = '{013CF328-5D33-427E-947B-05F40F72FF7A}';
  CLSID_GMSVUMeterRendererProp: TGUID = '{4F27D5E6-097F-47AB-B379-B513357ECEEC}';

  IDD_DECODER         = 101;
  IDC_EDIT_PERIOD     = 30000;

  IDD_RENDERER        = 102;
  IDC_COMBO_METERTYPE = 40000;
  IDC_PROGRESS_METER1 = 40001;
  IDC_PROGRESS_METER2 = 40002;
  IDC_PROGRESS_METER3 = 40003;
  IDC_PROGRESS_METER4 = 40004;
  IDC_PROGRESS_METER5 = 40005;
  IDC_PROGRESS_METER6 = 40006;
  IDC_PROGRESS_METER7 = 40007;
  IDC_PROGRESS_METER8 = 40008;

type
  TVUMeterDecoderPropEdit = class(TBCBasePropertyPage)
  private
    { Private declarations }
    FFilterControl: IGMSVUMeterDecoder;
	  FPeriod: Double;
  public
    { Public declarations }
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IInterface); override;

    function OnConnect(Unknown: IUnknown): HRESULT; override;
    function OnDisconnect: HRESULT; override;
    function OnActivate: HRESULT; override;
    function OnDeactivate: HRESULT; override;
    function OnApplyChanges: HRESULT; override;
    function OnReceiveMessage(hwndDlg: Thandle; uMsg: Cardinal; wParam: WPARAM; lParam: LPARAM): Integer; override;
  end;

type
  TVUMeterRenderPropEdit = class(TBCBasePropertyPage)
  private
    { Private declarations }
    FFilterControl: IGMSVUMeterRenderer;
	  FMeterType: TVUMeterType;
	  FChannelsVisible: Integer;
	  FVUMeters: array [0..MAX_CHANNELS - 1] of DWORD;

	  function PaintSample(Sample: TVUMeterSample): HRESULT;
	  procedure ClearMeter;
  public
    { Public declarations }
    constructor CreateFromFactory(Factory: TBCClassFactory; const Controller: IInterface); override;

    function OnConnect(Unknown: IUnknown): HRESULT; override;
    function OnDisconnect: HRESULT; override;
    function OnActivate: HRESULT; override;
    function OnDeactivate: HRESULT; override;
    function OnApplyChanges: HRESULT; override;
    function OnReceiveMessage(hwndDlg: Thandle; uMsg: Cardinal; wParam: WPARAM; lParam: LPARAM): Integer; override;
  end;

const
  VUMeterTypeNames: array[TVUMeterType] of String =
    ('Peak', 'RMS');

implementation

{ TVUMeterDecoderPropEdit }

constructor TVUMeterDecoderPropEdit.CreateFromFactory(Factory: TBCClassFactory; const Controller: IInterface);
begin
  Create(Factory.Name, Controller, IDD_DECODER, 'VUMeter Decoder');
end;

function TVUMeterDecoderPropEdit.OnConnect(Unknown: IUnknown): HRESULT;
begin
	Result := Unknown.QueryInterface(IGMSVUMeterDecoder, FFilterControl);
  if (Failed(Result)) then
  begin
    Result := E_NOINTERFACE;
    exit;
  end;

	Result := NOERROR;
end;

function TVUMeterDecoderPropEdit.OnDisconnect: HRESULT;
begin
  // Release of Interface after setting the appropriate old effect value
  if Assigned(FFilterControl) then
    FFilterControl := nil;

  Result := NOERROR;
end;

function TVUMeterDecoderPropEdit.OnActivate: HRESULT;
begin
  Assert(FFilterControl <> nil);

	Result := FFilterControl.GetPeriod(FPeriod);
	if Failed(Result) then exit;

  SendMessage(GetDlgItem(FDialog, IDC_EDIT_PERIOD), WM_SETTEXT, 0, LParam(FloatToStr(FPeriod)));

  Result := NOERROR;
end;

function TVUMeterDecoderPropEdit.OnDeactivate: HRESULT;
begin
  Result := NOERROR;
end;

function TVUMeterDecoderPropEdit.OnApplyChanges: HRESULT;
var
  PeriodStr: PChar;
  Period: Double;
begin
  Assert(FFilterControl <> nil);

//  GetWindowText(GetDlgItem(FDialog, IDC_EDIT_PERIOD), PChar(A), 10);

  PeriodStr := CoTaskMemAlloc(255);
  try
    ZeroMemory(PeriodStr, 255);
    SendMessage(GetDlgItem(FDialog, IDC_EDIT_PERIOD), WM_GETTEXT, 255, LParam(PeriodStr));
    Period := StrToFloat(String(PeriodStr));
  finally
    CoTaskMemFree(PeriodStr);
  end;

//	if (_stscanf(sz, TEXT("%lg"), &m_Period) == 0)
//	{
//		MessageBox(m_hwnd, TEXT("Invalid Period property value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION);
//	}

  FPeriod := Period;
	Result := FFilterControl.SetPeriod(FPeriod);
  if Failed(Result) then
  begin
    MessageBox(FWindow, PChar('Cannot set Period property'), PChar('Error'), MB_OK or MB_ICONEXCLAMATION);
    exit;
  end;

  Result := NOERROR;
end;

function TVUMeterDecoderPropEdit.OnReceiveMessage(hwndDlg: Thandle; uMsg: Cardinal; wParam: WPARAM; lParam: LPARAM): Integer;
var
  HR: HRESULT;
begin
  case uMsg of
		WM_COMMAND:
    begin
			if (HiWord(wParam) = EN_CHANGE) and (LoWord(wParam) = IDC_EDIT_PERIOD) then
      begin
        if GetDlgItem(FDialog, IDC_EDIT_PERIOD) = GetFocus() then
        begin
          SetPageDirty;
          Result := 1;
          exit;
        end;
      end;
		end;
  end;

  Result := inherited OnReceiveMessage(hwndDlg, uMsg, wParam, lParam);
end;

{ TVUMeterRenderPropEdit }

function TVUMeterRenderPropEdit.PaintSample(Sample: TVUMeterSample): HRESULT;
var
  I: Integer;
  Scale: Double;
  Pos: Integer;
begin
  if FChannelsVisible <> Sample.Count then
  begin
    for I := Low(FVUMeters) to High(FVUMeters) do
    begin
      if I < Sample.Count + Low(FVUMeters) then
			  ShowWindow(GetDlgItem(FDialog, FVUMeters[I - Low(FVUMeters)]), SW_SHOW)
      else
			  ShowWindow(GetDlgItem(FDialog, FVUMeters[I - Low(FVUMeters)]), SW_HIDE);
    end;
		FChannelsVisible := Sample.Count;
  end;


	Scale := Sample.FullScaleDB / 2;
  for I := Low(FVUMeters) to High(FVUMeters) do
  begin
    case FMeterType of
      vmPeak: Pos := Trunc((Scale + Sample.PeakLevelDB[I - Low(FVUMeters)]) * 100 / Scale);
      vmRMS: Pos := Trunc((Scale + Sample.RMSLevelDB[I - Low(FVUMeters)]) * 100 / Scale);
      else Pos := 0;
    end;
		SendMessage(GetDlgItem(FDialog, FVUMeters[I - Low(FVUMeters)]), PBM_SETPOS, Pos, 0);

    //if (pSample->IsClipped[c])
    //{
    //	m_ClipBars[c]->MaxValue = 3. / GetLength();
    //	m_ClipBars[c]->Position = 0;
    //}
    //else if (m_ClipBars[c]->Position < m_ClipBars[c]->MaxValue)
    //{
    //	m_ClipBars[c]->Position ++;
    //}
  end;

	Result := NOERROR;
end;

procedure TVUMeterRenderPropEdit.ClearMeter;
var
  I: Integer;
  Sample: TVUMeterSample;
begin
	ZeroMemory(@Sample, SizeOf(Sample));
	Sample.FullScale   := 0;
	Sample.FullScaleDB := 10;
	Sample.Count := FChannelsVisible;

  for I := Low(FVUMeters) to High(FVUMeters) do
  begin
    Sample.PeakLevel[I - Low(FVUMeters)]   := -Sample.FullScale;
    Sample.PeakLevelDB[I - Low(FVUMeters)] := -Sample.FullScaleDB;

    Sample.RMSLevel[I - Low(FVUMeters)]    := -Sample.FullScale;
    Sample.RMSLevelDB[I - Low(FVUMeters)]  := -Sample.FullScaleDB;
  end;

	PaintSample(Sample);
end;

constructor TVUMeterRenderPropEdit.CreateFromFactory(Factory: TBCClassFactory; const Controller: IInterface);
begin
  Create(Factory.Name, Controller, IDD_RENDERER, 'VUMeter Renderer');
end;

function TVUMeterRenderPropEdit.OnConnect(Unknown: IUnknown): HRESULT;
begin
	Result := Unknown.QueryInterface(IGMSVUMeterRenderer, FFilterControl);
  if (Failed(Result)) then
  begin
    Result := E_NOINTERFACE;
    exit;
  end;

	FChannelsVisible := 8;
	FMeterType := VmPeak;

	Result := NOERROR;
end;

function TVUMeterRenderPropEdit.OnDisconnect: HRESULT;
begin
  // Release of Interface after setting the appropriate old effect value
  if Assigned(FFilterControl) then
    FFilterControl := nil;

  Result := NOERROR;
end;

function TVUMeterRenderPropEdit.OnActivate: HRESULT;
var
  I: Integer;
begin
  Assert(FFilterControl <> nil);

	Result := FFilterControl.RegisterWinMessage(FDialog, WM_USER + 1);
	if Failed(Result) then exit;

  FVUMeters[0] := IDC_PROGRESS_METER1;
  FVUMeters[1] := IDC_PROGRESS_METER2;
  FVUMeters[2] := IDC_PROGRESS_METER3;
  FVUMeters[3] := IDC_PROGRESS_METER4;
  FVUMeters[4] := IDC_PROGRESS_METER5;
  FVUMeters[5] := IDC_PROGRESS_METER6;
  FVUMeters[6] := IDC_PROGRESS_METER7;
  FVUMeters[7] := IDC_PROGRESS_METER8;

//	SendMessage(GetDlgItem(FDialog, IDC_PROGRESS_METERTYPE), CB_SETDROPPEDWIDTH, 200, 0);
//	SendMessage(GetDlgItem(FDialog, IDC_PROGRESS_METERTYPE), CB_SETITEMHEIGHT, 13, 13);
//	SendMessage(GetDlgItem(FDialog, IDC_PROGRESS_METERTYPE), CB_SETMINVISIBLE, 100, 0);

//	SendMessage(GetDlgItem(FDialog, IDC_PROGRESS_METERTYPE), CB_SETITEMDATA, 0, LParam(vmPeak));
//	SendMessage(GetDlgItem(FDialog, IDC_PROGRESS_METERTYPE), CB_SETITEMDATA, 1, LParam(vmRMS));

	SendMessage(GetDlgItem(FDialog, IDC_COMBO_METERTYPE), CB_ADDSTRING, Integer(vmPeak), LParam(VUMeterTypeNames[vmPeak]));
	SendMessage(GetDlgItem(FDialog, IDC_COMBO_METERTYPE), CB_ADDSTRING, Integer(vmRMS), LParam(VUMeterTypeNames[vmRMS]));

	SendMessage(GetDlgItem(FDialog, IDC_COMBO_METERTYPE), CB_SETCURSEL, Integer(FMeterType), 0);

  for I := Low(FVUMeters) to High(FVUMeters) do
  begin
		SendMessage(GetDlgItem(FDialog, FVUMeters[I - Low(FVUMeters)]), PBM_SETRANGE, 0, LParam(MAKELPARAM (0, 100)));
		SendMessage(GetDlgItem(FDialog, FVUMeters[I - Low(FVUMeters)]), PBM_SETBARCOLOR, 0, RGB(0, $d0, 0));
		SendMessage(GetDlgItem(FDialog, FVUMeters[I - Low(FVUMeters)]), PBM_SETBKCOLOR, 0, RGB(0, $30, 0));
  end;

  Result := NOERROR;
end;

function TVUMeterRenderPropEdit.OnDeactivate: HRESULT;
begin
	FFilterControl.UnregisterWinMessage(FDialog, WM_USER + 1);
  Result := NOERROR;
end;

function TVUMeterRenderPropEdit.OnApplyChanges: HRESULT;
begin
  Result := NOERROR;
end;

function TVUMeterRenderPropEdit.OnReceiveMessage(hwndDlg: Thandle; uMsg: Cardinal; wParam: WPARAM; lParam: LPARAM): Integer;
var
  HR: HRESULT;
  Sample: TVUMeterSample;
begin
  case uMsg of
    WM_USER + 1:
    begin
      if (FFilterControl <> nil) then
      begin
				HR := FFilterControl.GetLastSample(Sample);
				if (Succeeded(HR)) then
        begin
					KillTimer(FDialog, 1);
					PaintSample(Sample);
					//	set clear time to 3 * sample_duration
          if (not IsNan(Sample.Stop)) and (not IsNan(Sample.Start)) then
					  SetTimer(FDialog, 1, Trunc((Sample.Stop - Sample.Start) * 1000 * 3), nil);
				end;
				Result := 1;
        exit;
      end;
    end;
		WM_TIMER:
		begin
			ClearMeter;
			KillTimer(FDialog, 1);
			Result := 1;
      exit;
		end;
		WM_COMMAND:
    begin
			if (HiWord(wParam) = CBN_DROPDOWN) and (LoWord(wParam) = IDC_COMBO_METERTYPE) then
      begin
//        ShowMessage('1');
//	      SendMessage(GetDlgItem(FDialog, IDC_PROGRESS_METERTYPE), CB_SHOWDROPDOWN, 1, 0);
            {
				m_UsePeak = (IsDlgButtonChecked(m_hwnd, IDC_RADIO1) == BST_CHECKED);
				return (LRESULT) 1;
			}
      end;
			if (HiWord(wParam) = CBN_SELCHANGE) and (LoWord(wParam) = IDC_COMBO_METERTYPE) then
      begin
        FMeterType := TVUMeterType(SendMessage(GetDlgItem(FDialog, IDC_COMBO_METERTYPE), CB_GETCURSEL, 0, 0));
        SetPageDirty;
				Result := 1;
        exit;
      end;
		end;
  end;

  Result := inherited OnReceiveMessage(hwndDlg, uMsg, wParam, lParam);
end;

initialization
  TBCClassFactory.CreatePropertyPage(TVUMeterDecoderPropEdit, CLSID_GMSVUMeterDecoderProp);
  TBCClassFactory.CreatePropertyPage(TVUMeterRenderPropEdit, CLSID_GMSVUMeterRendererProp);

end.
