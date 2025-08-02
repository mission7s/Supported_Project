//---------------------------------------------------------------------------

#ifndef PrompterDSUnit1H
#define PrompterDSUnit1H
//---------------------------------------------------------------------------
#include <Classes.hpp>
#include <Controls.hpp>
#include <StdCtrls.hpp>
#include <Forms.hpp>
#include "gsPushSourceGenerator_h.h"
#include "DXUtils.h"
#include <ComCtrls.hpp>
//#include "XPManifest.h"
#include <DavisList.h>
#include <TAutoLock.h>
#include <Buttons.hpp>

//---------------------------------------------------------------------------
// implement fake COM class  IgsPushSourceGeneratorCallback
class TForm1 : public TForm, IgsPushSourceGeneratorCallback
{
__published:	// IDE-managed Components
	TMemo *Memo1;
	TButton *Button1;
	TButton *Button2;
	TLabel *Label1;
	TEdit *EditSpeed;
	TLabel *Label2;
	TEdit *EditSize;
	TProgressBar *ProgressBarPrepare;
	TTrackBar *TrackBarSpeed;
	TButton *Button3;
	void __fastcall Button1Click(TObject *Sender);
	void __fastcall Button2Click(TObject *Sender);
	void __fastcall FormDestroy(TObject *Sender);
	void __fastcall FormClose(TObject *Sender, TCloseAction &Action);
	void __fastcall TrackBarSpeedChange(TObject *Sender);
	void __fastcall FormShow(TObject *Sender);
	void __fastcall Button3Click(TObject *Sender);
private:	// User declarations
public:		// User declarations
	__fastcall TForm1(TComponent* Owner);

    // IgsPushSourceGeneratorCallback implementation ======================
    // implement fake versions of IUnknown
	STDMETHODIMP_(ULONG) AddRef() {	return 2; };
	STDMETHODIMP_(ULONG) Release() { return 1; };
	virtual STDMETHODIMP QueryInterface(REFIID riid, void ** ppv)
	{
		if (riid == __uuidof(IgsPushSourceGeneratorCallback ) || riid == IID_IUnknown)
		{
			*ppv = (void *)this;
			return NOERROR;
		}
        //return E_NOINTERFACE;
		return TForm::QueryInterface(riid, ppv);
	};
    // main callback method
	STDMETHODIMP FillBuffer(IMediaSample *pSample, INT_PTR Cookie);
    // IgsPushSourceGeneratorCallback implementation ======================


protected:
	// graph
    IGraphBuilderPtr 	m_pGraph;
    DWORD				m_dwReg;
    // size of window 
    int					m_Width;
    int					m_Height;
    // framerate
    int					m_Fps;
    // font size
    int					m_FontSize;

    // internally used huge bitmap. All text printed in it before run
    BYTE				*m_pHugeImage;
    int					m_HugeHeight; // in pixels
    int					m_HugeImageSize; // in bytes
    bool 				m_bTopBottomBitmap; // layout
    int 				m_OneLineSize; // in bytes
    // interlineage
    int					m_LineHeight;  // in pixels
    // current position in pixels
    int					m_Position;
    int					m_MaxPosition;

	// critical section, protected following parameters
    TSmartPtrEx<TCriticalSection>	m_csLocker;
    // text speed in pixels per frame
    int					m_Speed;



	void __fastcall 	ClearGraph();
	HRESULT __fastcall 	BuildGraph();
	HRESULT __fastcall 	Start();
	HRESULT __fastcall 	MakeFullScreen(int FullScreenOnMonitorIndex);

};
//---------------------------------------------------------------------------
extern PACKAGE TForm1 *Form1;
//---------------------------------------------------------------------------
#endif
