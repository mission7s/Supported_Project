#ifndef __NANO_MXF_READER_OPTIONS_H__
#define __NANO_MXF_READER_OPTIONS_H__

// nanocosmos MXF Reader
// (c) 2010-2011, nanocosmos gmbh
// http://www.nanocosmos.de


/*************************** Interface GUIDs ***************************/

// Configuration interface ITimeShift
// {91C02E41-DE4A-4dc8-A011-823ABECB280F}
DEFINE_GUID(IID_ITimeShift,
0x91c02e41, 0xde4a, 0x4dc8, 0xa0, 0x11, 0x82, 0x3a, 0xbe, 0xcb, 0x28, 0xf);

// Configuration interface IStartTimecode
// {F70077AD-858B-4394-8681-525E41A2C578}
DEFINE_GUID(IID_IStartTimecode,
0xf70077ad, 0x858b, 0x4394, 0x86, 0x81, 0x52, 0x5e, 0x41, 0xa2, 0xc5, 0x78);

// Configuration interface IPartialRead
// {89ECDE98-FB83-4349-A972-CDFC1CA83424}
DEFINE_GUID(IID_IPartialRead,
0x89ecde98, 0xfb83, 0x4349, 0xa9, 0x72, 0xcd, 0xfc, 0x1c, 0xa8, 0x34, 0x24);

// Configuration interface IMetadata
// {A97FB13A-AC97-47af-8585-FF3C6800DC9C}
DEFINE_GUID(IID_IMetadata,
0xa97fb13a, 0xac97, 0x47af, 0x85, 0x85, 0xff, 0x3c, 0x68, 0x0, 0xdc, 0x9c);


/*********************** ICodecAPI property GUIDs ***********************/

// ICodecApi property: use audio mixer
// type: VARIANT_BOOL / boolVal
// output multi channel audio through one pin [true|false]
// {078D0BAE-4458-4946-AFE6-13061AF792CB}
DEFINE_GUID(PROPID_UseAudioMixer,
0x78d0bae, 0x4458, 0x4946, 0xaf, 0xe6, 0x13, 0x6, 0x1a, 0xf7, 0x92, 0xcb);

// ICodecApi property: use encryption
// type: VARIANT_BOOL / boolVal
// Decrypt encrypted MPEG video stream [true|false]
// {607EAF52-C52B-49c3-A924-FA6BA12D30D1}
DEFINE_GUID(PROPID_UseEncryption, 
0x607eaf52, 0xc52b, 0x49c3, 0xa9, 0x24, 0xfa, 0x6b, 0xa1, 0x2d, 0x30, 0xd1);

// ICodecApi property: Decryption password
// type: VARIANT_BSTR / bstrVal
// Set password for decryption
// {B1E4D314-7F8A-4a06-9E66-612720090BE1}
DEFINE_GUID(PROPID_Password, 
0xb1e4d314, 0x7f8a, 0x4a06, 0x9e, 0x66, 0x61, 0x27, 0x20, 0x9, 0xb, 0xe1);



/************************* Interface declaration *************************/

interface IMetadata : public IUnknown{
	// Metadata string must be allocated via CoMemTaskAlloc. 
	// Filter takes ownwership of the string.
	// The user MUST NOT free it.
	virtual HRESULT __stdcall SetMetadataString(BSTR  metadata) = 0;

	// The filter allocates required amount of data.
	// MUST be freed by user.
	virtual HRESULT __stdcall GetMetadataString(BSTR* metadata) = 0;
};


interface ITimeShift : public IUnknown{
public:
	virtual HRESULT __stdcall SetShift(double shift) = 0;
};


interface IStartTimecode : public IUnknown{
public:
	/**
	*  public  GetStartTimecode
	*  Retrieves Timecode Component values
	*  @param [out]       timecode		__int64*,	timecode value
	*  @param [out]       rounded_base	int*	,	rounded timecode base value
	*  @param [out]       dropframe		int*	,	drop frame mode
	*  @return HRESULT, S_OK if successful, S_FALSE if no timecode found, else E_FAIL on failure
	*/
	virtual HRESULT __stdcall GetStartTimecode(__int64* timecode, int* rounded_base, int* dropframe) = 0;
};


interface IPartialRead : public IUnknown{
public:
	virtual HRESULT __stdcall SetFirstFrameToPlay(int first_frame_estimation)  = 0;
	virtual HRESULT __stdcall SetLastFrameToPlay( int last_frame_estimation)   = 0;
	virtual HRESULT __stdcall GetFirstFrameToPlay(int* first_frame_estimation) = 0;
	virtual HRESULT __stdcall GetLastFrameToPlay( int* last_frame_estimation)  = 0;
	virtual HRESULT __stdcall GetNumOfFrames( int* num_of_frames)			   = 0;
};


#endif //__NANO_MXF_READER_OPTIONS_H__