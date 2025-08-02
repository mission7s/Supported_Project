//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "IgsFramerateFixer.h"

class CCgsFramerateFixerProp :	public CBasePropertyPage
{
protected:
	IgsFramerateFixer	*m_pFixer;
	REFERENCE_TIME      m_AvgTimePerFrame;
	REFERENCE_TIME      m_NewAvgTimePerFrame;
	bool				m_Enabled;
	bool				m_NewEnabled;

public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
	CCgsFramerateFixerProp(LPUNKNOWN lpunk, HRESULT *phr);

private:
    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg,WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
	HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void SetDirty();
};
