////////////////////////////////////////////////////////////////
// Filename: base_video_params.h
// Author:   up - nanocosmos IT GmbH
// Date:     04/11/2007
//
// Description: This file contains the basic video
//				parameter structures
//
////////////////////////////////////////////////////////////////

#pragma once

#include "INanoCodecOpts.h"	// INanoCodecOpts interface declaration

#ifndef int8_t
typedef signed char int8_t;
#endif
#ifndef uint8_t
typedef unsigned char uint8_t;
#endif


/////////////////////////////////////////////////////////
///  MPDX4_ColorspaceType
///  color format types
/////////////////////////////////////////////////////////
enum MPDX4_ColorspaceType
{
	MPDX4_COLORSPACE_NONE = -1,
	MPDX4_COLORSPACE_YV12,
	MPDX4_COLORSPACE_I420,
	MPDX4_COLORSPACE_YUY2,
	MPDX4_COLORSPACE_ARGB32,
	MPDX4_COLORSPACE_RGB32,
	MPDX4_COLORSPACE_RGB24,
	MPDX4_COLORSPACE_RGB565
};		


/////////////////////////////////////////////////////////
///  MPDX4_InterlaceType
///  frame/field coding modes
/////////////////////////////////////////////////////////
enum MPDX4_InterlaceType
{
    MPDX4_INTERLACING_FRAME     = 0, // progressive
    MPDX4_INTERLACING_TOP_FIELD,
    MPDX4_INTERLACING_BOTTOM_FIELD
};


/////////////////////////////////////////////////////////
///  MPDX4_Resolution
///  structure containing video picture resolution
/////////////////////////////////////////////////////////
struct MPDX4_Resolution
{
						// horizontal resolution
	int					width;
						// vertical resolution
	int					height;
};


/////////////////////////////////////////////////////////
///  MPDX4_BaseVideoParams
///  frame/field coding modes
/////////////////////////////////////////////////////////
struct MPDX4_BaseVideoParams
{
    MPDX4_Resolution		resolution;
    MPDX4_ColorspaceType    color_format;
    unsigned int			bitrate_kb;
    int						aspect_ratio_width;
    int						aspect_ratio_height;
    double					framerate;
    double					duration;
    MPDX4_InterlaceType     interlace_type;
};