//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
//	turn off deprecated messages
#define _CRT_SECURE_NO_WARNINGS 1


#ifndef _UNICODE
    #error "This project can be compiled only in UNICODE!"
#endif

#include "FilterClass.h"
#include <Dvdmedia.h>
#include <intrin.h>
#define _USE_MATH_DEFINES
#include <math.h>
//#include <stdio.h>

extern WCHAR g_wszName[];

#define SAFE_RELEASE(pObject) if(pObject){ pObject->Release(); pObject = NULL;}
#define SAFE_A_DELETE(pObject) if(pObject){ delete[] pObject; pObject = NULL;}
#define CHECK_HR(hr) if (FAILED(hr)) { return hr;}


// convert time in seconds to frame number.
// so all time from frame start until end converts to this frame
// but here we will shift this window left by 5%,
// so times from FrameStart-5% until NextFrameStart-5% will result to Frame number
#define DBL2FRAME_START(time, fps) ((int)((time) * (fps) + .05))


//#define SHOW_PERF
#define ANTIALIASING_MULT 4

bool DrawSoftAlphaFastMPWorker(CWorker *Caller);
//------------------------------------------------------------------------------
//	CgsImageOverlay class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsImageOverlay::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsImageOverlay *pFilter = new(nothrow) CgsImageOverlay((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsImageOverlay::CgsImageOverlay(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
:	CTransInPlaceFilter(Name, pUnk, CLSID_gsImageOverlay, phr),
    CPersistStream(pUnk, NULL)
{
    // Initialize GDI+.
    GdiplusStartup(&gdiplusToken, &gdiplusStartupInput, NULL);
    m_IDCounter = 0;
    m_Enabled = true;
    m_ForcedFrameType = ftAuto;
    m_DetectedFrameType = ftAuto;

    //	get CPU cores number
    int CPUInfo[4];
    __cpuid(CPUInfo, 1);
    int nLogicalProcessors = ((CPUInfo[1] >> 16) & 0xff);
    if (nLogicalProcessors < 1)
    {
        nLogicalProcessors = 1;
    }
    m_JobDesc.WorkersCount = nLogicalProcessors;
    #ifdef _DEBUG
    m_JobDesc.WorkersCount = 1;
    #endif
    for (int i = 0; i < m_JobDesc.WorkersCount; i++)
    {
        CWorker *pNew = new CWorker;
        pNew->Index = i;
        pNew->WorkerMethod = DrawSoftAlphaFastMPWorker;
        pNew->Tag = (LONG_PTR)&m_JobDesc;
        m_WorkersList.Add(pNew);
    }

    /*{
        //	for tests
        GS_OVERLAY_OBJECT Object;
        memset(&Object, 0, sizeof(Object));
        Object.Type = otStillImage;
        Object.Visible = true;
        Object.TextString = L"C:\\CppB\\AlphaBlend\\Front.png";
        Object.Alignment = oaCenter;
        Object.SafeArea = 0;
        Object.FadeInMsec = 600;
        Object.FadeOutMsec = 600;
        Object.Alpha = 255;
        Object.Antialiasing = 1;
        DWORD ID;
        //this->AddObject(&Object, &ID);
        Object.Alignment = oaBottomLeft;
        Object.TextString = L"C:\\CppB\\AlphaBlend\\FrontSmall.png";
        //this->AddObject(&Object, &ID);
        Object.Type = otImageSequence;
        Object.Alignment = oaBottomRight;
        Object.FrameRate = 25.;
        Object.Looped = TRUE;
        Object.FrameType = ftProgressive;
        Object.TextString = L"C:\\CppB\\HandySawDS4\\Logo\\New2\\Work\\HSLogo0000.png";
        this->AddObject(&Object, &ID);
        Object.TextString = L"C:\\CppB\\HandySawDS4\\Logo\\New2\\Work\\HSLogo0499.png";
        //this->AddObject(&Object, &ID);
        Object.Type = otRectangle;
        Object.Alignment = oaBottomLeft;
        Object.FrameWidth = 200;
        Object.FrameHeight = 100;
        Object.SafeArea = 5;
        Object.StrokeWidth = 5;
        Object.CornerWidth = 20;
        Object.CornerHeight = 20;
        Object.OuterColor = CreateGS_COLOR(155, 255, 255, 255);
        Object.InnerColor = CreateGS_COLOR(255, 255, 10, 10);
        //this->AddObject(&Object, &ID);
        Object.Type = otTextString;
        Object.Alignment = oaTop;
        Object.TextString = L"Davis\r\nSecond Line";
        Object.FontName = L"Verdana";
        Object.FontSize = 24;
        Object.InnerColor = CreateGS_COLOR(255, 255, 255, 255);
        Object.OuterColor = CreateGS_COLOR(255, 55, 55, 255);
        Object.BackColor = CreateGS_COLOR(0, 0, 0, 0);
        Object.StrokeWidth = 1;
        Object.FontStyle = fsRegular;
        Object.ShadowOffset = 6;
        Object.ShadowAngle	= 135;
        Object.ShadowBlur	= 0;
        Object.ShadowColor	= CreateGS_COLOR(255, 0, 0, 0);
        this->AddObject(&Object, &ID);
        Object.Type = otTimecode;
        Object.Alignment = oaBottomLeft;
        Object.StrokeWidth = 0;
        Object.ShadowOffset = 0;
        Object.TimecodeOffset = 0;
        Object.TimecodeType = ttSmpte;
        Object.BackColor = CreateGS_COLOR(128, 0, 0, 0);
        this->AddObject(&Object, &ID);
        Object.Type = otCrawl;
        Object.Alignment = oaBottomLeft;
        Object.TextString = L"START 0123456789 Davis Crawl Text long string Text long string 0123456789 END";
        Object.FontSize = 24;
        Object.InsertEmptyPageInFront = TRUE;
        Object.AddEmptyPageAtEnd = TRUE;
        Object.RepeatTimes = 0;
        Object.Speed = 10;
        Object.FrameWidth = 0;
        Object.FrameHeight = 0;
        this->AddObject(&Object, &ID);
        Object.TextString = L"S";
        Object.Alignment = oaLeft;
        Object.Speed = 2;
        this->AddObject(&Object, &ID);
    }*/
    
}
//------------------------------------------------------------------------------
CgsImageOverlay::~CgsImageOverlay()
{
    //	clear objects before GDI+ shutdown
    m_List.Clear();

    //	shutdown GDI+
    Gdiplus::GdiplusShutdown(gdiplusToken);
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsImageOverlay::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

    if (riid == __uuidof(IgsImageOverlay)) 
    {
        return GetInterface((IgsImageOverlay *) this, ppv);
    } 
    if (riid == IID_IPersistStream) 
    {
        return GetInterface((IPersistStream *) this, ppv);
    } 
    if (riid == IID_ISpecifyPropertyPages) 
    {
        return GetInterface((ISpecifyPropertyPages *) this, ppv);
    } 
    return CTransInPlaceFilter::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
// IPersistStream methods
STDMETHODIMP CgsImageOverlay::GetClassID(CLSID *pClsid)
{
    CheckPointer(pClsid, E_POINTER);
    *pClsid = CLSID_gsImageOverlay;
    return S_OK;
} 
//------------------------------------------------------------------------------
int CgsImageOverlay::SizeMax()
{
    int i;
    int Size = 0;
    Size += sizeof(int);
    for (i = 0; i < m_List.Count(); i++)
    {
        Size += sizeof(GS_OVERLAY_OBJECT);
        Size += sizeof(DWORD); // ID
        Size += sizeof(int) + m_List[i]->TextString.Length() * sizeof(WCHAR);
        Size += sizeof(int) + m_List[i]->FontName.Length() * sizeof(WCHAR);
    }
    Size += sizeof(m_Enabled);
    Size += sizeof(m_ForcedFrameType);
    Size += sizeof(m_IDCounter);

    return	Size;
}
//------------------------------------------------------------------------------
// Override CPersistStream method.
// Write our properties to the stream.
HRESULT CgsImageOverlay::WriteToStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    
    int i;
    ULONG Processed;
    int SizeVar = m_List.Count();
    //	objects count
    hr = pStream->Write(&SizeVar, sizeof(SizeVar), &Processed);
    CHECK_HR(hr);

    for (i = 0; i < m_List.Count(); i++)
    {
        GS_OVERLAY_OBJECT Temp = (GS_OVERLAY_OBJECT)*m_List[i];

        //	object props
        hr = pStream->Write(&Temp, sizeof(Temp), &Processed);
        CHECK_HR(hr);
        //	ID
        hr = pStream->Write(&m_List[i]->ID, sizeof(m_List[i]->ID), &Processed);
        CHECK_HR(hr);
        //	I string length
        SizeVar = m_List[i]->TextString.Length();
        hr = pStream->Write(&SizeVar, sizeof(SizeVar), &Processed);
        CHECK_HR(hr);
        //	I string
        if (SizeVar)
        {
            hr = pStream->Write(m_List[i]->TextString, SizeVar * sizeof(WCHAR), &Processed);
            CHECK_HR(hr);
        }
        //	II string length
        SizeVar = m_List[i]->FontName.Length();
        hr = pStream->Write(&SizeVar, sizeof(SizeVar), &Processed);
        CHECK_HR(hr);
        //	II string
        if (SizeVar)
        {
            hr = pStream->Write(m_List[i]->FontName, SizeVar * sizeof(WCHAR), &Processed);
            CHECK_HR(hr);
        }

        //	clean Temp
        ::SysFreeString(Temp.TextString);
        ::SysFreeString(Temp.FontName);
        Temp.TextString = NULL;
        Temp.FontName = NULL;
    }
    hr = pStream->Write(&m_Enabled, sizeof(m_Enabled), &Processed);
    CHECK_HR(hr);
    hr = pStream->Write(&m_ForcedFrameType, sizeof(m_ForcedFrameType), &Processed);
    CHECK_HR(hr);
    LONG lTemp = m_IDCounter;
    hr = pStream->Write(&lTemp, sizeof(lTemp), &Processed);
    CHECK_HR(hr);

    return S_OK;
} //------------------------------------------------------------------------------
// Override CPersistStream method.
// Read our properties from the stream.
HRESULT CgsImageOverlay::ReadFromStream(IStream *pStream)
{
    HRESULT hr;
    CheckPointer(pStream, E_POINTER);

    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    
    m_List.Clear();
    
    int i;
    ULONG Processed;
    int SizeVar;
    int Count;
    //	objects count
    hr = pStream->Read(&Count, sizeof(Count), &Processed);
    CHECK_HR(hr);

    for (i = 0; i < Count; i++)
    {
        GS_OVERLAY_OBJECT Temp;

        //	object props
        hr = pStream->Read(&Temp, sizeof(Temp), &Processed);
        CHECK_HR(hr);

        Temp.TextString = 0;
        Temp.FontName	= 0;
        CgsOverlayObjectPtr NewObject(new CgsOverlayObject);
        *NewObject = Temp;

        //	ID
        hr = pStream->Read(&NewObject->ID, sizeof(NewObject->ID), &Processed);
        CHECK_HR(hr);
        //	I string length
        hr = pStream->Read(&SizeVar, sizeof(SizeVar), &Processed);
        CHECK_HR(hr);
        //	I string
        if (SizeVar)
        {
            WCHAR *pBuf = new WCHAR[SizeVar + 1];
            memset(pBuf, 0, (SizeVar + 1) * sizeof(WCHAR));
            hr = pStream->Read(pBuf, SizeVar * sizeof(WCHAR), &Processed);
            if (SUCCEEDED(hr))
            {
                NewObject->TextString = pBuf;
            }
            delete[] pBuf;
            CHECK_HR(hr);
        }
        //	II string length
        hr = pStream->Read(&SizeVar, sizeof(SizeVar), &Processed);
        CHECK_HR(hr);
        //	II string
        if (SizeVar)
        {
            WCHAR *pBuf = new WCHAR[SizeVar + 1];
            memset(pBuf, 0, (SizeVar + 1) * sizeof(WCHAR));
            hr = pStream->Read(pBuf, SizeVar * sizeof(WCHAR), &Processed);
            if (SUCCEEDED(hr))
            {
                NewObject->FontName = pBuf;
            }
            delete[] pBuf;
            CHECK_HR(hr);
        }
        Temp = *NewObject;
        DWORD FakeID;
        hr = this->AddObject(&Temp, &FakeID);
        if (SUCCEEDED(hr))
        {
            m_List[m_List.Count() - 1]->ID = NewObject->ID;
        }
        //	clean Temp
        ::SysFreeString(Temp.TextString);
        ::SysFreeString(Temp.FontName);
        Temp.TextString = NULL;
        Temp.FontName = NULL;
    }

    hr = pStream->Read(&m_Enabled, sizeof(m_Enabled), &Processed);
    CHECK_HR(hr);
    hr = pStream->Read(&m_ForcedFrameType, sizeof(m_ForcedFrameType), &Processed);
    CHECK_HR(hr);
    LONG lTemp;
    hr = pStream->Read(&lTemp, sizeof(lTemp), &Processed);
    m_IDCounter = lTemp;
    CHECK_HR(hr);

    return S_OK;
}
//------------------------------------------------------------------------------
// ISpecifyPropertyPages method
STDMETHODIMP CgsImageOverlay::GetPages(CAUUID *pPages)
{
    CheckPointer(pPages, E_POINTER);

    pPages->cElems = 1;
    pPages->pElems = (GUID*)CoTaskMemAlloc(sizeof(GUID));
    if (pPages->pElems == NULL) return E_OUTOFMEMORY;

    *(pPages->pElems) = CLSID_gsImageOverlayProp;
    return S_OK;
}
//------------------------------------------------------------------------------
//	control interface methods
HRESULT __stdcall CgsImageOverlay::AddObject( 
            /* [in] */ GS_OVERLAY_OBJECT *pObject,
            /* [out] */ DWORD *ID)
{
    CheckPointer(ID, E_POINTER);
    CheckPointer(pObject, E_POINTER);
    CgsOverlayObject *ptr = new(nothrow) CgsOverlayObject;
    if (!ptr)
    {
        return E_OUTOFMEMORY;
    }
    //	save to smart ptr
    CgsOverlayObjectPtr pNewObject(ptr);
    HRESULT hr = BuildObject(*ptr, pObject);
    CHECK_HR(hr);
    *ID = pNewObject->ID;

    //	now will use list
    CAutoLock cAutoLock(&m_ParamLock);
    m_List.Add(pNewObject.release());
    return S_OK; 
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::InsertObject( 
        /* [in] */ GS_OVERLAY_OBJECT *pObject,
        /* [out] */ DWORD *ID,
        /* [in] */ int Index)
{
    CheckPointer(ID, E_POINTER);
    CheckPointer(pObject, E_POINTER);
    CgsOverlayObject *ptr = new(nothrow) CgsOverlayObject;
    if (!ptr)
    {
        return E_OUTOFMEMORY;
    }
    //	save to smart ptr
    CgsOverlayObjectPtr pNewObject(ptr);
    HRESULT hr = BuildObject(*ptr, pObject);
    CHECK_HR(hr);
    *ID = pNewObject->ID;

    //	now will use list
    CAutoLock cAutoLock(&m_ParamLock);
    m_List.Insert(Index, pNewObject.release());
    return S_OK; 
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildObject(CgsOverlayObject &Object, GS_OVERLAY_OBJECT *pObject)
{
    HRESULT hr;
    Object = *pObject;
    switch (Object.Type)
    {
        case otStillImage:
                hr = BuildStillImage(Object);
                CHECK_HR(hr);
                break;
        case otImageSequence:
                hr = BuildImageSequence(Object);
                CHECK_HR(hr);
                break;
        case otRectangle:
                hr = BuildRectangle(Object);
                CHECK_HR(hr);
                break;
        case otTextString:
                hr = BuildTextString(Object);
                CHECK_HR(hr);
                break;
        case otTimecode:
                hr = BuildTimecode(Object);
                CHECK_HR(hr);
                break;
        case otCrawl:
                hr = BuildCrawl(Object);
                CHECK_HR(hr);
                break;
    }
    Object.ID = InterlockedIncrement(&m_IDCounter);
    return S_OK; 

}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::CreateBitmap(BSTR FileName, CgsBitmap &Image)
{
    CheckPointer(FileName, E_POINTER);

    Gdiplus::Bitmap TempBitmap(FileName, FALSE);
    if (TempBitmap.GetLastStatus() != Gdiplus::Ok)
    {
        return E_FAIL;
    }
    // create image of the same format and size
    if (!Image.CopyFromBitmap(TempBitmap))
    {
        return E_FAIL;
    }	
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildStillImage(CgsOverlayObject &Object)
{
    HRESULT hr;
    hr = CreateBitmap(Object.TextString, Object.Image);
    CHECK_HR(hr);

    Object.Width	= Object.Image.Width;
    Object.Height	= Object.Image.Height;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildImageSequence(CgsOverlayObject &Object)
{
    HRESULT hr;
    //	find digits
    WCHAR *pPoint = wcsrchr(Object.TextString, L'.');
    WCHAR *ptr = pPoint;
    CheckPointer(ptr, E_INVALIDARG);
    int numcnt = 0;
    ptr--;
    while (ptr >= Object.TextString && iswdigit(*ptr) )
    {
        numcnt++;
        ptr--;
    }
    if (numcnt == 0)
    {
        return E_INVALIDARG;
    }
    //	Construct name template
    WCHAR SearchMask[MAX_PATH];
    SearchMask[0] = 0;
    //	name untill digits
    __int64 len = pPoint - Object.TextString - numcnt;
    wcsncpy(SearchMask, Object.TextString, (size_t)len); 
    int written = _snwprintf(SearchMask + len, MAX_PATH, L"%%0%dd", numcnt); 
    if (written <= 0)
    {
        return E_INVALIDARG;
    }
    len += written;
    wcscpy(SearchMask + len, pPoint); 
    
    //	Get first file number
    int FileNum = -1;
    if (swscanf(Object.TextString, SearchMask, &FileNum) < 1)
    {
        return E_INVALIDARG;
    }
    //	Now let's find all files
    TCHAR CurFile[MAX_PATH];
    while (1)
    {
        _snwprintf(CurFile, MAX_PATH, SearchMask, FileNum); 
        if (!FileExists(CurFile))
        {
            break;
        }
        CgsBitmap *NewImage = new CgsBitmap;
        gsBSTR bsCurFile = CurFile;
        hr = CreateBitmap(bsCurFile, *NewImage);
        if (FAILED(hr))
        {
            delete NewImage;
            return hr;
        }

        Object.ImagesList.Add(NewImage);
        FileNum++;
    }
    if (Object.ImagesList.Count() > 0)
    {
        Object.Width		= Object.ImagesList[0]->Width;
        Object.Height		= Object.ImagesList[0]->Height;
    }
    Object.StartedTime = -1.;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildRectangle(CgsOverlayObject &Object)
{
    if (Object.CornerHeight != 0 && Object.CornerWidth != 0)
    {
        return BuildRoundedRectangle(Object);
    }
    int ScaleFactor = Object.Antialiasing ? ANTIALIASING_MULT : 1;

    //  create image
    Gdiplus::Bitmap TempBitmap(Object.FrameWidth * ScaleFactor, Object.FrameHeight * ScaleFactor, PixelFormat32bppARGB);
    //	create graphics based on image
    Gdiplus::Graphics TempGraphics(&TempBitmap);
    // Create a SolidBrush object.
    Gdiplus::SolidBrush Brush(Gdiplus::Color(Object.InnerColor.A, Object.InnerColor.R, Object.InnerColor.G, Object.InnerColor.B));

    TempGraphics.SetCompositingMode(Gdiplus::CompositingModeSourceCopy);
    // Fill the rectangle.
    TempGraphics.FillRectangle(&Brush, 0, 0, Object.FrameWidth * ScaleFactor, Object.FrameHeight * ScaleFactor);

    //	Outline
    if (Object.StrokeWidth)
    {
        Gdiplus::Pen Pen(Gdiplus::Color(Object.OuterColor.A, Object.OuterColor.R, Object.OuterColor.G, Object.OuterColor.B), (Gdiplus::REAL)Object.StrokeWidth * ScaleFactor);
        Pen.SetAlignment(Gdiplus::PenAlignmentInset);
        //	Draw rectangle
        int delta = Object.StrokeWidth * ScaleFactor == 1 ? 1 : 0;
        TempGraphics.DrawRectangle(&Pen, 0, 0, Object.FrameWidth * ScaleFactor - delta, Object.FrameHeight * ScaleFactor - delta);
    }

    if (ScaleFactor > 1)
    {
        //  create small image
        Gdiplus::Bitmap TempBitmap2(Object.FrameWidth, Object.FrameHeight, PixelFormat32bppARGB);
        //	create graphics based on image
        Gdiplus::Graphics TempGraphics2(&TempBitmap2);
        TempGraphics2.SetInterpolationMode(Gdiplus::InterpolationModeHighQualityBicubic);
        
        //	scale down
        TempGraphics2.DrawImage(&TempBitmap, 0, 0, Object.FrameWidth, Object.FrameHeight);

        //	copy bits
        if (!Object.Image.CopyFromBitmap(TempBitmap2))
        {
            return E_FAIL;
        }
    }
    else
    {
        //	copy bits
        if (!Object.Image.CopyFromBitmap(TempBitmap))
        {
            return E_FAIL;
        }
    }

    Object.Width	= Object.Image.Width;
    Object.Height	= Object.Image.Height;
    return S_OK;
}
//------------------------------------------------------------------------------
//	To get antialiased result we use supersampling - render at larger size, then downscale
HRESULT CgsImageOverlay::BuildRoundedRectangle(CgsOverlayObject &Object)
{
    int ScaleFactor = Object.Antialiasing ? ANTIALIASING_MULT : 1;

    //  create image
    Gdiplus::Bitmap TempBitmap(Object.FrameWidth * ScaleFactor, Object.FrameHeight * ScaleFactor, PixelFormat32bppARGB);
    //	create graphics based on image
    Gdiplus::Graphics TempGraphics(&TempBitmap);
    // Create a SolidBrush object.
    Gdiplus::SolidBrush Brush(Gdiplus::Color(Object.InnerColor.A, Object.InnerColor.R, Object.InnerColor.G, Object.InnerColor.B));

    int CornerX = Object.CornerWidth * ScaleFactor, CornerY = Object.CornerHeight * ScaleFactor;

    if (CornerX > Object.FrameWidth * ScaleFactor / 2)
    {
        CornerX = Object.FrameWidth * ScaleFactor / 2;
    }
    if (CornerY > Object.FrameHeight * ScaleFactor / 2)
    {
        CornerY = Object.FrameHeight * ScaleFactor / 2;
    }
    //	Create Path
    Gdiplus::GraphicsPath Path;
    int MaxX = Object.FrameWidth * ScaleFactor - 1;
    int MaxY = Object.FrameHeight * ScaleFactor - 1;
    Path.AddArc(MaxX - 2 * CornerX, 0, 2 * CornerX, 2 * CornerY, -90, 90);
    Path.AddArc(MaxX - 2 * CornerX, MaxY - 2 * CornerY, 2 * CornerX, 2 * CornerY, 0, 90);
    Path.AddArc(0, MaxY - 2 * CornerY, 2 * CornerX, 2 * CornerY, 90, 90);
    Path.AddArc(0, 0, 2 * CornerX, 2 * CornerY, 180, 90);
    Path.CloseFigure();

    TempGraphics.SetCompositingMode(Gdiplus::CompositingModeSourceCopy);
    // Fill the rectangle.
    TempGraphics.FillPath(&Brush, &Path);

    //	Outline
    if (Object.StrokeWidth)
    {
        Gdiplus::Pen Pen(Gdiplus::Color(Object.OuterColor.A, Object.OuterColor.R, Object.OuterColor.G, Object.OuterColor.B), (Gdiplus::REAL)Object.StrokeWidth * ScaleFactor);
        Pen.SetAlignment(Gdiplus::PenAlignmentInset);
        //	Draw rectangle
        TempGraphics.DrawPath(&Pen, &Path);
    }
    if (ScaleFactor > 1)
    {
        //  create small image
        Gdiplus::Bitmap TempBitmap2(Object.FrameWidth, Object.FrameHeight, PixelFormat32bppARGB);
        //	create graphics based on image
        Gdiplus::Graphics TempGraphics2(&TempBitmap2);
        TempGraphics2.SetInterpolationMode(Gdiplus::InterpolationModeHighQualityBicubic);
        
        //	scale down
        TempGraphics2.DrawImage(&TempBitmap, 0, 0, Object.FrameWidth, Object.FrameHeight);

        //	copy bits
        if (!Object.Image.CopyFromBitmap(TempBitmap2))
        {
            return E_FAIL;
        }
    }
    else
    {
        //	copy bits
        if (!Object.Image.CopyFromBitmap(TempBitmap))
        {
            return E_FAIL;
        }
    }

    Object.Width	= Object.Image.Width;
    Object.Height	= Object.Image.Height;
    return S_OK;
}
//------------------------------------------------------------------------------
//	simple text string object
HRESULT CgsImageOverlay::BuildTextString(CgsOverlayObject &Object)
{
    HRESULT hr;

    hr = BuildTextStringCore(Object.TextString, Object.Image, Object);
    if (hr == S_FALSE)
    {
        Object.Image.Clean();
        hr = S_OK;
    }
    Object.Width	= Object.Image.Width;
    Object.Height	= Object.Image.Height;

    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildCrawl(CgsOverlayObject &Object)
{
    HRESULT hr;

    //	remove \r and \n
    for (unsigned int i = 0; i < Object.TextString.Length(); i++)
    {
        if (Object.TextString[i] == L'\r' || Object.TextString[i] == L'\n')
        {
            Object.TextString[i] = L' ';
        }
    }
    GS_COLOR SaveBackColor = Object.BackColor;
    TextDimensions Dims;
    hr = BuildTextStringCore(Object.TextString, Object.Image, Object, true, &Dims);
    if (FAILED(hr))
    {
        return hr;
    }
    if (Object.FrameHeight != 0)
    {
        Dims.TotalHeight = Object.FrameHeight;
    }
    if (Object.VerticalOffset != 0)
    {
        Dims.MovedByY += Object.VerticalOffset;
    }

    //	turn off back rectangle - it will be painted separately
    Object.BackColor.A = 0;

    hr = BuildTextStringCore(Object.TextString, Object.Image, Object, false, &Dims);
    if (hr == S_FALSE)
    {
        Object.Image.Clean();
        hr = S_OK;
    }
//	Object.Width will be calculated dynamically
    Object.Height	= Object.Image.Height;
    Object.StartedTime = -1.;
    Object.BackColor = SaveBackColor;
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DynamicBuildCrawl(CgsOverlayObject &Object, int CanvasWidth)
{
    HRESULT hr;

    //	create image of back rectangle if absent or different
    if (Object.ImagesList.Count() == 0 || (Object.ImagesList.Count() > 0 && Object.ImagesList[0]->Symbol != L''))
    {
        //	add image 
        CgsBitmap *NewImage = new CgsBitmap;
        NewImage->Symbol = L'';
        Object.ImagesList.Insert(0, NewImage);
    }
    CgsBitmap *pBitmap = Object.ImagesList[0];
    TextDimensions Dims;
    memset(&Dims, 0, sizeof(Dims));
    //	check back size
    Object.Width = (Object.FrameWidth == 0 ? CanvasWidth : Object.FrameWidth);

    if (pBitmap->Width != Object.Width || pBitmap->Height != Object.Height)
    {
        Dims.TotalWidth = Object.Width;
        Dims.TotalHeight = Object.Height;
        //	write space symbol - just create back rectangle on full string size
        hr = BuildTextStringCore(gsBSTR(L""), *pBitmap, Object, false, &Dims);
        if (hr == S_FALSE)
        {
            pBitmap->Clean();
            hr = S_OK;
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DynamicBuildTimecode(CgsOverlayObject &Object, double CurrentTime)
{
    HRESULT hr = S_OK;
    int TimecodeType = Object.TimecodeType == ttSmpteDropFrameLastOnly ? 2 : (int)Object.TimecodeType;
    bool LastOnlyFlag = Object.TimecodeType == ttSmpteDropFrameLastOnly ;
    Object.TimecodeTextString = Frames2Time(DBL2FRAME_START(fabs(CurrentTime + Object.TimecodeOffset), m_FrameRate), m_FrameRate, TimecodeType, LastOnlyFlag);

    Object.Width	= Object.SymbolWidth * (Object.TimecodeTextString.Length() + 1); // with space equal half of symbol on both sides
    Object.Height	= Object.SymbolHeight;

    //	create image of back rectangle if absent or different
    if (Object.ImagesList.Count() == 0 || (Object.ImagesList.Count() > 0 && Object.ImagesList[0]->Symbol != L''))
    {
        //	add image 
        CgsBitmap *NewImage = new CgsBitmap;
        NewImage->Symbol = L'';
        Object.ImagesList.Insert(0, NewImage);
    }
    CgsBitmap *pBitmap = Object.ImagesList[0];
    TextDimensions Dims;
    memset(&Dims, 0, sizeof(Dims));
    // set object dimensions to total prefix+timecode
    Object.Width	+= Object.Image.Width;
    Object.Height	= max(Object.Height, Object.Image.Height);
    if (pBitmap->Width != Object.Width || pBitmap->Height != Object.Height)
    {
        Dims.TotalWidth = Object.Width;
        Dims.TotalHeight = Object.Height;
        //	write space symbol - just create back rectangle on full string size
        hr = BuildTextStringCore(gsBSTR(L""), *pBitmap, Object, false, &Dims);
        if (hr == S_FALSE)
        {
            pBitmap->Clean();
            hr = S_OK;
        }
    }
    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawTimecode(CgsOverlayObject &Object, int X, int Y, BYTE Alpha)
{
    int j;
    if (Object.TimecodeTextString.Length() == 0)
    {
        return S_OK;
    }
    //	back rectangle
    DrawBitmap(*Object.ImagesList[0], X, Y, Alpha);
    // prefix
    DrawBitmap(Object.Image, X, Y, Alpha);
    // timecode
    for (unsigned int i = 0; i < Object.TimecodeTextString.Length(); i++)
    {
        j = Object.ImagesList.IndexOfSymbol(Object.TimecodeTextString[i]);
        if (j == -1)
        {
            continue;
        }
        DrawBitmap(*Object.ImagesList[j], (int)(X + Object.Image.Width + (i + 0.5) * Object.SymbolWidth), Y, Alpha);
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildTimecode(CgsOverlayObject &Object)
{
    gsBSTR Samples = L"0123456789;:";
    WCHAR Symbol[2] = L"\0";
    unsigned int i;
    HRESULT hr;

    //	turn off shadow
    Object.ShadowOffset = 0;
    Object.ImagesList.Clear();
    Object.SymbolWidth = 0;
    Object.SymbolHeight = 0;
    GS_COLOR SaveBackColor = Object.BackColor;

    //	turn off back rectangle - it will be painted separately
    Object.BackColor.A = 0;

    CCommonList<TextDimensions> Each;
    TextDimensions Common;
    //	find largest symbol size
    CgsBitmap MeasurementImage;
    for (i = 0; i < Samples.Length(); i++)
    {
        TextDimensions *pCurrent = new TextDimensions;
        Each.Add(pCurrent);
        Symbol[0] = Samples[i];
        //	measure one symbol size
        hr = BuildTextStringCore(gsBSTR(Symbol), MeasurementImage, Object, true, pCurrent);
        if (hr != S_OK)
        {
            return E_FAIL;
        }
        if (Common.TextBounds.Width < pCurrent->TextBounds.Width)
        {
            Common.TextBounds.Width	= pCurrent->TextBounds.Width;
            Common.TextBounds.X		= pCurrent->TextBounds.X;
            Common.MovedByX			= pCurrent->MovedByX;
        }
        if (Common.TextBounds.Height < pCurrent->TextBounds.Height)
        {
            Common.TextBounds.Height = pCurrent->TextBounds.Height;
            Common.TextBounds.Y		= pCurrent->TextBounds.Y;
            Common.MovedByY			= pCurrent->MovedByY;
        }
    }

    Common.MovedByY = +Common.MovedByY; //?
    TextDimensions Final2 = Common;
    Final2.TotalWidth = Common.TextBounds.Width;
    Final2.TotalHeight = Common.TextBounds.Height + 2 * Common.TextBounds.Y;

    //	create images for all symbols in list
    for (i = 0; i < Samples.Length(); i++)
    {
        CgsBitmap *NewImage = new CgsBitmap;
        Symbol[0] = Samples[i];
        NewImage->Symbol = Samples[i];
        //  center symbol horizontally
        TextDimensions *pCurrent = Each[i];
        Final2.MovedByX = pCurrent->MovedByX - pCurrent->TextBounds.X + (Common.TextBounds.Width - pCurrent->TextBounds.Width) / 2;
        hr = BuildTextStringCore(gsBSTR(Symbol), *NewImage, Object, false, &Final2);
        if (hr == S_FALSE)
        {
            NewImage->Clean();
            hr = S_OK;
        }
        if (FAILED(hr))
        {
            delete NewImage;
        }
        Object.ImagesList.Add(NewImage);
    }
    Object.SymbolWidth = Final2.TotalWidth;
    Object.SymbolHeight  = Final2.TotalHeight;

    // text prefix
    hr = BuildTextStringCore(Object.TextString, Object.Image, Object);
    if (hr == S_FALSE)
    {
        Object.Image.Clean();
        hr = S_OK;
    }
    Object.Width	= Object.Image.Width;
    Object.Height	= Object.Image.Height;

    Object.BackColor = SaveBackColor;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::BuildTextStringCore(gsBSTR &TextString, CgsBitmap &Image, 
                                             const CgsOverlayObject &Object,
                                             bool JustMeasure, TextDimensions *pDims)
{

    int Width;
    int Height;

    bool DrawRect =  Object.BackColor.A > 0;
    bool DrawText =  Object.InnerColor.A > 0;
    bool DrawStroke = Object.OuterColor.A > 0 && Object.StrokeWidth > 0 && TextString.Length() > 0;
    bool DrawShadow = Object.ShadowColor.A > 0 && Object.ShadowOffset > 0 && TextString.Length() > 0;
    bool CanMoveAndResize = true;
    if (!JustMeasure && pDims)
    {
        //	we will use specified dimensions and position
        CanMoveAndResize = false;	
    }

    if (JustMeasure && !pDims)
    {
        return E_INVALIDARG;
    }

    if (!(DrawRect || DrawText || DrawStroke || DrawShadow))
    {
        return S_FALSE;
    }
    //	create font
    Gdiplus::Status Status;
    Gdiplus::FontFamily FontFamily(Object.FontName);
    Gdiplus::FontStyle Style = static_cast<Gdiplus::FontStyle>(Object.FontStyle);
    int ScaleFactor = Object.Antialiasing ? ANTIALIASING_MULT : 1;

    //	create path
    Gdiplus::GraphicsPath Path;
    if (CanMoveAndResize)
    {
        Path.AddString(TextString, TextString.Length(), &FontFamily, Style, 
                        (Gdiplus::REAL)Object.FontSize * ScaleFactor, Gdiplus::Point(0, 0), 0/*&StringFormat*/);
    }
    else
    {
        Path.AddString(TextString, TextString.Length(), &FontFamily, Style, 
            (Gdiplus::REAL)Object.FontSize * ScaleFactor, Gdiplus::Point(pDims->MovedByX * ScaleFactor, pDims->MovedByY * ScaleFactor), 0/*&StringFormat*/);
    }
    if (Path.GetLastStatus() != Gdiplus::Ok)
    {
        return E_FAIL;
    }

    Gdiplus::Rect Bounds;
    
    Gdiplus::GraphicsPath StrokePath;
    Path.GetBounds(&Bounds);

    //	save offsets for clean text
    int XOff = Bounds.X;
    int YOff = Bounds.Y;
    int TranslateX = 0;
    int TranslateY = 0;
    int MovedByX = 0;
    int MovedByY = 0;
    if (DrawStroke)
    {
        //	create stroke path
        StrokePath.AddPath(&Path, TRUE);
        Gdiplus::Pen WidenPen(Gdiplus::Color(), (Gdiplus::REAL)Object.StrokeWidth * ScaleFactor); 
        WidenPen.SetLineJoin(Gdiplus::LineJoinRound);
        StrokePath.Widen(&WidenPen);
        StrokePath.GetBounds(&Bounds);

        //	move pathes so offsets will be as initial again
        if (CanMoveAndResize)
        {
            TranslateX = XOff - Bounds.X;
            TranslateY = YOff - Bounds.Y;
            Gdiplus::Matrix MoveMatrix;
            MoveMatrix.Translate((Gdiplus::REAL)TranslateX, (Gdiplus::REAL)TranslateY, Gdiplus::MatrixOrderAppend);
            Path.Transform(&MoveMatrix);
            StrokePath.Transform(&MoveMatrix);
            MovedByX += TranslateX;
            MovedByY += TranslateY;
        }
        StrokePath.GetBounds(&Bounds);
    }

    //	calculate shadow offset
    float fAngle = (float)(M_PI * Object.ShadowAngle / 180.);
    int ShadowXOffset = (int)(Object.ShadowOffset * ScaleFactor * sinf(fAngle));
    int ShadowYOffset = (int)(-Object.ShadowOffset * ScaleFactor * cosf(fAngle));

    if (DrawShadow)
    {
        //	calculate shadow bounds
        Gdiplus::Rect ShadowBounds = Bounds;
        ShadowBounds.X += ShadowXOffset;
        ShadowBounds.Y += ShadowYOffset;
        int BlurredRadius = Object.ShadowBlur * ScaleFactor;
        ShadowBounds.Width += 2 * BlurredRadius;
        ShadowBounds.Height += 2 * BlurredRadius;
        ShadowBounds.X -= BlurredRadius;
        ShadowBounds.Y -= BlurredRadius;
        TranslateX = TranslateY = 0;
        if (CanMoveAndResize)
        {
            if (ShadowBounds.X < 0)
            {
                TranslateX = -ShadowBounds.X;
                ShadowBounds.Width += TranslateX;
            }
            if (abs(ShadowBounds.X) + ShadowBounds.Width > Bounds.Width + Bounds.X)
            {
                Bounds.Width  = abs(ShadowBounds.X) + ShadowBounds.Width - Bounds.X;	
            }
            if (ShadowBounds.Y < 0)
            {
                TranslateY = -ShadowBounds.Y;	
                ShadowBounds.Height += TranslateY;
            }
            if (abs(ShadowBounds.Y) + ShadowBounds.Height > Bounds.Height + Bounds.Y)
            {
                Bounds.Height  = abs(ShadowBounds.Y) + ShadowBounds.Height - Bounds.Y;	
            }
        }
        //now move pathes
        if (TranslateX || TranslateY)
        {
            Gdiplus::Matrix MoveMatrix;
            MoveMatrix.Translate((Gdiplus::REAL)TranslateX, (Gdiplus::REAL)TranslateY, Gdiplus::MatrixOrderAppend);
            Path.Transform(&MoveMatrix);
            if (DrawStroke)
            {
                StrokePath.Transform(&MoveMatrix);
            }
            MovedByX += TranslateX;
            MovedByY += TranslateY;
        }
    }

    if (CanMoveAndResize)
    {	
        Width = (Bounds.Width + 2 * abs(Bounds.X)) / ScaleFactor;
        Height = (Bounds.Height + 2 * abs(Bounds.Y)) / ScaleFactor;
    }
    else
    {
        Width = pDims->TotalWidth;
        Height = pDims->TotalHeight;
    }
    
    if (JustMeasure)
    {
        pDims->TextBounds.X = (int)((double)Bounds.X / ScaleFactor + 0.5);
        pDims->TextBounds.Y = (int)((double)Bounds.Y / ScaleFactor + 0.5);
        pDims->TextBounds.Width = (int)((double)Bounds.Width / ScaleFactor + 0.5);
        pDims->TextBounds.Height = (int)((double)Bounds.Height / ScaleFactor + 0.5);
        pDims->MovedByX = (int)((double)MovedByX / ScaleFactor + 0.5);
        pDims->MovedByY = (int)((double)MovedByY / ScaleFactor + 0.5);
        pDims->TotalWidth = Width;
        pDims->TotalHeight = Height;
        Image.Width = Width;
        Image.Height = Height;
        return S_OK;
    }

    if (Width == 0 || Height == 0)
    {
        return S_FALSE;
    }
    //	now we know string bounds

    //  create image
    Gdiplus::Bitmap TempBitmap(Width * ScaleFactor, Height * ScaleFactor, PixelFormat32bppARGB);
    //	create graphics based on image
    Gdiplus::Graphics TempGraphics(&TempBitmap);
    TempGraphics.SetCompositingMode(Gdiplus::CompositingModeSourceCopy);

    //	draw back rectangle
    if (DrawRect)
    {
        Gdiplus::SolidBrush BrushBack(Gdiplus::Color(Object.BackColor.A, Object.BackColor.R, Object.BackColor.G, Object.BackColor.B));
        TempGraphics.FillRectangle(&BrushBack, 0, 0, Width * ScaleFactor, Height * ScaleFactor);
    }

    if (DrawShadow)
    {
        Gdiplus::SolidBrush BrushShadow(Gdiplus::Color(Object.ShadowColor.A, Object.ShadowColor.R, Object.ShadowColor.G, Object.ShadowColor.B));
        Gdiplus::Bitmap ShadowBitmap(Width * ScaleFactor, Height * ScaleFactor, PixelFormat32bppARGB);
        Gdiplus::Graphics ShadowGraphics(&ShadowBitmap);
        ShadowGraphics.SetCompositingMode(Gdiplus::CompositingModeSourceCopy);
        ShadowGraphics.FillPath(&BrushShadow, &Path);
        if (DrawStroke)
        {
            ShadowGraphics.FillPath(&BrushShadow, &StrokePath);
        }
        //	if soft shadow
        if (Object.ShadowBlur > 0)
        {
            CgsBitmap ForBlurBits;
            Gdiplus::BitmapData Data;
            Status = ShadowBitmap.LockBits(&Gdiplus::Rect(0, 0, ShadowBitmap.GetWidth(), ShadowBitmap.GetHeight()),
                                            Gdiplus::ImageLockModeWrite, PixelFormat32bppARGB, &Data);
            if (Status == Gdiplus::Ok)
            {
                ForBlurBits.BufferSize	= abs(Data.Stride) * Data.Height;
                ForBlurBits.pImageBits	= (BYTE*)Data.Scan0;
                ForBlurBits.Stride		= Data.Stride;
                ForBlurBits.Width		= Data.Width;
                ForBlurBits.Height		= Data.Height;
                FastBlur(ForBlurBits, Object.ShadowBlur * ScaleFactor );
                ForBlurBits.pImageBits	= 0;
                ShadowBitmap.UnlockBits(&Data);
            }
        }
        //	draw shadow on image
        TempGraphics.SetCompositingMode(Gdiplus::CompositingModeSourceOver);
        TempGraphics.DrawImage(&ShadowBitmap, ShadowXOffset, ShadowYOffset, ShadowBitmap.GetWidth(), ShadowBitmap.GetHeight());
        TempGraphics.SetCompositingMode(Gdiplus::CompositingModeSourceCopy);
    }

    //	draw stroke
    if (DrawStroke)
    {
        Gdiplus::SolidBrush BrushOuter(Gdiplus::Color(Object.OuterColor.A, Object.OuterColor.R, Object.OuterColor.G, Object.OuterColor.B));
        TempGraphics.FillPath(&BrushOuter, &StrokePath);
    }

    //	draw text
    if (DrawText)
    {
        Gdiplus::SolidBrush BrushInner(Gdiplus::Color(Object.InnerColor.A, Object.InnerColor.R, Object.InnerColor.G, Object.InnerColor.B));
        TempGraphics.FillPath(&BrushInner, &Path);
        //Gdiplus::Font LargeFont(&FontFamily, Object.FontSize * ScaleFactor, Style, Gdiplus::UnitPixel);
        //TempGraphics.DrawString(Object.TextString, Object.TextString.Length(), &LargeFont, Gdiplus::PointF(TranslateX, TranslateY), &BrushInner);
    }
    
    //	get bits
    if (ScaleFactor > 1)
    {
        Gdiplus::Bitmap TempBitmap2(Width, Height, PixelFormat32bppARGB);
        Gdiplus::Graphics TempGraphics2(&TempBitmap2);
        TempGraphics2.SetInterpolationMode(Gdiplus::InterpolationModeHighQualityBilinear );
        
        //	scale down
        TempGraphics2.DrawImage(&TempBitmap, 0, 0, Width, Height);

        //	copy bits
        if (!Image.CopyFromBitmap(TempBitmap2))
        {
            return E_FAIL;
        }
    }
    else
    {
        //	copy bits
        if (!Image.CopyFromBitmap(TempBitmap))
        {
            return E_FAIL;
        }
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::DeleteObject(/* [in] */ DWORD ID)
{
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    int Index = m_List.IndexOfID(ID);
    if (Index != -1)
    {
        m_List.Delete(Index);
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::MoveObject(/* [in] */ DWORD ID, /* [in] */ int NewIndex)
{
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    int Index = m_List.IndexOfID(ID);
    if (Index != -1)
    {
        m_List.Move(Index, NewIndex);
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::GetCount(/* [retval][out] */ int *pCount)
{
    CheckPointer(pCount, E_POINTER);
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    *pCount = m_List.Count();
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall  CgsImageOverlay::GetObjectProp(/* [in] */ int Index,
                                        /* [out] */ DWORD *ID,
                                        /* [retval][out] */ GS_OVERLAY_OBJECT *pObject)
{
    CheckPointer(pObject, E_POINTER);
    CheckPointer(ID, E_POINTER);
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    if (Index < 0 || Index >= m_List.Count())
    {
        return E_INVALIDARG;
    }
    *ID = m_List[Index]->ID;
    *pObject = *m_List[Index];
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::GetObjectProp2(/* [in] */ DWORD ID,
                                                /* [retval][out] */ GS_OVERLAY_OBJECT *pObject)
{
    CheckPointer(pObject, E_POINTER);
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    int Index = m_List.IndexOfID(ID);
    if (Index == -1)
    {
        return S_OK;
    }
    *pObject = *m_List[Index];
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::SetObjectProp(/* [in] */ DWORD ID, 
                                                /* [in] */ GS_OVERLAY_OBJECT *pObject)
{
    CheckPointer(pObject, E_POINTER);
    {
        //	protect list
        CAutoLock cAutoLock(&m_ParamLock);
        int Index = m_List.IndexOfID(ID);
        if (Index == -1)
        {
            return S_OK;
        }
        bool NeedRebuild = false;
        
        //	let's determine if we need to rebuild object
        if (m_List[Index]->Type != pObject->Type)
        {
            NeedRebuild = true;
        }
        else
        {
            switch (m_List[Index]->Type)
            {
                #define PARAM_CHANGED(ParamName) (m_List[Index]->ParamName != pObject->ParamName)

                case otImageSequence: 
                case otStillImage: 
                        if (m_List[Index]->TextString != pObject->TextString)
                        {
                            NeedRebuild = true;
                        }
                        break;
                case otRectangle: 
                        if (m_List[Index]->FrameWidth != pObject->FrameWidth
                            || m_List[Index]->FrameHeight != pObject->FrameHeight
                            || m_List[Index]->CornerWidth != pObject->CornerWidth
                            || m_List[Index]->CornerHeight != pObject->CornerHeight
                            || m_List[Index]->InnerColor != pObject->InnerColor
                            || m_List[Index]->StrokeWidth != pObject->StrokeWidth
                            || m_List[Index]->OuterColor != pObject->OuterColor
                            || m_List[Index]->Antialiasing != pObject->Antialiasing
                            )
                        {
                            NeedRebuild = true;
                        }
                        break;
                case otTextString: 
                        if (PARAM_CHANGED(InnerColor)
                            || PARAM_CHANGED(StrokeWidth)
                            || PARAM_CHANGED(OuterColor)
                            || PARAM_CHANGED(Antialiasing)
                            || PARAM_CHANGED(BackColor)
                            || PARAM_CHANGED(FontSize)
                            || PARAM_CHANGED(FontStyle)
                            || PARAM_CHANGED(FontName)
                            || PARAM_CHANGED(TextString)
                            || PARAM_CHANGED(ShadowColor)
                            || PARAM_CHANGED(ShadowOffset)
                            || PARAM_CHANGED(ShadowAngle)
                            || PARAM_CHANGED(ShadowBlur)
                            )
                        {
                            NeedRebuild = true;
                        }
                        break;
                case otTimecode: 
                        if (PARAM_CHANGED(InnerColor)
                            || PARAM_CHANGED(StrokeWidth)
                            || PARAM_CHANGED(OuterColor)
                            || PARAM_CHANGED(Antialiasing)
                            || PARAM_CHANGED(BackColor)
                            || PARAM_CHANGED(FontSize)
                            || PARAM_CHANGED(FontStyle)
                            || PARAM_CHANGED(FontName)
                            || PARAM_CHANGED(TextString)
                            || PARAM_CHANGED(TimecodeType)
                            )
                        {
                            NeedRebuild = true;
                        }
                        break;
                case otCrawl: 
                        if (PARAM_CHANGED(InnerColor)
                            || PARAM_CHANGED(StrokeWidth)
                            || PARAM_CHANGED(OuterColor)
                            || PARAM_CHANGED(Antialiasing)
                            || PARAM_CHANGED(BackColor)
                            || PARAM_CHANGED(FontSize)
                            || PARAM_CHANGED(FontStyle)
                            || PARAM_CHANGED(FontName)
                            || PARAM_CHANGED(TextString)
                            || PARAM_CHANGED(ShadowColor)
                            || PARAM_CHANGED(ShadowOffset)
                            || PARAM_CHANGED(ShadowAngle)
                            || PARAM_CHANGED(ShadowBlur)
                            || PARAM_CHANGED(FrameWidth)
                            || PARAM_CHANGED(FrameHeight)
                            || PARAM_CHANGED(VerticalOffset)
                            )
                        {
                            NeedRebuild = true;
                        }
                        break;
            }
            #undef PARAM_CHANGED
        }
        if (!NeedRebuild)
        {
            //	just change params

            if (!m_List[Index]->Visible && pObject->Visible != 0)
            {
                //	become visible so reset start time
                m_List[Index]->StartedTime = -1.;	
            }
            if (m_List[Index]->Visible != (pObject->Visible == TRUE))
            {
                //	visibility changing
                m_List[Index]->InFading = true;
                m_List[Index]->FadingStartTime = -1.;
                m_List[Index]->IsDirectionFadeIn = pObject->Visible > 0;
            }
            //	copy properties
            *m_List[Index] = *pObject;
                return S_OK;
        }
    }
    //	rebuild object

    //	create new
    CgsOverlayObjectPtr TempObject(new CgsOverlayObject);
    HRESULT hr = BuildObject(*TempObject, pObject);
    CHECK_HR(hr);
    
    CgsOverlayObject *pOldObject = NULL;
    {
        //	protect list
        CAutoLock cAutoLock(&m_ParamLock);
        int Index = m_List.IndexOfID(ID);
        if (Index == -1)
        {
            return S_OK;
        }
        //	set new instead of old
        pOldObject = m_List[Index];
        m_List[Index] = TempObject.release();
        m_List[Index]->ID = pOldObject->ID;
        m_List[Index]->StartedTime = pOldObject->StartedTime;
        // deadlock test
        //Sleep(2000);
    }
    //	free old
    SAFE_DELETE(pOldObject);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::SetEnabled(/* [in] */ BOOL Enabled)
{
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    m_Enabled = Enabled != 0;

    return S_OK;
}
//------------------------------------------------------------------------------
    
HRESULT __stdcall CgsImageOverlay::GetEnabled(/* [retval][out] */ BOOL *pEnabled)
{
    CheckPointer(pEnabled, E_POINTER);
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    *pEnabled = m_Enabled ? 1 : 0;
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::CheckInputType(const CMediaType* mtIn)
{
    CheckPointer(mtIn, E_POINTER);

    if (mtIn->majortype != MEDIATYPE_Video)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    if (mtIn->subtype != MEDIASUBTYPE_RGB32)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    VIDEOINFOHEADER2 *pVih2 = (VIDEOINFOHEADER2 *)mtIn->pbFormat;
    VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)mtIn->pbFormat;

    //	we don't want to deal with VMR - it uses video memory(?) and we will very slow
    if (mtIn->formattype == FORMAT_VideoInfo && pVih->bmiHeader.biHeight < 0)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    if (mtIn->formattype == FORMAT_VideoInfo2 && pVih2->bmiHeader.biHeight < 0)
    {
        return VFW_E_TYPE_NOT_ACCEPTED;
    }
    return S_OK; 

}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::CompleteConnect(PIN_DIRECTION dir,IPin *pReceivePin)
{
//	pReceivePin->ConnectionMediaType(&m_mt);
    FreeMediaType(m_mt);
    m_mt.InitMediaType();
    return CTransInPlaceFilter::CompleteConnect(dir, pReceivePin);
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::Transform(IMediaSample *pSample)
{
    if (!m_Enabled)
    {
        return S_OK;
    }

    BYTE *pBuffer = NULL;
    HRESULT hr;
    bool FormatChanged = false;

    //  get valid current input media type
    hr = pSample->GetPointer(&pBuffer);
    CHECK_HR(hr);

    m_CurrentSample.BufferSize = pSample->GetActualDataLength();
    m_CurrentSample.pImageBits = pBuffer;

    AM_MEDIA_TYPE *pmt = NULL;
    hr = pSample->GetMediaType(&pmt);
    if (pmt)
    {
        m_mt = CMediaType(*pmt);
        DeleteMediaType(pmt);
        FormatChanged = true;
    }
    else if (!m_mt.IsValid())
    {
        FreeMediaType(m_mt);
        hr = m_pInput->ConnectionMediaType(&m_mt);
        CHECK_HR(hr);
        FormatChanged = true;
    }

    //	prepare Graphics object based on input video
    BITMAPINFO *pBmInfo = NULL;
    VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)m_mt.pbFormat;
    VIDEOINFOHEADER2 *pVih2 = (VIDEOINFOHEADER2 *)m_mt.pbFormat;
    m_AvgTimePerFrame = 0;
    //	detect frame type
    m_DetectedFrameType = ftProgressive;
    if (m_mt.formattype == FORMAT_MPEG2Video
        || m_mt.formattype == FORMAT_VideoInfo2)
    {
        if (pVih2->dwInterlaceFlags & AMINTERLACE_IsInterlaced)
        {
            m_DetectedFrameType	= ftBottomFieldFirst;
            if (pVih2->dwInterlaceFlags & AMINTERLACE_Field1First)
            {
                m_DetectedFrameType	= ftTopFieldFirst;
            }
        }
    }
    if (m_mt.formattype == FORMAT_VideoInfo)
    {
        pBmInfo = (BITMAPINFO *) &(pVih->bmiHeader);
        m_AvgTimePerFrame = pVih->AvgTimePerFrame;
    }
    else if (m_mt.formattype == FORMAT_VideoInfo2)
    {
        pBmInfo = (BITMAPINFO *) &(pVih2->bmiHeader); 	
        m_AvgTimePerFrame = pVih2->AvgTimePerFrame;

    }
    CheckPointer(pBmInfo, S_OK);
    if (FormatChanged)
    {
        m_CurrentSample.Width = pBmInfo->bmiHeader.biWidth;
        m_CurrentSample.Height = abs(pBmInfo->bmiHeader.biHeight);
        m_CurrentSample.Stride = pBmInfo->bmiHeader.biSizeImage / m_CurrentSample.Height;
        if (!m_CurrentSample.Stride)
        {	
            m_CurrentSample.Stride = ((m_CurrentSample.Width * pBmInfo->bmiHeader.biBitCount / 8) + 3) & ~3;	
        }
        if (pBmInfo->bmiHeader.biHeight > 0)
        {
            //	bottom-up DIB
            m_CurrentSample.Stride = -m_CurrentSample.Stride;
        }
        if (m_AvgTimePerFrame)
        {
            m_FrameRate = 10000000. / m_AvgTimePerFrame;
        }
        else
        {
            m_FrameRate = 1;
        }
    }
    //	get sample time
    REFERENCE_TIME rtTime = 0;
    REFERENCE_TIME rtTime2 = 0;
    hr = pSample->GetTime(&rtTime, &rtTime2);
    rtTime += m_StartOffset;
    
    
    //CHECK_HR(hr);
    double dTime = (long double)rtTime / 10000000;

    //	perf test vars
#ifdef SHOW_PERF
    LARGE_INTEGER m_Onesec;
    LARGE_INTEGER m_Started;
    LARGE_INTEGER Current;
    QueryPerformanceFrequency(&m_Onesec);
    QueryPerformanceCounter(&m_Started);
#endif

    Gdiplus::Bitmap Back(pBmInfo, pBuffer);
    Gdiplus::Graphics Graphics(&Back);
    {
        //	protect list
        CAutoLock cAutoLock(&m_ParamLock);

        // now draw images
        hr = DrawAllImages(Graphics, Back.GetWidth(), Back.GetHeight(), dTime);
    }
#ifdef SHOW_PERF
    QueryPerformanceCounter(&Current);
    {
        //	perf test
        //double dFps = (long double)m_Onesec.QuadPart /  (long double)(Current.QuadPart - m_Started.QuadPart);
        double msec = (long double)(Current.QuadPart - m_Started.QuadPart) * 1000. / (long double)m_Onesec.QuadPart;
        WCHAR buf[300];
//		_snwprintf(buf, 300, L"%g", dFps);
        _snwprintf(buf, 300, L"%03.2f", msec);
        Gdiplus::Font myFont(L"Arial", 24);
        Gdiplus::PointF origin(Back.GetWidth() / 10, Back.GetHeight() / 10);
        Gdiplus::SolidBrush Brush(Gdiplus::Color(255, 255, 255, 10));
        // Draw string.
        Graphics.DrawString(buf, -1,	&myFont, origin, &Brush);
    }
#endif

    return S_OK; 
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawImageSequence(CgsOverlayObject &Object, int X, int Y, 
                                            BYTE Alpha, double CurrentTime)
{
    if (Object.ImagesList.Count() <= 0 || Alpha == 0)
    {
        return S_OK;
    }
    if (Object.StartedTime == -1. || CurrentTime == 0)
    {
        Object.StartedTime = CurrentTime;
    }
    //	calculate framenum
    int FieldsPerFrame = 1;
    int Index = -1;
    int Align = 0;
    int Align2 = 0;
    int Index2 = -1;
    bool Finished = false;
    if (IsInterlacedFrame(UsingFrameType()))
    {
        //	calculate indexes for both dest fields
        if (IsInterlacedFrame(Object.FrameType))
        {
            //	So Index and Index2 will point on field number instead of frame number
            FieldsPerFrame = 2;
        }
        Index2 = (int)((CurrentTime - Object.StartedTime + 1. / m_FrameRate / 2.) * Object.FrameRate * FieldsPerFrame + 0.5 / Object.FrameRate);
        Align2 = Index2 & 1;
        //	now it in frames
        Index2 = LoopIndex(Index2 / FieldsPerFrame, Object.ImagesList.Count(), Object.Looped == TRUE, Finished);
    }
    Index = (int)((CurrentTime - Object.StartedTime) * Object.FrameRate * FieldsPerFrame + 0.5 / Object.FrameRate);
    Align = Index & 1;
    //	now it in frames
    Index = LoopIndex(Index / FieldsPerFrame, Object.ImagesList.Count(), Object.Looped == TRUE, Finished);

    if (!(Index >= 0 && Index < Object.ImagesList.Count()))
    {
        return S_OK;
    }

    //	process TurnOffAfter property
    if (Finished && Object.TurnOffAfter 
        && !(Object.InFading && !Object.IsDirectionFadeIn)) //	not in fading out
    {
        //	turn object off
        Object.Visible = false;	
        Object.InFading = true;
        Object.FadingStartTime = -1.;
        Object.IsDirectionFadeIn = false;
        Notify(nmObjectDisabled, Object.ID);
    }	

    //	let's draw
    if (Index2 != -1 && Index != Index2)
    {
        //	we have interlaced dest 
        //	where two source frames need to be drawed as two fields on one dest frame

/*		if (FieldsPerFrame == 2)
        {
            //	source is also interlaced so we have to keep fields order
            if (Object.FrameType == UsingFrameType() && ((Y & 1) == 1)
                || Object.FrameType != UsingFrameType() && ((Y & 1) == 0))
            {
                //	shift dest vertical position by 1
                Y++;
            }
        }*/

        if (UsingFrameType() == ftTopFieldFirst)
        {
            DrawBitmap(*Object.ImagesList[Index], X, Y, Alpha, ftTopFieldFirst);
            DrawBitmap(*Object.ImagesList[Index2], X, Y, Alpha, ftBottomFieldFirst);
        }
        else	//	BFF
        {
            DrawBitmap(*Object.ImagesList[Index], X, Y, Alpha, ftBottomFieldFirst);
            DrawBitmap(*Object.ImagesList[Index2], X, Y, Alpha, ftTopFieldFirst);
        }
    }
    else 
    {
        if (IsInterlacedFrame(UsingFrameType()) && IsInterlacedFrame(Object.FrameType))
        {
            //	both images are interlaced. we have to keep fields order 
            if (Object.FrameType == UsingFrameType() && ((Y & 1) == 1)
                || Object.FrameType != UsingFrameType() && ((Y & 1) == 0))
            {
                //	shift dest vertical position by 1
                Y++;
            }
        }
        DrawBitmap(*Object.ImagesList[Index], X, Y, Alpha);
    }

    return S_OK; 
}
//------------------------------------------------------------------------------
int CgsImageOverlay::LoopIndex(int Index, int Count, bool Looped, bool &Finished)
{
    Finished = false;
    if (Looped == FALSE && Index >= Count)
    {
        Index = Count - 1;
        Finished = true;
    }
    Index = Index % Count;
    if (Index < 0)
    {
        if (Looped == TRUE)
        {
            Index = Count - 1 - abs(Index);
        }
        else
        {
            Index = 0;
            Finished = true;
        }
    }
    return Index;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawObject(Gdiplus::Graphics &Graphics, CgsOverlayObject &Object, 
                                        int CanvasWidth, int CanvasHeight, double CurrentTime)
{
    if (!(Object.Visible || Object.InFading))
    {
        return S_OK;
    }

    //	build dynamic objects
    switch(Object.Type)
    {
        case otTimecode:
                DynamicBuildTimecode(Object, CurrentTime);
                break;
        case otCrawl:
                DynamicBuildCrawl(Object, CanvasWidth);
                break;
    }

    int X, Y;
    double	dSafeArea = Object.SafeArea / 100.;
    //	set X
    switch(Object.Alignment)
    {
        case oaUnaligned: 
                            X = Object.X;
                            break;
        case oaBottomLeft: 
        case oaLeft: 
        case oaTopLeft: 
                            X = (int)(CanvasWidth * dSafeArea);
                            break;
        case oaBottomRight: 
        case oaRight: 
        case oaTopRight: 
                            X = (int)(CanvasWidth - Object.Width - CanvasWidth * dSafeArea);
                            break;
        default:
                            X = (CanvasWidth - Object.Width) / 2;
    }
    //	set Y
    switch(Object.Alignment)
    {
        case oaUnaligned: 
                            Y = Object.Y;
                            break;
        case oaTopLeft: 
        case oaTop: 
        case oaTopRight: 
                            Y = (int)(CanvasHeight * dSafeArea);
                            break;
        case oaBottomLeft: 
        case oaBottom: 
        case oaBottomRight: 
                            Y = (int)(CanvasHeight - Object.Height - CanvasHeight * dSafeArea);
                            break;
        default:
                            Y = (CanvasHeight - Object.Height) / 2;
    }

    BYTE FinalAlpha = Object.Alpha;

    // Fading calculations
    if (Object.InFading)
    {
        if (Object.FadingStartTime == -1.)
        {
            Object.FadingStartTime = CurrentTime;	
        }
        int FadingDur = Object.FadeInMsec;
        if (!Object.IsDirectionFadeIn)
        {	
            //	Fade-out
            FadingDur = Object.FadeOutMsec;
        }
        double XVal = -1.;
        if (FadingDur > 0)
        {
            XVal = (CurrentTime - Object.FadingStartTime) * 1000. / FadingDur;
        }
        if (XVal >= 0. && XVal <= 1.)
        {
            //	in-process
            double Offset = Object.IsDirectionFadeIn ? 0. : 1.;
            double SinX = Sinusoid(Offset + XVal);
            FinalAlpha = (BYTE) ((double)FinalAlpha * SinX + 0.5);
        }
        else
        {
            FinalAlpha = Object.IsDirectionFadeIn ? FinalAlpha : 0;
            Object.InFading = false;	
        }
    }


    //	Draw
    switch (Object.Type)
    {
        case otStillImage:
            DrawBitmap(Object.Image, X, Y, FinalAlpha);
            break;
        case otImageSequence:
            DrawImageSequence(Object, X, Y, FinalAlpha, CurrentTime);
            break;
        case otRectangle:
            DrawBitmap(Object.Image, X, Y, FinalAlpha);
            break;
        case otTextString:
            DrawBitmap(Object.Image, X, Y, FinalAlpha);
            break;
        case otTimecode:
            DrawTimecode(Object, X, Y, FinalAlpha);
            break;
        case otCrawl:
            DrawCrawl(Object, X, Y, FinalAlpha, CurrentTime);
            break;
    }

    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawAllImages(Gdiplus::Graphics &Graphics, int CanvasWidth, int CanvasHeight, double CurrentTime)
{
    int i;
    for (i = 0; i < m_List.Count(); i++)
    {
        if (m_List[i]->Visible || m_List[i]->InFading)
        {
            DrawObject(Graphics, *m_List[i], CanvasWidth, CanvasHeight, CurrentTime);
        }
    }
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawCrawl(CgsOverlayObject &Object, int X, int Y, BYTE Alpha, double CurrentTime)
{
    HRESULT hr;
    if (Alpha == 0)
    {
        return S_OK;
    }
    //	draw back
    if (Object.ImagesList.Count() > 0 && Object.ImagesList[0]->Symbol == L'')
    {
        if (Object.BackColor.A != 0) 
        {
            DrawBitmap(*Object.ImagesList[0], X, Y, Alpha);
        }
    }
    else
    {
        return E_FAIL;
    }

    // calculate offset in frames
    if (Object.StartedTime == -1. || CurrentTime == 0)
    {
        Object.StartedTime = CurrentTime;
    }
    //	calculate framenum
    int SampleIndex = (int)((CurrentTime - Object.StartedTime) * m_FrameRate + 0.5);
    
    switch (UsingFrameType())
    {
        case ftTopFieldFirst:
                hr = DrawCrawl(Object, X, Y, Alpha, SampleIndex * 2 * Object.Speed, ftTopFieldFirst);
                hr = DrawCrawl(Object, X, Y, Alpha, (SampleIndex * 2 + 1) * Object.Speed, ftBottomFieldFirst);
                break;

        case ftBottomFieldFirst:
                hr = DrawCrawl(Object, X, Y, Alpha, SampleIndex * 2 * Object.Speed, ftBottomFieldFirst);
                hr = DrawCrawl(Object, X, Y, Alpha, (SampleIndex * 2 + 1) * Object.Speed, ftTopFieldFirst);
                break;

        default:
                hr = DrawCrawl(Object, X, Y, Alpha, SampleIndex * Object.Speed, ftProgressive);
                break;
    }

    return hr;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawCrawl(CgsOverlayObject &Object, int X, int Y, BYTE Alpha, 
                                   int TotalPixelOffset, gsVideoFrameType DestScanLinesFilter)
{
    HRESULT hr;
    int PixelOffset = 0;
    //	width of visible window
    int VisibleWidth = Object.ImagesList[0]->Width;
    if (VisibleWidth == 0 || Object.Image.Width == 0)
    {
        return S_OK;
    }
    if (X < 0)
    {
        VisibleWidth += X;
        if (VisibleWidth < 0)
        {
            VisibleWidth = 0;
        }
    }
    if (X > 0 && VisibleWidth + X > m_CurrentSample.Width)
    {
        VisibleWidth = m_CurrentSample.Width - X;
    }
    //	calculate max and min pixel offsets
    int PeriodLength = Object.Image.Width;
    int WholeMaxPixelOffset = PeriodLength * Object.RepeatTimes;

    if (Object.RepeatTimes > 0)
    {
        if (!Object.AddEmptyPageAtEnd)
        {
            WholeMaxPixelOffset -= VisibleWidth;
        }
    }
    if (WholeMaxPixelOffset < 0)
    {
        WholeMaxPixelOffset = 0;
    }

    int Delta = 0;
    if (Object.InsertEmptyPageInFront)
    {
        Delta = VisibleWidth;
    }

    //	We have title window with width equal VisibleWidth
    //	and "timeline" wich looks like:
    //	First_blank_page-Loop-Loop-Loop-Last_blank_page
    //	We will "look" thru title Window on Timeline
    //	Title Window will move from zero position - left edge of window is on left edge of timeline
    //	to maximum allowed  - right edge of window is on right edge of timeline (or endless if RepeatTimes == 0)
    //
    //	Blank pages has VisibleWidth length
    //	let's begin

    //	offset of current drawing in Title Window
    int WindowOffset = 0;
    //	width of current drawing
    int CurrentWidth;
    //	timelime offset of current drawing
    int CurrentOffset;

    //	test end conditions
    if (Object.RepeatTimes > 0 && TotalPixelOffset - Delta >= WholeMaxPixelOffset)
    {
        TotalPixelOffset = WholeMaxPixelOffset + Delta;
        if (Object.TurnOffAfter 
            && !(Object.InFading && !Object.IsDirectionFadeIn)) //	not in fading out
        {
            //	turn object off
            Object.Visible = false;	
            Object.InFading = true;
            Object.FadingStartTime = -1.;
            Object.IsDirectionFadeIn = false;
            Notify(nmObjectDisabled, Object.ID);
        }
    }
    //	repeat until we'll paint whole Title Window
    while (WindowOffset < VisibleWidth)
    {
        CurrentOffset = TotalPixelOffset - Delta + WindowOffset;
        CurrentWidth = 0;
        if (CurrentOffset < 0)
        {
            //	this is preroll - first blank page, skip
            CurrentWidth = abs(CurrentOffset);
            if (CurrentWidth > VisibleWidth - WindowOffset)
            {
                CurrentWidth = VisibleWidth - WindowOffset;				
            }
        }
        else
        {
            if (Object.RepeatTimes > 0 && CurrentOffset / PeriodLength >= Object.RepeatTimes)
            {
                //	this is end blank page, skip it
                CurrentWidth = VisibleWidth - WindowOffset;	
            }
            else
            {
                CurrentOffset = CurrentOffset % PeriodLength;
                CurrentWidth = Object.Image.Width - CurrentOffset;
                if (CurrentWidth > VisibleWidth - WindowOffset)
                {
                    CurrentWidth = VisibleWidth - WindowOffset;				
                }
                hr = DrawBitmapRegion(Object.Image, X + WindowOffset, Y, CurrentOffset, 0, CurrentWidth, Object.Image.Height, 
                                    Alpha, DestScanLinesFilter);
            }

        }
        //	move pointer
        WindowOffset += CurrentWidth;
    }

    return S_OK;
}
//------------------------------------------------------------------------------
//	DestScanLinesFilter controls wich dest scan lines used during drawing
//	ftProgressive - all
//	ftTopFieldFirst - even (0, 2, 4, ...)
//	ftBottomFieldFirst - odd (1, 3, 5, ...)
HRESULT CgsImageOverlay::DrawBitmapRegion(CgsBitmap &Bitmap, int DestX, int DestY, 
                                          int SrcX, int SrcY, int Width, int Height, 
                                          BYTE Alpha, gsVideoFrameType DestScanLinesFilter)
{
    if (Alpha == 0 || Width == 0 || Height == 0)
    {
        return S_OK;
    }
    //	Calculate intersection region
    int dstX, dstY, W, H;
    int srcX, srcY;
    
    W = Width;// > Bitmap.Width ? Bitmap.Width : Width;
    H = Height;// > Bitmap.Height ? Bitmap.Height : Height;
    dstX = DestX;
    dstY = DestY;
    srcX = SrcX;
    srcY = SrcY;

    if (m_CurrentSample.Width - dstX < W)
    {
        W = m_CurrentSample.Width - dstX;
    }
    else if (dstX < 0)
    {
        W = W + dstX;
        srcX -= dstX;
        dstX -= dstX; // 0
    }
    if (Bitmap.Width - srcX < W)
    {
        W = Bitmap.Width - srcX;
    }
    else if (srcX < 0)
    {
        W = W + srcX;
        dstX -= srcX;
        srcX -= srcX;
    }

    if (m_CurrentSample.Height - dstY < H)
    {
        H = m_CurrentSample.Height - dstY;
    }
    else if (dstY < 0)
    {
        H = H + dstY;
        srcY -= dstY;
        dstY -= dstY; // 0
    }
    if (Bitmap.Height - srcY < H)
    {
        H = Bitmap.Height - srcY;
    }
    else if (srcY < 0)
    {
        H = H + srcY;
        dstY -= srcY;
        srcY -= srcY;
    }

    //	check dest frame filter
    if (IsInterlacedFrame(DestScanLinesFilter))
    {
        int Align = 0;
        if (DestScanLinesFilter == ftBottomFieldFirst)
        {
            Align = 1;
        }
        if ((dstY & 1) != Align)
        {
            //	skip first scan line
            dstY ++;
            srcY ++;
            H--;
        }
    }

    if (W <= 0 || H <= 0)
    {
        //	out of view
        return S_OK;
    }

    int SkippedLines = IsInterlacedFrame(DestScanLinesFilter) ? 1 : 0;

    m_JobDesc.ForePad = Bitmap.Stride * (SkippedLines + 1) - W * 4;
    if (IsTopDown(Bitmap))
    {
        m_JobDesc.pForeBits = Bitmap.pImageBits + srcY * abs(Bitmap.Stride) + srcX * 4;
    }
    else
    {
        m_JobDesc.pForeBits = Bitmap.pImageBits + (Bitmap.Height - 1 - srcY) * abs(Bitmap.Stride) + srcX * 4;
    }

    m_JobDesc.BackPad = m_CurrentSample.Stride * (SkippedLines + 1) - W * 4;
    if (IsTopDown(m_CurrentSample))
    {
        m_JobDesc.pBackBits = m_CurrentSample.pImageBits + dstY * abs(m_CurrentSample.Stride) + dstX * 4;
    }
    else
    {
        m_JobDesc.pBackBits = m_CurrentSample.pImageBits + (m_CurrentSample.Height - 1 - dstY) * abs(m_CurrentSample.Stride) + dstX * 4;
    }
    m_JobDesc.Alpha = Alpha;
    m_JobDesc.Width = W;
    m_JobDesc.Height = SkippedLines == 0 ? H : (H + 1) / 2;
    m_JobDesc.ForeStride = Bitmap.Stride * (SkippedLines + 1);
    m_JobDesc.BackStride = m_CurrentSample.Stride * (SkippedLines + 1);
    //	now we are ready for compositing
    int i;
    for (i = 0; i < m_WorkersList.Count(); i++)
    {
        m_WorkersList[i]->BeginJob();
    }
    //	now wait finish
    for (i = 0; i < m_WorkersList.Count(); i++)
    {
        m_WorkersList[i]->WaitDone();
    }
    return S_OK;

}
//------------------------------------------------------------------------------
bool CgsImageOverlay::FileExists(WCHAR *FileName)
{
    DWORD attr = GetFileAttributesW(FileName);
    return attr != 0xFFFFFFFF;
}
//------------------------------------------------------------------------------
HRESULT CgsImageOverlay::DrawBitmap(CgsBitmap &Bitmap, int X, int Y, BYTE Alpha, gsVideoFrameType DestScanLinesFilter)
{
    return DrawBitmapRegion(Bitmap, X, Y, 0, 0, Bitmap.Width, Bitmap.Height, Alpha, DestScanLinesFilter);
}
//------------------------------------------------------------------------------
CgsBitmap & CgsBitmap::operator=(CgsBitmap &Right)
{
    if (this != &Right)
    {
        SAFE_A_DELETE(pImageBits);
        BufferSize = 0;
        if (Right.pImageBits && Right.BufferSize)
        {
            pImageBits		= new BYTE[Right.BufferSize];	
            BufferSize		= Right.BufferSize;
            Stride			= Right.Stride;
            Width			= Right.Width;
            Height			= Right.Height;
            memcpy(pImageBits, Right.pImageBits, BufferSize);
            Symbol			= Right.Symbol;
        }
    }
    return *this;
}
//------------------------------------------------------------------------------
CgsBitmap::CgsBitmap(Gdiplus::Bitmap &Right)
{
    BufferSize = 0;
    pImageBits = 0;
    CopyFromBitmap(Right);
}
//------------------------------------------------------------------------------
bool CgsBitmap::CopyFromBitmap(Gdiplus::Bitmap &Right)
{
    SAFE_A_DELETE(pImageBits);
    Gdiplus::Status Status;
    Gdiplus::BitmapData Data;
    Status = Right.LockBits(&Gdiplus::Rect(0, 0, Right.GetWidth(), Right.GetHeight()),
            Gdiplus::ImageLockModeRead,
            PixelFormat32bppARGB,
            &Data);
    if (Status == Gdiplus::Ok)
    {
        Width = Data.Width;
        Height = Data.Height;
        Stride = Data.Stride;
        BufferSize = abs(Data.Stride) * Data.Height;
        pImageBits = new BYTE[BufferSize];
        memcpy(pImageBits, Data.Scan0, BufferSize);
        Right.UnlockBits(&Data);
        return true;
    }
    return false;
}
//------------------------------------------------------------------------------
bool CgsBitmap::CopyToBitmap(Gdiplus::Bitmap &Right)
{
    Gdiplus::Status Status;
    Gdiplus::BitmapData Data;
    Status = Right.LockBits(&Gdiplus::Rect(0, 0, Right.GetWidth(), Right.GetHeight()),
            Gdiplus::ImageLockModeWrite,
            PixelFormat32bppARGB,
            &Data);
    if (Status == Gdiplus::Ok
        && Width == Data.Width
        && Height == Data.Height
        && Stride == Data.Stride
        && BufferSize == abs(Data.Stride) * Data.Height
        )
    {
        memcpy(Data.Scan0, pImageBits, BufferSize);
        Right.UnlockBits(&Data);
        return true;
    }
    return false;
}
//------------------------------------------------------------------------------
//	top-down <-> bottom-up
bool CgsBitmap::ChangeOrientation()
{
    if (!BufferSize || !pImageBits)
    {
        return false;
    }
    int i, j;
    BYTE *Bits = new BYTE[BufferSize];
    int PositiveStride = abs(Stride);
    for (i = 0, j = Height - 1; j >= 0; i++, j--)
    {
        memcpy(Bits + i * PositiveStride,  pImageBits + j * PositiveStride, PositiveStride);
    }
    SAFE_A_DELETE(pImageBits);
    pImageBits = Bits;
    return true;
}
//------------------------------------------------------------------------------
#define DIVIDE_BY_255(thisInput) ((thisInput) >> 8)
bool DrawSoftAlphaFastMPWorker(CWorker *Caller)
{
    if (!Caller || !Caller->Tag)
    {
        return false;
    }
    JobDescription *pJobDesc = (JobDescription *)Caller->Tag;
    int Rows = (int)((float)pJobDesc->Height  / pJobDesc->WorkersCount + 0.5);
    int PrevWorkersRows = Rows;
    if ((Caller->Index + 1) * Rows > pJobDesc->Height)
    {
        Rows = pJobDesc->Height - Caller->Index * Rows;
    }
    BYTE *pixelsBg = pJobDesc->pBackBits + Caller->Index * PrevWorkersRows * pJobDesc->BackStride;
    BYTE* pixelsFg = pJobDesc->pForeBits + Caller->Index * PrevWorkersRows * pJobDesc->ForeStride;

    int px, py;
    UINT ConstAlpha = pJobDesc->Alpha;
    UINT Alpha;
    ColorChannels *pFore = (ColorChannels *)pixelsFg;
    ColorChannels *pBack = (ColorChannels *)pixelsBg;
    ConstAlpha++; // inc alpha
    for (py = 0; py < Rows; py++)
    {
        for (px = 0; px < pJobDesc->Width; px++, pFore++, pBack++)
        {
            if (!pFore->Alpha)
            {
                continue;
            } 
            Alpha = DIVIDE_BY_255((pFore->Alpha) * ConstAlpha) + 1;  // (Alpha + 1) just to get 255*255>>8 == 255
            if (Alpha >= 255)
            {
                *pBack	   	= *pFore;;
                continue;
            }    
            pBack->Blue		= DIVIDE_BY_255((pFore->Blue - pBack->Blue) * Alpha) + pBack->Blue;
            pBack->Green	= DIVIDE_BY_255((pFore->Green - pBack->Green) * Alpha) + pBack->Green;
            pBack->Red		= DIVIDE_BY_255((pFore->Red - pBack->Red) * Alpha) + pBack->Red;
    //		pxD[px+3]	= pCurrentRow->Val[255 - pixelsBg[px+3]] + pixelsBg[px+3];
        }
        pFore += pJobDesc->ForePad / 4;
        pBack += pJobDesc->BackPad / 4;
    }
    return true;
}
#undef DIVIDE_BY_255
//---------------------------------------------------------------------------
//	Function returns(X:Y):
//	-1:1			-       -
//	 0:0			  \   /	
//	 1:1			    -
__inline double CgsImageOverlay::Sinusoid(double X)
{
    return (sin((X - 0.5) * M_PI) + 1.) / 2.;
}
//---------------------------------------------------------------------------
HRESULT CgsImageOverlay::FastBlur(CgsBitmap &img, int radius)
{

    if (radius < 1)
    {
        return S_OK;
    }
    int w = img.Width;
    int h = img.Height;
    int wm = w - 1;
    int hm = h - 1;
    int wh = w * h;
    int div = radius + radius + 1;
    int *a = new int[wh];
    int *r = new int[wh];
    int *g = new int[wh];
    int *b = new int[wh];
    int asum, rsum, gsum, bsum, x, y, i, yp, yi, yw;
    int *vmin = new int[max(w, h)];
    int *vmax = new int[max(w, h)];
    ColorChannels2 *pix = (ColorChannels2 *)img.pImageBits;
    ColorChannels2 p, p1, p2;
    int *dv = new int[256 * div];

    for (i = 0; i< 256 * div; i++)
    {
        dv[i] = (i / div);
    }

    yw = yi = 0;

    for (y = 0; y < h; y++)
    {
        asum = rsum = gsum = bsum = 0;

        for (i = -radius; i <= radius; i++)
        {
            p = pix[yi + min(wm, max(i, 0))];
            asum += p.Alpha;
            rsum += p.Red;
            gsum += p.Green;
            bsum += p.Blue;
        }

        for (x = 0; x < w; x++)
        {

            a[yi] = dv[asum];
            r[yi] = dv[rsum];
            g[yi] = dv[gsum];
            b[yi] = dv[bsum];

            if (y == 0)
            {
                vmin[x] = min(x + radius + 1, wm);
                vmax[x] = max(x - radius, 0);
            }
            p1 = pix[yw + vmin[x]];
            p2 = pix[yw + vmax[x]];

            asum += p1.Alpha - p2.Alpha;
            rsum += p1.Red - p2.Red;
            gsum += p1.Green - p2.Green;
            bsum += p1.Blue - p2.Blue;
            yi++;
        }
        yw += w;
    }

    for (x = 0; x < w; x++)
    {
        asum = rsum = gsum = bsum = 0;
        yp = -radius * w;

        for (i = -radius; i <= radius; i++)
        {
            yi = max(0, yp) + x;
            asum += a[yi];
            rsum += r[yi];
            gsum += g[yi];
            bsum += b[yi];
            yp += w;
        }
        yi = x;

        for (y = 0; y < h; y++)
        {
            pix[yi].dwValue = dv[asum] << 24 | (dv[rsum] << 16) | (dv[gsum] << 8) | dv[bsum];

            if (x == 0)
            {
                vmin[y] = min(y + radius + 1, hm) * w;
                vmax[y] = max(y - radius, 0) * w;
            }
            p1.iValue = x + vmin[y];
            p2.iValue = x + vmax[y];

            asum += a[p1.iValue] - a[p2.iValue];
            rsum += r[p1.iValue] - r[p2.iValue];
            gsum += g[p1.iValue] - g[p2.iValue];
            bsum += b[p1.iValue] - b[p2.iValue];

            yi += w;
        }
    }

    delete[] a;
    delete[] r;
    delete[] g;
    delete[] b;
    delete[] vmin;
    delete[] vmax;
    delete[] dv;

    return S_OK;
}
//---------------------------------------------------------------------------
__inline double Frame2Seconds(int Frame, double Rate)
{
    return (double)Frame / Rate;
}
//---------------------------------------------------------------------------
//	Type:
//	0 - frames
//	1 - non drop frame SMPTE
//	2 - drop frame SMPTE
gsBSTR CgsImageOverlay::Frames2Time(long Frame, double Rate, int Type, bool bOnlyLastDelimiterIsFlag)
{
    #define DBL_ACCURACY 0.0001
    int BaseRate = int(Rate * 100. + DBL_ACCURACY);
    double UsingRate = Rate;
    long UsingFrame = Frame;
    int OutH, OutM, OutS, OutF; 
    bool bUseDropFrame = false;
    WCHAR szBuf[100];

    if (Type == 0)
    {
        swprintf_s(szBuf, 100, TEXT("%d\0"), Frame);
        return gsBSTR(szBuf);
    }
        
    if (BaseRate == 2997)
    {
        //  NTSC
        UsingRate = 30.;
        bUseDropFrame = Type == 2 ? true : false;
        if (bUseDropFrame)
        {
            int MinutesPassed = (int)floor(Frame2Seconds(UsingFrame, UsingRate) / 60.);
            int AlreadyDroppedLabels = (int)((MinutesPassed - floor((double)MinutesPassed / 10)) * 2);
            int TotalMinutesPassed = (int)floor(Frame2Seconds(UsingFrame + AlreadyDroppedLabels, UsingRate) / 60.);
            int DroppedLabels = (int)((TotalMinutesPassed - floor((double)TotalMinutesPassed / 10)) * 2);
            
            UsingFrame += DroppedLabels;          
        }
    }
    else
    {
        if (fabs(Rate - floor(Rate + DBL_ACCURACY)) > DBL_ACCURACY)
        {
            //	not integer framerate
            bUseDropFrame = Type == 2 ? true : false;
            if (!bUseDropFrame)
            {
                //	for not-integer framerates use:
                //	NDF: rounded up to integer
                //	DF: real framerate
                UsingRate = int(Rate + 1.);
            }
        }
    }
    double UsingTime = Frame2Seconds(UsingFrame, UsingRate); 
    OutH = (int)floor(UsingTime / (60 * 60));
    OutM = (int)(floor(UsingTime / 60.) - OutH * 60);
    OutS = (int)(floor(UsingTime) -  OutH * 60 * 60 - OutM * 60);
    OutF = (int)(floor((UsingTime - floor(UsingTime)) * UsingRate + DBL_ACCURACY));
    wchar_t Separator = bUseDropFrame && !bOnlyLastDelimiterIsFlag ? L';' : L':';
    wchar_t LastSeparator = bUseDropFrame ? L';' : L':';
    swprintf_s(szBuf, 100, TEXT("%02d%c%02d%c%02d%c%02d\0"), OutH, Separator, OutM, Separator, OutS, LastSeparator, OutF);
    return gsBSTR(szBuf);
    #undef DBL_ACCURACY

    // previous version
/*    int h;
    int min;
    int sec;
    int frames;
    int ten, i;
    WCHAR szBuf[100];
    int Frame = (int)(Time * Base + 0.5);

    if (Type == 0)
    {
        swprintf_s(szBuf, 100, TEXT("%d\0"), Frame);
        return gsBSTR(szBuf);
    }

    if (((int)(Base * 100.)) == 2997)
    {
        Base = 30.;

        if (Type == 2)
        { 
            //	30fps drop frame!!
            ten = -1;

            for ( i = 0; i <= Frame; i += (30*60) )
            {
                ten++;

                if (ten == 10)
                {
                    ten = 0;
                }

                if (ten == 0)
                {
                    continue;
                }
                Frame += 2;
            }
            sec = (int)(Frame / Base);
            frames = (int)((Frame / Base - sec) * Base + 0.5);
            min = sec / 60;
            sec = sec - min * 60;
            h = min / 60;
            min = min - h * 60;
            swprintf_s(szBuf, 100, TEXT("%02d;%02d;%02d;%02d\0"), h, min, sec, frames);
            return gsBSTR(szBuf);
        }
    }
    sec = (int)(Frame / Base);
    frames = (int)((Frame / Base - sec) * Base + 0.5);
    min = sec / 60;
    sec = sec - min * 60;
    h = min / 60;
    min = min - h * 60;
    swprintf_s(szBuf, 100, TEXT("%02d:%02d:%02d:%02d\0"), h, min, sec, frames);
    return gsBSTR(szBuf);*/
}
//---------------------------------------------------------------------------
HRESULT CgsImageOverlay::NewSegment(REFERENCE_TIME tStart,
                                REFERENCE_TIME tStop, double dRate)
{
    m_StartOffset = tStart;
    return CTransInPlaceFilter::NewSegment(tStart, tStop, dRate);

}
//---------------------------------------------------------------------------
HRESULT CgsImageOverlay::StartStreaming(void)
{
    m_StartOffset = 0;
    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::SetFrameType(/* [in] */ gsVideoFrameType ForceFrameType)
{
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    m_ForcedFrameType = ForceFrameType;
    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::GetFrameType(/* [out] */ gsVideoFrameType *pForceFrameType,
                                        /* [out] */ gsVideoFrameType *pDetectedFrameType)
{
    CheckPointer(pForceFrameType, E_POINTER);
    CheckPointer(pDetectedFrameType, E_POINTER);

    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    *pForceFrameType = m_ForcedFrameType;
    *pDetectedFrameType = m_DetectedFrameType;
    return S_OK;
}
//---------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::RegisterNotifySink(/* [in] */ HWND hWindow, /* [in] */ UINT Msg)
{
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);
    
    NotifySink *NewSink = new NotifySink;
    
    NewSink->hWnd = hWindow;
    NewSink->Msg = Msg;
    if (m_SinkList.IndexOfValue(*NewSink) == -1)
    {
        m_SinkList.Add(NewSink);
        return S_OK;
    }
    delete NewSink;
    return S_FALSE;
}
//---------------------------------------------------------------------------
HRESULT __stdcall CgsImageOverlay::UnregisterNotifySink(/* [in] */ HWND hWindow, /* [in] */ UINT Msg)
{
    //	protect list
    CAutoLock cAutoLock(&m_ParamLock);

    NotifySink Sink;
    
    Sink.hWnd = hWindow;
    Sink.Msg = Msg;
    int Index = m_SinkList.IndexOfValue(Sink);
    if (Index == -1)
    {
        return S_FALSE;
    }
    m_SinkList.Delete(Index);
    return S_OK;
}
//---------------------------------------------------------------------------
void CgsImageOverlay::Notify(WPARAM wParam, LPARAM lParam)
{
    int i;
    for (i = 0; i < m_SinkList.Count(); i++)
    {
        PostMessage(m_SinkList[i]->hWnd, m_SinkList[i]->Msg, wParam, lParam);
    }
}
//---------------------------------------------------------------------------
