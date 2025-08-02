//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "gsImageOverlay_h.h"
#include "VCTools.h"
#include <new>
using namespace std;

#define OBJECT_TYPES_COUNT 6
//------------------------------------------------------------------------------
class CObjectProp : public GS_OVERLAY_OBJECT
{
public:
    DWORD ID;

    CObjectProp()
    {
        TextString	= NULL;
        Type		= otStillImage;
        Visible		= false;
        Alignment	= oaBottomLeft;
        X			= 0;
        Y			= 0;
        SafeArea	= 0;		
        FadeInMsec	= 0;
        FadeOutMsec = 0;
        FrameRate	= 0.;
        Looped		= TRUE;
        Alpha		= 255;
        Antialiasing = 1;
        FontName	= NULL;

    }
    CObjectProp(CObjectProp &Orig) : GS_OVERLAY_OBJECT(Orig)
    {
        TextString	= NULL;
        FontName	= NULL;

        *this = Orig;
    }
    ~CObjectProp()
    {
        if (TextString)
        {
            ::SysFreeString(TextString);
        }
        if (FontName)
        {
            ::SysFreeString(FontName);
        }
    }
    CObjectProp &operator=(CObjectProp &Right)
    {
        if (TextString)
        {
            ::SysFreeString(TextString);
            TextString = 0;
        }
        if (FontName)
        {
            ::SysFreeString(FontName);
            FontName = 0;
        }
        //	call inherited
        *((GS_OVERLAY_OBJECT *)this) = *((GS_OVERLAY_OBJECT *)&Right);

        if (Right.TextString)
        {
            //	copy string
            TextString = ::SysAllocStringByteLen((char*)Right.TextString, ::SysStringByteLen(Right.TextString));	
        }
        if (Right.FontName)
        {
            //	copy string
            FontName = ::SysAllocStringByteLen((char*)Right.FontName, ::SysStringByteLen(Right.FontName));	
        }
        ID = Right.ID;
        return *this;
    }
};
typedef std::auto_ptr<CObjectProp> CObjectPropPtr;
//------------------------------------------------------------------------------
class CObjectsList: public CCommonList<CObjectProp>
{
public:
    int IndexOfID(DWORD ID)
    {
        int i;
        for (i = 0; i < (int)m_List.size(); i++)
        {
            if (m_List[i]->ID == ID)
            {
                return i;
            }
        }
        return -1;
    }
};
//------------------------------------------------------------------------------
class CgsImageOverlayProp :	public CBasePropertyPage
{
protected:
    IgsImageOverlay		*m_pFilterControl;
    CObjectsList		m_List;
    HWND	m_ListWnd;
    bool	m_GuiLocked;
    int		m_ActivePropIndex;
    HWND    m_hCommonPage;
    HWND	m_hCurrentPage;
    HWND	m_hPages[OBJECT_TYPES_COUNT];

public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
    CgsImageOverlayProp(LPUNKNOWN lpunk, HRESULT *phr);

private:
    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg, WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
    HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void	RefreshListControl();
    void	ShowErrorMessage(HRESULT hr);
    int		GetPosition();
    int		SetPosition(int Index);
    HRESULT OpenDialogExecute(gsBSTR &FileName);
    HRESULT ChooseColorDialogExecute(GS_COLOR &Color);
    HRESULT ChooseFontDialogExecute(GS_COLOR &Color, gsBSTR &FontName, int &Style, int &FontSize);
    void	OnSelectItem(int Index);
    void	OnDeselectItem(int Index);
    void	SetRadioIndex(int Index);
    int		GetRadioIndex();
    static	INT_PTR CALLBACK InitDialogProc(HWND hwndDlg, UINT uMsg, WPARAM wParam, LPARAM lParam);
    INT_PTR CALLBACK PagesDialogProc(HWND hwndDlg, UINT uMsg, WPARAM wParam, LPARAM lParam);
    void	CreatePages();
    void	DestroyPages();
    bool	GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value);
    bool	GetDoubleValueFromEdit(HWND hDlg, int nIDDlgItem, double &Value);
    void	SetReadOnlyControlsValues(CObjectProp *pObject);

    void	SetDirty();
};
