/* ----------------------------------------------------------------------------
 * File: mux_mxf.h
 *
 * Desc: MXF Muxer API
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__MUX_MXF_API_INCLUDED__)
#define __MUX_MXF_API_INCLUDED__

#include "bufstrm.h"
#include "mcprofile.h"
#include "mcapiext.h"
#include "mcdefs.h"

typedef struct mxf_muxer mxf_muxer_tt; // muxer object

#define MAX_STREAMS					32

///////////////////////////////////////////////////////////////////////////
///////////// outdated - do not use - for compatibility only //////////////
// profiles
#define MXF_PROF_SONY_MPEG_HD		0 // XDCAM  
#define MXF_PROF_PANASONIC_DVCPRO	3 // P2 DVCPRO

// mux types
#define MXF_MUX_TYPE_DVPRO			100 
// already also defined in mcdefs.h
#ifndef MPEG_XDCAM_IMX
#define MPEG_XDCAM_IMX				28
#endif
#ifndef MPEG_XDCAM_HD
#define MPEG_XDCAM_HD				32
#endif
///////////// outdated ////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////


///////////////////////////////////////////////////////////////////////////
// Profile types
#define MXF_PROF_SONY_XDCAM				0   // Sony XDCAM  
#define MXF_PROF_PANASONIC_P2			3   // Panasonic P2
#define MXF_PROF_JPEG2000_DEFAULT		5	// outdated - do not use, 
														// use default profile
#define MXF_PROF_DCI_2K					6	// DCI 2K profile
#define MXF_PROF_DCI_4K					7	// DCI 4K profile
#define MXF_PROF_DEFAULT				8	// profile by default


///////////////////////////////////////////////////////////////////////////
// Multiplex sub types
#define MXF_MUX_TYPE_XDCAM_HD			32		// XDCAM HD - matches MPEG_XDCAM_HD in mcdefs.h
#define MXF_MUX_TYPE_XDCAM_IMX			28		// XDCAM IMX - matches MPEG_XDCAM_IMX in mcdefs.h
#define MXF_MUX_TYPE_XDCAM_DV			99		// XDCAM DV
#define MXF_MUX_TYPE_XDCAM_SXS_HD		50		// XDCAM HD for SxS memory cards
#define MXF_MUX_TYPE_XDCAM_SXS_IMX		51		// XDCAM IMX for SxS memory cards
#define MXF_MUX_TYPE_XDCAM_SXS_DV		52		// XDCAM DV for SxS memory cards
#define MXF_MUX_TYPE_P2_DVCPRO			100		// P2 DVCPRO
#define MXF_MUX_TYPE_P2_AVCI			101		// P2 AVC-Intra
#define MXF_MUX_TYPE_J2K				200		// outdated - do not use,
														// use default multiplex type
#define MXF_MUX_TYPE_J2K_DCI_2K			201		// multiplex type for DCI 2K profile
#define MXF_MUX_TYPE_J2K_DCI_4K			202		// multiplex type for DCI 4K profile
#define MXF_MUX_TYPE_DEFAULT			300		// multiplex type by default


///////////////////////////////////////////////////////////////////////////
// Flags
#define MXF_MUX_FLAG_DROP_FRAME       0x00000001  // use drop frame timecode
                                                  // If DV essence has embedded timecode this will be overwritten by the DF flag in DIF frames timecode

#define MXF_MUX_FLAG_XDCAM_11_COMP    0x00000002  // force old XDCAM 1.1 spec. format.  
                                                  // Only use if the output streams compatibilty with old applications that do not 
                                                  // support 2008 1.2 specs w. XDCAM meta data correction and changed XDCAM HD index structure is needed.

// video flags for XDCAM FAM mode, which can not rewrite header metadata at end of muxing
// use for calculating EditUnitByteCount into Index Table 
#define MXF_MUX_FLAG_XDCAM_PAL			0x00000004	// PAL video (XDCAM IMX 625/50, DVCAM 50i)
#define MXF_MUX_FLAG_XDCAM_NTSC			0x00000008	// NTSC video (XDCAM IMX 525/60, DVCAM 60i)
#define MXF_MUX_FLAG_XDCAM_IMX30		0x00000010	// IMX30
#define MXF_MUX_FLAG_XDCAM_IMX40		0x00000020	// IMX40
#define MXF_MUX_FLAG_XDCAM_IMX50		0x00000040	// IMX50

// flag to split channels for input aes3 stream
#define MXF_MUX_FLAG_AES3_SPLIT			0x00000080


/////////////////////////////////////////////////////////////////////////
// Operational patterns
#define OPERATIONAL_PATTERN_OPATOM		1		// Specialized Operational Pattern "Atom" (spec. SMPTE 390M)
												// Use this pattern for the multiplexing one essence track in one output stream
												// Thus, video, audio tracks wrap into separate output streams
												// Panasonic P2 and DCI profiles use this operational pattern

#define OPERATIONAL_PATTERN_OP1A		2		// Generalized Operational Pattern 1A (spec. SMPTE 378M)									

#define OPERATIONAL_PATTERN_OP1B		3		// Operational Pattern 1B (spec. SMPTE 391M)
												// Use for multiple ganged input streams


/////////////////////////////////////////////////////////////////////////
// Metadata types
#define MXF_METADATA_XML_DARK			0x00000001		// XML-based dark metadata specified SMPTE 377M
#define MXF_METADATA_SONY_XML_DARK		0x00000002		// Sony NRT metadata
#define MXF_METADATA_DMS1				0x00000004		// descriptive metadata scheme1 specified SMPTE 380M
														// not use, for future abilities



#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif


struct mxf_product_info
{
	int32_t size;						// size of this structure

	char company_name[32];				// string containing company name

	char product_name[32];				// string containing product name

	char product_version[16];			// string containing version number

	uint8_t productUID[16];				// a unique identification for the product
};

struct mxf_reserv_meta_info
{
	int32_t ID;							// user-defined unique identifier for metadata

	int32_t output_stream_id;			// identifier for output stream in which it's necessary to allocate space
										// not use, currently not implemented

	int32_t metadata_type;				// one of MXF_METADATA_xxx values

	char *klv_key;						// pointer to a 16-byte KLV key for packet of metadata
										// if metadata_type equal MXF_METADATA_DARK this value is mandatory

	uint32_t size;						// packet size of metadata
										// if metadata_type equal MXF_METADATA_DARK this value is mandatory
};

struct mxf_update_meta_info 
{
	int32_t ID;							// user-defined unique identifier for updated metadata
										// must correspond to value from mxf_reserv_metadata_info structure

	int32_t output_stream_id;			// identifier for output stream in which it's necessary to update metadata
										// not use, currently not implemented

	void *data;							// pointer to one of mxf_metadata_xxx structures
	int32_t size;						// size of structure 
};

struct mxf_metadata_xml_dark
{
	char *xml_data;
	int32_t xml_size;
};

struct mxf_m_settings
{
	int32_t  profile;					// muxer profile - one of MXF_PROF_XX
	uint32_t video_sequence_length;		// obsolete - not used

	int32_t	 reserved1[5];

	uint32_t video_framerate;			// input video frame rate (e.g. for J2K, VC3 video streams) - one of FRAMERATE_XXXXX
	mxf_product_info *product_info;		// pointer to a mxf_product_info structure
	uint32_t operational_pattern;		// operational pattern for MXF wrapping - one of OPERATIONAL_PATTERN_XXX
	uint32_t dci_2k_48;					// 0 or 1 - use 48fps for DCI 2K
	int32_t	 mplex_type;				// multiplex sub type - one of MXF_MUX_TYPE_XXX

	int32_t  reserved2[5];

	uint32_t max_gop;					// MPEG2 max GOP value for XDCAM HD

	uint32_t user_duration;				// preset the duration in video frames for Phase 3 XDCAM FAM mode, which can not rewrite duration in headers at end of muxing
										// note that if the final duration does not match the preset one, file may become invalid on Phase 3 XDCAM devices

	int32_t  flags;						// or'ed combination of  MXF_MUX_FLAG_xxx

	uint32_t start_timecode;			// start time code in frames - Time code Component:Start Time Code,
										                // in case of spanned clips represents the start TC of first clip
										                // - used for P2 only actualy

	uint32_t start_v_duration;			// video duration in frames of all previous linked clips - 0 if
										                // first of spanned clips - used for P2 only actualy

	uint64_t start_a_duration;			// audio duration in samples of all previous linked clips - 0 if
										                // first of spanned clips - used for P2 only actualy

	uint8_t  *material_id;				// pointer to a 32 byte array containing UMID for P2 or 0. 
										                // If 0 UMID is generated internaly - In case of spanned clips UMID
										                // must be passed from external and be same for all clips

	char     *p2_user_clip_name;		// string containing external P2 clip name or 0. 6 characters following P2 specification, eg
										                // 0023AB. If 0 name is generated internal from clip no and UMID

	int32_t  file_number;				// file number for P2 0..999 used as first four digits for internal clip name generation
};

#pragma pack(pop)


/////////////////////////////////////////////////////////////////////////////
// muxing routines in mcmxfmux.dll
/////////////////////////////////////////////////////////////////////////////

#ifdef __cplusplus
extern "C" {
#endif

// call to fill an mxf_m_settings-structure with defaults values
// based on one of the FORMAT_xxx preset values
// 
//  inputs:
//    set - pointer to an mxf_m_settings structure
//    format_type - one of the FORMAT_xxx constants
// output:
//    modified mxf_m_settings structure
//  return:
//    none

char* MC_EXPORT_API mxfMuxDefaults(struct mxf_m_settings *set, int32_t profileID);


// call to create an mxf muxer object
//
//  inputs:
//    get_rc - pointer to a get resource function 
//    set - pointer to a filled in mxf_m_settings structure
// outputs:
//    none
//  return:
//    pointer to a mxf_muxer_tt object if succesful
//    NULL if unsuccesful

mxf_muxer_tt* MC_EXPORT_API mxfMuxNew(void *(MC_EXPORT_API *get_rc)(const char* name), const struct mxf_m_settings *set);


// call to add a video, audio or subpic stream to the muxer in streaming mode,
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    reserved - reserved, set to NULL
//    input - pointer to a bufstream_tt object for the input data
// outputs:
//    none
//  return:
//    0 if successful

int32_t MC_EXPORT_API mxfMuxAddInputStream(mxf_muxer_tt *muxer, void *reserved, bufstream_tt *input);


// call to add an output mxf stream to the muxer in streaming mode,
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    reserved - reserved, set to NULL
//    output - pointer to a bufstream_tt object for the output data
// outputs:
//    none
//  return:
//    0 if successful

int32_t MC_EXPORT_API mxfMuxAddOutputStream(mxf_muxer_tt *muxer, void *reserved, bufstream_tt *output);


// call to add a video, audio or subpic stream to the muxer in file mode,
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    reserved - reserved, set to NULL
//    input - pointer to a filename or bufstream for the input data
// outputs:
//    none
//  return:
//    0 if successful

int32_t MC_EXPORT_API mxfMuxAddInputFile(mxf_muxer_tt *muxer, void *reserved, char *input);
int32_t MC_EXPORT_API mxfMuxAddInputFileBS(mxf_muxer_tt *muxer, void *reserved, bufstream_tt *input);


// call to add an output mxf stream to the muxer in file mode,
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    reserved - reserved, set to NULL
//    output - pointer to a filename or bufstream for the output data
// outputs:
//    none
//  return:
//    0 if successful

int32_t MC_EXPORT_API mxfMuxAddOutputFile(mxf_muxer_tt *muxer, void *reserved, char *output);
int32_t MC_EXPORT_API mxfMuxAddOutputFileBS(mxf_muxer_tt *muxer, void *reserved, bufstream_tt *output);


// call to do the multiplexing in file mode
// 
//  inputs:
//    muxer -  pointer to an mxf muxer object
// outputs:
//    muxed data to output file
//  return:
//    0 if succesful

uint32_t MC_EXPORT_API mxfMux(mxf_muxer_tt *muxer);


// call to finish a muxing session, set abort non-zero if muxing is being
// aborted.
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    abort - set to 0 to finish any leftover muxing and clean up,
//            else just clean up
// outputs:
//    muxed data to output file if needed
//  return:
//    0 if successful

int32_t MC_EXPORT_API mxfMuxDone(mxf_muxer_tt *muxer, int32_t abort);


// call to free an mxf muxer object
//
//  inputs:
//    muxer - muxer object to free
// outputs:
//    none
//  return:
//    none

void MC_EXPORT_API mxfMuxFree(mxf_muxer_tt *muxer);


// call to get the setting errors/warnings in an mxf_m_settings structure
// use with the get_rc callback to provide an err_printf callback to get
// error messages that can be localized
//
//  inputs:
//    get_rc - pointer to a get_rc function
//    set - pointer to an mxf_m_settings structure
//    options - reserved, set to 0
//    app - reserved
// outputs:
//    none
//  return:
//    0 if no errors found
//    one of the INV_* error codes if an error is found

int32_t MC_EXPORT_API mxfMuxChkSettings(void *(MC_EXPORT_API *get_rc)(const char* name), const struct mxf_m_settings *set, uint32_t options, void *app);


// call to allocate space for metadata in the end of header partition
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    info - pointer to a mxf_reserv_meta_info structure
//  outputs:
//    none
//  return
//    0 if successful

int32_t MC_EXPORT_API mxfMuxReserveMetadata(mxf_muxer_tt *muxer, struct mxf_reserv_meta_info *info);


// call to update/write metadata into the allocated space
//
//  inputs:
//    muxer - pointer to an mxf muxer object
//    info - pointer to a mxf_update_meta_info structure
//  outputs:
//    none
//  return:
//    0 if successful

int32_t MC_EXPORT_API mxfMuxUpdateMetadata(mxf_muxer_tt *muxer, struct mxf_update_meta_info *info);


// call to get extend API functions
//
//  inputs:
//    func - ID for function a pointer to get
//
// outputs:
//    none
//
//  return:
//    function pointer or NULL

APIEXTFUNC MC_EXPORT_API mxfMuxGetAPIExt(uint32_t func);


#ifdef __cplusplus
}
#endif


#endif // #if !defined (__MUX_MXF_API_INCLUDED__)

