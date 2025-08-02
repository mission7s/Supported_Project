//------------------------------------------------------------------------------
GeminiSoft Audio Conforming DirectShow Filter
//------------------------------------------------------------------------------
Description.
//------------------------------------------------------------------------------
This filter designated to conform input audio to some predefined parameters including sampling rate and channels count.
To make things faster it uses Intel® Integrated Performance Primitives Library.
IIPP linked statically so we don't need to include this package to our distributive.
//------------------------------------------------------------------------------
Restrictions.
//------------------------------------------------------------------------------
Maximum number of output channels is 16.
Maximum output samplyng rate is 96000
Input and output sample type can be 8u, 16s, 24s, 32s or 32f.
//------------------------------------------------------------------------------
Control.
//------------------------------------------------------------------------------
There are two ways to set filter parameters: property page and IgsAudioConforming control interface.
In both cases graph must be in stopped state when setting properties.
//------------------------------------------------------------------------------
IgsAudioConforming interface.
//------------------------------------------------------------------------------
Interface has methods:

	GetInputAudioParams([out, retval] gsAudioParams *pParams)	
		Return input audio parameters.
	
	SetParams([in] gsAudioConformingParams *pParams)
	GetParams([out, retval] gsAudioConformingParams *pParams)
		Set and gets audio processing parameters. All parameters stored in gsAudioConformingParams struct. 
	GetMatrix([in] int Row, [in] int Col, [out] float *pValue)
	SetMatrix([in] int Row, [in] int Col, [in] float Value)
		Methods allows to get and set elements of audio mixer matrix if gsAudioConformingParams::MixerMode is mmCustom.
		Valid indexes are from 0 to 15
//------------------------------------------------------------------------------
Members of struct gsAudioConformingParams:
//------------------------------------------------------------------------------
	gsAudioParams		Params;
		Parameters of output audio. Look gsAudioParams description.	
					
	int					UseSampleRate;
		Boolean value. If 1 - then change input audio sampling rate to specified in Params. 
		If 0 - do not change. Default: 0.
	
	int					UseChannelsCount;
		Boolean value. If 1 - then change number of channels in input audio to specified in Params. 
		If 0 - do not change. Default: 0.
	
	gsMixerModes		MixerMode;
		Select mixer matrix kind: mmAsIs or mmCustom. 
		AsIs: filter generates matrix so channels are not mixed, channels only discarded when we need
			to reduce channels count or zero channels added otherwise
		mmCustom: user can specify own matrix via SetMatrix method
		Default: mmAsIs
	
//------------------------------------------------------------------------------
Members of gsAudioParams struct:
//------------------------------------------------------------------------------
	int			SampleRate;	
	int			ChannelsCount;	
//------------------------------------------------------------------------------



Starting from filter version 1.0.0.12 it exposes new interface IgsAudioConforming2 wich inherits from IgsAudioConforming interface.
So IgsAudioConforming2 support additional methods:

	HRESULT _stdcall SetParams2([in] gsAudioConformingParams2 *pParams2);
	HRESULT _stdcall GetParams2([out, retval] gsAudioConformingParams2 *pParams2);
		Set and gets audio processing parameters. All parameters stored in new gsAudioConformingParams2 struct. 
	HRESULT _stdcall GetInputAudioParams2([out, retval] gsAudioParams2 *pParams);
		Return input audio parameters using new structure gsAudioParams2.

//------------------------------------------------------------------------------
Members of gsAudioParams2 struct:
//------------------------------------------------------------------------------
	int			SampleRate;	
	int			ChannelsCount;	
	gsBitsPerSampleFormats	Format;
//------------------------------------------------------------------------------
Members of gsAudioConformingParams2 struct:
//------------------------------------------------------------------------------
	gsAudioParams2			Params;
	int						UseSampleRate;
	int						UseChannelsCount;
	int						UseFormat;
	gsMixerModes			MixerMode;
	int						AllowedInputFormats;
			bitwise combination of allowed input format modes of gsBitsPerSampleFormats enumeration
//------------------------------------------------------------------------------
gsBitsPerSampleFormats enum
//------------------------------------------------------------------------------
	bpsf8Integer		= 1,
	bpsf16Integer		= 2,
	bpsf24Integer		= 4,
	bpsf32Integer		= 8,
	bpsf32Float			= 16
//------------------------------------------------------------------------------

