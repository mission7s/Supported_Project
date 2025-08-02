//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#pragma once
#include <streams.h>     // DirectShow (includes windows.h)
#include "FilterUids.h" 
#include "gsImageOverlay_h.h"
#include <gdiplus.h>
#include "VCTools.h"
#include "Worker.h"
#define SAFE_DELETE(pObject) if(pObject){ delete pObject; pObject = NULL;}
#define SAFE_A_DELETE(pObject) if(pObject){ delete[] pObject; pObject = NULL;}
#include <new>
using namespace std;
//------------------------------------------------------------------------------
class CWorkersList: public CCommonList<CWorker>
{
};
//---------------------------------------------------------------------------
struct JobDescription
{
    int WorkersCount;
    BYTE *pBackBits;
    BYTE *pForeBits;
    int BackPad;
    int ForePad;
    int Width;
    int Height;
    int ForeStride;
    int BackStride;
    BYTE Alpha;
};
//---------------------------------------------------------------------------
struct ColorChannels
{
  BYTE Blue;
  BYTE Green;
  BYTE Red;
  BYTE Alpha;
};
//---------------------------------------------------------------------------
union ColorChannels2
{
    struct
    {
      BYTE Blue;
      BYTE Green;
      BYTE Red;
      BYTE Alpha;
    };
    int iValue;
    DWORD dwValue;
};
//---------------------------------------------------------------------------
class CgsBitmapDesc
{
public:
    int		BufferSize;
    int		Stride;
    int		Width;
    int		Height;
    BYTE	*pImageBits;
};
//---------------------------------------------------------------------------
class CgsBitmap : public CgsBitmapDesc
{
public:
    WCHAR Symbol;

    ~CgsBitmap()
    {
        SAFE_A_DELETE(pImageBits);
    }
    CgsBitmap()
    {
        BufferSize	= 0;
        pImageBits	= 0;
        Stride		= 0;
        Width		= 0;
        Height		= 0;
    }
    void Clean()
    {
        SAFE_A_DELETE(pImageBits);
        BufferSize	= 0;
        Stride		= 0;
        Width		= 0;
        Height		= 0;
    }
    CgsBitmap(Gdiplus::Bitmap &Right);
    CgsBitmap &operator=(CgsBitmap &Right);
    bool CopyFromBitmap(Gdiplus::Bitmap &Right);
    bool CopyToBitmap(Gdiplus::Bitmap &Right);
    bool ChangeOrientation();
};
//------------------------------------------------------------------------------
__inline bool IsTopDown(CgsBitmapDesc &Bitmap)
{
    return Bitmap.Stride > 0;
}
//------------------------------------------------------------------------------
__inline bool IsRGBTopDown(AM_MEDIA_TYPE *pmt)
{
    return ((VIDEOINFOHEADER*)pmt->pbFormat)->bmiHeader.biHeight < 0;
}
//------------------------------------------------------------------------------
class CImagesList: public CCommonList<CgsBitmap>
{
public:
    int IndexOfSymbol(WCHAR SymbolToFind)
    {
        int i;
        for (i = 0; i < (int)m_List.size(); i++)
        {
            if (m_List[i]->Symbol == SymbolToFind)
            {
                return i;
            }
        }
        return -1;
    }
};
//------------------------------------------------------------------------------
__inline GS_COLOR CreateGS_COLOR(BYTE a, BYTE r, BYTE g, BYTE b)
{
    GS_COLOR New;
    New.A = a;
    New.R = r;
    New.G = g;
    New.B = b;
    return New;
}
__inline bool operator==(GS_COLOR &Left, GS_COLOR &Right)
{
    return Left.A == Right.A && Left.R == Right.R && Left.G == Right.G && Left.B == Right.B;
}
__inline bool operator!=(GS_COLOR &Left, GS_COLOR &Right)
{
    return !(Left == Right);
}
//------------------------------------------------------------------------------
class CgsOverlayObject
{
public:
    //	copy of GS_OVERLAY_OBJECT fields
    ObjectType		Type;
    bool			Visible;
    gsBSTR			TextString;
    ObjectAlignment Alignment;
    int				X;
    int				Y;
    int				SafeArea;
    BYTE			Alpha;
    int				FadeInMsec;
    int				FadeOutMsec;
    double			FrameRate;
    gsVideoFrameType FrameType;
    BOOL			Looped;
    int				FrameWidth;
    int				FrameHeight;
    int				CornerWidth;
    int				CornerHeight;
    GS_COLOR		InnerColor;
    int				StrokeWidth;
    GS_COLOR		OuterColor;
    BOOL			Antialiasing;
    GS_COLOR		BackColor;
    gsBSTR			FontName;
    int				FontSize;
    int				FontStyle;	
    GS_COLOR		ShadowColor;
    int				ShadowOffset;
    int				ShadowAngle;
    int				ShadowBlur;
    gsTimecodeType	TimecodeType;
    double			TimecodeOffset;
    int				VerticalOffset;
    int				Speed;
    int				RepeatTimes;
    BOOL			InsertEmptyPageInFront;
    BOOL			AddEmptyPageAtEnd;
    BOOL			TurnOffAfter;

    //	specific
    DWORD			ID;
    CgsBitmap		Image;
    CImagesList		ImagesList;
    int				Width;
    int				Height;
    double			StartedTime;
    double			FadingStartTime;
    bool			IsDirectionFadeIn;
    bool			InFading;
    int				SymbolWidth;
    int				SymbolHeight;
    gsBSTR			TimecodeTextString;

    CgsOverlayObject()
    {
        Type		= otStillImage;
        Visible		= false;
        Alignment	= oaBottomLeft;
        X			= 0;
        Y			= 0;
        SafeArea	= 0;		
        Width		= 0;
        Height		= 0;
        FrameRate	= 0.;
        Looped		= TRUE;
        StartedTime	= -1.;
        Alpha		= 255;
        FadeInMsec	= 0;
        FadeOutMsec = 0;
        FrameWidth	= 100;
        FrameHeight = 50;
        CornerWidth	= 0;
        CornerHeight= 0;
        InnerColor	= CreateGS_COLOR(255, 0, 0, 0);
        StrokeWidth	= 0;
        OuterColor	= CreateGS_COLOR(255, 255, 255, 255);
        Antialiasing = 1;
        BackColor	= CreateGS_COLOR(255, 0, 0, 0);
        FontSize	= 0;
        FontStyle   = fsRegular;	
        ShadowColor	= CreateGS_COLOR(255, 0, 0, 0);
        ShadowOffset = 3;
        ShadowAngle	= 135;
        ShadowBlur	= 0;
        InFading	= false;
        TimecodeType = ttSmpte;
        TimecodeOffset = 0.;

    };
    CgsOverlayObject & operator=(GS_OVERLAY_OBJECT &Right)
    {
        Type		= Right.Type;
        Visible		= Right.Visible ? TRUE: FALSE;
        TextString	= Right.TextString;
        Alignment	= Right.Alignment;
        X			= Right.X;
        Y			= Right.Y;
        SafeArea	= Right.SafeArea;
        Alpha		= Right.Alpha;
        FadeInMsec	= Right.FadeInMsec;
        FadeOutMsec = Right.FadeOutMsec;
        FrameRate	= Right.FrameRate;
        FrameType	= Right.FrameType;
        Looped		= Right.Looped;
        FrameWidth	= Right.FrameWidth;
        FrameHeight	= Right.FrameHeight;
        CornerWidth	= Right.CornerWidth;
        CornerHeight= Right.CornerHeight;
        InnerColor	= Right.InnerColor;
        StrokeWidth	= Right.StrokeWidth;
        OuterColor	= Right.OuterColor;
        Antialiasing = Right.Antialiasing;
        BackColor	= Right.BackColor;
        FontName	= Right.FontName;
        FontSize	= Right.FontSize;
        FontStyle	= Right.FontStyle;	
        ShadowColor	= Right.ShadowColor;
        ShadowOffset = Right.ShadowOffset;
        ShadowAngle	= Right.ShadowAngle;
        ShadowBlur	= Right.ShadowBlur;
        TimecodeType = Right.TimecodeType;
        TimecodeOffset = Right.TimecodeOffset;
        VerticalOffset	= Right.VerticalOffset;
        Speed		= Right.Speed;
        RepeatTimes = Right.RepeatTimes;
        InsertEmptyPageInFront = Right.InsertEmptyPageInFront;
        AddEmptyPageAtEnd = Right.AddEmptyPageAtEnd;
        TurnOffAfter = Right.TurnOffAfter;

        return *this;
    }
    operator GS_OVERLAY_OBJECT()
    {
        GS_OVERLAY_OBJECT New;
        New.Type		= Type;
        New.Visible		= Visible;
        New.TextString	= TextString.Copy();
        New.Alignment	= Alignment;
        New.X			= X;
        New.Y			= Y;
        New.SafeArea	= SafeArea;
        New.Alpha		= Alpha;
        New.FadeInMsec	= FadeInMsec;
        New.FadeOutMsec = FadeOutMsec;
        New.FrameRate	= FrameRate;
        New.FrameType	= FrameType;
        New.Looped		= Looped; 
        New.FrameWidth	= FrameWidth;
        New.FrameHeight	= FrameHeight;
        New.CornerWidth	= CornerWidth;
        New.CornerHeight= CornerHeight;
        New.InnerColor	= InnerColor;
        New.StrokeWidth	= StrokeWidth;
        New.OuterColor	= OuterColor;
        New.Antialiasing = Antialiasing;
        New.BackColor	= BackColor;
        New.FontName	= FontName.Copy();
        New.FontSize	= FontSize;
        New.FontStyle	= FontStyle;	
        New.ShadowColor	= ShadowColor;
        New.ShadowOffset = ShadowOffset;
        New.ShadowAngle	= ShadowAngle;
        New.ShadowBlur	= ShadowBlur;
        New.TimecodeType = TimecodeType;
        New.TimecodeOffset = TimecodeOffset;
        New.VerticalOffset	= VerticalOffset;
        New.Speed		= Speed;
        New.RepeatTimes = RepeatTimes;
        New.InsertEmptyPageInFront = InsertEmptyPageInFront;
        New.AddEmptyPageAtEnd = AddEmptyPageAtEnd;
        New.TurnOffAfter = TurnOffAfter;

        return New;
    }
    CgsOverlayObject & operator=(CgsOverlayObject &Right)
    {
        //	assign GS_OVERLAY_OBJECT fileds
        GS_OVERLAY_OBJECT Temp = (GS_OVERLAY_OBJECT)Right;
        *this		= Temp;
        ::SysFreeString(Temp.TextString);
        ::SysFreeString(Temp.TextString);
        Temp.TextString = NULL;
        Temp.FontName = NULL;
        //	assign other fields
        ID			= Right.ID;
        Width		= Right.Width;
        Height		= Right.Height;
        StartedTime = Right.StartedTime;
        FadingStartTime = Right.FadingStartTime;
        IsDirectionFadeIn = Right.IsDirectionFadeIn;
        InFading	= Right.InFading;
        SymbolWidth	= Right.SymbolWidth;
        SymbolHeight = Right.SymbolHeight;
        TimecodeTextString = Right.TimecodeTextString;

        Image		= Right.Image;
        ImagesList.Clear();
        int i, cnt;
        cnt = Right.ImagesList.Count();
        for (i = 0; i < cnt; i++)
        {
            CgsBitmap *New = Right.ImagesList[i];
            ImagesList.Add(New);
        }
        return *this;
    }
    ~CgsOverlayObject()
    {
        ImagesList.Clear();
    };
};
//------------------------------------------------------------------------------
typedef std::auto_ptr<CgsOverlayObject> CgsOverlayObjectPtr;
class OverlayObjectsList: public CCommonList<CgsOverlayObject>
{
public:
    int IndexOfID(DWORD ID)
    {
        int i;
        for (i = 0; i < (int)m_List.size(); i++)
        {
            if (m_List[i]->ID == ID)
            {
                return i;
            }
        }
        return -1;
    }

};
//------------------------------------------------------------------------------
struct TextDimensions
{
    Gdiplus::Rect TextBounds;
    int MovedByX;
    int MovedByY;
    int TotalWidth;
    int TotalHeight;
};
//------------------------------------------------------------------------------
struct NotifySink
{
    HWND	hWnd;
    UINT	Msg;
};
_inline bool operator== (NotifySink &Left, NotifySink &Right)
{
    return Left.hWnd == Right.hWnd && Left.Msg == Right.Msg;
}
_inline bool operator!= (NotifySink &Left, NotifySink &Right)
{
    return !(Left == Right);
}
//------------------------------------------------------------------------------
class CNotifySinkList : public CCommonList<NotifySink>
{
};
//------------------------------------------------------------------------------
class CgsImageOverlay :	public CTransInPlaceFilter,
                        public CPersistStream,
                        public IgsImageOverlay,
                        public ISpecifyPropertyPages
{
public:

    static CUnknown * WINAPI CreateInstance(LPUNKNOWN punk, HRESULT *phr);

    DECLARE_IUNKNOWN;
    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void ** ppv);

    // -------------------
    //	Overridden methods
    virtual HRESULT Transform(IMediaSample *pSample);
    virtual HRESULT CheckInputType(const CMediaType* mtIn);
    HRESULT CompleteConnect(PIN_DIRECTION dir,IPin *pReceivePin);
    virtual HRESULT NewSegment(REFERENCE_TIME tStart,
                                REFERENCE_TIME tStop, double dRate);
    virtual HRESULT StartStreaming(void);

    // -------------------
    //	IPersistStream methods
    HRESULT WriteToStream(IStream *pStream);
    HRESULT ReadFromStream(IStream *pStream);
    int SizeMax();
    STDMETHODIMP GetClassID(CLSID *pClsid);
    DWORD GetSoftwareVersion(void) { return 2; };

    // -------------------
    // ISpecifyPropertyPages method
    STDMETHODIMP GetPages(CAUUID *pPages);

    // -------------------
    //	Control interface methods
    virtual HRESULT __stdcall SetEnabled(/* [in] */ BOOL Enabled);
    
    virtual HRESULT __stdcall GetEnabled(/* [retval][out] */ BOOL *pEnabled);

    virtual HRESULT __stdcall AddObject(/* [in] */ GS_OVERLAY_OBJECT *pObject,
                                        /* [out] */ DWORD *ID);
    virtual HRESULT __stdcall InsertObject(/* [in] */ GS_OVERLAY_OBJECT *pObject,
                                        /* [out] */ DWORD *ID,
                                        /* [in] */ int Index);
    virtual HRESULT __stdcall DeleteObject(/* [in] */ DWORD ID);
    virtual HRESULT __stdcall MoveObject(/* [in] */ DWORD ID,
                                        /* [in] */ int NewIndex);
    virtual HRESULT __stdcall GetCount(/* [retval][out] */ int *pCount);
    virtual HRESULT __stdcall GetObjectProp(/* [in] */ int Index,
                                        /* [out] */ DWORD *ID,
                                        /* [retval][out] */ GS_OVERLAY_OBJECT *pObject);
    virtual HRESULT __stdcall GetObjectProp2(/* [in] */ DWORD ID,
                                        /* [retval][out] */ GS_OVERLAY_OBJECT *pObject);
    virtual HRESULT __stdcall SetObjectProp(/* [in] */ DWORD ID,
                                        /* [in] */ GS_OVERLAY_OBJECT *pObject);
    virtual HRESULT __stdcall SetFrameType(/* [in] */ gsVideoFrameType ForceFrameType);
    virtual HRESULT __stdcall GetFrameType(/* [out] */ gsVideoFrameType *pForceFrameType,
                                        /* [out] */ gsVideoFrameType *pDetectedFrameType);
    virtual HRESULT __stdcall RegisterNotifySink(/* [in] */ HWND hWindow, /* [in] */ UINT Msg);
    virtual HRESULT __stdcall UnregisterNotifySink(/* [in] */ HWND hWindow, /* [in] */ UINT Msg);

private:

    //	Constructor - just calls the base class constructor
    CgsImageOverlay(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr);

    ~CgsImageOverlay();

protected:
    HRESULT BuildObject(CgsOverlayObject &Object, GS_OVERLAY_OBJECT *pObject);
    HRESULT BuildStillImage(CgsOverlayObject &Object);
    HRESULT BuildRectangle(CgsOverlayObject &Object);
    HRESULT BuildRoundedRectangle(CgsOverlayObject &Object);
    HRESULT BuildImageSequence(CgsOverlayObject &Object);
    HRESULT BuildTextString(CgsOverlayObject &Object);
    HRESULT BuildTextStringCore(gsBSTR &TextString, CgsBitmap &Image, const CgsOverlayObject &Object, 
                                bool JustMeasure = false, TextDimensions *pDims = 0);
    HRESULT BuildTimecode(CgsOverlayObject &Object);
    HRESULT DynamicBuildTimecode(CgsOverlayObject &Object, double CurrentTime);
    HRESULT DynamicBuildCrawl(CgsOverlayObject &Object, int CanvasWidth);
    HRESULT BuildCrawl(CgsOverlayObject &Object);
    HRESULT DrawAllImages(Gdiplus::Graphics &Graphics, int CanvasWidth, int CanvasHeight, double CurrentTime);
    HRESULT DrawObject(Gdiplus::Graphics &Graphics, CgsOverlayObject &Object, int CanvasWidth, int CanvasHeight, double CurrentTime);
    bool	FileExists(WCHAR *FileName);
    HRESULT CreateBitmap(BSTR FileName, CgsBitmap &Image);
    HRESULT DrawBitmap(CgsBitmap &Bitmap, int X, int Y, BYTE Alpha, gsVideoFrameType DestScanLinesFilter = ftProgressive);
    HRESULT DrawBitmapRegion(CgsBitmap &Bitmap, int DestX, int DestY, 
                            int SrcX, int SrcY, int Width, int Height, 
                            BYTE Alpha, gsVideoFrameType DestScanLinesFilter);
    HRESULT DrawImageSequence(CgsOverlayObject &Object, int X, int Y, BYTE Alpha, double CurrentTime);
    HRESULT DrawCrawl(CgsOverlayObject &Object, int X, int Y, BYTE Alpha, double CurrentTime);
    HRESULT DrawCrawl(CgsOverlayObject &Object, int X, int Y, BYTE Alpha, int TotalPixelOffset, gsVideoFrameType DestScanLinesFilter);
    HRESULT DrawTimecode(CgsOverlayObject &Object, int X, int Y, BYTE Alpha);
    double	Sinusoid(double X);
    HRESULT FastBlur(CgsBitmap &img, int radius);
    gsBSTR  Frames2Time(long Frame, double Rate, int Type, bool bOnlyLastDelimiterIsFlag = true);
    void	Notify(WPARAM wParam, LPARAM lParam);
    int		LoopIndex(int Index, int Count, bool Looped, bool &Finished);
    _inline gsVideoFrameType UsingFrameType()
    {
        return m_ForcedFrameType != ftAuto ? m_ForcedFrameType : m_DetectedFrameType;
    };
    _inline bool IsProgressiveFrame(gsVideoFrameType Type)
    {
        return Type == ftProgressive || Type == ftAuto;
    };
    _inline bool IsInterlacedFrame(gsVideoFrameType Type)
    {
        return Type == ftBottomFieldFirst || Type == ftTopFieldFirst;
    };

    //	GDI+
    Gdiplus::GdiplusStartupInput	gdiplusStartupInput;
    ULONG_PTR						gdiplusToken;

    CMediaType			m_mt;
    LONG volatile		m_IDCounter;
    CCritSec			m_ParamLock; //	protects objects list
    OverlayObjectsList	m_List;
    bool				m_Enabled;
    CgsBitmapDesc		m_CurrentSample;
    double				m_FrameRate;
    REFERENCE_TIME		m_AvgTimePerFrame;
    REFERENCE_TIME		m_StartOffset;
    CWorkersList		m_WorkersList;
    JobDescription		m_JobDesc;
    gsVideoFrameType	m_ForcedFrameType;
    gsVideoFrameType	m_DetectedFrameType;
    CNotifySinkList		m_SinkList;

};
