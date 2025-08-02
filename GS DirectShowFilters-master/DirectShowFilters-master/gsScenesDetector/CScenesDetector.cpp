//------------------------------------------------------------------------------
// Desc: Scenes Detector class definition
//
// Warning: class is not thread safe	
// Copyright (c) Dmitry Sinitsyn.  All rights reserved.
//------------------------------------------------------------------------------

#include "CScenesDetector.h"
#include <math.h>
#pragma warning(push)
#pragma warning(disable:4996)
#include <strsafe.h>
#pragma warning(pop)
#ifndef CheckPointer
#define CheckPointer(p,ret) {if((p)==NULL) return (ret);}
#endif
#define LOG(x) if(m_bLogEnabled) { this->Log x ; }


#define RADIUS  5

//#define _WRITEBMP_
#ifdef _WRITEBMP_
void SaveBMP(wchar_t* FName, int Width, int Height, void *buffer, int bufsize)
{
    HANDLE handle;
    handle = CreateFileW(FName, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ, 0
            , CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if (handle == INVALID_HANDLE_VALUE)
    {
        return;
    }
    BITMAPFILEHEADER bfh;
    memset(&bfh, 0, sizeof(bfh));
    bfh.bfType = 'MB';
    bfh.bfSize = sizeof(bfh) + bufsize + sizeof(BITMAPINFOHEADER);
    bfh.bfOffBits = sizeof(BITMAPINFOHEADER) + sizeof(BITMAPFILEHEADER);
    DWORD Written;
    WriteFile(handle, &bfh, sizeof(bfh), &Written, 0);

    // and the bitmap format
    //
    BITMAPINFOHEADER bih;
    memset(&bih, 0, sizeof(bih));
    bih.biSize = sizeof(bih);
    bih.biWidth = Width;
    bih.biHeight = Height;
    bih.biPlanes = 1;
    bih.biBitCount = 24;

    WriteFile(handle, &bih, sizeof(bih), &Written, 0);
    WriteFile(handle, buffer, bufsize, &Written, 0);
    CloseHandle(handle);
}
#endif

//------------------------------------------------------------------------------
CScenesDetector::CScenesDetector(bool EnableLogging)
{
    m_bLogEnabled	= EnableLogging;
    m_pCallback		= 0;

}
//------------------------------------------------------------------------------
CScenesDetector::~CScenesDetector()
{
    m_Images.Clear();
    m_SmallImages.Clear();

}
//------------------------------------------------------------------------------
void __fastcall	CScenesDetector::Log(const TCHAR* pFormat, ...)
{
    if (m_bLogEnabled && m_pCallback)
    {
        va_list va;
        va_start(va, pFormat);
        TCHAR  ach[4096];
        int cch = StringCbVPrintf(ach, 4096, pFormat, va);
        va_end(va);
        m_pCallback->Log(ach);
    }
}
//------------------------------------------------------------------------------
//	Called before processing begin
HRESULT CScenesDetector::Begin(int Width, int Height, ScenesDetectorParameters &Params, 
                               CSceneDetectorCallback *pCallback)
{
    m_LastTime				= -1;
    m_LastStopTime			= -1;
    m_CurrentSampleNumber	= 0;
    m_Width					= Width;
    m_Height				= Height;
    m_Params				= Params;
    m_pCallback				= pCallback;
    HRESULT hr;

    m_CurBits		= m_BMPbits;
    m_PrevBits		= m_BMPbits2;
    m_PrevPrevBits	= m_BMPbits3;
    //memset(m_Subbits, 0, sizeof(m_Subbits) );
    memset(m_BMPbits, 0, sizeof(m_BMPbits) );
    memset(m_BMPbits2, 0, sizeof(m_BMPbits2) );
    memset(m_BMPbits3, 0, sizeof(m_BMPbits3) );

    // prepare target image bits
    m_bUseTargetImageDetector = false;
    memset(m_TargetImageBits, 0, sizeof(m_TargetImageBits) );
    if (m_Params.TargetImageThreshold != -1 && m_Params.TargetImage.BufferSize && m_Params.TargetImage.pBuffer)
    {
        hr = ExtractPixels(m_Params.TargetImage.pBuffer, m_Params.TargetImage.Width, 
                            m_Params.TargetImage.Height, m_Params.TargetImage.BufferSize / m_Params.TargetImage.Height, 
                            m_TargetImageBits, STRETCH_FRAME_TO_WIDTH, STRETCH_FRAME_TO_HEIGHT, false);
        if (FAILED(hr))
        {
            LOG((TEXT("Begin.\tExtractPixels failed with hr=%08X, line:%d"), hr, __LINE__))
        }
        else
        {
            if (m_Params.WorkInYuv)
            {
                TranscodeRGB2YUV(m_TargetImageBits, STRETCH_FRAME_TO_WIDTH, STRETCH_FRAME_TO_HEIGHT);
            }
            m_bUseTargetImageDetector = true; 
        }		
    }

    m_AnalysisInfo.Clear();
    m_ScenesList.Clear();
    m_SampleForAnalyse	= 0;//RADIUS;
    m_SampleIndexForDefine	= 0;
    // reset current states
    m_IsInsideOfScene.Color	= false;
    m_IsInsideOfScene.HighLuma	= false;
    m_IsInsideOfScene.LowLuma	= false;
    m_IsInsideOfScene.SameImage	= false;
    m_IsInsideOfScene.TargetImage	= false;

    if (m_pCallback)
    {	//	inform parent
        m_pCallback->AtBegin();
    }
    LOG((TEXT("Begin.\tNew job. W:%d, H:%d, InYUV:%d, WorkYUV:%d, T:%d, WT:%d, BT:%d, ColorT:%d:%d:%d, Color:%d:%d:%d, GiveImages:%d, SIT:%g, ImageT:%d, ImagePtr:0x%p, ImageW:%d, ImageH:%d")
        , m_Width, m_Height, int(m_Params.UseYuvInput)
        , int(m_Params.WorkInYuv), int(m_Params.Threshold), int(m_Params.HighLumaThreshold), int(m_Params.LowLumaThreshold)
        , int(m_Params.ColorThresholds.RY), int(m_Params.ColorThresholds.GU), int(m_Params.ColorThresholds.BV)
        , int(m_Params.ColorValues.RY), int(m_Params.ColorValues.GU), int(m_Params.ColorValues.BV)
        , int(m_Params.GiveImages), double(m_Params.SameImageThreshold)
        , int(m_Params.TargetImageThreshold), (void*)(m_Params.TargetImage.pBuffer), int(m_Params.TargetImage.Width), int(m_Params.TargetImage.Height) 
        ))
    return S_OK;
}
//------------------------------------------------------------------------------
//	Called after processing done
HRESULT CScenesDetector::End()
{
    // finish analyse of last frames
    AnalyseInfo(true);
    // define scenes 
    DefineScenes();

    if (m_LastStopTime != -1)
    {
        //	define last cut is clip duration
        int LastCut = ckEndCut;
        // Check unclosed scenes and define their OUTS
        if (m_IsInsideOfScene.Color) LastCut |= ckColorEndCut;
        if (m_IsInsideOfScene.HighLuma) LastCut |= ckHighLumaEndCut;
        if (m_IsInsideOfScene.LowLuma) LastCut |= ckLowLumaEndCut;
        if (m_IsInsideOfScene.SameImage) LastCut |= ckSameImageEndCut;
        if (m_IsInsideOfScene.TargetImage) LastCut |= ckTargetImageEndCut;
        LOG((TEXT("End.\tDefine last sample stop time %I64d as last cut. Cut kind: 0x%04x"), m_LastStopTime, LastCut));
        InformAboutNewScene(m_LastStopTime, LastCut);
    }
    if (m_pCallback)
    {	//	inform parent
        m_pCallback->AtEnd();
    }
    return S_OK;
}
//---------------------------------------------------------------------------
//	Source format is RGB24 or YUY2
//	Target format is RGB24 or YUV (24 bits planar)
//	Copies grid of pixels to target array
//	Upper half uses even lines, bottom  - odd
HRESULT __fastcall	CScenesDetector::ExtractPixels(BYTE *pSource, int SW, int SH, int SourceStride, BYTE *pTarget, 
                                       int TW, int TH, bool isYUV)
{
    if (!pSource || !pTarget || !SW || !SH || !TW || !TH)
    {
        return E_INVALIDARG;
    }
    
    HRESULT hr = S_OK;
    int tx, ty;
    int sx, sy;
    BYTE *pT, *pS;
    gsBSTR StrY;
    gsBSTR StrX;
    for (ty = 0; ty < TH; ty++)
    {
        sy = (int)(((double)ty * 2 + 1) * SH / (2 * TH) + 0.5);
        if (sy >= SH)
        {
            sy = SH - 1;
        }
        // round to even or odd line depending of first or second half of image
        sy = (sy - (sy % 2)) - (ty < TH / 2 ? 0 : 1);

        for (tx = 0; tx < TW; tx++)
        {
            sx = (int)(((double)tx * 2 + 1) * SW / (2 * TW) + 0.5);
            if (sx >= SW)
            {
                sx = SW - 1;
            }

            pT = pTarget + ty * TW * 3 + tx * 3;
            if (isYUV)
            {
                pS = pSource + sy * SourceStride + sx * 2;
                if (sx % 2)
                {
                    *pT++ = *pS;		// Y
                    *pT++ = *(pS - 1);	// U
                    *pT++ = *(pS + 1);	// V
                }
                else
                {
                    *pT++ = *pS;		// Y
                    *pT++ = *(pS + 1);	// U
                    *pT++ = *(pS + 3);	// V
                }
            }
            else
            {
                pS = pSource + sy * SourceStride + sx * 3;
                *pT++ = *pS++;
                *pT++ = *pS++;
                *pT++ = *pS++;
            }
        }

    }

    return S_OK;
}
//---------------------------------------------------------------------------
typedef struct YUVTRIPLE
{
    BYTE Y;
    BYTE U;
    BYTE V;
} YUVTRIPLE;
//---------------------------------------------------------------------------
//	RGB - RGB24
//	YUV - 24 bits planar
void __fastcall	CScenesDetector::TranscodeRGB2YUV(BYTE *pBits, int SW, int SH)
{
    int x, y;
    YUVTRIPLE *pYuv;
    RGBTRIPLE Rgb, *pRgb;
    for (y = 0; y < SH; y++)
    {
        for (x = 0; x < SW; x++)
        {
            pRgb = (RGBTRIPLE *)(pBits + y * SW * 3 + x * 3);
            pYuv = (YUVTRIPLE *)pRgb;
            Rgb = *pRgb;
            pYuv->Y	= min(abs((int)Rgb.rgbtRed * 2104 + Rgb.rgbtGreen * 4130 + Rgb.rgbtBlue * 802 + 4096 + 131072) >> 13, 235);
            pYuv->U	= min(abs((int)Rgb.rgbtRed * -1214 + Rgb.rgbtGreen * -2384 + Rgb.rgbtBlue * 3598 + 4096 + 1048576) >> 13, 240);
            pYuv->V	= min(abs((int)Rgb.rgbtRed * 3598 + Rgb.rgbtGreen * -3013 + Rgb.rgbtBlue * -585 + 4096 + 1048576) >> 13, 240);
        }
    }
}
//---------------------------------------------------------------------------
//	RGB - RGB24
//	YUV - 24 bits planar
void __fastcall	CScenesDetector::TranscodeYUV2RGB(BYTE *pBits, int SW, int SH)
{
    int x, y, ch;
    YUVTRIPLE *pYuv, Yuv;
    RGBTRIPLE *pRgb;
    for (y = 0; y < SH; y++)
    {
        for (x = 0; x < SW; x++)
        {
            pRgb = (RGBTRIPLE *)(pBits + y * SW * 3 + x * 3);
            pYuv = (YUVTRIPLE *)pRgb;
            Yuv = *pYuv;
            ch = min((9535 * ((int)Yuv.Y - 16) + 13074 * ((int)Yuv.V - 128)) >> 13, 255);
            pRgb->rgbtRed = ch < 0 ? 0 : ch;
            ch = min((9535 * ((int)Yuv.Y - 16) - 6660 * ((int)Yuv.V - 128) - 3203 * ((int)Yuv.U - 128)) >> 13, 255);
            pRgb->rgbtGreen = ch < 0 ? 0 : ch;
            ch = min((9535 * ((int)Yuv.Y - 16) + 16531 * ((int)Yuv.U - 128)) >> 13, 255);
            pRgb->rgbtBlue = ch < 0 ? 0 : ch;
        }
    }
}
//---------------------------------------------------------------------------
typedef struct YUVQUAD
{
    BYTE Y1;
    BYTE U;
    BYTE Y2;
    BYTE V;
} YUVQUAD;
//---------------------------------------------------------------------------
// 	YUV - YUY2
//  RGB - RGB24
void __fastcall CScenesDetector::TranscodeYUV2RGB(BYTE *pRGBBits, BYTE *pYUVBits, int SW, int SH)
{
    int x, y, ch;
    YUVTRIPLE Yuv;
    YUVQUAD *pYuvQ;
    RGBTRIPLE *pRgb;
    void *pTemp = 0;
    for (y = 0; y < SH; y++)
    {
        for (x = 0; x < SW; x++)
        {
            pRgb = (RGBTRIPLE *)(pRGBBits + y * SW * 3 + x * 3);
            pYuvQ = (YUVQUAD *)(pYUVBits + y * SW * 2 + ((x * 2) & ~3));
            if (x == 0 || x % 2 == 0)
            {
                Yuv.U = pYuvQ->U;
                Yuv.V = pYuvQ->V;
                Yuv.Y = pYuvQ->Y1;
            }
            else
            {
                Yuv.Y = pYuvQ->Y2;
            }


            ch = min((9535 * ((int)Yuv.Y - 16) + 13074 * ((int)Yuv.V - 128)) >> 13, 255);
            pRgb->rgbtRed = ch < 0 ? 0 : ch;
            ch = min((9535 * ((int)Yuv.Y - 16) - 6660 * ((int)Yuv.V - 128) - 3203 * ((int)Yuv.U - 128)) >> 13, 255);
            pRgb->rgbtGreen = ch < 0 ? 0 : ch;
            ch = min((9535 * ((int)Yuv.Y - 16) + 16531 * ((int)Yuv.U - 128)) >> 13, 255);
            pRgb->rgbtBlue = ch < 0 ? 0 : ch;
        }
    }
}
//---------------------------------------------------------------------------
//	Subtract one frame from another
HRESULT __fastcall CScenesDetector::SubtractFrame(BYTE *pFrame, BYTE *DeductionFrame, CCalculatorInt &Diff)
{
    if (!pFrame || !DeductionFrame)
    {
        return E_INVALIDARG;
    }
    bool IsYUV = m_Params.WorkInYuv != 0; 
    BYTE *pCur = pFrame;
    BYTE *pPrev = DeductionFrame;
    int i, len;
    len = STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT;

    for (i = 0; i < len; i++)
    {
        // Subtract each color channel
        Diff.AddCase(abs((int) *pCur - (int) *pPrev));
        pCur++;
        pPrev++;

        Diff.AddCase(abs((int) *pCur - (int) *pPrev));
        pCur++;
        pPrev++;

        Diff.AddCase(abs((int) *pCur - (int) *pPrev));
        pCur++;
        pPrev++;

    }
    Diff.Calculate();
    return S_OK;
}
//---------------------------------------------------------------------------
//	Calculate differencies and values for all detectors
//---------------------------------------------------------------------------
HRESULT __fastcall CScenesDetector::CalculateDiffs(bool DoSubtractPrev, bool DoSubtractPrevPrev)
{
    BYTE *pCur, *pPrev, *pPrevPrev;
    int i, len;
    int Lum;
    int MaxDiff = 0;
    bool IsYUV = m_Params.WorkInYuv != 0; 
    HRESULT hr;

    //pRez = m_Subbits;
    pCur = m_CurBits;
    pPrev = DoSubtractPrev ? m_PrevBits : pCur;
    pPrevPrev = DoSubtractPrevPrev ? m_PrevPrevBits : pPrev;
    len = STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT;
    Lum = 0;

    CCalculatorInt Luma, DiffPrev, DiffPrevRev, DiffTargetImage[3], DiffColor[3];


    #ifdef _WRITEBMP_
    if (m_CurrentSampleNumber < 30)
    {
        gsBSTR FileName;
        FileName.Sprintf(L"D:\\Temp\\Detector_%04d.bmp", m_CurrentSampleNumber);
        SaveBMP(FileName, STRETCH_FRAME_TO_WIDTH, STRETCH_FRAME_TO_HEIGHT, pCur, len * 3);  
    }
    #endif

    hr = SubtractFrame(pCur, pPrev, DiffPrev);
    m_AnalysisInfo[m_CurrentSampleNumber - 1]->One = DiffPrev.Average;
    hr = SubtractFrame(pCur, pPrevPrev, DiffPrevRev);
    m_AnalysisInfo[m_CurrentSampleNumber - 1]->Two = DiffPrevRev.Average;
      
    // calculate luma
    for (i = 0; i < len; i++)
    {
        Luma.AddCase((int) *pCur);	//	this is Y for YUV

        if (IsYUV)
        {
            pCur += 3;
        }
        else
        {
            pCur++;
            Luma.AddCase((int) *pCur);
            pCur++;
            Luma.AddCase((int) *pCur);
            pCur++;
        }
    }
    Luma.Calculate();

    //	calculate differences to ColorValues
    if (m_Params.ColorThresholds.RY != -1
        || m_Params.ColorThresholds.GU != -1
        || m_Params.ColorThresholds.BV != -1)
    {

        int Target[3];
        int aStdDevs[3] = {0, 0, 0};
        Target[IsYUV ? 0 : 2]	= m_Params.ColorValues.RY;
        Target[1]				= m_Params.ColorValues.GU;
        Target[IsYUV ? 2 : 0]	= m_Params.ColorValues.BV;
        pCur = m_CurBits;	
        int IndexStart = IsYUV ? 0 : 2; // to place result in correct index
        int IndexStep = IsYUV ? 1 : -1;


        //	for each pixel
        int Diff = 0;
        for (i = 0; i < len; i++)
        {
            for (int j = 0, cj = IndexStart; j < 3; j++, cj += IndexStep)
            {
                DiffColor[cj].AddCase(abs(int(*(pCur + j)) - Target[j]));
            }
            pCur += 3;
        }
        // finish
        for (int j = 0; j < 3; j++)
        {
            DiffColor[j].Calculate();
            m_AnalysisInfo[m_CurrentSampleNumber - 1]->ColorDiffs.AsArray[j] = CCalculatorInt::Round(DiffColor[j].StdDeviation);
        }
    }

    // calculate difference with target image
    double TargetDiff = 0.;
    if (m_bUseTargetImageDetector)
    {
        pCur = m_CurBits;
        BYTE *pTarget = m_TargetImageBits;

        //	for each pixel
        for (i = 0; i < len; i++)
        {
            RGBTRIPLE *rgbCur = (RGBTRIPLE *)pCur;
            RGBTRIPLE *rgbTarget = (RGBTRIPLE *)pTarget;
            for (int j = 0; j < 3; j++)
            {
                DiffTargetImage[j].AddCase(abs((int)*pCur - (int)*pTarget));
                pCur++;
                pTarget++;
            }
        }
        // result
        for (int j = 0; j < 3; j++)
        {
            DiffTargetImage[j].Calculate();
            TargetDiff += DiffTargetImage[j].StdDeviation;
        }
        TargetDiff = TargetDiff / 3.;
    }

    m_AnalysisInfo[m_CurrentSampleNumber - 1]->Lum = CCalculatorInt::Round(Luma.Average);
    m_AnalysisInfo[m_CurrentSampleNumber - 1]->TargetImageDiff = TargetDiff;

    LOG((TEXT("CalculateDiffs.\tSN:%d\tF:%lg\tS:%lg\tL:%d\tC:[%d:%d:%d]\tI:%lg"), m_CurrentSampleNumber, 
        double(m_AnalysisInfo[m_CurrentSampleNumber - 1]->One), 
        double(m_AnalysisInfo[m_CurrentSampleNumber - 1]->Two),
        int(m_AnalysisInfo[m_CurrentSampleNumber - 1]->Lum),
        int(m_AnalysisInfo[m_CurrentSampleNumber - 1]->ColorDiffs.RY),
        int(m_AnalysisInfo[m_CurrentSampleNumber - 1]->ColorDiffs.GU),
        int(m_AnalysisInfo[m_CurrentSampleNumber - 1]->ColorDiffs.BV),
        double(m_AnalysisInfo[m_CurrentSampleNumber - 1]->TargetImageDiff)
        ))
    #ifdef _DEBUG
    LOG((TEXT("CalculateDiDBG.\tSN:%d\tF(%lg/%lg/%d)\tS(%lg/%lg/%d)\tL(%lg/%lg/%d)\tCMax:[%d:%d:%d]"), m_CurrentSampleNumber, 
        double(DiffPrev.Average), double(DiffPrev.StdDeviation), DiffPrev.Max, 
        double(DiffPrevRev.Average), double(DiffPrevRev.StdDeviation), DiffPrevRev.Max,  
        double(Luma.Average), double(Luma.StdDeviation), Luma.Max, 
        DiffColor[0].Max,
        DiffColor[1].Max,
        DiffColor[2].Max
        ))
    #endif

    return S_OK;
}
//---------------------------------------------------------------------------
// AnalyseInfo
// Analyse gathered frames info and sets markers
//---------------------------------------------------------------------------
HRESULT __fastcall CScenesDetector::AnalyseInfo(bool ToEnd)
{
    long i, j;
    double CurVal, Mid, Diff, Tmp;
    bool Greater;
    int	LastFrameIndex = m_AnalysisInfo.Count() - 1;
    int AnalyseUpToSampleNumber = ToEnd ? LastFrameIndex + 1 : (m_CurrentSampleNumber - RADIUS);
    if (m_CurrentSampleNumber < 2 * RADIUS)
    {
        return S_OK;
    }
    for (i = m_SampleForAnalyse; i < AnalyseUpToSampleNumber; i++ )
    {
        m_SampleForAnalyse = i + 1;
        
        //Black fades detection
        if (m_Params.LowLumaThreshold != -1)
        {
            if (m_AnalysisInfo[i]->Lum <= m_Params.LowLumaThreshold)
            {
                if (!m_IsInsideOfScene.LowLuma || i == 0) // start point == in
                { 
                    //if previous was above black threshold and current - below
                    m_AnalysisInfo[i]->CutKind |= ckLowLumaBeginCut;
                    m_IsInsideOfScene.LowLuma = true;
                    LOG((TEXT("AnalyseInfo.\tckLowLumaBeginCut at %I64d"), m_AnalysisInfo[i]->StartTime))
                }
            }
            else if (m_IsInsideOfScene.LowLuma)
            { 
                    //if previous was below black threshold and current - above
                    m_AnalysisInfo[i]->CutKind |= ckLowLumaEndCut;
                    m_IsInsideOfScene.LowLuma = false;
                    LOG((TEXT("AnalyseInfo.\tckLowLumaEndCut at %I64d"), m_AnalysisInfo[i]->StartTime))
            }
        }

        //White fades detection
        if (m_Params.HighLumaThreshold != -1)
        {
            if (m_AnalysisInfo[i]->Lum >= m_Params.HighLumaThreshold)
            {
                if (!m_IsInsideOfScene.HighLuma || i == 0) // start point == in
                { 
                    //if previous was below white threshold and current - above
                    m_AnalysisInfo[i]->CutKind |= ckHighLumaBeginCut;
                    m_IsInsideOfScene.HighLuma = true;
                    LOG((TEXT("AnalyseInfo.\tckHighLumaBeginCut at %I64d"), m_AnalysisInfo[i]->StartTime))
                }
            }
            else if (m_IsInsideOfScene.HighLuma)
            { 
                    //if previous was above white threshold and current - below
                    m_AnalysisInfo[i]->CutKind |= ckHighLumaEndCut;
                    m_IsInsideOfScene.HighLuma = false;
                    LOG((TEXT("AnalyseInfo.\tckHighLumaEndCut at %I64d"), m_AnalysisInfo[i]->StartTime))
            }
        }

        // New solid color detection
        if (m_Params.ColorThresholds.RY != -1
            || m_Params.ColorThresholds.GU != -1
            || m_Params.ColorThresholds.BV != -1)
        {
            if (IsColorDiffLessThenThreshold(i))
            {
                if (!m_IsInsideOfScene.Color || i == 0) // start point == in
                { 
                    //if previous was above threshold and current - below
                    m_AnalysisInfo[i]->CutKind |= ckColorBeginCut;
                    m_IsInsideOfScene.Color = true;
                    LOG((TEXT("AnalyseInfo.\tckColorBeginCut at %I64d"), m_AnalysisInfo[i]->StartTime))
                }
            }
            else if (m_IsInsideOfScene.Color)
            { 
                    //if previous was below threshold and current - above
                    m_AnalysisInfo[i]->CutKind |= ckColorEndCut;
                    m_IsInsideOfScene.Color = false;
                    LOG((TEXT("AnalyseInfo.\tckColorEndCut at %I64d"), m_AnalysisInfo[i]->StartTime))
            }
        }

        // Same Image detection

        if (m_Params.SameImageThreshold >= 0.)
        {
            // first check OUT case
            if (m_IsInsideOfScene.SameImage && !AreImageStillSame(i))
            { 
                    m_AnalysisInfo[i]->CutKind |= ckSameImageEndCut;
                    m_IsInsideOfScene.SameImage = false;
                    LOG((TEXT("AnalyseInfo.\tckSameImageEndCut at %I64d"), m_AnalysisInfo[i]->StartTime))
            }

            if (AreImageStillSame(i + 2))
            {
                if (!m_IsInsideOfScene.SameImage || i == 0) // start point == in
                { 
                    //if previous was above black threshold and current - below
                    m_AnalysisInfo[i]->CutKind |= ckSameImageBeginCut;
                    m_IsInsideOfScene.SameImage = true;
                    m_IsInsideOfScene.SameImageStartedAtIndex = i;
                    LOG((TEXT("AnalyseInfo.\tckSameImageBeginCut at %I64d"), m_AnalysisInfo[i]->StartTime))
                }
            }
        }

        // Target Image detection
        if (m_bUseTargetImageDetector && m_Params.TargetImageThreshold >= 0.)
        {
            if (m_AnalysisInfo[i]->TargetImageDiff <= m_Params.TargetImageThreshold)
            {
                if (!m_IsInsideOfScene.TargetImage || i == 0) // start point == in
                { 
                    //if previous was above threshold and current - below
                    m_AnalysisInfo[i]->CutKind |= ckTargetImageBeginCut;
                    m_IsInsideOfScene.TargetImage = true;
                    LOG((TEXT("AnalyseInfo.\tckTargetImageBeginCut at %I64d"), m_AnalysisInfo[i]->StartTime))
                }
            }
            else if (m_IsInsideOfScene.TargetImage)
            {	
                    //if previous was below threshold and current - above
                    m_AnalysisInfo[i]->CutKind |= ckTargetImageEndCut;
                    m_IsInsideOfScene.TargetImage = false;
                    LOG((TEXT("AnalyseInfo.\tckTargetImageEndCut at %I64d"), m_AnalysisInfo[i]->StartTime))
            }
        }

        // Periodical cut detector
        if (m_Params.PeriodicalCutInterval != 0)
        {
                __int64 Remain = m_AnalysisInfo[i]->StartTime % m_Params.PeriodicalCutInterval;
                if (Remain < (m_AnalysisInfo[i]->EndTime - m_AnalysisInfo[i]->StartTime))
                {
                    m_AnalysisInfo[i]->CutKind |= ckPeriodicalCut;
                    LOG((TEXT("AnalyseInfo.\tckPeriodicalCut at %I64d"), m_AnalysisInfo[i]->StartTime))
                }
        }


        //	Scenes change detection
        // Each frame compared with n=RADIUS frames before
        // and n=RADIUS frames after it
        if (m_Params.Threshold != -1 && i >= RADIUS && i <= (LastFrameIndex - RADIUS))
        {
            CurVal = m_AnalysisInfo[i]->One;
            Greater = true;

            // Current "One" value must be greater the other frames has
            // for cut
            for (j = i - RADIUS; j <= i + RADIUS; j++)
            { 
                if (j >= i - 1 && j <= i)
                {
                    continue; // excluded
                }
                if (CurVal <= m_AnalysisInfo[j]->One)
                {
                    Greater = false;
                    break;
                }
            }

            if (!Greater)
            {
                // There is no cut in this frame, continue
                continue;
            }

            // Second row analise. "Two" value
            CurVal = m_AnalysisInfo[i]->Two;

            for (j = i - RADIUS; j <= i + RADIUS; j++ )
            {
                if (j >= i && j <= i + 2)
                {
                    continue; // excluded
                }
                if (CurVal <= m_AnalysisInfo[j]->Two)
                {
                    Greater = false;
                    break;
                }
            }

            if (!Greater)
            {
                continue;
            }

            // Ok. this frame MAY be a cut. Let's go on
            
            // May be one frame Flash?
            // For cut next ONE must be less then current TWO and next TWO
            if (!((m_AnalysisInfo[i + 1]->One < m_AnalysisInfo[i]->Two)
                      && (m_AnalysisInfo[i + 1]->One < m_AnalysisInfo[i + 1]->Two)))
            {
                // This is one-frame "photoflash", ignore it
                continue;
            }
            CCalculator<double> TestDiff;//for test
            // Caltulate "standard deviation" of ONE value
            Mid = 0.;
            Diff = 0.;
            CurVal = m_AnalysisInfo[i]->One;

            for (j = i - RADIUS; j < i - 1; j++) 
            {
                Mid += m_AnalysisInfo[j]->One;
                TestDiff.AddCase(m_AnalysisInfo[j]->One); //for test
            }

            //for test
            TestDiff.Calculate();
            double DevWithoutMe = TestDiff.StdDeviation;
            TestDiff.AddCase(CurVal); 
            TestDiff.Calculate();
            double DevWithMe = TestDiff.StdDeviation;
            double MyAmountOfDev = DevWithMe - DevWithoutMe;

            Mid = Mid / (RADIUS - 1);

            for (j = i - RADIUS; j < i - 1; j++)
            {
                Diff += fabs(m_AnalysisInfo[j]->One - Mid);
            }

            Diff = Diff / (RADIUS - 1); 


            Tmp = m_AnalysisInfo[i]->One - Mid;
            double ttt;
            m_AnalysisInfo[i]->Threshold = (Tmp - Diff);
            LOG((TEXT("AnalyseInfo.\tSN: %d\tT:%lg\tM:%lg\tD:%lg\tTEST:%lg"), int(i + 1), double(m_AnalysisInfo[i]->Threshold)
                , double(Mid), double(Diff)
                , MyAmountOfDev
                ));

            // If difference is big enough
            if ((m_AnalysisInfo[i]->Threshold > m_Params.Threshold))
            {
                // Define cut in this frame !
                m_AnalysisInfo[i]->CutKind |= ckNormalCut;
                LOG((TEXT("AnalyseInfo.\tckNormalCut at %I64d"), m_AnalysisInfo[i]->StartTime));

                //May be 1-frame cross dissolve?
                if ((min(m_AnalysisInfo[i]->One, m_AnalysisInfo[i - 1]->One) != 0)
                        && (min(m_AnalysisInfo[i + 1]->Two, m_AnalysisInfo[i - 1]->Two) != 0))
                {
                    if ((ttt = max(m_AnalysisInfo[i]->One, m_AnalysisInfo[i - 1]->One)
                                   / min(m_AnalysisInfo[i]->One, m_AnalysisInfo[i - 1]->One)) < 1.5)
                    {
                        if ((ttt = max(m_AnalysisInfo[i + 1]->Two, m_AnalysisInfo[i - 1]->Two)
                             / min(m_AnalysisInfo[i + 1]->Two, m_AnalysisInfo[i - 1]->Two))
                             < 1.5)
                        {
                            // Yes. This is 1-frame cross dissolve
                            m_AnalysisInfo[i]->CutKind |= ckMixCut;
                            LOG((TEXT("AnalyseInfo.\tckMixCut at %I64d"), m_AnalysisInfo[i]->StartTime));
                        }
                    }
                }
            }
        }
    }

    return S_OK;
}
//---------------------------------------------------------------------------
bool __fastcall CScenesDetector::IsColorDiffLessThenThreshold(int Index)
{
    return (m_Params.ColorThresholds.RY == -1 || m_AnalysisInfo[Index]->ColorDiffs.RY <= m_Params.ColorThresholds.RY)
        && (m_Params.ColorThresholds.GU == -1 || m_AnalysisInfo[Index]->ColorDiffs.GU <= m_Params.ColorThresholds.GU)
        && (m_Params.ColorThresholds.BV == -1 || m_AnalysisInfo[Index]->ColorDiffs.BV <= m_Params.ColorThresholds.BV)
        ;
}
//---------------------------------------------------------------------------
bool __fastcall CScenesDetector::AreImageStillSame(int Index)
{
    // check border cases
    if (Index >= m_AnalysisInfo.Count())
    {
        return m_IsInsideOfScene.SameImage;
    }
    // true if three frames starting at Index are "same" - under sameimage threshold
    bool bArePrevTwoFramesSame = ((Index - 1 < 0) || m_AnalysisInfo[Index - 1]->One <= m_Params.SameImageThreshold)
                            &&	((Index < 0) || m_AnalysisInfo[Index]->One <= m_Params.SameImageThreshold)
                                &&	m_AnalysisInfo[Index]->Two <= m_Params.SameImageThreshold;

    if (Index > 0 && bArePrevTwoFramesSame
        && m_IsInsideOfScene.SameImage // just to be sure that we are inside scene
        && m_IsInsideOfScene.SameImageStartedAtIndex >= 0 && m_IsInsideOfScene.SameImageStartedAtIndex < m_AnalysisInfo.Count()
        && (Index - m_IsInsideOfScene.SameImageStartedAtIndex) > 2 // otherwise we already have this difference
        )
    {
        // check difference with this frame and that at wich SameImageScene started
        int CurIndex = m_SmallImages.IndexOfTime(m_AnalysisInfo[Index]->StartTime);
        int PrevIndex = m_SmallImages.IndexOfTime(m_AnalysisInfo[m_IsInsideOfScene.SameImageStartedAtIndex]->StartTime);
        if (CurIndex != -1 && PrevIndex != -1)
        {
            BYTE *pCur = m_SmallImages[CurIndex]->pBuffer;
            BYTE *pPrev = m_SmallImages[PrevIndex]->pBuffer;
            if (pCur && pPrev)
            {
                CCalculatorInt DiffCalc;
                SubtractFrame(pCur, pPrev, DiffCalc);
                double Diff = DiffCalc.Average;
                bool bAreSameAsFirst = Diff <= m_Params.SameImageThreshold;
                //if (!bAreSameAsFirst)
                { 
                    LOG((TEXT("AreImageStillSame.\tSubtractFrame(%d, %d) return %lg/%lg, Same:%d"), Index + 1, m_IsInsideOfScene.SameImageStartedAtIndex + 1, Diff, (double)DiffCalc.StdDeviation, (int)bAreSameAsFirst));
                }
                return bAreSameAsFirst;
            }
            else
            {
                LOG((TEXT("AreImageStillSame.\tNULL pointers detected pCur:%p, pPrev:%p"), pCur, pPrev));
            }
        }

    }
    return bArePrevTwoFramesSame;
}
//---------------------------------------------------------------------------
// DefineScenes
// Defines Scenes
//---------------------------------------------------------------------------
HRESULT __fastcall CScenesDetector::DefineScenes()
{
    long i;

    if (m_CurrentSampleNumber < 1)
    {
        return S_OK;
    }

    if (m_CurrentSampleNumber < m_SampleForAnalyse)
    {
        return S_OK;
    }

    for ( i = m_SampleIndexForDefine; i < m_SampleForAnalyse; i++ ) 
    {
        m_SampleIndexForDefine = i + 1;
                
        if (m_AnalysisInfo[i]->CutKind == ckNoCut)
        {
            continue;
        }

        LOG((TEXT("DefineScenes.\tNew scene defined at %I64d, SN: %d, cut kind: 0x%04x"), m_AnalysisInfo[i]->StartTime, int(i + 1), int(m_AnalysisInfo[i]->CutKind)));
        InformAboutNewScene(m_AnalysisInfo[i]->StartTime, m_AnalysisInfo[i]->CutKind);
    }
    //	delete unnecessary images from list
    DeleteUnnecessaryImages(m_ScenesList.Count() - 1);
    return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CScenesDetector::ProcessFrame(BYTE *pBuffer, int ActualBufferSize, LONGLONG StartTime, LONGLONG StopTime)
{
    //return S_OK; //debug
    CheckPointer(pBuffer, E_POINTER);
    CheckPointer(ActualBufferSize, E_INVALIDARG);
    if (m_LastTime != -1 && StartTime <= m_LastTime)
    {
        //	non monotonic times, skip
        LOG((TEXT("ProcessFrame.\tSample skipped because current sample time %I64d less or equal to previous time %I64d"), 
                __int64(StartTime), __int64(m_LastTime)))
        return S_FALSE;
    }
    //	check buffer size
    int BytesperPixel = m_Params.UseYuvInput ? 2 : 3;
    if (ActualBufferSize < m_Width * m_Height * BytesperPixel)
    {
        LOG((TEXT("ProcessFrame.\tSample skipped because small input buffer size: %d"), ActualBufferSize))
        return E_INVALIDARG;
    }
    int SourceStride = ActualBufferSize / m_Height;

    HRESULT hr;
    m_CurrentSampleNumber++;
    m_LastTime = StartTime;
    m_LastStopTime = StopTime;

    LOG((TEXT("ProcessFrame.\tSN: %d, Time: %I64d"), int(m_CurrentSampleNumber), __int64(m_LastTime)))

    #ifdef _WRITEBMP_
    if (m_CurrentSampleNumber < 30)
    {
        gsBSTR FileName;
        FileName.Sprintf(L"D:\\Temp\\Detector_Src_%04d.bmp", m_CurrentSampleNumber);
        SaveBMP(FileName, m_Width, m_Height, pBuffer, ActualBufferSize);  
    }
    #endif


    //	extract pixels for analyze
    hr = ExtractPixels(pBuffer, m_Width, m_Height, SourceStride, m_CurBits, STRETCH_FRAME_TO_WIDTH, STRETCH_FRAME_TO_HEIGHT, m_Params.UseYuvInput != 0);
    if (FAILED(hr))
    {
        LOG((TEXT("ProcessFrame.\tExtractPixels failed with hr=%08X"), hr))
    }
    if (!m_Params.UseYuvInput && m_Params.WorkInYuv)
    {
        TranscodeRGB2YUV(m_CurBits, STRETCH_FRAME_TO_WIDTH, STRETCH_FRAME_TO_HEIGHT);
    }
    else if (m_Params.UseYuvInput && !m_Params.WorkInYuv)
    {
        TranscodeYUV2RGB(m_CurBits, STRETCH_FRAME_TO_WIDTH, STRETCH_FRAME_TO_HEIGHT);
    }

    //prepare m_pAnalysisInfo list - add zero elements
    for (int i = m_AnalysisInfo.Count(); i < m_CurrentSampleNumber; i++)
    {
        CAnalysisInfo *NewElement = NULL;
        NewElement = new CAnalysisInfo;
        memset(NewElement, 0, sizeof(CAnalysisInfo));
        NewElement->CutKind = ckNoCut;
        if (i == 0)
        {
            //	first element - always cut
            NewElement->CutKind |= ckBeginCut;
        }
        m_AnalysisInfo.Add(NewElement);
    }

    //	Store current sample time
    m_AnalysisInfo[m_CurrentSampleNumber - 1]->StartTime = StartTime;
    m_AnalysisInfo[m_CurrentSampleNumber - 1]->EndTime = StopTime;

    //	Add image to list
    if (m_Params.GiveImages)
    {
        m_Images.Add(new CFrameImageStore(m_CurrentSampleNumber - 1, StartTime, pBuffer, ActualBufferSize, m_Params.UseYuvInput != 0));
    }

    // copy current frame to storage
    if (m_Params.SameImageThreshold >= 0.)
    {
        m_SmallImages.Add(new CFrameImageStore(m_CurrentSampleNumber - 1, StartTime, m_CurBits, STRETCH_FRAME_TO_WIDTH * STRETCH_FRAME_TO_HEIGHT * 3, m_Params.WorkInYuv != 0));
    }

    // Subtract previous and pre-previous frame from current
    // to find difference etc.
    CalculateDiffs(m_CurrentSampleNumber > 1, m_CurrentSampleNumber > 2);

    // Roll bits arrays
    m_SwapBits 		= m_PrevPrevBits;
    m_PrevPrevBits 	= m_PrevBits;
    m_PrevBits 		= m_CurBits;
    m_CurBits 		= m_SwapBits;

    // Analyse subtracted frames
    AnalyseInfo();
    //LOG((TEXT("AnalyseInfo done")))
    // Look analysed info and try to find scene
    DefineScenes();
    //LOG((TEXT("DefineScenes done")))

    return S_OK;
}
//------------------------------------------------------------------------------
void __fastcall CScenesDetector::InformAboutNewScene(LONGLONG Time, int CutKind)
{
    SCENE_INFO *pNewScene = new SCENE_INFO;
    pNewScene->Time = Time;
    pNewScene->CutKind = CutKind;
    m_ScenesList.Add(pNewScene);
    if (m_pCallback)
    {	//	inform parent
        LOG((TEXT("InformAboutNewScene.\tNew cut at %I64d"), Time));

        //	create frame image
        CFrameImageStore Image;
        CreateImageForTime(Time, Image);

        //	create previous frame image
        CFrameImageStore PrevImage;
        {
            int ind = m_Images.IndexOfTime(Time);
            if (ind == -1)
            {
                //	Happens at the end cut, so set to "after last", will be decremented in next lines
                ind = m_Images.Count();// - 1;
            }
            if (ind != -1 && ind > 0)
            {
                CreateImageForTime(m_Images[ind - 1]->Time, PrevImage);
            }
        }

        // we own images and they will be freed at this method return
        m_pCallback->AtNewScene(Time, CutKind, Image, PrevImage);
    }
}
//------------------------------------------------------------------------------
int	CScenesDetector::ScenesCount()
{
    return m_ScenesList.Count();
}
//------------------------------------------------------------------------------
LONGLONG CScenesDetector::SceneTime(int Index)
{
    if (Index >= 0 && Index < m_ScenesList.Count())
    {
        if (m_ScenesList[Index])
        {
            return m_ScenesList[Index]->Time;
        }
    }
    return -1;
}
//------------------------------------------------------------------------------
int CScenesDetector::SceneKind(int Index)
{
    if (Index >= 0 && Index < m_ScenesList.Count())
    {
        if (m_ScenesList[Index])
        {
            return m_ScenesList[Index]->CutKind;
        }
    }
    return -1;
}
//------------------------------------------------------------------------------
void __fastcall CScenesDetector::DeleteUnnecessaryImages(int LastDefinedSceneIndex)
{
    int i;
    LONGLONG CurTime;
    int	CurFrame;

    if (!(LastDefinedSceneIndex >= 0 && LastDefinedSceneIndex < m_ScenesList.Count()))
    {
        //	wrong argument
        return;
    }
    if (m_Params.GiveImages)
    {
        //	go through images list
        for (i = 0; i < m_Images.Count(); i++)
        {
            CurTime		= m_Images[i]->Time;
            CurFrame	= m_Images[i]->FrameNumber;

            //	first delete definitely unnecessary frames  - up to last scene
            if (CurTime < m_ScenesList[LastDefinedSceneIndex]->Time)
            {
                m_Images.Delete(i);
                i--;
                continue;
            }

            //	now delete other frames ...
            //	except last RADIUS number of frames

            // 	skip if this is last RADIUS number of frames
            if (CurFrame >= (m_AnalysisInfo.Count() - 1 - RADIUS - 1))
            {
                //	"break" instead of "continue" because frames are sorted by frame number
                break;
            }

            //	Delete this frame
            m_Images.Delete(i);
            i--;
            continue;
        }
    }

    //  delete images from small images list
    if (m_SmallImages.Count())
    {
        LOG((_T("DeleteUnnecessaryImages. Small before: %d"), m_SmallImages.Count()));
        for (i = 0; i < m_SmallImages.Count(); i++)
        {
            CurTime		= m_SmallImages[i]->Time;
            CurFrame	= m_SmallImages[i]->FrameNumber;
            //	delete definitely unnecessary frames  - up to last scene
            if (CurTime < m_ScenesList[LastDefinedSceneIndex]->Time)
            {
                m_SmallImages.Delete(i);
                i--;
                continue;
            }
            // if we are in SameImages scene then leave its start frame in list
            if (m_IsInsideOfScene.SameImage && m_IsInsideOfScene.SameImageStartedAtIndex > 0)
            {
                if (CurFrame == m_IsInsideOfScene.SameImageStartedAtIndex)
                {
                    continue;
                }
            }
            // otherwise delete up to current frame
            if (CurFrame >= m_SampleForAnalyse)
            {
                break;
            }
            m_SmallImages.Delete(i);
            i--;
        }
        LOG((_T("DeleteUnnecessaryImages. Small after: %d"), m_SmallImages.Count()));
    }

}
//------------------------------------------------------------------------------
void __fastcall CScenesDetector::CreateImageForTime(LONGLONG Time, CFrameImageStore &Image)
{
    if (m_Params.GiveImages == 0)
    {
        return;
    }
    int Index = m_Images.IndexOfTime(Time);
    if (Index == -1)
    {
        return;
    }
    Image.Free();

    Image.BufferSize = m_Width * 3 * m_Height;
    Image.pBuffer = (BYTE *)CoTaskMemAlloc(Image.BufferSize);
    if (Image.pBuffer)
    {
        if (m_Images[Index]->IsYUV)
        {
            //	convert to RGB
            TranscodeYUV2RGB(Image.pBuffer, m_Images[Index]->pBuffer, m_Width, m_Height);
        }
        else
        {
            //	Image is RGB
            memcpy(Image.pBuffer, m_Images[Index]->pBuffer, Image.BufferSize);
        }
    }
    Image.Width	= m_Width;
    Image.Height	= m_Height;
    Image.Time	= Time;
}
//------------------------------------------------------------------------------
// CCalculator class
//------------------------------------------------------------------------------
template <class _Type>
void __fastcall	CCalculator<_Type>::Clear()
{
    Average = 0.;
    StdDeviation = 0.;
    m_AverageSummator = 0;
    m_StdDeviationSummator = 0;
    Count = 0;
    Min = INT_MAX;
    Max = 0;
}
//------------------------------------------------------------------------------
template <class _Type>
void __fastcall	CCalculator<_Type>::AddCase(_Type Value)
{
    _Type AbsValue = abs(Value);
    m_AverageSummator += AbsValue;
    m_StdDeviationSummator += AbsValue * AbsValue;
    Count++;
    Min = min(Min, AbsValue);
    Max = max(Max, AbsValue);

}
//------------------------------------------------------------------------------
template <class _Type>
void __fastcall	CCalculator<_Type>::Calculate()
{
    if (Count)
    {
        Average = ((long double)m_AverageSummator / (long double)Count);
        StdDeviation = sqrt(((long double)m_StdDeviationSummator / (long double)Count));
    }
}
//------------------------------------------------------------------------------
