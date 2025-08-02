/* ----------------------------------------------------------------------------
 * File: demux_mxf.h
 *
 * Desc: MXF Demuxer API
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__DEMUX_MXF_API_INCLUDED__)
#define __DEMUX_MXF_API_INCLUDED__

#include "mctypes.h"
#include "mcdefs.h"
#include "bufstrm.h"
#include "mcapiext.h"
#include "mcmediatypes.h"


// frame_layout defines
#define LAYOUT_FULL_FRAME                            0x00
#define LAYOUT_SEPARATE_FIELDS                       0x01
#define LAYOUT_SINGLE_FIELD                          0x02
#define LAYOUT_MIXED_FIELDS                          0x03
#define LAYOUT_SEGMENTED_FRAME                       0x04

// picture_essence_coding defines
// DV video
#define ESSENCE_IEC_DV25                             0x0010
#define ESSENCE_DVCPRO25                             0x0011
#define ESSENCE_DVCPRO50                             0x0012
#define ESSENCE_DV100_720P                           0x0013
#define ESSENCE_DV100_1080I                          0x0014
// JPEG2000 video
#define ESSENCE_JPEG2000                             0x0100
#define ESSENCE_JPEG2000_DCI2K                       0x0101
#define ESSENCE_JPEG2000_DCI4K                       0x0102
// MPEG2 video
#define ESSENCE_MPEG2_422P_HL_LONG_GOP               0x0200
#define ESSENCE_MPEG2_MP_HL_LONG_GOP                 0x0201
#define ESSENCE_MPEG2_MP_H14_LONG_GOP                0x0202
#define ESSENCE_MPEG2_422P_HL_LONG_GOP_OVERCRANK     0x0203
#define ESSENCE_MPEG2_MP_HL_LONG_GOP_OVERCRANK       0x0204
#define ESSENCE_MPEG2_MP_H14_LONG_GOP_OVERCRANK      0x0205
#define ESSENCE_MPEG2_D10_30                         0x0206
#define ESSENCE_MPEG2_D10_40                         0x0207
#define ESSENCE_MPEG2_D10_50                         0x0208
// AVC-Intra video
#define ESSENCE_AVCI_50_720                          0x0300
#define ESSENCE_AVCI_50_1080                         0x0301
#define ESSENCE_AVCI_100_720                         0x0302
#define ESSENCE_AVCI_100_1080                        0x0303
// MPEG4 video
#define ESSENCE_MPEG4                                0x0400
// VC-3 video
#define ESSENCE_VC3                                  0x0500


// flags for seeking
#define SEEKING_FLAG_BY_FRAME                        0x00000001        // seeking by number of frame
#define SEEKING_FLAG_BY_TIME                         0x00000002        // seeking by times in 27Mhz units
#define SEEKING_FLAG_BY_ABSOLUTE_OFFSET              0x00000004        // seeking by absolute offset in file
#define SEEKING_FLAG_RETURN_REF_TIME                 0x00000100        // need to return the time of where the parser is positioned
#define SEEKING_FLAG_RETURN_REF_OFFSET               0x00000200        // need to return the offset of where the parser is positioned
#define SEEKING_FLAG_RETURN_REF_FRAME                0x00000400        // need to return the frame number of where the parser is positioned
#define SEEKING_FLAG_RETURN_TIME                     0x00000800        // converts the position value to a reference time returns it in the start_pos or stop_pos variable. This flag is useful if you are using another time format, such as frames.

// operational pattern defines
#define MXF_OP_PATTERN_UNKNOWN                       0x00
#define MXF_OP_PATTERN_ATOM                          0x01
#define MXF_OP_PATTERN_1A                            0x02
#define MXF_OP_PATTERN_1B                            0x03
#define MXF_OP_PATTERN_1C                            0x04
#define MXF_OP_PATTERN_2A                            0x05
#define MXF_OP_PATTERN_2B                            0x06
#define MXF_OP_PATTERN_2C                            0x07
#define MXF_OP_PATTERN_3A                            0x08
#define MXF_OP_PATTERN_3B                            0x09
#define MXF_OP_PATTERN_3C                            0x0A
#define MXF_OP_PATTERN_XDCAM_PROXY                   0x0B



// called to seek in the source file in splitter mode
// position - file position to seek to
// return 0 if OK, 1 if fault
typedef int32_t (*mxf_splitter_seek_callback)(void* split_app_ptr, int64_t position);

// called to read data in splitter file mode
// read bufferSize bytes from file into buffer
// return number of bytes read, 0 if fault
typedef int32_t (*mxf_splitter_read_callback)(void* split_app_ptr, uint8_t *buffer, int32_t bufferSize);


// external i/o function prototypes
//
// NOTE: these are depreciated, the mxfdmux_settings.p_external_io should be used instead
//
// note: if these are used, the mpgdmux_settings.file_length field MUST be filled in
//       with the correct file size by the app
// called to open a file
// and the return value will be passed back to the seek, read and close functions
// ext_app_ptr - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileName - if a filename was passed to mpgdmux, it is returned here
// return the file handle as a long or -1 if an error occurs
typedef long (*mxf_external_open_callback)(void *ext_app_ptr, char *fileName);
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)
typedef long (*mxf_external_open_callbackW)(void *ext_app_ptr, wchar_t *fileName);
#else
typedef long (*mxf_external_open_callbackW)(void *ext_app_ptr, uint16_t *fileName);
#endif

// called to seek in a file
// ext_app_ptr - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileHandle - a file handle returned by the fn_external_open_callback function
// position - the position to seek to
// return 0 if Ok, 1 if an error occurs
typedef int32_t (*mxf_external_seek_callback)(void *ext_app_ptr, long fileHandle, int64_t position);

// called to read from a file
// appData - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileHandle - a file handle returned by the fn_external_open_callback function
// buffer - a buffer for the data
// bufferSize - the number of bytes to read
// return the number of bytes actually read or 0 if an error occurs
typedef int32_t (*mxf_external_read_callback)(void *ext_app_ptr, long fileHandle, uint8_t *buffer, int32_t bufferSize);

// called to close a file
// appData - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileHandle - a file handle returned by the fn_external_open_callback function
typedef void (*mxf_external_close_callback)(void *ext_app_ptr, long fileHandle);


// demuxer instance
typedef struct mxf_demuxer mxfdmux_tt;


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

// demuxer settings
struct mxfdmux_settings
{
    int32_t find_stream_limit;

    // splitter usage
    int32_t splitter_mode;
    mxf_splitter_seek_callback splitter_seek_callback;
    mxf_splitter_read_callback splitter_read_callback;
    void *split_app_ptr;

    // external IO stuff
    int32_t use_external_io;
    mxf_external_open_callback external_open_callback;
    mxf_external_seek_callback external_seek_callback;
    mxf_external_read_callback external_read_callback;
    mxf_external_close_callback external_close_callback;
    void *ext_app_ptr;

    int64_t file_length;

    mxf_external_open_callbackW external_open_callbackW;

    uint8_t parse_external_streams;        // parameter for parsing Panasonic P2, Ikegami external streams 
	uint8_t format_pcm_output_flag;

    mc_external_io_t *p_external_io;       // if non NULL and use_external_io = 1, this will be used instead of the above

    uint8_t reserved[54];
};


// parser settings
struct mxfdmux_parser_settings
{
    int32_t requested_buffer_size;

    uint8_t reserved[64];
};


// information about a stream
typedef struct mxfdmux_stream_format_s
{
    uint32_t ID;

    mc_stream_format_t format;

    uint8_t frame_layout;                    // interlace or progressive layout
    uint32_t picture_essence_coding;

    int64_t duration;                        // stream duration in edit units, -1 is unknown value
    uint32_t index_num_entries;
    uint32_t index_entry_len;
    uint8_t *index_table;

    int32_t ES_info_length;                  // length of the descriptors below
    uint8_t *descriptors;

    uint8_t external;                        // flag for external stream

    uint8_t edit_rate_code;                  // code for edit rate, one of FRAMERATExx

    uint64_t origin;                         // timeline track origin - 1st valid frame on timeline - default 0

	uint64_t sample_count;                   // actual number of samples in stream

    uint8_t reserved[26];

} mxfdmux_stream_format_tt;


// seek settings
typedef struct mxfdmux_seek_settings_s
{
    int64_t start_pos;                       // input/output, specifies start position                                                
    int64_t stop_pos;                        // input/output, specifies stop position
                                             // if the SEEKING_FLAG_BY_FRAME is specified then 
                                             // start_pos, stop_pos are numbers of frames
                                             // if the SEEKING_FLAG_BY_TIME is specified then 
                                             // start_pos, stop_pos are times in 27Mhz units
                                             // if the SEEKING_FLAG_BY_ABSOLUTE_OFFSET is specified then 
                                             // start_pos, stop_pos are absolute offsets in file

    int32_t seek_flags;                      // combination of SEEKING_FLAG_xxx flags

    int64_t ref_time;                        // output, the resulting time in 27Mhz units
                                             // this is the time of the where the parser is positioned
                                             // usually the reference I frame
                                             // need to use SEEKING_FLAG_RETURN_REF_TIME flag

    int64_t ref_offset;                      // output, the resulting absolute offset
                                             // this is the offset of the where the parser is positioned
                                             // need to use SEEKING_FLAG_RETURN_REF_OFFSET flag

    int64_t ref_frame;                       // output, the resulting frame number
                                             // this is the frame number of the where the parser is positioned
                                             // need to use SEEKING_FLAG_RETURN_REF_FRAME flag

                                             // these do not change the file position, the merely return
                                             // the appropriate time
    uint8_t seek_next_key_frame;             // return the time of the next key frame based on seek_time
    uint8_t seek_prev_key_frame;             // return the time of the previous key frame based on seek_time                                                

    uint8_t reserved[64];

} mxfdmux_seek_settings_t;


// information about the file
struct mxfdmux_file_info
{
    int32_t stream_count;                    // number of elementary streams in this file
    int32_t edit_unit_size;
    int64_t duration;
    int32_t file_type;
    int64_t file_size;

    uint32_t index_num_entries;
    uint32_t index_entry_len;
    uint8_t *index_table;

    int32_t file_info_length;                // length of the descriptors below
    uint8_t *descriptors;

    int8_t operational_pattern;              // MXF operational pattern of this file
                                             // one of MXF_OP_PATTERN_xxx defines 

    uint8_t reserved[63];
};


// stream settings
struct mxfdmux_stream_settings
{
    int32_t stream_num;
    bufstream_tt *bs;

    uint8_t reserved[64];
};

#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif


// call to create and initialize an demuxer instance
//
//  inputs:
//    get_rc_ex - a pointer to a get_rc_ex resource function
//    rc_app_ptr - an application supplied pointer that will be passed back with any get_rc calls
//    set - a pointer to an mxfdmux_settings structure
//
// outputs:
//    none
//
//  return:
//    a pointer to a demuxer instance if successful, else NULL

mxfdmux_tt* MC_EXPORT_API mxfDemuxNew(void *(MC_EXPORT_API *get_rc_ex)(void *rc_app_ptr, const char* name), void *rc_app_ptr, struct mxfdmux_settings *set);


// call to free a demuxer instance
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mxfDemuxFree(mxfdmux_tt *demuxer);


// call to open a file for demuxing
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    reserved - reserved
//    filename - a pointer to a filename to open
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxOpen(mxfdmux_tt *demuxer, void *reserved, char *filename);

// unicode version
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)

int32_t MC_EXPORT_API mxfDemuxOpenW(mxfdmux_tt *demuxer, void *reserved, wchar_t *filename);

#else

// this version will currently return an error!
int32_t mxfDemuxOpenW(mxfdmux_tt *demuxer, void *reserved, unsigned short *filename);

#endif


// call to close file
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mxfDemuxClose(mxfdmux_tt *demuxer);


// call to get information about the input file
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    file_info - a pointer to a file_info_struct
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxGetFileInfo(mxfdmux_tt *demuxer, struct mxfdmux_file_info *file_info);


// call to get format information about the specified stream in the file
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    stream_format - a pointer to a mxfdmux_stream_format_tt
//    stream_num - a zero-based stream number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxGetStreamFormat(mxfdmux_tt *demuxer, mxfdmux_stream_format_tt *stream_format, int32_t stream_num);


// call to get start timecode information
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    start_timecode - a pointer to a mc_time_code_t
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxGetStartTimecode(mxfdmux_tt *demuxer, mc_time_code_t *start_timecode);


// call to create and initialize a parser instance
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mxfdmux_parser_settings structure
//
// outputs:
//    none
//
//  return:
//    a non-zero parser number if successful, else 0

int32_t MC_EXPORT_API mxfDemuxNewParser(mxfdmux_tt *demuxer,struct mxfdmux_parser_settings *set);


// call to free a parser instance
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mxfDemuxFreeParser(mxfdmux_tt *demuxer, int32_t parser_num);


// call to add an output bufstream for the specified stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mxfdmux_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxAddStream(mxfdmux_tt *demuxer, int32_t parser_num, struct mxfdmux_stream_settings *set);


// call to remove an output bufstream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mxfdmux_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxRemoveStream(mxfdmux_tt *demuxer, int32_t parser_num, struct mxfdmux_stream_settings *set);


// call to seek to the specified file position
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    file_pos - the position to seek to
//
// outputs:
//    none
//
//  return:
//    0 if successful, 2 if EOF, 1 if an error occurs

int32_t MC_EXPORT_API mxfDemuxSeek(mxfdmux_tt *demuxer, int32_t parser_num, int64_t file_pos);


//////////////////////////////////////////////////////////////////////////
// call to seek to the specified time
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to a mxfdmux_seek_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, 2 if EOF, 1 if an error occurs

int32_t MC_EXPORT_API mxfDemuxSetPositions(mxfdmux_tt *demuxer, int32_t parser_num, mxfdmux_seek_settings_t *set);


// call to push a packet through the parser
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//
// outputs:
//    none
//
//  return:
//      non-zero if successful, the number of bytes consumed from the source stream,
//      0 if EOF,
//      -1 if unsuccessful

int32_t MC_EXPORT_API mxfDemuxPush(mxfdmux_tt *demuxer, int32_t parser_num);


// call to re-open a parser
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxWakeParser(mxfdmux_tt *demuxer, int32_t parser_num);


// call to close the actual file of a parser, the parser
// is left intact and can be re-opened with the wake function
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxSleepParser(mxfdmux_tt *demuxer, int32_t parser_num);


// call to have the file size updated if it is getting bigger
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    file_size - the new file size if splitter or external i/o mode, else unused
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxUpdateFilesize(mxfdmux_tt *demuxer, int32_t parser_num, int64_t file_size);


// call to have the parser perform a seek before the next read
// and optionally update the internal app_data ptr
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    split_app_ptr - can be used to updated the split_app_ptr from the mxfdmux_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mxfDemuxSetFirstSplitRead(mxfdmux_tt *demuxer, int32_t parser_num, void *split_app_ptr);


APIEXTFUNC MC_EXPORT_API mxfDemuxGetAPIExt(uint32_t func);


#ifdef __cplusplus
}
#endif



// depreciated items below this point

// use STREAM_MXF_xxx from mcdefs.h instead
#define STREAM_DV                         0x10        
#define STREAM_JPEG2000                   0x11
#define STREAM_XDCAM_DV                   0x09    
#define STREAM_P2_DVCPRO                  0x12    
#define STREAM_P2_AVCI                    0x13    
#define STREAM_MXF                        0x14    
#define STREAM_IKEGAMI                    0x15

// use enums in mcmediatypes.h instead
#define MXFDMUX_MPEG_VIDEO                0x01    // MPEG video
#define MXFDMUX_AES_331M_AUDIO            0x02    // AES 331M PCM audio
#define MXFDMUX_AES_382M_AUDIO            0x03    // AES 382M PCM audio
#define MXFDMUX_DV_VIDEO                  0x04    // DV video
#define MXFDMUX_JPEG2000_VIDEO            0x05    // JPEG2000 video
#define MXFDMUX_AVCI_VIDEO                0x06    // AVC-intra video
#define MXFDMUX_PCM_AUDIO                 0x07    // PCM audio
#define MXFDMUX_MPEG4_VIDEO               0x08    // MPEG-4 video
#define MXFDMUX_ALAW_AUDIO                0x09    // ALAW audio


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

// use mxfdmux_stream_format_tt instead
struct mxfdmux_stream_info
{
    int32_t sdk_stream_type;                // stream type using SDK defines
    uint32_t ID;

    // audio specific info
    int32_t aes3_sample_size;
    int32_t aes3_sample_rate;
    int32_t aes3_channels;
    uint8_t audio_rate_code;

    // video specific info
    uint32_t width;
    uint32_t height;
    uint8_t frame_rate_code;
    uint8_t frame_layout;                   // interlace or progressive layout
    uint32_t picture_essence_coding;

    int32_t ES_info_length;                 // length of the descriptors below
    uint8_t *descriptors;

    uint8_t reserved[49];
};

#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif

// use mxfDemuxGetStreamFormat instead
int32_t MC_EXPORT_API mxfDemuxGetStreamInfo(mxfdmux_tt *demuxer, struct mxfdmux_stream_info *stream_info, int32_t stream_num);

#ifdef __cplusplus
}
#endif

#endif // #if !defined (__DEMUX_MXF_API_INCLUDED__)

