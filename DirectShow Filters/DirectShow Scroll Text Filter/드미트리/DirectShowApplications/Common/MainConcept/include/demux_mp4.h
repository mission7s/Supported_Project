/* ----------------------------------------------------------------------------
 * File: demux_mp4.h
 *
 * Desc: MP4 Demuxer API declaration
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */

#if !defined (__DEMUX_MP4_API_INCLUDED__)
#define __DEMUX_MP4_API_INCLUDED__

#include "mctypes.h"
#include "mcdefs.h"
#include "bufstrm.h"
#include "mcapiext.h"
#include "mcmediatypes.h"


// called to seek in the source file in splitter mode
// position - file position to seek to
// return 0 if OK, 1 if fault
typedef int32_t (*mp4_splitter_seek_callback)(void* split_app_ptr, int64_t position);

// called to read data in splitter file mode
// read bufferSize bytes from file into buffer
// return number of bytes read, 0 if fault
typedef int32_t (*mp4_splitter_read_callback)(void* split_app_ptr, uint8_t *buffer, int32_t bufferSize);


// external i/o function prototypes
//
// NOTE: these are depreciated, the mp4dmux_settings.p_external_io should be used instead
//
// note: if these are used, the mpgdmux_settings.file_length field MUST be filled in
//       with the correct file size by the app
// called to open a file
// and the return value will be passed back to the seek, read and close functions
// ext_app_ptr - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileName - if a filename was passed to mpgdmux, it is returned here
// return the file handle as a long or -1 if an error occurs
typedef long (*mp4_external_open_callback)(void *ext_app_ptr, char *fileName);
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)
typedef long (*mp4_external_open_callbackW)(void *ext_app_ptr, wchar_t *fileName);
#else
typedef long (*mp4_external_open_callbackW)(void *ext_app_ptr, uint16_t *fileName);
#endif

// called to seek in a file
// ext_app_ptr - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileHandle - a file handle returned by the fn_external_open_callback function
// position - the position to seek to
// return 0 if Ok, 1 if an error occurs
typedef int (*mp4_external_seek_callback)(void *ext_app_ptr, long fileHandle, int64_t position);

// called to read from a file
// appData - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileHandle - a file handle returned by the fn_external_open_callback function
// buffer - a buffer for the data
// bufferSize - the number of bytes to read
// return the number of bytes actually read or 0 if an error occurs
typedef int (*mp4_external_read_callback)(void *ext_app_ptr, long fileHandle, uint8_t *buffer, int bufferSize);

// called to close a file
// appData - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
// fileHandle - a file handle returned by the fn_external_open_callback function
typedef void (*mp4_external_close_callback)(void *ext_app_ptr, long fileHandle);


// demuxer instance
typedef struct mp4_demuxer mp4dmux_tt;


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

struct mp4dmux_settings
{
    // splitter usage
    int32_t splitter_mode;
    mp4_splitter_seek_callback splitter_seek_callback;
    mp4_splitter_read_callback splitter_read_callback;
    void *split_app_ptr;

    // external IO stuff
    int32_t use_external_io;
    mp4_external_open_callback external_open_callback;
    mp4_external_open_callbackW external_open_callbackW;
    mp4_external_seek_callback external_seek_callback;
    mp4_external_read_callback external_read_callback;
    mp4_external_close_callback external_close_callback;
    void *ext_app_ptr;

    int64_t file_length;

    uint8_t stop_parsing_after_mdat;
    int32_t initial_buffer_size;

    mc_external_io_t *p_external_io;            // if non NULL and use_external_io = 1, this will be used instead of the above

    uint8_t reserved[55];
};


struct mp4dmux_parser_settings
{
    int32_t requested_buffer_size;
    uint8_t pull_mode;

    uint8_t add_adts_headers;
    uint8_t annexb_output;
    uint8_t use_field_rate;
    uint8_t detect_frames_types;
    uint8_t add_amr_header;
	uint8_t format_pcm_output_flag;

    uint8_t reserved[62];
};


typedef struct mp4dmux_stream_format_s
{
    uint32_t ID;                            // ID of the stream

    mc_stream_format_t format;              // description of the stream

    int32_t ES_info_length;                 // length of the descriptors below
    uint8_t *descriptors;

    uint64_t sample_count;                  // number of video frames for a video stream
                                            // number of audio frames for compressed audio streams
                                            // number of chunks for TWOS audio
    uint32_t samples_per_frame;             // number of audio samples in 1 sample_count above
    double duration;                        // in seconds

    int32_t raw_decoder_config_len;         // decoder config len
    uint8_t *raw_decoder_config;            // decoder config from container

    uint8_t reserved[56];

} mp4dmux_stream_format_tt;


struct mp4dmux_file_info
{
    int32_t stream_count;                    // number of elementary streams in this file
    double duration;                         // in seconds
    int32_t file_type;
    int64_t file_size;

    int32_t file_info_length;                // length of the descriptors below
    uint8_t *descriptors;

    uint8_t reserved[64];
};


struct mp4dmux_stream_settings
{
    int32_t stream_num;
    bufstream_tt *bs;

    uint8_t reserved[64];
};


struct mp4dmux_seek_info
{
    int32_t parser_num;
    int32_t stream_num;
    int64_t seek_sample;

    uint32_t ref_do;
    uint32_t ref_co;
    int64_t ref_PTS;

    uint32_t seek_do;
    uint32_t seek_co;
    int64_t seek_PTS;

    uint8_t return_exact_sample;
                                                // these do not change the file position, the merely return
                                                // the appropriate time
    uint8_t seek_next_key_frame;                // return the time of the next key frame based on seek_sample
    uint8_t seek_prev_key_frame;                // return the time of the previous key frame based on seek_sample

    double seek_start_time;
    double seek_stop_time;

    uint8_t reserved[45];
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
//    set - a pointer to an mp4dmux_settings structure
//
// outputs:
//    none
//
//  return:
//    a pointer to a demuxer instance if successful, else NULL

mp4dmux_tt * MC_EXPORT_API mp4DemuxNew(void *(MC_EXPORT_API *get_rc_ex)(void *rc_app_ptr, const char* name), void *rc_app_ptr, struct mp4dmux_settings *set);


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

void MC_EXPORT_API mp4DemuxFree(mp4dmux_tt *demuxer);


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

int32_t MC_EXPORT_API mp4DemuxOpen(mp4dmux_tt *demuxer, void *reserved, char *filename);

// unicode version
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)

int32_t MC_EXPORT_API mp4DemuxOpenW(mp4dmux_tt *demuxer, void *reserved, wchar_t *filename);

#else

// this version will currently return an error!
int32_t MC_EXPORT_API mp4DemuxOpenW(mp4dmux_tt *demuxer, void *reserved, uint16_t *filename);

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

void MC_EXPORT_API mp4DemuxClose(mp4dmux_tt *demuxer);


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

int32_t MC_EXPORT_API mp4DemuxGetFileInfo(mp4dmux_tt *demuxer, struct mp4dmux_file_info *file_info);


// call to get a description of a stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    stream_info - a pointer to a mp4dmux_stream_format_tt
//    stream_num - a zero-based stream number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp4DemuxGetStreamFormat(mp4dmux_tt *demuxer, mp4dmux_stream_format_tt *stream_format, int32_t stream_num);


// call to create and initialize a parser instance
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mp4dmux_parser_settings structure
//
// outputs:
//    none
//
//  return:
//    a non-zero parser number if successful, else 0

int32_t MC_EXPORT_API mp4DemuxNewParser(mp4dmux_tt *demuxer,struct  mp4dmux_parser_settings *set);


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

void MC_EXPORT_API mp4DemuxFreeParser(mp4dmux_tt *demuxer, int32_t parser_num);


// call to add an output bufstream for the specified stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mp4dmux_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp4DemuxAddStream(mp4dmux_tt *demuxer, int32_t parser_num, struct mp4dmux_stream_settings *set);


// call to remove an output bufstream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mp4dmux_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp4DemuxRemoveStream(mp4dmux_tt *demuxer, int32_t parser_num, struct mp4dmux_stream_settings *set);


// call to seek to the specified time
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    info - a pointer to a mp4dmux_seek_info structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, 2 if EOF, 1 if an error occurs

int32_t MC_EXPORT_API mp4DemuxSeek(mp4dmux_tt *demuxer,struct  mp4dmux_seek_info *info);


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
//    -1 if an error occurs,
//       0 if EOF
//     else the number of bytes consumed from the source

int32_t MC_EXPORT_API mp4DemuxPush(mp4dmux_tt *demuxer, int32_t parser_num);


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

int32_t MC_EXPORT_API mp4DemuxWakeParser(mp4dmux_tt *demuxer, int32_t parser_num);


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

int32_t MC_EXPORT_API mp4DemuxSleepParser(mp4dmux_tt *demuxer, int32_t parser_num);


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

int32_t MC_EXPORT_API mp4DemuxUpdateFilesize(mp4dmux_tt *demuxer, int32_t parser_num, int64_t file_size);


// call to have the parser perform a seek before the next read
// and optionally update the internal app_data ptr
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    split_app_ptr - can be used to updated the split_app_ptr from the mp4dmux_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp4DemuxSetFirstSplitRead(mp4dmux_tt *demuxer, int32_t parser_num, void *split_app_ptr);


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

APIEXTFUNC MC_EXPORT_API mp4DemuxGetAPIExt(uint32_t func);


#ifdef __cplusplus
}
#endif




// depreciated items

// use the enums in mcmediatypes.h instead
#define MP4DMUX_MPEG4_VIDEO              0x01    // MPEG-4 video
#define MP4DMUX_H263_VIDEO               0x02    // h.263 video
#define MP4DMUX_H264_VIDEO               0x03    // h.264 video
#define MP4DMUX_H264_ANNEXB_VIDEO        0x04    // h.264 Annex B video
#define MP4DMUX_DV100_VIDEO              0x05    // DV100 video
#define MP4DMUX_JP2C_VIDEO               0x06    // JP2C video
#define MP4DMUX_MPEG2_VIDEO              0x07    // 13818-2 video
#define MP4DMUX_DVH6_VIDEO               0x08    // DVCPRO-HD 1080/60i
#define MP4DMUX_DVH5_VIDEO               0x09    // DVCPRO-HD 1080/50i
#define MP4DMUX_DVC_VIDEO                0x0A    // DVC
#define MP4DMUX_DVCPAL_VIDEO             0x0B    // DVC PAL
#define MP4DMUX_DVC50_VIDEO              0x0C    // DVCPRO-50
#define MP4DMUX_VC3_VIDEO                0x0D    // DNxHD
#define MP4DMUX_DVC50PAL_VIDEO           0x0E    // DVCPRO-50 PAL
#define MP4DMUX_DVH3_VIDEO               0x0F    // DVCPRO-HD 1080/24p/30p
#define MP4DMUX_DVHP_VIDEO               0x10    // DVCPRO-HD 720/24p/30p
#define MP4DMUX_DVHQ_VIDEO               0x11    // DVCPRO-HD 720/25p/50p
#define MP4DMUX_DVPP_VIDEO               0x12    // DVCPRO PAL

#define MP4DMUX_AAC_AUDIO                0x21    // AAC audio
#define MP4DMUX_AMR_AUDIO                0x22    // AMR audio
#define MP4DMUX_MP3_AUDIO                0x23    // MP3 audio
#define MP4DMUX_TWOS_AUDIO               0x24    // TWOS LPCM audio
#define MP4DMUX_QT_PCM_AUDIO             0x25    // QuickTime PCM audio
#define MP4DMUX_AC3_AUDIO                0x26    // AC3 audio

#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

// use mp4dmux_stream_format_tt instead
struct mp4dmux_stream_info
{
    int32_t sdk_stream_type;
    uint32_t ID;
    int32_t ES_info_length;
    uint8_t *descriptors;
    uint8_t twos_sample_size;
    uint32_t twos_sample_rate;
    uint8_t twos_channels;
    uint32_t avg_time_per_frame;
    uint64_t sample_count;
    double duration;
    uint8_t sample_size;
    uint32_t sample_rate;
    uint8_t channels;
    uint32_t avg_bytes_per_sec;
    uint32_t samples_per_frame;
    uint32_t width;
    uint32_t height;
    uint32_t avg_bitrate;
    uint32_t decoder_config_length;
    uint8_t *decoder_config;
    uint8_t reserved[7];
};

#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif

// use mp4DemuxGetStreamFormat instead
int32_t MC_EXPORT_API mp4DemuxGetStreamInfo(mp4dmux_tt *demuxer, struct mp4dmux_stream_info *stream_info, int32_t stream_num);

#ifdef __cplusplus
}
#endif



#endif // #if !defined (__DEMUX_MP4_API_INCLUDED__)

