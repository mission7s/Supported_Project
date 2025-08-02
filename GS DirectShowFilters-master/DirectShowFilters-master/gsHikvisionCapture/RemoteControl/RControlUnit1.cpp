//---------------------------------------------------------------------------

#include <vcl.h>
#pragma hdrstop

#include "RControlUnit1.h"
#include "RControlUnit2.h"

//---------------------------------------------------------------------------
#pragma package(smart_init)
#pragma resource "*.dfm"
TForm1 *Form1;
//---------------------------------------------------------------------------
void __stdcall _com_issue_error(HRESULT hr) throw(_com_error)
{
	throw _com_error(hr);
}
//---------------------------------------------------------------------------
__fastcall TForm1::TForm1(TComponent* Owner)
	: TForm(Owner)
{
}
//---------------------------------------------------------------------------
void __fastcall TForm1::Button1Click(TObject *Sender)
{
	HRESULT hr;
    IUnknownPtr pUnk;
    hr =  GetControlInterface("!IgsHikvisionCapture", &pUnk);
    if (FAILED(hr) || pUnk == NULL)
    {
     	return;
    }
    IgsHikvisionCapturePtr pControl = pUnk;
    IMediaPositionPtr pMC = pUnk;

	if (pControl == NULL)
    {
    	return;
    }
    CaptureParameters Params;
    hr = pControl->GetParam(&Params);

}
//---------------------------------------------------------------------------
HRESULT __fastcall TForm1::GetControlInterface(AnsiString Prefix, IUnknown ** ppControl)
{
	HRESULT hr;

    IRunningObjectTablePtr pROT;
    hr = GetRunningObjectTable(0, &pROT);
    if (FAILED(hr)) { return hr; }

    IBindCtxPtr pBindCtx;
    hr = CreateBindCtx(0, &pBindCtx);
    if (FAILED(hr)) { return hr; }

    IEnumMonikerPtr pEnum;
	hr = pROT->EnumRunning(&pEnum);
    if (FAILED(hr)) { return hr; }

    IMonikerPtr pMoniker;
    while (pEnum->Next(1, &pMoniker, 0) == S_OK)
    {
        WCHAR *displayName = NULL;
    	hr = pMoniker->GetDisplayName(pBindCtx, 0, &displayName);
	    if (FAILED(hr)) { return hr; }

        AnsiString Name = displayName;
        CoTaskMemFree(displayName);
        if (Name.Pos(Prefix) == 1)
        {
        	hr = pROT->GetObject(pMoniker, ppControl);
            return hr;
        }
    	pMoniker = 0;
    }
	return S_FALSE;

}
//---------------------------------------------------------------------------
HRESULT __fastcall TForm1::GetControlInterfaceFromGraph(AnsiString Prefix, IgsHikvisionCapture ** ppControl)
{
	HRESULT hr;
    IUnknownPtr pUnk;
    hr =  GetControlInterface(Prefix, &pUnk);
    if (FAILED(hr))
    {
     	return hr;
    }
    IFilterGraphPtr pGraph = pUnk;

	if (pGraph == NULL)
    {
    	return E_FAIL;
    }

	IgsHikvisionCapturePtr pControl;

    //	enum all filters
    {
        IEnumFiltersPtr pEnum;
        IBaseFilterPtr pFilter;
        ULONG cFetched;

        hr = pGraph->EnumFilters(&pEnum);
        if (SUCCEEDED(hr))
        {

            while(pEnum->Next(1, &pFilter, &cFetched) == S_OK)
            {
                pControl = pFilter;
                if (pControl != NULL)
                {
                 	break;
                }
                pFilter = 0;
            }
            pEnum = 0;
        }
    }

	if (pControl == NULL)
    {
    	return E_FAIL;
    }
    *ppControl = pControl.Detach();
    return S_OK;
}
//---------------------------------------------------------------------------
void __fastcall TForm1::Button2Click(TObject *Sender)
{
	HRESULT hr;
    IgsHikvisionCapturePtr pControl;
    hr =  GetControlInterfaceFromGraph("!IgsHikvisionCapture", &pControl);
    if (FAILED(hr) || pControl == NULL)
    {
     	return;
    }
    CaptureParameters Params;
    hr = pControl->GetParam(&Params);
    if (FAILED(hr))
    {
     	return;
    }
    if (Form2->EditParams(Params))
    {
	    hr = pControl->SetParam(&Params);
    }

}
//---------------------------------------------------------------------------

