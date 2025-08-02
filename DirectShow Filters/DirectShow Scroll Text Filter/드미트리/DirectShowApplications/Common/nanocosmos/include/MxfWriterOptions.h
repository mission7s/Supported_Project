#ifndef __MXFOPTIONS_H__
#define __MXFOPTIONS_H__

// nanocosmos MXF Writer Options
// (c) 2010, nanocosmos gmbh
// http://www.nanocosmos.de

// IMXFOptions interface

// {57396FC7-E5D5-41a8-84DE-223B05B60C7D}
DEFINE_GUID(IID_IMXFOptions, 
0x57396fc7, 0xe5d5, 0x41a8, 0x84, 0xde, 0x22, 0x3b, 0x5, 0xb6, 0xc, 0x7d);


/*
mxf_operational_mode

IMX D-10 mode: 
 - MPEG2 I frame-only, 30, 40 or 50 MBit/s
 - muxer uses AudioMixer to produce 1 output audio track from 
   several input audio pins

OP1 Generic MPEG & XDCAM HD mode:
- mpeg2 video using IPB encoding
- no restriction on video bitrate 
- mxf muxer does not use the AudioMixer. 
  (each input audio pin matches 1 additional audio output track)
*/

enum mxf_operational_mode_t{
	MXF_D10_Mode = 0,
	MXF_OP1_Mode
};

interface __declspec(uuid("57396FC7-E5D5-41a8-84DE-223B05B60C7D"))
IMXFOptions : public IUnknown{
public:
	virtual HRESULT __stdcall SetOperationalMode(mxf_operational_mode_t  mode) = 0;
	virtual HRESULT __stdcall GetOperationalMode(mxf_operational_mode_t* mode) = 0;

    // MXF Origin 
	virtual HRESULT __stdcall SetOrigin(__int64	 origin)			= 0;
	virtual HRESULT __stdcall GetOrigin(__int64* origin)			= 0;

    // Aspect Ratio
	virtual HRESULT __stdcall SetAR(int	 ar_num, int ar_den)		= 0;
	virtual HRESULT __stdcall GetAR(int* ar_num, int* ar_den)		= 0;

	// creation timestamp
	virtual HRESULT __stdcall SetCreationTimestamp(__int64	ct)		= 0;
	virtual HRESULT __stdcall GetCreationTimestamp(__int64* ct)		= 0;

	// modification timestamp
	virtual HRESULT __stdcall SetModificationTimestamp(__int64  mt) = 0;
	virtual HRESULT __stdcall GetModificationTimestamp(__int64* mt) = 0;

	// use mixer
	virtual HRESULT __stdcall SetUseMixer(bool use) = 0;
	virtual HRESULT __stdcall GetUseMixer(bool* use) = 0;

	// use encryption
	virtual HRESULT __stdcall SetUseEncryption(bool use) = 0;
	virtual HRESULT __stdcall GetUseEncryption(bool* use) = 0;

	//password options
	virtual HRESULT __stdcall SetPassword(wchar_t* pass) = 0;
	virtual HRESULT __stdcall GetPassword(wchar_t* pass, int len) = 0;
};

// {A97FB13A-AC97-47af-8585-FF3C6800DC9C}
DEFINE_GUID(IID_IMetadata, 
0xa97fb13a, 0xac97, 0x47af, 0x85, 0x85, 0xff, 0x3c, 0x68, 0x0, 0xdc, 0x9c);

interface IMetadata : public IUnknown{
	//The user has to allocate the metadata string via CoMemTaskAlloc. The user MUST NOT free it.
	virtual HRESULT __stdcall SetMetadataString(BSTR  metadata) = 0;

	//The filter allocates required amount of data. The user must free it.
	virtual HRESULT __stdcall GetMetadataString(BSTR* metadata) = 0;
};


#endif
