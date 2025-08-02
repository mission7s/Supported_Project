//---------------------------------------------------------------------------

#ifndef RControlUnit1H
#define RControlUnit1H
//---------------------------------------------------------------------------
#include <Classes.hpp>
#include <Controls.hpp>
#include <StdCtrls.hpp>
#include <Forms.hpp>

#include <dshow.h>
#include <comdef.h>
#include "../gsHikvisionCapture_h.h"

#define _DEF_FULL_SMARTPTR(int, iint) _COM_SMARTPTR_TYPEDEF(int, iint);  _COM_SMARTPTR_SPECIALIZE(int);

_DEF_FULL_SMARTPTR(IgsHikvisionCapture, __uuidof(IgsHikvisionCapture));
_DEF_FULL_SMARTPTR(IUnknown, __uuidof(IUnknown));
_DEF_FULL_SMARTPTR(IBindCtx, __uuidof(IBindCtx));
_DEF_FULL_SMARTPTR(IEnumMoniker, __uuidof(IEnumMoniker));
_DEF_FULL_SMARTPTR(IRunningObjectTable, __uuidof(IRunningObjectTable));
_DEF_FULL_SMARTPTR(IMediaPosition, __uuidof(IMediaPosition));
_DEF_FULL_SMARTPTR(IFilterGraph, __uuidof(IFilterGraph));

#define _DEF_FULL_SMARTPTR2(int) _DEF_FULL_SMARTPTR(int, __uuidof(int));
_DEF_FULL_SMARTPTR2(IEnumFilters);
_DEF_FULL_SMARTPTR2(IBaseFilter);

//---------------------------------------------------------------------------
class TForm1 : public TForm
{
__published:	// IDE-managed Components
	TButton *Button1;
	TButton *Button2;
	void __fastcall Button1Click(TObject *Sender);
	void __fastcall Button2Click(TObject *Sender);
private:	// User declarations
public:		// User declarations
	__fastcall TForm1(TComponent* Owner);
protected:
	HRESULT __fastcall GetControlInterface(AnsiString Prefix, IUnknown ** ppControl);
	HRESULT __fastcall GetControlInterfaceFromGraph(AnsiString Prefix, IgsHikvisionCapture ** ppControl);
};
//---------------------------------------------------------------------------
extern PACKAGE TForm1 *Form1;
//---------------------------------------------------------------------------
#endif
