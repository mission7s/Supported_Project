//------------------------------------------------------------------------------
// Desc: Performance counters class declaration
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#pragma once
#include <windows.h>
#include "VclAnalogs.h"
//---------------------------------------------------------------------------
struct COUNTERINFO
{
	LARGE_INTEGER	MinValue;
	LARGE_INTEGER	MaxValue;
	LONGLONG		Summ;
	LARGE_INTEGER	StartTime;
	LONGLONG		NumTicks;
	gsBSTR			Name;
};
//---------------------------------------------------------------------------
class CCountersList : public CCommonList<COUNTERINFO>
{
public:
	size_t IndexOfName(WCHAR *wzName)
	{
		size_t i;
		gsBSTR AName(wzName);
		for (i = 0; i < this->Count(); i++)
		{
			if (this->operator[](i)->Name == AName)
			{
				return i;
			}
		}
		return -1;
	};
};
//---------------------------------------------------------------------------
class CPerformanceCounters
{
public:
	CCountersList	Counters;
	LARGE_INTEGER	Freq;
	gsBSTR			Delimiter;

	CPerformanceCounters();
	~CPerformanceCounters();

	int __fastcall	StartCounterA(WCHAR *wzCName);
	int __fastcall	AddCounterA(WCHAR *wzCName);
	void __fastcall	StopCounterA(WCHAR *wzCName);
	void __fastcall	WriteCSVReportToFile(WCHAR *wzFName);
	void __fastcall	Clean();
protected:
	void __fastcall WriteLine(HANDLE hFile, const TCHAR* pFormat, ...);

};
//---------------------------------------------------------------------------