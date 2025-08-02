//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include <streams.h>     // DirectShow (includes windows.h)
#include <windowsx.h>     
#include <commctrl.h>
#include "CgsFramerateFixerProp.h"
#include "resource.h"
#include <stdio.h>
#include <tchar.h>
#include "gsuids.h" 

//------------------------------------------------------------------------------
CCgsFramerateFixerProp::CCgsFramerateFixerProp(LPUNKNOWN lpunk, HRESULT *phr)
					: CBasePropertyPage(NAME("Prop"), lpunk, IDD_PROPPAGE1, IDS_STRINGPROPPAGETITLE),
					m_AvgTimePerFrame(0),
					m_NewAvgTimePerFrame(0),
					m_pFixer(0),
					m_Enabled(false),
					m_NewEnabled(false)
{
	if (phr)
	{
		*phr = S_OK;
	}
}
//------------------------------------------------------------------------------
CUnknown * WINAPI CCgsFramerateFixerProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new CCgsFramerateFixerProp(lpunk, phr);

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
void CCgsFramerateFixerProp::SetDirty()
{
    m_bDirty = TRUE;

    if (m_pPageSite) {
        m_pPageSite->OnStatusChange(PROPPAGESTATUS_DIRTY);
    }
}
//------------------------------------------------------------------------------
// OnConnect
// Called when we connect to a transform filter
HRESULT CCgsFramerateFixerProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(IID_IgsFramerateFixer, (void **) &m_pFixer);
    if (FAILED(hr)) 
	{
        return E_NOINTERFACE;
    }
    CheckPointer(m_pFixer, E_FAIL);
	return S_OK;
}
//------------------------------------------------------------------------------
// OnDisconnect
// Likewise called when we disconnect from a filter
HRESULT CCgsFramerateFixerProp::OnDisconnect()
{
    // Release of Interface after setting the appropriate old effect value
    if(m_pFixer)
    {
        m_pFixer->Release();
        m_pFixer = NULL;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
// OnActivate
// We are being activated
HRESULT CCgsFramerateFixerProp::OnActivate()
{
	/*
	INITCOMMONCONTROLSEX icc;
    icc.dwSize = sizeof(INITCOMMONCONTROLSEX);
    icc.dwICC = ICC_STANDARD_CLASSES;
    if (InitCommonControlsEx(&icc) == FALSE)
    {
        return E_FAIL;
    }*/
	InitCommonControls();
	CheckPointer(m_pFixer, E_POINTER);
	
	HRESULT hr;
	BOOL bProxy;
	hr = m_pFixer->get_Enabled(&bProxy);
	if (FAILED(hr)) { return hr; }
	m_Enabled = (bProxy != 0);
	hr = m_pFixer->get_AvgTimePerFrame(&m_AvgTimePerFrame);
	if (FAILED(hr)) { return hr; }
	
	CheckDlgButton(m_hwnd, IDC_CHECK1, m_Enabled ? BST_CHECKED : BST_UNCHECKED);

    TCHAR sz[100];
    _stprintf_s(sz, 100, TEXT("%I64d\0"), m_AvgTimePerFrame);
    Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT1), sz);

	EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT1), m_Enabled ? TRUE : FALSE);

    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CCgsFramerateFixerProp::OnDeactivate(void)
{
    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CCgsFramerateFixerProp::OnApplyChanges()
{
    CheckPointer(m_pFixer, E_POINTER);
	HRESULT hr;

	m_Enabled = (IsDlgButtonChecked(m_hwnd, IDC_CHECK1) == BST_CHECKED);
	hr = m_pFixer->put_Enabled((BOOL)m_Enabled);
	if (FAILED(hr)) 
	{ 
		if (hr == VFW_E_WRONG_STATE)
		{
			MessageBox(m_hwnd, TEXT("Cannot set Enabled property\r\nStop graph first"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
		}
		else
		{
			MessageBox(m_hwnd, TEXT("Cannot set Enabled property"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
		}
		return hr; 
	}
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(m_Dlg, IDC_EDIT1), sz, 100);
	if (_stscanf(sz, TEXT("%I64d\0"), &m_AvgTimePerFrame) == 0) 
	{ 
		MessageBox(m_hwnd, TEXT("Invalid AvgTimePerFrame property value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
	}
	hr = m_pFixer->put_AvgTimePerFrame(m_AvgTimePerFrame);
	if (FAILED(hr)) 
	{ 
		if (hr == VFW_E_WRONG_STATE)
		{
			MessageBox(m_hwnd, TEXT("Cannot set AvgTimePerFrame property\r\nStop graph first"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
		}
		else
		{
			MessageBox(m_hwnd, TEXT("Cannot set AvgTimePerFrame property"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
		}
		return hr; 
	}

    return S_OK;
} 
//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CCgsFramerateFixerProp::OnReceiveMessage(HWND hwnd,
                                UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    switch (uMsg)
    {
        case WM_COMMAND:
        {
			if(LOWORD(wParam) == IDC_CHECK1)
            {
				SetDirty();
				bool Checked = (IsDlgButtonChecked(m_hwnd, IDC_CHECK1) == BST_CHECKED);
				EnableWindow(GetDlgItem(m_Dlg, IDC_EDIT1), Checked ? TRUE : FALSE);
				return (LRESULT) 1;
			}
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
