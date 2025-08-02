////////////////////////////////////////////////////////////////
// Filename: INanoCodecOpts.h
// Author:   up - nanocosmos IT GmbH
// Date:     10-June-2010
//
// Description: This file contains INanoCodecOpts COM interface
//				declaration for dshow encoder configuration
//
////////////////////////////////////////////////////////////////

#pragma once

struct MPDX4_BaseCodecOpts{};

enum MPDX4_BaseCodecOpts_Version
{
	MPDX4_BASE_VERSION_10 = 0,
	MPDX4_BASE_VERSION_20 = 20,
	MPDX4_BASE_VERSION_30 = 30
};
#define MPDX4_BASE_VERSION_COUNT	3

// {698E0F57-B828-4c40-8867-095FF49F77D6}
DEFINE_GUID(IID_INanoCodecOpts,
0x698e0f57, 0xb828, 0x4c40, 0x88, 0x67, 0x9, 0x5f, 0xf4, 0x9f, 0x77, 0xd6);

#define INANOCODECOPTS_VERSION  MPDX4_BASE_VERSION_30

interface __declspec (uuid("698E0F57-B828-4c40-8867-095FF49F77D6"))
INanoCodecOpts : public IUnknown
{
	STDMETHOD(GetCodecOptsVersion( int* version)) = 0;
	STDMETHOD(CheckCodecOptions(MPDX4_BaseCodecOpts* options, MPDX4_BaseCodecOpts_Version id)) = 0;
	STDMETHOD(InitCodecOptions(MPDX4_BaseCodecOpts* options, MPDX4_BaseCodecOpts_Version id)) = 0;
	STDMETHOD(SetCodecOptions(MPDX4_BaseCodecOpts* options, MPDX4_BaseCodecOpts_Version id)) = 0;
};

struct MPDX4_RateControl
{
	int bitrate_kb;
};


// {68564EA2-5918-4dd1-9F06-3AF647A855C9}
DEFINE_GUID(IID_INanoCodecOpts2,
0x68564ea2, 0x5918, 0x4dd1, 0x9f, 0x6, 0x3a, 0xf6, 0x47, 0xa8, 0x55, 0xc9);

interface __declspec (uuid("68564EA2-5918-4dd1-9F06-3AF647A855C9"))
INanoCodecOpts2 : public IUnknown
{
	STDMETHOD(GetCodecOpts2Version( int* version)) = 0;
	STDMETHOD(SetRateControl( MPDX4_RateControl* pRateControl, MPDX4_BaseCodecOpts_Version id)) = 0;
};