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
#include <new>
using namespace std;
#include <stdio.h>
#include <tchar.h>
#define CHECK_HR(hr) if (FAILED(hr)) { return hr; }
//------------------------------------------------------------------------------
CgsVideoConformingProp::CgsVideoConformingProp(LPUNKNOWN lpunk, HRESULT *phr)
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
CUnknown * WINAPI CgsVideoConformingProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new(nothrow) CgsVideoConformingProp(lpunk, phr);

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
void CgsVideoConformingProp::SetDirty()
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
HRESULT CgsVideoConformingProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(__uuidof(IgsVideoConforming2), (void **) &m_pFilterControl);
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
HRESULT CgsVideoConformingProp::OnDisconnect()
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
HRESULT CgsVideoConformingProp::OnActivate()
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
HRESULT CgsVideoConformingProp::InitControlsState()
{
    HRESULT hr = S_OK;

    // set one time initializations

    //	init comboboxes
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_RESIZE_METHODS);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Stretch");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Inscribe");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Circumscribe");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 4, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_RESIZE_ALGO);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Lanczos");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Bicubic");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Bilinear");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 4, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_DEINTERLACE_ALGO);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Blend");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Content adaptive vertical temporal");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 4, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }
    {
        HWND hCombo = GetDlgItem(m_hwnd, IDC_COMBO_SPEED_ALGO);
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Drop'n'Copy");
        SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Blend");
        //	Change combobox height
        RECT WinPos;
        GetWindowRect(hCombo, &WinPos); 
        SetWindowPos(hCombo, 0, 0, 0, WinPos.right - WinPos.left, (WinPos.bottom - WinPos.top) * 4, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOOWNERZORDER | SWP_NOZORDER);
        SendMessage(hCombo, CB_SETCURSEL , 0, 0);
    }

    // reset checkboxes
    CheckDlgButton(m_Dlg, IDC_CHECK_FORCE_ASPECT, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_FORCE_INTERLACING, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_FORCED_IS_INTERLACED, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_FORCED_IS_TFF, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_FORCE_REGION, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_RESIZE, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_ASPECT, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_USE_INTERLACE, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IS_INTERLACED, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IS_TFF, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_SPEED, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_VIH2, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_RGB, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_YUV, BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_YV12, BST_UNCHECKED); 

    // reset edits
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_INPUT), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_ASPECTX), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_ASPECTY), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONL), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONT), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONR), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONB), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_WIDTH), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_HEIGHT), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTX), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTY), NULL);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_DURATION), NULL);


    // init visible state
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_ASPECTX), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_ASPECTY), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_FORCED_IS_INTERLACED), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_FORCED_IS_TFF), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONL), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONT), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONR), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONB), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_WIDTH), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_HEIGHT), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTX), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTY), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_DURATION), FALSE);
    EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_IS_TFF), FALSE);


    // read values and set them to control

    // detected input
    gsVideoParams Detected;
    hr = m_pFilterControl->GetInputVideoParams(&Detected);
    if (hr == VFW_E_NOT_CONNECTED)
    {
        Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_INPUT), L"Not connected");
    }
    else if (FAILED(hr)) { return hr; }
    else
    {
        TCHAR sz[1000];
        _stprintf_s(sz, 1000, TEXT("Size %dx%d, Picture aspect ratio: %dx%d, Frame duration: %d, Fps: %g, Frame type: %s %s, Region: {%d, %d, %d, %d}\0"), 
            Detected.Width, Detected.Height, Detected.AspectX, Detected.AspectY,
            (int)Detected.FrameDuration, (double)((long double)10000000 / Detected.FrameDuration),
            Detected.Interlaced ? L"interlaced," : L"progressive",
            Detected.Interlaced ? (Detected.TopFieldFirst ? L"top field first" : L"bottom field first") : L"",
            Detected.Region.left, Detected.Region.top, Detected.Region.right, Detected.Region.bottom
            );
        Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_INPUT), sz);
    }

    // forcing
    gsConformingParams Forcing;
    hr = m_pFilterControl->GetInputParamsForcing(&Forcing);
    CHECK_HR(hr)
    if (Forcing.UseAspect)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_FORCE_ASPECT, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_FORCE_ASPECT, BN_CLICKED), 0);  
        SetIntToEdit(IDC_EDIT_FORCE_ASPECTX, Forcing.VideoParams.AspectX); 
        SetIntToEdit(IDC_EDIT_FORCE_ASPECTY, Forcing.VideoParams.AspectY); 
    }
    if (Forcing.UseInterlaced)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_FORCE_INTERLACING, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_FORCE_INTERLACING, BN_CLICKED), 0);  
        CheckDlgButton(m_Dlg, IDC_CHECK_FORCED_IS_INTERLACED, Forcing.VideoParams.Interlaced ? BST_CHECKED : BST_UNCHECKED); 
        CheckDlgButton(m_Dlg, IDC_CHECK_FORCED_IS_TFF, Forcing.VideoParams.TopFieldFirst ? BST_CHECKED : BST_UNCHECKED); 
    }
    if (Forcing.UseRegion)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_FORCE_REGION, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_FORCE_REGION, BN_CLICKED), 0);  
        SetIntToEdit(IDC_EDIT_FORCE_REGIONL, Forcing.VideoParams.Region.left); 
        SetIntToEdit(IDC_EDIT_FORCE_REGIONT, Forcing.VideoParams.Region.top); 
        SetIntToEdit(IDC_EDIT_FORCE_REGIONR, Forcing.VideoParams.Region.right); 
        SetIntToEdit(IDC_EDIT_FORCE_REGIONB, Forcing.VideoParams.Region.bottom); 
    }

    // conforming
    gsConformingParams Conforming;
    hr = m_pFilterControl->GetParams(&Conforming);
    CHECK_HR(hr)
    if (Conforming.UseSize)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_RESIZE, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_RESIZE, BN_CLICKED), 0);  
        SetIntToEdit(IDC_EDIT_WIDTH, Conforming.VideoParams.Width); 
        SetIntToEdit(IDC_EDIT_HEIGHT, Conforming.VideoParams.Height); 
        if (Conforming.UseAspect)
        {
            CheckDlgButton(m_Dlg, IDC_CHECK_ASPECT, BST_CHECKED); 
            SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_ASPECT, BN_CLICKED), 0);  
            SetIntToEdit(IDC_EDIT_ASPECTX, Conforming.VideoParams.AspectX); 
            SetIntToEdit(IDC_EDIT_ASPECTY, Conforming.VideoParams.AspectY); 
        }
    }
    if (Conforming.UseInterlaced)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_USE_INTERLACE, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_USE_INTERLACE, BN_CLICKED), 0);  
        CheckDlgButton(m_Dlg, IDC_CHECK_IS_INTERLACED, Conforming.VideoParams.Interlaced ? BST_CHECKED : BST_UNCHECKED); 
        CheckDlgButton(m_Dlg, IDC_CHECK_IS_TFF, Conforming.VideoParams.TopFieldFirst ? BST_CHECKED : BST_UNCHECKED); 
    }
    if (Conforming.UseFrameDuration)
    {
        CheckDlgButton(m_Dlg, IDC_CHECK_SPEED, BST_CHECKED); 
        SendMessage(m_Dlg, WM_COMMAND, MAKEWPARAM(IDC_CHECK_SPEED, BN_CLICKED), 0);  
        SetIntToEdit(IDC_EDIT_DURATION, (int)Conforming.VideoParams.FrameDuration); 
    }
    SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_RESIZE_METHODS), CB_SETCURSEL , (int)Conforming.ResizeMethod, 0);
    SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_RESIZE_ALGO), CB_SETCURSEL , (int)Conforming.ResizeAlgorithm, 0);
    SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_DEINTERLACE_ALGO), CB_SETCURSEL , (int)Conforming.DeinterlaceAlgorithm, 0);
    SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_SPEED_ALGO), CB_SETCURSEL , (int)Conforming.SpeedChangeAlgorithm, 0);
    CheckDlgButton(m_Dlg, IDC_CHECK_VIH2, Conforming.UseVideoInfo2 ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_RGB, Conforming.EnableRGB32Output ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_RGB24, Conforming.EnableRGB24Output ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_YUV, Conforming.EnableYUY2Output ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_YV12, Conforming.EnableYV12Output ? BST_CHECKED : BST_UNCHECKED); 

    // input formats
    int InputFormatsMask;
    hr = m_pFilterControl->GetAllowedInputFormats(&InputFormatsMask);
    CHECK_HR(hr)
    CheckDlgButton(m_Dlg, IDC_CHECK_IN_RGB32, InputFormatsMask & (int)ifRGB32 ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IN_RGB24, InputFormatsMask & (int)ifRGB24 ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IN_YUV2, InputFormatsMask & (int)ifYUY2 ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IN_UYVY, InputFormatsMask & (int)ifUYVY ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IN_YV12, InputFormatsMask & (int)ifYV12 ? BST_CHECKED : BST_UNCHECKED); 
    CheckDlgButton(m_Dlg, IDC_CHECK_IN_HDYC, InputFormatsMask & (int)ifHDYC ? BST_CHECKED : BST_UNCHECKED); 


    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CgsVideoConformingProp::OnDeactivate(void)
{
    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CgsVideoConformingProp::OnApplyChanges()
{
    CheckPointer(m_pFilterControl, E_POINTER);
    HRESULT hr;

    // forcing
    gsConformingParams Forcing;
    ZeroMemory(&Forcing, sizeof(Forcing));
    bool ReadOK = true;
    if ((Forcing.UseAspect = IsChecked(IDC_CHECK_FORCE_ASPECT)))
    {
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_FORCE_ASPECTX, Forcing.VideoParams.AspectX);
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_FORCE_ASPECTY, Forcing.VideoParams.AspectY);
    }
    if ((Forcing.UseInterlaced = IsChecked(IDC_CHECK_FORCE_INTERLACING)))
    {
        Forcing.VideoParams.Interlaced = IsChecked(IDC_CHECK_FORCED_IS_INTERLACED);
        Forcing.VideoParams.TopFieldFirst = IsChecked(IDC_CHECK_FORCED_IS_TFF);
    }
    if ((Forcing.UseRegion = IsChecked(IDC_CHECK_FORCE_REGION)))
    {
        int iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_FORCE_REGIONL, iTemp);
        Forcing.VideoParams.Region.left = iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_FORCE_REGIONT, iTemp);
        Forcing.VideoParams.Region.top = iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_FORCE_REGIONR, iTemp);
        Forcing.VideoParams.Region.right = iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_FORCE_REGIONB, iTemp);
        Forcing.VideoParams.Region.bottom = iTemp;
    }

    // conforming
    gsConformingParams Conforming;
    ZeroMemory(&Conforming, sizeof(Conforming));
    if ((Conforming.UseSize = IsChecked(IDC_CHECK_RESIZE)))
    {
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_WIDTH, Conforming.VideoParams.Width); 
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_HEIGHT, Conforming.VideoParams.Height); 
        if ((Conforming.UseAspect = IsChecked(IDC_CHECK_ASPECT)))
        {
            ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_ASPECTX, Conforming.VideoParams.AspectX); 
            ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_ASPECTY, Conforming.VideoParams.AspectY); 
        }
    }
    if ((Conforming.UseInterlaced = IsChecked(IDC_CHECK_USE_INTERLACE)))
    {
        Conforming.VideoParams.Interlaced = IsChecked(IDC_CHECK_IS_INTERLACED);
        Conforming.VideoParams.TopFieldFirst = IsChecked(IDC_CHECK_IS_TFF);
    }
    if ((Conforming.UseFrameDuration = IsChecked(IDC_CHECK_SPEED)))
    {
        int iTemp;
        ReadOK = ReadOK && GetIntFromEdit(IDC_EDIT_DURATION, iTemp); 
        Conforming.VideoParams.FrameDuration = (__int64)iTemp;
    }

    Conforming.ResizeMethod = (gsResizeMethods)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_RESIZE_METHODS), CB_GETCURSEL , 0, 0);
    Conforming.ResizeAlgorithm = (gsResizeAlgorithms)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_RESIZE_ALGO), CB_GETCURSEL , 0, 0);
    Conforming.DeinterlaceAlgorithm = (gsDeinterlaceAlgorithms)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_DEINTERLACE_ALGO), CB_GETCURSEL , 0, 0);
    Conforming.SpeedChangeAlgorithm = (gsSpeedChangeAlgorithms)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_SPEED_ALGO), CB_GETCURSEL , 0, 0);

    Conforming.UseVideoInfo2 = IsChecked(IDC_CHECK_VIH2);
    Conforming.EnableRGB32Output = IsChecked(IDC_CHECK_RGB);
    Conforming.EnableRGB24Output = IsChecked(IDC_CHECK_RGB24);
    Conforming.EnableYUY2Output = IsChecked(IDC_CHECK_YUV);
    Conforming.EnableYV12Output = IsChecked(IDC_CHECK_YV12);


    // input formats
    int InputFormatsMask = 0;
    InputFormatsMask |= IsChecked(IDC_CHECK_IN_RGB32) ? (int)ifRGB32 : 0;
    InputFormatsMask |= IsChecked(IDC_CHECK_IN_RGB24) ? (int)ifRGB24 : 0;
    InputFormatsMask |= IsChecked(IDC_CHECK_IN_YUV2) ? (int)ifYUY2 : 0;
    InputFormatsMask |= IsChecked(IDC_CHECK_IN_UYVY) ? (int)ifUYVY : 0;
    InputFormatsMask |= IsChecked(IDC_CHECK_IN_YV12) ? (int)ifYV12 : 0;
    InputFormatsMask |= IsChecked(IDC_CHECK_IN_HDYC) ? (int)ifHDYC : 0;

    if (!ReadOK)
    {
        MessageBox(m_hwnd, TEXT("Some fileds contains invalid values"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return E_FAIL;
    }
    hr = m_pFilterControl->SetInputParamsForcing(&Forcing);
    if (FAILED(hr)) 
    { 
        MessageBox(m_hwnd, TEXT("Cannot set Forcing parameters"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return hr; 
    }
    hr = m_pFilterControl->SetParams(&Conforming);
    if (FAILED(hr)) 
    { 
        MessageBox(m_hwnd, TEXT("Cannot set Conforming and Common parameters"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return hr; 
    }
    hr = m_pFilterControl->SetAllowedInputFormats(InputFormatsMask);
    if (FAILED(hr)) 
    { 
        MessageBox(m_hwnd, TEXT("Cannot set allowed input formats"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return hr; 
    }

    return S_OK;
} 
//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CgsVideoConformingProp::OnReceiveMessage(HWND hwnd,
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
                    case IDC_CHECK_FORCE_ASPECT:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_ASPECTX), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_ASPECTY), IsChecked);
                        break;
                    case IDC_CHECK_FORCE_INTERLACING:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_FORCED_IS_INTERLACED), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_FORCED_IS_TFF), IsChecked);
                        break;
                    case IDC_CHECK_FORCE_REGION:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONL), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONT), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONR), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_FORCE_REGIONB), IsChecked);
                        break;
                    case IDC_CHECK_RESIZE:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_WIDTH), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_HEIGHT), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_ASPECT), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTX), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTY), IsChecked);
                        break;
                    case IDC_CHECK_ASPECT:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTX), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_ASPECTY), IsChecked);
                        break;
                    case IDC_CHECK_USE_INTERLACE:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_IS_INTERLACED), IsChecked);
                        EnableWindow(GetDlgItem(m_Dlg, IDC_CHECK_IS_TFF), IsChecked);
                        break;
                    case IDC_CHECK_SPEED:
                        EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT_DURATION), IsChecked);
                        break;
                }

                return (LRESULT) 1;
            }
        }
    }
    return CBasePropertyPage::OnReceiveMessage(hwnd,uMsg,wParam,lParam);
} 
//------------------------------------------------------------------------------
bool CgsVideoConformingProp::GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value)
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
__inline void CgsVideoConformingProp::SetIntToEdit(int ControlID, int Value)
{
    TCHAR sz[100];
    _stprintf_s(sz, 100, TEXT("%d"), Value); 
    Edit_SetText(GetDlgItem(m_Dlg, ControlID), sz);		
}
//------------------------------------------------------------------------------
__inline bool CgsVideoConformingProp::IsChecked(int ControlID)
{
    return IsDlgButtonChecked(m_Dlg, ControlID) == BST_CHECKED ? TRUE : FALSE;
}
//------------------------------------------------------------------------------
__inline bool CgsVideoConformingProp::GetIntFromEdit(int ControlID, int &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(m_Dlg, ControlID), sz, 100);
    return _stscanf_s(sz, TEXT("%d"), &Value) != 0; 
}
//------------------------------------------------------------------------------
