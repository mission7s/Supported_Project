unit UnitWaveformDestPropEdit;

interface

uses
  WMBaseClass, Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Winapi.CommCtrl, Winapi.ActiveX, System.Math, WMTools, UnitWaveformDest;

const
  CLSID_WaveformDestProp: TGUID = '{43170B1E-312B-469A-9752-C0402D9EDEBD}';

  IDD_DECODER         = 101;
  IDC_EDIT_PERIOD     = 30000;

type
  TWaveformDestPropEdit = class(TBCBasePropertyPage)
  private
    { Private declarations }
    FFilterControl: IWaveformDest;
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

implementation

uses UnitWaveformDestPropEdit;

{ TWaveformDestPropEdit }

constructor TWaveformDestPropEdit.CreateFromFactory(Factory: TBCClassFactory; const Controller: IInterface);
begin
  Create(Factory.Name, Controller, IDD_DECODER, 'WaveformDest');
end;

function TWaveformDestPropEdit.OnConnect(Unknown: IUnknown): HRESULT;
begin
	Result := Unknown.QueryInterface(IWaveformDest, FFilterControl);
  if (Failed(Result)) then
  begin
    Result := E_NOINTERFACE;
    exit;
  end;

	Result := NOERROR;
end;

function TWaveformDestPropEdit.OnDisconnect: HRESULT;
begin
  // Release of Interface after setting the appropriate old effect value
  if Assigned(FFilterControl) then
    FFilterControl := nil;

  Result := NOERROR;
end;

function TWaveformDestPropEdit.OnActivate: HRESULT;
begin
  Assert(FFilterControl <> nil);

	Result := FFilterControl.GetPeriod(FPeriod);
	if Failed(Result) then exit;

  SendMessage(GetDlgItem(FDialog, IDC_EDIT_PERIOD), WM_SETTEXT, 0, LParam(FloatToStr(FPeriod)));

  Result := NOERROR;
end;

function TWaveformDestPropEdit.OnDeactivate: HRESULT;
begin
  Result := NOERROR;
end;

function TWaveformDestPropEdit.OnApplyChanges: HRESULT;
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

function TWaveformDestPropEdit.OnReceiveMessage(hwndDlg: Thandle; uMsg: Cardinal; wParam: WPARAM; lParam: LPARAM): Integer;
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

initialization
  TBCClassFactory.CreatePropertyPage(TWaveformDestPropEdit, CLSID_WaveformDestProp);

end.
