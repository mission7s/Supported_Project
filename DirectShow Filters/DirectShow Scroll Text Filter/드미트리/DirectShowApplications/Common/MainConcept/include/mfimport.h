/* ----------------------------------------------------------------------------
 * File: mfimport.h
 *
 * Desc: Media Format Importer API
 *
 * Copyright (c) 2011, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__MFIMPORT_API_INCLUDED__)
#define __MFIMPORT_API_INCLUDED__

#include "mctypes.h"
#include "mcapiext.h"
#include "mcdefs.h"
#include "bufstrm.h"
#include "mcmediatypes.h"


//-----------------------------------------------------------------------------------------------
//
// new mfimportXXX API, the old mpegInXXX API follows the new
//
//-----------------------------------------------------------------------------------------------


#define mfiNoError                  0
#define mfiError                    1
#define mfiErrorInvalidParameter    2
#define mfiErrorEncryptedFile       3
#define mfiErrorNoMemory            4
#define mfiErrorNoStreams           5
#define mfiErrorNoIndexAvailable    6
#define mfiErrorEndOfStream         7


// mfimport object
typedef struct mfimport_instance_tt mfimport_tt;

// mfimport stream object
typedef struct mfimport_stream_instance_tt mfimport_stream_tt;


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

//-----------------------------------------------------------------------------------------------
// container open settings structure, used by mfimportFileOpen and mfimportFileOpenW
//-----------------------------------------------------------------------------------------------

#define MFI_OPEN_GET_INFO_ONLY              0x00000001    // only get the container, title and stream information.
                                                          // the file is left open for getXXXInfo calls but the
                                                          // seek, getNext and other functions will return an error
#define MFI_OPEN_USE_EXT_IO                 0x00000002    // use external I/O settings
#define MFI_OPEN_MP2_INDEX_MODE             0x00000004    // open the file in index mode
#define MFI_OPEN_MP2_NO_SEEKING             0x00000008    // enable if no duration and seeking (except to frame/sample 0) is required
                                                          // use this if you just want to play file from the start, opening files can
                                                          // be quicker and problem files may be opened that cannot be opened in normal mode.
                                                          // the duration for all streams will be 0 and the seek functions will return
                                                          // an error if the seek position is not 0
#define MFI_OPEN_MP2_GET_VTS_MENU           0x00000010    // used when opening a DVD VMG/VTS IFO fileset
                                                          // enable to open the VTS menu, else the VTS contents are opened
#define MFI_OPEN_MXF_IGNORE_EXT_STREAMS     0x00000020    // enable to ignore external audio streams


typedef struct mfi_open_settings_s
{
    uint32_t flags;                                       // zero or more of the MFI_OPEN_xxx flags

    mc_external_io_t ext_io;                              // external I/O settings, defined in mcdefs.h
    
    int32_t find_stream_limit;                            // number of megabytes of the input container to search for elementary streams, a
                                                          // value of 0 means use the default value, used by mp2 demuxer only

    uint8_t index_mode_required_action;                   // this flag specifies the action to take if the mp2 demuxer requires index mode
                                                          // to open a file and index was not enabled:
                                                          // 0 = use index mode to open the file
                                                          // 1 = return an error
                                                          // 2 = call the prompt_index_mode_ex get_rc_ex callback
                                                 
    uint8_t additional_GOP_search;                        // additional GOP's to search when determing pulldown, used by mp2 demuxer only

    int32_t reserved[64];

} mfi_open_settings_t;


//-----------------------------------------------------------------------------------------------
// container information structure, used by mfimportGetContainerInfo
//-----------------------------------------------------------------------------------------------

typedef struct mfi_container_info_s
{
    mcmajortypes_t container_type;                        // one of the mcmajortypes_t enums in mcmediatypes.h
    int32_t num_titles;                                   // the number of titles in the container

    void *p_demuxer_instance;                             // the demuxer instance

    int32_t reserved[64];

} mfi_container_info_t;


//-----------------------------------------------------------------------------------------------
// title information structure, used by mfimportGetTitleInfo
//-----------------------------------------------------------------------------------------------

typedef struct mfi_title_info_s
{
    int32_t num_streams;                                  // the number of streams in this title
    int32_t title_id;                                     // title ID, format specific

    int32_t reserved[64];

} mfi_title_info_t;


//-----------------------------------------------------------------------------------------------
// stream information structure, used by mfimportGetStreamInfo
//-----------------------------------------------------------------------------------------------

#define MFI_STREAM_INFO_IS_DECODABLE        0x00000001    // stream can be decoded and decoder is present
#define MFI_STREAM_INFO_HAS_STILLS          0x00000002    // stream contains still frames

typedef struct mfi_stream_info_s
{
    mc_stream_format_t format;                            // stream format information

    int32_t stream_id;                                    // stream ID, format specific
    uint64_t total_samples;                               // total number of samples based on duration / stated sample rate
    uint64_t duration;                                    // duration of the stream in 27MHz units

    uint32_t flags;                                       // zero or more of the MFI_STREAM_INFO_xxx flags

    int32_t reserved[64];

} mfi_stream_info_t;


//-----------------------------------------------------------------------------------------------
// stream instance settings structure, used by mfimportStreamNew
//-----------------------------------------------------------------------------------------------

#define MFI_STREAM_SET_DISABLE_REORDER      0x00000001    // disable decoder reordering, get frames in coding order
#define MFI_STREAM_SET_CODED_ONLY           0x00000002    // return coded data only, no decoding is done

typedef struct mfi_stream_settings_s
{
    int32_t title_idx;                                    // a zero based title number
    int32_t stream_idx;                                   // a zero based stream number

    uint32_t flags;                                       // zero or more of the MFI_STREAM_SET_xxx flags

    uint32_t decoder_parse_options;                       // sent to the decoder with the PARSE_OPTIONS command
    uint32_t requested_buffer_size;                       // requested parser buffer size in bytes, 0 = default value

    char *p_serial_number;                                // for decoders that require a serial number

    int32_t reserved[64];

} mfi_stream_settings_t;


//-----------------------------------------------------------------------------------------------
// stream instance information structure, used by mfimportStreamNew
//-----------------------------------------------------------------------------------------------

typedef struct mfi_stream_instance_info_s
{
    bufstream_tt *p_decoder_instance;                     // the decoder instance
    uint8_t divx_decoder_in_use;                          // 1 if dec_divx decoder is in use

    int32_t reserved[64];

} mfi_stream_instance_info_t;


//-----------------------------------------------------------------------------------------------
// sample settings structure, used by mfimportStreamSeek and mfimportStreamGetNext
//-----------------------------------------------------------------------------------------------

typedef struct mfi_sample_settings_s
{
    uint32_t decoder_options;                             // options passed to the decoder with the PARSE_FRAMES command
    int32_t num_samples;                                  // requested number of samples

    // video or subtitle
    frame_tt *p_frame;                                    // frame_tt for the decoded frame or subtitle overlay
    int64_t subtitle_time;                                // desired time of subtitle in 27MHz units

    // audio and other
    uint8_t *p_buffer;                                    // buffer to receive the samples

	int32_t reserved[64];

} mfi_sample_settings_t;


//-----------------------------------------------------------------------------------------------
// sample information structure, used by mfimportStreamSeek and mfimportStreamGetNext
//-----------------------------------------------------------------------------------------------

// video sample flags
#define MFI_SAMPLE_IS_BROKEN                0x00000001    // the frame cannot be decoded correctly
#define MFI_SAMPLE_IS_IDR_TYPE              0x00000010    // indicates an IDR type frame
#define MFI_SAMPLE_IS_I_TYPE                0x00000020    // indicates an I type frame
#define MFI_SAMPLE_IS_P_TYPE                0x00000040    // indicates a P type frame
#define MFI_SAMPLE_IS_B_TYPE                0x00000080    // indicates a B type frame
#define MFI_SAMPLE_IS_PROGRESSIVE           0x00000100    // the frame is progressive, if known
#define MFI_SAMPLE_IS_INTERLACED            0x00000200    // the frame is interlaced, if known
#define MFI_SAMPLE_IS_TFF                   0x00000400    // top field first is specified, if known
#define MFI_SAMPLE_IS_BFF                   0x00000800    // bottom field first is specified, if known
#define MFI_SAMPLE_IS_RFF                   0x00001000    // repeat first field is specified

// audio sample flags
#define MFI_SAMPLE_IS_FLOAT                 0x00000001    // samples are floating point, else integer
#define MFI_SAMPLE_IS_BIG_ENDIAN            0x00000002    // samples are big endian, else little endian
#define MFI_SAMPLE_IS_SIGNED                0x00000004    // samples are signed integers, else unsigned integers

typedef struct mfi_sample_info_s
{
    int64_t timestamp;                                    // timestamp of first sample in 27MHz units
    int32_t num_samples_returned;                         // actual number of samples returned
    uint32_t flags;                                       // zero or more of MFI_SAMPLE_xxx

    int32_t coded_buffer_len;                             // raw coded data length
    uint8_t *p_coded_buffer;                              // raw coded data

	mcmediatypes_t stream_mediatype;                      // media type of this sample
	int32_t ext_info_len;                                 // size in bytes of the extended info
	void *p_ext_info;                                     // a pointer to extended information, one of
                                                          // the structures defined in mfimport_defs.h
	                                                      // depending on stream_mediatype

	int32_t reserved[64];

} mfi_sample_info_t;


//-----------------------------------------------------------------------------------------------
// seek settings structure, used by mfimportStreamSeek
//-----------------------------------------------------------------------------------------------

#define MFI_SEEK_BY_SAMPLE_NUMBER           0x00000000    // seek by sample number, sample_start represents a sample number
#define MFI_SEEK_BY_TIME                    0x00000001    // seek by time, sample_start represents a time value in 27Mhz units
#define MFI_SEEK_NEXT_KEY_FRAME             0x00000002    // returns next key frame/time relative to sample_start, does not do an actual seek
#define MFI_SEEK_PREV_KEY_FRAME             0x00000004    // returns previous key frame/time relative to sample start, does not do an actual seek

typedef struct mfi_seek_settings_s
{
    uint64_t sample_start;                                // input - seek sample number or time
                                                          // output - actual sample number or time

    uint32_t flags;                                       // zero or more of the MFI_SEEK_FLAGS_xxx flags

    uint8_t avc_seek_start_point;                         // specify the method of reference frame seeking in AVC video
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
                                                          // frame 130, mpegin will backup to frame 100 (130 - 30) to start decoding
                                                          // until it reaches frame 130. If frame 100 does not contain any I slices
                                                          // but frame 98 does, the decoding will actually start at frame 98 instead
                                                          // of frame 100

    uint32_t decoder_parse_options;                       // sent to the decoder with the PARSE_OPTIONS command
                                                          // this will override any decoder_parse_options
                                                          // passed via the mfi_stream_settings_t structure

    uint32_t decoder_frame_options;                       // sent to the decoder with the PARSE_FRAMES command

    uint8_t dvd_angle;                                    // 0 = leave unchanged, else select a new DVD angle

    int32_t reserved[64];

} mfi_seek_settings_t;

#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif


//------------------------------- new/free functions ---------------------------------------

// call to create and initialize a mfimport_tt instance
//
//  inputs:
//    pfn_get_rc_ex - a pointer to a get_rc_ex resource function
//    p_app_ptr     - a user defined pointer passed back to the get_rc_ex functions
//
// outputs:
//    none
//
//  return:
//    a pointer to a mfimport_tt instance if successful, else NULL

mfimport_tt* MC_EXPORT_API mfimportNew(void *(*pfn_get_rc_ex)(void *p_app_ptr, char *p_name),
                                       void *p_app_ptr);


// Call to free a mfimport_tt instance
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mfimportFree(mfimport_tt *p_mfimport);


//------------------------------- file functions ---------------------------------------

// Call to open a file.
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//    p_filename - a pointer to a filename to open, can be NULL if external I/O is enabled
//    p_open_set - a pointer to a mfi_open_settings_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportFileOpen(mfimport_tt *p_mfimport,
                                       char *p_filename,
                                       mfi_open_settings_t *p_open_set);
// this version will currently return an error on non-windows
// platforms if external I/O is not enabled
int32_t MC_EXPORT_API mfimportFileOpenW(mfimport_tt *p_mfimport,
                                        uint16_t *p_filename,
                                        mfi_open_settings_t *p_open_set);


// Call to close a file
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mfimportFileClose(mfimport_tt *p_mfimport);


// Call to sleep all streams, same as calling mfimportStreamSleep
// for all open streams. Must be followed by a call to mfimportFileWake
// before any of the other functions can be used again.
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mfimportFileSleep(mfimport_tt *p_mfimport);


// Call to wake all streams
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportFileWake(mfimport_tt *p_mfimport);



//------------------------------- get info functions ---------------------------------------


// Call to get information about the container
//
//  inputs:
//    p_mfimport  - a pointer to a mfimport_tt instance
//    p_info      - a pointer to a mfi_container_info_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportGetContainerInfo(mfimport_tt *p_mfimport,
                                               mfi_container_info_t *p_info);


// Call to get information about a title in the container
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//    title_idx  - a zero based title number
//    p_info     - a pointer to a mfi_title_info_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportGetTitleInfo(mfimport_tt *p_mfimport,
                                           int32_t title_idx,
                                           mfi_title_info_t *p_info);


// Call to get information about a stream in a title
//
//  inputs:
//    p_mfimport - a pointer to a mfimport_tt instance
//    title_idx  - a zero based title number
//    stream_idx - a zero based stream number
//    p_info     - a pointer to a mfi_stream_info_t structure
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportGetStreamInfo(mfimport_tt *p_mfimport,
                                            int32_t title_idx,
                                            int32_t stream_idx,
                                            mfi_stream_info_t *p_info);


//------------------------------- stream functions ---------------------------------------
                              
// Call to create a stream instance
//
//  inputs:
//    p_mfimport    - a pointer to a mfimport_tt instance
//    p_stream_set  - a pointer to a mfi_stream_settings_t structure
//    p_stream_info - a pointer to a mfi_stream_instance_info_t structure, can be NULL
//
// outputs:
//    none
//
//  return:
//    a pointer to a mfimport_stream_tt instance if successful, else NULL

mfimport_stream_tt* MC_EXPORT_API mfimportStreamNew(mfimport_tt *p_mfimport,
                                                    mfi_stream_settings_t *p_stream_set,
													mfi_stream_instance_info_t *p_stream_info);


// Call to free a stream
//
//  inputs:
//    p_mfi_stream - a pointer to a mfimport_stream_tt instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mfimportStreamFree(mfimport_stream_tt *p_mfi_stream);


// Call to seek to a particular frame or sample in a stream
//
//  inputs:
//    p_mfi_stream  - a pointer to a mfimport_stream_tt instance
//    p_seek_info   - a pointer to a mfi_seek_settings_t structure
//    p_sample_set  - a pointer to a mfi_sample_settings_t structure, can be NULL
//    p_sample_info - a pointer to a mfi_sample_info_t structure, can be NULL
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportStreamSeek(mfimport_stream_tt *p_mfi_stream,
                                         mfi_seek_settings_t *p_seek_info,
										 mfi_sample_settings_t *p_sample_set,
                                         mfi_sample_info_t *p_sample_info);


// Call to get the next video frame or audio samples
//
//  inputs:
//    p_mfi_stream  - a pointer to a mfimport_stream_tt instance
//    p_sample_set  - a pointer to a mfi_sample_settings_t structure
//    p_sample_info - a pointer to a mfi_sample_info_t structure, can be NULL
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportStreamGetNext(mfimport_stream_tt *p_mfi_stream,
										    mfi_sample_settings_t *p_sample_set,
                                            mfi_sample_info_t *p_sample_info);


// Call to pass commands directly to the decoder 
//
//  inputs:
//    p_mfi_stream - a pointer to a mfimport_stream_tt instance
//    offs         - same as bufstream auxinfo parameter
//    info_ID      - same as bufstream auxinfo parameter
//    p_info_ptr   - same as bufstream auxinfo parameter
//    info_size    - same as bufstream auxinfo parameter
//
// outputs:
//    none
//
//  return:
//    return value from the decoder auxinfo function

int32_t MC_EXPORT_API mfimportStreamAuxinfo(mfimport_stream_tt *p_mfi_stream,
                                            uint32_t offs,
                                            uint32_t info_ID,
                                            void *p_info_ptr,
                                            uint32_t info_size);


// Call to close the file handle and free most memory for a stream
// this must be followed by a call to mfimportStreamWake before any
// of the other functions can be used again with the stream.
//
//  inputs:
//    p_mfi_stream - a pointer to a mfimport_stream_tt instance
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mfimportStreamSleep(mfimport_stream_tt *p_mfi_stream);


// Call to restore a stream after a call to mfimportStreamSleep
//
//  inputs:
//    p_mfi_stream - a pointer to a mfimport_stream_tt instance
//
// outputs:
//    none
//
//  return:
//    0 if successful, else non-zero

int32_t MC_EXPORT_API mfimportStreamWake(mfimport_stream_tt *p_mfi_stream);



//------------------------------- extended API functions ---------------------------------------

// Call to get extended API function
//
//  inputs: 
//    func - function ID

//  return: 
//    function pointer or NULL

APIEXTFUNC MC_EXPORT_API mfimportGetAPIExt(uint32_t func);

#ifdef __cplusplus
}
#endif
















//////////////////////////////////////////////////////////////////////////////////////
//
// old mpegInXXX API, this will eventually be depreciated in favor of the above API
//
//////////////////////////////////////////////////////////////////////////////////////

// find stream options
#define FIND_NONE      0
#define FIND_VIDEO     1   // stop looking after 1 video stream is found
#define FIND_AUDIO     2   // stop looking after 1 audio stream is found
#define FIND_VIDAUD    3   // stop looking after 1 video and 1 audio are found
#define FIND_SUBPIC    4   // stop looking after 1 subpic stream is found
#define FIND_VIDAUDSP  7   // stop looking after 1 video, 1 audio and 1 subpic are found
#define FIND_ALL       8   // do not stop looking until the MB limit is reached

// maximum number of streams supported
#define VIDEO_STREAM_MAX    16
#define AUDIO_STREAM_MAX    32        // mpeg and aes3 audio
#define AC3_STREAM_MAX        8
#define DTS_STREAM_MAX        16
#define SDDS_STREAM_MAX        8
#define PCM_STREAM_MAX        8
#define SUBPIC_STREAM_MAX    32
#define AMR_STREAM_MAX        8
#define WMA_STREAM_MAX        8

// additional time shifting return codes
#define mpegInNoOutputInit 10
#define mpegInNoVideoInit  11
#define mpegInNoAudioInit  12
#define mpegInNoMPEG       13

// audio_mode 
#define MODE_STEREO           0
#define MODE_JOINT_STEREO     1
#define MODE_DUAL_CHANNEL     2
#define MODE_MONO             3

// control flags
#define CONTROL_OK            0
#define CONTROL_EOF           1  // called when eof is detected by mpegSplit

#define PCM_AUDIO_BUFFER_SIZE 192000    // recommended PCM buffer size, 48000 * 4, enough for 1 second

// decoder object, used internally
typedef struct mpeg_decoder mpegdec_tt;

// splitter callbacks 

// called to seek in the source file in splitter mode
// position - file position to seek to
// return 0 if OK, 1 if fault
typedef int32_t (*seekFileData)(void* lpData, int64_t position);

// called to read data in splitter file mode
// read bufferSize bytes from file into buffer
// return number of bytes read, 0 if fault
typedef int32_t (*readFileData)(void* lpData, uint8_t *buffer, int32_t bufferSize);

// called when a new stream/substream is encountered
// streamID - stream ID number
// subStreamID - sub-stream ID number
// return 1 if stream is to be split, 0 if not
typedef int32_t (*initOutputStream)(void* lpData, int32_t streamID, int32_t subStreamID);

// called with a chunk of stream data when available
// streamID - stream ID number
// subStreamID - sub-stream ID number
// buffer - data buffer
// bufferSize - number of bytes in buffer
// return currently not used
typedef int32_t (*sendStreamData)(void* lpData, int32_t streamID, int32_t subStreamID, uint8_t *buffer, int32_t bufferSize, int64_t timecode);

// callback with control information, one of the CONTROL_* constants
// return currently not used
typedef int32_t (*controlData)(void* lpData, int32_t controlID);

// progress monitor prototype 
typedef void (*mpegInProg)(char *txt, int32_t *abort);


// external i/o function prototypes
// note: if these are used, the mpegInInfo.file_length field MUST be filled in
//       with the correct file size by the app
// called to open a file
// and it will be passed back to the seek, read and close functions
// appData - the appData field in the mpegInInfo structure is passed back here
// fileName - if a filename was passed to mpegin, it is returned here
// return the file handle as a long or -1 if an error occurs
typedef long (*externalOpen)(void *appData, char *fileName);
#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)
typedef long (*externalOpenW)(void *appData, wchar_t *fileName);
#else
typedef long (*externalOpenW)(void *appData, uint16_t *fileName);
#endif

// called to seek in a file
// appData - the appData field in the mpegInInfo structure is passed back here
// fileHandle - a file handle returned by the externalOpen function
// position - the position to seek to
// return 0 if Ok, 1 if an error occurs
typedef int32_t (*externalSeek)(void *appData, long fileHandle, int64_t position);

// called to read from a file
// appData - the appData field in the mpegInInfo structure is passed back here
// fileHandle - a file handle returned by the externalOpen function
// buffer - a buffer for the data
// bufferSize - the number of bytes to read
// return the number of bytes actually read or 0 if an error occurs
typedef int32_t (*externalRead)(void *appData, long fileHandle, uint8_t *buffer, int32_t bufferSize);

// called to close a file
// appData - the appData field in the mpegInInfo structure is passed back here
// fileHandle - a file handle returned by the externalOpen function
typedef void (*externalClose)(void *appData, long fileHandle);


#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

struct mpegin_stream_data
{
    uint16_t pid;              // transport stream only
    uint8_t id;
    uint8_t sub_id;            // DVD only

    uint16_t program_number;   // transport stream program number

    uint32_t reserved[2];
};



// mpegin structure 
// to be compatible this structure should be 77400 bytes big 

struct mpegInInfo
{
    // input items
    char *inputFilename;               // depreciated, pass filename to mpegInOpen function
    mpegInProg inProg;                 // depreciated, use get_rc prg_printf
    int32_t outputTypes;               // depreciated, use the fourCC and audio stream_to_get fields instead
    int32_t currentTypes;              // depreciated, use the fourCC and audio stream_to_get fields instead

    int32_t FastAccess;                // do PTS searching instead of parsing entire file, default is true
    int32_t Quiet_Flag;                // suppress verbose output, default is true
    int32_t additional_GOP_search;     // additional GOP's to search when determing pulldown

    // output items 
    int32_t MPEG_Open;                 // flag indicating a file is open, default is false
    int32_t program_stream_flag;       // one of the STREAM_xxx defines in mcdefs.h

    // video output variables 
    int32_t videoAvail;
    int32_t totalFrames;               // total video frames in file
    int32_t horizontal_size;           // horizontal size of video
    int32_t vertical_size;             // vertical size of video
    int32_t MPEG2_video;               // MPEG-1 or MPEG-2 video flag, 1 = MPEG-2 video
    double bit_rate;                   // bitrate in bits per second
    double frame_rate;                 // coded frame rate
    double actual_frame_rate;          // actual frame rate

    // video output buffers 
    uint8_t *RGBBuffer;                // RGB video buffer, BGRA bitmap
    int32_t RGBRowSize;                // number of bytes in 1 row of RGB video data
                                       // note: the YUV buffers are back-to-back in memory
                                       // so they can be treated as one large buffer starting 
                                       // at YUVBuffers[0]
    uint8_t *YUVBuffers[3];            // YUV video buffers, 0 = Y, 1 = U, 2 = V
    int32_t YRowSize;                  // number of bytes in 1 row of Y video data
    int32_t YHeight;                   // number of rows of Y video data
    int32_t UVRowSize;                 // number of bytes in 1 row of U or V video data
    int32_t UVHeight;                  // number of rows of U and V video data
    int32_t YUVFormat;                 // YUV chroma format. one of the CHROMA* consts

    uint8_t *raw_buffer;               // raw video buffer
    int32_t raw_buffer_size;           // size of frame in raw video buffer

    // audio output variables 
    int32_t audioAvail;                // if non-zero, audio is present in file
    uint32_t totalSamples;             // total audio samples in file
    uint32_t numAudioBytes;            // number of bytes returned in audio buffer
    uint32_t audioRate;                // audio sample rate, either 32000, 44100 or 48000
    int32_t stereo;                    // non-zero indicates stereo samples
    uint32_t sampleSize;               // size in bits of samples, will be 16
    int32_t audioLayer;                // MPEG audio layer encoded in file, 1 or 2
    int32_t audioMode;                 // MPEG audio mode encoded in file, one of the MODE_* consts
    int32_t audioBitrate;              // MPEG audio bitrate
    int32_t bytesPerSample;            // bytes per audio sample

    int32_t get_yuv_frame;             // true - get YUV frame in addition to RAW frame
    int32_t get_pcm_samples;           // true - get PCM samples in addition to RAW frames

    int32_t no_frame_seek_available;   // frame seeking is not available

    uint8_t *raw_aud_buffer;           // raw audio buffer
    int32_t raw_aud_size;              // size of frame in raw audio buffer

    int32_t flip_vertically;           // flip the frames vertically

    int32_t sequence_header_found;     // true if sequence header was found with the current frame
    int32_t gop_header_found;          // true if gop_header_found was found with the current frame
    int32_t first_frame_repeat;        // true if the first frame in the stream had the repeat flag set

    frame_tt *frame_info;              // application supplied frame_tt structure

    int32_t use_external_frame_buffer; // use the frame_info field below as the destination frame buffer

    int64_t totalSamples64;

    int32_t requested_buffer_size;     // the requested buffer size for the internal file buffers, 0 = use default size

    int32_t use_io_threads;            // do file i/o in threads, ignored in splitter mode, currently Win32 only

    int32_t frame_size_flag;           // no longer supported, do not use

    int32_t first_frame_top;           // true if the first frame in the stream had the top field first flag set

    int32_t user_no_seeking;           // set to true if the duration and seeking (except to frame/sample 0) is required
                                       // use this if you just want to play file from the start, opening files is quicker
                                       // and problem files may be opened that cannot be opened in normal mode.
                                       // the duration for all streams will be 0 and the seek functions will return
                                       // an error if the seek position is not 0

    int32_t fail_no_fast_mode;         // if a file cannot be opened in 'fast' mode,
                                       // return an error and set the flag below
    int32_t no_fast_mode_flag;         // if the above field is true and a file cannopt be opened
                                       // in fast mode, the open call will return an error
                                       // and this flag will be set. The application can decide
                                       // whether to open in non-fast mode (FastAccess = 0)

    int32_t use_all_frames;            // use all frames/samples in the file
    int32_t broken_frame;              // the frame returned cannot be decoded
    int32_t padding_frame;             // the frame returned is a padding frame
    int32_t padding_samples;           // the samples returned are padding samples
    int32_t broken_aframe;             // at least some of the sample returned could not be decoded

    int32_t fixed_frame_size_flag;     // inform mpegin the input video elementary stream is D10 type video
                                       // used if the GOP timecodes in the stream are all zeros

    int32_t avc_seek_start_point;      // specify the method of reference frame seeking in AVC video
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
                                       // frame 130, mpegin will backup to frame 100 (130 - 30) to start decoding
                                       // until it reaches frame 130. If frame 100 does not contain any I slices
                                       // but frame 98 does, the decoding will actually start at frame 98 instead
                                       // of frame 100

    int32_t pulldown;
    int32_t reserved2[16];

    // header information 
    int32_t profile, level;

    int32_t reserved3[2];

    int32_t M;                         // I frame distance
    int32_t N;                         // P frame distance
    int32_t closed_gops;               // true if GOP's do not have the leading B frames

    // sequence_header 
    int32_t aspect_ratio_information;
    int32_t frame_rate_code;
    int32_t bit_rate_value;
    int32_t vbv_buffer_size;
    int32_t constrained_parameters_flag;

    // sequence_extension 
    int32_t profile_and_level_indication;
    int32_t progressive_sequence;
    int32_t chroma_format;
    int32_t low_delay;
    int32_t frame_rate_extension_n;
    int32_t frame_rate_extension_d;

    // sequence_display_extension 
    int32_t video_format;
    int32_t color_description;
    int32_t color_primaries;
    int32_t transfer_characteristics;
    int32_t matrix_coefficients;
    int32_t display_horizontal_size;
    int32_t display_vertical_size;

    // picture_header 
    int32_t temporal_reference;
    int32_t picture_coding_type;       // picture type of last picture decoded
    int32_t picture_type;              // picture type of current displayed frame
    int32_t vbv_delay;
    int32_t full_pel_forward_vector;
    int32_t forward_f_code;
    int32_t full_pel_backward_vector;
    int32_t backward_f_code;

    // picture_coding_extension header 
    int32_t f_code[2][2];
    int32_t intra_dc_precision;
    int32_t picture_structure;
    int32_t top_field_first;
    int32_t frame_pred_frame_dct;
    int32_t concealment_motion_vectors;
    int32_t intra_vlc_format;
    int32_t repeat_first_field;
    int32_t chroma_420_type;
    int32_t progressive_frame;
    int32_t composite_display_flag;
    int32_t v_axis;
    int32_t field_sequence;
    int32_t sub_carrier;
    int32_t burst_amplitude;
    int32_t sub_carrier_phase;

    // picture_display_extension header 
    int32_t frame_center_horizontal_offset[3];
    int32_t frame_center_vertical_offset[3];

    // copyright_extension header 
    int32_t copyright_flag;
    int32_t copyright_identifier;
    int32_t original_or_copy;
    int32_t copyright_number_1;
    int32_t copyright_number_2;
    int32_t copyright_number_3;
  
    // group_of_pictures_header 
    int32_t drop_flag;
    int32_t hour;
    int32_t minute;
    int32_t sec;
    int32_t frame;
    int32_t closed_gop;
    int32_t broken_link;

    // sequence header and quant_matrix_extension 
    int32_t intra_quantizer_matrix[64];
    int32_t non_intra_quantizer_matrix[64];
    int32_t chroma_intra_quantizer_matrix[64];
    int32_t chroma_non_intra_quantizer_matrix[64];

    int32_t load_intra_quantizer_matrix;
    int32_t load_non_intra_quantizer_matrix;
    int32_t load_chroma_intra_quantizer_matrix;
    int32_t load_chroma_non_intra_quantizer_matrix;

    // picture coding extension 
    int32_t q_scale_type;
    int32_t alternate_scan;

    int32_t number_of_frame_center_offsets;
    int32_t sequence_display_ext_present;
    int32_t picture_display_ext_present;

    // no longer used! May be used in the future for other things!
    char savedInputFilename[512]; 

	// for formats other than mpeg-1/2, like AVC, mpeg-4...
	uint8_t aspect_ratio_info_present_flag;
	uint8_t aspect_ratio_idc;
	uint16_t aspect_ratio_width;
	uint16_t aspect_ratio_height;

	uint8_t avc_video_full_range_flag;

	uint8_t reserved4[1];

    int32_t reserved5[256];

    // audio header 
    int32_t channels;                 // number of channels
    uint8_t aac_object_type;
    uint8_t aac_home;
    uint8_t aac_copyright_start;
    uint8_t aac_raw_data_blocks;
    int32_t aac_bytes_in_frame;
    int32_t bytesInFrame;
    int32_t samplesInFrame;
    int32_t aac_buffer_fullness_bytes;
    int32_t ID;
    int32_t layer;
    int32_t protection_bit;
    int32_t bitrate_index;
    int32_t sampling_frequency;
    int32_t padding_bit;
    int32_t private_bit;
    int32_t mode_extension;
    int32_t copyright;
    int32_t original;
    int32_t emphasis;
    int32_t aac_flag;

    int32_t MPEG_type;                // type of mpeg stream, one of the MPEG_* constants
    int32_t current_MPEG_N;
    uint32_t audio_streams_found;     // depreciated, use audio_streams field below
    uint32_t video_streams_found;     // depreciated, use video_streams field below
    int32_t audio_stream_count;       // number of audio streams found
    int32_t video_stream_count;       // number of video streams found
    int32_t audio_stream_to_get;
    int32_t video_stream_to_get;
    int32_t fourCC;                   // fourcc type, can be used in place of VIDEO_* constants

    // do a seek even if the current frame is equal to the seek frame
    int32_t seek_if_dup;

    int32_t reserved10[4086];

    // splitter data
    int64_t file_length;              // length of file

    // splitter callbacks
    seekFileData seek_file_data;
    readFileData read_file_data;
    initOutputStream init_output_stream;
    sendStreamData send_stream_data;
    controlData control_data;

    int64_t first_vPTS;
    int64_t last_vPTS;
    int64_t seek_gop_vPTS;
    int64_t ref_gop_vPTS;
    int64_t first_aPTS;
    int64_t last_aPTS;
    // enough room for 140 bytes of seq hdr and 10 bytes of seq ext
    // plus 2 extra to make it a quad boundary
    int32_t seqhdr_length;
    uint8_t seqhdr[152];
    // audio header for MPEG, PCM and AC3 streams, 84 bytes
    int32_t audhdr_length;
    uint8_t audhdr[84];
    // private stream 1 header information, 6 bytes needed, 8 to pad to quad word
    // used for PCM, AC3, DTS and SDDS audio
    // includes the substream ID and packet parameters
    int32_t pvt1hdr_length;
    uint8_t pvt1hdr[8];

    // private 1 audio streams

    // AC3
    uint32_t ac3_streams_found;     // depreciated, use ac3_streams field below
    int32_t ac3_stream_count;       // number of ac3 audio streams found

    // DTS
    uint32_t dts_streams_found;     // depreciated, use dts_streams field below
    int32_t dts_stream_count;       // number of dts audio streams found

    // SDDS
    uint32_t sdds_streams_found;    // depreciated, use sdds_streams field below
    int32_t sdds_stream_count;      // number of sdds audio streams found

    // PCM
    uint32_t pcm_streams_found;     // depreciated, use pcm_streams field below
    int32_t pcm_stream_count;       // number of pcm audio streams found

    // audio substream to get from private 1 streams
    int32_t audio_substream_to_get;    // depreciated, use respective stream_to_get fields

    // audio type, one of the *_AUDIO defines
    int32_t audio_type;

    // PCM info
    int32_t pcm_emphasis_flag;
    int32_t pcm_mute_flag;
    int32_t pcm_quantization_word_length;
    int32_t pcm_sampling_frequency;
    int32_t pcm_number_of_channels;
    int32_t pcm_dynamic_range_control;

    // AC3 header info
    int32_t ac3_crc1;
    int32_t ac3_fscod;
    int32_t ac3_frmsizecod;

    int32_t ac3_bsid;
    int32_t ac3_bsmod;
    int32_t ac3_acmod;
    int32_t ac3_cmixlev;
    int32_t ac3_surmixlev;
    int32_t ac3_dsurmod;
    int32_t ac3_lfeon;
    int32_t ac3_dialnorm;
    int32_t ac3_compre;
    int32_t ac3_compr;
    int32_t ac3_langcode;
    int32_t ac3_langcod;
    int32_t ac3_audprodie;
    int32_t ac3_mixlevel;
    int32_t ac3_roomtyp;
    int32_t ac3_dialnorm2;
    int32_t ac3_compr2e;
    int32_t ac3_compr2;
    int32_t ac3_langcod2e;
    int32_t ac3_langcod2;
    int32_t ac3_audprodi2e;
    int32_t ac3_mixlevel2;
    int32_t ac3_roomtyp2;
    int32_t ac3_copyrightb;
    int32_t ac3_origbs;
    int32_t ac3_timecod1e;
    int32_t ac3_timecod1;
    int32_t ac3_timecod2e;
    int32_t ac3_timecod2;
    int32_t ac3_addbsie;
    int32_t ac3_addbsil;
    uint8_t ac3_addbsi[64];
    
    // these two variables are set during an open call, they can be changed
    // afterward
    //
    // always do video seeks, do not do any advance frame calls
    // mainly used for debugging and splitter mode
    int32_t always_seek;

    // number of frames for which to do seek advances instead of an actual seek
    // defaults to the number of frames per second
    int32_t advance_limit;

    // pointer to another mpegInInfo structure if needed
    struct mpegInInfo *rawInfo;

    // true if the file is an AC3 elementary stream with 16-byte timecodes
    // before each audio frame
    int32_t ac3_timecode_flag;

    // subpicture items
    int32_t subpicAvail;           // subpicture streams available
    uint32_t subpic_streams_found; // combination of the SUBPIC_STREAM* constants above
    int32_t subpic_stream_count;   // number of subpic streams found
    int32_t subpic_stream_to_get;

    int64_t first_sPTS;
    int64_t last_sPTS;
    // subpic header, includes the substream ID and packet parameters
    int32_t subpichdr_length;
    uint8_t subpichdr[8];

    // transport stream items
    int32_t video_pids[16];     // depreciated, use video_streams field below
    int32_t audio_pids[32];     // depreciated, use audio_streams field below
    int32_t ac3_pids[8];        // depreciated, use ac3_streams field below
    int32_t dts_pids[8];        // depreciated, use dts_streams field below
    int32_t sdds_pids[8];       // depreciated, use sdds_streams field below
    int32_t pcm_pids[8];        // depreciated, use pcm_streams field below
    int32_t subpic_pids[32];    // depreciated, use subpic_streams field below
  
    // parsing options that will be passed to the audio and video decoders
    int32_t video_parse_options;
    int32_t audio_parse_options;

    int32_t find_stream_options;
    int32_t display_subpics;

    // the file position where a valid video or audio stream starts
    // if a program stream it points to the pack header
    int64_t first_filePos;

    // maximum limit (in MB) the find stream logic will search
    // for streams
    int32_t find_stream_limit;

    // items to send a palette to the subpic/video decoders

    // set to have the subpic palette below be the current palette
    // the flag is cleared when the palette is read during the open 
    // functions or the video seek/get next functions
    int32_t set_subpic_palette;
    // 16 24bpp YUV colors, 0 = reserved, 1 = Y, 2 = U, 3 = V, the DVD way!
    uint8_t subpic_palette[16][4];

    // returned value, the number of titles in a title set
    int32_t dvd_num_titles;
    int32_t dvd_num_angles;

    // input controls
    int32_t dvd_language;
    int32_t dvd_angle;
    int32_t dvd_parental_level;
    int32_t dvd_title_num;
    int32_t dvd_get_vts_menu;

    // H264 flag
    int32_t h264_video_flag;

    // external IO stuff
    externalOpen extOpen;
    externalSeek extSeek;
    externalRead extRead;
    externalClose extClose;
    int32_t use_external_io;
    void *appData;

    // extra bytes after every transport stream packet that should be discarded
    int32_t ts_extra_bytes;

#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)
    wchar_t *inputFilenameW;      // pointer to a Unicode string input filename
#else
    int32_t reserved12;
#endif

    int32_t h264_assume_frame_rate;

    // AES3
    int32_t aes3_pids[8];         // depreciated, use aes3_streams field below
    uint32_t aes3_streams_found;  // depreciated, use aes3_streams field below
    int32_t aes3_stream_count;    // number of aes3 audio streams found

    int32_t (*prompt_index_mode)();
    
    bufstream_tt *dmux_chunk_bs;

    externalOpenW extOpenW;

    int32_t mpeg4_video_flag;

    // extended ac3 header
    uint8_t ac3_strmtyp;
    uint8_t ac3_substreamid;
    uint16_t ac3_frmsiz;
    uint8_t ac3_fscod2;
    uint8_t ac3_numblkscod;
    uint8_t ac3_chanmape;
    uint16_t ac3_chanmap;
    uint8_t ac3_mixmdate;
    uint8_t ac3_dmixmod;
    uint8_t ac3_ltrtcmixlev;
    uint8_t ac3_lorocmixlev;
    uint8_t ac3_ltrtsurmixlev;
    uint8_t ac3_lorosurmixlev;
    uint8_t ac3_lfemixlevcode;
    uint8_t ac3_lfemixlevcod;
    uint8_t ac3_pgmscle;
    uint8_t ac3_pgmscl;
    uint8_t ac3_pgmscl2e;
    uint8_t ac3_pgmscl2;
    uint8_t ac3_extpgmscle;
    uint8_t ac3_extpgmscl;
    uint8_t ac3_mixdef;
    uint8_t ac3_mixdeflen;
    uint8_t ac3_mixdata[32];
    uint8_t ac3_paninfoe;
    uint16_t ac3_paninfo;
    uint8_t ac3_paninfo2e;
    uint16_t ac3_paninfo2;
    uint8_t ac3_frmmixcfginfoe;
    uint8_t ac3_blkmixcfginfo[6];
    uint8_t ac3_infomdate;
    uint8_t ac3_dheadphonmod;
    uint8_t ac3_blkmixcfginfoe;
    uint8_t ac3_dsurexmod;
    uint8_t ac3_adconvtyp;
    uint8_t ac3_adconvtyp2;
    uint8_t ac3_sourcefscod;
    uint8_t ac3_convsync;
    uint8_t ac3_blkid;
    uint8_t ac3_xbsi1e;
    uint8_t ac3_xbsi2e;
    uint8_t ac3_xbsi2;
    uint8_t ac3_encinfo;
    uint8_t reserved11_1;

    int32_t reserved11[5897];

	uint32_t video_getpic_options;

    uint8_t h264_dpb_size;
    uint8_t h264_cbr_flag;

    uint8_t audio_pass_through_flag;

	uint8_t audio_is_floating_point;	// 1 - audio is FP, 0 - audio is integer

    // note on the audio stream_to_get fields, including the
    // audio_stream_to_get fields above
    //
    // the fields have the range 1 .. stream count, a value of 
    // 0 means do not get a stream of this type
    //
    // the fields are checked in this order
    //
    // audio_stream_to_get
    // pcm_stream_to_get
    // ac3_stream_to_get
    // aes3_stream_to_get
    // amr_stream_to_get
    // wma_stream_to_get
    //
    // if there are multiple audio stream types (for instance both an mpeg
    // and an ac3 audio stream are present) and the desired stream is the ac3
    // stream, set audio_stream_to_get = 0 and ac3_stream_to_get = 1
    
    int32_t pcm_stream_to_get;
    int32_t ac3_stream_to_get;
    int32_t aes3_stream_to_get;    // includes HDMV LPCM!

    struct mpegin_stream_data video_streams[VIDEO_STREAM_MAX];
    struct mpegin_stream_data audio_streams[AUDIO_STREAM_MAX];
    struct mpegin_stream_data ac3_streams[AC3_STREAM_MAX];
    struct mpegin_stream_data aes3_streams[AUDIO_STREAM_MAX];
    struct mpegin_stream_data dts_streams[DTS_STREAM_MAX];
    struct mpegin_stream_data sdds_streams[SDDS_STREAM_MAX];
    struct mpegin_stream_data pcm_streams[PCM_STREAM_MAX];
    struct mpegin_stream_data subpic_streams[SUBPIC_STREAM_MAX];
    struct mpegin_stream_data amr_streams[AMR_STREAM_MAX];

    int32_t amr_stream_to_get;
    int32_t amr_stream_count;

    int32_t DivX_decoder_in_use;

    int32_t jpeg2k_video_flag;

    int32_t disable_reordering;    // only used if use_external_frame_buffer = 1

    struct mpegin_stream_data wma_streams[WMA_STREAM_MAX];

    int32_t wma_stream_to_get;
    int32_t wma_stream_count;

	int32_t vc1_video_flag;

	int32_t dv_video_flag;

	// AVC SPS items
	uint8_t frame_mbs_only_flag;
	uint8_t mb_adaptive_frame_field_flag;
	uint32_t chroma_format_idc;
	uint8_t pic_struct_present_flag;
	uint8_t timing_info_present_flag;
	uint8_t video_signal_type_present_flag;
	uint8_t avc_video_format;
	uint32_t num_units_in_tick;
	uint32_t time_scale;
	uint8_t fixed_frame_rate_flag;

	// AVC SEI items
	uint8_t pic_struct;

	// AVC slice items
	uint8_t field_pic_flag;
	uint8_t bottom_field_flag;

	uint8_t reserved12_1[2];

    int32_t reserved13[7559];

	int16_t avcsr_coding_order;
	uint8_t avcsr_idr_flag;
	uint8_t avcsr_reserved;

	int32_t encrypted_streams_present;	// set to 1 if any encrypted streams are detected 

    char *ac3_serial_number;

    int32_t dec_size;

    void  (*err_printf)(const char *fmt, ...);
    void  (*prg_printf)(int32_t percent, const char *fmt, ...);
    void  (*wrn_printf)(const char *fmt, ...);
    void  (*inf_printf)(const char *fmt, ...);
    void *(*memAlloc)(uint32_t size);
    void  (*memFree)(void *memblk);
    void *(MC_EXPORT_API *get_rc)(const char* name);

    mpegdec_tt *dec;
};
#pragma pack(pop)


#ifdef __cplusplus
extern "C" {
#endif


//------------------------------- start normal functions ---------------------------------------

// call to create and initialize an mpegInInfo instance
//
//  inputs:
//    get_rc - a pointer to a get_rc resource function
//    existingInfo - a pointer to a previously saved mpegInInfo structure
//
// outputs:
//    none
//
//  return:
//    a pointer to an mpegInInfo structure if successful, else NULL

struct mpegInInfo * MC_EXPORT_API mpegInNew(void *(MC_EXPORT_API *get_rc)(const char* name),
                                            struct mpegInInfo *existingInfo);


// call to open an mpeg file. Filename can be NULL if inInfo is a pointer to a
// saved mpegInInfo structure from a previously opened mpeg file (see the API
// documentation for more details)
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    filename - a pointer to a filename to open
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInOpen(struct mpegInInfo *inInfo,
                                 char *filename);


// call to open an Unicode mpeg file. Filename can be NULL if inInfo is a pointer to a
// saved mpegInInfo structure from a previously opened mpeg file (see the API
// documentation for more details)
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    filename - a pointer to a unicode filename to open
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)

int32_t MC_EXPORT_API mpegInOpenW(struct mpegInInfo *inInfo,
                                  wchar_t *filename);

#else

// this version will currently return an error!
int32_t MC_EXPORT_API mpegInOpenW(struct mpegInInfo *inInfo,
                                  uint16_t *filename);

#endif

// call to close an mpeg file opened with mpegInOpen
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mpegInClose(struct mpegInInfo *inInfo);


// call to free the memory allocated during an mpegInNew call, if inInfo
// points to a structure that was allocated by the application for
// re-opening a file, the aplication must free the inInfo memory. This
// call will only free the memory if it was allocated by mpegInNew.
// See the API documentation for more details
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mpegInFree(struct mpegInInfo *inInfo);


// call to close all open file handles, this must be followed by a call to
// mpegInWakeFiles before any of the other functions can be used again.
// this call does not release any memory
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//
// outputs:
//    none
//
//  return:
//    none

void MC_EXPORT_API mpegInSleepFiles(struct mpegInInfo *inInfo);


// call to re-open all file handles
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInWakeFiles(struct mpegInInfo *inInfo);


// call to seek to and decode a particular video frame 
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    frameNum - a zero based frame number, the range is 0 .. totalFrames
//
// outputs:
//    decoded frame
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInSeekFrame(struct mpegInInfo *inInfo,
                                      int32_t frameNum);


// call to decode the next video frame 
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//
// outputs:
//    decoded frame
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInGetNextFrame(struct mpegInInfo *inInfo);


// call to seek to and decode a particular number of audio samples  
// into the passed audio buffer. To just seek and not decode any  
// samples, call this function with buffer == NULL or numSamples == 
// 0 or both, this function returns the number of samples returned, 
// zero if only seeking was performed or -1 if an error occurs      
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    buffer - a pointer to a buffer to receive the decoded PCM audio data
//    startSample - a zero based starting sample number
//    numSamples - the number of samples to decode
//
// outputs:
//    decoded samples
//
//  return:
//    the number of samples returned, 0 if only seeking was performed or -1 if an error occurs      

int32_t MC_EXPORT_API mpegInSeekSample64(struct mpegInInfo *inInfo,
                                         uint8_t *buffer,
                                         int64_t startSample,
                                         int32_t numSamples);


// call to decode the next numSamples audio samples into the passed buffer 
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    buffer - a pointer to a buffer to receive the decoded PCM audio data
//    numSamples - the number of samples to decode
//
// outputs:
//    decoded samples
//
//  return:
//    the number of samples returned or -1 if an error occurs      

int32_t MC_EXPORT_API mpegInGetNextSample(struct mpegInInfo *inInfo,
                                          uint8_t *buffer,
                                          int32_t numSamples);


// call to get the next raw subpic chunk or the size/timestamp of the next chunk
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    subpic_info - a pointer to a mpegin_subpic_info_struct structure
//
// outputs:
//    subpic data
//
//  return:
//    mpegInErrNone if successful, else mpegInError

struct mpegin_subpic_info_struct
{
	uint8_t *buffer;		// buffer for subpic chunk, if NULL then the
							// buffer_size field is filled with the size of the
							// next chunk and the PTS fields is filled with the timestamp
	int32_t buffer_size;	// if buffer is non-NULL this is the size of buffer in bytes
							// if buffer is NULL, the size of the next chunk is returned here
	int64_t PTS;			// timestamp of chunk
};

int32_t MC_EXPORT_API mpegInGetNextSubpicChunk(struct mpegInInfo *inInfo,
                                               struct mpegin_subpic_info_struct *subpic_info);


// this function just opens a file and finds the streams and types   
// it does not get the number of frames or samples and it closes the 
// file when finished                                                
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//
// outputs:
//    file and stream information
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInGetInfo(struct mpegInInfo *inInfo);


// open an mpeg file using existing index files
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    audio_idx_file - a pointer to a filename for the audio index data
//    video_idx_file - a pointer to a filename for the video index data
//    load_idx_to_mem - a flag indicating whether the index is loaded to memory
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInOpenMPEGIdx(struct mpegInInfo *inInfo,
                                        char *audio_idx_file,
                                        char *video_idx_file,
                                        int32_t load_idx_to_mem);


// open an mpeg file using existing index files, Unicode version
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    audio_idx_file - a pointer to a Unicode filename for the audio index data
//    video_idx_file - a pointer to a Unicode filename for the video index data
//    load_idx_to_mem - a flag indicating whether the index is loaded to memory
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks)

int32_t MC_EXPORT_API mpegInOpenMPEGIdxW(struct mpegInInfo *inInfo,
                                         wchar_t *audio_idx_file,
                                         wchar_t *video_idx_file,
                                         int32_t load_idx_to_mem);
#else

// this version will currently return an error!
int32_t MC_EXPORT_API mpegInOpenMPEGIdxW(struct mpegInInfo *inInfo,
                                         uint16_t *audio_idx_file,
                                         uint16_t *video_idx_file,
                                         int32_t load_idx_to_mem);
#endif

// call to save the index data to files
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    audio_idx_file - a pointer to a filename for the audio index data
//    video_idx_file - a pointer to a filename for the video index data
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

int32_t MC_EXPORT_API mpegInSaveIdx(struct mpegInInfo *inInfo,
                                    char *audio_idx_file,
                                    char *video_idx_file);


// call to save the index data to files, Unicode version
//
//  inputs:
//    inInfo - a pointer to an mpegInInfo structure
//    audio_idx_file - a pointer to a Unicode filename for the audio index data
//    video_idx_file - a pointer to a Unicode filename for the video index data
//
// outputs:
//    none
//
//  return:
//    mpegInErrNone if successful, else mpegInError

#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

int32_t MC_EXPORT_API mpegInSaveIdxW(struct mpegInInfo *inInfo,
                                     wchar_t *audio_idx_file,
                                     wchar_t *video_idx_file);

#else

// this version will currently return an error!
int32_t MC_EXPORT_API mpegInSaveIdxW(struct mpegInInfo *inInfo,
                                     uint16_t *audio_idx_file,
                                      uint16_t *video_idx_file);

#endif


// direct access to the decoder's auxinfo functions
int32_t MC_EXPORT_API mpegInVideoAuxinfo(struct mpegInInfo *inInfo,
                                         uint32_t offs,
                                         uint32_t info_ID,
                                         void *info_ptr,
                                         uint32_t info_size);

int32_t MC_EXPORT_API mpegInAudioAuxinfo(struct mpegInInfo *inInfo,
                                         uint32_t offs,
                                         uint32_t info_ID,
                                         void *info_ptr,
                                         uint32_t info_size);

int32_t MC_EXPORT_API mpegInSubpicAuxinfo(struct mpegInInfo *inInfo,
                                          uint32_t offs,
                                          uint32_t info_ID,
                                          void *info_ptr,
                                          uint32_t info_size);

// call to get extended API function
//
//    inputs: 
//    func - function ID
//  return: 
//    function pointer or NULL

APIEXTFUNC MC_EXPORT_API mpegInGetAPIExt(uint32_t func);


//---------------------------------- end normal functions -----------------------------------------



//------------------------------ start internal use functions -------------------------------------

int32_t MC_EXPORT_API mpegInOpenTSFile(struct mpegInInfo *inInfo, char *audio_idx_file, char *video_idx_file, int32_t load_to_mem);
int32_t MC_EXPORT_API mpegInOpenTSStream(struct mpegInInfo *inInfo, bufstream_tt *audio_idx, bufstream_tt *video_idx);
int32_t MC_EXPORT_API mpegInInitTS(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInSeekFrameTS(struct mpegInInfo *inInfo, int32_t frameNum);
int32_t MC_EXPORT_API mpegInGetNextFrameTS(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInSeekSample64TS(struct mpegInInfo *inInfo, uint8_t *buffer, int64_t startSample, int32_t numSamples, int32_t *numReturned);
int32_t MC_EXPORT_API mpegInGetNextSampleTS(struct mpegInInfo *inInfo, uint8_t *buffer, int32_t numSamples, int32_t *numReturned);
int32_t MC_EXPORT_API mpegSplitOpenFileTSFile(struct mpegInInfo *inInfo, void* lpData, char *audio_idx_name, char *video_idx_name, int32_t load_to_mem);
int32_t MC_EXPORT_API mpegSplitOpenFileTSStream(struct mpegInInfo *inInfo, void* lpData, bufstream_tt *audio_idx, bufstream_tt *video_idx);
int32_t MC_EXPORT_API mpegSplitInitTS(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegSplitSeekTimeTS(struct mpegInInfo *inInfo, int64_t timecode, int64_t *seek_timecode, int64_t *seek_filepos, int64_t *ref_timecode, int64_t *ref_filepos, void* lpData, int32_t audioSearch);
int32_t MC_EXPORT_API mpegSplitSeekByteTS(struct mpegInInfo *inInfo, int64_t position, int64_t *actual_timecode, void* lpData, int32_t audioSearch);
int32_t MC_EXPORT_API mpegSplitOpenFile(struct mpegInInfo *inInfo, void* lpData);
int32_t MC_EXPORT_API mpegSplitGetInfo(struct mpegInInfo *inInfo, void* lpData);
void MC_EXPORT_API mpegSplitClose(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegSplitSeekTime(struct mpegInInfo *inInfo, int64_t timecode, int64_t *seek_timecode, int64_t *seek_filepos, int64_t *ref_timecode, int64_t *ref_filepos, void* lpData, int32_t audioSearch);
int32_t MC_EXPORT_API mpegSplitSeekByte(struct mpegInInfo *inInfo, int64_t position, int64_t *actual_timecode, void* lpData, int32_t audioSearch);
int32_t MC_EXPORT_API mpegInOpenPrimary(void *(MC_EXPORT_API *get_rc)(const char* name),struct  mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInOpenSecondary(struct mpegInInfo *inInfo,struct mpegInInfo *orgInfo);
void MC_EXPORT_API mpegInCloseSecondary(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInGetNextCodedFrame(struct mpegInInfo *inInfo);

#if !defined(__APPLE__) && !defined(__linux__) && !defined(__vxworks) && !defined(__QNX__)

int32_t MC_EXPORT_API mpegInOpenTSFileW(struct mpegInInfo *inInfo, wchar_t *audio_idx_file, wchar_t *video_idx_file, int32_t load_to_mem);
int32_t MC_EXPORT_API mpegSplitOpenFileTSFileW(struct mpegInInfo *inInfo, void* lpData, wchar_t *audio_idx_name, wchar_t *video_idx_name, int32_t load_to_mem);

#else

// this version will currently return an error!
int32_t MC_EXPORT_API mpegInOpenTSFileW(struct mpegInInfo *inInfo, uint16_t *audio_idx_file, uint16_t *video_idx_file, int32_t load_to_mem);
int32_t MC_EXPORT_API mpegSplitOpenFileTSFileW(struct mpegInInfo *inInfo, void* lpData, uint16_t *audio_idx_name, uint16_t *video_idx_name, int32_t load_to_mem);

#endif

//------------------------------- end internal use functions ---------------------------------------



//------------------ start do not use functions, these are being removed!!!!! ----------------------
void MC_EXPORT_API mpegInInfoInit(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInOpenMPEG(struct mpegInInfo *inInfo);
void MC_EXPORT_API mpegInCloseMPEG(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInSeekSample(struct mpegInInfo *inInfo, uint8_t *buffer, uint32_t startSample, int32_t numSamples);
char * MC_EXPORT_API mpegInGetLastErrString(void);
struct mpegInInfo * MC_EXPORT_API mpegInOpenExisting(void *(MC_EXPORT_API *get_rc)(const char* name), int32_t filePtr);
void MC_EXPORT_API mpegInUpdateFiles(struct mpegInInfo *inInfo, int32_t filePtr);
void MC_EXPORT_API mpegInCloseExisting(struct mpegInInfo *inInfo);
int32_t MC_EXPORT_API mpegInSeekFrameExisting(struct mpegInInfo *inInfo, int32_t frameNum, int32_t decodeMode);
int32_t MC_EXPORT_API mpegInGetNextFrameExisting(struct mpegInInfo *inInfo, int32_t decodeMode);
int32_t MC_EXPORT_API mpegInSeekSampleExisting(struct mpegInInfo *inInfo, uint8_t *buffer, int64_t startSample, int32_t numSamples);
int32_t MC_EXPORT_API mpegInGetNextSampleExisting(struct mpegInInfo *inInfo, uint8_t *buffer, int32_t numSamples);
int32_t MC_EXPORT_API mpegInSeekSampleTS(struct mpegInInfo *inInfo, uint8_t *buffer, uint32_t startSample, int32_t numSamples, int32_t *numReturned);
//------------------- end do not use functions, these are being removed!!!!! -----------------------


#ifdef __cplusplus
}
#endif


// depreciated, output types
#define VIDEO_YUV      1   // depreciated, use fourCC field instead
#define VIDEO_RGB      3   // depreciated, use fourCC field instead
#define AUDIO_PCM      4   // depreciated, use the audio stream_to_get fields instead
#define VIDEO_BGR3     0xB // depreciated, use fourCC field instead

// depreciated, use the video_streams field instead
#define VIDEO_STREAM_0  0x00000001
#define VIDEO_STREAM_1  0x00000002
#define VIDEO_STREAM_2  0x00000004
#define VIDEO_STREAM_3  0x00000008
#define VIDEO_STREAM_4  0x00000010
#define VIDEO_STREAM_5  0x00000020
#define VIDEO_STREAM_6  0x00000040
#define VIDEO_STREAM_7  0x00000080
#define VIDEO_STREAM_8  0x00000100
#define VIDEO_STREAM_9  0x00000200
#define VIDEO_STREAM_10 0x00000400
#define VIDEO_STREAM_11 0x00000800
#define VIDEO_STREAM_12 0x00001000
#define VIDEO_STREAM_13 0x00002000
#define VIDEO_STREAM_14 0x00004000
#define VIDEO_STREAM_15 0x00008000

// depreciated, use the audio_streams field instead
#define AUDIO_STREAM_0  0x00000001
#define AUDIO_STREAM_1  0x00000002
#define AUDIO_STREAM_2  0x00000004
#define AUDIO_STREAM_3  0x00000008
#define AUDIO_STREAM_4  0x00000010
#define AUDIO_STREAM_5  0x00000020
#define AUDIO_STREAM_6  0x00000040
#define AUDIO_STREAM_7  0x00000080
#define AUDIO_STREAM_8  0x00000100
#define AUDIO_STREAM_9  0x00000200
#define AUDIO_STREAM_10 0x00000400
#define AUDIO_STREAM_11 0x00000800
#define AUDIO_STREAM_12 0x00001000
#define AUDIO_STREAM_13 0x00002000
#define AUDIO_STREAM_14 0x00004000
#define AUDIO_STREAM_15 0x00008000
#define AUDIO_STREAM_16 0x00010000
#define AUDIO_STREAM_17 0x00020000
#define AUDIO_STREAM_18 0x00040000
#define AUDIO_STREAM_19 0x00080000
#define AUDIO_STREAM_20 0x00100000
#define AUDIO_STREAM_21 0x00200000
#define AUDIO_STREAM_22 0x00400000
#define AUDIO_STREAM_23 0x00800000
#define AUDIO_STREAM_24 0x01000000
#define AUDIO_STREAM_25 0x02000000
#define AUDIO_STREAM_26 0x04000000
#define AUDIO_STREAM_27 0x08000000
#define AUDIO_STREAM_28 0x10000000
#define AUDIO_STREAM_29 0x20000000
#define AUDIO_STREAM_30 0x40000000
#define AUDIO_STREAM_31 0x80000000

// depreciated, use the ac3_streams field instead
#define AC3_STREAM_0  0x00000001
#define AC3_STREAM_1  0x00000002
#define AC3_STREAM_2  0x00000004
#define AC3_STREAM_3  0x00000008
#define AC3_STREAM_4  0x00000010
#define AC3_STREAM_5  0x00000020
#define AC3_STREAM_6  0x00000040
#define AC3_STREAM_7  0x00000080

// depreciated, use the dts_streams field instead
#define DTS_STREAM_0  0x00000001
#define DTS_STREAM_1  0x00000002
#define DTS_STREAM_2  0x00000004
#define DTS_STREAM_3  0x00000008
#define DTS_STREAM_4  0x00000010
#define DTS_STREAM_5  0x00000020
#define DTS_STREAM_6  0x00000040
#define DTS_STREAM_7  0x00000080

// depreciated, use the sdds_streams field instead
#define SDDS_STREAM_0  0x00000001
#define SDDS_STREAM_1  0x00000002
#define SDDS_STREAM_2  0x00000004
#define SDDS_STREAM_3  0x00000008
#define SDDS_STREAM_4  0x00000010
#define SDDS_STREAM_5  0x00000020
#define SDDS_STREAM_6  0x00000040
#define SDDS_STREAM_7  0x00000080

// depreciated, use the pcm_streams field instead
#define PCM_STREAM_0  0x00000001
#define PCM_STREAM_1  0x00000002
#define PCM_STREAM_2  0x00000004
#define PCM_STREAM_3  0x00000008
#define PCM_STREAM_4  0x00000010
#define PCM_STREAM_5  0x00000020
#define PCM_STREAM_6  0x00000040
#define PCM_STREAM_7  0x00000080

// depreciated, use the subpic_streams field instead
#define SUBPIC_STREAM_0  0x00000001
#define SUBPIC_STREAM_1  0x00000002
#define SUBPIC_STREAM_2  0x00000004
#define SUBPIC_STREAM_3  0x00000008
#define SUBPIC_STREAM_4  0x00000010
#define SUBPIC_STREAM_5  0x00000020
#define SUBPIC_STREAM_6  0x00000040
#define SUBPIC_STREAM_7  0x00000080
#define SUBPIC_STREAM_8  0x00000100
#define SUBPIC_STREAM_9  0x00000200
#define SUBPIC_STREAM_10 0x00000400
#define SUBPIC_STREAM_11 0x00000800
#define SUBPIC_STREAM_12 0x00001000
#define SUBPIC_STREAM_13 0x00002000
#define SUBPIC_STREAM_14 0x00004000
#define SUBPIC_STREAM_15 0x00008000
#define SUBPIC_STREAM_16 0x00010000
#define SUBPIC_STREAM_17 0x00020000
#define SUBPIC_STREAM_18 0x00040000
#define SUBPIC_STREAM_19 0x00080000
#define SUBPIC_STREAM_20 0x00100000
#define SUBPIC_STREAM_21 0x00200000
#define SUBPIC_STREAM_22 0x00400000
#define SUBPIC_STREAM_23 0x00800000
#define SUBPIC_STREAM_24 0x01000000
#define SUBPIC_STREAM_25 0x02000000
#define SUBPIC_STREAM_26 0x04000000
#define SUBPIC_STREAM_27 0x08000000
#define SUBPIC_STREAM_28 0x10000000
#define SUBPIC_STREAM_29 0x20000000
#define SUBPIC_STREAM_30 0x40000000
#define SUBPIC_STREAM_31 0x80000000


#endif // #if !defined (__MFIMPORT_API_INCLUDED__)

