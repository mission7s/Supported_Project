/* ----------------------------------------------------------------------------
 * File: mux_mp4.h
 *
 * Desc: MP4 Muxer API declaration
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__MUX_MP4_API_INCLUDED__)
#define __MUX_MP4_API_INCLUDED__

#ifndef _EXTERN_
#include "bufstrm.h"
#include "mcprofile.h"
#include "mcapiext.h"
#endif

typedef struct mp4_muxer mp4_muxer_tt; // muxer object

#define MAX_FILE_TITLE_SIZE 1024
#define MAX_STREAMS         32

// format flags
#define MP4_FORMAT              0
#define FILE_FORMAT_3GP         1
#define FILE_FORMAT_MJ2         2

// compatibility flags
#define	COMP_STANDARD       0
#define	COMP_SONY_PSP       1
#define	COMP_IPOD           2
#define	COMP_ISMA           3
#define	COMP_QT             4
#define COMP_SONY_PMC       5   //Sony Professional Media Card
#define COMP_FLASH          6
#define COMP_IPHONE         7

#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

struct mp4_m_settings
{
    int format;                                 // one of the FORMAT_xxx defines
    int	stream_compatibility;                   // output stream compatibility, one of the COMP_xxx defines
    unsigned int video_sequence_length;         // a/v interleave
    char *output_file_title;                    // for Sony PSP
    int reserved1[9];
    unsigned int start_frame;                   // timecode offset in frames (for Sony PMC)
    unsigned char *material_id;                 // pointer to a 32 byte array containing UMID for Sony PMC or 0. If 0 UMID is generated internally
    int atom_ordering;                          // specific order
    char *output_path;
    int capture_mode;
    double reserved3;                           
    int KeepAUDelimiter;                        // keep au delimiter for h.264
    int KeepPS;                                 // keep SPS and PPS for h.264
    int RemoveSEI;                              // remove SEI for h.264
    int SmallAtoms;                             // use small atoms only
    int reserved4;                              
    int media_time_offset;                      // media time offset (used for edts atom)
    int RemoveFiller;                           // remove filler nalus for h.264
    int reserved5;                          
    int AAC_backward_compatible_signaling;      // use backward compatible signaling for aac
    int Audio_offset_ms;                        // audio offset in ms (500ms means no offset, 400ms = -100ms, 600ms = + 100ms etc.)
    double InputVideoTimescale;                 // force external video timescale for h.264
    int fragmented;                             // fragmented mp4 
    int sync_mode;                              // synchronization mode 
    int reserved2[990];
    // total 4096 bytes 
};

#pragma pack(pop)

/////////////////////////////////////////////////////////////////////////////
// muxing routines in mpg4mux.dll
/////////////////////////////////////////////////////////////////////////////

#ifdef __cplusplus
extern "C" {
#endif

// call to fill an mp4_m_settings-structure with defaults values
// based on one of the FORMAT_xxx preset values
// 
//  inputs:
//    set - pointer to an mp4_m_settings structure
//    format_type - one of the FORMAT_xxx constants
// output:
//    modified mp4_m_settings structure
//  return:
//    none

char * MC_EXPORT_API mp4MuxDefaults(struct mp4_m_settings *set, int format_type);


// call to create an mp4 muxer object
//
//  inputs:
//    get_rc - pointer to a get resource function 
//    set - pointer to a filled in mp4_m_settings structure
// outputs:
//    none
//  return:
//    pointer to a mp4_muxer_tt object if succesful
//    NULL if unsuccesful

mp4_muxer_tt *  MC_EXPORT_API mp4MuxNew(
    void *(MC_EXPORT_API *get_rc)(const char* name), const struct mp4_m_settings *set);


// call to initialize the muxer for a streaming mode muxing session,
// the audio/video data comes from audio and video bufstream
// objects passed to mp4MuxAddStream.
//
// Note that the output parameter must be a pointer to a bufstream
// created with bseek_open_fifo_buf to have a correct file.
//
//  inputs:
//    muxer - pointer to an mp4 muxer object
//    reserved - reserved, set to NULL
//    output - pointer to a bufstream_tt object for the output muxed data
// outputs:
//    none
//  return:
//    0 if successful

int  MC_EXPORT_API mp4MuxInitStream(mp4_muxer_tt *muxer, void *reserved, bufstream_tt *output);


// call to initialize the muxer for a streaming mode muxing session without output file,
// the audio/video data comes from audio and video bufstream
// objects passed to mp4MuxAddStream
//
//  inputs:
//    muxer - pointer to an mp4 muxer object
//    reserved - reserved, set to NULL
//    output - pointer to a bufstream_tt object for the output muxed data
// outputs:
//    none
//  return:
//    0 if successful
//int mp4MuxInitStreamBS(mp4_muxer_tt *muxer, void *reserved, bufstream_tt *output, bufstream_tt **out);

// call to add a video, audio or subpic stream to the muxer in streaming mode,
//
//  inputs:
//    muxer - pointer to an mp4 muxer object
//    reserved - reserved, set to NULL
//    input - pointer to a bufstream_tt object for the input data
// outputs:
//    none
//  return:
//    0 if successful

int MC_EXPORT_API mp4MuxAddStream(mp4_muxer_tt *muxer, void *reserved, bufstream_tt *input);


// call to initialize the muxer for a file mode muxing session,
// the audio/video data comes from files added via mp4MuxAddFile
//
// Note that for the mp4MuxInitFileBS function, the output parameter must
// be a pointer to a bufstream created with bseek_open_fifo_buf to have
// a correct file.
//
//  inputs:
//    muxer - pointer to an mp4 muxer object
//    reserved - reserved, set to NULL
//    output - pointer to an output filename or bufstream for the output muxed data
// outputs:
//    none
//  return:
//    0 if successful

int MC_EXPORT_API mp4MuxInitFile(mp4_muxer_tt *muxer, void *reserved, char *output);
int MC_EXPORT_API mp4MuxInitFileBS(mp4_muxer_tt *muxer, void *reserved, bufstream_tt *output);


// call to add a video, audio or subpic stream to the muxer in file mode,
//
//  inputs:
//    muxer - pointer to an mp4 muxer object
//    reserved - reserved, set to NULL
//    input - pointer to a filename or bufstream for the input data
// outputs:
//    none
//  return:
//    0 if successful

int MC_EXPORT_API mp4MuxAddFile(mp4_muxer_tt *muxer, void *reserved, char *input);
int MC_EXPORT_API mp4MuxAddFileBS(mp4_muxer_tt *muxer, void *reserved, bufstream_tt *input);


// call to do the multiplexing in file mode
// 
//  inputs:
//    muxer -  pointer to an mp4 muxer object
// outputs:
//    muxed data to output file
//  return:
//    0 if succesful

unsigned long MC_EXPORT_API mp4Mux(mp4_muxer_tt *muxer);


// call to finish a muxing session, set abort non-zero if muxing is being
// aborted.
//
//  inputs:
//    muxer - pointer to an mp4 muxer object
//    abort - set to 0 to finish any leftover muxing and clean up,
//            else just clean up
// outputs:
//    muxed data to output file if needed
//  return:
//    0 if successful

int MC_EXPORT_API mp4MuxDone(mp4_muxer_tt *muxer, int abort);


// call to free an mp4 muxer object
//
//  inputs:
//    muxer - muxer object to free
// outputs:
//    none
//  return:
//    none

void MC_EXPORT_API mp4MuxFree(mp4_muxer_tt *muxer);


// call to get the setting errors/warnings in an mp4_m_settings structure
// use with the get_rc callback to provide an err_printf callback to get
// error messages that can be localized
//
//  inputs:
//    get_rc - pointer to a get_rc function
//    set - pointer to an mp4_m_settings structure
//    options - reserved, set to 0
//    app - reserved
// outputs:
//    none
//  return:
//    0 if no errors found
//    one of the INV_* error codes if an error is found

int MC_EXPORT_API mp4MuxChkSettings(void *(MC_EXPORT_API *get_rc)(const char* name), const struct mp4_m_settings *set, unsigned int options, void *app);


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

APIEXTFUNC MC_EXPORT_API mp4MuxGetAPIExt(uint32_t func);


#ifdef __cplusplus
}
#endif


#endif // #if !defined (__MUX_MP4_API_INCLUDED__)

