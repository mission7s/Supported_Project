//------------------------------------------------------------------------------
// Desc: DirectShow utilities
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#include <streams.h>
#include <tchar.h>
#pragma warning(push)
#pragma warning(disable:4996)
#define STRSAFE_NO_DEPRECATE
#include <strsafe.h>
#pragma warning(pop)
#include <Dvdmedia.h>
#include "DXUtils.h"


//---------------------------------------------------------------------------
//	use %S type for char* and %s for wchar_t*
gsBSTR WideSprintf(const gsBSTR Format, ...)
{
        va_list va;
        va_start(va, Format);
		const int BufSize = 4096;
        wchar_t  ach[BufSize];
		wchar_t *ptr = ach;
		wchar_t *ptr2 = ach;
		size_t Remaining = 0;
        StringCbVPrintfExW(ach, 4096, &ptr, &Remaining, STRSAFE_NULL_ON_FAILURE, Format, va);
        va_end(va);

        return gsBSTR(ach);
}
//---------------------------------------------------------------------------
gsBSTR PrintMediaType(const AM_MEDIA_TYPE *pmtIn)
{
	if (!pmtIn)
	{
		return gsBSTR(L"pmtIn is NULL");
	}

	gsBSTR WStr;

#define ADD_STRING(val) WStr = WStr + gsBSTR(val) + gsBSTR(L"\r\n");
	try
	{
		// Dump the GUID types and a short description

		try
		{
			ADD_STRING(WideSprintf(L"Major type: %S",
								   GuidNames[pmtIn->majortype]));
			ADD_STRING(WideSprintf(L"Subtype: %S",
								   GuidNames[pmtIn->subtype]));
			ADD_STRING(WideSprintf(L"Subtype description: %s", GetSubtypeName(&pmtIn->subtype)));
			ADD_STRING(WideSprintf(L"Format type: %S",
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
			ADD_STRING(WideSprintf(TEXT("Sample size: %d"), (int)pmtIn->lSampleSize));
		}
		else
		{
			ADD_STRING(TEXT("Variable size samples"));
		}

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
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit '%4.4S'"),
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
				ADD_STRING(WideSprintf(TEXT("%dx%dx%d bit '%4.4S'"),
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
			ADD_STRING(WideSprintf(TEXT("Format type %S"),
								   GuidNames[pmtIn->formattype]));
			// !!!! should add code to dump wave format, others
		}
	}
	catch (...)
	{
		ADD_STRING(TEXT("Exception..."));
	}
#undef ADD_STRING
	return WStr;
}
//---------------------------------------------------------------------------
