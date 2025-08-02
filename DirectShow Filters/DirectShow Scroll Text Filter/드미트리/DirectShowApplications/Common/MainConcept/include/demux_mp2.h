/* ----------------------------------------------------------------------------
 * File: demux_mp2.h
 *
 * Desc: MPEG Demuxer API
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__DEMUX_MP2_API_INCLUDED__)
#define __DEMUX_MP2_API_INCLUDED__

#include "mctypes.h"
#include "mcdefs.h"
#include "mcapiext.h"
#include "bufstrm.h"
#include "mcmediatypes.h"


//////////////////////////////////////////////////////////////////////////////////
//
// new mp2DemuxXXX API, the old mpegDemuxXXX API follows the new
//
//////////////////////////////////////////////////////////////////////////////////


// find stream options
#define MP2DMUX_FIND_NONE               0       // do the default search (all streams within the MB limit)
#define MP2DMUX_FIND_VIDEO              1       // stop looking after 1 video stream is found
#define MP2DMUX_FIND_AUDIO              2       // stop looking after 1 audio stream is found
#define MP2DMUX_FIND_VIDAUD             3       // stop looking after 1 video and 1 audio are found
#define MP2DMUX_FIND_SUBPIC             4       // stop looking after 1 subpic stream is found
#define MP2DMUX_FIND_VIDAUDSP           7       // stop looking after 1 video, 1 audio and 1 subpic are found
#define MP2DMUX_FIND_ALL                8       // do not stop looking until the MB limit is reached

// file info flags
#define MP2DMUX_FILE_AC3_TIMECODE       0x01
#define MP2DMUX_FILE_HAS_INDEX          0x02

// index info flags
#define MP2DMUX_SEQ_FLAG                0x01    // Sequence hdr present
#define MP2DMUX_GOP_FLAG                0x02    // GOP hdr present
#define MP2DMUX_IDR_FLAG                0x04    // h264 IDR flag
#define MP2DMUX_RFF_FLAG                0x08    // repeat first field flag
#define MP2DMUX_TFF_FLAG                0x10    // top field first flag
#define MP2DMUX_PROG_FLAG               0x20    // progressive frame flag if known
#define MP2DMUX_INTERLACED_FLAG         0x40    // interlaced frame flag if known
#define MP2DMUX_DISCON_FLAG             0x80    // a time discontinuity occurs in this AU


// external i/o function prototypes
//
// NOTE: these are depreciated, the mp2dmux_settings_t.p_external_io should be used instead
//
// note: if these are used, the mp2dmux_settings_t.file_length field MUST be filled in
//       with the correct file size by the app

// called to open a file
// the return value will be passed back to the seek, read and close functions
//
//   ext_app_ptr - the ext_app_ptr field in the mp2dmux_settings_t structure is passed back here
//   fileName - if a filename was passed to the demuxer, it is returned here
//
//   return a representation of the file handle or NULL if an error occurs
//   this does not have to be the actual file handle, any value the app
//   desires to represent the file handle can be used
typedef long (*mp2_external_open_callback)(void *ext_app_ptr, char *fileName);

#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)
typedef long (*mp2_external_open_callbackW)(void *ext_app_ptr, wchar_t *fileName);
#else
typedef long (*mp2_external_open_callbackW)(void *ext_app_ptr, uint16_t *fileName);
#endif

// called to seek in a file
//
//   ext_app_ptr - the ext_app_ptr field in the mp2dmux_settings_t structure is passed back here
//   fileHandle - a file handle returned by the external open callback function
//   position - the position to seek to
//   return 0 if Ok, 1 if an error occurs
typedef int32_t (*mp2_external_seek_callback)(void *ext_app_ptr, long fileHandle, int64_t position);

// called to read from a file
//
//   ext_app_ptr - the ext_app_ptr field in the mp2dmux_settings_t structure is passed back here
//   fileHandle - a file handle returned by the external open callback function
//   buffer - a buffer for the data
//   bufferSize - the number of bytes to read
//   return the number of bytes actually read or 0 if an error occurs
typedef int32_t (*mp2_external_read_callback)(void *ext_app_ptr, long fileHandle, uint8_t *buffer, int32_t bufferSize);

// called to close a file
//
//   ext_app_ptr - the ext_app_ptr field in the mp2dmux_settings_t structure is passed back here
//   fileHandle - a file handle returned by the external open callback function
typedef void (*mp2_external_close_callback)(void *ext_app_ptr, long fileHandle);


// called when DVD PCI packet is received
//
//   parser_app_ptr - the parser_app_ptr field in the mp2dmux_parser_settings_t structure is passed back here
//   buf - a pointer to the PCI data
//   buf_len - the number of bytes in buf
typedef void (*mp2_dvd_PCI_callback)(void *parser_app_ptr, void *buf, int32_t buf_len);


// called when DVD DSI packet is received
//
//   parser_app_ptr - the parser_app_ptr field in the mp2dmux_parser_settings_t structure is passed back here
//   buf - a pointer to the DSI data
//   buf_len - the number of bytes in buf
typedef void (*mp2_dvd_DSI_callback)(void *parser_app_ptr, void *buf, int32_t buf_len);


// PSI callback definition
//
//   PSI_app_ptr - the PSI_app_ptr field in the mp2dmux_PSI_callback_settings_t structure is passed back here
//   buf - a pointer to the data
//   buf_len - the number of bytes in buf
typedef void (*mp2_PSI_callback)(void *PSI_app_ptr, void *buf, int32_t buf_len);


// demuxer instance
typedef struct mp2_demuxer mp2dmux_tt;


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

// information about a stream
typedef struct mp2dmux_stream_format_s
{
    uint8_t stream_type;                        // stream_type from PMT or PSM
    int32_t elementary_PID;                     // transport streams only
    uint8_t ID;                                 // elementary stream ID, program/PVA stream only
    uint8_t sub_ID;                             // sub stream ID, DVD only

    int32_t ES_info_length;                     // length of the descriptors below
    uint8_t *descriptors;                       // elementary stream descriptors present in PMT or PSM

    uint8_t PES_scrambled;                      // the value of the PES_scrambling_control field of the
                                                // PES header, MPEG-2 transport/program streams only
                                                // a non-zero value indicates the PES packet is scrambled (encrypted)

    uint8_t ts_scrambled;                       // the value of the transport_scrambling_control field
                                                // of the transport packet, transport streams only
                                                // a non-zero value indicates the transport payload
                                                // is scrambled (encrypted)

    mc_stream_format_t format;                  // describes the stream

    int64_t first_pts;                          // the first pts of the stream in 27MHz units
    int64_t duration;                           // the duration of the stream in 27MHz units

    uint8_t contains_stills;                    // the video stream contains still frames

    uint8_t reserved[63];

} mp2dmux_stream_format_t;


// information about a program (title)
typedef struct mp2dmux_program_info_s
{
    int32_t program_number;                     // program number
    int32_t PID;                                // network PID if program_number is 0, else program map PID, transport stream only
    int32_t PCR_PID;                            // transport stream only
    int32_t stream_count;                       // number of elementary streams in this program
    int32_t dvd_num_angles;                     // number of angles in a VTS title, only used for .IFO files
    int32_t dvd_lu_num;                         // depreciated, use title number

    uint8_t section_syntax_indicator;           // from the PMT
    uint8_t private_indicator;                  // from the PMT for program number 0

    int32_t program_info_length;                // length of the descriptors below
    uint8_t *descriptors;                       // program descriptors present in PMT or PSM

    int64_t duration;                           // the duration of the program in in 27MHz units

    uint8_t reserved[64];

} mp2dmux_program_info_t;


// information about the file
typedef struct mp2dmux_file_info_s
{
    int32_t program_count;                      // number of programs (titles) in the file
    int32_t system_stream_flag;                 // one of the STREAM_xxx defines in mcdefs.h
    int64_t file_size;                          // total size of the input file(s)

    int32_t transport_stream_id;                // transport_stream_id from the PAT

    int32_t ts_packet_size;                     // size of transport stream packets, usually 188
    uint32_t flags;                             // one of the MP2DMUX_FILE_* flags

    uint8_t reserved[64];

} mp2dmux_file_info_t;


// information about an index entry
typedef struct mp2dmux_index_info_s
{
    int64_t file_pos;                           // index file position
    int64_t PTS;                                // index PTS in 27MHz units
    int64_t DTS;                                // depreciated, not used!
    uint8_t pic_type;                           // picture type (I = 1, P = 2, B = 3)
    int16_t temp_ref;                           // temporal reference
    uint8_t flags;                              // flags

} mp2dmux_index_info_t;


// demuxer settings
typedef struct mp2dmux_settings_s
{
    int32_t find_stream_limit;                  // number of megabytes of the input file to search for elementary streams, a
                                                // value of 0 means use the default built into the demuxer

    int32_t find_stream_options;                // one of the MP2DMUX_FIND_xxx defines above

    // external IO stuff
    int32_t use_external_io;                    // set to 1 to enable external I/O
    mp2_external_open_callback   external_open_callback;
    mp2_external_open_callbackW  external_open_callbackW;
    mp2_external_seek_callback   external_seek_callback;
    mp2_external_read_callback   external_read_callback;
    mp2_external_close_callback  external_close_callback;
    void *ext_app_ptr;                          // user pointer returned in the callbacks
    int64_t file_length;                        // the length of the input file

    uint8_t use_all_frames_flag;                // use all frames/samples in the file
    uint8_t info_only_flag;                     // if set to 1, only determine the streams
                                                // present, do not determine the durations
    uint8_t user_no_seeking_flag;               // set to true if the duration and seeking (except to frame/sample 0) is not required
                                                // use this if you just want to play file from the start, opening files is quicker
                                                // and problem files may be opened that cannot be opened in normal mode.
                                                // the duration for all streams will be 0 and the seek functions will return
                                                // an error if the seek position is not 0
    uint8_t fixed_frame_size_flag;              // inform the demuxer the input video elementary stream is D10 type video
                                                // used if the GOP timecodes in the stream are all zeros
    uint8_t index_mode_required_action;         // this flag specifies the action to take if the demuxer requires index mode
                                                // to open a file and index_mode_flag = 0:
                                                // 0 = use index mode to open the file
                                                // 1 = return an error
                                                // 2 = call the prompt_index_mode_ex get_rc_ex callback
                                                 
    uint8_t index_mode_flag;                    // open the file in index mode

    uint8_t additional_GOP_search;              // additional GOP's to search when determing pulldown

    // options when opening a DVD VMG/VTS IFO fileset
    int32_t dvd_get_vts_menu;                   // set to 0 to open the VTS contents
                                                // set to 1 to open the VTS menu

    // the next three fields are depreciated
    int32_t dvd_title_num;                      // use mp2dmux_stream_settings_t.program_idx to select the DVD title
    int32_t dvd_language;                       // use mp2dmux_stream_settings_t.program_idx to select the DVD language (LU number)
    int32_t dvd_angle;                          // use mp2dmux_seek_settings_t.dvd_angle to specify the DVD angle

    mc_external_io_t *p_external_io;            // if non NULL and use_external_io = 1, this will be used instead of the above

    uint8_t reserved[60];

} mp2dmux_settings_t;


// parser settings
typedef struct mp2dmux_parser_settings_s
{
    int32_t requested_buffer_size;              // the requested size of the file buffers in bytes

    mp2_dvd_PCI_callback   dvd_PCI_callback;    // callback for DVD PCI data
    mp2_dvd_DSI_callback   dvd_DSI_callback;    // callback for DVD DSI data
    void *parser_app_ptr;                       // user pointer passed back in the above callbacks

    uint8_t remove_headers_flag;                // remove AnnexB AVC headers or ADTS AAC headers
    uint8_t format_pcm_output_flag;             // output DVD LPCM and AES-3 302M audio as normal PCM samples
                                                // else output in native format

    uint8_t reserved[64];

} mp2dmux_parser_settings_t;


// stream settings
typedef struct mp2dmux_stream_settings_s
{
    int32_t program_idx;                        // the program idx of the desired stream (may not the same as the program number!)
    int32_t stream_idx;                         // the stream idx of the desired stream
    bufstream_tt *bs;                           // the output bufstream for the desired stream
    uint8_t pull_mode_flag;                     // if 1 the user will call auxinfo to get data, else mp2DemuxPush

    uint8_t reserved[64];

}mp2dmux_stream_settings_t;


// PSI callback settings
typedef struct mp2dmux_PSI_callback_settings_s
{
    int32_t parser_num;                         // the parser number for the callback
                                                // not used in streaming mode
    int32_t id;                                 // stream pid or id for the callback

    mp2_PSI_callback PSI_callback;              // pointer to a callback routine
    void *PSI_app_ptr;                          // user pointer passed back to the callback

    uint8_t reserved[64];

} mp2dmux_PSI_callback_settings_t;


// seek settings
typedef struct mp2dmux_seek_settings_s
{
    int32_t parser_num;                         // the parser number for the seek
    int32_t program_idx;                        // the program idx for the seek
    int32_t stream_idx;                         // the stream idx for the seek

    int64_t seek_time;                          // input/output, the time to seek to in 27Mhz units
                                                // as output it is the actual time of the target frame
    int64_t ref_time;                           // output, the resulting time in 27Mhz units
                                                // this is the time of the where the stream is positioned
                                                // usually the reference I frame

                                                // these do not change the file position, the merely return
                                                // the appropriate time
    uint8_t seek_next_key_frame;                // return the time of the next key frame based on seek_time
    uint8_t seek_prev_key_frame;                // return the time of the previous key frame base on seek_time

    uint8_t avc_seek_start_point;               // specify the method of reference frame seeking in AVC video
                                                //
                                                // 0 = seek to the nearest IDR frame before the target frame,
                                                // decode from IDR to target frame (default)
                                                //
                                                // 1 = seek to the nearest frame with I slices before the target
                                                // frame, decode from this frame to target frame
                                                //
                                                // other values indicate the number of frames before the target
                                                // frame where decoding is to start. The actual starting frame
                                                // will be the nearest frame with I slices before the value
                                                // specified.
                                                // 
                                                // For example, if avc_seek_start_point = 30 and a seek is performed to
                                                // frame 130, the demuxer will backup to frame 100 (130 - 30) to start decoding
                                                // until it reaches frame 130. If frame 100 does not contain any I slices
                                                // but frame 98 does, the decoding will actually start at frame 98 instead
                                                // of frame 100

    uint8_t dvd_angle;                           // 0 = no change, else 1 .. mp2dmux_program_info_s.dvd_num_angles for new angle

    uint8_t reserved[63];

} mp2dmux_seek_settings_t;


// streaming mode init settings
typedef struct mp2dmux_sm_init_settings_s
{
    bufstream_tt *input_bs;                     // the input bufstream to the demuxer

    uint8_t reserved[64];

}mp2dmux_sm_init_settings_t;


// streaming mode stream settings
typedef struct mp2dmux_sm_stream_settings_s
{
    bufstream_tt *bs;                           // the output bufstream for the desired stream

    int32_t program_idx;                        // the program idx of the desired stream (not the same as the program number!)
    int32_t stream_idx;                         // the stream idx of the desired stream

    uint8_t reserved[64];

} mp2dmux_sm_stream_settings_t;

#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif


// ------------------------------------  general functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
// call to create and initialize an demuxer instance
//
//  inputs:
//    get_rc_ex - a pointer to a get_rc_ex resource function
//    rc_app_ptr - an application supplied pointer that will be passed back with any get_rc calls
//    set - a pointer to an mp2dmux_settings_t structure
//
// outputs:
//    none
//
//  return:
//    a pointer to a demuxer instance if successful, else NULL

mp2dmux_tt * MC_EXPORT_API mp2DemuxNew(void *(MC_EXPORT_API *get_rc_ex)(void *rc_app_ptr, const char* name), void *rc_app_ptr, mp2dmux_settings_t *set);


//////////////////////////////////////////////////////////////////////////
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

void MC_EXPORT_API mp2DemuxFree(mp2dmux_tt *demuxer);


//////////////////////////////////////////////////////////////////////////
// call to get information about the input file or stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    file_info - a pointer to a mp2dmux_file_info_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxGetFileInfo(mp2dmux_tt *demuxer, mp2dmux_file_info_t *file_info);


//////////////////////////////////////////////////////////////////////////
// call to get information about the specified program
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    program_info - a pointer to a mp2dmux_program_info_t structure
//    program_idx - a zero-based program index number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxGetProgramInfo(mp2dmux_tt *demuxer, mp2dmux_program_info_t *program_info, int32_t program_idx);


//////////////////////////////////////////////////////////////////////////
// call to get format information about the specified stream in the specified program
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    stream_info - a pointer to a mp2dmux_stream_format_t structure
//    program_idx - a zero-based program index number
//    stream_idx - a zero-based stream index number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxGetStreamFormat(mp2dmux_tt *demuxer, mp2dmux_stream_format_t *stream_format, int32_t program_idx, int32_t stream_idx);


//////////////////////////////////////////////////////////////////////////
// call to add a PSI callback
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to an mp2dmux_PSI_callback_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxAddPSICallback(mp2dmux_tt *demuxer, mp2dmux_PSI_callback_settings_t *set);


//////////////////////////////////////////////////////////////////////////
// call to remove a PSI callback
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to an mp2dmux_PSI_callback_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxRemovePSICallback(mp2dmux_tt *demuxer, mp2dmux_PSI_callback_settings_t *set);


//////////////////////////////////////////////////////////////////////////
// call to get state information
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    info - a pointer to an mc_state_info_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxGetStateInfo(mp2dmux_tt *demuxer, mc_state_info_t *info);



// ---------------------------------  file mode functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
// call to open a file for demuxing
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    idx_bs - a pointer to an index bufstream to use when opening the file, can be NULL
//    filename - a pointer to a filename to open
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxOpen(mp2dmux_tt *demuxer, bufstream_tt *idx_bs, char *filename);

// unicode version
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

int32_t MC_EXPORT_API mp2DemuxOpenW(mp2dmux_tt *demuxer, bufstream_tt *idx_bs, wchar_t *filename);

#else // !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

// this version will currently return an error!
int32_t MC_EXPORT_API mp2DemuxOpenW(mp2dmux_tt *demuxer, bufstream_tt *idx_bs, uint16_t *filename);

#endif // !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)


//////////////////////////////////////////////////////////////////////////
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

void MC_EXPORT_API mp2DemuxClose(mp2dmux_tt *demuxer);


//////////////////////////////////////////////////////////////////////////
// call to create and initialize a parser instance
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mp2dmux_parser_settings_t structure
//
// outputs:
//    none
//
//  return:
//    a non-zero parser number if successful, else 0

int32_t MC_EXPORT_API mp2DemuxNewParser(mp2dmux_tt *demuxer, mp2dmux_parser_settings_t *set);


//////////////////////////////////////////////////////////////////////////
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

void MC_EXPORT_API mp2DemuxFreeParser(mp2dmux_tt *demuxer, int32_t parser_num);


//////////////////////////////////////////////////////////////////////////
// call to add an output bufstream for the specified stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mp2dmux_stream_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxAddStream(mp2dmux_tt *demuxer, int32_t parser_num, mp2dmux_stream_settings_t *set);


//////////////////////////////////////////////////////////////////////////
// call to remove an output bufstream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mp2dmux_stream_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxRemoveStream(mp2dmux_tt *demuxer, int32_t parser_num, mp2dmux_stream_settings_t *set);


//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mp2DemuxSeekPos(mp2dmux_tt *demuxer, int32_t parser_num, int64_t file_pos);


//////////////////////////////////////////////////////////////////////////
// call to seek to the specified time
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    seek_info - a pointer to a mp2dmux_seek_info_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, 2 if EOF, 1 if an error occurs

int32_t MC_EXPORT_API mp2DemuxSeekTime(mp2dmux_tt *demuxer, mp2dmux_seek_settings_t *set);


//////////////////////////////////////////////////////////////////////////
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
//    non-zero if successful, the number of bytes consumed
//    0 if EOF
//    -1 if an error occurs

int32_t MC_EXPORT_API mp2DemuxPush(mp2dmux_tt *demuxer, int32_t parser_num);


//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mp2DemuxWakeParser(mp2dmux_tt *demuxer, int32_t parser_num);


//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mp2DemuxSleepParser(mp2dmux_tt *demuxer, int32_t parser_num);


//////////////////////////////////////////////////////////////////////////
// call to have the file size updated if it is getting bigger
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    file_size - the new file size if external i/o mode, else unused
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxUpdateFilesize(mp2dmux_tt *demuxer, int32_t parser_num, int64_t file_size);




// ------------------------------  streaming mode functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
// call to initialize for streaming demuxing
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mp2dmux_sm_init_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxStreamModeInit(mp2dmux_tt *demuxer, mp2dmux_sm_init_settings_t *set);


//////////////////////////////////////////////////////////////////////////
// call to add a stream for streaming demuxing
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mp2dmux_sm_stream_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxStreamModeAddStream(mp2dmux_tt *demuxer, mp2dmux_sm_stream_settings_t *set);


//////////////////////////////////////////////////////////////////////////
// call to finish a streaming demuxing session
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    abort - set to 1 to abort demuxing or 0 to finish normally
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxStreamModeDone(mp2dmux_tt *demuxer, int32_t abort);


// ------------------------------  index functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
// call to create an index of the input stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    get_pic_info - 1 = get picture type and temp ref (mpeg and h264 video only)
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxCreateIndex(mp2dmux_tt *demuxer, int32_t get_pic_info);


//////////////////////////////////////////////////////////////////////////
// call to save an index
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    idx_bs - a pointer to a bufstream to receive the index
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxSaveIndex(mp2dmux_tt *demuxer, bufstream_tt *idx_bs);


//////////////////////////////////////////////////////////////////////////
// call to get the number of index entries for a stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    program_idx - program index
//    stream_idx - stream index
//
// outputs:
//    none
//
//  return:
//    number of entries if successful, else zero

int32_t MC_EXPORT_API mp2DemuxGetIndexCount(mp2dmux_tt *demuxer, int32_t program_idx, int32_t stream_idx);


//////////////////////////////////////////////////////////////////////////
// call to get an index entry for a stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    program_idx - program index
//    stream_idx - stream index
//    info - a pointer to a mpgdmux_index_info_t to receive the index info
//    idx - index entry to get
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mp2DemuxGetIndexEntry(mp2dmux_tt *demuxer, int32_t program_idx, int32_t stream_idx, mp2dmux_index_info_t *info, uint32_t idx);


//////////////////////////////////////////////////////////////////////////
// call to free a created index
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mp2DemuxFreeIndex(mp2dmux_tt *demuxer);


//////////////////////////////////////////////////////////////////////////
// call to get extended API function
//
//  inputs: 
//    func - function ID
//
//  return: 
//    function pointer or NULL

APIEXTFUNC MC_EXPORT_API mp2DemuxGetAPIExt(uint32_t func);

#ifdef __cplusplus
}
#endif




/////////////////////////////////////////////////////////////////////////////////////////
//
// old mpegDemuxXXX API, this will eventually be depreciated in favor of the above API
//
/////////////////////////////////////////////////////////////////////////////////////////


// find stream options
#define MPGDMUX_FIND_NONE               0       // do the default search (all streams within the MB limit)
#define MPGDMUX_FIND_VIDEO              1       // stop looking after 1 video stream is found
#define MPGDMUX_FIND_AUDIO              2       // stop looking after 1 audio stream is found
#define MPGDMUX_FIND_VIDAUD             3       // stop looking after 1 video and 1 audio are found
#define MPGDMUX_FIND_SUBPIC             4       // stop looking after 1 subpic stream is found
#define MPGDMUX_FIND_VIDAUDSP           7       // stop looking after 1 video, 1 audio and 1 subpic are found
#define MPGDMUX_FIND_ALL                8       // do not stop looking until the MB limit is reached

// ISO/IEC 13818-1 stream_type defines
#define STREAM_TYPE_MPEG1_VIDEO         0x01    // ISO/IEC 11172-2 Video
#define STREAM_TYPE_MPEG2_CP_VIDEO      0x02    // ITU-T Rec. H.262 | ISO/IEC 13818-2 Video or ISO/IEC 11172-2 constrained parameter video stream
#define STREAM_TYPE_MPEG1_AUDIO         0x03    // ISO/IEC 11172-3 Audio
#define STREAM_TYPE_MPEG2_AUDIO         0x04    // ISO/IEC 13818-3 Audio
#define STREAM_TYPE_PRIVATE_SECTIONS    0x05    // ITU-T Rec. H.222.0 | ISO/IEC 13818-1 private_sections
#define STREAM_TYPE_PRIVATE_DATA        0x06    // ITU-T Rec. H.222.0 | ISO/IEC 13818-1 PES packets containing private data
#define STREAM_TYPE_MHEG                0x07    // ISO/IEC 13522 MHEG
#define STREAM_TYPE_DSM_CC              0x08    // ITU-T Rec. H.222.0 | ISO/IEC 13818-1 Annex A DSM CC
#define STREAM_TYPE_H2221               0x09    // ITU-T Rec. H.222.1
#define STREAM_TYPE_TYPEA               0x0A    // ISO/IEC 13818-6 type A
#define STREAM_TYPE_TYPEB               0x0B    // ISO/IEC 13818-6 type B
#define STREAM_TYPE_TYPEC               0x0C    // ISO/IEC 13818-6 type C
#define STREAM_TYPE_TYPED               0x0D    // ISO/IEC 13818-6 type D
#define STREAM_TYPE_AUX                 0x0E    // ITU-T Rec. H.222.0 | ISO/IEC 13818-1 auxiliary
#define STREAM_TYPE_MPEG2_AAC           0x0F    // ISO/IEC 13818-7 Audio with ADTS transport syntax
#define STREAM_TYPE_MPEG4_VISUAL        0x10    // ISO/IEC 14496-2 Visual
#define STREAM_TYPE_MPEG4_AAC           0x11    // ISO/IEC 14496-3 Audio with the LATM transport syntax as defined in ISO/IEC 14496-3 / AMD 1
#define STREAM_TYPE_FLEXMUX_PES         0x12    // ISO/IEC 14496-1 SL-packetized stream or FlexMux stream carried in PES packets
#define STREAM_TYPE_FLEXMUX_SECTIONS    0x13    // ISO/IEC 14496-1 SL-packetized stream or FlexMux stream carried in ISO/IEC14496_sections.
#define STREAM_TYPE_SDP                 0x14    // ISO/IEC 13818-6 Synchronized Download Protocol
#define STREAM_TYPE_METADATA_PES        0x15    // Metadata carried in PES packets
#define STREAM_TYPE_METADATA_SECTIONS   0x16    // Metadata carried in metadata_sections
#define STREAM_TYPE_DATA_CAROUSEL       0x17    // Metadata carried in ISO/IEC 13818-6 Data Carousel
#define STREAM_TYPE_OBJECT_CAROUSEL     0x18    // Metadata carried in ISO/IEC 13818-6 Object Carousel
#define STREAM_TYPE_METADATA_SDP        0x19    // Metadata carried in ISO/IEC 13818-6 Synchronized Download Protocol
#define STREAM_TYPE_MPEG2_IPMP          0x1A    // IPMP stream (defined in ISO/IEC 13818-11, MPEG-2 IPMP)
#define STREAM_TYPE_AVC                 0x1B    // AVC video stream as defined in ITU-T Rec. H.264 | ISO/IEC 14496-10 Video
#define STREAM_TYPE_IPMP                0x7F    // IPMP stream

// defines from other formats
#define STREAM_TYPE_DIGICIPHER_II       0x80    // same as ITU-T Rec. H.262 | ISO/IEC 13818-2 Video
#define STREAM_TYPE_HDMV_LPCM           0x80    // HDMV LPCM, Blu-Ray/AVCHD
#define STREAM_TYPE_AC3                 0x81    // Dolby Digital, ATSC, Blu-Ray/AVCHD primary audio
#define STREAM_TYPE_DTS                 0x82    // DTS for Blu-Ray primary audio
#define STREAM_TYPE_DOLBY_LOSSLESS      0x83    // Dolby Lossless for Blu-Ray primary audio
#define STREAM_TYPE_DD_PLUS             0x84    // Dolby Digital Plus for Blu-Ray primary audio
#define STREAM_TYPE_DTS_HD              0x85    // DTS-HD for Blu-Ray primary audio
#define STREAM_TYPE_DTS_HD_XLL          0x86    // DTS-HD XLL for Blu-Ray primary audio
#define STREAM_TYPE_ATSC_DD_PLUS        0x87    // Dolby Digital Plus, ATSC
#define STREAM_TYPE_PRE_GRAPHICS        0x90    // Blu-Ray presentation graphics
#define STREAM_TYPE_INT_GRAPHICS        0x91    // Blu-Ray interactive graphics
#define STREAM_TYPE_TXT_SUBTITLE        0x92    // Blu-Ray text subtitle
#define STREAM_TYPE_DD_PLUS_SEC         0xA1    // Dolby Digital Plus for Blu-Ray secondary audio
#define STREAM_TYPE_DTS_HD_LBR_SEC      0xA2    // DTS-HD LBR for Blu-Ray secondary audio
#define STREAM_TYPE_VC1                 0xEA    // VC1 video for ATSC and Blu-Ray

// sdk_stream_type defines, general stream types reported
#define MPGDMUX_UNKNOWN                 0x00    // unknown type to this SDK
#define MPGDMUX_MPEG_VIDEO              0x01    // MPEG or H.264 video
#define MPGDMUX_MPEG_AUDIO              0x02    // MPEG audio including AAC
#define MPGDMUX_AC3_AUDIO               0x03    // AC3 audio
#define MPGDMUX_AES_302M_AUDIO          0x05    // AES 302M PCM audio
#define MPGDMUX_DVD_LPCM_AUDIO          0x04    // LPCM audio, DVD style
#define MPGDMUX_DTS_AUDIO               0x06    // DTS audio
#define MPGDMUX_SDDS_AUDIO              0x07    // SDDS audio
#define MPGDMUX_DVD_SUBPIC              0x08    // DVD style subpic
#define MPGDMUX_HDMV_LPCM_AUDIO         0x09    // HDMV LPCM audio
#define MPGDMUX_DVD_PCI                 0x0A    // DVD PCI
#define MPGDMUX_DVD_DSI                 0x0B    // DVD DSI
#define MPGDMUX_EAC3_AUDIO              0x0C    // Enhanced AC3 audio
#define MPGDMUX_VC1_VIDEO               0x0D    // VC1 video

// maximum number of programs handled by the demuxer
#define MPGDMUX_MAX_PROGRAMS            32
// maximum number of streams per program handled by the demuxer
#define MPGDMUX_MAX_STREAMS             64

// file info flags
#define MPGDMUX_FILE_AC3_TIMECODE       0x01

// index info flags
#define MPGDMUX_SEQ_FLAG                0x01    // Sequence hdr present
#define MPGDMUX_GOP_FLAG                0x02    // GOP hdr present
#define MPGDMUX_IDR_FLAG                0x04    // h264 IDR flag


// called to seek in the source file in splitter mode
// position - file position to seek to
// return 0 if OK, 1 if fault
typedef int (*mpg_splitter_seek_callback)(void* split_app_ptr, int64_t position);

// called to read data in splitter file mode
// read bufferSize bytes from file into buffer
// return number of bytes read, 0 if fault
typedef int (*mpg_splitter_read_callback)(void* split_app_ptr, uint8_t *buffer, int bufferSize);


// external i/o function prototypes
//
// note: if these are used, the mpgdmux_settings.file_length field MUST be filled in
//       with the correct file size by the app

// called to open a file
// the return value will be passed back to the seek, read and close functions
//
//   ext_app_ptr - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
//   fileName - if a filename was passed to mpgdmux, it is returned here
//   return the file handle as a long or -1 if an error occurs
#ifndef UNDER_CE
typedef long (*mpg_external_open_callback)(void *ext_app_ptr, char *fileName);
#else
typedef FILE* (*mpg_external_open_callback)(void *ext_app_ptr, char *fileName);
#endif
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)
    #ifndef UNDER_CE
typedef long (*mpg_external_open_callbackW)(void *ext_app_ptr, wchar_t *fileName);
    #else
typedef FILE* (*mpg_external_open_callbackW)(void *ext_app_ptr, wchar_t *fileName);
    #endif
#else
typedef long (*mpg_external_open_callbackW)(void *ext_app_ptr, uint16_t *fileName);
#endif

// called to seek in a file
//
//   ext_app_ptr - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
//   fileHandle - a file handle returned by the mpg_external_open_callback(W) function
//   position - the position to seek to
//   return 0 if Ok, 1 if an error occurs
#ifndef UNDER_CE
typedef int32_t (*mpg_external_seek_callback)(void *ext_app_ptr, long fileHandle, int64_t position);
#else
typedef int32_t (*mpg_external_seek_callback)(void *ext_app_ptr, FILE* pfile, int64_t position);
#endif

// called to read from a file
//
//   appData - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
//   fileHandle - a file handle returned by the mpg_external_open_callback(W) function
//   buffer - a buffer for the data
//   bufferSize - the number of bytes to read
//   return the number of bytes actually read or 0 if an error occurs
#ifndef UNDER_CE
    typedef int32_t (*mpg_external_read_callback)(void *ext_app_ptr, long fileHandle, uint8_t *buffer, int32_t bufferSize);
#else
    typedef int32_t (*mpg_external_read_callback)(void *ext_app_ptr, FILE* pfile, uint8_t *buffer, int32_t bufferSize);
#endif

// called to close a file
//
//   appData - the ext_app_ptr field in the mpgdmux_settings structure is passed back here
//   fileHandle - a file handle returned by the mpg_external_open_callback(W) function
#ifndef UNDER_CE
typedef void (*mpg_external_close_callback)(void *ext_app_ptr, long fileHandle);
#else
typedef void (*mpg_external_close_callback)(void *ext_app_ptr, FILE* pfile);
#endif


// called when DVD PCI chunk is received
//
//   parser_app_ptr - the parser_app_ptr field in the mpgdmux_parser_settings structure is passed back here
//   buf - a pointer to the PCI data
//   buf_len - the number of bytes in buf
typedef void (*mpg_dvd_PCI_callback)(void *parser_app_ptr, void *buf, int32_t buf_len);

// called when DVD DSI chunk is received
//
//   parser_app_ptr - the parser_app_ptr field in the mpgdmux_parser_settings structure is passed back here
//   buf - a pointer to the DSI data
//   buf_len - the number of bytes in buf
typedef void (*mpg_dvd_DSI_callback)(void *parser_app_ptr, void *buf, int32_t buf_len);


// demuxer instance
typedef struct mpeg_demuxer mpgdmux_tt;


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

struct mpgdmux_settings
{
    int32_t dvd_get_vts_menu;
    int32_t dvd_title_num;
    int32_t dvd_language;
    int32_t dvd_angle;
    int32_t find_stream_limit;
    int32_t find_stream_options;

    // splitter usage
    int32_t splitter_mode;
    mpg_splitter_seek_callback splitter_seek_callback;
    mpg_splitter_read_callback splitter_read_callback;
    void *split_app_ptr;

    // external IO stuff
    int32_t use_external_io;
    mpg_external_open_callback external_open_callback;
    mpg_external_open_callbackW external_open_callbackW;
    mpg_external_seek_callback external_seek_callback;
    mpg_external_read_callback external_read_callback;
    mpg_external_close_callback external_close_callback;
    void *ext_app_ptr;

    int64_t file_length;

    uint8_t reserved[64];
};


// file mode structures
struct mpgdmux_parser_settings
{
    int32_t requested_buffer_size;

    mpg_dvd_PCI_callback dvd_PCI_callback;
    mpg_dvd_DSI_callback dvd_DSI_callback;
    void *parser_app_ptr;

    uint8_t reserved[64];
};


struct mpgdmux_stream_info
{
    int32_t stream_type;               // stream_type from PMT or PSM
    int32_t sdk_stream_type;           // stream type using SDK defines
    int32_t elementary_PID;            // transport streams only
    uint8_t ID;                        // elementary stream ID, program/PVA stream only
    uint8_t sub_ID;                    // sub stream ID, DVD only
    int32_t ES_info_length;            // length of the descriptors below
    uint8_t *descriptors;              // elementary stream descriptors present in PMT or PSM

    uint8_t PES_scrambled;             // the value of the PES_scrambling_control field of the
                                       // PES header, MPEG-2 transport/program streams only
                                       // a non-zero value indicates the PES packet is scrambled (encrypted)

    uint8_t ts_scrambled;              // the value of the transport_scrambling_control field
                                       // of the transport packet, transport streams only
                                       // a non-zero value indicates the transport payload
                                       // is scrambled (encrypted)
    uint8_t mpeg1_flag;                // = 1 for MPEG-1 video streams
    uint8_t reserved[61];
};

 struct mpgdmux_program_info
{
    int32_t program_number;            // program number
    int32_t PID;                       // network PID if program_number is 0, else program map PID, transport stream only
    int32_t PCR_PID;                   // transport stream only
    int32_t stream_count;              // number of elementary streams in this program


    uint8_t section_syntax_indicator;  // from the PMT
    uint8_t private_indicator;         // from the PMT for program number 0

    int32_t program_info_length;       // length of the descriptors below
    uint8_t *descriptors;              // program descriptors present in PMT or PSM

    uint8_t reserved[64];
};

struct mpgdmux_file_info
{
    int32_t program_count;             // 1 for program, PVA or elementary streams
    int32_t system_stream_flag;        // one of the STREAM_xxx defines in mcdefs.h
    int32_t dvd_num_titles;            // number of titles in a VTS, only used for .IFO files
    int32_t dvd_num_angles;            // number of angles in a VTS, only used for .IFO files
    int64_t file_size;                 // total size of the input file(s)

    int32_t transport_stream_id;       // transport_stream_id from the PAT

    // currently not supported
    int32_t tsdt_info_length;          // length of the descriptors below
    uint8_t *tsdt_descriptors;         // transport stream descriptors present in TSDT

    // currently not supported
    int32_t ca_info_length;            // length of the descriptors below
    uint8_t *ca_descriptors;           // conditional access descriptors

    int32_t ts_packet_size;            // size of transport stream packets, usually 188
    uint32_t flags;                    // one of the MPGDMUX_FILE_* flags

    uint8_t reserved[56];
};

struct mpgdmux_index_info
{
    int64_t file_pos;                  // index file position
    int64_t PTS;                       // index PTS
    int64_t DTS;                       // index DTS
    uint8_t pic_type;                  // picture type (mpeg and h264 video only)
    int16_t temp_ref;                  // temporal reference (mpeg and h264 video only)
    uint8_t flags;                     // flags
};

struct mpgdmux_stream_settings
{
    int32_t program_idx;               // the program idx of the desired stream (not the same as the program number!)
    int32_t stream_idx;                // the stream idx of the desired stream
    bufstream_tt *bs;                  // the output bufstream for the desired stream

    uint8_t reserved[64];
};


// streaming mode structures
struct mpgdmux_sm_init_settings
{
    int32_t stream_type;               // the type of the input stream, one of the STREAM_xxx defines in mcdefs.h
                                       // if this is set to -1, the input stream must start with the appropriate
                                       // start code so the demuxer can detect the stream type immediately
    bufstream_tt *input_bs;            // the input bufstream to the demuxer

    uint8_t reserved[68];
};

struct mpgdmux_sm_stream_settings
{
    int32_t PID;                       // the PID of the desired stream, transport and PVA streams only
    int32_t ID;                        // the ID of the desired stream, program/elementary streams only
    int32_t sub_ID;                    // the DVD sub ID of the desired stream, only used if
                                       // ID = 0xBD (private stream 1)
    bufstream_tt *bs;                  // the output bufstream for the desired stream

    uint8_t reserved[64];
};

#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif


// ------------------------------------  general functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
// call to create and initialize an demuxer instance
//
//  inputs:
//    get_rc_ex - a pointer to a get_rc_ex resource function
//    rc_app_ptr - an application supplied pointer that will be passed back with any get_rc calls
//    set - a pointer to an mpgdmux_settings structure
//
// outputs:
//    none
//
//  return:
//    a pointer to a demuxer instance if successful, else NULL

mpgdmux_tt * MC_EXPORT_API mpegDemuxNew(void *(MC_EXPORT_API *get_rc_ex)(void *rc_app_ptr, const char* name), void *rc_app_ptr, struct mpgdmux_settings *set);

//////////////////////////////////////////////////////////////////////////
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

void MC_EXPORT_API mpegDemuxFree(mpgdmux_tt *demuxer);


// ---------------------------------  file mode functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mpegDemuxOpen(mpgdmux_tt *demuxer, void *reserved, char *filename);

// unicode version
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

int32_t MC_EXPORT_API mpegDemuxOpenW(mpgdmux_tt *demuxer, void *reserved, wchar_t *filename);

#else // !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

// this version will currently return an error!
int32_t MC_EXPORT_API mpegDemuxOpenW(mpgdmux_tt *demuxer, void *reserved, uint16_t *filename);

#endif // !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

//////////////////////////////////////////////////////////////////////////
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

void MC_EXPORT_API mpegDemuxClose(mpgdmux_tt *demuxer);

//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mpegDemuxGetFileInfo(mpgdmux_tt *demuxer, struct mpgdmux_file_info *file_info);

//////////////////////////////////////////////////////////////////////////
// call to get information about the specified program
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    program_info - a pointer to a program_info_struct
//    program_idx - a zero-based program index number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxGetProgramInfo(mpgdmux_tt *demuxer, struct mpgdmux_program_info *program_info, int32_t program_idx);

//////////////////////////////////////////////////////////////////////////
// call to get information about the specified stream in the specified program
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    stream_info - a pointer to a stream_info_struct
//    program_idx - a zero-based program index number
//    stream_idx - a zero-based stream index number
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxGetStreamInfo(mpgdmux_tt *demuxer, struct mpgdmux_stream_info *stream_info, int32_t program_idx, int32_t stream_idx);

//////////////////////////////////////////////////////////////////////////
// call to create and initialize a parser instance
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mpgdmux_parser_settings structure
//
// outputs:
//    none
//
//  return:
//    a non-zero parser number if successful, else 0

int32_t MC_EXPORT_API mpegDemuxNewParser(mpgdmux_tt *demuxer, struct mpgdmux_parser_settings *set);

//////////////////////////////////////////////////////////////////////////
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

void MC_EXPORT_API mpegDemuxFreeParser(mpgdmux_tt *demuxer, int32_t parser_num);

//////////////////////////////////////////////////////////////////////////
// call to add an output bufstream for the specified stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mpgdmux_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxAddStream(mpgdmux_tt *demuxer, int32_t parser_num, struct mpgdmux_stream_settings *set);

//////////////////////////////////////////////////////////////////////////
// call to remove an output bufstream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    set - a pointer to an mpgdmux_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxRemoveStream(mpgdmux_tt *demuxer, int32_t parser_num, struct mpgdmux_stream_settings *set);

//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mpegDemuxSeek(mpgdmux_tt *demuxer, int32_t parser_num, int64_t file_pos);

//////////////////////////////////////////////////////////////////////////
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
//    non-zero if successful, the number of bytes consumed
//    0 if EOF
//    -1 if an error occurs

int32_t MC_EXPORT_API mpegDemuxPush(mpgdmux_tt *demuxer, int32_t parser_num);

#ifndef UNDER_CE
//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mpegDemuxWakeParser(mpgdmux_tt *demuxer, int32_t parser_num);
#endif // UNDER_CE

#ifndef UNDER_CE
//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mpegDemuxSleepParser(mpgdmux_tt *demuxer, int32_t parser_num);
#endif // UNDER_CE

#ifndef UNDER_CE
//////////////////////////////////////////////////////////////////////////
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

int32_t MC_EXPORT_API mpegDemuxUpdateFilesize(mpgdmux_tt *demuxer, int32_t parser_num, int64_t file_size);
#endif // UNDER_CE

//////////////////////////////////////////////////////////////////////////
// call to have the parser perform a seek before the next read
// and optionally update the internal app_data ptr
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    parser_num - a parser number
//    split_app_ptr - can be used to updated the split_app_ptr from the mpgdmux_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxSetFirstSplitRead(mpgdmux_tt *demuxer, int32_t parser_num, void *split_app_ptr);



// ------------------------------  streaming mode functions -----------------------------------------

//////////////////////////////////////////////////////////////////////////
// call to initialize for streaming demuxing
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mpgdmux_sm_init_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxStreamModeInit(mpgdmux_tt *demuxer, struct mpgdmux_sm_init_settings *set);

//////////////////////////////////////////////////////////////////////////
// call to add a stream for streaming demuxing
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    set - a pointer to a mpgdmux_sm_stream_settings structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxStreamModeAddStream(mpgdmux_tt *demuxer, struct mpgdmux_sm_stream_settings *set);

//////////////////////////////////////////////////////////////////////////
// call to finish a streaming demuxing session
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    abort - set to 1 to abort demuxing or 0 to finish normally
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxStreamModeDone(mpgdmux_tt *demuxer, int32_t abort);

//////////////////////////////////////////////////////////////////////////
// call to create an index of the input stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    get_pic_info - 1 = get picture type and temp ref (mpeg and h264 video only)
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxCreateIndex(mpgdmux_tt *demuxer, int32_t get_pic_info);

//////////////////////////////////////////////////////////////////////////
// call to get the number of index entries for a stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    program_idx - program index
//    stream_idx - stream index
//
// outputs:
//    none
//
//  return:
//    number of entries if successful, else zero

int32_t MC_EXPORT_API mpegDemuxGetIndexCount(mpgdmux_tt *demuxer, int32_t program_idx, int32_t stream_idx);

//////////////////////////////////////////////////////////////////////////
// call to get an index entry for a stream
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//    program_idx - program index
//    stream_idx - stream index
//    info - a pointer to a mpgdmux_index_info to receive the index info
//    idx - index entry to get
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mpegDemuxGetIndexEntry(mpgdmux_tt *demuxer, int32_t program_idx, int32_t stream_idx, struct mpgdmux_index_info *info, uint32_t idx);

//////////////////////////////////////////////////////////////////////////
// call to free a created index
//
//  inputs:
//    demuxer - a pointer to a demuxer instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mpegDemuxFreeIndex(mpgdmux_tt *demuxer);

//////////////////////////////////////////////////////////////////////////
// call to get extended API function
//
//  inputs: 
//    func - function ID
//
//  return: 
//    function pointer or NULL

APIEXTFUNC MC_EXPORT_API mpegDemuxGetAPIExt(uint32_t func);


#ifdef __cplusplus
}
#endif

#endif // #if !defined (__DEMUX_MP2_API_INCLUDED__)

