#pragma once

// MP4 DirectShow Muxer 
// (c) 2010, nanocosmos gmbh
// http://www.nanocosmos.de

enum MP4MuxType
{
	/*	makes auto mode selection from extention of file.
		default mode is MP4_STANDART
		if file ext 'mov' it selects MP4MUXTYPE_MOV mode
		if file ext '3gp' or '3gpp' it selects MP4MUXTYPE_3GP mode
		if file ext 'm4v' it selects MP4MUXTYPE_MP4_IPOD mode
		NOT supported my MPEG-2 Broadcast filter
	*/
	MP4MUXTYPE_FILEEXT_AUTO = 0,		
	
	/*
		do not write the ftyp box.
		for mpeg audio writes atom '.mp3'
		for aac writes atom 'mp4a'
		writes SoundDescription V1
		added ES Descriptor for mp4a
		writes media handler 'mhlr'
		NOT supported my MPEG-2 Broadcast filter
	*/
	MP4MUXTYPE_MOV,

	/*
	just write 'ftyp' atom with '3gp4' value
	writes SoundDescription V0
	NOT supported my MPEG-2 Broadcast filter
	*/
	MP4MUXTYPE_3GP,

	/*
	just write 'ftyp' atom with 'isom' value
	writes SoundDescription V0
	NOT supported my MPEG-2 Broadcast filter
	*/
	MP4MUXTYPE_MP4_STANDARD,

	/*
	just write 'ftyp' atom with 'M4V ' value
	writes SoundDescription V0
	NOT supported my MPEG-2 Broadcast filter
	*/
	MP4MUXTYPE_MP4_IPOD,


	/*
	just write 'ftyp' atom with 'MSNV' value
	writes SoundDescription V0
	NOT supported my MPEG-2 Broadcast filter
	*/
	MP4MUXTYPE_MP4_PSP,

	// BROADCAST TYPES
	/*
	write 'ftyp' atom with 'qt  ' value
	for pcm audio uses fourcc 'sowt' instead of 'araw'
	video uses fourcc 'xd5c' instead of 'mpgv'
	writes SoundDescription V0
	NOT supported my MP4 Multiplexer filter
	*/
	MP4MUXTYPE_MPEG2_BROADCAST_XDCAM,

	/*
	write 'ftyp' atom with 'qt  ' value
	for pcm audio uses fourcc 'sowt' instead of 'araw'
	video uses fourcc 'mx*p' instead of 'mpgv'
	writes SoundDescription V0
	NOT supported my MP4 Multiplexer filter
	*/
	MP4MUXTYPE_MPEG2_BROADCAST_IMX,

	/*
	write 'ftyp' atom with 'qt  ' value
	for pcm audio uses fourcc 'sowt' instead of 'araw'
	video uses fourcc 'mpgv'
	writes SoundDescription V0
	NOT supported my MP4 Multiplexer filter
	*/
	MP4MUXTYPE_MPEG2_BROADCAST_GENERIC,

	// above values must be set exclusive 
	// and can be combined with the following flags

	// write sequence of small files/chunks
	MP4MUXTYPE_MP4_SMALL_FILES = 0x100,

	// write MOOV index in advance
	// allows reading file during writing
	MP4MUXTYPE_MP4_MOOV_ADVANCE = 0x200,
};

enum MP4MuxInterleaving
{
	MP4MUX_INTERLEAVING_NONE = 0,
	MP4MUX_INTERLEAVING_BLOCK,
};


#define IMP4MUX_VERSION 20

// {701D3A21-5041-45ad-ACBC-E025C294A690}
DEFINE_GUID(IID_IMP4Mux, 
0x701d3a21, 0x5041, 0x45ad, 0xac, 0xbc, 0xe0, 0x25, 0xc2, 0x94, 0xa6, 0x90);

interface __declspec (uuid("701D3A21-5041-45ad-ACBC-E025C294A690")) 
IMP4Mux : public IUnknown
{
	// get/set multiplex options
	STDMETHOD(SetMuxType(MP4MuxType muxType)) = 0;
	STDMETHOD(SetInterleaving(MP4MuxInterleaving muxInterleaving)) = 0;
	STDMETHOD(GetMuxType(MP4MuxType* muxType)) = 0;
	STDMETHOD(GetInterleaving(MP4MuxInterleaving* muxInterleaving)) = 0;

	// get/set timecode track options
	// timecode value in frames
	STDMETHOD(GetFirstTimecode(int* timecode)) = 0;
	STDMETHOD(GetWriteTimecodeTrack(bool* write)) = 0;
	STDMETHOD(SetFirstTimecode(int timecode)) = 0;
	STDMETHOD(SetWriteTimecodeTrack(bool write)) = 0;
};