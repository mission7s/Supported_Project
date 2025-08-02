/* ----------------------------------------------------------------------------
 * File: enc_mp2v.h
 *
 * Desc: MPEG-1/2 Video Encoder API
 *
 * Copyright (c) 2010, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__ENC_MP2V_API_INCLUDED__)
#define __ENC_MP2V_API_INCLUDED__

/**
 * @mainpage MPEG-1/2 Video Encoder API
 *
 * @par Introduction
 *
 */

#include "mcapiext.h"
#include "mcprofile.h"

#include "bufstrm.h"
#include "mcdefs.h"

typedef struct mpeg_v_encoder mpegvenc_tt;

#if defined (__GNUC__)
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

/**
 * @name Motion Data Structure
 * These parameters are used to configure the motion estimation.
 * @{
 */
typedef struct motion_data
{
  int32_t forw_hor_f_code, forw_vert_f_code;     /**< forward vector range */
  int32_t sxf, syf;                              /**< forward search range */
  int32_t back_hor_f_code, back_vert_f_code;     /**< backward vector range */
  int32_t sxb, syb;                              /**< backward search range */
} motion_t;
/** @} */

/**
 * @name Settings Structure
 * These parameters are used to configure the encoder.
 * @{
 */
struct mpeg_v_settings 
{
  /* coding model parameters */
  int32_t   video_type;                           /**< type of video stream, mpeg1, mpeg2, etc */
  int32_t   video_pulldown_flag;                  /**< pulldown / telecine mode */
  int32_t   constrparms;                          /**< constrained parameters flag (MPEG-1 only) */
  int32_t   N;                                    /**< max. number of frames in Group of Pictures */
  int32_t   M;                                    /**< distance between reference frames */
  int32_t   drop_frame_tc;                        /**< use "Drop Frame" timecode notation in GOP */
  int32_t   tc0;                                  /**< timecode of first frame */
  int32_t   ClosedGOP_Interval;                   /**< how often to generate closed GOP, 0 = disabled*/
  int32_t   deinterlacing_mode;                   /**< one of the DEINTERLACE_ values */
  int32_t   ignore_frame_interval;                /**< set to 1000 to ignore each 1000-th frame */
  int32_t   features_flags;                       /**< different flags e.g. FEATURE_AUTO_GOP_PLACEMENT*/
  int32_t   fieldpic;                             /**< use field pictures, not supported */

  /* sequence specific data (sequence header) */
  int32_t   aspectratio;                          /**< aspect ratio information (pel or display) */
  int32_t   frame_rate_code;                      /**< coded value of frame rate */
  double    frame_rate;                           /**< frames per second */
  double    bit_rate;                             /**< bits per second */
  double    max_bit_rate;                         /**< maximum bit rate for variable bitrate mode */
  int32_t   mquant_limit;                         /**< max limitation for macroblock quantization */
  int32_t   vbv_buffer_size;                      /**< size of VBV buffer (* 16 kbit) */
  int32_t   constant_bitrate;                     /**< constant bitrate flag */
  int32_t   mquant_value;                         /**< macroblock quantization value */
  int32_t   write_sh;                             /**< write a sequence header every GOP */
  int32_t   write_sec;                            /**< write a sequence end code */

  /* sequence specific data (sequence extension) */
  int32_t   profile;                              /**< syntax / parameter constraints */
  int32_t   level;                                /**< syntax / parameter constraints */
  int32_t   prog_seq;                             /**< progressive sequence */
  int32_t   chroma_format;                        /**< chroma format */

  /* advanced gop parameters */
  int32_t   min_N;                                /**< minimum GOP length, used together with AUTO_GOP features to avoid consecutive I frames */

  /* motion data */
  motion_t  motion_data[MAXM];                    /**< motion estimation parameters */

  uint8_t   adaptive_quant_mode;                  /**< = 0 -> old school (complexity based MB quantization) */
                                                  /**< else -> combinations of AQM_Brightness, AQM_Contrast and AQM_Detail */
  int8_t    adaptive_quant_strength[3];           /**< -100 .. +100, intensity values for AQM_Brightness, AQM_Contrast and AQM_Detail */

  uint32_t  reserved09;                           /**< */
  uint32_t  reserved10;                           /**< */

  /* sequence specific data (sequence display extension) */
  int32_t  video_format;                          /**< component, PAL, NTSC, SECAM or MAC */
  int32_t  color_primaries;                       /**< source primary chromaticity coordinates */
  int32_t  transfer_characteristics;              /**< opto-electronic transfer char. (gamma) */
  int32_t  matrix_coefficients;                   /**< Eg,Eb,Er / Y,Cb,Cr matrix coefficients */
  int32_t  display_horizontal_size;               /**< horizontal display size */
  int32_t  display_vertical_size;                 /**< vertical display size */
  int32_t  write_sde;                             /**< write a sequence display extension every GOP, SVCD = 0! */

  int32_t  prefiltering;                          /**< blurs video out, useful for complex content with low bitrate (=0 -> disabled) */
                                                  /**< suitable values 1..15 */

  int32_t  target_size_restriction;               /**< triggers frame target size planer (-50 .. +50 percent, 0 = no restriction) */

  int32_t  user_iquant;                           /**< use non-default (user-defined) quant. matrices */
  int32_t  user_niquant;                          /**< use non-default (user-defined) quant. matrices */

  /* picture specific data (picture coding extension) */
  int32_t  dc_prec;                               /**< DC coefficient precision for intra coded blocks */
  int32_t  topfirst;                              /**< display top field first */

  int32_t  frame_pred_dct_tab[3];                 /**< frame/field prediction/dct table (I,P,B) */
  int32_t  conceal_tab[3];                        /**< use concealment motion vectors (I,P,B) */
  int32_t  qscale_tab[3];                         /**< linear/non-linear quantizaton table */
  int32_t  intravlc_tab[3];                       /**< intra vlc format (I,P,B,current) */
  int32_t  altscan_tab[3];                        /**< alternate scan (I,P,B,current) */
  int32_t  repeatfirst;                           /**< repeat first field after second field */
  int32_t  prog_frame;                            /**< progressive frame */

  int32_t  reserved11[8];                         /**< */

  /* rate control vars */
  int32_t  fixed_vbv_delay;                       /**< force a 0xffff vbv_delay */
  int32_t  min_frame_percent;                     /**< initial VBV-fullness in %, or (0x80000000 | vbv_fullness_in_bits) */
  int32_t  pad_frame_percent;                     /**< padding amount for variable bitrate mode to reach a minimum data rate */

  uint8_t  intra_q[64];                           /**< user-defined quantization tab. for intra blocks */
  uint8_t  inter_q[64];                           /**< user-defined quantization tab. for non-intra blocks */
  uint8_t  chroma_intra_q[64];                    /**< user-defined quantization tab. for intra blocks */
  uint8_t  chroma_inter_q[64];                    /**< user-defined quantization tab. for non-intra blocks */

  uint8_t  motion_search_type;                    /**< type of motion search to do, one of SEARCH_* constants */
  uint32_t frame_alignement_power_two;            /**< alignment of frame, 0..10; 0 = none, 1:2, 2:4, 3:8, 4:16, 5:32, 6:64 ... 10:1024 */

  int32_t  embed_SVCD_user_blocks;                /**< put blank SVCD scan offset blocks in the video stream */
  double   avg_bit_rate;                          /**< average bit rate for variable bitrate mode */
  double   min_bit_rate;                          /**< minmum bit rate for variable bitrate mode */
  int32_t  calc_quality;                          /**< calculate psnr */

  int32_t  reserved19;                            /**< */

  int32_t  rate_control_mode;                     /**< unused */
  int32_t  qt_noise_sensitivity;                  /**< controls ratio between intra and inter blocks (the higher the more inter blocks) */

  int32_t  reserved20;                            /**< */

  /* picture display extension */
  int32_t  write_pde;                             /**< write picture display extension */
  int32_t  frame_centre_horizontal_offset;        /**< */
  int32_t  frame_centre_vertical_offset;          /**< */

  /* suggested frame size for specific MPEG types */
  int32_t  def_horizontal_size;                   /**< horizontal resolution */
  int32_t  def_vertical_size;                     /**< vertical resolution */
};
/** @} */

/**
 * @name Feature Flags
 * These flags can be set within the features_flags encoder parameter.
 * @{
 */
/* automatically create new GOPs when appropriate, according to the source content and manage layout of GOP when necessary */
#define FEATURE_AUTO_GOP_FAST      (0x00000010L) /**< Allow P->I reassigning if appropiate (no time penality, recommended for online encoding) */
#define FEATURE_AUTO_GOP_VCSD      (0x00000020L) /**< Allow GOP planning according to scene position (refined, but time consuming) */
#define FEATURE_AUTO_GOP_SCD       (0x00000800L) /**< Scene change detection based on frame's histogram changing (similar to VCSD but faster)*/
#define FEATURE_ALL_GOPS_SHORT     (0x00000040L) /**< All GOPs will be short, i.e. starting with I(0). */
#define FEATURE_FIRST_GOP_NOSHORT  (0x00000080L) /**< The first encoded GOP will be a full gop including the B Frames at startup */

/* use the qt_noise_sensitivity setting as a noise reduction value for the entire stream */
#define FEATURE_NR_WHOLE_STREAM    (0x00000100L)

/* use RGB16..235 instead of RGB0..255 (BGR4,BGRA) and Non-Clambed YUYV */
#define FEATURE_NON_CLAMPED_CC     (0x00000200L)

/* use video-in source if exist (some special HW accelerated builds), use new API to control the Video-Source */
#define FEATURE_VIDEO_IN           (0x00000400L)

// This flag is obsolete, encoder is detached from application by default. To disable this, use FEATURE_MT_OFF.
// #define FEATURE_ENCODING_THREAD    (0x00001000L) /**< run encoding separated from application (obsolete) */
#define FEATURE_FORCE_VOBUV        (0x00010000L) /**< use VOBU-verifier on non DVD profiles */
#define FEATURE_MT_OFF             (0x00020000L) /**< turn off multithreading */

/* default field-dominance for whole video-sequence */
/* {0,0}-undefined, {1,0} top-first, {0,1}-bottom first, {1,1}-progressive */
#define FEATURE_TOP_FIELD_FIRST    (0x00100000L)
#define FEATURE_BOT_FIELD_FIRST    (0x00200000L)

#define FEATURE_FIXED_FRAME_SIZE   (0x01000000L) /**< every frame is coded with constant size of bits (bps/fps) */
#define FEATURE_SMPTE_328M         (0x02000000L) /**< place SMPTE 328M data in the stream */

/* minimize VBV activity in CBR mode, useful for transport stream muxing with tight conditions */
/* this will limit the minimum quantization values under some conditions with the aim of       */
/* never coming close to a VBV underflow                                                       */
#define FEATURE_MIN_VBV_ACTIVITY   (0x04000000L)
/** @} */

/**
 * @name User Quantization Matrix Flags
 * These flags can be set within the user_iquant and user_niquant encoder parameters.
 * @{
 */
#define USE_LUMA_QUANT_MATRIX      (0x00000001L)
#define USE_CHROMA_QUANT_MATRIX    (0x00000002L)
/** @} */

typedef struct tag_frame_v_tt
{
  uint8_t     *pSource;
  int32_t     lSrcLineSize;
  uint32_t    ulSrcWidth;
  uint32_t    ulSrcHeight;
  uint32_t    ulColorSpaceFourcc;
  uint32_t    ulOptFlags;
  void        *pUserData;                                                      // user data for app, maybe used in UnlockCallback
  void        (MC_EXPORT_API *pUnlockCallback)(struct tag_frame_v_tt *pData);  // callback, will be called after frame is processed
} frame_v_tt, *pframe_v_tt;


#pragma pack(pop)

/**
 * @name Motion Search Types
 * These types can be used for the motion_search_type encoder parameter.
 * @{
 */
#define SEARCH_FASTEST      0
#define SEARCH_HALF_PEL     1
#define SEARCH_MODE_A       2
#define SEARCH_MODE_B       4
#define SEARCH_MODE_C       8
#define SEARCH_RIGOROUS    16
#define SEARCH_DIAMOND     17
/** @} */

/**
 * @name Ratecontrol Modes
 * These modes can be used for the rate_control_mode encoder parameter.
 * @{
 */
#define RC_MODE_FAST        0
#define RC_MODE_1           1
#define RC_MODE_LAST        2
#define RC_MODE_128       128
/** @} */

// deinterlacing modes
#define DEINTERLACE_NONE            0
#define DEINTERLACE_ON              1
//////////////////////////////////////
//// future modes, not yet implemented
#define DEINTERLACE_USETOPFIELD     1
#define DEINTERLACE_USEBOTTOMFIELD  2
#define DEINTERLACE_USEBOTHFIELDS   3
//// future modes, not yet implemented
//////////////////////////////////////


/**
 * @name Performance Modes
 * These modes are used with the VideoPerformance API function.
 * @{
 */
#define PERF_OFFLINE    0
#define PERF_ONLINE     1
#define PERF_MOTIONAREA 2
/** @} */

#if defined (__cplusplus)
extern "C" {
#endif

/**
 * @brief mpegOutVideoDefaults fill settings structure with default values.
 * @param[out] set        pointer to the settings structure.
 * @param[in]  video_type type used for loading default values (e.g. MPEG_DVD)
 * @param[in]  PAL        video format, 1 = PAL, 0 = NTSC
 * @return                returns type describing character string or NULL if video type is not supported.
 *
 * @code
 * struct mpeg_v_settings set = {0};
 *
 * mpegOutVideoDefaults(&set, MPEG_DVD, VM_PAL);
 * @endcode
 */
char * MC_EXPORT_API mpegOutVideoDefaults(struct mpeg_v_settings *set, int32_t video_type, int32_t PAL);

/**
 * @brief mpegOutVideoPerformance adjust settings for quality/perfornace related purposes
 * @param[out] set        pointer to the settings structure.
 * @param[in]  mode       can be PERF_ONLINE, PERF_OFFLINE or PERF_MOTIONAREA
 * @param[in]  level      performance/quality level
 * @note                  this function should be called immediately before calling mpegOutVideoNew.
 *
 * @code
 * struct mpeg_v_settings set = {0};
 *
 * mpegOutVideoDefaults(&set, MPEG_DVD, VM_PAL);
 *
 * ... changing resolution etc. ...
 *
 * mpegOutVideoPerformance(&set, PERF_OFFLINE, 16);
 * @endcode
 */
void MC_EXPORT_API mpegOutVideoPerformance(struct mpeg_v_settings *set, int32_t mode, int32_t level, int32_t reserved);


#define INSTANCE_OPT_ACC_OFF 0x00000001

/**
 * @brief mpegOutVideoNew create encoder instance.
 * @param[in] get_rc     pointer to set of callbacks used for memory allocation, printing messages etc.
 * @param[in] set        pointer to the settings structure.
 * @param[in] options    option flags
 * @param[in] cpu        cpu flags
 * @return               returns a pointer to an encoder instance, used for futher functionality
 *
 * @code
 * ...
 * mpegvenc_tt *instance = mpegOutVideoNew(get_rc, &set, 0, 0xFFFFFFFF, 0, 0);
 * @endcode
 */
mpegvenc_tt * MC_EXPORT_API mpegOutVideoNew(void                         *(MC_EXPORT_API *get_rc)(const char* name),
                                            const struct mpeg_v_settings *set,
                                            int32_t                       options,
                                            int32_t                       cpu,
                                            int32_t                       frame0,
                                            int32_t                       nframes);

/**
 * @brief mpegOutVideoFree destroy an encoder instance.
 * @param[in] instance   pointer to encoder instance.
 */
void MC_EXPORT_API mpegOutVideoFree(mpegvenc_tt *instance);


// call to initialize the video encoder for an encoding session, this 
// function must be called before the PutFrame function is called
//
//  inputs:
//     instance: a pointer to a created mpegvenc_tt-object
//     options_flags: 1-UseExternalFramebuffer (I420 & YV12 only), 2-UsePreprocessing Filter
//     videobs:  a pointer to a initilized bitstream-object
//
//  outputs: none
//  return: mpegOutErrNone if successful, mpegOutError or mpegOutDecline if not
//

#define INIT_OPT_EXTERN_FRM_BUF 0x00000001
#define INIT_OPT_NR_FILT        0x00000002
#define INIT_OPT_AUTHENT        0x00000010

#if defined (RC_2VBR)
 #define INIT_OPT_VBR_TWO_PASSES  0x00000800
 #define INIT_OPT_VBR_ANALYSE     0x00000900
 #define INIT_OPT_VBR_ENCODING    0x00000F00
 #define INIT_OPT_VBR_PASSES_MASK 0x00000F00
#endif

#define INIT_OPT_VBR_EXT_STORAGE 0x00000100 /**< must be not disabled by RC_2VBR to keep binary compatibility */


#if !defined (__FRAME_TT_INCLUDED__)
#define __FRAME_TT_INCLUDED__
typedef struct
{
  uint32_t       width;
  uint32_t       height;
  uint32_t       four_cc;
  uint32_t       state;
  unsigned char *plane[4];
  int32_t        stride[4];
  void           (MC_EXPORT_API *done)(void *this_object);
  void          *reserved1;
  uint32_t       reserved2;
  uint32_t       reserved3;
} frame_tt;
#endif


// the parameters exported about encoded frame or stream_end-state
// the structure is owned by encoder and valid during
// done() call only, application must copy the necessary
// data from this structure

typedef struct au_report_struct
{
  uint32_t support_flags;         // flag to show filled fields in this structure
  void    *application_pointer;   // not handled by encoder (stored only)
  uint32_t application_parameter; // not handled by encoder (stored only)

  uint32_t vbv_state; // state of vbv-buffer, bits
  int32_t  video_in_frame; // size of video-payload, bits
  int32_t  bits_in_frame;  // size of frame in stream (headers + video + padding + etc.)
  int32_t  pict_type;       // 1:I, 2:P, 3:B
  int32_t  temp_ref, temp_ref_I; //temporal reference and temporal reference of I-frame in this GOP
  int32_t  c_frame_nr, c_frame_nr_I; //frame number in coded video, last I-frame number in coded video

// can be used to create quality-bar, worstness = avg_quant*enc_comp;
// suggest to use (scala 0..100) 100/(1+log(avg_quant*enc_comp))
  int32_t  avg_quant; // 1..62(MPEG1,MPEG2) or 112(MPEG2)  average quantization, depends on
                 // the bit rate and content of the video-stream
  int32_t  avg_comp;  // 1..2048 average frame-complexity (usually near 350)
  int32_t  enc_comp;  // 1..2048 average misprediction-complexity (usually: P:150, B:60)
  int32_t  avg_quality; // 0..48 average estimated quality (dB, relative to frame-complexity)

} au_report_tt;


#define INIT_OPT_START_PAR        0x00002000
struct opt_startup_par
{
  int32_t  reserved0;
  int32_t  reserved1;
  int32_t  temp_ref_0; // temp_ref of frame0-frame (i.e. 0-means start new GOP)
  int32_t  temp_ref_I; // temp_ref of I-frame in continued GOP
  uint32_t vbv_state;
  int32_t  reserved[3];
  frame_tt reference_frame;
};

#define INIT_OPT_CHAPTER_LIST    0x00001000
struct chapter_position
{
  int32_t frame_nr;
  int32_t flags;
};

#define CHAPTER_OPEN_GOP       (0x00000001L)
#define CHAPTER_SHORT_GOP      (0x00000002L)
#define CHAPTER_FRAME_NR       (0x00000004L) // change the timecode at this point of the stream to the timecode corresponding to the given frame_nr
#define CHAPTER_FRAME_NR_MASK  (0xFFFFFF00L)
#define CHAPTER_REARRANGE_GOPS (0x00000010L) // rearrange preceding GOPs for getting gop length as equal as possible
#define CHAPTER_END_OF_LIST    (~0L)



// user data options
#define INIT_OPT_UD_FIRST_SEQHDR       0x00010000        // put user data after the first sequence hdr
#define INIT_OPT_UD_ALL_SEQHDR         0x00020000        // put user data after all sequence hdrs

// sr options
#define INIT_OPT_FAST_SR               0x10000000        // do fast smartrendering (SR copy), if SR is possible 
//////////////////////////////////////
//// future modes, not yet implemented
#define INIT_OPT_FAST_SR_REQUANT       0x20000000        // NOT IMPLEMENTED YET !!!
//////////////////////////////////////

#if defined (API_EXT_PARAM_LIST)
// API-extension to give metadata-stream-pointer to encoder
int32_t MC_EXPORT_API mpegOutVideoInit(mpegvenc_tt *instance, bufstream_tt *videobs, int32_t options_flags, void **opt_ptr);
#else
int32_t MC_EXPORT_API mpegOutVideoInit(mpegvenc_tt *instance, bufstream_tt *videobs, int32_t options_flags);
#endif


// call to finish encoding session, set abort non-zero if encoding is being
// aborted.
//
//  inputs: zero - finish any leftover video and clean up, else just clean up
// outputs: encoded frame if needed
//  return: mpegOutErrNone if successful, mpegOutError if not
//

int32_t MC_EXPORT_API mpegOutVideoDone(mpegvenc_tt *instance, int32_t abort);


/* Visual Content Scene Detection (VCSD) */

/* enumeration of different detected content-types */

#define VCSD_FLAGS_NONE    0x00000000            /**< no content-change was detected */
#define VCSD_FLAGS_SCENE   0x00000001            /**< this frame starts a new scene (cut) */
#define VCSD_FLAGS_CUT     VCSD_FLAGS_SCENE      /**< this frame starts a new scene (cut) */
#define VCSD_FLAGS_FLASH   0x00000002            /**< this frame has content speciality, next frame is similar to previous frame */
/* will be more if implemented */
#define VCSD_FLAGS_MASK    0x0000000F            /**< mask of content-type enumeration */

#define VCSD_FLAGS_TC_CUT  0x00000100            /**< this frame has timecode discontinuity, probably there is content change too */


#define VCSD_STATUS_NONE    0                    /**< handle as usual stream */
#define VCSD_STATUS_SC0     1                    /**< this place is prefferable to start GOP */
#define VCSD_STATUS_SC1     2                    /**< try to place GOP here */
#define VCSD_STATUS_CHAPTER 3                    /**< force to start new closed GOP */



/* online frame skipping options */
#define OPT_SKIP_MASK   (0x0000000FL)
#define OPT_SKIP_1_B    (1)
#define OPT_SKIP_2_B    (2)
#define OPT_SKIP_ALL_B  (3)
#define OPT_SKIP_ALL_PB (4)
#define OPT_SKIP_ABORT_VBV_UNDERFLOW (13)        /**< encoder aborts at vbv underflow */
#define OPT_SKIP_ABORT (14)                      /**< encoder aborts once encoder plans to skip a frame */
#define OPT_SKIP_NEVER (15)                      /**< disables online skip decision, only skips frames if requantization fails to avoid vbv underflow */

/* field-dominance for current frame */
/* {0,0}-undefined, {1,0} top-first, {0,1}-bottom first, {1,1}-progressive */
#define OPT_TOP_FIELD_FIRST    (0x00000010L)
#define OPT_BOT_FIELD_FIRST    (0x00000020L)

#define OPT_INSERT_FRAME (0x00000100L)
#define OPT_LINE_FILTER  (0x00000200L)
#define OPT_INV_AUTO_GOP (0x00000400L) /* invert of automatic GOP placement feature */


#if defined (API_EXT_PARAM_LIST)
#define OPT_EXT_PARAM_MASK      (0xFFFFF000L)    /**< mask to all ext parameters */

#define OPT_EXT_PARAM_FRM_ORG   (0x00001000L)    /**< show original frame */
#define OPT_EXT_PARAM_FRM_ENC   (0x00002000L)    /**< show encoded frame */
#define OPT_EXT_PARAM_SHOW_ONLY (0x00004000L)    /**< don't encode, show only */
#define OPT_EXT_PARAM_FRM_PRC   (0x00008000L)    /**< show preprocessed frame */


#define OPT_EXT_PARAM_CONTENT   (0x00080000L) //data about current frame-content
typedef struct
{
  // filled by application to request frame-level features

  // flags marking filled fields in this structure
  uint32_t  flags;

  void     *application_pointer;   // not handled by encoder (stored only)
  uint32_t  application_parameter; // not handled by encoder (stored only)
  // called by encoder after AccessUnit containing this frame is stored
  void      (MC_EXPORT_API *application_report)(au_report_tt *au_state);

  int32_t   reserved[128-6]; //reserved, must be zero'ed
} ext_param_content_tt;


#define OPT_EXT_PARAM_TARGET_VBV (0x01000000L)    /**< target a specific VBV state within given frame interval */
typedef struct tag_target_VBV_data
{
  uint32_t API_version;                           /**< Used to detect version and size of struct in future */
  uint32_t VBV_bits;                              /**< VBV number of bits to have withing specified number of frames */
  uint32_t frames_togo;                           /**< Number of frames till VBV state specified above should be reached */
} target_VBV_data_tt;


#define OPT_EXT_PARAM_CONSTRAIN_VBV (0x02000000L) /**< stay beyond a specific VBV state within given frame interval */
typedef struct tag_constrain_VBV_data
{
  uint32_t API_version;                           /**< Used to detect version and size of struct in future */
  uint32_t VBV_bits;                              /**< VBV number of bits to have withing specified number of frames */
  uint32_t frames_togo;                           /**< Number of frames till VBV state spec */
  uint16_t percentage;                            /**< Assumed variation percentage for framesize during bitrate planning */
} constrain_VBV_data_tt;


#define OPT_EXT_PARAM_VCSD_DATA (0x00100000L)
typedef struct tag_VCSD_data
{
  uint32_t  API_version;                                          /**< used to make API backwards compatible */
  void      (MC_EXPORT_API *app_callback)(struct tag_VCSD_data*); /**< callback to application from encoder */
  void     *app_ptr;                                              /**< from application, just cached in encoder */
  uint32_t  app_info;                                             /**< from application, just cached in encoder */

  uint32_t  input_flags;                                          /**< content flags known at the of frame-submit */
  uint32_t  reserved0[3];

  uint32_t  VCSD_status;                                          /**< suggested level of handling (VCSD_STATUS_XXXX)*/
  uint32_t  chapter_flags;                                        /**< the same content as used in chapter-list, if status is VCSD_STATUS_CHAPTER */
  uint32_t  output_flags;                                         /**< flags set by VCSD */
  uint32_t  confidence0;                                          /**< confidence fields set by VCSD */

  uint32_t  reserved1[4];
} VCSD_data_tt;


#define OPT_EXT_PARAM_STOP_DATA (0x00020000L)                     /**< not implemented */
typedef struct
{
  uint32_t reserved1;
  uint32_t reserved2;
  uint32_t vbv_state;
  uint32_t reserved3;
} stop_data_tt;


#define OPT_EXT_PARAM_RAW_DATA  (0x00040000L)
typedef struct
{
  uint32_t raw_data_flags;
  uint32_t reserved2;
  unsigned char *raw_frame_data;
  uint32_t raw_frame_size;
  uint32_t vbv_state;
  uint32_t reserved3;
  uint32_t reserved4;
  uint32_t reserved5;
} raw_frame_data_tt;



#define RAW_DATA_FLAGS_FIFO_DIRECT (0x01000000)
#define RAW_FRAME_GUARD 1024
#define RAW_IGNORE_FAST_SR         (0x80000000)  /**< ignore fast sr mode for specific frame */


#define FRM_STATE_FILLED      (0x0020)
#define FRM_STATE_DONE        (0x0100)
#define UD_STATE_DONE         (0x0100)

#define OPT_EXT_PARAM_UD      (0x00010000L)
#if defined (API_UD)
typedef struct tag_user_data_tt
{
  uint32_t       state;
  void           (MC_EXPORT_API *done)(struct tag_user_data_tt *p);
  uint32_t       udata_len;
  unsigned char *udata;
} user_data_tt;
#endif

#define OPT_EXT_PARAM_TIMESTAMPS (0x10000000L)   /**< Get stream time from entry stream */
typedef struct
{
  int64_t  rtStart;
  int64_t  rtStop;
  int32_t  skipped_frames;
  uint32_t flags;
} sample_info_t;

#define OPT_EXT_PARAM_BITRATE (0x20000000L)
typedef struct
{
  int32_t MaxBitrate;
  int32_t AvgBitrate;
  int32_t MinBitrate;
} bitrate_info_t;

#endif // API_EXT_PARAM_LIST


// call to encode video
//
//  inputs: 
//    instance :a pointer to a filled in mpegOutInfo structure
//    optFlags : reserved
// 
// outputs: encoded frame
//  return: mpegOutErrNone if successful, mpegOutError or mpegOutDecline if not

#if defined (API_EXT_PARAM_LIST)
// API-extension to give additional parameter-pointer to encoder
int32_t MC_EXPORT_API mpegOutVideoPutFrame(mpegvenc_tt    *instance,
                                           unsigned char  *pb_src,
                                           int32_t         stride,
                                           uint32_t        width,
                                           uint32_t        height,
                                           uint32_t        fourcc,
                                           uint32_t        opt_flags,
                                           void          **ext_info);
#else
int32_t MC_EXPORT_API mpegOutVideoPutFrame(mpegvenc_tt   *instance,
                                           unsigned char *pb_src,
                                           int32_t        stride,
                                           uint32_t       width,
                                           uint32_t       height, 
                                           uint32_t       fourcc,
                                           uint32_t       opt_flags);
#endif


// the same as mpegOutVideoPutFrame, but with built-in RGB4 colorspace
//

int32_t MC_EXPORT_API mpegOutVideoPut(mpegvenc_tt *instance, unsigned char *videoBuffer);



// get maximal bitrate achieved on encoding session
//

int32_t MC_EXPORT_API mpegOutVideoGetMaxBitrate(mpegvenc_tt *instance);



// call to encode video
// outputs: encoded frame

#if defined (API_EXT_PARAM_LIST)
// API-extension to give additional parameter-pointer to encoder
int32_t MC_EXPORT_API mpegOutVideoPutFrameV(mpegvenc_tt *instance, pframe_v_tt pframe_v, void **ext_info);
#else
int32_t MC_EXPORT_API mpegOutVideoPutFrameV(mpegvenc_tt *instance, pframe_v_tt pframe_v);
#endif



// call to get the settings errors/warnings in a mpeg_v_settings structure
// use the get_rc callback to provide an err_printf callback to get error messages
// that can be localized
//

int32_t MC_EXPORT_API mpegOutVideoChkSettings(void *(MC_EXPORT_API *get_rc)(const char* name), const struct mpeg_v_settings *set, uint32_t options, void *app);


APIEXTFUNC MC_EXPORT_API mpegOutVideoGetAPIExt(uint32_t func);

#if defined (__cplusplus)
}
#endif

/** @} */

#endif // #if !defined (__ENC_MP2V_API_INCLUDED__)

