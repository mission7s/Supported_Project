//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "gsVideoConforming_h.h"
#define AUTOLOCK_IS_KNOWN
#include "VclAnalogs.h"


//------------------------------------------------------------------------------
class CgsVideoConformingProp :	public CBasePropertyPage
{
protected:
	IgsVideoConforming2	*m_pFilterControl;
	bool				m_IgnoreDirty;

	HRESULT InitControlsState();
	bool GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value);
	__inline void SetIntToEdit(int ControlID, int Value);
	__inline bool IsChecked(int ControlID);
	__inline bool GetIntFromEdit(int ControlID, int &Value);

public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
	CgsVideoConformingProp(LPUNKNOWN lpunk, HRESULT *phr);

private:
    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg,WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
	HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void SetDirty();
};
