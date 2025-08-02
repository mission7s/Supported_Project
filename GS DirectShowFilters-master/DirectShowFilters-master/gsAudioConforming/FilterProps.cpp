//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <windowsx.h>     
#include <commctrl.h>
#include "FilterProps.h"
#include "resource.h"
#include <stdio.h>
#include <tchar.h>
#include <math.h>
#include <new>
using namespace std;
#define MAX_CHANNELS		16
double logbase(double a, double base)
{
   return log(a) / log(base);
}

//------------------------------------------------------------------------------
CgsAudioConformingProp::CgsAudioConformingProp(LPUNKNOWN lpunk, HRESULT *phr)
                    : CBasePropertyPage(NAME("Prop"), lpunk, IDD_OLE_PROPPAGE_SMALL, IDS_STRING102),
                    m_pFilterControl(0),
                    m_IgnoreDirty(false)
{
    if (phr)
    {
        *phr = S_OK;
    }
}
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsAudioConformingProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new(nothrow) CgsAudioConformingProp(lpunk, phr);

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
void CgsAudioConformingProp::SetDirty()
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
HRESULT CgsAudioConformingProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(__uuidof(IgsAudioConforming2), (void **) &m_pFilterControl);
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
HRESULT CgsAudioConformingProp::OnDisconnect()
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
HRESULT CgsAudioConformingProp::OnActivate()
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
HRESULT CgsAudioConformingProp::InitControlsState()
{
    HRESULT hr = S_OK;

    // set one time initializations

    //	init comboboxes
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_CHANNELS);
        TCHAR sz[1000];
        for (int i = 0; i < MAX_CHANNELS; i++)
        {
            _stprintf_s(sz, 1000, TEXT("%d"), i + 1);
            SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) sz);
        }
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * MAX_CHANNELS, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_RATE);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"8000");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"16000");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"32000");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"44100");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"48000");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"96000");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 6, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_MATRIX_MODE);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"As Is");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Custom");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 3, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_FORMAT);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"8 bit integer");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"16 bit integer");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"24 bit integer");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"32 bit integer");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"32 bit float");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 6, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }


    // reset checkboxes
    CheckDlgButton(m_Dlg, IDC_CHECK_CHANNELS, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_RATE, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_FORMAT, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT8, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT16, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT24, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT32, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT32FLOAT, BST_UNCHECKED); 

    // init visible state
    EnableWindow(GetDlgItem(m_Dlg, IDC_COMBO_CHANNELS), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_COMBO_RATE), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_COMBO_FORMAT), FALSE);


    // read values and set them to control

    //	Create Matrix
    {
        HWND hSample = GetDlgItem(m_hwnd, IDC_EDIT_MATRIX);
        m_MatrixStartIDC = 2000;
        RECT WinPos;
        GetWindowRect(m_hwnd, &WinPos); 
        RECT ControlPos;
        GetWindowRect(hSample, &ControlPos); 
        int StartX = ControlPos.left - WinPos.left;
        int StartY = ControlPos.top - WinPos.top;
        int Width = ControlPos.right - ControlPos.left;
        int Height = ControlPos.bottom - ControlPos.top;
        int Style = GetWindowLongPtr(hSample, GWL_STYLE);
        int ExStyle = GetWindowLongPtr(hSample, GWL_EXSTYLE);
        EnableWindow(hSample, FALSE);
        HFONT hFont = (HFONT)SendMessage(hSample, WM_GETFONT, 0, 0);
        for (int i = 0; i < MAX_CHANNELS; i++)
        {
            for (int j = 0; j < MAX_CHANNELS; j++)
            {
                HWND hEdit = CreateWindowEx(ExStyle, L"EDIT", L"", 
                Style, 
                StartX + j * (Width + 0), StartY + (i + 1) * (Height + 0), Width, Height, m_Dlg, (HMENU)(m_MatrixStartIDC + i * MAX_CHANNELS + j), GetModuleHandle(NULL), NULL);
                SendMessage(hEdit, WM_SETFONT, (WPARAM)hFont, 0);
                SendMessage(hEdit, EM_SETMARGINS, EC_LEFTMARGIN | EC_RIGHTMARGIN, 0);
            }
        }
        //	Labels
        int CurIDC = m_MatrixStartIDC + MAX_CHANNELS * MAX_CHANNELS;
        for (int i = 0; i < MAX_CHANNELS; i++)
        {
                HWND hEdit = CreateWindowEx(ExStyle, L"EDIT", L"", 
                Style | ES_READONLY | ES_CENTER, 
                StartX + i * (Width + 0), StartY, Width, Height, m_Dlg, (HMENU)(CurIDC), GetModuleHandle(NULL), NULL);
                //SendMessage(hEdit, WM_SETFONT, (WPARAM)hFont, 0);
                SendMessage(hEdit, EM_SETMARGINS, EC_LEFTMARGIN | EC_RIGHTMARGIN, 0);
                SetIntToEdit(CurIDC, i + 1);
                CurIDC++;
        }
        for (int i = 0; i < MAX_CHANNELS; i++)
        {
                HWND hEdit = CreateWindowEx(ExStyle, L"EDIT", L"", 
                Style | ES_READONLY | ES_CENTER, 
                StartX + MAX_CHANNELS * (Width + 0), StartY + (i + 1) * (Height + 0), Width, Height, m_Dlg, (HMENU)(CurIDC), GetModuleHandle(NULL), NULL);
                //SendMessage(hEdit, WM_SETFONT, (WPARAM)hFont, 0);
                SendMessage(hEdit, EM_SETMARGINS, EC_LEFTMARGIN | EC_RIGHTMARGIN, 0);
                SetIntToEdit(CurIDC, i + 1);
                CurIDC++;
        }

    }
    SetMatrixVisibility(false);

    // conforming
    gsAudioConformingParams2 Conforming;
    hr = m_pFilterControl->GetParams2(&Conforming);
    if (FAILED(hr)) { return hr; }
    if (Conforming.UseChannelsCount)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_CHANNELS, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_CHANNELS, BN_CLICKED), 0);  
        SetIntToEdit(IDC_COMBO_CHANNELS, Conforming.Params.ChannelsCount); 
    }
    if (Conforming.UseSampleRate)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_RATE, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_RATE, BN_CLICKED), 0);  
        SetIntToEdit(IDC_COMBO_RATE, Conforming.Params.SampleRate); 
    }
    if (Conforming.UseFormat)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_FORMAT, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_FORMAT, BN_CLICKED), 0);  
        ComboBox_SetCurSel(GetDlgItem(m_Dlg, IDC_COMBO_FORMAT), logbase((int)Conforming.Params.Format, 2));
    }
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT8, (Conforming.AllowedInputFormats & bpsf8Integer) ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT16, (Conforming.AllowedInputFormats & bpsf16Integer) ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT24, (Conforming.AllowedInputFormats & bpsf24Integer) ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT32, (Conforming.AllowedInputFormats & bpsf32Integer) ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_INPUT32FLOAT, (Conforming.AllowedInputFormats & bpsf32Float) ? BST_CHECKED : BST_UNCHECKED); 

    SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_MATRIX_MODE), CB_SETCURSEL , (int)Conforming.MixerMode, 0);

    SetMatrixVisibility(Conforming.MixerMode == mmCustom);

    //	fill matrix
    {
        float Value;
        for (int i = 0; i < MAX_CHANNELS; i++)
        {
            for (int j = 0; j < MAX_CHANNELS; j++)
            {
                hr = m_pFilterControl->GetMatrix(i, j, &Value);
                if (FAILED(hr)) { return hr; }
                if (Value == 0.0f)
                {
                    Edit_SetText(GetDlgItem(m_Dlg, m_MatrixStartIDC + i * MAX_CHANNELS + j), L"");
                }
                else
                {
                    SetFloatToEdit(m_MatrixStartIDC + i * MAX_CHANNELS + j, Value);
                }
            }
        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CgsAudioConformingProp::OnDeactivate(void)
{
    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CgsAudioConformingProp::OnApplyChanges()
{
    CheckPointer(m_pFilterControl, E_POINTER);
    HRESULT hr;


    // conforming
    gsAudioConformingParams2 Conforming;
    ZeroMemory(&Conforming, sizeof(Conforming));
    bool ReadOK = true;

    if ((Conforming.UseChannelsCount = IsChecked(IDC_CHECK_CHANNELS)))
    {
        int iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_COMBO_CHANNELS, iTemp); 
        Conforming.Params.ChannelsCount = iTemp;
    }
    if ((Conforming.UseSampleRate = IsChecked(IDC_CHECK_RATE)))
    {
        int iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_COMBO_RATE, iTemp); 
        Conforming.Params.SampleRate = iTemp;
    }
    if ((Conforming.UseFormat = IsChecked(IDC_CHECK_FORMAT)))
    {
        int iTemp;
        iTemp = ComboBox_GetCurSel(GetDlgItem(m_Dlg, IDC_COMBO_FORMAT)); 
        ReadOK = ReadOK && (iTemp != CB_ERR);
        Conforming.Params.Format = (gsBitsPerSampleFormats)(int)(pow(2., iTemp) + 0.5);
    }
    Conforming.MixerMode = (gsMixerModes)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_MATRIX_MODE), CB_GETCURSEL , 0, 0);
    Conforming.AllowedInputFormats |= (IsChecked(IDC_CHECK_INPUT8) ? (int)bpsf8Integer : 0);
    Conforming.AllowedInputFormats |= (IsChecked(IDC_CHECK_INPUT16) ? (int)bpsf16Integer : 0);
    Conforming.AllowedInputFormats |= (IsChecked(IDC_CHECK_INPUT24) ? (int)bpsf24Integer : 0);
    Conforming.AllowedInputFormats |= (IsChecked(IDC_CHECK_INPUT32) ? (int)bpsf32Integer : 0);
    Conforming.AllowedInputFormats |= (IsChecked(IDC_CHECK_INPUT32FLOAT) ? (int)bpsf32Float : 0);


    if (!ReadOK)
    {
        MessageBox(m_hwnd, TEXT("Some fileds contains invalid values"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return E_FAIL;
    }
    hr = m_pFilterControl->SetParams2(&Conforming);
    if (FAILED(hr)) 
    { 
        MessageBox(m_hwnd, TEXT("Cannot set Conforming parameters"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return hr; 
    }

    if (Conforming.MixerMode == mmCustom)
    {
        float Value;
            //	fill matrix
        for (int i = 0; i < MAX_CHANNELS; i++)
        {
            for (int j = 0; j < MAX_CHANNELS; j++)
            {
                Value = 0.0f;
                if (!GetFloatFromEdit(m_MatrixStartIDC + i * MAX_CHANNELS + j, Value))
                {
                    Value = 0.0f;
                }
                hr = m_pFilterControl->SetMatrix(i, j, Value);
                if (FAILED(hr)) 
                { 
                    MessageBox(m_hwnd, TEXT("Cannot set Matrix values"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
                    return hr; 
                }
            }
        }

    }

    return S_OK;
} 
//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CgsAudioConformingProp::OnReceiveMessage(HWND hwnd,
                                UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    switch (uMsg)
    {
        case WM_COMMAND:
        {
            //	edit controls
            if(HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
            //	combobox controls
            if (HIWORD(wParam) == CBN_SELCHANGE)
            {
                SetDirty();
                SetMatrixVisibility((gsMixerModes)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_MATRIX_MODE), CB_GETCURSEL , 0, 0) == mmCustom);
                return (LRESULT) 1;
            }
            //	checkbox controls
            if (HIWORD(wParam) == BN_CLICKED)
            {
                SetDirty();
                // sync child controls visibility
                BOOL IsChecked = IsDlgButtonChecked(m_Dlg, LOWORD(wParam)) == BST_CHECKED ? TRUE : FALSE;
                switch(LOWORD(wParam))
                {
                    case IDC_CHECK_CHANNELS:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_COMBO_CHANNELS), IsChecked);
                        break;
                    case IDC_CHECK_RATE:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_COMBO_RATE), IsChecked);
                        break;
                    case IDC_CHECK_FORMAT:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_COMBO_FORMAT), IsChecked);
                        break;
                }

                return (LRESULT) 1;
            }
        }
    }
    return CBasePropertyPage::OnReceiveMessage(hwnd,uMsg,wParam,lParam);
} 
//------------------------------------------------------------------------------
bool CgsAudioConformingProp::GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value)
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
__inline void CgsAudioConformingProp::SetIntToEdit(int ControlID, int Value)
{
    TCHAR sz[100];
    _stprintf_s(sz, 100, TEXT("%d"), Value); 
    Edit_SetText(GetDlgItem(m_Dlg, ControlID), sz);		
}
//------------------------------------------------------------------------------
__inline bool CgsAudioConformingProp::IsChecked(int ControlID)
{
    return IsDlgButtonChecked(m_Dlg, ControlID) == BST_CHECKED ? TRUE : FALSE;
}
//------------------------------------------------------------------------------
__inline bool CgsAudioConformingProp::GetIntFromEdit(int ControlID, int &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(m_Dlg, ControlID), sz, 100);
    return _stscanf_s(sz, TEXT("%d"), &Value) != 0; 
}
//------------------------------------------------------------------------------
__inline void CgsAudioConformingProp::SetFloatToEdit(int ControlID, float Value)
{
    TCHAR sz[100];
    _stprintf_s(sz, 100, TEXT("%01.1f"), Value); 
    Edit_SetText(GetDlgItem(m_Dlg, ControlID), sz);		
}
//------------------------------------------------------------------------------
__inline bool CgsAudioConformingProp::GetFloatFromEdit(int ControlID, float &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(m_Dlg, ControlID), sz, 100);
    return _stscanf_s(sz, TEXT("%f"), &Value) != 0; 
}
//------------------------------------------------------------------------------
void CgsAudioConformingProp::SetMatrixVisibility(bool Enable)
{
    BOOL bEnable = Enable ? TRUE : FALSE; 
    for (int i = 0; i < MAX_CHANNELS; i++)
    {
        for (int j = 0; j < MAX_CHANNELS; j++)
        {
            EnableWindow(GetDlgItem(m_Dlg, m_MatrixStartIDC + i * MAX_CHANNELS + j), bEnable);
        }
    }
    return;
}
//------------------------------------------------------------------------------
void CgsAudioConformingProp::SetMatrixText(TCHAR *Text)
{
    for (int i = 0; i < MAX_CHANNELS; i++)
    {
        for (int j = 0; j < MAX_CHANNELS; j++)
        {
            Edit_SetText(GetDlgItem(m_Dlg, m_MatrixStartIDC + i * MAX_CHANNELS + j), Text);
        }
    }
    return;
}
//------------------------------------------------------------------------------
