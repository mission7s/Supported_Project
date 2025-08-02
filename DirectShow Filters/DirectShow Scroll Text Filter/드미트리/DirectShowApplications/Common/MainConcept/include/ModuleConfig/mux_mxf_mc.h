//////////////////////////////////////////////////////////////////////////
//
//	file name:	mux_mxf_mc.h
//
///////////////////////////////////////////////////////////////////////////////
//
//  Copyright (c) 2008-2009 MainConcept GmbH
//  All rights are reserved.  Reproduction  in whole or  in part is  prohibited
//  without the written consent of the copyright owner.
//
//  MainConcept GmbH reserves the right  to make changes to this software program
//  without notice  at any time.  MainConcept GmbH makes no warranty,  expressed,
//  implied or statutory, including but not limited to  any implied warranty of
//  merchantability of fitness for any particular purpose.
//  MainConcept GmbH  does not represent  or warrant that  the programs furnished
//  hereunder are free of infringement of any third-party patents, copyright or
//  trademark.
//  In no event shall MainConcept GmbH be liable for any incidental, punitive, or
//  consequential damages of any kind  whatsoever arising from the use of these
//  programs.
//
///////////////////////////////////////////////////////////////////////////////
//
//  Purpose: The definition of the MainConcept MXF Multiplexer parameter CLSIDs
//
///////////////////////////////////////////////////////////////////////////////

#ifndef __MXFMUX_HEADER__
#define __MXFMUX_HEADER__


//========================================================================
//						FILTER PARAMETERS UIDS
//========================================================================

///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//	GUID						Value Type	Available range		Default Value	Note

//	EMXFMux_Profile         	VT_INT		0,3        	        0               Output profile (Sony XDCAM HD, Panasonic P2 DVCPRO)
//	EMXFMux_MuxTime         	VT_I8		0,1        	        0               Current muxer time


// {A904DCD9-B615-4530-A962-67CB0204F24A}
static const GUID EMXFMux_Profile = 
{ 0xa904dcd9, 0xb615, 0x4530, { 0xa9, 0x62, 0x67, 0xcb, 0x2, 0x4, 0xf2, 0x4a } };

// {2EC680D4-AD04-40EB-B036-B00B70F00CF3}
static const GUID EMXFMux_OperationalPattern = 
{ 0x2ec680d4, 0xad04, 0x40eb, { 0xb0, 0x36, 0xb0, 0xb, 0x70, 0xf0, 0xc, 0xf3 } };

// {A277FC73-F0D8-4C51-8E11-A4A2B02085DB}
static const GUID EMXFMux_FrameRate = 
{ 0xa277fc73, 0xf0d8, 0x4c51, { 0x8e, 0x11, 0xa4, 0xa2, 0xb0, 0x20, 0x85, 0xdb } };

// {F7ED0CF5-F5FF-4498-A30F-24240806EAA2}
static const GUID EMXFMux_P2UserClipName = 
{ 0xf7ed0cf5, 0xf5ff, 0x4498, { 0xa3, 0xf, 0x24, 0x24, 0x8, 0x6, 0xea, 0xa2 } };

// {073EDB56-4A83-4A69-B254-19FFFCB7FCDF}
static const GUID EMXFMux_StartTimecode = 
{ 0x073edb56, 0x4a83, 0x4a69, { 0xb2, 0x54, 0x19, 0xff, 0xfc, 0xb7, 0xfc, 0xdf } };

// {84CD0131-9330-4955-B627-BA206907DC08}
static const GUID EMXFMux_StartVideoDuration = 
{ 0x84cd0131, 0x9330, 0x4955, { 0xb6, 0x27, 0xba, 0x20, 0x69, 0x7, 0xdc, 0x8 } };

// {0E15A0AD-B78A-431F-946E-17730F8596EE}
static const GUID EMXFMux_StartAudioDuration = 
{ 0x0e15a0ad, 0xb78a, 0x431f, { 0x94, 0x6e, 0x17, 0x73, 0xf, 0x85, 0x96, 0xee } };

// {6B210D0A-2DCD-4138-A16A-87DC9D253D5A}
static const GUID EMXFMux_DropFrameTimecode = 
{ 0x6b210d0a, 0x2dcd, 0x4138, { 0xa1, 0x6a, 0x87, 0xdc, 0x9d, 0x25, 0x3d, 0x5a } };

// {EC3B6A82-9887-4B44-8EC7-741FE078247D}
static const GUID EMXFMux_OldStyleXDCAM = 
{ 0xec3b6a82, 0x9887, 0x4b44, { 0x8e, 0xc7, 0x74, 0x1f, 0xe0, 0x78, 0x24, 0x7d } };

// {F6914FF2-A655-4447-9B78-9287335A99B0}
static const GUID EMXFMux_Use48DCI2K = 
{ 0xf6914ff2, 0xa655, 0x4447, { 0x9b, 0x78, 0x92, 0x87, 0x33, 0x5a, 0x99, 0xb0 } };


// {768E2379-1C2A-4E62-A1A6-971016166408}
static const GUID EMXFMux_UserDuration = 
{ 0x768e2379, 0x1c2a, 0x4e62, { 0xa1, 0xa6, 0x97, 0x10, 0x16, 0x16, 0x64, 0x8 } };


namespace EMXFMuxer
{
	typedef enum tagProfiles {
		PROFILE_DEFAULT				= MXF_MUX_TYPE_DEFAULT,
		PROFILE_SONY_XDCAM_HD		= MXF_MUX_TYPE_XDCAM_HD,
		PROFILE_SONY_XDCAM_IMX		= MXF_MUX_TYPE_XDCAM_IMX,	
		PROFILE_SONY_XDCAM_DV		= MXF_MUX_TYPE_XDCAM_DV,	
		PROFILE_SONY_XDCAM_SXS_HD		= MXF_MUX_TYPE_XDCAM_SXS_HD,
		PROFILE_SONY_XDCAM_SXS_IMX		= MXF_MUX_TYPE_XDCAM_SXS_IMX,	
		PROFILE_SONY_XDCAM_SXS_DV		= MXF_MUX_TYPE_XDCAM_SXS_DV,	
		PROFILE_PANASONIC_P2_DVCPRO	= MXF_MUX_TYPE_P2_DVCPRO,
		PROFILE_PANASONIC_P2_AVCI	= MXF_MUX_TYPE_P2_AVCI,
		PROFILE_DCI_2K				= MXF_MUX_TYPE_J2K_DCI_2K,
		PROFILE_DCI_4K				= MXF_MUX_TYPE_J2K_DCI_4K
	} Profiles;

	typedef enum tagOperationalPatterns {
		OP_PATTERN_ATOM		= OPERATIONAL_PATTERN_OPATOM,
		OP_PATTERN_1A		= OPERATIONAL_PATTERN_OP1A,
		OP_PATTERN_1B		= OPERATIONAL_PATTERN_OP1B
	} OperationalPatterns;
};

#endif //__MXFMUX_HEADER__
