//------------------------------------------------------------------------------
// Desc: Filter's property page definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "gsVUMeter_h.h"


class CgsVUMeterDecoderProp :	public CBasePropertyPage
{
protected:
	IgsVUMeterDecoder	*m_pFilterControl;
	double				m_Period;

public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
	CgsVUMeterDecoderProp(LPUNKNOWN lpunk, HRESULT *phr);

private:
    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg,WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
	HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void SetDirty();
};

class CgsVUMeterRenderProp :	public CBasePropertyPage
{
protected:
	IgsVUMeterRender	*m_pFilterControl;
	bool				m_UsePeak;
	int					m_ChannelsVisible;

	HRESULT PaintSample(VUMeterSample *pSample);
	void	ClearMeter(void);

public:
    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);
	CgsVUMeterRenderProp(LPUNKNOWN lpunk, HRESULT *phr);

private:
    INT_PTR OnReceiveMessage(HWND hwnd,UINT uMsg,WPARAM wParam,LPARAM lParam);
    HRESULT OnConnect(IUnknown *pUnknown);
	HRESULT OnActivate();
    HRESULT OnDisconnect();
    HRESULT OnDeactivate();
    HRESULT OnApplyChanges();

    void SetDirty();
};