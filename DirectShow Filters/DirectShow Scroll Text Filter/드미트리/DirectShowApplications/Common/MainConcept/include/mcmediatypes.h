/* ----------------------------------------------------------------------------
 * File: mcmediatypes.h
 *
 * Desc: mediatype defines used for connection between components
 *       and for specification of input mediatypes by user apps
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__MC_MEDIATYPES_INCLUDED__)
#define __MC_MEDIATYPES_INCLUDED__


// describes the major type of a stream or a container type
typedef enum mcmajortypes
{
    mcmjtElementary = 0,

    mcmjtPES = 1,
    mcmjtPVA = 2,
    mcmjtMPEG1System = 3,
    mcmjtMPEG2Program = 4,
    mcmjtMPEG2Transport = 5,

    mcmjtMXF = 6,

    mcmjtMP4 = 7,

    mcmjtAVI = 8,
    mcmjtMKV = 9,

    mcmjtASF = 10

} mcmajortypes_t;


// stream media types
typedef enum mcmediatypes
{
    mctUnknown = 0,
    mctMinVideoType = 1,

    mctMPEG1V = 2,
    mctMPEG2V = 3,
    mctMPEG4V = 4,
    mctH263 = 5,
    mctH264 = 10,
    mctVC1 = 15,
    mctDV = 20,
    mctJ2K = 25,
    mctVC3 = 30,

    mctDIV3 = 35,                      // Older DivX 3.11 and 4 codecs,
    mctDIV4 = 36,                      // not completely mpeg-4 compliant

    mctMaxVideoType = 128,

    mctMinAudioType = 130,

    mctMPEG1A = 131,                   // MPEG-1 audio, layer is indicated in
    mctMPEG2A = 132,                   // MPEG-2 audio, the mc_audio_format_t.profile field
    mctMPEG3A = 132,                   // do not use, this does not mean layer 3!

    mctAAC_Generic = 140,              // use this media type if you don't exactly know which kind of AAC is in the stream 
                                       // - RAW, ADTS or LATM, and parsing is needed
    mctAAC_RAW = 141,
    mctAAC_LATM = 142,
    mctAAC_ADTS = 143,

    mctAC3 = 150,
    mctAC3_DDPlus = 151,
    
    mctAMR = 160,

    mctWMA = 165,

    mctSDDS = 170,

    mctDTS = 172,

    mctMaxAudioType = 199,

    mctMinPCMType = 200,
    
    mctPCM = 201,
    mctDVD_LPCM = 202,
    mctHDMV_LPCM = 203,

    mctAES3_302M = 210,
    mctAES3_332M = 211,
    mctAES3_382M = 212,
    mctAES3_331M = 213,
	mctBWF = 214,

    mctTWOS_LPCM = 230,
    mctQT_PCM = 231,

    mctAIFF = 240,

    mctALAW = 241,

    mctMaxPCMType = 259,

    mctMinPrivateType = 260,
    mctDVB_Teletext = 269,
    mctPrivateBinary = 270,            // private stream to be encapsulated into TS with stream type = 0x06 
    mctDVD_Subtitles = 280,
    mctDXSB_Subtitles = 281,
    mctUTF8_Subtitles = 282,
    mctSSA_Subtitles = 283,
    mctASS_Subtitles = 284,
    mctUSF_Subtitles = 285,
    mctBMP_Subtitles = 286,

    mctVBI_Data = 300,
    mctANC_Data = 301,

    mctMaxPrivateType = 512

} mcmediatypes_t;


#ifdef __GNUC__
#pragma pack(push,8)
#else
#pragma pack(push)
#pragma pack(8)
#endif

// describes an audio stream
typedef struct mc_audio_format
{ 
    uint16_t profile;                  // the value is specific for each mediatype
    uint16_t channels;                 // the number of channels
    uint32_t samples_per_sec;          // the sample rate
    uint32_t avg_bytes_per_sec;        // the avgerage bytes per second
    uint32_t bits_per_sample;          // the number of bits per sample
    uint8_t  emphasis;                 // 0 - off, 1 - on, DVD LPCM audio
    uint8_t  mute_flag;                // 0 - off, 1 - on, DVD LPCM audio
    int16_t  dynamic_range_control;    // DVD LPCM audio

    uint8_t  reserved[32];

} mc_audio_format_t;


#define PASS_TYPE_UNKNOWN        0
#define PASS_TYPE_ANALYZE        1
#define PASS_TYPE_ENCODE         2

#define MC_VIDEO_FORMAT_FLAG_INTERLACED    0x00000001    // if known
#define MC_VIDEO_FORMAT_FLAG_PROGRESSIVE   0x00000002    // if known
#define MC_VIDEO_FORMAT_FLAG_HAS_PULLDOWN  0x00000004    // pulldown is present in at least some parts of the stream

// describes a video stream
typedef struct mc_video_format
{ 
    uint16_t profile;                  // the value is specific for each mediatype
    uint16_t level;                    // this field takes the same value as defined in the corresponding specs
    uint32_t avg_bitrate;              // the average bitrate in bits per second
    int64_t  avg_time_per_frame;       // the average time per frame, in 100-nanosecond units.
    uint32_t width;                    // the width in pixels
    uint32_t height;                   // the height in pixels
    uint32_t pictAspRatioX;            // the X dimension of picture aspect ratio. For example, 16 for a 16x9 display
    uint32_t pictAspRatioY;            // the Y dimension of the same
    uint8_t  is_vbr;                   // 1 - VBR, 0 - CBR
    uint8_t  pass_num;                 // current pass number
    uint8_t  pass_type;                // one of PASS_TYPE_... defined above

    uint32_t flags;                    // any of the MC_VIDEO_FORMAT_FLAG_xxx defines

    int64_t  stated_time_per_frame;    // the stated time per frame in seq type hdr, in 100-nanosecond units.
                                       // this may differ from avg_time_per_frame if pulldown is present

    uint8_t  reserved[49];

} mc_video_format_t;


// describes a subtitle stream
typedef struct mc_subtitle_format
{
    uint16_t profile;                  // the value is specific for each mediatype
    int64_t  avg_time_per_frame;       // the average time per frame, in 100-nanosecond units.
    uint32_t width;                    // the width in pixels
    uint32_t height;                   // the height in pixels

    uint8_t  reserved[46];

} mc_subtitle_format_t;


// describes a private stream
typedef struct mc_private_format
{
    uint8_t  reserved[64];             // up to user how to use the structure

} mc_private_format_t;


// describes the format of a stream
typedef struct mc_stream_format
{
    mcmajortypes_t  stream_majortype;  // the major type, usually mcmjtElementary here
    mcmediatypes_t  stream_mediatype;  // the media type

    void           *pFormat;           // pointer to one of the above structures

    uint8_t         reserved[32];

    uint16_t        cbExtraBytes;      // number of bytes in pbExtraData
    uint8_t        *pbExtraData;       // can hold SPS for video, or any additional info needed

} mc_stream_format_t;

#pragma pack(pop)

#endif // #if !defined (__MC_MEDIATYPES_INCLUDED__)

