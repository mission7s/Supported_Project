//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

//	turn off deprecated messages
#define _CRT_SECURE_NO_WARNINGS 1

#include <streams.h>     // DirectShow (includes windows.h)
#include <windowsx.h>     
#include <commctrl.h>
#include "FilterProps.h"
#include "resource.h"
#include <stdio.h>
#include <tchar.h>

#define CHECK_HR(hr) if (FAILED(hr)) { return hr;}
WCHAR *ObjectTypeNames[OBJECT_TYPES_COUNT] = {L"Still Image", L"Image Sequence", L"Rectangle", L"Text String", L"Timecode", L"Crawl line"};
WORD PagesIDs[OBJECT_TYPES_COUNT] = {IDD_PAGE_STILL, IDD_PAGE_SEQUENCE, IDD_PAGE_RECT, IDD_PAGE_TEXT_STRING, IDD_PAGE_TIMECODE, IDD_PAGE_CRAWL};
WCHAR *pFrameTypeNames[] = {L"Auto", L"Progressive", L"Top Field First", L"Bottom Field First"};

#define NOTIFY_MSG	WM_USER + 1

//------------------------------------------------------------------------------
__inline GS_COLOR CreateGS_COLOR(BYTE a, BYTE r, BYTE g, BYTE b)
{
    GS_COLOR New;
    New.A = a;
    New.R = r;
    New.G = g;
    New.B = b;
    return New;
}
//------------------------------------------------------------------------------
CgsImageOverlayProp::CgsImageOverlayProp(LPUNKNOWN lpunk, HRESULT *phr)
                    : CBasePropertyPage(NAME("Prop"), lpunk, IDD_PROPPAGE_LARGE, IDS_STRING101),
                    m_pFilterControl(0)
{
    if (phr)
    {
        *phr = S_OK;
    }
    m_GuiLocked = false;
}
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsImageOverlayProp::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);
    CUnknown *punk = new(nothrow) CgsImageOverlayProp(lpunk, phr);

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
void CgsImageOverlayProp::SetDirty()
{
    m_bDirty = TRUE;

    if (m_pPageSite) 
    {
        m_pPageSite->OnStatusChange(PROPPAGESTATUS_DIRTY);
    }
}
//------------------------------------------------------------------------------
// OnConnect
// Called when we connect to a transform filter
HRESULT CgsImageOverlayProp::OnConnect(IUnknown *pUnknown)
{
    CheckPointer(pUnknown, E_POINTER);
    HRESULT hr = pUnknown->QueryInterface(__uuidof(IgsImageOverlay), (void **) &m_pFilterControl);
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
HRESULT CgsImageOverlayProp::OnDisconnect()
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
HRESULT CgsImageOverlayProp::OnActivate()
{
    InitCommonControls();
    CheckPointer(m_pFilterControl, E_POINTER);
    m_ActivePropIndex = -1;

    m_ListWnd = GetDlgItem(m_Dlg, IDC_LIST1);
    CreatePages();

    //	set list view style
    LONG_PTR lVal = GetWindowLongPtr(m_ListWnd, GWL_STYLE);
    lVal = lVal & ~LVS_TYPEMASK | LVS_LIST | LVS_SHOWSELALWAYS;
    SetWindowLongPtr(m_ListWnd, GWL_STYLE, lVal);
    //	add checkboxes
    int ret = ListView_SetExtendedListViewStyle(m_ListWnd, LVS_EX_CHECKBOXES);
    SendMessage(GetDlgItem(m_hCommonPage, IDC_SLIDER_ALPHA), TBM_SETRANGE, (WPARAM) TRUE, (LPARAM) MAKELONG(0, 255));

    HRESULT hr;
    m_List.Clear();
    int Count = -1;
    hr = m_pFilterControl->GetCount(&Count);
    CHECK_HR(hr);
    int i;
    for (i = 0; i < Count; i++)
    {
        CObjectProp Object;
        hr = m_pFilterControl->GetObjectProp(i, &Object.ID, &Object);
        CHECK_HR(hr);
        m_List.Add(new CObjectProp(Object));
    }
    RefreshListControl();
    SetPosition(0);
    BOOL bEnabled = 0;
    hr = m_pFilterControl->GetEnabled(&bEnabled);
    CHECK_HR(hr);
    gsVideoFrameType Forced, Detected;
    hr = m_pFilterControl->GetFrameType(&Forced, &Detected);
    CHECK_HR(hr);

    //	set ranges
    SendMessage(GetDlgItem(m_Dlg, IDC_CHECK_ENABLED), BM_SETCHECK, WPARAM(bEnabled != 0 ? BST_CHECKED : BST_UNCHECKED), 0);
    SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_FRAMETYPE), CB_SETCURSEL, (WPARAM)Forced, 0);

    int Index = Detected;
    if (Index >=0 && Index < 4)
    {
        Edit_SetText(GetDlgItem(m_Dlg, IDC_EDIT_FRAMETYPE), pFrameTypeNames[Index]);
    }
    

    SendMessage(GetDlgItem(m_hCommonPage, IDC_SPIN_POS_X), UDM_SETRANGE32, -3000, 3000);
    SendMessage(GetDlgItem(m_hCommonPage, IDC_SPIN_POS_Y), UDM_SETRANGE32, -3000, 3000);
    SendMessage(GetDlgItem(m_hCommonPage, IDC_SPIN_SAFE), UDM_SETRANGE32, 0, 50);

    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_WIDTH), UDM_SETRANGE32, 0, 3000);
    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_HEIGHT), UDM_SETRANGE32, 0, 3000);
    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_STROKE_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_CORNERS_WIDTH), UDM_SETRANGE32, 0, 100);
    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_CORNERS_HEIGHT), UDM_SETRANGE32, 0, 100);
    SendMessage(GetDlgItem(m_hPages[(int)otRectangle], IDC_SPIN_STROKE_CORNERS_WIDTH), UDM_SETRANGE32, 0, 20);

    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_BACK_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_FONT_SIZE), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_STROKE_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_STROKE_CORNERS_WIDTH), UDM_SETRANGE32, 0, 20);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_SHADOW_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_SHADOW_OFFSET), UDM_SETRANGE32, 0, 20);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_SHADOW_ANGLE), UDM_SETRANGE32, 0, 360);
    SendMessage(GetDlgItem(m_hPages[(int)otTextString], IDC_SPIN_SHADOW_BLUR), UDM_SETRANGE32, 0, 30);

    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_BACK_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_FONT_SIZE), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_STROKE_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_STROKE_CORNERS_WIDTH), UDM_SETRANGE32, 0, 20);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_SHADOW_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_SHADOW_OFFSET), UDM_SETRANGE32, 0, 20);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_SHADOW_ANGLE), UDM_SETRANGE32, 0, 360);
    SendMessage(GetDlgItem(m_hPages[(int)otTimecode], IDC_SPIN_SHADOW_BLUR), UDM_SETRANGE32, 0, 30);

    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_BACK_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_FONT_SIZE), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_STROKE_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_STROKE_CORNERS_WIDTH), UDM_SETRANGE32, 0, 20);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_SHADOW_COLOR_A), UDM_SETRANGE32, 0, 255);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_SHADOW_OFFSET), UDM_SETRANGE32, 0, 20);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_SHADOW_ANGLE), UDM_SETRANGE32, 0, 360);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_SHADOW_BLUR), UDM_SETRANGE32, 0, 30);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_WIDTH), UDM_SETRANGE32, 0, 3000);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_HEIGHT), UDM_SETRANGE32, 0, 3000);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_OFFSET), UDM_SETRANGE32, -3000, 3000);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_SPEED), UDM_SETRANGE32, 0, 100);
    SendMessage(GetDlgItem(m_hPages[(int)otCrawl], IDC_SPIN_LOOPS), UDM_SETRANGE32, 0, 300);

    m_pFilterControl->RegisterNotifySink(m_Dlg, NOTIFY_MSG);
    return S_OK;
}
//------------------------------------------------------------------------------
// OnDeactivate
// We are being deactivated
HRESULT CgsImageOverlayProp::OnDeactivate(void)
{
    m_pFilterControl->UnregisterNotifySink(m_Dlg, NOTIFY_MSG);
    m_List.Clear();
    DestroyPages();
    return S_OK;
}
//------------------------------------------------------------------------------
// OnApplyChanges
// Apply any changes so far made
HRESULT CgsImageOverlayProp::OnApplyChanges()
{
    CheckPointer(m_pFilterControl, E_POINTER);
/*	HRESULT hr;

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
    }*/

    return S_OK;
} 
//------------------------------------------------------------------------------
//	helpers for Dialog procedures
#define SET_PROPS_ON_FILTER(PropVar)	\
                            hr = m_pFilterControl->SetObjectProp(PropVar.ID, &PropVar);		\
                            if (SUCCEEDED(hr))	\
                            {					\
                                *m_List[m_ActivePropIndex] = PropVar;	\
                                RefreshListControl();	\
                            }	\
                            else	\
                            {	\
                                ShowErrorMessage(hr);	\
                            }	
                            /*bool temp = m_GuiLocked;	\
                            m_GuiLocked = true;	\
                            OnSelectItem(m_ActivePropIndex);	\
                            m_GuiLocked = temp;*/

#define CHANGED_PARAM_INT(ParamName, PageWND, ControlID) \
                        int Val = 0;	\
                        if (GetIntValueFromEdit(PageWND, ControlID, Val)	 \
                            && m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())	\
                        {	\
                            CObjectProp NewProp(*m_List[m_ActivePropIndex]);	\
                            NewProp.ParamName = Val;	\
                            SET_PROPS_ON_FILTER(NewProp)	\
                            return (INT_PTR)TRUE;	\
                        }	

#define CHANGED_PARAM_DOUBLE(ParamName, PageWND, ControlID) \
                        double Val = 0;	\
                        if (GetDoubleValueFromEdit(PageWND, ControlID, Val)	 \
                            && m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())	\
                        {	\
                            CObjectProp NewProp(*m_List[m_ActivePropIndex]);	\
                            NewProp.ParamName = Val;	\
                            SET_PROPS_ON_FILTER(NewProp)	\
                            return (INT_PTR)TRUE;	\
                        }	

//------------------------------------------------------------------------------
// OnReceiveMessage
// Handles the messages for our property window
INT_PTR CgsImageOverlayProp::OnReceiveMessage(HWND hwnd,
                                UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    HRESULT hr;
    HWND hw = 0;
    switch (uMsg)
    {
        case NOTIFY_MSG:
            {
                switch (LOWORD(wParam))
                {
                    case nmObjectDisabled:
                        {
                            int Index = m_List.IndexOfID((DWORD)lParam);
                            if (Index != -1 && m_List[Index]->Visible)
                            {
                                m_List[Index]->Visible = false;
                                RefreshListControl();
                            }
                        }
                        return (INT_PTR)TRUE;
                }
            }
            break;

        case WM_COMMAND:
        {
            switch (LOWORD(wParam))
            {
                case IDC_BUTTON_ADD:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            gsBSTR FileName(L"");
                            hr = OpenDialogExecute(FileName);
                            if (hr != S_OK)
                            {
                                return (INT_PTR)TRUE;
                            }
                            CObjectProp Object;
                            Object.Type			= otStillImage;
                            Object.TextString	= FileName;
                            Object.Visible		= false;
                            Object.Alignment	= oaBottomLeft;
                            Object.Alpha		= 255;
                            Object.Looped		= TRUE;
                            Object.SafeArea		= 5;
                            Object.FadeInMsec	= 500;
                            Object.FadeOutMsec	= 500;
                            hr = m_pFilterControl->AddObject(&Object, &Object.ID);
                            if (SUCCEEDED(hr))
                            {
                                m_List.Add(new CObjectProp(Object));
                                RefreshListControl();
                                SetPosition(m_List.Count() - 1);
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_ADD2:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            gsBSTR FileName(L"");
                            hr = OpenDialogExecute(FileName);
                            if (hr != S_OK)
                            {
                                return (INT_PTR)TRUE;
                            }
                            CObjectProp Object;
                            Object.Type			= otImageSequence;
                            Object.TextString	= FileName;
                            Object.Visible		= false;
                            Object.Alignment	= oaBottomLeft;
                            Object.Alpha		= 255;
                            Object.FrameRate	= 25;
                            Object.Looped		= TRUE;
                            Object.SafeArea		= 5;
                            Object.FadeInMsec	= 500;
                            Object.FadeOutMsec	= 500;
                            Object.TurnOffAfter	= FALSE;
                            Object.FrameType	= ftProgressive;
                            hr = m_pFilterControl->AddObject(&Object, &Object.ID);
                            if (SUCCEEDED(hr))
                            {
                                m_List.Add(new CObjectProp(Object));
                                RefreshListControl();
                                SetPosition(m_List.Count() - 1);
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_ADD_RECTANGLE:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            CObjectProp Object;
                            Object.Type			= otRectangle;
                            Object.Visible		= false;
                            Object.Alignment	= oaBottomLeft;
                            Object.Alpha		= 255;
                            Object.FrameWidth	= 100;
                            Object.FrameHeight	= 50;
                            Object.InnerColor	= CreateGS_COLOR(255, 255, 255, 255);
                            Object.SafeArea		= 5;
                            Object.FadeInMsec	= 500;
                            Object.FadeOutMsec	= 500;
                            Object.StrokeWidth	= 0;
                            Object.CornerWidth	= 10;
                            Object.CornerHeight	= 10;
                            hr = m_pFilterControl->AddObject(&Object, &Object.ID);
                            if (SUCCEEDED(hr))
                            {
                                m_List.Add(new CObjectProp(Object));
                                RefreshListControl();
                                SetPosition(m_List.Count() - 1);
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_ADD_TEXT_STRING:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            CObjectProp Object;
                            Object.Type			= otTextString;
                            Object.Visible		= false;
                            Object.Alignment	= oaBottomLeft;
                            Object.Alpha		= 255;
                            Object.FadeInMsec	= 500;
                            Object.FadeOutMsec	= 500;
                            Object.InnerColor = CreateGS_COLOR(255, 255, 255, 255);
                            Object.FontName		= ::SysAllocString(L"Verdana");
                            Object.TextString	= ::SysAllocString(L"");
                            Object.FontSize		= 24;
                            Object.FontStyle	= fsRegular;
                            Object.OuterColor	= CreateGS_COLOR(255, 0, 0, 0);
                            Object.StrokeWidth	= 0;
                            Object.ShadowOffset = 0;
                            Object.ShadowAngle	= 135;
                            Object.ShadowBlur	= 0;
                            Object.BackColor	= CreateGS_COLOR(0, 0, 0, 0);
                            Object.ShadowColor	= CreateGS_COLOR(127, 0, 0, 0);
                            Object.SafeArea		= 5;
                            hr = m_pFilterControl->AddObject(&Object, &Object.ID);
                            if (SUCCEEDED(hr))
                            {
                                m_List.Add(new CObjectProp(Object));
                                RefreshListControl();
                                SetPosition(m_List.Count() - 1);
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_ADD_TIMECODE:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            CObjectProp Object;
                            Object.Type			= otTimecode;
                            Object.TimecodeType	= ttSmpte;
                            Object.Visible		= false;
                            Object.Alignment	= oaBottomLeft;
                            Object.Alpha		= 255;
                            Object.FadeInMsec	= 500;
                            Object.FadeOutMsec	= 500;
                            Object.InnerColor = CreateGS_COLOR(255, 255, 255, 255);
                            Object.FontName		= ::SysAllocString(L"Verdana");
                            Object.TextString	= ::SysAllocString(L"");
                            Object.FontSize		= 24;
                            Object.FontStyle	= fsRegular;
                            Object.OuterColor	= CreateGS_COLOR(255, 0, 0, 0);
                            Object.StrokeWidth	= 0;
                            Object.ShadowOffset = 0;
                            Object.ShadowAngle	= 135;
                            Object.ShadowBlur	= 0;
                            Object.BackColor	= CreateGS_COLOR(0, 0, 0, 0);
                            Object.ShadowColor	= CreateGS_COLOR(127, 0, 0, 0);
                            Object.SafeArea		= 5;
                            Object.TimecodeOffset = 0.;
                            hr = m_pFilterControl->AddObject(&Object, &Object.ID);
                            if (SUCCEEDED(hr))
                            {
                                m_List.Add(new CObjectProp(Object));
                                RefreshListControl();
                                SetPosition(m_List.Count() - 1);
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_ADD_CRAWL:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            CObjectProp Object;
                            Object.Type			= otCrawl;
                            Object.Visible		= false;
                            Object.Alignment	= oaBottomLeft;
                            Object.Alpha		= 255;
                            Object.FadeInMsec	= 500;
                            Object.FadeOutMsec	= 500;
                            Object.InnerColor = CreateGS_COLOR(255, 255, 255, 255);
                            Object.FontName		= ::SysAllocString(L"Verdana");
                            Object.TextString	= ::SysAllocString(L"");
                            Object.FontSize		= 24;
                            Object.FontStyle	= fsRegular;
                            Object.OuterColor	= CreateGS_COLOR(255, 0, 0, 0);
                            Object.StrokeWidth	= 0;
                            Object.ShadowOffset = 0;
                            Object.ShadowAngle	= 135;
                            Object.ShadowBlur	= 0;
                            Object.BackColor	= CreateGS_COLOR(0, 0, 0, 0);
                            Object.ShadowColor	= CreateGS_COLOR(127, 0, 0, 0);
                            Object.SafeArea		= 5;
                            Object.Speed		= 2;
                            Object.RepeatTimes	 = 0;
                            Object.FrameWidth	 = 0;
                            Object.FrameHeight	 = 0;
                            Object.VerticalOffset = 0;
                            Object.InsertEmptyPageInFront = TRUE;
                            Object.AddEmptyPageAtEnd = TRUE;
                            hr = m_pFilterControl->AddObject(&Object, &Object.ID);
                            if (SUCCEEDED(hr))
                            {
                                m_List.Add(new CObjectProp(Object));
                                RefreshListControl();
                                SetPosition(m_List.Count() - 1);
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;

                case IDC_BUTTON_UP:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            //	get selected index
                            int Index = GetPosition();
                            if (Index != -1 && Index > 0 && Index < m_List.Count())
                            {
                                hr = m_pFilterControl->MoveObject(m_List[Index]->ID, Index - 1);
                                if (SUCCEEDED(hr))
                                {
                                    m_List.Move(Index, Index - 1);
                                    RefreshListControl();
                                    SetPosition(Index - 1);
                                }
                                else
                                {
                                    ShowErrorMessage(hr);
                                }
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_DOWN:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            //	get selected index
                            int Index = GetPosition();
                            if (Index != -1 && Index >= 0 && Index < m_List.Count() - 1)
                            {
                                hr = m_pFilterControl->MoveObject(m_List[Index]->ID, Index + 2);
                                if (SUCCEEDED(hr))
                                {
                                    m_List.Move(Index, Index + 2);
                                    RefreshListControl();
                                    SetPosition(Index + 1);
                                }
                                else
                                {
                                    ShowErrorMessage(hr);
                                }
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_BUTTON_DELETE:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            //	get selected index
                            int Index = GetPosition();
                            if (Index != -1 && Index >= 0 && Index < m_List.Count())
                            {
                                hr = m_pFilterControl->DeleteObject(m_List[Index]->ID);
                                if (SUCCEEDED(hr))
                                {
                                    m_List.Delete(Index);
                                    RefreshListControl();
                                    OnDeselectItem(-1);
                                }
                                else
                                {
                                    ShowErrorMessage(hr);
                                }
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
                case IDC_CHECK_ENABLED:
                        if (HIWORD(wParam) == BN_CLICKED)
                        {
                            //	get state
                            bool Enabled = SendMessage(GetDlgItem(m_Dlg, IDC_CHECK_ENABLED), BM_GETCHECK, 0, 0) == BST_CHECKED;
                            hr = m_pFilterControl->SetEnabled(Enabled ? 1 : 0);
                            if (SUCCEEDED(hr))
                            {
                                //	Change GUI visibility
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;

            }
            case IDC_COMBO_FRAMETYPE:
                        if (HIWORD(wParam) == CBN_SELCHANGE )
                        {
                            int Index = (int)SendMessage(GetDlgItem(m_Dlg, IDC_COMBO_FRAMETYPE), CB_GETCURSEL , 0, 0);
                            if (Index == CB_ERR || Index < 0 || Index > 3)
                            {
                                return (INT_PTR)TRUE;
                            }
                            hr = m_pFilterControl->SetFrameType((gsVideoFrameType)Index);
                            if (SUCCEEDED(hr))
                            {
                                //	Change GUI visibility
                            }
                            else
                            {
                                ShowErrorMessage(hr);
                            }
                            return (INT_PTR)TRUE;
                        }
                        break;
/*			if(LOWORD(wParam) == IDC_BUTTON1 && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }*/
            break;
        }
        case WM_NOTIFY:
            switch (((LPNMHDR)lParam)->idFrom)
            {
                case IDC_LIST1:
                    //	list item changed
                    if (!m_GuiLocked && ((LPNMHDR)lParam)->code == LVN_ITEMCHANGED)
                    {
                        LPNMLISTVIEW pnmv = (LPNMLISTVIEW) lParam;
                        int Index = pnmv->iItem;
                        if (Index >= 0 && Index < m_List.Count())
                        {
                            //	checked changed?
                            if ((pnmv->uChanged & LVIF_STATE) && (pnmv->uNewState & LVIS_STATEIMAGEMASK))
                            {
                                bool Visible = (((pnmv->uNewState & LVIS_STATEIMAGEMASK) >> 12) - 1) > 0; //1 based index
                                if (Visible != (m_List[Index]->Visible != 0))
                                {
                                    // update
                                    m_List[Index]->Visible = Visible;
                                    hr = m_pFilterControl->SetObjectProp((DWORD)pnmv->lParam, m_List[Index]);
                                    if (FAILED(hr))
                                    {
                                        m_List[Index]->Visible = !Visible;
                                        ShowErrorMessage(hr);
                                    }
                                }
                            }
                            //	selected changed?
                            if ((pnmv->uChanged & LVIF_STATE) && ((pnmv->uNewState | pnmv->uOldState) & LVIS_SELECTED))
                            {
                                if (pnmv->uNewState & LVIS_SELECTED)
                                {
                                    //	Selected
                                    OnSelectItem(Index);
                                }
                                else
                                {
                                    // deselected
                                    OnDeselectItem(Index);

                                }
                            }
                            return (INT_PTR)TRUE;
                        }
                    }
                    break;

            }	// end of notify switch
            break;
    }
    return CBasePropertyPage::OnReceiveMessage(hwnd, uMsg, wParam, lParam);
} 
//------------------------------------------------------------------------------
void CgsImageOverlayProp::RefreshListControl()
{
    bool CurLock = m_GuiLocked;
    m_GuiLocked = true;
    int SelIndex = GetPosition();
    ListView_DeleteAllItems(m_ListWnd);
    int i;
    int Index;
    LVITEM Item;
    memset(&Item, 0, sizeof(Item));
    Item.mask = LVIF_PARAM | LVIF_TEXT;
    TCHAR sz[256];
    for (i = 0; i < m_List.Count(); i++)
    {
        Item.iItem = i;
        _stprintf_s(sz, 255, TEXT("%ls [%d]\0"), ObjectTypeNames[(int)m_List[i]->Type], m_List[i]->ID);
        Item.pszText = sz;
        Item.lParam = m_List[i]->ID;
        Index = ListView_InsertItem(m_ListWnd, &Item);
        if (Index != -1 && m_List[i]->Visible)
        {
            ListView_SetCheckState(m_ListWnd, Index, 1);
        }
    }
    if (SelIndex != -1)
    {
        SetPosition(SelIndex);
    }
    m_GuiLocked = CurLock;

}
//------------------------------------------------------------------------------
void CgsImageOverlayProp::ShowErrorMessage(HRESULT hr)
{
    WCHAR buf[100];
    wsprintf(buf, L"Filter refused action. hr=%08X", hr);
    MessageBox(m_hwnd, buf, TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
}
//------------------------------------------------------------------------------
int CgsImageOverlayProp::GetPosition()
{
    return ListView_GetSelectionMark(m_ListWnd);
}
//------------------------------------------------------------------------------
int CgsImageOverlayProp::SetPosition(int Index)
{
    ListView_SetSelectionMark(m_ListWnd, Index);
    ListView_SetItemState(m_ListWnd, Index, LVIS_SELECTED, LVIS_SELECTED);
    if (Index == -1)
    {
        // now clear
        ListView_SetItemState(m_ListWnd, Index, 0, LVIS_SELECTED);
    }
    return Index;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlayProp::ChooseColorDialogExecute(GS_COLOR &Color)
{
    CHOOSECOLOR info;       // common dialog box structure
    static COLORREF CustColors[16];

    // Initialize struct
    ZeroMemory(&info, sizeof(info));
    info.lStructSize = sizeof(info);
    info.hwndOwner = NULL;
    info.Flags = CC_RGBINIT;
    info.lpCustColors = CustColors;
    info.rgbResult = RGB(Color.R, Color.G, Color.B);

    // Display the Open dialog box. 

    if (ChooseColorW(&info) == TRUE)
    {
        Color.R = GetRValue(info.rgbResult);
        Color.G = GetGValue(info.rgbResult);
        Color.B = GetBValue(info.rgbResult);
    }
    else
    {
        return S_FALSE;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlayProp::OpenDialogExecute(gsBSTR &FileName)
{
    OPENFILENAMEW ofn;       // common dialog box structure
    WCHAR szFile[MAX_PATH]; // buffer for file name
    szFile[0] = '\0';

    if (FileName != L"")
    {
        wcsncpy((WCHAR*)&FileName, szFile, sizeof(szFile));
        
    }
    // Initialize OPENFILENAME
    ZeroMemory(&ofn, sizeof(ofn));
    ofn.lStructSize = sizeof(ofn);
    ofn.hwndOwner = NULL;
    ofn.lpstrFile = szFile;
    ofn.nMaxFile = sizeof(szFile);
    ofn.lpstrFilter = L"Images\0*.BMP;*.GIF;*.JPEG;*.PNG;*.TIFF;*.Exif;*.WMF;*.EMF\0";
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
void CgsImageOverlayProp::OnSelectItem(int Index)
{
    if (Index < 0 || Index >= m_List.Count())
    {
        return;
    }
    CObjectProp *pObject = m_List[Index];
    TCHAR sz[100];
    m_hCurrentPage = m_hPages[(int)pObject->Type];

    SetRadioIndex((int)pObject->Alignment);
    SendMessage(GetDlgItem(m_hCommonPage, IDC_SLIDER_ALPHA), TBM_SETPOS, TRUE, (DWORD)pObject->Alpha); 
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->Alpha);
    Static_SetText(GetDlgItem(m_hCommonPage, IDC_STATIC_ALPHA1), sz);

    _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->X);
    Static_SetText(GetDlgItem(m_hCommonPage, IDC_EDIT_POS_X), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->Y);
    Static_SetText(GetDlgItem(m_hCommonPage, IDC_EDIT_POS_Y), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->SafeArea);
    Static_SetText(GetDlgItem(m_hCommonPage, IDC_EDIT_SAFE), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->FadeInMsec);
    Static_SetText(GetDlgItem(m_hCommonPage, IDC_EDIT_FADE_IN), sz);
    _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->FadeOutMsec);
    Static_SetText(GetDlgItem(m_hCommonPage, IDC_EDIT_FADE_OUT), sz);

    switch ((int)pObject->Type)
    {
        case otImageSequence:
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT1), pObject->TextString);
            _stprintf_s(sz, 100, TEXT("%g\0"), pObject->FrameRate);
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT2), sz);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_LOOPED), pObject->Looped ? BST_CHECKED : BST_UNCHECKED);
            SendMessage(GetDlgItem(m_hCurrentPage, IDC_COMBO_FRAMETYPE_SEQ), CB_SETCURSEL , (int)pObject->FrameType, 0);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_TURN_OFF), pObject->TurnOffAfter ? BST_CHECKED : BST_UNCHECKED);
            break;
        case otStillImage:
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT1), pObject->TextString);
            break;
        case otRectangle:
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->InnerColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->FrameWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->FrameHeight);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_HEIGHT), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->CornerWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_CORNERS_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->CornerHeight);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_CORNERS_HEIGHT), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->StrokeWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->OuterColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_A), sz);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_ANTIALIASING), pObject->Antialiasing ? BST_CHECKED : BST_UNCHECKED);
            break;
        case otTextString:
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->InnerColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_A), sz);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_ANTIALIASING), pObject->Antialiasing ? BST_CHECKED : BST_UNCHECKED);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->BackColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_BACK_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->StrokeWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->OuterColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_A), sz);
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_TEXT_STRING), pObject->TextString);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowOffset);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_OFFSET), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowAngle);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_ANGLE), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowBlur);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_BLUR), sz);
            break;
        case otTimecode:
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->InnerColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_A), sz);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_ANTIALIASING), pObject->Antialiasing ? BST_CHECKED : BST_UNCHECKED);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->BackColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_BACK_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->StrokeWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->OuterColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowOffset);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_OFFSET), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowAngle);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_ANGLE), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowBlur);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_BLUR), sz);
            SendMessage(GetDlgItem(m_hCurrentPage, IDC_COMBO_TIMECODE_TYPE), CB_SETCURSEL , (int)pObject->TimecodeType, 0);
            _stprintf_s(sz, 100, TEXT("%g\0"), pObject->TimecodeOffset);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_TIMECODE_OFFSET), sz);
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_PREFIX_STRING), pObject->TextString);

            break;
        case otCrawl:
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->InnerColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_A), sz);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_ANTIALIASING), pObject->Antialiasing ? BST_CHECKED : BST_UNCHECKED);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->BackColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_BACK_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->StrokeWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->OuterColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_A), sz);
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_TEXT_STRING), pObject->TextString);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowColor.A);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_A), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowOffset);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_OFFSET), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowAngle);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_ANGLE), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->ShadowBlur);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_BLUR), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->FrameWidth);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_WIDTH), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->FrameHeight);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_HEIGHT), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->VerticalOffset);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_OFFSET), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->Speed);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SPEED), sz);
            _stprintf_s(sz, 100, TEXT("%d\0"), (int)pObject->RepeatTimes);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_LOOPS), sz);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_BLANK_AT_START), pObject->InsertEmptyPageInFront ? BST_CHECKED : BST_UNCHECKED);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_BLANK_AT_END), pObject->AddEmptyPageAtEnd ? BST_CHECKED : BST_UNCHECKED);
            Button_SetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_TURN_OFF), pObject->TurnOffAfter ? BST_CHECKED : BST_UNCHECKED);
            break;

    }
    SetReadOnlyControlsValues(pObject);

    BOOL bret;
    bret = ShowWindow(m_hCommonPage, SW_SHOW);
    bret = ShowWindow(m_hPages[(int)pObject->Type], SW_SHOW);
    m_ActivePropIndex = Index;
}
//------------------------------------------------------------------------------
void CgsImageOverlayProp::SetReadOnlyControlsValues(CObjectProp *pObject)
{
    TCHAR sz[100];
    if (!pObject)
    {
        return;
    }

    switch ((int)pObject->Type)
    {
        case otRectangle:
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->InnerColor.R, (int)pObject->InnerColor.G, (int)pObject->InnerColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->OuterColor.R, (int)pObject->OuterColor.G, (int)pObject->OuterColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_RGB), sz);
            break;
        case otTextString:
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->InnerColor.R, (int)pObject->InnerColor.G, (int)pObject->InnerColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->BackColor.R, (int)pObject->BackColor.G, (int)pObject->BackColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_BACK_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->OuterColor.R, (int)pObject->OuterColor.G, (int)pObject->OuterColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%ls, %dpt\0"), pObject->FontName, (int)pObject->FontSize);
            if (pObject->FontStyle & fsBold)
            {
                gsBSTR Str = sz;
                _stprintf_s(sz, 100, TEXT("%ls, Bold\0"), Str);
            }
            if (pObject->FontStyle & fsItalic)
            {
                gsBSTR Str = sz;
                _stprintf_s(sz, 100, TEXT("%ls, Italic\0"), Str);
            }
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_FONT_NAME), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->ShadowColor.R, (int)pObject->ShadowColor.G, (int)pObject->ShadowColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_RGB), sz);
            break;
        case otTimecode:
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->InnerColor.R, (int)pObject->InnerColor.G, (int)pObject->InnerColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->BackColor.R, (int)pObject->BackColor.G, (int)pObject->BackColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_BACK_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->OuterColor.R, (int)pObject->OuterColor.G, (int)pObject->OuterColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%ls, %dpt\0"), pObject->FontName, (int)pObject->FontSize);
            if (pObject->FontStyle & fsBold)
            {
                gsBSTR Str = sz;
                _stprintf_s(sz, 100, TEXT("%ls, Bold\0"), Str);
            }
            if (pObject->FontStyle & fsItalic)
            {
                gsBSTR Str = sz;
                _stprintf_s(sz, 100, TEXT("%ls, Italic\0"), Str);
            }
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_FONT_NAME), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->ShadowColor.R, (int)pObject->ShadowColor.G, (int)pObject->ShadowColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_RGB), sz);
            break;
        case otCrawl:
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->InnerColor.R, (int)pObject->InnerColor.G, (int)pObject->InnerColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->BackColor.R, (int)pObject->BackColor.G, (int)pObject->BackColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_BACK_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->OuterColor.R, (int)pObject->OuterColor.G, (int)pObject->OuterColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_STROKE_COLOR_RGB), sz);
            _stprintf_s(sz, 100, TEXT("%ls, %dpt\0"), pObject->FontName, (int)pObject->FontSize);
            if (pObject->FontStyle & fsBold)
            {
                gsBSTR Str = sz;
                _stprintf_s(sz, 100, TEXT("%ls, Bold\0"), Str);
            }
            if (pObject->FontStyle & fsItalic)
            {
                gsBSTR Str = sz;
                _stprintf_s(sz, 100, TEXT("%ls, Italic\0"), Str);
            }
            Edit_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_FONT_NAME), sz);
            _stprintf_s(sz, 100, TEXT("%d:%d:%d\0"), (int)pObject->ShadowColor.R, (int)pObject->ShadowColor.G, (int)pObject->ShadowColor.B);
            Static_SetText(GetDlgItem(m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_RGB), sz);
            break;
    }
}
//------------------------------------------------------------------------------
void CgsImageOverlayProp::OnDeselectItem(int Index)
{
    BOOL bret;
    bret = ShowWindow(m_hCommonPage, SW_HIDE);
    int i;
    for (i = 0; i < OBJECT_TYPES_COUNT; i++)
    {
        bret = ShowWindow(m_hPages[i], SW_HIDE);
    }
    m_ActivePropIndex = -1;

}
//------------------------------------------------------------------------------
void CgsImageOverlayProp::SetRadioIndex(int Index)
{
    int i;
    for (i = 0; i < 10; i++)
    {
        Button_SetCheck(GetDlgItem(m_hCommonPage, IDC_RADIO1 + i), BST_UNCHECKED);
    }
    if (Index >= 0 && Index < 10)
    {
        Button_SetCheck(GetDlgItem(m_hCommonPage, IDC_RADIO1 + Index), BST_CHECKED);
    }
    EnableWindow(GetDlgItem(m_hCommonPage, IDC_EDIT_POS_X), Index == 9 ? TRUE : FALSE);
    EnableWindow(GetDlgItem(m_hCommonPage, IDC_SPIN_POS_X), Index == 9 ? TRUE : FALSE);
    EnableWindow(GetDlgItem(m_hCommonPage, IDC_EDIT_POS_Y), Index == 9 ? TRUE : FALSE);
    EnableWindow(GetDlgItem(m_hCommonPage, IDC_SPIN_POS_Y), Index == 9 ? TRUE : FALSE);

}
//------------------------------------------------------------------------------
int CgsImageOverlayProp::GetRadioIndex()
{
    int i;
    for (i = 0; i < 10; i++)
    {
        if (Button_GetCheck(GetDlgItem(m_hCommonPage, IDC_RADIO1 + i)) == BST_CHECKED)
        {
            return i;
        }
    }
    return -1;
}
//------------------------------------------------------------------------------
void CgsImageOverlayProp::CreatePages()
{

    HWND hMainWnd = m_hwnd;
    HINSTANCE hInstance = 0;
    BOOL bret = GetModuleHandleEx(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCTSTR)ObjectTypeNames, &hInstance);

    //	get position of anchor control
    WINDOWPLACEMENT placement;
    GetWindowPlacement(GetDlgItem(m_Dlg, IDC_COMMON_ANCOR), &placement);
    int X, Y;
    X = placement.rcNormalPosition.left;
    Y = placement.rcNormalPosition.top;

    //	create common props page
    m_hCommonPage = CreateDialog(hInstance, MAKEINTRESOURCE(IDD_PAGE_COMMON), hMainWnd, (DLGPROC)InitDialogProc);
    if (m_hCommonPage)
    {
        SetWindowLongPtr(m_hCommonPage, DWLP_USER, (LONG_PTR)this);
        SetWindowPos(m_hCommonPage, HWND_TOP, X, Y, 0, 0, SWP_NOSIZE);
    }
    //	calculate position of other pages
    WINDOWINFO WinInfo;
    GetWindowInfo(m_hCommonPage, &WinInfo); 
    GetWindowPlacement(m_hCommonPage, &placement);
    int YDelta = WinInfo.rcWindow.top - placement.rcNormalPosition.top;
    Y = WinInfo.rcWindow.bottom - YDelta + 4;

    //	create other props pages
    int i;
    for (i = 0; i < OBJECT_TYPES_COUNT; i++)
    {
        m_hPages[i] = CreateDialog(hInstance, MAKEINTRESOURCE(PagesIDs[i]), hMainWnd, (DLGPROC)InitDialogProc);
        if (m_hPages[i])
        {
            SetWindowLongPtr(m_hPages[i], DWLP_USER, (LONG_PTR)this);
            SetWindowPos(m_hPages[i], HWND_TOP, X, Y, 0, 0, SWP_NOSIZE);
        }
    }

    //	init comboboxes
    HWND hCombo = GetDlgItem(m_hPages[(int)otTimecode], IDC_COMBO_TIMECODE_TYPE);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"Frames");
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"SMPTE");
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"SMPTE Drop Frame");
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) L"SMPTE Drop Frame Last");

    hCombo = GetDlgItem(m_hPages[(int)otImageSequence], IDC_COMBO_FRAMETYPE_SEQ);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[0]);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[1]);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[2]);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[3]);

    hCombo = GetDlgItem(m_Dlg, IDC_COMBO_FRAMETYPE);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[0]);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[1]);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[2]);
    SendMessage(hCombo, CB_ADDSTRING, 0, (LPARAM) pFrameTypeNames[3]);

}
//------------------------------------------------------------------------------
void CgsImageOverlayProp::DestroyPages()
{
    if (m_hCommonPage)
    {
        DestroyWindow(m_hCommonPage);
        m_hCommonPage = 0;
    }
    int i;
    for (i = 0; i < OBJECT_TYPES_COUNT; i++)
    {
        DestroyWindow(m_hPages[i]);
        m_hPages[i] = 0;
    }
}
//------------------------------------------------------------------------------
INT_PTR CALLBACK CgsImageOverlayProp::InitDialogProc(HWND hwndDlg, UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    if (hwndDlg)
    {
        CgsImageOverlayProp *pObject = (CgsImageOverlayProp*) GetWindowLongPtr(hwndDlg, DWLP_USER);
        if (pObject)
        {
            return pObject->PagesDialogProc(hwndDlg, uMsg, wParam, lParam);
        }	
    }
    return FALSE;
}
//------------------------------------------------------------------------------
INT_PTR CALLBACK CgsImageOverlayProp::PagesDialogProc(HWND hwndDlg, UINT uMsg, WPARAM wParam, LPARAM lParam)
{
    HRESULT hr;
    HWND hw;
    if (m_GuiLocked)
    {
        return 0;
    }
    switch (uMsg)
    {
        case WM_HSCROLL:
        {
            if ((LPARAM)(hw = GetDlgItem(m_hCommonPage, IDC_SLIDER_ALPHA)) == lParam)
            {
                if (m_ActivePropIndex != -1)
                {
                        DWORD dwPos = (DWORD)SendMessage(hw, TBM_GETPOS, 0, 0); 
                        {
                            TCHAR sz[100];
                            _stprintf_s(sz, 100, TEXT("%d\0"), (int)dwPos);
                            Static_SetText(GetDlgItem(m_hCommonPage, IDC_STATIC_ALPHA1), sz);
                        }

                        if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                        {
                            CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                            NewProp.Alpha = (BYTE)dwPos;
                            SET_PROPS_ON_FILTER(NewProp)
                            return (INT_PTR)TRUE;
                        }
                }
            }
            break;
        }
        case WM_VSCROLL:
        {
            break;
        }
        case WM_COMMAND:
        {
            switch (LOWORD(wParam))
            {
                case IDC_BUTTON_FONT:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_FONT), FALSE);
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                gsBSTR gsFontName = NewProp.FontName;
                                hr = ChooseFontDialogExecute(NewProp.InnerColor, gsFontName, NewProp.FontStyle, NewProp.FontSize);
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_FONT), TRUE);
                                if (hr != S_OK)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                if (NewProp.FontName)
                                {
                                    ::SysFreeString(NewProp.FontName);
                                    NewProp.FontName = gsFontName.Copy();
                                }
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_BUTTON_COLOR:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_COLOR), FALSE);
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                hr = ChooseColorDialogExecute(NewProp.InnerColor);
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_COLOR), TRUE);
                                if (hr != S_OK)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_BUTTON_STROKE_COLOR:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_STROKE_COLOR), FALSE);
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                hr = ChooseColorDialogExecute(NewProp.OuterColor);
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_STROKE_COLOR), TRUE);
                                if (hr != S_OK)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_BUTTON_BACK_COLOR:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_BACK_COLOR), FALSE);
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                hr = ChooseColorDialogExecute(NewProp.BackColor);
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_BACK_COLOR), TRUE);
                                if (hr != S_OK)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_BUTTON_SHADOW_COLOR:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_SHADOW_COLOR), FALSE);
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                hr = ChooseColorDialogExecute(NewProp.ShadowColor);
                                EnableWindow(GetDlgItem(m_hCurrentPage, IDC_BUTTON_SHADOW_COLOR), TRUE);
                                if (hr != S_OK)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_COMBO_TIMECODE_TYPE:
                        if (HIWORD(wParam) == CBN_SELCHANGE && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                int Index = (int)SendMessage(GetDlgItem(m_hCurrentPage, IDC_COMBO_TIMECODE_TYPE), CB_GETCURSEL , 0, 0);
                                if (Index == CB_ERR || Index < 0 || Index > 3)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                NewProp.TimecodeType = (gsTimecodeType)Index;
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_COMBO_FRAMETYPE_SEQ:
                        if (HIWORD(wParam) == CBN_SELCHANGE && m_ActivePropIndex != -1)
                        {
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                int Index = (int)SendMessage(GetDlgItem(m_hCurrentPage, IDC_COMBO_FRAMETYPE_SEQ), CB_GETCURSEL , 0, 0);
                                if (Index == CB_ERR || Index < 0 || Index > 3)
                                {
                                    return (INT_PTR)TRUE;
                                }
                                NewProp.FrameType = (gsVideoFrameType)Index;
                                SET_PROPS_ON_FILTER(NewProp)
                                // show changes
                                SetReadOnlyControlsValues(&NewProp);
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;				
                case IDC_EDIT2:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_DOUBLE(FrameRate, m_hCurrentPage, IDC_EDIT2)
                    }
                    break;
                case IDC_EDIT_POS_X:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(X, m_hCommonPage, IDC_EDIT_POS_X)
                    }
                    break;
                case IDC_EDIT_POS_Y:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(Y, m_hCommonPage, IDC_EDIT_POS_Y)
                    }
                    break;
                case IDC_EDIT_SAFE:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(SafeArea, m_hCommonPage, IDC_EDIT_SAFE)
                    }
                    break;
                case IDC_EDIT_FADE_IN:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(FadeInMsec, m_hCommonPage, IDC_EDIT_FADE_IN)
                    }
                    break;
                case IDC_EDIT_FADE_OUT:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(FadeOutMsec, m_hCommonPage, IDC_EDIT_FADE_OUT)
                    }
                    break;
                case IDC_EDIT_WIDTH:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(FrameWidth, m_hCurrentPage, IDC_EDIT_WIDTH)
                    }
                    break;
                case IDC_EDIT_HEIGHT:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(FrameHeight, m_hCurrentPage, IDC_EDIT_HEIGHT)
                    }
                    break;
                case IDC_EDIT_CORNERS_WIDTH:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(CornerWidth, m_hCurrentPage, IDC_EDIT_CORNERS_WIDTH)
                    }
                    break;
                case IDC_EDIT_CORNERS_HEIGHT:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(CornerHeight, m_hCurrentPage, IDC_EDIT_CORNERS_HEIGHT)
                    }
                    break;
                case IDC_EDIT_COLOR_A:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(InnerColor.A, m_hCurrentPage, IDC_EDIT_COLOR_A)
                    }
                    break;
                case IDC_EDIT_STROKE_WIDTH:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(StrokeWidth, m_hCurrentPage, IDC_EDIT_STROKE_WIDTH)
                    }
                    break;
                case IDC_EDIT_STROKE_COLOR_A:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(OuterColor.A, m_hCurrentPage, IDC_EDIT_STROKE_COLOR_A)
                    }
                    break;
                case IDC_EDIT_BACK_COLOR_A:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(BackColor.A, m_hCurrentPage, IDC_EDIT_BACK_COLOR_A)
                    }
                    break;
                case IDC_EDIT_TEXT_STRING:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                        {
                            HWND hWnd = GetDlgItem(m_hCurrentPage, IDC_EDIT_TEXT_STRING);
                            int TextSize = Edit_GetTextLength(hWnd) + 1;
                            wchar_t *pBuf = new wchar_t[TextSize];
                            Edit_GetText(hWnd, pBuf, TextSize);
                            CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                            if (NewProp.TextString)
                            {
                                ::SysFreeString(NewProp.TextString);
                            }
                            NewProp.TextString = ::SysAllocString(pBuf);
                            delete[] pBuf;
                            SET_PROPS_ON_FILTER(NewProp)
                            return (INT_PTR)TRUE;
                        }
                    }
                    break;
                case IDC_EDIT_PREFIX_STRING:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                        {
                            HWND hWnd = GetDlgItem(m_hCurrentPage, IDC_EDIT_PREFIX_STRING);
                            int TextSize = Edit_GetTextLength(hWnd) + 1;
                            wchar_t *pBuf = new wchar_t[TextSize];
                            Edit_GetText(hWnd, pBuf, TextSize);
                            CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                            if (NewProp.TextString)
                            {
                                ::SysFreeString(NewProp.TextString);
                            }
                            NewProp.TextString = ::SysAllocString(pBuf);
                            delete[] pBuf;
                            SET_PROPS_ON_FILTER(NewProp)
                            return (INT_PTR)TRUE;
                        }
                    }
                    break;
                case IDC_EDIT_SHADOW_COLOR_A:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(ShadowColor.A, m_hCurrentPage, IDC_EDIT_SHADOW_COLOR_A)
                    }
                    break;
                case IDC_EDIT_SHADOW_OFFSET:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(ShadowOffset, m_hCurrentPage, IDC_EDIT_SHADOW_OFFSET)
                    }
                    break;
                case IDC_EDIT_SHADOW_ANGLE:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(ShadowAngle, m_hCurrentPage, IDC_EDIT_SHADOW_ANGLE)
                    }
                    break;
                case IDC_EDIT_SHADOW_BLUR:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(ShadowBlur, m_hCurrentPage, IDC_EDIT_SHADOW_BLUR)
                    }
                    break;
                case IDC_EDIT_TIMECODE_OFFSET:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_DOUBLE(TimecodeOffset, m_hCurrentPage, IDC_EDIT_TIMECODE_OFFSET)
                    }
                    break;
                case IDC_EDIT_OFFSET:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(VerticalOffset, m_hCurrentPage, IDC_EDIT_OFFSET)
                    }
                    break;
                case IDC_EDIT_SPEED:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(Speed, m_hCurrentPage, IDC_EDIT_SPEED)
                    }
                    break;
                case IDC_EDIT_LOOPS:
                    if (HIWORD(wParam) == EN_CHANGE && m_ActivePropIndex != -1)
                    {
                        CHANGED_PARAM_INT(RepeatTimes, m_hCurrentPage, IDC_EDIT_LOOPS)
                    }
                    break;

                case IDC_RADIO1:
                case IDC_RADIO2:
                case IDC_RADIO3:
                case IDC_RADIO4:
                case IDC_RADIO5:
                case IDC_RADIO6:
                case IDC_RADIO7:
                case IDC_RADIO8:
                case IDC_RADIO9:
                case IDC_RADIO10:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            int AlIndex = GetRadioIndex();
                            EnableWindow(GetDlgItem(m_hCommonPage, IDC_EDIT_POS_X), AlIndex == 9 ? TRUE : FALSE);
                            EnableWindow(GetDlgItem(m_hCommonPage, IDC_SPIN_POS_X), AlIndex == 9 ? TRUE : FALSE);
                            EnableWindow(GetDlgItem(m_hCommonPage, IDC_EDIT_POS_Y), AlIndex == 9 ? TRUE : FALSE);
                            EnableWindow(GetDlgItem(m_hCommonPage, IDC_SPIN_POS_Y), AlIndex == 9 ? TRUE : FALSE);							if (AlIndex != -1 && m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                NewProp.Alignment = (ObjectAlignment)AlIndex;
                                SET_PROPS_ON_FILTER(NewProp)
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_CHECK_LOOPED:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            //	get state
                            bool Checked = Button_GetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_LOOPED)) == BST_CHECKED;
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                NewProp.Looped = Checked ? 1 : 0;
                                SET_PROPS_ON_FILTER(NewProp)
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_CHECK_ANTIALIASING:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            //	get state
                            bool Checked = Button_GetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_ANTIALIASING)) == BST_CHECKED;
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                NewProp.Antialiasing = Checked ? 1 : 0;
                                SET_PROPS_ON_FILTER(NewProp)
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_CHECK_BLANK_AT_START:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            //	get state
                            bool Checked = Button_GetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_BLANK_AT_START)) == BST_CHECKED;
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                NewProp.InsertEmptyPageInFront = Checked ? 1 : 0;
                                SET_PROPS_ON_FILTER(NewProp)
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_CHECK_BLANK_AT_END:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            //	get state
                            bool Checked = Button_GetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_BLANK_AT_END)) == BST_CHECKED;
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                NewProp.AddEmptyPageAtEnd = Checked ? 1 : 0;
                                SET_PROPS_ON_FILTER(NewProp)
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;
                case IDC_CHECK_TURN_OFF:
                        if (HIWORD(wParam) == BN_CLICKED && m_ActivePropIndex != -1)
                        {
                            //	get state
                            bool Checked = Button_GetCheck(GetDlgItem(m_hCurrentPage, IDC_CHECK_TURN_OFF)) == BST_CHECKED;
                            if (m_ActivePropIndex >= 0 && m_ActivePropIndex < m_List.Count())
                            {
                                CObjectProp NewProp(*m_List[m_ActivePropIndex]);
                                NewProp.TurnOffAfter = Checked ? 1 : 0;
                                SET_PROPS_ON_FILTER(NewProp)
                                return (INT_PTR)TRUE;
                            }
                        }
                        break;

            }
/*			if(LOWORD(wParam) == IDC_BUTTON1 && HIWORD(wParam) == EN_CHANGE)
            {
                SetDirty();
                return (LRESULT) 1;
            }*/
            break;
        }
        case WM_NOTIFY:
            //switch (((LPNMHDR)lParam)->idFrom)
            //{
            //}	// end of notify switch
            break;
    }

    return FALSE;
}
//------------------------------------------------------------------------------
bool CgsImageOverlayProp::GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(hDlg, nIDDlgItem), sz, 100);
    if (_tcslen(sz) == 0)
    {
        return false;
    }
    if (_stscanf(sz, TEXT("%d\0"), &Value) == 0) 
    { 
        MessageBox(m_hwnd, TEXT("Invalid value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return false;
    }
    return true;
}
//------------------------------------------------------------------------------
bool CgsImageOverlayProp::GetDoubleValueFromEdit(HWND hDlg, int nIDDlgItem, double &Value)
{
    TCHAR sz[100];
    Edit_GetText(GetDlgItem(hDlg, nIDDlgItem), sz, 100);
    if (_tcslen(sz) == 0)
    {
        return false;
    }
    if (_stscanf(sz, TEXT("%lg\0"), &Value) == 0) 
    { 
        MessageBox(m_hwnd, TEXT("Invalid value"), TEXT("Error"), MB_OK | MB_ICONEXCLAMATION); 
        return false;
    }
    return true;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlayProp::ChooseFontDialogExecute(GS_COLOR &Color, 
                                                     gsBSTR &FontName, int &Style, 
                                                     int &FontSize)
{

    CHOOSEFONT info;       // common dialog box structure
    LOGFONT CurFont;
    
    // Initialize struct
    ZeroMemory(&info, sizeof(info));
    info.lStructSize = sizeof(info);
    info.hwndOwner = NULL;
    info.lpLogFont = &CurFont;
    info.Flags = CF_SCREENFONTS /*| CF_EFFECTS*/ | CF_INITTOLOGFONTSTRUCT | CF_FORCEFONTEXIST;
    info.rgbColors = RGB(Color.R, Color.G, Color.B);

    ZeroMemory(&CurFont, sizeof(CurFont));
    wcsncpy(CurFont.lfFaceName, FontName, LF_FACESIZE); 
    CurFont.lfItalic = Style & fsItalic ? TRUE : FALSE;
    CurFont.lfUnderline = Style & fsUnderline ? TRUE : FALSE;
    CurFont.lfStrikeOut = Style & fsStrikeout ? TRUE : FALSE;
    CurFont.lfWeight  = Style & fsBold ? FW_BOLD : FW_REGULAR;
    HDC hDC = GetDC(NULL);
    CurFont.lfHeight = -MulDiv(FontSize, GetDeviceCaps(hDC, LOGPIXELSY), 72);
    ReleaseDC(NULL, hDC);

    // Display the Open dialog box. 

    if (ChooseFont(&info) == TRUE)
    {
        Color.R = GetRValue(info.rgbColors);
        Color.G = GetGValue(info.rgbColors);
        Color.B = GetBValue(info.rgbColors);
        Style = 0;
        Style |= CurFont.lfItalic ? fsItalic : 0;
        Style |= CurFont.lfUnderline ? fsUnderline : 0;
        Style |= CurFont.lfStrikeOut ? fsStrikeout : 0;
        Style |= CurFont.lfWeight == FW_BOLD ? fsBold : fsRegular;
        FontName = CurFont.lfFaceName;
        FontSize = info.iPointSize / 10;
    }
    else
    {
        return S_FALSE;
    }

    return S_OK;
}
//------------------------------------------------------------------------------
