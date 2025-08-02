//////////////////////////////////////////////////////////////////////////
// Filename: mpeg2_enc_params.h
// Author:   up - nanocosmos IT GmbH, www.nanocosmos.de
// Date:     05/07/2010
//
// Description: This file contains the MPEG-2 encoder parameter structures
//
//////////////////////////////////////////////////////////////////////////



#pragma once

#include "base_video_params.h"	// Base type & INanoCodecOpts interface declaration

/////////////////////////////////////////////////////////
///  enum MPDX4_MPEG2Profile
///  MPEG-2 coding profile values
/////////////////////////////////////////////////////////
enum MPDX4_MPEG2Profile
{
    MPDX4_MPEG2_PROFILE_MAIN     = 0,	// MP
	MPDX4_MPEG2_PROFILE_HIGH     = 1,	// HP
	MPDX4_MPEG2_PROFILE_422      = 2,	// 4:2:2
	MPDX4_MPEG2_PROFILE_422IMX   = 3,	// IMX-D10
};

/////////////////////////////////////////////////////////
///  enum MPDX4_MPEG2Profile
///  MPEG-2 coding levels
/////////////////////////////////////////////////////////
enum MPDX4_MPEG2Level
{
    MPDX4_MPEG2_LEVEL_MAIN = 0,	// ML
	MPDX4_MPEG2_LEVEL_1440 = 1,	// H1440
	MPDX4_MPEG2_LEVEL_HIGH = 2,	// HL
};

/////////////////////////////////////////////////////////
///  MPDX4_MPEG2RateMethod
///  Bitrate control methods
/////////////////////////////////////////////////////////
enum MPDX4_MPEG2RateMethod
{
	MPDX4_MPEG2RATEM_CBR = 0,	// constant bitrate
	MPDX4_MPEG2RATEM_VBR			// variable bitrate
};

/////////////////////////////////////////////////////////
///  MPDX4_MPEG2EncoderParams
///  MPEG-2 encoding parameter structure
/////////////////////////////////////////////////////////
struct MPDX4_MPEG2EncoderParams : public MPDX4_BaseCodecOpts
{
							// basic video parameters
	MPDX4_BaseVideoParams	base_video;

							// MPEG-2 profile
    MPDX4_MPEG2Profile		profile; // only Main Profile
	
							// MPEG-2 level
    MPDX4_MPEG2Level		level; // only Main Level

							// number of PB-FRAMES between I-FRAMES [1..n]
    int						distance_i;

							// number of B-FRAMES between P-FRAMES [0..n]
    int						distance_p;
			
							// output color format [0 - I420, 1 - I422]
    int						chroma_format_idc;

							// bitrate options structure
    MPDX4_MPEG2RateMethod	rate_method;
};