//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "gsScenesDetector_h.h"
#define AUTOLOCK_IS_KNOWN
#include "VclAnalogs.h"


class CgsScenesDetectorProp :	public CBasePropertyPage,
                                public IgsScenesDetectorFilterCallback
{

public:
    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
    CgsScenesDetectorProp(LPUNKNOWN lpunk, HRESULT *phr);
    ~CgsScenesDetectorProp();

    //	callback interface for scene detector class
    HRESULT _stdcall  AtBegin();
    HRESULT _stdcall  AtEnd();
    HRESULT _stdcall  AtNewScene(LONGLONG Time, int CutKind, _CFrameImage *pImage, _CFrameImage *pPreviousImage);

protected:
    IgsScenesDetector	*m_pFilterControl;
    bool				m_IgnoreDirty;
    CCritSec			m_ScenesListLock; 
    LONGLONG			m_LastTime;

    BITMAPINFOHEADER	m_TargetImageHdr;
    _CFrameImage		m_TargetImage;

    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg,WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
    HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void SetDirty();
    HRESULT InitControlsState();
    HRESULT SetControlsState();
    bool	GetIntValueFromEdit(HWND hDlg, int nIDDlgItem, int &Value);
    bool	GetDoubleValueFromEdit(HWND hDlg, int nIDDlgItem, double &Value);
    bool	GetByteValueFromEdit(HWND hDlg, int nIDDlgItem, BYTE &Value);
    void	AddSceneToMemo(LONGLONG Time, int CutKind);
    HRESULT OpenDialogExecute(gsBSTR &FileName);
    HRESULT LoadBitmap(gsBSTR &FileName);
    HRESULT PaintBitmap(DRAWITEMSTRUCT *pDrawInfo);
    void	FreeBitmap();
};