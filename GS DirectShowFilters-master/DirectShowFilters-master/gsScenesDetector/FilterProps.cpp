//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include "FilterProps.h"
#include "resource.h"
#include <commctrl.h>
#include <tchar.h>
#include <atlcomcli.h>
//#include <windowsx.h>     
//#include <stdio.h>
#include <new>
using namespace std;

//------------------------------------------------------------------------------
CgsScenesDetectorProp::CgsScenesDetectorProp(LPUNKNOWN lpunk, HRESULT *phr)
                    : CBasePropertyPage(NAME("Prop"), lpunk, IDD_PROPPAGE_SMALL, IDS_STRING101),
                    m_pFilterControl(0)
{
    if (phr)
    {
        *phr = S_OK;
    }
    m_IgnoreDirty = false;
    m_TargetImage.BufferSize = 0;
    m_TargetImage.pBuffer = NULL;
}
//------------------------------------------------------------------------------
CgsScenesDetectorProp::~CgsScenesDetectorProp()
{
    FreeBitmap();
}
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsScenesDetectorProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new(nothrow) CgsScenesDetectorProp(lpunk, phr);

    if(punk == NULL) 
    {
        if (phr)
        {
            *phr = E_OUTOFMEMORY;
        }
    }
    return punk;
}
//------------------------------------------------------------------------------
void CgsScenesDetectorProp::SetDirty()
{
    if (m_IgnoreDirty)
    {
        return;
    }
    m_bDirty = TRUE;

    if (m_pPageSite) 
    {
        m_pPageSite->OnStatusChange(PROPPAGESTATUS_DIRTY);
    }
}
//------------------------------------------------------------------------------
// OnConnect
// Called when we connect to a transform filter
HRESULT CgsScenesDetectorProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(__uuidof(IgsScenesDetector), (void **) &m_pFilterControl);
    if (FAILED(hr)) 
    {
        return E_NOINTERFACE;
    }
    CheckPointer(m_pFilterControl, E_FAIL);
    return S_OK;
}
//------------------------------------------------------------------------------
// OnDisconnect
// Likewise called when we disconnect from a filter
HRESULT CgsScenesDetectorProp::OnDisconnect()
{
    // Release of Interface after setting the appropriate old effect value
    if(m_pFilterControl)
    {
        m_pFilterControl->Release();
        m_pFilterControl = NULL;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
// OnActivate
// We are being activated
HRESULT CgsScenesDetectorProp::OnActivate()
{
    InitCommonControls();
    CheckPointer(m_pFilterControl, E_POINTER);
    
    HRESULT hr = S_OK;

    //	init controls
    m_IgnoreDirty = true;
    hr = InitControlsState();
    m_IgnoreDirty = false;
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorProp::InitControlsState()
{
    HRESULT hr = S_OK;

    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_THRESHOLD), UDM_SETRANGE32, -1, 256);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_UPLUMA), UDM_SETRANGE32, -1, 256);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_BOTLUMA), UDM_SETRANGE32, -1, 256);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_TARGETR), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_TARGETG), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_TARGETB), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_COLOR_TR), UDM_SETRANGE32, -1, 256);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_COLOR_TG), UDM_SETRANGE32, -1, 256);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_COLOR_TB), UDM_SETRANGE32, -1, 256);
    SendMessage(GetDlgItem(m_Dlg, IDC_SPIN_TARGETIMAGETHR), UDM_SETRANGE32, -1, 256);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT2), NULL);
    SendMessage(GetDlgItem(m_Dlg, IDC_RADIO1), BM_SETCHECK , BST_UNCHECKED, 0); 
    SendMessage(GetDlgItem(m_Dlg, IDC_RADIO2), BM_SETCHECK , BST_UNCHECKED, 0); 
    SendMessage(GetDlgItem(m_Dlg, IDC_RADIO3), BM_SETCHECK , BST_UNCHECKED, 0); 
    SendMessage(GetDlgItem(m_Dlg, IDC_RADIO4), BM_SETCHECK , BST_UNCHECKED, 0); 

    _ScenesDetectorParameters Params;
    hr = m_pFilterControl->GetParams(&Params);
    if (FAILED(hr)) { return hr; }
    CheckDlgButton(m_Dlg, IDC_RADIO1, Params.CanUseYuvInput ? BST_CHECKED : BST_UNCHECKED);
    CheckDlgButton(m_Dlg, IDC_RADIO2, Params.CanUseRgbInput ? BST_CHECKED : BST_UNCHECKED);
    SendMessage(GetDlgItem(m_Dlg, Params.WorkInYuv ? IDC_RADIO3 : IDC_RADIO4), BM_SETCHECK , BST_CHECKED, 0); 
    TCHAR sz[100];
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.Threshold);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_THRESHOLD), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.HighLumaThreshold);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_UPLUMA), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.LowLumaThreshold);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_BOTLUMA), sz);

    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.ColorThresholds.RY);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_COLOR_TR), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.ColorThresholds.GU);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_COLOR_TG), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.ColorThresholds.BV);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_COLOR_TB), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.ColorValues.RY);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_TARGETR), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.ColorValues.GU);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_TARGETG), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.ColorValues.BV);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_TARGETB), sz);

    _stprintf_s(sz, 100, TEXT("%lg\0"), (double)Params.SameImageThreshold);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_SAMEIMAGE), sz);

    _stprintf_s(sz, 100, TEXT("%d\0"), (int)Params.TargetImageThreshold);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_TARGETIMAGETHR), sz);

    _stprintf_s(sz, 100, TEXT("%I64d\0"), (__int64)Params.PeriodicalCutInterval);
    Static_SetText(GetDlgItem(m_Dlg, IDC_EDIT_PERIODICALINTERVAL), sz);

    FreeBitmap();
    hr = m_pFilterControl->GetTargetImage(0, &m_TargetImage.BufferSize, 0, 0);
    if (SUCCEEDED(hr) && m_TargetImage.BufferSize)
    {
        m_TargetImage.pBuffer = (BYTE*)CoTaskMemAlloc(m_TargetImage.BufferSize);
        hr = m_pFilterControl->GetTargetImage(m_TargetImage.pBuffer, &m_TargetImage.BufferSize, 
                                        &m_TargetImage.Width, &m_TargetImage.Height);
    }	
    if (FAILED(hr)) { return hr; }
    // create header
    memset(&m_TargetImageHdr, 0, sizeof(m_TargetImageHdr));
    m_TargetImageHdr.biSize = sizeof(m_TargetImageHdr);
    m_TargetImageHdr.biBitCount = 24;
    m_TargetImageHdr.biCompression = BI_RGB;
    m_TargetImageHdr.biPlanes = 1;
    m_TargetImageHdr.biWidth = m_TargetImage.Width;
    m_TargetImageHdr.biHeight = m_TargetImage.Height;
    m_TargetImageHdr.biSizeImage = DIBSIZE(m_TargetImageHdr);

    SetControlsState();

    CAutoLock  cLock(&m_ScenesListLock);
    hr = m_pFilterControl->RegisterCallback(this);
    if (FAILED(hr)) { return hr; }
    int i;
    int Num = 0;
    hr = m_pFilterControl->GetScenesCount(&Num);
    if (FAILED(hr)) { return hr; }
    m_LastTime = -1;
    int CutKind;
    for (i = 0; i < Num; i++)
    {
        hr = m_pFilterControl->GetScene(i, &m_LastTime, &CutKind);
        if (FAILED(hr)) { return hr; }
        AddSceneToMemo(m_LastTime, CutKind);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorProp::SetControlsState()
{
    HRESULT hr;
    //	check filter state
    CComQIPtr<IBaseFilter> pBF = m_pFilterControl;
    FILTER_STATE State;
    hr = pBF->GetState(0, &State);
    if (FAILED(hr)) { return hr; }
    BOOL IsControlsEnabled = State == State_Stopped ? 1 : 0;
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_THRESHOLD), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_THRESHOLD), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_UPLUMA), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_UPLUMA), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_BOTLUMA), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_BOTLUMA), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_COLOR_TR), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_COLOR_TR), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_COLOR_TG), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_COLOR_TG), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_COLOR_TB), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_COLOR_TB), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_TARGETR), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_TARGETR), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_TARGETG), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_TARGETG), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_TARGETB), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_TARGETB), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_SAMEIMAGE), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_TARGETIMAGETHR), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_SPIN_TARGETIMAGETHR), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_BUTTON_SETIMAGE), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_BUTTON_CLEARIMAGE), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_RADIO1), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_RADIO2), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_RADIO3), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_RADIO4), IsControlsEnabled);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_PERIODICALINTERVAL), IsControlsEnabled);

    bool IsConnected = false;
    if (IsControlsEnabled == 1)
    {
        //	get input pin connection state
        CComPtr<IEnumPins> pEnum;
        hr = pBF->EnumPins(&pEnum);
        if (FAILED(hr)) { return hr; }
        CComPtr<IPin> pPin;
        ULONG Fetched;
        while (pPin = NULL, S_OK == pEnum->Next(1, &pPin, &Fetched))
        {
            PIN_DIRECTION PDir;
            hr = pPin->QueryDirection(&PDir);
            if (SUCCEEDED(hr) && PDir == PINDIR_INPUT)
            {
                CComPtr<IPin> pPin2;
                hr = pPin->ConnectedTo(&pPin2);
                if (SUCCEEDED(hr) && pPin2 != NULL)
                {
                    IsConnected = true;
                    break;
                }
            }
        }
        if (IsConnected)
        {
            EnableWindow(GetDlgItem(m_Dlg, IDC_RADIO1), FALSE);
            EnableWindow(GetDlgItem(m_Dlg, IDC_RADIO2), FALSE);
        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CgsScenesDetectorProp::OnDeactivate(void)
{
    HRESULT hr;
    hr = m_pFilterControl->UnregisterCallback(this);

    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CgsScenesDetectorProp::OnApplyChanges()
{
    HRESULT hr = E_FAIL;
    _ScenesDetectorParameters Params;
    hr = m_pFilterControl->GetParams(&Params);
    int iVal;
    if (FAILED(hr)) { return hr; }
    if (GetIntValueFromEdit(m_Dlg, IDC_EDIT_THRESHOLD, Params.Threshold)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_BOTLUMA, Params.LowLumaThreshold)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_UPLUMA, Params.HighLumaThreshold)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_COLOR_TR, Params.ColorThresholds.RY)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_COLOR_TG, Params.ColorThresholds.GU)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_COLOR_TB, Params.ColorThresholds.BV)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_TARGETR, Params.ColorValues.RY)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_TARGETG, Params.ColorValues.GU)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_TARGETB, Params.ColorValues.BV)
        && GetDoubleValueFromEdit(m_Dlg, IDC_EDIT_SAMEIMAGE, Params.SameImageThreshold)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_TARGETIMAGETHR, Params.TargetImageThreshold)
        && GetIntValueFromEdit(m_Dlg, IDC_EDIT_PERIODICALINTERVAL, iVal)
        )
    {
        Params.PeriodicalCutInterval = iVal;
        Params.CanUseYuvInput = IsDlgButtonChecked(m_Dlg, IDC_RADIO1) == BST_CHECKED;
        Params.CanUseRgbInput = IsDlgButtonChecked(m_Dlg, IDC_RADIO2) == BST_CHECKED;
        Params.WorkInYuv = IsDlgButtonChecked(m_Dlg, IDC_RADIO3) == BST_CHECKED;
        hr = m_pFilterControl->SetParams(&Params);
        if (SUCCEEDED(hr) && m_TargetImage.pBuffer)
        {
            hr = m_pFilterControl->SetTargetImage(m_TargetImage.pBuffer, m_TargetImage.BufferSize, 
                                    m_TargetImage.Width, m_TargetImage.Height);
        }
    }
    return hr;
} 
//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CgsScenesDetectorProp::OnReceiveMessage(HWND hwnd,
                                UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    switch (uMsg)
    {
         case WM_COMMAND:
        {
            if(LOWORD(wParam) == IDC_EDIT_THRESHOLD && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_UPLUMA && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_BOTLUMA && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_COLOR_TR && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_COLOR_TG && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_COLOR_TB && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_TARGETR && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_TARGETG && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_TARGETB && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_SAMEIMAGE && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_TARGETIMAGETHR && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            if(LOWORD(wParam) == IDC_EDIT_PERIODICALINTERVAL && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }

            if(HIWORD(wParam) == BN_CLICKED && (LOWORD(wParam) == IDC_RADIO1 
                || LOWORD(wParam) == IDC_RADIO2
                || LOWORD(wParam) == IDC_RADIO3
                || LOWORD(wParam) == IDC_RADIO4
                ))
            {
                SetDirty();
                return (LRESULT) 1;
            }
            // button
            if(HIWORD(wParam) == BN_CLICKED && (LOWORD(wParam) == IDC_BUTTON_SETIMAGE))
            {
                HRESULT hr;
                gsBSTR FileName(L"");
                hr = OpenDialogExecute(FileName);
                if (hr != S_OK)
                {
                    return (LRESULT) 1;
                }
                hr = LoadBitmap(FileName);
                if (hr != S_OK)
                {
                    return (LRESULT) 1;
                }
                // Set bitmap to filter
                // todo

                // repaint picture
                HWND hW = GetDlgItem(m_Dlg, IDC_STATIC_TARGETIMAGE);
                InvalidateRect (hW, NULL, TRUE);
                UpdateWindow (hW);

                SetDirty();
                return (LRESULT) 1;
            }
            // button
            if(HIWORD(wParam) == BN_CLICKED && (LOWORD(wParam) == IDC_BUTTON_CLEARIMAGE))
            {
                if (m_TargetImage.pBuffer)
                {
                    FreeBitmap();
                    // repaint picture
                    HWND hW = GetDlgItem(m_Dlg, IDC_STATIC_TARGETIMAGE);
                    InvalidateRect (hW, NULL, TRUE);
                    UpdateWindow (hW);

                    SetDirty();
                }
                return (LRESULT) 1;
            }
        }
        case WM_DRAWITEM:
        {
            if(wParam == IDC_STATIC_TARGETIMAGE)
            {
                PaintBitmap((DRAWITEMSTRUCT *)lParam);
                return (LRESULT) 1;
            }

        }
    }
    return CBasePropertyPage::OnReceiveMessage(hwnd, uMsg, wParam, lParam);
} 
//------------------------------------------------------------------------------
bool CgsScenesDetectorProp::GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(hDlg, nIDDlgItem), sz, 100);
    if (_tcslen(sz) == 0)
    {
        return false;
    }
    if (_stscanf_s(sz, TEXT("%d\0"), &Value) == 0) 
    { 
        MessageBox(m_hwnd, TEXT("Invalid value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return false;
    }
    return true;
}
//------------------------------------------------------------------------------
bool CgsScenesDetectorProp::GetByteValueFromEdit(HWND hDlg, int nIDDlgItem, BYTE &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(hDlg, nIDDlgItem), sz, 100);
    if (_tcslen(sz) == 0)
    {
        return false;
    }
    int iValue = Value;
    if (_stscanf_s(sz, TEXT("%d\0"), &iValue) == 0) 
    { 
        MessageBox(m_hwnd, TEXT("Invalid value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return false;
    }
    Value = (BYTE)iValue;
    return true;
}
//------------------------------------------------------------------------------
bool CgsScenesDetectorProp::GetDoubleValueFromEdit(HWND hDlg, int nIDDlgItem, double &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(hDlg, nIDDlgItem), sz, 100);
    if (_tcslen(sz) == 0)
    {
        return false;
    }
    if (_stscanf_s(sz, TEXT("%lg\0"), &Value) == 0) 
    { 
        MessageBox(m_hwnd, TEXT("Invalid value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return false;
    }
    return true;
}
//------------------------------------------------------------------------------
//	callback interface for scene detector class
HRESULT _stdcall  CgsScenesDetectorProp::AtBegin()
{
    CAutoLock cLock(&m_ScenesListLock);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT2), NULL);
    m_LastTime = -1;
    SetControlsState();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT _stdcall  CgsScenesDetectorProp::AtEnd()
{
    CAutoLock cLock(&m_ScenesListLock);
    SetControlsState();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT _stdcall  CgsScenesDetectorProp::AtNewScene(LONGLONG Time, int CutKind, _CFrameImage *pImage, 
                                                    _CFrameImage *pPreviousImage)
{
    CAutoLock cLock(&m_ScenesListLock);
    if (Time <= m_LastTime)
    {
        return S_OK;
    }
    AddSceneToMemo(m_LastTime = Time, CutKind);

    //	Here we are ignoring both images sent to us
    //	Sender will delete them
    return S_OK;
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsScenesDetectorProp::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsScenesDetectorFilterCallback)) 
    {
        return GetInterface((IgsScenesDetectorFilterCallback *) this, ppv);
    } 
    return CBasePropertyPage::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
void CgsScenesDetectorProp::AddSceneToMemo(LONGLONG Time, int CutKind)
{
    TCHAR sz[100];
    HWND hMemo = GetDlgItem(m_Dlg, IDC_EDIT2);
    int len = Edit_GetTextLength(hMemo);
    Edit_SetSel(hMemo, len, len);
    _stprintf_s(sz, 100, TEXT("%I64d:0x%04X\r\n\0"), __int64(Time), int(CutKind));
    Edit_ReplaceSel(hMemo, sz);
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorProp::OpenDialogExecute(gsBSTR &FileName)
{
    OPENFILENAMEW ofn;       // common dialog box structure
    WCHAR szFile[MAX_PATH]; // buffer for file name
    szFile[0] = '\0';

    if (FileName != L"")
    {
        wcsncpy_s(szFile, sizeof(szFile) / sizeof(szFile[0]), (WCHAR*)&FileName, FileName.Length());
    }
    // Initialize OPENFILENAME
    ZeroMemory(&ofn, sizeof(ofn));
    ofn.lStructSize = sizeof(ofn);
    ofn.hwndOwner = NULL;
    ofn.lpstrFile = szFile;
    ofn.nMaxFile = sizeof(szFile);
    ofn.lpstrFilter = L"BMP Files\0*.BMP\0";
    ofn.nFilterIndex = 1;
    ofn.lpstrFileTitle = NULL;
    ofn.nMaxFileTitle = 0;
    ofn.lpstrInitialDir = NULL;
    ofn.Flags = OFN_PATHMUSTEXIST | OFN_FILEMUSTEXIST;

    // Display the Open dialog box. 

    if (GetOpenFileNameW(&ofn) == TRUE)
    {
        FileName = ofn.lpstrFile;
    }
    else
    {
        return S_FALSE;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorProp::LoadBitmap(gsBSTR &FileName)
{
    HANDLE hFile = CreateFile((WCHAR*)FileName, GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);  
    if (hFile == INVALID_HANDLE_VALUE)
    {
        return E_FAIL;
    }
    BITMAPFILEHEADER FileHeader;
    DWORD Read = 0;
    if (!ReadFile(hFile, &FileHeader, sizeof(FileHeader), &Read, 0) || Read < sizeof(FileHeader))
    {
        CloseHandle(hFile);
        return E_FAIL;
    }
    BITMAPINFOHEADER BitmapHeader;
    Read = 0;
    if (!ReadFile(hFile, &BitmapHeader, sizeof(BitmapHeader), &Read, 0) || Read < sizeof(BitmapHeader))
    {
        CloseHandle(hFile);
        return E_FAIL;
    }
    if (!(BitmapHeader.biCompression == BI_RGB && BitmapHeader.biPlanes == 1 && BitmapHeader.biBitCount == 24))
    {
        // bad format
        CloseHandle(hFile);
        return E_INVALIDARG;
    }
    // read bits
    if (SetFilePointer(hFile, FileHeader.bfOffBits, 0, FILE_BEGIN) == INVALID_SET_FILE_POINTER)
    {
        CloseHandle(hFile);
        return E_FAIL;
    }
    int BufSize = DIBSIZE(BitmapHeader);
    BYTE *pBits = (BYTE*)CoTaskMemAlloc(BufSize);
    Read = 0;
    if (!BufSize || !pBits || !ReadFile(hFile, pBits, BufSize, &Read, 0) || (int)Read < BufSize)
    {
        CloseHandle(hFile);
        CoTaskMemFree(pBits);
        return E_FAIL;
    }
    // all fine, copy
    FreeBitmap();
    memcpy(&m_TargetImageHdr, &BitmapHeader, sizeof(BitmapHeader));
    m_TargetImage.BufferSize = BufSize;
    m_TargetImage.pBuffer = pBits;
    pBits = 0;
    m_TargetImage.Width = BitmapHeader.biWidth;
    m_TargetImage.Height = BitmapHeader.biHeight;
    CloseHandle(hFile);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsScenesDetectorProp::PaintBitmap(DRAWITEMSTRUCT *pDrawInfo)
{
    CheckPointer(pDrawInfo, E_INVALIDARG);
    if (m_TargetImage.pBuffer)
    {
        SetStretchBltMode(pDrawInfo->hDC, COLORONCOLOR);
        StretchDIBits(pDrawInfo->hDC, 0, 0, pDrawInfo->rcItem.right, pDrawInfo->rcItem.bottom,
                    0, 0, m_TargetImageHdr.biWidth, m_TargetImageHdr.biHeight, m_TargetImage.pBuffer,
                    (BITMAPINFO*)&m_TargetImageHdr, DIB_RGB_COLORS, SRCCOPY);
    }
    else
    {
        // clear
        FillRect(pDrawInfo->hDC, &pDrawInfo->rcItem, (HBRUSH) (COLOR_BTNFACE+1));
    }	
    return S_OK;
}
//------------------------------------------------------------------------------
void CgsScenesDetectorProp::FreeBitmap()
{
    if (m_TargetImage.pBuffer)
    {
        CoTaskMemFree(m_TargetImage.pBuffer);
        m_TargetImage.BufferSize = 0;
        m_TargetImage.pBuffer = NULL;
    }
}
//------------------------------------------------------------------------------
