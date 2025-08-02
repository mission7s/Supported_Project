//------------------------------------------------------------------------------
// Desc: Scenes Detector class definition
//
// Warning: class is not thread safe	
// Copyright (c) Dmitry Sinitsyn.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include "VclAnalogs.h"

#define STRETCH_FRAME_TO_WIDTH 	16 //8
#define STRETCH_FRAME_TO_HEIGHT 16 //8

//------------------------------------------------------------------------------
struct ColorTriple
{
    union
    {
        struct
        {
            int		RY;
            int		GU;
            int		BV;
        };
        int	AsArray[3];
    };
};
//------------------------------------------------------------------------------
#ifndef CutKindMasks_DEFINED
typedef enum
{
    ckNoCut					= 0, 
    ckNormalCut				= 0x0001,
    ckMixCut				= 0x0002,
    ckLowLumaBeginCut		= 0x0004,
    ckLowLumaEndCut			= 0x0008,
    ckHighLumaBeginCut		= 0x0010,
    ckHighLumaEndCut		= 0x0020,
    ckBeginCut				= 0x0040,
    ckEndCut				= 0x0080,
    ckColorBeginCut			= 0x0100,
    ckColorEndCut			= 0x0200,
    ckSameImageBeginCut		= 0x0400,
    ckSameImageEndCut		= 0x0800,
    ckTargetImageBeginCut	= 0x1000,
    ckTargetImageEndCut		= 0x2000,
    ckPeriodicalCut			= 0x4000
} CutKindMasks;
#endif
//------------------------------------------------------------------------------
template <class _Type> class CCalculator
{
public:
    long double	Average;
    long double	StdDeviation;
    int			Count;
    _Type		Max;
    _Type		Min;

    CCalculator() {Clear();};
    void __fastcall	Clear();
    void __fastcall	AddCase(_Type Value);
    void __fastcall	Calculate();
    static int __fastcall Round(long double Value) { return int(Value + 0.5); }	 

protected:
    _Type	m_AverageSummator;
    _Type	m_StdDeviationSummator;
};
typedef CCalculator<int> CCalculatorInt;

//------------------------------------------------------------------------------
//Frame analysis info
struct CAnalysisInfo
{
    double		One;
    double		Two;
    double		Threshold;
    double		TimeStamp;
    int			Lum;
    ColorTriple	ColorDiffs;
    double		TargetImageDiff;
    int			CutKind;
    LONGLONG	StartTime;
    LONGLONG	EndTime;
};
//---------------------------------------------------------------------------
class CAnalisysInfoList: public CCommonList<CAnalysisInfo>
{

};
//---------------------------------------------------------------------------
//	Scene info
typedef struct SCENE_INFO
{
    LONGLONG Time;
    int CutKind;
} SCENE_INFO;
//---------------------------------------------------------------------------
class CScenesList: public CCommonList<SCENE_INFO>
{

};
//---------------------------------------------------------------------------
//	One frame full image
class CFrameImageStore
{
public:
    BYTE		*pBuffer;
    int			BufferSize;
    int			Width;
    int			Height;
    LONGLONG	Time;
    int			FrameNumber;
    bool		IsYUV;

    CFrameImageStore()
    {
        Clear();
    }
    CFrameImageStore(int AFrameNumber, LONGLONG AFrameTime, BYTE *ABuffer, int ABufferSize, bool AIsYUV, int AWidth = 0, int AHeight = 0)
    {
        this->CFrameImageStore::CFrameImageStore();
        Copy(AFrameNumber, AFrameTime, ABuffer, ABufferSize, AIsYUV, AWidth, AHeight);	
    }
    CFrameImageStore(CFrameImageStore &Right)
    {
        this->Copy(Right);
    }
    void Copy(int AFrameNumber, LONGLONG AFrameTime, BYTE *ABuffer, int ABufferSize, bool AIsYUV, int AWidth = 0, int AHeight = 0)
    {
        Free();
        if (ABuffer)
        {
            pBuffer = (BYTE *)CoTaskMemAlloc(ABufferSize);
            if (pBuffer)
            {
                BufferSize 	= ABufferSize;
                memcpy(pBuffer, ABuffer, ABufferSize);
            }
        }
        Time		= AFrameTime;
        FrameNumber	= AFrameNumber;
        IsYUV		= AIsYUV;
        Width		= AWidth;
        Height		= AHeight;
    }
    CFrameImageStore & Copy(CFrameImageStore &Right)
    {
        this->Copy(Right.FrameNumber, Right.Time, Right.pBuffer, Right.BufferSize, Right.IsYUV, Right.Width, Right.Height);  
        return *this;
    }
    //	takes ownership
    CFrameImageStore & Attach(CFrameImageStore &Right)
    {
        Free();
        pBuffer		= Right.pBuffer;
        BufferSize 	= Right.BufferSize;
        Time		= Right.Time;
        FrameNumber	= Right.FrameNumber;
        IsYUV		= Right.IsYUV;
        Width		= Right.Width;
        Height		= Right.Height;
        // clear Right but do not delete buffer
        Right.pBuffer = NULL;
        Right.Free();
        return *this;
    }

    void Free()
    {
        if (pBuffer)
        {
            CoTaskMemFree((PVOID)pBuffer);
        }
        Clear();
    }
    ~CFrameImageStore()
    {
        Free();
    }
    _inline CFrameImageStore & operator=(CFrameImageStore &Right)
    {
        this->Copy(Right);
        return *this;
    }
protected:
    void Clear()
    {
        pBuffer		= NULL;
        BufferSize 	= 0;
        Width		= 0;
        Height		= 0;
        Time		= -1;
        FrameNumber	= -1;
        IsYUV		= false;
    }
};
//---------------------------------------------------------------------------
class CSceneDetectorCallback
{
public:
    virtual void AtBegin() = 0;
    virtual void AtEnd() = 0;
    // pImage must be deleted by callback owner
    virtual void AtNewScene(LONGLONG Time, int CutKind, CFrameImageStore &Image, CFrameImageStore &PreviousImage) = 0;
    virtual void Log(LPTSTR pszMessage) = 0;
};
//---------------------------------------------------------------------------
class CFrameImageList : public CCommonList<CFrameImageStore>
{
public:
    int __fastcall IndexOfTime(LONGLONG Time)
    {
        int i;
        for (i = 0; i < Count(); i++)
        {
            if (this->operator[](i)->Time == Time)
            {
                return i;
            }
        }
        return -1;
    }
}; 
//------------------------------------------------------------------------------
struct ScenesDetectorParameters
{
    BOOL		UseYuvInput;
    BOOL		WorkInYuv;
    int			Threshold;
    int			LowLumaThreshold;
    int			HighLumaThreshold;
    int			TargetImageThreshold;
    ColorTriple	ColorThresholds;
    ColorTriple	ColorValues;
    double		SameImageThreshold;	
    __int64		PeriodicalCutInterval;
    BOOL		GiveImages;
    CFrameImageStore TargetImage;
};
//------------------------------------------------------------------------------
class CScenesDetector
{
public:
    CScenesDetector(bool EnableLogging = false);
    ~CScenesDetector();
    HRESULT Begin(int Width, int Height, ScenesDetectorParameters &Params, CSceneDetectorCallback *pCallback);
    HRESULT End();
    HRESULT ProcessFrame(BYTE *pBuffer, int ActualBufferSize, LONGLONG StartTime, LONGLONG StopTime);
    int	ScenesCount();
    LONGLONG SceneTime(int Index);
    int SceneKind(int Index);

protected:
    void __fastcall		Log(const TCHAR* pFormat, ...);
    HRESULT __fastcall	ExtractPixels(BYTE *pSource, int SourceWidth, int SourceHeight, int SourceStride, 
                            BYTE *pTarget, int TargetWidth, int TargetHeight, bool isYUV);
    void __fastcall		TranscodeRGB2YUV(BYTE *pBits, int SW, int SH);
    void __fastcall		TranscodeYUV2RGB(BYTE *pBits, int SW, int SH);
    void __fastcall		TranscodeYUV2RGB(BYTE *pRGBBits, BYTE *pYUVBits, int SW, int SH);
    HRESULT __fastcall	CalculateDiffs(bool DoSubtractPrev, bool DoSubtractPrevPrev);
    HRESULT __fastcall	SubtractFrame(BYTE *pFrame, BYTE *DeductionFrame, CCalculatorInt &Diff);
    HRESULT __fastcall	AnalyseInfo(bool ToEnd = false);
    HRESULT __fastcall	DefineScenes();
    void __fastcall		InformAboutNewScene(LONGLONG Time, int CutKind);
    void __fastcall		DeleteUnnecessaryImages(int LastDefinedSceneIndex);
    void __fastcall		CreateImageForTime(LONGLONG Time, CFrameImageStore &Image);
    bool __fastcall		IsColorDiffLessThenThreshold(int Index);
    bool __fastcall		AreImageStillSame(int Index);

    //	persistent params
    bool	m_bLogEnabled;

    //	Internal vars
    LONGLONG			m_LastTime;
    LONGLONG			m_LastStopTime;
    int					m_CurrentSampleNumber;
    int					m_SampleForAnalyse;
    int					m_SampleIndexForDefine;
    CAnalisysInfoList	m_AnalysisInfo;
    CScenesList			m_ScenesList;
    CFrameImageList		m_Images;
    CFrameImageList		m_SmallImages;
    CSceneDetectorCallback	*m_pCallback;
    bool				m_bUseTargetImageDetector;
    struct	{
        bool	LowLuma;
        bool	HighLuma;
        bool	TargetImage;
        bool	Color;
        bool	SameImage;
        int		SameImageStartedAtIndex;
    }					m_IsInsideOfScene;			//	current states of detectors

    //	Current job specs
    ScenesDetectorParameters m_Params;
    int		m_Width;
    int		m_Height;

    // Bitmaps related variables
    BYTE 		m_BMPbits[STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT * 3];
    BYTE 		m_BMPbits2[STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT * 3];
    BYTE 		m_BMPbits3[STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT * 3];
    BYTE 		*m_PrevBits;
    BYTE 		*m_PrevPrevBits;
    BYTE 		*m_CurBits;
    BYTE		*m_SwapBits;

    BYTE 		m_TargetImageBits[STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT * 3];

};
//------------------------------------------------------------------------------
