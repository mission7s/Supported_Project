/* ----------------------------------------------------------------------------
 * File: dec_mpa.h
 *
 * Desc: MPEG Audio (Layer 1/2) Decoder API
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */
 
#if !defined (__DEC_MPA_API_INCLUDED__)
#define __DEC_MPA_API_INCLUDED__

#include "bufstrm.h"
#include "mcdefs.h"
#include "mcapiext.h"

#ifdef __cplusplus
#define MPEGDEC_API extern "C" 
#else
#define MPEGDEC_API extern 
#endif


/////////////////////////////////////////////////
// wrapper functions for streaming interface
typedef struct mpeg_a_decoder mpegadec_tt;

MPEGDEC_API mpegadec_tt * MC_EXPORT_API new_audio_decoder(void);
MPEGDEC_API int32_t MC_EXPORT_API free_audio_decoder(mpegadec_tt *a_dec);
MPEGDEC_API int32_t MC_EXPORT_API init_audio_decoder(mpegadec_tt *a_dec, uint8_t *src, uint32_t src_size);
MPEGDEC_API uint32_t MC_EXPORT_API get_audio_samples(mpegadec_tt *a_dec, uint8_t *dst, int32_t *dst_size, uint8_t *src, int32_t src_size);
MPEGDEC_API uint32_t MC_EXPORT_API get_audio_state(mpegadec_tt *a_dec);
MPEGDEC_API struct aud_frame_hdr * MC_EXPORT_API get_audio_header(mpegadec_tt *a_dec);
MPEGDEC_API void MC_EXPORT_API reset_audio_decoder(mpegadec_tt *a_dec);

// wrapper functions for streaming interface
/////////////////////////////////////////////////


/////////////////////////////////////////////////
// open MPEG audio stream, returns a bufstream interface
MPEGDEC_API bufstream_tt *MC_EXPORT_API open_MPEGin_Audio_stream(void);
MPEGDEC_API bufstream_tt *MC_EXPORT_API open_MPEGin_Audio_stream_ex(void *(MC_EXPORT_API *get_rc)(const char* name), int32_t reserved1, int32_t reserved2);

MPEGDEC_API APIEXTFUNC MC_EXPORT_API MPEGin_Audio_GetAPIExt(uint32_t func);

#endif // #if !defined (__DEC_MPA_API_INCLUDED__)

