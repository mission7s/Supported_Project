// stdafx.cpp : source file that includes just the standard includes
// GMFBridge.pch will be the pre-compiled header
// stdafx.obj will contain the pre-compiled type information

#include "stdafx.h"

// TODO: reference any additional headers you need in STDAFX.H
// and not in this file
// for VIDEOINFO2
#include <dvdmedia.h>


/*std::wstring PrintMediaType(const AM_MEDIA_TYPE *pmtIn)
{
	if (!pmtIn)
	{
		return std::wstring(L"pmtIn is NULL");
	}
	std::wstring RetString;
	#define ADD_STRING(val) RetString = RetString + std::wstring(val) + std::wstring(L"\r\n");
	try
	{
		// Dump the GUID types and a short description

		try
		{
			ADD_STRING(WideSprintf(L"Major type: %hs",
								   GuidNames[pmtIn->majortype]));
			ADD_STRING(WideSprintf(L"Subtype: %hs",
								   GuidNames[pmtIn->subtype]));
			ADD_STRING(WideSprintf(L"Subtype description: %ls", GetSubtypeName(&pmtIn->subtype)));
			ADD_STRING(WideSprintf(L"Format type: %hs",
								   GuidNames[pmtIn->formattype]));
		}
		catch (...) {}


		// Dump the generic media types

		if (pmtIn->bTemporalCompression)
		{
			ADD_STRING(L"Temporally compressed");
		}
		else
		{
			ADD_STRING(L"Not temporally compressed");
		}

		if (pmtIn->bFixedSizeSamples)
		{
			ADD_STRING(WideSprintf(L"Sample size: %d", (int)pmtIn->lSampleSize));
		}
		else
		{
			ADD_STRING(L"Variable size samples");
		}
		ADD_STRING(WideSprintf(L"Format block size: %d", (int)pmtIn->cbFormat));

		if (pmtIn->formattype == FORMAT_VideoInfo && pmtIn->pbFormat != NULL)
		{
			// Dump the contents of the BITMAPINFOHEADER structure
			BITMAPINFOHEADER *pbmi = HEADER(pmtIn->pbFormat);
			VIDEOINFOHEADER *pVideoInfo = (VIDEOINFOHEADER *)pmtIn->pbFormat;

			ADD_STRING(WideSprintf(TEXT("Source rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcSource.left,
								   (int)pVideoInfo->rcSource.top,
								   (int)pVideoInfo->rcSource.right,
								   (int)pVideoInfo->rcSource.bottom));

			ADD_STRING(WideSprintf(TEXT("Target rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcTarget.left,
								   (int)pVideoInfo->rcTarget.top,
								   (int)pVideoInfo->rcTarget.right,
								   (int)pVideoInfo->rcTarget.bottom));

			ADD_STRING(WideSprintf(TEXT("Size of BITMAPINFO structure: %d"), (int)pbmi->biSize));
			if (pbmi->biCompression < 256)
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit  (%d)"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (int)pbmi->biCompression));
			}
			else
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit '%4.4hs'"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (char *)&pbmi->biCompression));
			}
			ADD_STRING(WideSprintf(TEXT("AvgTimePerFrame: %g msec"), (double)pVideoInfo->AvgTimePerFrame / 10000));
			ADD_STRING(WideSprintf(TEXT("Image size: %d"), (int)pbmi->biSizeImage));
			ADD_STRING(WideSprintf(TEXT("Planes: %d"), (int)pbmi->biPlanes));
			ADD_STRING(WideSprintf(TEXT("X Pels per metre: %d"), (int)pbmi->biXPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Y Pels per metre: %d"), (int)pbmi->biYPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Colours used: %d"), (int)pbmi->biClrUsed));

		}
		else if (pmtIn->pbFormat != NULL && (pmtIn->formattype == FORMAT_VideoInfo2
											 || pmtIn->formattype == FORMAT_MPEGVideo
											 || pmtIn->formattype == FORMAT_MPEG2Video))
		{
			// Dump the contents of the BITMAPINFOHEADER structure
			VIDEOINFOHEADER2 *pVideoInfo = (VIDEOINFOHEADER2 *)pmtIn->pbFormat;
			BITMAPINFOHEADER *pbmi = &pVideoInfo->bmiHeader;

			ADD_STRING(WideSprintf(TEXT("Source rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcSource.left,
								   (int)pVideoInfo->rcSource.top,
								   (int)pVideoInfo->rcSource.right,
								   (int)pVideoInfo->rcSource.bottom));

			ADD_STRING(WideSprintf(TEXT("Target rectangle: (Left %d Top %d Right %d Bottom %d)"),
								   (int)pVideoInfo->rcTarget.left,
								   (int)pVideoInfo->rcTarget.top,
								   (int)pVideoInfo->rcTarget.right,
								   (int)pVideoInfo->rcTarget.bottom));

			ADD_STRING(WideSprintf(TEXT("Size of BITMAPINFO structure: %d"), (int)pbmi->biSize));
			if (pbmi->biCompression < 256)
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit  (%d)"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (int)pbmi->biCompression));
			}
			else
			{
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit '%4.4hs'"),
									   (int)pbmi->biWidth, (int)pbmi->biHeight,
									   (int)pbmi->biBitCount, (char *)&pbmi->biCompression));
			}
			ADD_STRING(WideSprintf(TEXT("AvgTimePerFrame: %g msec"), (double)pVideoInfo->AvgTimePerFrame / 10000));
			ADD_STRING(WideSprintf(TEXT("InterlaceFlags: %x"), (int)pVideoInfo->dwInterlaceFlags));
			ADD_STRING(WideSprintf(TEXT("Picture aspect ratio: %dx%d"), (int)pVideoInfo->dwPictAspectRatioX, (int)pVideoInfo->dwPictAspectRatioY));
			ADD_STRING(WideSprintf(TEXT("Image size: %d"), (int)pbmi->biSizeImage));
			ADD_STRING(WideSprintf(TEXT("Planes: %d"), (int)pbmi->biPlanes));
			ADD_STRING(WideSprintf(TEXT("X Pels per metre: %d"), (int)pbmi->biXPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Y Pels per metre: %d"), (int)pbmi->biYPelsPerMeter));
			ADD_STRING(WideSprintf(TEXT("Colours used: %d"), (int)pbmi->biClrUsed));

		}
		else if (pmtIn->majortype == MEDIATYPE_Audio && pmtIn->pbFormat != NULL)
		{
			if ((pmtIn->subtype != MEDIASUBTYPE_MPEG1Packet)
				&& (pmtIn->cbFormat >= sizeof(PCMWAVEFORMAT)))
			{
				// Dump the contents of the WAVEFORMATEX type-specific format structure

				WAVEFORMATEX *pwfx = (WAVEFORMATEX *) pmtIn->pbFormat;
				ADD_STRING(WideSprintf(TEXT("wFormatTag: %d"), pwfx->wFormatTag));
				ADD_STRING(WideSprintf(TEXT("nChannels: %d"), pwfx->nChannels));
				ADD_STRING(WideSprintf(TEXT("nSamplesPerSec: %d"), (int)pwfx->nSamplesPerSec));
				ADD_STRING(WideSprintf(TEXT("nAvgBytesPerSec: %d"), (int)pwfx->nAvgBytesPerSec));
				ADD_STRING(WideSprintf(TEXT("nBlockAlign: %d"), pwfx->nBlockAlign));
				ADD_STRING(WideSprintf(TEXT("wBitsPerSample: %d"), pwfx->wBitsPerSample));

				// PCM uses a WAVEFORMAT and does not have the extra size field

				if (pmtIn->cbFormat >= sizeof(WAVEFORMATEX))
				{
					ADD_STRING(WideSprintf(TEXT("cbSize: %d"), pwfx->cbSize));
				}
			}
			else
			{
			}

		}
		else
		{
			ADD_STRING(WideSprintf(TEXT("Format type %hs"),
								   GuidNames[pmtIn->formattype]));
			// !!!! should add code to dump wave format, others
		}
	}
	catch (...)
	{
		ADD_STRING(TEXT("Exception..."));
	}
	#undef ADD_STRING
	return RetString;
}
//---------------------------------------------------------------------------
std::wstring WideSprintfArgs(wchar_t *pFormat, va_list arglist)
{
    int IncSize = 0x8000;
    int BufSize = 0;
    std::wstring WideReturn;
    
    BufSize = _vsnwprintf(NULL, 0, pFormat, arglist);
	wchar_t *pBuf = new wchar_t[BufSize + 1]; 
    _vsnwprintf(pBuf, BufSize, pFormat, arglist);
	pBuf[BufSize] = 0;
	WideReturn = pBuf;
	delete[] pBuf;
    return  WideReturn;
}
//---------------------------------------------------------------------------
std::wstring WideSprintf(wchar_t *pFormat, ...)
{
    va_list va;
    va_start(va, pFormat);
    std::wstring WideReturn = WideSprintfArgs(pFormat, va);
    va_end(va);
    return  WideReturn;
}
//---------------------------------------------------------------------------
*/