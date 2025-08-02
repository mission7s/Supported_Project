////////////////////////////////////////////////////////////////
// Filename: INanoDeinterlacing.h
// Author:   up - nanocosmos IT GmbH
// Date:     22/06/2010
//
// Description: This file contains INanoDeinterlacing COM interface
//				declaration for deinterlacing configuration
//
////////////////////////////////////////////////////////////////

#pragma once

enum MPDX4_Deinterlacing_Mode
{
	MPDX4_DEINTERLACING_MODE_OFF = 0,	// no deinterlacing
	MPDX4_DEINTERLACING_MODE_AUTO,		// detect from VIDEOINFOHEADER2 dwInterlaceFlags
	MPDX4_DEINTERLACING_MODE_ALWAYS		// force deinterlacing
};
#define MPDX4_DEINTERLACING_MODE_COUNT	3

enum MPDX4_Deinterlacing_Method
{
	MPDX4_DEINTERLACING_METHOD_BOB = 0,				// bob/duplicate
	MPDX4_DEINTERLACING_METHOD_BLEND,				// blending
	MPDX4_DEINTERLACING_METHOD_FILTER_VERTICAL,		// vertical temporal filtering
	MPDX4_DEINTERLACING_METHOD_FILTER_EDGE,			// edge detection
	MPDX4_DEINTERLACING_METHOD_FILTER_MEDIAN1,		// median filtering
	MPDX4_DEINTERLACING_METHOD_FILTER_MEDIAN2,		// median filtering with threshold
};
#define MPDX4_DEINTERLACING_METHOD_COUNT  6

// {30103DC9-22D7-4206-B8EA-689274BF1442}
DEFINE_GUID(IID_INanoDeinterlacing, 
0x30103dc9, 0x22d7, 0x4206, 0xb8, 0xea, 0x68, 0x92, 0x74, 0xbf, 0x14, 0x42);

interface __declspec (uuid("30103DC9-22D7-4206-B8EA-689274BF1442")) 
INanoDeinterlacing : public IUnknown
{
	STDMETHOD(GetDeinterlacingMode( int* pmode)) = 0;
	STDMETHOD(SetDeinterlacingMode( int mode)) = 0;
	STDMETHOD(GetDeinterlacingMethod( int* pmethod)) = 0;
	STDMETHOD(SetDeinterlacingMethod( int method)) = 0;
};