//////////////////////////////////////////////////////////////////////////
//
//  file name:  mux_mp2_mc.h
//
///////////////////////////////////////////////////////////////////////////////
//
//  Copyright (c) 2008-2011 MainConcept GmbH
//  All rights are reserved.  Reproduction  in whole or  in part is  prohibited
//  without the written consent of the copyright owner.
//
//  MainConcept GmbH reserves the right  to make changes to this software program
//  without notice  at any time.  MainConcept GmbH makes no warranty,  expressed,
//  implied or statutory, including but not limited to  any implied warranty of
//  merchantability of fitness for any particular purpose.
//  MainConcept GmbH does not represent  or warrant that  the programs furnished
//  hereunder are free of infringement of any third-party patents, copyright or
//  trademark.
//  In no event shall MainConcept GmbH be liable for any incidental, punitive, or
//  consequential damages of any kind  whatsoever arising from the use of these
//  programs.
//
///////////////////////////////////////////////////////////////////////////////
//
//  Purpose: The definition of the MainConcept Mpeg-2 Muxer filter's CLSIDs of its parameters
//
///////////////////////////////////////////////////////////////////////////////

#ifndef __MPEG2MUX_FILTER_PROPID__
#define __MPEG2MUX_FILTER_PROPID__


//Properties GUIDs


///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// 
// MUXER object.
//
// Muxer operations
//
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//            GUID             Value Type        Range        Default        Description
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

static const GUID MCMux_Program =
{0xbeb95059, 0xef42, 0x4599, {0x8b, 0x5e, 0x54, 0x3c, 0x31, 0xc, 0xc1, 0x5f}};

static const GUID MCMux_Stream =
{0xde798a3e, 0x5e4d, 0x484f, {0xaa, 0x3, 0x1d, 0xed, 0x84, 0x75, 0x6d, 0xdb}};


// MCMux_GetNextProgram        VT_UNKNOWN        [0, IUnk]    0              Retreve next program. Value = 0 return the first program.
// {197745C4-A403-44de-89C3-969B127901F3}
static const GUID MCMux_GetNextProgram =
{0x197745c4, 0xa403, 0x44de, {0x89, 0xc3, 0x96, 0x9b, 0x12, 0x79, 0x1, 0xf3}};

// MCMux_CreateProgram        VT_UNKNOWN         -            0              Create program.
// {1C10A3F8-98AA-45a7-8332-3E82640C64AA}
static const GUID MCMux_CreateProgram = 
{0x1c10a3f8, 0x98aa, 0x45a7, {0x83, 0x32, 0x3e, 0x82, 0x64, 0xc, 0x64, 0xaa}};

// MCMux_DestroyProgram        VT_UNKNOWN        -            0              Destroy program.
// {06250D30-F7D6-4f5c-A4B4-36170F3FE552}
static const GUID MCMux_DestroyProgram = 
{0x6250d30, 0xf7d6, 0x4f5c, {0xa4, 0xb4, 0x36, 0x17, 0xf, 0x3f, 0xe5, 0x52}};



// Muxer properties
//
//            GUID              Type         Range         Default     Description
//------------------------------------------------------------------------------------------------------
//

// MCMux_OutputStreamType       VT_I4        [enum]           2        2 = RESULT_STREAM_TRANSPORT value in OutputStreamType_t enum below
// {6E7564E3-05FA-417a-AA8E-50E474537EC3}
static const GUID MCMux_OutputStreamType = 
{0x6e7564e3, 0x5fa, 0x417a, {0xaa, 0x8e, 0x50, 0xe4, 0x74, 0x53, 0x7e, 0xc3}};

// MCMux_RequiredBitrate        VT_I4        [0 - 100M]       0        Destination mux bit rate value, bits/sec. If 0 the bit rate is estimated automatically based on stream rates
// {94E294E0-8B4C-40df-B429-B43B3F2BE4E7}
static const GUID MCMux_RequiredBitrate = 
{0x94e294e0, 0x8b4c, 0x40df, {0xb4, 0x29, 0xb4, 0x3b, 0x3f, 0x2b, 0xe4, 0xe7}};

// MCMux_PCR_Interval           VT_I4        [10 - 250 ms]    50       Time interval between two consecutive PCR stamps. For TS only
// {4F6F3CCD-989A-4318-B9F7-FC605C7EDFED}
static const GUID MCMux_PCR_Interval = 
{0x4f6f3ccd, 0x989a, 0x4318, {0xb9, 0xf7, 0xfc, 0x60, 0x5c, 0x7e, 0xdf, 0xed}};

//!! Obsolete. Do not use. Set the output profile instead (MCMux_OutputStreamType).
// MCMux_Compatibility_PS       VT_I4        [0,1,2]          0        Compatibility: 0=None, 1=DVD, 2=SVCD
// {6165514A-BF3D-40b3-BB2C-D97BA344850A}
static const GUID MCMux_Compatibility_PS = 
{0x6165514a, 0xbf3d, 0x40b3, {0xbb, 0x2c, 0xd9, 0x7b, 0xa3, 0x44, 0x85, 0xa}};

// MCMux_TransportStreamID      VT_I4        [-1-0xFFFF]      0        16-bit field that serves as a label to identify the Transport Stream among other streams in a network
// {6C376C4D-D6B9-40ea-AD1F-A70C7948A4E9}                              set to -1 for a computed value
static const GUID MCMux_TransportStreamID = 
{0x6c376c4d, 0xd6b9, 0x40ea, {0xad, 0x1f, 0xa7, 0xc, 0x79, 0x48, 0xa4, 0xe9}};

// MCMux_NetworkID              VT_I4        [-1-0xFFFF]      0        16-bit field that serves as a label to identify the netwrok
// {C35BAA13-C01C-4da5-A5F9-3275F4018A08}                              set to -1 for a computed value
static const GUID MCMux_NetworkID = 
{ 0xc35baa13, 0xc01c, 0x4da5, { 0xa5, 0xf9, 0x32, 0x75, 0xf4, 0x1, 0x8a, 0x8 } };

// MCMux_OutputBufSize          VT_I4        [2K-1MB]         64K      The size of output buffer, bytes
// {6BB968B3-7E26-44fe-ADB2-D0C81C96E304}
static const GUID MCMux_OutputBufSize = 
{0x6bb968b3, 0x7e26, 0x44fe, {0xad, 0xb2, 0xd0, 0xc8, 0x1c, 0x96, 0xe3, 0x4}};

// MCMux_AutoCreatePins         VT_I4        [0,1]            1        This flag specifies whether filter creates pins automatically, or pins are created by user's request only 
// {EFA4CA3D-E626-47f4-A045-4F717175962E}
static const GUID MCMux_AutoCreatePins = 
{0xefa4ca3d, 0xe626, 0x47f4, {0xa0, 0x45, 0x4f, 0x71, 0x71, 0x75, 0x96, 0x2e}};

// MCMux_PaddingControl         VT_I4        [0,1]            1        This flag enables / disables padding in the output stream 
// {218C3E56-54FC-43fe-87AC-39D3EE2AB3BB}
static const GUID MCMux_PaddingControl = 
{0x218c3e56, 0x54fc, 0x43fe, {0x87, 0xac, 0x39, 0xd3, 0xee, 0x2a, 0xb3, 0xbb}};

// MCMux_TS_Outpack_Size        VT_I4        [1,500]          5        Number of TS packets to combine at the output pin before being sent to a downstream filter. Valid for TS only.
// {2394EEE2-51FD-4169-96D1-74D9E45B3343}
static const GUID MCMux_TS_Outpack_Size =
{0x2394eee2, 0x51fd, 0x4169, {0x96, 0xd1, 0x74, 0xd9, 0xe4, 0x5b, 0x33, 0x43}};

// MCMux_OutputBitrate          VT_I4        -                0        For statistic only. Value of TS bit rate, bits/sec
// {762F0204-DB00-44e4-9928-EF7828DB9E5F}
static const GUID MCMux_OutputBitrate =
{0x762f0204, 0xdb00, 0x44e4, {0x99, 0x28, 0xef, 0x78, 0x28, 0xdb, 0x9e, 0x5f}};

// MCMux_MuxTime                VT_I8        -                -        Current system stream time, read only
// {A32C0F2B-37FE-4417-B469-349C3C271E88}
static const GUID MCMux_MuxTime =
{0xa32c0f2b, 0x37fe, 0x4417, {0xb4, 0x69, 0x34, 0x9c, 0x3c, 0x27, 0x1e, 0x88}};

// MCMux_PaddingStatistics      VT_I8        -                0        Padding given by muxer in percents to payload data, read ony
// {BF817BCE-199F-47d9-8641-B95D263381F0}
static const GUID MCMux_PaddingStatistics =
{0xbf817bce, 0x199f, 0x47d9, {0x86, 0x41, 0xb9, 0x5d, 0x26, 0x33, 0x81, 0xf0}};

// MCMux_PSI_Repetition_Rate    VT_I4        [40,36000000]    100      PAT / PMT repetition rate     
static const GUID MCMux_PSI_Repetition_Rate = 
{ 0x220290c1, 0x7150, 0x4ec6, {0xb0, 0x4d, 0x2b, 0xa0, 0xdb, 0x7a, 0x61, 0xad} };

// MCMux_Graph_Time             VT_I8        -                -        Current graph time, read only
// {B2DE6A39-13B1-4cea-9A7D-F78ECA78B1F6}
static const GUID MCMux_Graph_Time = 
{ 0xb2de6a39, 0x13b1, 0x4cea, { 0x9a, 0x7d, 0xf7, 0x8e, 0xca, 0x78, 0xb1, 0xf6 } };

// MCMux_ConnectOnlyOnPES       VT_I4        [0,1]            0        Only connect with PES sources
// {B48E5C56-CA5D-44d2-8EA3-921DE8559EB9}
static const GUID MCMux_ConnectOnlyOnPES = 
{ 0xb48e5c56, 0xca5d, 0x44d2, { 0x8e, 0xa3, 0x92, 0x1d, 0xe8, 0x55, 0x9e, 0xb9 } };

// This parameter is effective for PS-profiles only. Sets the sector size (PS pack size including PES).
// It also affects PES lengths of all streams being multiplexed - they all are set to the value of this parameter minus PS pack hdr size.
// MCMux_SectorSize             VT_I4        [0,64K]          0        Sector size in bytes, 0 means wrap frames in a PES packet
// {060E9757-5FE8-4f2e-9492-570843FABAB6}
static const GUID MCMux_SectorSize = 
{ 0x60e9757, 0x5fe8, 0x4f2e, { 0x94, 0x92, 0x57, 0x8, 0x43, 0xfa, 0xba, 0xb6 } };

// MCMux_LoadDescriptor         VT_BYREF | VT_UI1             NULL     Pointer to a si_descriptor_struct defined below
// {7074F9D9-8885-4220-88D0-B04E171788EF}
static const GUID MCMux_LoadDescriptor = 
{ 0x7074f9d9, 0x8885, 0x4220, { 0x88, 0xd0, 0xb0, 0x4e, 0x17, 0x17, 0x88, 0xef } };

// MCMux_LoadEntry              VT_BYREF | VT_UI1             NULL     Pointer to a si_entry_struct defined below
// {3EFA325B-C749-43DA-ACF8-186C71918AAF}
static const GUID MCMux_LoadEntry = 
{ 0x3efa325b, 0xc749, 0x43da, { 0xac, 0xf8, 0x18, 0x6c, 0x71, 0x91, 0x8a, 0xaf } };

// MCMux_LoadSection            VT_BYREF | VT_UI1             NULL     Pointer to a si_section_struct defined below
// {E44CF421-A51B-4150-B4DE-645ED2CD5EEC}
static const GUID MCMux_LoadSection = 
{ 0xe44cf421, 0xa51b, 0x4150, { 0xb4, 0xde, 0x64, 0x5e, 0xd2, 0xcd, 0x5e, 0xec } };

// MCMux_PSICommit              VT_BYREF | VT_UI1             NULL     Pointer to a si_commit_struct defined below
// {C8F3BEB0-8E0A-4aa8-AD7D-778E236491B9}
static const GUID MCMux_PSICommit = 
{ 0xc8f3beb0, 0x8e0a, 0x4aa8, { 0xad, 0x7d, 0x77, 0x8e, 0x23, 0x64, 0x91, 0xb9 } };

// MCMux_WriteDiscInd           VT_I1        [0,1]            0        Set discontinuity indicator in first TS packet to 1
// {3D068D14-5902-4bcf-A083-AC3F17F0B9AE}
static const GUID MCMux_WriteDiscInd = 
{ 0x3d068d14, 0x5902, 0x4bcf, { 0xa0, 0x83, 0xac, 0x3f, 0x17, 0xf0, 0xb9, 0xae } };

// MCMuxWrite_PSI_OnceOnly      VT_I1        [0,1]            0        Write PAT/PMT only once
// {9537CDE1-E48A-4283-9E9F-50372044110A}
static const GUID MCMuxWrite_PSI_OnceOnly = 
{ 0x9537cde1, 0xe48a, 0x4283, { 0x9e, 0x9f, 0x50, 0x37, 0x20, 0x44, 0x11, 0xa } };

// MCMux_SampleTimeDelay        VT_I4        -                0        Output samples offset in ms
// {7C5DA62A-5162-48d7-9F11-0D2203C28517}
static const GUID MCMux_SampleTimeDelay = 
{ 0x7c5da62a, 0x5162, 0x48d7, { 0x9f, 0x11, 0xd, 0x22, 0x3, 0xc2, 0x85, 0x17 } };

// MCMux_VideoQueueFullness     VT_I4        -                -        Current video queue level, read only
// {E9B5B524-056B-4132-835C-A81DBBEDECF4}
static const GUID MCMux_VideoQueueFullness = 
{ 0xe9b5b524, 0x56b, 0x4132, { 0x83, 0x5c, 0xa8, 0x1d, 0xbb, 0xed, 0xec, 0xf4 } };

// MCMux_AudioQueueFullness     VT_I4        -                -        Current audio queue level, read only
// {F2B361C1-994D-4235-96B8-09922D469FCC}
static const GUID MCMux_AudioQueueFullness = 
{ 0xf2b361c1, 0x994d, 0x4235, { 0x96, 0xb8, 0x9, 0x92, 0x2d, 0x46, 0x9f, 0xcc } };

// MCMux_VideoPTS               VT_I8        -                -        Current video PTS, read only
// {B06A4815-1058-432d-A73E-82D237721BCD}
static const GUID MCMux_VideoPTS = 
{ 0xb06a4815, 0x1058, 0x432d, { 0xa7, 0x3e, 0x82, 0xd2, 0x37, 0x72, 0x1b, 0xcd } };

// MCMux_AudioPTS               VT_I8        -                -        Current audio PTS, read only
// {104C579D-5B5D-4471-BA2A-1FD47732588A}
static const GUID MCMux_AudioPTS = 
{ 0x104c579d, 0x5b5d, 0x4471, { 0xba, 0x2a, 0x1f, 0xd4, 0x77, 0x32, 0x58, 0x8a } };

// MCMux_Ignore_STD             VT_I1        [0,1]            0        Set to ignore the P-STD or T-STD model while muxing
// {814044F9-674C-4a5e-8BE3-0692D38CDC64}
static const GUID MCMux_Ignore_STD = 
{ 0x814044f9, 0x674c, 0x4a5e, { 0x8b, 0xe3, 0x6, 0x92, 0xd3, 0x8c, 0xdc, 0x64 } };

// MCMux_IgnoreTimestamps       VT_I4        [0,1]            0        Set to ignore the incoming timestamps, the muxer generates its own
// {1464D93E-E617-471e-99D5-826F085BCCC7}
static const GUID MCMux_IgnoreTimestamps = 
{ 0x1464d93e, 0xe617, 0x471e, { 0x99, 0xd5, 0x82, 0x6f, 0x8, 0x5b, 0xcc, 0xc7 } };

// MCMux_VideoUnderflows        VT_I4        -                0        The number of video overflows, read only
// {CFC049AE-02F2-409b-A9EB-9EC8DB63C416}
static const GUID MCMux_VideoUnderflows = 
{0xcfc049ae, 0x2f2, 0x409b, {0xa9, 0xeb, 0x9e, 0xc8, 0xdb, 0x63, 0xc4, 0x16}};

// MCMux_AudioUnderflows        VT_I4        -                0        The number of audio overflows, read only
// {D503FDE2-8BE6-4934-B174-3789EFF65137}
static const GUID MCMux_AudioUnderflows = 
{0xd503fde2, 0x8be6, 0x4934, {0xb1, 0x74, 0x37, 0x89, 0xef, 0xf6, 0x51, 0x37}};


// start obsolete items!

static const GUID MCMux_Overhead =
{0xa8f9850e, 0x68d5, 0x460c, {0xb9, 0x29, 0xfa, 0x74, 0x99, 0xbf, 0x28, 0xe8}};

static const GUID MCMux_SectorsDelay = 
{ 0x2bc36da2, 0xd324, 0x471a, { 0xb3, 0x5a, 0x10, 0x5f, 0xff, 0x1f, 0x66, 0xda } };

// end obsolete items!


//
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//
// PROGRAM object.
//
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//            GUID               Value Type        Range            Default        Description
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

// Program operation
//
// MCMux_GetNextStream           VT_UNKNOWN        [0, IUnk]        0              For retrieving next stream while fetching streams of program. Value = 0 return the first stream.
// {8DB05E7F-3AE4-4738-ADB2-134175DD238C}
static const GUID MCMux_GetNextStream =
{0x8db05e7f, 0x3ae4, 0x4738, {0xad, 0xb2, 0x13, 0x41, 0x75, 0xdd, 0x23, 0x8c}};

// MCMux_CreateStream            VT_UNKNOWN        [0, IUnk]        0              Create stream.
// {C91DD135-569A-4f48-802D-B1E0BE15E1D5}
static const GUID MCMux_CreateStream = 
{0xc91dd135, 0x569a, 0x4f48, {0x80, 0x2d, 0xb1, 0xe0, 0xbe, 0x15, 0xe1, 0xd5}};

// MCMux_DestroyStream           VT_UNKNOWN        [0, IUnk]        0              Destroy stream.
// {9F420C44-CF0C-423e-AA32-BFB081F57422}
static const GUID MCMux_DestroyStream = 
{0x9f420c44, 0xcf0c, 0x423e, {0xaa, 0x32, 0xbf, 0xb0, 0x81, 0xf5, 0x74, 0x22}};

// Program Properties
//
// MCMux_ProgramNumber           VT_I4             [0,0xFFFF]       1              0 - auto compute
// {BFB26B95-AC4A-4d48-8F2F-7DF8D03C673F}
static const GUID MCMux_ProgramNumber =
{0xbfb26b95, 0xac4a, 0x4d48, {0x8f, 0x2f, 0x7d, 0xf8, 0xd0, 0x3c, 0x67, 0x3f}};

// MCMux_ProgramID               VT_I4             [0,0x1FFF]       0              0 - auto compute
// {F21C447B-3870-4ff1-B97E-6154067FCCE8}
static const GUID MCMux_ProgramID =
{0xf21c447b, 0x3870, 0x4ff1, {0xb9, 0x7e, 0x61, 0x54, 0x6, 0x7f, 0xcc, 0xe8}};

// MCMux_PCR_PID                 VT_I4             [0,0x1FFF]       0              PCR PID for this program, 0 = auto compute
// {c54afa11-3172-42a6-b92f-ceac92ab3d12}
static const GUID MCMux_PCR_PID =
{0xc54afa11, 0x3172, 0x42a6, {0xb9, 0x2f, 0xce, 0xac, 0x92, 0xab, 0x3d, 0x12}};

// MCMux_UserDef_PCR_PID         VT_I4             [0,0x1FFF]       0              PCR PID which is different than video / audio PIDs
// {6B914A19-555D-42c2-8638-3EF76D34436A}                                          Could be also used to specify the shared PID among the programs
static const GUID MCMux_UserDef_PCR_PID = 
{ 0x6b914a19, 0x555d, 0x42c2, {0x86, 0x38, 0x3e, 0xf7, 0x6d, 0x34, 0x43, 0x6a}};

// MCMux_ATSC_VirtualSourceId    VT_UI2            [0,0xFFFF]       0              ATSC virtual source id
// {76F18422-7F00-4505-A7BA-E8ADAC96F50E}
static const GUID MCMux_ATSC_VirtualSourceId = 
{ 0x76f18422, 0x7f00, 0x4505, { 0xa7, 0xba, 0xe8, 0xad, 0xac, 0x96, 0xf5, 0xe } };

// MCMux_ATSC_ModulationMode     VT_I1             enum             0              ATSC modulation mode
// {573CC8BB-63D5-4f43-8920-893E49888BD7}
static const GUID MCMux_ATSC_ModulationMode = 
{ 0x573cc8bb, 0x63d5, 0x4f43, { 0x89, 0x20, 0x89, 0x3e, 0x49, 0x88, 0x8b, 0xd7 } };

// MCMux_ATSC_MajorChannel       VT_UI1            [1,99]           1              ATSC major channel number
// {08743F59-8792-429e-98A9-E7C1F436FBE3}
static const GUID MCMux_ATSC_MajorChannel = 
{ 0x8743f59, 0x8792, 0x429e, { 0x98, 0xa9, 0xe7, 0xc1, 0xf4, 0x36, 0xfb, 0xe3 } };

// MCMux_ATSC_ServiceType        VT_I1             enum             0              ATSC service type
// {B1753796-12A6-4259-B25A-90B0A54BE6D9}
static const GUID MCMux_ATSC_ServiceType = 
{ 0xb1753796, 0x12a6, 0x4259, { 0xb2, 0x5a, 0x90, 0xb0, 0xa5, 0x4b, 0xe6, 0xd9 } };

// MCMux_ATSC_MinorChannel       VT_UI1            [1,99]           1              ATSC minor channel number
// {2AFF0364-66BA-4cb2-B4DC-0DEDC9734FB5}
static const GUID MCMux_ATSC_MinorChannel = 
{ 0x2aff0364, 0x66ba, 0x4cb2, { 0xb4, 0xdc, 0xd, 0xed, 0xc9, 0x73, 0x4f, 0xb5 } };





///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////


///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//
// STREAM object.
//
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//            GUID                 Value Type        Range             Default      Description
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// Stream operation

// MCMux_MoveStreamTo              VT_UNKNOWN        [0,IUnk]          0            Move stream to another program
// {F3A8774E-58F3-44e5-940D-842155353BAB}
static const GUID MCMux_MoveStreamTo =
{0xf3a8774e, 0x58f3, 0x44e5, {0x94, 0xd, 0x84, 0x21, 0x55, 0x35, 0x3b, 0xab}};

// MCMux_StreamType                VT_I4             enum              0            Input stream type, one of the PinType enums below
// {1811ABAA-F568-4016-A728-0A9B8E7799AE}
static const GUID MCMux_StreamType = 
{0x1811abaa, 0xf568, 0x4016, {0xa7, 0x28, 0xa, 0x9b, 0x8e, 0x77, 0x99, 0xae}};

// MCMux_PESPacketSize             VT_I4             [0,0xFFFF]        0            Size of PES packet in stream. 0 - variable length.
// {769E9811-5D67-472a-8846-95B355A606ED}
static const GUID MCMux_PESPacketSize =
{0x769e9811, 0x5d67, 0x472a, {0x88, 0x46, 0x95, 0xb3, 0x55, 0xa6, 0x6, 0xed}};

// MCMux_PaddingOn                 VT_I4             [0,1]             0            Pad input samples if its size is less then "PES Packet Size" and "PES Packet Size" > 0
// {A8AC9943-DE6F-4c8a-881C-B7BB52353102}
static const GUID MCMux_PaddingOn = 
{0xa8ac9943, 0xde6f, 0x4c8a, {0x88, 0x1c, 0xb7, 0xbb, 0x52, 0x35, 0x31, 0x2}};

// MCMux_InputBufSize              VT_I4             [10K,100MB]       4MB          The size of input buffer in bytes. Default values sets automatically depending on media type.
// {A4FE0D19-6AB8-4367-8124-07D45B1384DA}
static const GUID MCMux_InputBufSize = 
{0xa4fe0d19, 0x6ab8, 0x4367, {0x81, 0x24, 0x7, 0xd4, 0x5b, 0x13, 0x84, 0xda}};

// MCMux_InitialShift              VT_I4             -                 0            The specified value in ms will be added to all PTS / DTS in chosen stream.
// {3A34CBF2-E6C4-4c84-8541-70C6961C87AD}
static const GUID MCMux_InitialShift = 
{0x3a34cbf2, 0xe6c4, 0x4c84, {0x85, 0x41, 0x70, 0xc6, 0x96, 0x1c, 0x87, 0xad}};

// MCMux_StreamID                  VT_I4             [0,0x1FFF]        0            PID of stream, 0 - auto select
// {4F382B24-2E36-43d7-AFF3-04047B0C2F87}
static const GUID MCMux_StreamID = 
{0x4f382b24, 0x2e36, 0x43d7, {0xaf, 0xf3, 0x4, 0x4, 0x7b, 0xc, 0x2f, 0x87}};

// MCMux_StreamPESID               VT_I4             [0,0xFF]          0            PES ID of stream, 0 - auto select
// {474C78F4-2DC9-4ce2-9CA9-161E0C93B988}
static const GUID MCMux_StreamPESID = 
{0x474c78f4, 0x2dc9, 0x4ce2, {0x9c, 0xa9, 0x16, 0x1e, 0xc, 0x93, 0xb9, 0x88}};

// MCMux_SubID_num                 VT_I4             [0,0xFF]          0            For program streams, types PCM & AC3 only
// {5CAED249-7594-410e-8E5C-2FA5D973BE6C}
static const GUID MCMux_SubID_num =  
{0x5caed249, 0x7594, 0x410e, {0x8e, 0x5c, 0x2f, 0xa5, 0xd9, 0x73, 0xbe, 0x6c}};

// MCMux_StreamBitrateAnnounced    VT_I4             -                 0            Announced bit rate for stream, read only
// {D2BF1AF3-2AA6-47a9-B983-B528E042AA17}
static const GUID MCMux_StreamBitrateAnnounced = 
{0xd2bf1af3, 0x2aa6, 0x47a9, {0xb9, 0x83, 0xb5, 0x28, 0xe0, 0x42, 0xaa, 0x17}};

// MCMux_StreamBitrateReal         VT_I4             -                 0            Real bit rate for stream, read only
// {D59D182B-A954-4759-81E7-7311CC58271B}
static const GUID MCMux_StreamBitrateReal = 
{0xd59d182b, 0xa954, 0x4759, {0x81, 0xe7, 0x73, 0x11, 0xcc, 0x58, 0x27, 0x1b}};

// MCMux_StreamBitrateCorrect      VT_I4             -                 0            Correct bit rate for stream specified by user. Use it if Announced bitrate is incorrect
// {2D7E6A07-0C99-47ca-99E3-E83FCA7CA058}
static const GUID MCMux_StreamBitrateCorrect = 
{0x2d7e6a07, 0xc99, 0x47ca, {0x99, 0xe3, 0xe8, 0x3f, 0xca, 0x7c, 0xa0, 0x58}};

// MCMux_EB_SizeCorrect            VT_I4             -                 0            For video only. Elementary Buffer size specified by user. 0 - auto computed
// {95AC7C07-8777-4294-8F7C-0E59F84DE757}
static const GUID MCMux_EB_SizeCorrect =
{0x95ac7c07, 0x8777, 0x4294, {0x8f, 0x7c, 0xe, 0x59, 0xf8, 0x4d, 0xe7, 0x57}};

// MCMux_AudioFrequency            VT_I4             -                 0            Anounced audio frequency (Hz), read only
// {9A49DB34-8EDB-4358-9C94-CCE447954EF8}
static const GUID MCMux_AudioFrequency =
{0x9a49db34, 0x8edb, 0x4358, {0x9c, 0x94, 0xcc, 0xe4, 0x47, 0x95, 0x4e, 0xf8}};

// MCMux_Shared_Stream             VT_BOOL           [0,1]             0            Stream is shared among programs
// {5550754B-9058-4b5c-90A8-825EC6038079}
static const GUID MCMux_Shared_Stream = 
{ 0x5550754b, 0x9058, 0x4b5c, { 0x90, 0xa8, 0x82, 0x5e, 0xc6, 0x3, 0x80, 0x79 } };

// MCMux_OptPacking                VT_BOOL           [0,1]             0            Enable optimized AU packing
// {BD18B8AC-7A1F-423a-88DD-5EDAF304536A}
static const GUID MCMux_OptPacking = 
{ 0xbd18b8ac, 0x7a1f, 0x423a, { 0x88, 0xdd, 0x5e, 0xda, 0xf3, 0x4, 0x53, 0x6a } };

// MCMux_EnhancedParsing           VT_BOOL           [0,1]             0            Enable enhanced parsing
// {019AF90D-F080-4e60-B622-A7D67A619D65}
static const GUID MCMux_EnhancedParsing = 
{ 0x19af90d, 0xf080, 0x4e60, { 0xb6, 0x22, 0xa7, 0xd6, 0x7a, 0x61, 0x9d, 0x65 } };

// MCMux_MaxStreamDelay            VT_I4             [0,10000]         0            Maximum time difference in ms between PCR and DTS, 0 - auto computed
// {54118D13-0F27-4c66-B342-CF507047CA99}
static const GUID MCMux_MaxStreamDelay = 
{ 0x54118d13, 0xf27, 0x4c66, { 0xb3, 0x42, 0xcf, 0x50, 0x70, 0x47, 0xca, 0x99 } };

// MCMux_AUQueueSize               VT_I4             [0,1000]          0            Maximum number of AU's that can be queued, 0 - auto computed
// {8FA03E8A-86E0-4203-AD5C-1D5AA9FC2982}
static const GUID MCMux_AUQueueSize = 
{ 0x8fa03e8a, 0x86e0, 0x4203, { 0xad, 0x5c, 0x1d, 0x5a, 0xa9, 0xfc, 0x29, 0x82 } };

// MCMux_OverflowTimeout           VT_I4             [-1,0x7FFFFFFF]   0            Stream overflow timeout in seconds
// {03D35F0E-488F-4a46-BB50-913D9433E57E}                                           -1 = do not block, return an error, 0 = use computed value, else the number of seconds to wait
static const GUID MCMux_OverflowTimeout = 
{ 0x3d35f0e, 0x488f, 0x4a46, { 0xbb, 0x50, 0x91, 0x3d, 0x94, 0x33, 0xe5, 0x7e } };


// start obsolete items!

static const GUID MCMux_FrameRateAnnounced = 
{0x2b50384b, 0x3c0, 0x4576, {0xb2, 0x8a, 0x85, 0xb0, 0xf9, 0x6a, 0x9d, 0xe2}};

static const GUID MCMux_StreamTime = 
{0xe808c80b, 0x4298, 0x4dea, {0xb6, 0x4c, 0x48, 0x84, 0xbb, 0xdf, 0xfd, 0x36}};

static const GUID MCMux_ES_InfoLength = 
{ 0xba0b67a0, 0x6d9a, 0x4af8, { 0xac, 0xb3, 0x3a, 0x18, 0x47, 0x68, 0x1f, 0xad } };

static const GUID MCMux_ES_Info = 
{ 0xc8f37a44, 0x1131, 0x4d21, { 0xae, 0xdc, 0x12, 0x5c, 0x9e, 0x83, 0x4b, 0x47 } };

// end obsolete items!



///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// Enums
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

#include "mctypes.h"

namespace MCMuxer
{
    typedef enum OutputStreamType
    {
        RESULT_STREAM_PROGRAM   = 1,
        RESULT_STREAM_TRANSPORT = 2,

        RESULT_STREAM_MPEG1_SYSTEM = 3, 
        RESULT_STREAM_VCD = 4,
        RESULT_STREAM_SVCD = 6,
        RESULT_STREAM_DVD = 7, 
        RESULT_STREAM_DVD_MPEG1 = 8, 
        RESULT_STREAM_DVB = 11, 
        RESULT_STREAM_MMV = 12, 
        RESULT_STREAM_ATSC = 14,      // terrestrial ATSC
        RESULT_STREAM_ATSC_C = 15,    // ATSC cable
        RESULT_STREAM_HDV_HD1 = 16,
        RESULT_STREAM_HDV_HD2 = 17,
        RESULT_STREAM_AVCHD = 18,
        RESULT_STREAM_HDMV = 19, 
        RESULT_STREAM_CABLELABS = 20, 
        RESULT_STREAM_1SEG = 21,
        RESULT_STREAM_ATT = 22
    } OutputStreamType_t;


    typedef enum PinType
    {
        PT_Unknown  = 0,
        PT_MPEG2V   = 1,
        PT_MPEG2A   = 2,
        PT_AC3      = 3,
        PT_DIV4     = 5,
        PT_DIV5     = 6,
        PT_MPEG1A   = 7,
        PT_MPEG1V   = 8,

        PT_H264     = 10,
        PT_AAC      = 11,

        PT_PCM      = 13,    
        PT_MPEG4    = 14,
        PT_DVDSUB   = 15,
        PT_VC1 = 17,
        PT_LATM_AAC = 18,
        PT_PES = 21, 
        PT_LPCM = 25, 
        PT_HDMV_PCM = 26,
        PT_PRIVATE = 55,
    } PinType;
}

#ifdef __GNUC__
#pragma pack(push,1)
#else
#pragma pack(push)
#pragma pack(1)
#endif

namespace MCMuxerEx_
{
    struct si_commit_struct
    {
        int64_t target_time_PCR;          // the PCR time at which SI config should be applied. In 27 MHz units.

        uint8_t reserved[128];
    };

    typedef enum 
    {
        eOuter_descriptor_loop = 0,       // descriptor loop of a PSI section
        eInner_descriptor_loop = 1        // descriptor loop of entries
    } loop_level_enum;

    // SI descriptor to be placed in a table or entry
    struct si_descriptor_struct
    {
        int32_t target_table_id;          // target table id for the descriptor
        int32_t target_table_id_ext;      // target table id extension, set to -1 if not required
                                          // It's excessive for such tables as PAT, since table_id = 0x0
                                          // is enough for distinguishing of this table;
                                          // But if many tables can exist with the same table_id (PMT for ex.),
                                          // we need to distinguish between tables using target_table_id_ext. 
                                          // Example: for NIT the target_table_id_ext represents network_id. 
                                          // For PMT specify the program_number as the target_table_id_ext.
        int32_t target_table_type;        // also target table type. Set to -1 if it's not required
                        
        loop_level_enum target_loop;      // inner loop (1) / outer loop (0). Use loop_level_enum.

        // only used for inner loop
        int32_t target_entry_id;          // target entry id
        int32_t target_entry_id_ext;      // target entry id extension, set to -1 if not required
                                          // it's excessive for most entries, such as PMT entry. But
                                          // NIT entry is identified by two id's - transport_id and orig_network_id
        
        uint8_t descriptor_tag;
        uint8_t descriptor_length;        // the number of bytes pointed to by the pbData pointer
        uint8_t* pbData;                  // pointer to the data. It is copied to the muxer's internal memory
                                          // and can be freed after the load descriptor call

        uint8_t replace_existing;         // replace any existing descriptor in the entry with the same descriptor_tag

        uint8_t reserved[32];
    };

    // complete SI entry to be placed in a table
    struct si_entry_struct
    {
        int32_t target_table_id;          // target table to which the entry should be loaded.
        int32_t target_table_id_ext;      // target table id extension. Set to -1 if it's not required
        int32_t target_table_type;        // target table type. Set to -1 if it's not required
        
        int32_t entry_length;             // the number of bytes pointed to by the pbData pointer
        uint8_t* pbData;                  // pointer to the data. It is copied to the muxer's internal memory
                                          // and can be freed after the load entry call

        int32_t target_entry_id;          // target entry id
        int32_t target_entry_id_ext;      // target entry id extension

        uint8_t replace_existing;         // replace any existing entry with the same target_entry_id and target_entry_id_ext

        uint8_t reserved[32];
    };

    // complete SI section to be placed in a table
    struct si_section_struct
    {
        int32_t target_table_id;          // target table of the section.
        int32_t target_table_id_ext;      // target table id extension. Set to -1 if it's not required
        int32_t target_table_type;        // target table type. Set to -1 if it's not required

        uint32_t section_length;          // the number of bytes pointed to by the pbData pointer
        uint8_t* pbData;                  // pointer to the data. It is copied to the muxer's internal memory
                                          // and can be freed after the load section call 

        uint8_t reserved[32];
    };
} 

#pragma pack(pop)

#endif // __MPEG2MUX_FILTER_PROPID__

