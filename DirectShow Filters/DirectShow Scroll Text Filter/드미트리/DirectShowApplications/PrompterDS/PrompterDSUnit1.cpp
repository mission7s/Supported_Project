//---------------------------------------------------------------------------

#include <vcl.h>
#pragma hdrstop
#include <algorithm.h>
#include <math.h>

#include "PrompterDSUnit1.h"
//---------------------------------------------------------------------------
#pragma package(smart_init)
#pragma resource "*.dfm"
TForm1 *Form1;

// helpers
#define CHECK_RETURN(hr) if (FAILED(hr)) {return E_FAIL;}
#define CHECK_OBJECT_RETURN(ptr) if ((ptr) == NULL) {return E_FAIL;}

// define smart pointer type
_DEF_FULL_SMARTPTR2(IgsPushSourceGenerator);
//---------------------------------------------------------------------------
__fastcall TForm1::TForm1(TComponent* Owner)
	: TForm(Owner)
{
	// init COM
	CoInitialize(NULL);
    m_dwReg = 0;
    m_pHugeImage = 0;
}
//---------------------------------------------------------------------------
void __fastcall TForm1::FormDestroy(TObject *Sender)
{
    SAFE_ADELETE(m_pHugeImage);
	// deinit COM
	CoUninitialize();
}
//---------------------------------------------------------------------------
void __fastcall TForm1::ClearGraph()
{
	if (m_dwReg)
    {
     	RemoveGraphFromRot(m_dwReg);
    }
	m_pGraph = NULL;
}
//---------------------------------------------------------------------------
// prepare graph and text
HRESULT __fastcall TForm1::Start()
{
	HRESULT hr;
    SAFE_ADELETE(m_pHugeImage);

    // set window dimensions and framerate of stream
    m_Width = Monitor->Width;
    m_Height = Monitor->Height;
    m_Fps = 60;
    // detect screen refresh rate
    HDC dc = CreateCompatibleDC(NULL);
    int FrameRate = GetDeviceCaps(dc, VREFRESH);
    if (FrameRate > 1) // 0 or 1 is "default"
    {
     	m_Fps = FrameRate;
        ShowMessage(String(FrameRate));
    }
    DeleteDC(dc);

    ProgressBarPrepare->Position = 0;

    m_FontSize = EditSize->Text.ToInt();

    //reset position
    m_Position = 0;


    //prepare temp Memo used here for text wrapping
    TSmartPtr<TMemo> pTemplateMemo(new TMemo(this));
    pTemplateMemo->Parent = this;
    pTemplateMemo->Visible = false;

    pTemplateMemo->Font->Name = "Verdana";  // font family
    pTemplateMemo->Font->Size = m_FontSize;
    pTemplateMemo->ClientWidth = m_Width;
    pTemplateMemo->ClientHeight = m_Height;
    pTemplateMemo->WordWrap = true;
    pTemplateMemo->Text = Memo1->Text;

    // print wrapped text in bitmap

    // calculate whole height = text + one blank screen rounded to lineheight

    // get line height
    m_LineHeight = m_FontSize * 1.3;
    m_HugeHeight = pTemplateMemo->Lines->Count * m_LineHeight + m_Height;

    // create small bitmap with height rounded to LineHeigh
    // we will print text in it several lines at once,
    // copy it to huge bitmap, move pointer in huge bitmap and repeat
    // so iat the end we will have buffer of Huge bitmap contain whole text image 
    TSmartPtrEx<Graphics::TBitmap> pBitmap;
    
    // adjust temp bitmap
    pBitmap->HandleType = bmDIB;
    pBitmap->PixelFormat = pf24bit; 
    pBitmap->Canvas->Font = pTemplateMemo->Font;
	pBitmap->Width = m_Width;
    // round to line height
    pBitmap->Height = m_LineHeight * (int)ceil((double)m_Height / m_LineHeight);

    // round to pBitmap->Height to get integer count of "windows" inside huge bitmap
    m_HugeHeight = pBitmap->Height * (int)ceil((double)m_HugeHeight / pBitmap->Height);
    
    ProgressBarPrepare->Max = pTemplateMemo->Lines->Count - 1;
    m_OneLineSize = abs((int)pBitmap->ScanLine[0] - (int)pBitmap->ScanLine[1]);
    int BitmapSize = m_OneLineSize * pBitmap->Height;
    m_HugeImageSize = m_OneLineSize * m_HugeHeight;
    m_pHugeImage = new BYTE[m_HugeImageSize];
    
    // set max position to show up to last line of huge buffer
    m_MaxPosition = m_HugeHeight - m_Height;

    // this variant sets max position to show last line of text
    m_MaxPosition = (pTemplateMemo->Lines->Count - 1) * m_LineHeight;
    if (m_MaxPosition < 0)
    {
     	m_MaxPosition = 0;
    }
    
    // prepare for loop
    m_bTopBottomBitmap = (int)pBitmap->ScanLine[0] < (int)pBitmap->ScanLine[pBitmap->Height - 1];
    void *pBitmapBits = (void*)min((int)pBitmap->ScanLine[0], (int)pBitmap->ScanLine[pBitmap->Height - 1]);
    int LoopCount = m_HugeHeight / pBitmap->Height;
    int LinesPerScreen = pBitmap->Height / m_LineHeight; 
    // cycle by screens
    for (int i = 0; i < LoopCount; i++)
    {
       	//print text in bitmap

    	// set solid to fill background
	    pBitmap->Canvas->Brush->Style = bsSolid;
	    pBitmap->Canvas->FillRect(TRect(0, 0, pBitmap->Width, pBitmap->Height));
	    // set clear to make text non opaque
	    pBitmap->Canvas->Brush->Style = bsClear;
        // TextOut cannot handle multiline text so use loop
        for (int j = -1; j < LinesPerScreen; j++) // -1 to print overlapped elements
        {
        	int LineInd = i * LinesPerScreen + j;
        	if (LineInd >= 0 && LineInd < pTemplateMemo->Lines->Count)
            {
             	pBitmap->Canvas->TextOut(0, j * m_LineHeight, pTemplateMemo->Lines->Strings[LineInd]);
	            ProgressBarPrepare->Position = LineInd;
            }
        }
        // copy bits to huge bitmap
        // if topbottom
        void *pDest = m_pHugeImage + i * BitmapSize;
        if (!m_bTopBottomBitmap)
        {
        	pDest = m_pHugeImage + (m_HugeImageSize - (i + 1) * BitmapSize);
        }
        memcpy(pDest, pBitmapBits, BitmapSize);
    }
    
    // build playback graph
    hr = BuildGraph();
	CHECK_RETURN(hr);

    AddGraphToRot(m_pGraph, m_dwReg);
    
    IMediaControlPtr pMC = m_pGraph;
	CHECK_OBJECT_RETURN(pMC);

    pMC->Run();
	CHECK_RETURN(hr);

    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __fastcall TForm1::BuildGraph()
{
	ClearGraph();

    HRESULT hr;
    hr = m_pGraph.CreateInstance(CLSID_FilterGraph);
    CHECK_RETURN(hr);

    IBaseFilterPtr pBase;
    hr = AddFilterByCLSID(m_pGraph, CLSID_gsPushSourceGenerator, NULL, &pBase);
    CHECK_RETURN(hr);

	IgsPushSourceGeneratorPtr pGenerator = pBase;
    CHECK_OBJECT_RETURN(pGenerator);

    // Set desired stream type
    // default type is RGB24 video
    AM_MEDIA_TYPE mt;
    memset(&mt, 0, sizeof(mt));
    hr = pGenerator->GetParam(&mt); // do not forget to FreeMediaType after use
    CHECK_RETURN(hr);

    VIDEOINFOHEADER *pVH = (VIDEOINFOHEADER*) mt.pbFormat;
    if (!pVH)
    {
    	FreeMediaType(mt);
    	return E_FAIL;
    }
    // we can set here any type as we want
    // for example 16 rgb MEDIASUBTYPE_RGB565 for less memory consumption
    // but do not forget to change pVH->bmiHeader.biBitCount and  pBitmap->PixelFormat
    mt.subtype =  MEDIASUBTYPE_RGB24;

    pVH->AvgTimePerFrame = NANO / m_Fps;
    pVH->bmiHeader.biWidth = m_Width;
    pVH->bmiHeader.biHeight = m_Height;
    pVH->bmiHeader.biPlanes = 1;
    pVH->bmiHeader.biBitCount = 24;
    // calculate new image size
    pVH->bmiHeader.biSizeImage = DIBSIZE(pVH->bmiHeader);
    // copy to mediatype's field
    mt.lSampleSize = pVH->bmiHeader.biSizeImage;

    hr = pGenerator->SetParam(&mt);
   	FreeMediaType(mt);
    CHECK_RETURN(hr);

    // register callback
    hr = pGenerator->SetCallback(this, 0);
    CHECK_RETURN(hr);

    IPinPtr pPin;
    hr = GetPin(pBase, PINDIR_OUTPUT, &pPin, 0);
    CHECK_RETURN(hr);

	hr = m_pGraph->Render(pPin);
    CHECK_RETURN(hr);

	return S_OK;        
}
//---------------------------------------------------------------------------
// Main callback method called by Push Source filter
// Media sample is ready for delivery so we have to fill it with image
STDMETHODIMP TForm1::FillBuffer(IMediaSample *pSample, INT_PTR Cookie)
{
	CHECK_OBJECT_RETURN(pSample);

    // Get address of first copy line
    // if topbottom
    void *pSrcBits = m_pHugeImage + m_Position * m_OneLineSize;
    if (!m_bTopBottomBitmap)
    {
     	pSrcBits = m_pHugeImage + (m_HugeHeight - m_Height - m_Position) * m_OneLineSize;
    }
    // get mediasample buffer address and size
    BYTE *pBuffer = NULL;
    HRESULT hr;
    hr = pSample->GetPointer(&pBuffer);
    CHECK_RETURN(hr);
    long BufSize = pSample->GetActualDataLength();
    if (pBuffer == 0 || BufSize == 0)
    {
     	return E_FAIL;
    }
    // copy portion of our bitmap to mediasample
    //memset(pBuffer, random(256), BufSize);
    memcpy(pBuffer, pSrcBits, BufSize);

    // adjust position
    TAutoLock Lock(m_csLocker);
	m_Position += m_Speed;
    // check limits
    if (m_Position < 0)
    {
     	m_Position = 0;
    }
    if (m_Position > m_MaxPosition)
    {
     	m_Position = m_MaxPosition;
    }

 	return S_OK;
}
//---------------------------------------------------------------------------
void __fastcall TForm1::Button1Click(TObject *Sender)
{
	HRESULT hr = Start();

    if (FAILED(hr))
    {
        ShowMessage("Failed");
    }
}
//---------------------------------------------------------------------------
void __fastcall TForm1::Button2Click(TObject *Sender)
{
	ProgressBarPrepare->Position = 0;
    IMediaControlPtr pMC = m_pGraph;
    if (pMC)
    {
     	pMC->Stop();
	}
	ClearGraph();	
}
//---------------------------------------------------------------------------
void __fastcall TForm1::FormClose(TObject *Sender, TCloseAction &Action)
{
	ClearGraph();	
}
//---------------------------------------------------------------------------

void __fastcall TForm1::TrackBarSpeedChange(TObject *Sender)
{
	// protect
    TAutoLock Lock(m_csLocker);
    m_Speed = TrackBarSpeed->Position;
    EditSpeed->Text = m_Speed;
}
//---------------------------------------------------------------------------

void __fastcall TForm1::FormShow(TObject *Sender)
{
	TrackBarSpeed->OnChange(NULL);	
}
//---------------------------------------------------------------------------
HRESULT __fastcall TForm1::MakeFullScreen(int FullScreenOnMonitorIndex)
{
	CHECK_OBJECT_RETURN(m_pGraph);
    HRESULT hr;
	//	find monitor index
    int i;
    int MonitorIndex = -1;
    for (i = 0; i < Screen->MonitorCount; i++)
    {
        if (Screen->Monitors[i]->MonitorNum == FullScreenOnMonitorIndex)
        {
            MonitorIndex = i;
            break;
        }
    }
	IVideoWindowPtr pVW = m_pGraph;
    CHECK_OBJECT_RETURN(pVW);
    if (MonitorIndex == -1)
    {
     	return E_FAIL;
    }
    // place window on this monitor
    long Style;
    hr = pVW->get_WindowStyle(&Style);
    CHECK_RETURN(hr);
    Style = WS_POPUP ;
    hr = pVW->put_WindowStyle(Style);
    CHECK_RETURN(hr);

    hr = pVW->get_WindowStyleEx(&Style);
    CHECK_RETURN(hr);
    // uncomment for more then one monitor
    //Style = WS_EX_TOPMOST;
    hr = pVW->put_WindowStyleEx(Style);
    CHECK_RETURN(hr);

    hr = pVW->SetWindowPosition(Screen->Monitors[MonitorIndex]->Left,
                                Screen->Monitors[MonitorIndex]->Top,
                                Screen->Monitors[MonitorIndex]->Width,
                                Screen->Monitors[MonitorIndex]->Height);

    CHECK_RETURN(hr);
    hr = pVW->HideCursor(OATRUE);
    CHECK_RETURN(hr);
    return S_OK;
}
//---------------------------------------------------------------------------

void __fastcall TForm1::Button3Click(TObject *Sender)
{
	MakeFullScreen(0);	
}
//---------------------------------------------------------------------------

