///////////////////////////////////////////////////////////////////////////////
///  INanoStartTimecode.h
///  COM Interface for getting/setting start timecode value
///  @author www.nanocosmos.de @date 08.03.2011
///////////////////////////////////////////////////////////////////////////////

#ifndef _INANOSTARTTIMECODE_H_INCLUDED_
#define _INANOSTARTTIMECODE_H_INCLUDED_

///////////////////////////////////////////////////////////////////////////////
///  INANOSTARTTIMECODE_VERSION
///  Current version of the interface
///////////////////////////////////////////////////////////////////////////////
#define INANOSTARTTIMECODE_VERSION 10


///////////////////////////////////////////////////////////////////////////////
///  IID_INanoStartTimecode
///  Unique interface identifier
///////////////////////////////////////////////////////////////////////////////
// {897A0923-217E-4c15-8D09-E407CFE1159A}
DEFINE_GUID(IID_INanoStartTimecode, 
0x897a0923, 0x217e, 0x4c15, 0x8d, 0x9, 0xe4, 0x7, 0xcf, 0xe1, 0x15, 0x9a);


///////////////////////////////////////////////////////////////////////////////
///  INanoStartTimecode
///  Interface declaration
///////////////////////////////////////////////////////////////////////////////
interface __declspec (uuid("897A0923-217E-4c15-8D09-E407CFE1159A"))
INanoStartTimecode : public IUnknown
{
public:
	/**
	*  public  GetStartTimecode
	*  Retrieves Timecode Component values
	*  @param [out]       timecode		__int64*,	timecode value
	*  @param [out]       rounded_base	int*	,	rounded timecode base value
	*  @param [out]       dropframe		int*	,	drop frame mode
	*  @return HRESULT, success/error value
	*/
	virtual HRESULT __stdcall GetStartTimecode(__int64* timecode, int* rounded_base, int* dropframe) = 0;

	/**
	*  public  SetStartTimecode
	*  Sets Timecode Component values
	*  @param [in]       timecode		 __int64,	timecode value
	*  @param [in]       rounded_base	int		,	rounded timecode base value
	*  @param [in]       dropframe		int		,	drop frame mode
	*  @return HRESULT, success/error value
	*/
	virtual HRESULT __stdcall SetStartTimecode(__int64 timecode, int rounded_base, int dropframe) = 0;
};


///////////////////////////////////////////////////////////////////////////////
///  Interface specific error codes
///////////////////////////////////////////////////////////////////////////////

///////////////////////////////////////////////////////////////////////////////
///  E_NANOSTARTTIMECODE_UNINITIALZED
///  No file loaded or filter in wrong mode.
///////////////////////////////////////////////////////////////////////////////
#define E_NANOSTARTTIMECODE_UNINITIALZED		_HRESULT_TYPEDEF_(0x80040001L)

///////////////////////////////////////////////////////////////////////////////
///  E_NANOSTARTTIMECODE_NO_TIMECODE_TRACK_FOUND
///  No timecode track could be found.
///////////////////////////////////////////////////////////////////////////////
#define E_NANOSTARTTIMECODE_NO_TIMECODE_TRACK_FOUND		_HRESULT_TYPEDEF_(0x80040002L)

///////////////////////////////////////////////////////////////////////////////
///  E_NANOSTARTTIMECODE_INVALID_DATA
///  Failed to read timecode data.
///////////////////////////////////////////////////////////////////////////////
#define E_NANOSTARTTIMECODE_INVALID_DATA			_HRESULT_TYPEDEF_(0x80040003L)

#endif // _INANOSTARTTIMECODE_H_INCLUDED_