/********************************************************************
 Created: 2008/03/11 
 File name: demux_mxf_guid.h
 Purpose: GUIDs for MXF Demuxer DS Filter

 Copyright (c) 2005-2008 MainConcept GmbH. All rights reserved.

 This software is the confidential and proprietary information of
 MainConcept GmbH and may be used only in accordance with the terms of
 your license from MainConcept GmbH.

*********************************************************************/

#ifndef _mxfdemux_guid_h_
#define _mxfdemux_guid_h_


////////////////////////////////////////////////////////////

#define MXFDEMUXER_FILTER_MERIT   MERIT_PREFERRED

///////////////////////////////////////////////////////////////
// {5E20C1E1-950D-4fe0-8AA9-E2251FB813A7}
static const GUID CLSID_MainConceptMXFDemuxer = 
{ 0x5e20c1e1, 0x950d, 0x4fe0, { 0x8a, 0xa9, 0xe2, 0x25, 0x1f, 0xb8, 0x13, 0xa7 } };

// {1D8299BF-3016-4818-82A6-75FC7D19D95E}
static const GUID CLSID_MainConceptMXFDemuxer_PropPage = 
{ 0x1d8299bf, 0x3016, 0x4818, { 0x82, 0xa6, 0x75, 0xfc, 0x7d, 0x19, 0xd9, 0x5e } };

// {6CE952C0-97A8-4b3a-B538-E78B6115D38F}
static const GUID CLSID_MainConceptMXFDemuxer_AboutPropPage = 
{ 0x6ce952c0, 0x97a8, 0x4b3a, { 0xb5, 0x38, 0xe7, 0x8b, 0x61, 0x15, 0xd3, 0x8f } };

///////////////////////////////////////////////////////////////

#endif //_mxfdemux_guid_h_
