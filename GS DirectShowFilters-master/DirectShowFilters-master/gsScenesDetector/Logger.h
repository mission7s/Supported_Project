//------------------------------------------------------------------------------
// Desc: Logger class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#pragma once
#include <streams.h>
//------------------------------------------------------------------------------
class CLogger
{
public:
	CLogger(const TCHAR* pFile);
	~CLogger();
	void	Log(const TCHAR* pFormat, ...);
	bool	IsActive();
	bool	GetFileVersion(TCHAR *pFileName, TCHAR *pVersion, int VersionBufSize);
private:
	CCritSec	m_csLog;
	DWORD		m_msBase;
	TCHAR*		m_pFilename;
	bool		m_bFileCheckedAndAbsent;

	void __fastcall Write(TCHAR *pMessage);
};
//------------------------------------------------------------------------------
