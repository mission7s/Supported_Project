//////////////////////////////////////////////////////////////////////////
//
//	file name:	demux_mxf_mc.h
//
///////////////////////////////////////////////////////////////////////////////
//
//  Copyright (c) 2008-2009 MainConcept GmbH
//  All rights are reserved.  Reproduction  in whole or  in part is  prohibited
//  without the written consent of the copyright owner.
//
//  MainConcept GmbH reserves the right  to make changes to this software program
//  without notice  at any time.  MainConcept GmbH makes no warranty,  expressed,
//  implied or statutory, including but not limited to  any implied warranty of
//  merchantability of fitness for any particular purpose.
//  MainConcept GmbH  does not represent  or warrant that  the programs furnished
//  hereunder are free of infringement of any third-party patents, copyright or
//  trademark.
//  In no event shall MainConcept GmbH be liable for any incidental, punitive, or
//  consequential damages of any kind  whatsoever arising from the use of these
//  programs.
//
///////////////////////////////////////////////////////////////////////////////
//
//  Purpose: The definition of the MainConcept MXF Demultiplexer parameter CLSIDs
//
///////////////////////////////////////////////////////////////////////////////

#ifndef __MXFDEMUX_HEADER__
#define __MXFDEMUX_HEADER__


//========================================================================
//						FILTER PARAMETERS UIDS
//========================================================================

// {89238DAE-29F0-4AFF-8BA9-B3E6285DFD85}
static const GUID EMXFDemux_SeparateAudioChannels = 
{ 0x89238dae, 0x29f0, 0x4aff, { 0x8b, 0xa9, 0xb3, 0xe6, 0x28, 0x5d, 0xfd, 0x85 } };

// {9035B248-263D-4A58-8A90-A9783D955F97}
static const GUID EMXFDemux_ParseExternalStreams = 
{ 0x9035b248, 0x263d, 0x4a58, { 0x8a, 0x90, 0xa9, 0x78, 0x3d, 0x95, 0x5f, 0x97 } };

#endif //__MXFDEMUX_HEADER__
