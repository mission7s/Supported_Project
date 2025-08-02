/********************************************************************
Created: 2008/06/03 
File name: mux_mxf_guid.h
Purpose: GUIDs for MXF Muxer

Copyright (c) 2007-2008 MainConcept GmbH. All rights reserved.

This software is the confidential and proprietary information of
MainConcept GmbH and may be used only in accordance with the terms of
your license from MainConcept GmbH.

*********************************************************************/

#ifndef _mxfmux_guid_h_
#define _mxfmux_guid_h_

#define MXFMUXER_FILTER_MERIT	MERIT_DO_NOT_USE

// {4124A375-6F3A-4449-89B1-1D6424634B45}
static const GUID CLSID_MainConceptMXFMuxer = 
{ 0x4124a375, 0x6f3a, 0x4449, { 0x89, 0xb1, 0x1d, 0x64, 0x24, 0x63, 0x4b, 0x45 } };

// {3B33A1F7-EF32-429d-A458-A1976A20507E}
static const GUID CLSID_MainConceptMXFMuxer_AboutPage = 
{ 0x3b33a1f7, 0xef32, 0x429d, { 0xa4, 0x58, 0xa1, 0x97, 0x6a, 0x20, 0x50, 0x7e } };

// {762B3DE5-3462-4472-A2B2-7765A6C3B642}
static const GUID CLSID_MainConceptMXFMuxer_PropertyPage = 
{ 0x762b3de5, 0x3462, 0x4472, { 0xa2, 0xb2, 0x77, 0x65, 0xa6, 0xc3, 0xb6, 0x42 } };

// {2996A53C-F7CC-4c68-9F65-03FB663A4FB8}
static const GUID MEDIASUBTYPE_MXF = 
{ 0x2996a53c, 0xf7cc, 0x4c68, { 0x9f, 0x65, 0x3, 0xfb, 0x66, 0x3a, 0x4f, 0xb8 } };



#endif // _mxfmux_guid_h_