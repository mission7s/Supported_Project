#pragma once

#include "VCTools.h"
#include <ipp.h>

#ifndef NANO
#define NANO 10000000
#endif
//------------------------------------------------------------------------------
// my template deinterleave function for all data types, replace for IPP ippsDeinterleave_16s
template <typename Type> IppStatus ippsDeinterleaveT(const Type* pSrc, int ch_num, int len, Type** pDst)
{
	if (pSrc == NULL || pDst == NULL)
	{
		return ippStsNullPtrErr;
	}
	if (ch_num <= 0 || len <= 0)
	{
		return ippStsSizeErr;
	}
	Type *pSrcCurrent = (Type*)pSrc;
	for (int i = 0; i < len; i++)
	{
		for (int j = 0; j < ch_num; j++)
		{
			pDst[j][i] = *pSrcCurrent;
			pSrcCurrent++;
		}
	}

	return ippStsNoErr;
};
//------------------------------------------------------------------------------
// my template deinterleave function for all data types, replace for IPP ippsInterleave_16s
template <typename Type> IppStatus ippsInterleaveT(const Type** pSrc, int ch_num, int len, Type* pDst)
{
	if (pSrc == NULL || pDst == NULL)
	{
		return ippStsNullPtrErr;
	}
	if (len <= 0)
	{
		return ippStsSizeErr;
	}
	if (ch_num <= 0)
	{
		return ippStsNumChannelsErr;
	}
	Type *pDstCurrent = (Type*)pDst;
	for (int i = 0; i < len; i++)
	{
		for (int j = 0; j < ch_num; j++)
		{
			*pDstCurrent  = pSrc[j][i];
			pDstCurrent++;
		}
	}

	return ippStsNoErr;
};
//------------------------------------------------------------------------------
//specialize for Ipp32f - use IPP function
template<>
inline IppStatus ippsDeinterleaveT(const Ipp32f* pSrc, int ch_num, int len, Ipp32f** pDst)
{
	return ippsDeinterleave_32f(pSrc, ch_num, len, pDst);
};
//------------------------------------------------------------------------------
template <> 
inline IppStatus ippsInterleaveT(const Ipp32f** pSrc, int ch_num, int len, Ipp32f* pDst)
{
	return ippsInterleave_32f(pSrc, ch_num, len, pDst);
};
//------------------------------------------------------------------------------
//specialize for Ipp16s - use IPP function
template<>
__inline  IppStatus ippsDeinterleaveT(const Ipp16s* pSrc, int ch_num, int len, Ipp16s** pDst)
{
	return ippsDeinterleave_16s(pSrc, ch_num, len, pDst);
};
//------------------------------------------------------------------------------
template <> 
__inline  IppStatus ippsInterleaveT(const Ipp16s** pSrc, int ch_num, int len, Ipp16s* pDst)
{
	return ippsInterleave_16s(pSrc, ch_num, len, pDst);
};
//------------------------------------------------------------------------------
__inline bool IsExt(WAVEFORMATEX &Wave)
{
	return (Wave.wFormatTag == WAVE_FORMAT_EXTENSIBLE && Wave.cbSize >= 22);
};

//------------------------------------------------------------------------------
__inline bool IsExt(WAVEFORMATEXTENSIBLE &WaveExt)
{
	return (WaveExt.Format.wFormatTag == WAVE_FORMAT_EXTENSIBLE && WaveExt.Format.cbSize >= 22);
};
//------------------------------------------------------------------------------
__inline bool IsIntegerSample(WAVEFORMATEX &Wave)
{
	if (IsExt(Wave))
	{
		WAVEFORMATEXTENSIBLE *pExtWave = (WAVEFORMATEXTENSIBLE*)&Wave;
		return !(pExtWave->SubFormat != MEDIASUBTYPE_PCM);
	}
	return (Wave.wFormatTag == WAVE_FORMAT_PCM);
};
//------------------------------------------------------------------------------
__inline bool IsIntegerSample(WAVEFORMATEXTENSIBLE &WaveExt)
{
	return IsIntegerSample(*((WAVEFORMATEX *)&WaveExt));
};
//------------------------------------------------------------------------------
class CWaveType
{
public:
	WAVEFORMATEXTENSIBLE Type;
};
//------------------------------------------------------------------------------
//	Base common Parameters
class CAudioBufferParamsBase
{
public:
	__int64	Start;
	__int64	Stop;
	int		ElementsPerSec;
	void CopyParams(CAudioBufferParamsBase &Right)
	{
		Start = Right.Start;
		Stop = Right.Stop;
		ElementsPerSec = Right.ElementsPerSec;
	};
	CAudioBufferParamsBase()
	{
		Start = 0;
		Stop = 0;
		ElementsPerSec = 0;
	};
};
//------------------------------------------------------------------------------
//	Base abstract class template
template <typename Type> class CAudioBufferBase : public CAudioBufferParamsBase
{
protected:
	virtual void FreeBuffer(Type *pBuf) { ippiFree(pBuf); }
	virtual Type *AllocBuffer(int Len) = 0;
	virtual IppStatus CopyBuffer(Type *pSrc, Type *pDst, int Len) = 0;
	virtual IppStatus MoveBuffer(Type *pSrc, Type *pDst, int Len) = 0;

public:
	Type	*pBuffer;
	int		Size;
	int		ActualSize;

	CAudioBufferBase()
	{
		pBuffer		= 0;
		Size		= 0;
		Destroy();
	};
	virtual IppStatus ZeroBuffer(int Len) = 0;
	//	empty buffer and reset times
	void Clear()
	{
		Empty();
		Start		= 0;
		Stop		= 0;
		ElementsPerSec = 0;
	};
	//	only empty buffer, times are equal and points to end of last sample
	void Empty()
	{
		ActualSize	= 0;
		Start		= Stop;
	};
	//	destroy all variables
	void Destroy()
	{
		FreeBuffer(pBuffer);	
		pBuffer		= 0;
		Size		= 0;
		Clear();
	};
	virtual ~CAudioBufferBase()
	{
		Destroy();
	}
	bool Resize(int NewSize)
	{
		if (NewSize > Size)
		{
			Type *pNewBuffer = AllocBuffer(NewSize);
			if (pNewBuffer)
			{
				if (pBuffer && ActualSize)
				{
					if (CopyBuffer(pBuffer, pNewBuffer, ActualSize) != ippStsNoErr)
					{
						return false;
					}
				}
				FreeBuffer(pBuffer);
				pBuffer = pNewBuffer;
				Size = NewSize;
				return true;
			}
			return false;
		}
		return true;
	};
	bool Append(Type *pSrc, int Len, __int64 AStart, __int64 AStop)
	{
		int NeedSize = ActualSize + Len;
		if (NeedSize > Size)
		{
			if (!Resize(NeedSize))
			{
				return false;
			}
		}
		if (CopyBuffer(pSrc, pBuffer + ActualSize, Len) != ippStsNoErr)
		{
				return false;
		}
		if (!ActualSize)
		{
			Start = AStart;
		}
		ActualSize += Len;
		Stop = AStop;
		return true;
	};
	// append from bytes buffer
	bool AppendBytes(BYTE *pSrc, int BytesLen, __int64 AStart, __int64 AStop)
	{
		return Append((Type *)pSrc, BytesLen / ElementSizeBytes(), AStart, AStop); 
	};
	bool Append(CAudioBufferBase &Right)
	{
		return Append(Right.pBuffer, Right.ActualSize, Right.Start, Right.Stop);
	};
	void Assign(CAudioBufferBase &Right)
	{
		Free();
		pBuffer = Right.pBuffer;
		Right.pBuffer = NULL;
		Size = Right.Size;
		Right.Size = 0;
		ActualSize = Right.ActualSize;
		CopyParams(Right);
		Right.Clear();
	};
	bool Copy(CAudioBufferBase &Right)
	{
		if (Resize(Right.ActualSize))
		{
			if (CopyBuffer(Right.pBuffer, pBuffer, Right.ActualSize) == ippStsNoErr)
			{
				ActualSize = Right.ActualSize;
				CopyParams(Right);
				return true;
			}
		}
		return false;
	};
	bool Delete(int Len)
	{
		if (Len < ActualSize)
		{
			if (MoveBuffer(pBuffer + Len, pBuffer, ActualSize - Len) == ippStsNoErr)
			{
				ActualSize -= Len;
				Start = Start + (__int64)Len * NANO / ElementsPerSec;
				return true;
			}
		}
		else if(Len == ActualSize)
		{
			Empty();
			return true;
		}
		else
		{
			return Delete(ActualSize);
		}
		return false;
	};
	// copy own buffer to another of same type
	IppStatus CopyBufferTo(Type *pDst, int Len, int StartSample = 0)
	{
		return CopyBuffer(this->pBuffer + StartSample, pDst, Len);
	};
	// copy own buffer to another given as BYTE *
	IppStatus ExportBufferToBytes(BYTE *pDst, int Len, int StartSample = 0)
	{
		return CopyBufferTo((Type *)pDst, Len, StartSample);
	};

	int ElementSizeBytes() { return sizeof(Type); };

	LONGLONG Duration(int ElementsCount)
	{
		return (__int64)ElementsCount * NANO / ElementsPerSec;	
	};
	LONGLONG Duration()
	{
		return Duration(ActualSize);	
	};
	int DurationToElements(LONGLONG llDuration)
	{
		return int((long double)(llDuration * ElementsPerSec) / NANO + 0.5); 
	};
	// deinterleave multichannel stream to separate mono channels
	IppStatus Deinterleave(int ch_num, int len, CAudioBufferBase<Type> **pDst, int SrcStartEl = 0, int DstStartEl = 0)
	{
		// create array of appropriate pointers and call template function
		Type **pDestinations = new Type*[ch_num];		
		for (int i = 0; i < ch_num; i++)
		{
			pDestinations[i] = pDst[i]->pBuffer + DstStartEl;
		} 
		IppStatus Rez = ippsDeinterleaveT<Type>(pBuffer + SrcStartEl, ch_num, len, pDestinations);
		delete[] pDestinations;
		return Rez; 		
	};
	// interleave single multichannel stream from separate mono channels
	IppStatus Interleave(CAudioBufferBase<Type>** pSrc, int ch_num, int len, int SrcStartEl = 0, int DstStartEl = 0)
	{
		// create array of appropriate pointers and call template function
		const Type **pSources = new const Type*[ch_num];		
		for (int i = 0; i < ch_num; i++)
		{
			pSources[i] = pSrc[i]->pBuffer + SrcStartEl;
		} 
		IppStatus Rez = ippsInterleaveT<Type>(pSources, ch_num, len, pBuffer + DstStartEl);
		delete[] pSources;
		return Rez; 		
	};

};
//------------------------------------------------------------------------------
//	16 bit integer
class CAudioBuffer16s : public CAudioBufferBase<Ipp16s>
{
protected:
	virtual Ipp16s *AllocBuffer(int Len)
	{ 
		return ippsMalloc_16s(Len);	
	};
	virtual IppStatus CopyBuffer(Ipp16s *pSrc, Ipp16s *pDst, int Len)
	{ 
		return ippsCopy_16s(pSrc, pDst, Len);	
	};
	virtual IppStatus MoveBuffer(Ipp16s *pSrc, Ipp16s *pDst, int Len)
	{ 
		return ippsMove_16s(pSrc, pDst, Len);	
	};
public:
	virtual IppStatus ZeroBuffer(int Len)
	{
		return ippsZero_16s(pBuffer, Len);	
	};
};
//------------------------------------------------------------------------------
//	8 bit integer unsigned
class CAudioBuffer8u : public CAudioBufferBase<Ipp8u>
{
protected:
	virtual Ipp8u *AllocBuffer(int Len)
	{ 
		return ippsMalloc_8u(Len);	
	};
	virtual IppStatus CopyBuffer(Ipp8u *pSrc, Ipp8u *pDst, int Len)
	{ 
		return ippsCopy_8u(pSrc, pDst, Len);	
	};
	virtual IppStatus MoveBuffer(Ipp8u *pSrc, Ipp8u *pDst, int Len)
	{ 
		return ippsMove_8u(pSrc, pDst, Len);	
	};
public:
	virtual IppStatus ZeroBuffer(int Len)
	{
		return ippsZero_8u(pBuffer, Len);	
	};

};
//------------------------------------------------------------------------------
//	32 bit integer
class CAudioBuffer32s : public CAudioBufferBase<Ipp32s>
{
protected:
	virtual Ipp32s *AllocBuffer(int Len)
	{ 
		return ippsMalloc_32s(Len);	
	};
	virtual IppStatus CopyBuffer(Ipp32s *pSrc, Ipp32s *pDst, int Len)
	{ 
		return ippsCopy_32s(pSrc, pDst, Len);	
	};
	virtual IppStatus MoveBuffer(Ipp32s *pSrc, Ipp32s *pDst, int Len)
	{ 
		return ippsMove_32s(pSrc, pDst, Len);	
	};
public:
	virtual IppStatus ZeroBuffer(int Len)
	{
		return ippsZero_32s(pBuffer, Len);	
	};

};
//------------------------------------------------------------------------------
//	32 bit float 
class CAudioBuffer32f : public CAudioBufferBase<Ipp32f>
{
protected:
	virtual Ipp32f *AllocBuffer(int Len)
	{ 
		return ippsMalloc_32f(Len);	
	};
	virtual IppStatus CopyBuffer(Ipp32f *pSrc, Ipp32f *pDst, int Len)
	{ 
		return ippsCopy_32f(pSrc, pDst, Len);	
	};
	virtual IppStatus MoveBuffer(Ipp32f *pSrc, Ipp32f *pDst, int Len)
	{ 
		return ippsMove_32f(pSrc, pDst, Len);	
	};
public:
	virtual IppStatus ZeroBuffer(int Len)
	{
		return ippsZero_32f(pBuffer, Len);	
	};

};
//------------------------------------------------------------------------------
// This class holds 32bits float samples but can import and export 8,16,24,32 bits integer and 32 float raw data
// During conversions it scales value accordignly to values range
// Float values has range: -1.0 to 1.0
class CAudioBuffer32fUniversal : public CAudioBuffer32f
{
protected:
	CAudioBuffer32f	m_TempBuffer32f;
	bool			m_bUpdateRange;

public:

	CAudioBuffer32fUniversal(bool UpdateRange = true) : CAudioBuffer32f() 
	{
		// if false then just store data, do not need change value range
		m_bUpdateRange = UpdateRange;
	}

	bool AppendBytes(BYTE *pSrc, int BytesLen, __int64 AStart, __int64 AStop, int ActualBitsCount, bool IsInteger)
	{
		if (!IsInteger)
		{
			// bytes are float samples, so just append them
			// only for supported quantizations
			if (ActualBitsCount == 32)
			{
				return CAudioBuffer32f::AppendBytes(pSrc, BytesLen, AStart, AStop); 
			}
			else
			{
				return false;
			}
		}
		// Bytes are integer samples
		if (!(ActualBitsCount == 8 || ActualBitsCount == 16 || ActualBitsCount == 24 || ActualBitsCount == 32))
		{
			// unsupported bitpersample
			return false;
		}
		int Len = BytesLen / (ActualBitsCount / 8);
		int NeedSize = ActualSize + Len;
		if (NeedSize > Size)
		{
			if (!Resize(NeedSize))
			{
				return false;
			}
		}
		//scale input values to 32f range (-1.0:1.0)
		switch(ActualBitsCount) 
		{ 
			case 8:		{
							IppStatus Rez = ippsConvert_8u32f((const Ipp8u*)pSrc, pBuffer + ActualSize, Len);
							if (m_bUpdateRange && Rez == ippStsNoErr)
							{
								// Thus 8u is unsigned, then convert it to signed
								Rez = ippsAddC_32f_I(-128.f, pBuffer + ActualSize, Len); // -2^(8-1)
								if (Rez == ippStsNoErr)
								{
									Rez = ippsDivC_32f_I((Ipp32f)(1<<(ActualBitsCount-1)), pBuffer + ActualSize, Len);  
								}
							}
							if (Rez != ippStsNoErr)
							{
								return false;
							}
						}		
						break;
			case 16:	if (ippsConvert_16s32f_Sfs((const Ipp16s*)pSrc, pBuffer + ActualSize, Len, m_bUpdateRange? (ActualBitsCount - 1) : 0) != ippStsNoErr)
						{	
							return false;
						}	
						break;
			case 24:	{
							IppStatus Rez = ippsConvert_24s32f((const Ipp8u*)pSrc, pBuffer + ActualSize, Len);
							if (m_bUpdateRange && Rez == ippStsNoErr)
							{
								Rez = ippsDivC_32f_I((Ipp32f)(1<<(ActualBitsCount-1)), pBuffer + ActualSize, Len); 
							}
							if (Rez != ippStsNoErr)
							{
								return false;
							}
						}
						break;

			case 32:	if (ippsConvert_32s32f_Sfs((const Ipp32s*)pSrc, pBuffer + ActualSize, Len, m_bUpdateRange? (ActualBitsCount - 1) : 0) != ippStsNoErr)
						{	
							return false;
						}
						break;
			default:	return false;
		}	
		if (!ActualSize)
		{
			Start = AStart;
		}
		ActualSize += Len;
		Stop = AStop;
		return true;			
	};
	IppStatus ExportBufferToBytes(BYTE *pDst, int Len, int StartSample, int ActualBitsCount, bool IsInteger)
	{
		if (!IsInteger)
		{
			// bytes are float samples, so just append them
			// only for supported quantizations
			if (ActualBitsCount == 32)
			{
				return CAudioBuffer32f::CopyBufferTo((Ipp32f*)pDst, Len, StartSample);
			}
			else
			{
				return ippStsErr;
			}
		}
		// Bytes are integer samples
		if (!(ActualBitsCount == 8 || ActualBitsCount == 16 || ActualBitsCount == 24 || ActualBitsCount == 32))
		{
			// unsupported bitpersample
			return ippStsErr;
		}
		//scale input values from 32f range to target range
		switch(ActualBitsCount) 
		{ 
			case 8:		if (m_bUpdateRange)
						{
							// Thus 8u is unsigned, then convert current to unsigned

							// will use temp buffer
							IppStatus Rez = m_TempBuffer32f.Resize(Len) ? ippStsNoErr : ippStsErr;
							if (Rez != ippStsNoErr) { return Rez; }
							// add half-range value and store in temp buffer
							Rez = ippsAddC_32f(pBuffer + StartSample, 1.0f, m_TempBuffer32f.pBuffer, Len); 
							if (Rez != ippStsNoErr) { return Rez; }
							// convert and shrink range
							Rez = ippsConvert_32f8u_Sfs(m_TempBuffer32f.pBuffer, (Ipp8u*)pDst, Len, ippRndNear, -(ActualBitsCount - 1));
							return Rez;
						}
						else
						{
							return  ippsConvert_32f8u_Sfs(pBuffer + StartSample, (Ipp8u*)pDst, Len, ippRndNear, 0);
						}
			case 16:	return  ippsConvert_32f16s_Sfs(pBuffer + StartSample, (Ipp16s*)pDst, Len, ippRndNear, m_bUpdateRange? (-(ActualBitsCount - 1)) : 0);
			case 24:	return  ippsConvert_32f24s_Sfs(pBuffer + StartSample, (Ipp8u*)pDst, Len, m_bUpdateRange? (-(ActualBitsCount - 1)) : 0);
			case 32:	return  ippsConvert_32f32s_Sfs(pBuffer + StartSample, (Ipp32s*)pDst, Len, ippRndNear, m_bUpdateRange? (-(ActualBitsCount - 1)) : 0);
			default:	return	ippStsErr;
		}	
	};
};
//------------------------------------------------------------------------------
class CAudioBuffer32fList : public CCommonList<CAudioBuffer32f>
{
public:
	//	this method is alternate to operator[]
	//	if Count() is less then index it just return requested element
	//	otherwise it creates new elements up to specified and return requested element
	int SurelyGetIndex(int Index)
	{
		if (Index < 0)
		{
			return -1;
		}
		for (int i = Count(); i <= Index; i++)
		{
			Add(new CAudioBuffer32f);
		}
		return Index;
	};
	CAudioBuffer32f *SurelyGet(int Index)
	{
		int Pos = SurelyGetIndex(Index);
		return Pos != -1 ? m_List[Pos] : NULL;
	};
};