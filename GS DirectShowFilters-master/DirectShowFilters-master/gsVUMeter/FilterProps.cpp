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
#include "Logger.h"
#include <new>
using namespace std;

//  logging support
extern CLogger g_Logger;
#define LOG(x)	if (g_Logger.IsActive()) {g_Logger.Log x;}
#define LONGLONG2MSEC(value) (double((long double)value / 10000))

//------------------------------------------------------------------------------
CgsVUMeterDecoderProp::CgsVUMeterDecoderProp(LPUNKNOWN lpunk, HRESULT *phr)
                    : CBasePropertyPage(NAME("Prop"), lpunk, IDD_PROPPAGE_SMALL, IDS_STRING101),
                    m_Period(0),
                    m_pFilterControl(0)
{
    if (phr)
    {
        *phr = S_OK;
    }
}
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsVUMeterDecoderProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new(nothrow) CgsVUMeterDecoderProp(lpunk, phr);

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
void CgsVUMeterDecoderProp::SetDirty()
{
    m_bDirty = TRUE;

    if (m_pPageSite) {
        m_pPageSite->OnStatusChange(PROPPAGESTATUS_DIRTY);
    }
}
//------------------------------------------------------------------------------
// OnConnect
// Called when we connect to a transform filter
HRESULT CgsVUMeterDecoderProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(__uuidof(IgsVUMeterDecoder), (void **) &m_pFilterControl);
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
HRESULT CgsVUMeterDecoderProp::OnDisconnect()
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
HRESULT CgsVUMeterDecoderProp::OnActivate()
{
    InitCommonControls();
    CheckPointer(m_pFilterControl, E_POINTER);
    
    HRESULT hr;
    hr = m_pFilterControl->get_Period(&m_Period);
    if (FAILED(hr)) { return hr; }
    
    TCHAR sz[100];
    _stprintf_s(sz, 100, TEXT("%lg\0"), m_Period);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT1), sz);

    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CgsVUMeterDecoderProp::OnDeactivate(void)
{
    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CgsVUMeterDecoderProp::OnApplyChanges()
{
    CheckPointer(m_pFilterControl, E_POINTER);
    HRESULT hr;

    TCHAR sz[100];
    Edit_GetText(GetDlgItem(m_Dlg, IDC_EDIT1), sz, 100);
    if (_stscanf(sz, TEXT("%lg"), &m_Period) == 0) 
    { 
        MessageBox(m_hwnd, TEXT("Invalid Period property value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
    }
    hr = m_pFilterControl->put_Period(m_Period);
    if (FAILED(hr)) 
    { 
        {
            MessageBox(m_hwnd, TEXT("Cannot set Period property"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        }
        return hr; 
    }

    return S_OK;
} 
//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CgsVUMeterDecoderProp::OnReceiveMessage(HWND hwnd,
                                UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    switch (uMsg)
    {
        case WM_COMMAND:
        {
            if(LOWORD(wParam) == IDC_EDIT1 && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }
        }
    }
    return CBasePropertyPage::OnReceiveMessage(hwnd,uMsg,wParam,lParam);
} 
//------------------------------------------------------------------------------
//	Render properties
//------------------------------------------------------------------------------
CgsVUMeterRenderProp::CgsVUMeterRenderProp(LPUNKNOWN lpunk, HRESULT *phr)
                    : CBasePropertyPage(NAME("Prop"), lpunk, IDD_PROPPAGE_SMALL2, IDS_STRING101)
                    , m_pFilterControl(0)
                    , m_ChannelsVisible(8)
{
    if (phr)
    {
        *phr = S_OK;
    }
}
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsVUMeterRenderProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new(nothrow) CgsVUMeterRenderProp(lpunk, phr);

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
void CgsVUMeterRenderProp::SetDirty()
{
    m_bDirty = TRUE;

    if (m_pPageSite) {
        m_pPageSite->OnStatusChange(PROPPAGESTATUS_DIRTY);
    }
}
//------------------------------------------------------------------------------
// OnConnect
// Called when we connect to a transform filter
HRESULT CgsVUMeterRenderProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(__uuidof(IgsVUMeterRender), (void **) &m_pFilterControl);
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
HRESULT CgsVUMeterRenderProp::OnDisconnect()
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
HRESULT CgsVUMeterRenderProp::OnActivate()
{
    InitCommonControls();
    CheckPointer(m_pFilterControl, E_POINTER);
    
    HRESULT hr;
    
    hr = m_pFilterControl->RegisterWinMessage((LONG_PTR)m_Dlg, WM_USER + 1);
    if (FAILED(hr)) { return hr; }

    int Bars[8] = {IDC_PROGRESS1, IDC_PROGRESS2, IDC_PROGRESS3, IDC_PROGRESS4, IDC_PROGRESS5, IDC_PROGRESS6, IDC_PROGRESS7, IDC_PROGRESS8}; 

    for (int c = 0; c < 8; c++)
    {
        SendMessage(GetDlgItem(m_Dlg, Bars[c]), PBM_SETRANGE, 0, (LPARAM) MAKELPARAM (0, 100)); 
        SendMessage(GetDlgItem(m_Dlg, Bars[c]), PBM_SETBARCOLOR, 0, RGB(0, 0xd0, 0)); 
        SendMessage(GetDlgItem(m_Dlg, Bars[c]), PBM_SETBKCOLOR, 0, RGB(0, 0x30, 0)); 
    }
    m_ChannelsVisible = 8;
    SendMessage(GetDlgItem(m_Dlg, IDC_RADIO1), BM_SETCHECK , BST_CHECKED, 0); 
    m_UsePeak = true;

    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CgsVUMeterRenderProp::OnDeactivate(void)
{
    m_pFilterControl->UnregisterWinMessage((LONG_PTR)m_Dlg, WM_USER + 1);
    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CgsVUMeterRenderProp::OnApplyChanges()
{
    return S_OK;
} 
//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CgsVUMeterRenderProp::OnReceiveMessage(HWND hwnd,
                                UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    switch (uMsg)
    {
        case WM_USER + 1:
        {
            if(m_pFilterControl)
            {
                VUMeterSample Sample;
                HRESULT hr = m_pFilterControl->GetLastSample(&Sample);
                if (SUCCEEDED(hr))
                {
                    KillTimer(m_Dlg, 1);
                    PaintSample(&Sample);
                    //	set clear time to 3 * sample_duration
                    SetTimer(m_Dlg, 1, (int)((Sample.Stop - Sample.Start) * 1000. * 3.), NULL);
                }
                return (LRESULT) 1;
            }
            break;
        }
        case WM_COMMAND:
        {
            if(HIWORD(wParam) == BN_CLICKED && (LOWORD(wParam) == IDC_RADIO1 || LOWORD(wParam) == IDC_RADIO2))
            {
                m_UsePeak = (IsDlgButtonChecked(m_hwnd, IDC_RADIO1) == BST_CHECKED);
                return (LRESULT) 1;
            }
            break;
        }
        case WM_TIMER:
        {
            ClearMeter();
            KillTimer(m_Dlg, 1);
            return (LRESULT) 1;
        }
    }
    return CBasePropertyPage::OnReceiveMessage(hwnd, uMsg, wParam, lParam);
} 
//------------------------------------------------------------------------------
void CgsVUMeterRenderProp::ClearMeter()
{
    VUMeterSample Sample;
    int c;
    ZeroMemory(&Sample, sizeof(Sample));
    Sample.FullScale = 10;
    Sample.Count = m_ChannelsVisible;
    for (c = 0; c < 8; c++)
    {
        Sample.PeakLevel[c] = -Sample.FullScale;
        Sample.RMSLevel[c] = -Sample.FullScale;
    }
    PaintSample(&Sample);
    LOG((_T("Prop::ClearMeter. Line:%d"), __LINE__));

}
//------------------------------------------------------------------------------
HRESULT CgsVUMeterRenderProp::PaintSample(VUMeterSample *pSample)
{
    CheckPointer(pSample, E_POINTER);

    int Scale = (int)(pSample->FullScale / 2);
    int Bars[8] = {IDC_PROGRESS1, IDC_PROGRESS2, IDC_PROGRESS3, IDC_PROGRESS4, IDC_PROGRESS5, IDC_PROGRESS6, IDC_PROGRESS7, IDC_PROGRESS8}; 

    //	enable only active bars
    if (m_ChannelsVisible != pSample->Count)
    {
        for (int c = 0; c < 8; c++)
        {
            ShowWindow(GetDlgItem(m_Dlg, Bars[c]), c < pSample->Count ? SW_SHOW : SW_HIDE);
        }
        m_ChannelsVisible = pSample->Count;
        LOG((_T("Prop::PaintSample. New channels count:%d. Line:%d"), pSample->Count, __LINE__));
    }

    for (int c = 0; c < 8; c++)
    {

        int Position;
        if (m_UsePeak)
        {
            Position = (int)((Scale + pSample->PeakLevel[c]) * 100. / Scale);
        }
        else
        {
            Position = (int)((Scale + pSample->RMSLevel[c]) * 100. / Scale);
        }

        SendMessage(GetDlgItem(m_Dlg, Bars[c]), PBM_SETPOS, Position, 0); 
        //if (pSample->IsClipped[c])
        //{
        //	m_ClipBars[c]->MaxValue = 3. / GetLength();
        //	m_ClipBars[c]->Position = 0;
        //}
        //else if (m_ClipBars[c]->Position < m_ClipBars[c]->MaxValue)
        //{
        //	m_ClipBars[c]->Position ++;
        //}
    }	
    LOG((_T("Prop::PaintSample. Done. Line:%d"), __LINE__));

    return S_OK;
}
//------------------------------------------------------------------------------
