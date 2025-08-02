/* ----------------------------------------------------------------------------
 * File: config_mp2m.h
 *
 * Desc: MPEG-1/2 Multiplexer Configuration API
 *
 * Copyright (c) 2009, MainConcept GmbH. All rights reserved.
 *
 * This software is the confidential and proprietary information of
 * MainConcept GmbH and may be used only in accordance with the terms of
 * your license from MainConcept GmbH.
 * ----------------------------------------------------------------------------
 */

#if !defined (__MP2M_CONFIG_API_INCLUDED__)
#define __MP2M_CONFIG_API_INCLUDED__

#include "mcapiext.h"

#include "mux_mp2.h"

#ifdef __cplusplus
extern "C" {
#endif

/**
 * The API Extension control.
 * @param func one of the following API function identifiers:
 *    MCAPI_LoadParamSet
 *    MCAPI_SaveParamSet
 *    MCAPI_ShowPages
 * @return pointer to the requested API function or NULL, if not supported.
 */
APIEXTFUNC MC_EXPORT_API MP2MConfigGetAPIExt(uint32_t func);

#ifdef __cplusplus
}
#endif

/**
 * @struct mp2m_param_set
 * This structure is used as parameter set for all available API functions.
 */
struct mp2m_param_set
{
  struct  mp2muxer_set_struct params;
  struct  mp2mux_ext_set_struct params_ext;
  int32_t reserved[1024-80/4];
};

/**
 * @name GUI Options
 * These options are supported by ShowPages API.
 * @{
 */
#define MP2M_PAGES_BASIC             0x00000001  /**< display the basic settings page */
#define MP2M_PAGES_ALL               0x00000001  /**< display all of the above pages */

#define MP2M_PAGES_LOADSAVE          0x00000010  /**< display the load/save buttons */
#define MP2M_PAGES_NOINITCHECK       0x00000020  /**< do not check the validity of the setting at function start */
#define MP2M_PAGES_REDWARNINGS       0x00000040  /**< display any validation warnings & errors */

#define MP2M_PAGES_BANNER_OFF        0x00001000  /**< do not display codec banner */
#define MP2M_PAGES_DISABLE_PRESET    0x00002000  /**< disable preset gui (used e.g. in Encoder Application) */

#define MP2M_PAGES_QT_APPLICATION    0x10000000  /**< caller application is QT (not MFC) */
/** @} */

#endif // __MP2M_CONFIG_API_INCLUDED__
