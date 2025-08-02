//------------------------------------------------------------------------------
// Desc: Performance counters class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "PerfCounter.h"
#pragma warning(push)
#pragma warning(disable:4996)
#include <strsafe.h>
#pragma warning(pop)

//------------------------------------------------------------------------------
CPerformanceCounters::CPerformanceCounters()
{
    QueryPerformanceFrequency(&Freq);
    Delimiter = L"\t";
}
//------------------------------------------------------------------------------
CPerformanceCounters::~CPerformanceCounters()
{
}
//------------------------------------------------------------------------------
void __fastcall	CPerformanceCounters::Clean()
{
    Counters.Clear();
}
//------------------------------------------------------------------------------
int __fastcall CPerformanceCounters::AddCounterA(WCHAR *wzCName)
{
    int pos;
    pos = Counters.IndexOfName(wzCName);
    if (pos != -1)
    {
        return pos;
    }
    COUNTERINFO *pNewCounter = new COUNTERINFO;
    Counters.Add(pNewCounter);
    pNewCounter->MinValue.QuadPart = -1;
    pNewCounter->MaxValue.QuadPart = -1;
    pNewCounter->Summ = 0;
    pNewCounter->StartTime.QuadPart = -1;
    pNewCounter->NumTicks = 0;
    pNewCounter->Name = wzCName;
    return Counters.Count() - 1;
}
//------------------------------------------------------------------------------
int __fastcall  CPerformanceCounters::StartCounterA(WCHAR *wzCName)
{
    int pos;
    pos = Counters.IndexOfName(wzCName);
    if (pos == -1)
    {
        AddCounterA(wzCName);
        return StartCounterA(wzCName);
    }
    if (Counters[pos]->StartTime.QuadPart != -1)
    {
        return -1;
    }
    QueryPerformanceCounter(&(Counters[pos]->StartTime));
    return pos;
}
//------------------------------------------------------------------------------
void __fastcall  CPerformanceCounters::StopCounterA(WCHAR *wzCName)
{
    int pos;
    LARGE_INTEGER CurTime;
    LONGLONG Diff;
    pos = Counters.IndexOfName(wzCName);
    if (pos == -1)
    {
        return;
    }
    COUNTERINFO *pCounter = Counters[pos];
    if (pCounter->StartTime.QuadPart == -1)
    {
        return;
    }
    QueryPerformanceCounter(&CurTime);
    Diff = CurTime.QuadPart - pCounter->StartTime.QuadPart;
    pCounter->Summ += Diff;
    pCounter->NumTicks++;
    if ((pCounter->MinValue.QuadPart == -1) || pCounter->MinValue.QuadPart > Diff)
    {
        pCounter->MinValue.QuadPart = Diff;
    }
    if ((pCounter->MaxValue.QuadPart == -1) || pCounter->MaxValue.QuadPart < Diff)
    {
        pCounter->MaxValue.QuadPart = Diff;
    }
    pCounter->StartTime.QuadPart = -1;
}
//------------------------------------------------------------------------------
void __fastcall CPerformanceCounters::WriteCSVReportToFile(WCHAR *wzCName)
{
    int i;
    LONGLONG llTmp, newsumm, newticks;
    if (Counters.Count() == 0)
    {
        return;
    }
    // open file
    HANDLE hFile = CreateFile(wzCName, GENERIC_WRITE, FILE_SHARE_READ, NULL, OPEN_ALWAYS, 0, NULL);
    if (hFile == INVALID_HANDLE_VALUE)
    {
        hFile = NULL;
    } else
    {
        DWORD Len = SetFilePointer(hFile, 0, NULL, FILE_END);
        if (!Len)
        {	
            //	write BOM
            DWORD cActual;
            WriteFile(hFile, "\xFF\xFE", 2, &cActual, NULL);
            WriteLine(hFile, L"Counter%sAvg(msec)%sMin(msec)%sMax(msec)%sTicks", 
                Delimiter, Delimiter, Delimiter, Delimiter);
        }
    }

    // current time
    SYSTEMTIME st;
    GetLocalTime(&st);
    WriteLine(hFile, L"Report created %04d-%02d-%02d %02d:%02d:%02d",
        st.wYear,
        st.wMonth,
        st.wDay,
        st.wHour,
        st.wMinute,
        st.wSecond);

    double dAverage, dMin, dMax;
    
    for (i = 0; i < Counters.Count(); i++)
    {
        COUNTERINFO *pCounter = Counters[i];
        newsumm = pCounter->Summ;
        newticks = pCounter->NumTicks;
        if (newticks > 1)
        {
            newsumm -= pCounter->MaxValue.QuadPart;
            newticks--;
        }
        if (newticks > 1)
        {
            newsumm -= pCounter->MinValue.QuadPart;
            newticks--;
        }

        if (newticks > 0)
        {
            llTmp = newsumm / newticks;
            dAverage = (double)(llTmp * 1000) / Freq.QuadPart;
        }
        else
        {
            dAverage = -1.;
        }
        dMin = (double)(pCounter->MinValue.QuadPart * 1000) / Freq.QuadPart;
        dMax = (double)(pCounter->MaxValue.QuadPart * 1000) / Freq.QuadPart;

        WriteLine(hFile, L"%s%s%g%s%g%s%g%s%I64d", 
            pCounter->Name, Delimiter, dAverage, Delimiter, dMin, Delimiter, dMax, Delimiter, (__int64)pCounter->NumTicks);
    }
    if (hFile != NULL)
    {
        CloseHandle(hFile);
    }

}
//------------------------------------------------------------------------------
void __fastcall CPerformanceCounters::WriteLine(HANDLE hFile, const TCHAR* pFormat, ...)
{
   if (hFile != NULL)
    {
        va_list va;
        va_start(va, pFormat);
        const int BufSize = 4096;
        TCHAR  ach[BufSize];
        TCHAR *ptr = ach;
        TCHAR *ptr2 = ach;
        size_t Remaining = 0;
        StringCbVPrintfEx(ach, 4096, &ptr, &Remaining, STRSAFE_NULL_ON_FAILURE, pFormat, va);
        va_end(va);

        *ptr++ = '\r';
        *ptr++ = '\n';

        DWORD cActual;
        WriteFile(hFile, ach, (ptr - ach) * sizeof(TCHAR), &cActual, NULL);
    }
}
//------------------------------------------------------------------------------

