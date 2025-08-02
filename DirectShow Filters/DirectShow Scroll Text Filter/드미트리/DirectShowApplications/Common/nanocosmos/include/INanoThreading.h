////////////////////////////////////////////////////////////////
// Filename: INanoThreading.h
// Author:   up - nanocosmos IT GmbH
// Date:     22/11/2010
//
// Description: This file contains INanoThreading COM interface
//				declaration for threading mode configuration
//
////////////////////////////////////////////////////////////////

#pragma once

enum MPDX4_Threading_Mode
{
	MPDX4_THREADING_MODE_AUTO = 0,	// auto - number of logical cpus
	MPDX4_THREADING_MODE_1 = 1,
	MPDX4_THREADING_MODE_2 = 2,
	MPDX4_THREADING_MODE_3 = 3,
	MPDX4_THREADING_MODE_4 = 4,
	MPDX4_THREADING_MODE_5 = 5,
	MPDX4_THREADING_MODE_6 = 6,
	MPDX4_THREADING_MODE_7 = 7,
	MPDX4_THREADING_MODE_8 = 8
};
#define MPDX4_THREADING_MODE_COUNT	9

// {10189E9F-C1B9-41e7-8F09-0CCDDEF347D9}
DEFINE_GUID(IID_INanoThreading,
0x10189e9f, 0xc1b9, 0x41e7, 0x8f, 0x9, 0xc, 0xcd, 0xde, 0xf3, 0x47, 0xd9);

interface __declspec (uuid("10189E9F-C1B9-41e7-8F09-0CCDDEF347D9"))
INanoThreading : public IUnknown
{
	STDMETHOD(GetThreadingMode( int* pmode)) = 0;
	STDMETHOD(SetThreadingMode( int mode)) = 0;
};