//------------------------------------------------------------------------------
// Desc: Logger class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#pragma once
#include <tchar.h> 
#include "AutoLock.h"
//	Attention!
//	Do not forget to use type modificator for strings in format:
//	$s - TCHAR string
//	%hs - CHAR string
//	%ls - WCHAR string
//------------------------------------------------------------------------------
class CLogger
{
public:
	CLogger(const TCHAR* pFile, bool bCreateFile = false, TCHAR *pUseLocale = _T(""));
	~CLogger();
	void	Log(const TCHAR* pFormat, ...);
	bool	IsActive();
	bool	GetFileVersion(TCHAR *pFileName, TCHAR *pVersion, int VersionBufSize);
	void	ChangeFile(const TCHAR* pFile, bool bCreateFile = false);
protected:
	CCritSecL	m_csLog;
	HANDLE		m_hFile;
	TCHAR		*m_pLocaleName;

	void	SetLocaleName(TCHAR *pUseLocale);
};
//------------------------------------------------------------------------------
