//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "gsAudioConforming_h.h"


class CgsAudioConformingProp :	public CBasePropertyPage
{
protected:
    IgsAudioConforming2	*m_pFilterControl;
    bool				m_IgnoreDirty;
    int					m_MatrixStartIDC;

    HRESULT InitControlsState();
    bool GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value);
    __inline bool IsChecked(int ControlID);
    __inline void SetIntToEdit(int ControlID, int Value);
    __inline void SetFloatToEdit(int ControlID, float Value);
    __inline bool GetIntFromEdit(int ControlID, int &Value);
    __inline bool GetFloatFromEdit(int ControlID, float &Value);
    void SetMatrixVisibility(bool Enable);
    void SetMatrixText(TCHAR *Text);

public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
    CgsAudioConformingProp(LPUNKNOWN lpunk, HRESULT *phr);

private:
    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg,WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
    HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void SetDirty();
};
