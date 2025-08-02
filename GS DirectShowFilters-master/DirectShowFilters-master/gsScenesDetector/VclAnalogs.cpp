#include "VclAnalogs.h"
#include <tchar.h> 
#include <sys/types.h> 
#include <sys/stat.h>
#pragma warning(push)
#pragma warning(disable:4996)
#include <strsafe.h>
#pragma warning(pop)

//------------------------------------------------------------------------------
bool FileExists(const TCHAR *FileName)
{
    return GetFileAttributes(FileName) != INVALID_FILE_ATTRIBUTES;
}
//------------------------------------------------------------------------------
bool DirectoryExists(const TCHAR *DirName)
{
    struct _stat st;
    int ret = _tstat(DirName, &st);
    if (ret == 0)
    {
        return (st.st_mode & _S_IFDIR) != 0;
    }
    return false;
}
//------------------------------------------------------------------------------
void ExtractFilePath(const TCHAR *pFileName, TCHAR *pDirName, int DirSize)
{
    if (!pFileName || !pDirName)
    {
        return;
    }
    TCHAR pDrive[_MAX_DRIVE];
    TCHAR pDir[_MAX_DIR];
    TCHAR pName[_MAX_FNAME];
    TCHAR pExt[_MAX_EXT];
    if (_tsplitpath_s(pFileName, pDrive, _MAX_DRIVE, pDir, _MAX_DIR, pName, _MAX_FNAME, pExt, _MAX_EXT) != 0)
    {
        *pDirName = _T('\0');
        return;
    }
    ExcludeTrailingDelimiter(pDir);
    if (_tcsclen(pDrive) != 0)
    {
        StringCbPrintfEx(pDirName, DirSize, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s%s"), pDrive, pDir);
    }
    else
    {
        StringCbPrintfEx(pDirName, DirSize, 0, 0, STRSAFE_NULL_ON_FAILURE, TEXT("%s"), pDir);
    }
    return;
}
//------------------------------------------------------------------------------
gsBSTR ExtractFilePath(const TCHAR *pFileName)
{
    TCHAR pBuf[MAX_PATH];
    ExtractFilePath(pFileName, pBuf, MAX_PATH);
    return gsBSTR(pBuf);
}
//------------------------------------------------------------------------------
bool ForceDirectories(const TCHAR *pDirName)
{
    if (!pDirName)
    {
        return false;
    }
    if (_tcsclen(pDirName) < 3)
    {
        return false;
    }
    if (DirectoryExists(pDirName))
    {
        return true;
    }
    TCHAR pDirNameWithoutDelimiter[MAX_PATH];
    _tcscpy_s(pDirNameWithoutDelimiter, MAX_PATH, pDirName);
    ExcludeTrailingDelimiter(pDirNameWithoutDelimiter);
    TCHAR pBuf[MAX_PATH];
    ExtractFilePath(pDirNameWithoutDelimiter, pBuf, MAX_PATH);
    if (_tcsicmp(pDirNameWithoutDelimiter, pBuf) == 0)
    {
        return false;
    }
    if (ForceDirectories(pBuf))
    {
        return CreateDirectory(pDirNameWithoutDelimiter, NULL) != 0;
    }
    return false;
}
//------------------------------------------------------------------------------
void ExcludeTrailingDelimiter(TCHAR *pDirName)
{
    if (!pDirName)
    {
        return;
    }
    int Len = 0;
    while((Len = (int)_tcsclen(pDirName)) && pDirName[Len - 1] == _T('\\'))
    {
        pDirName[Len - 1] = _T('\0');
    }
}
//------------------------------------------------------------------------------
bool FileExists(const std::_tstring FileName)
{
    return FileExists(FileName.c_str());
}
//------------------------------------------------------------------------------
bool DirectoryExists(const std::_tstring DirName)
{
    return DirectoryExists(DirName.c_str());
}
//------------------------------------------------------------------------------
bool ForceDirectories(const std::_tstring DirName)
{
    return ForceDirectories(DirName.c_str());
}
//------------------------------------------------------------------------------
std::_tstring ExtractFilePath(const std::_tstring FileName)
{
    TCHAR Path[MAX_PATH];
    ExtractFilePath(FileName.c_str(), Path, MAX_PATH);
    return std::_tstring(Path);
}
//------------------------------------------------------------------------------
std::_tstring ExcludeTrailingDelimiter(const std::_tstring DirName)
{
    std::_tstring Str = DirName;
    ExcludeTrailingDelimiter((TCHAR*) Str.data());
    return Str;
}
//------------------------------------------------------------------------------
//	gsBSTR class
gsBSTR::gsBSTR()
{
    m_str = NULL;
}
//------------------------------------------------------------------------------
gsBSTR::gsBSTR(const char *pSrc)
{
    if (pSrc == NULL)
    {
        m_str = NULL;
    }
    else
    {
        std::wstring Str = CreateWideString(pSrc);
        m_str = ::SysAllocString(Str.c_str());
    }
}
//------------------------------------------------------------------------------
gsBSTR::gsBSTR(const wchar_t *pSrc)
{
    if (pSrc == NULL)
    {
        m_str = NULL;
    }
    else
    {
        m_str = ::SysAllocString(pSrc);
    }
}
//------------------------------------------------------------------------------
gsBSTR::gsBSTR(const gsBSTR& src)
{
    m_str = src.Copy();
}
//------------------------------------------------------------------------------
gsBSTR& gsBSTR::operator=(const gsBSTR& src)
{
    if (m_str != src.m_str)
    {
        ::SysFreeString(m_str);
        m_str = src.Copy();
    }
    return *this;
}
//------------------------------------------------------------------------------
gsBSTR& gsBSTR::operator=(LPCOLESTR pSrc)
{
    if (pSrc != m_str)
    {
        ::SysFreeString(m_str);
        if (pSrc != NULL)
        {
            m_str = ::SysAllocString(pSrc);
        }
        else
        {
            m_str = NULL;
        }
    }
    return *this;
}
//------------------------------------------------------------------------------
gsBSTR::~gsBSTR()
{
    Empty();
}
//------------------------------------------------------------------------------
unsigned int gsBSTR::Length() const
{
    return ::SysStringLen(m_str);
}
//------------------------------------------------------------------------------
unsigned int gsBSTR::ByteLength() const
{
    return ::SysStringByteLen(m_str);
}
//------------------------------------------------------------------------------
gsBSTR::operator BSTR() const
{
    return m_str;
}
//------------------------------------------------------------------------------
BSTR* gsBSTR::operator&()
{
    return &m_str;
}
//------------------------------------------------------------------------------
gsBSTR gsBSTR::operator+(gsBSTR& bstrRight)
{
    int NewLenChar = this->Length() + bstrRight.Length() + 1;
    BSTR NewStr = ::SysAllocStringByteLen(NULL, NewLenChar * sizeof(WCHAR));
    StringCchCopyNW(NewStr, NewLenChar, m_str, this->Length());
    StringCchCopyNW(NewStr + this->Length(), NewLenChar, bstrRight, bstrRight.Length());
    gsBSTR Ret;
    Ret.Attach(NewStr);
    return Ret;
}
//------------------------------------------------------------------------------
BSTR gsBSTR::Copy() const
{
    if (!*this)
    {
        return NULL;
    }
    else if (m_str != NULL)
    {
        return ::SysAllocStringByteLen((char*)m_str, ::SysStringByteLen(m_str));
    }
    else
    {
        return ::SysAllocStringByteLen(NULL, 0);
    }
}
//------------------------------------------------------------------------------
HRESULT gsBSTR::CopyTo(BSTR* pbstr) const
{
    if (pbstr == NULL)
    {
        return E_POINTER;
    }
    *pbstr = Copy();
    if ((*pbstr == NULL) && (m_str != NULL))
    {
        return E_OUTOFMEMORY;
    }
    return S_OK;
}
//------------------------------------------------------------------------------
void gsBSTR::Attach(BSTR src)
{
    if (m_str != src)
    {
        ::SysFreeString(m_str);
        m_str = src;
    }
}
//------------------------------------------------------------------------------
BSTR gsBSTR::Detach()
{
    BSTR s = m_str;
    m_str = NULL;
    return s;
}
//------------------------------------------------------------------------------
void gsBSTR::Empty()
{
    ::SysFreeString(m_str);
    m_str = NULL;
}
//------------------------------------------------------------------------------
// The semantics of this function are about allocation, not content
bool gsBSTR::operator!() const
{
    return (m_str == NULL);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator!=(const gsBSTR& bstrSrc) const
{
    return !operator==(bstrSrc);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator!=(const TCHAR *pszSrc) const
{
    return !operator==(pszSrc);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator!=(int nNull) const
{
    return !operator==(nNull);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator!=(TCHAR *pszSrc) const
{
    return operator!=((const TCHAR *)pszSrc);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator==(const gsBSTR& bstrSrc) const
{
    return VarBstrCmp(m_str, bstrSrc.m_str, LOCALE_USER_DEFAULT, 0) == static_cast<HRESULT>(VARCMP_EQ);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator==(const TCHAR *pszSrc) const
{
    gsBSTR bstr2((TCHAR *)pszSrc);
    return operator==(bstr2);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator==(TCHAR *pszSrc) const
{
    return operator==((const TCHAR *)pszSrc);
}
//------------------------------------------------------------------------------
bool gsBSTR::operator==(int nNull) const
{
    _ASSERTE(nNull == NULL);
    (void)nNull;
    return (!*this);
}
//------------------------------------------------------------------------------
void gsBSTR::Sprintf(const wchar_t* pFormat, ...)
    {
        va_list va;
        int BufSize = 200;
        int Rez;
        do
        {
            va_start(va, pFormat);
            wchar_t *pBuf = new wchar_t[BufSize];
            Rez = _vsnwprintf_s(pBuf, BufSize, _TRUNCATE, pFormat, va);
            va_end(va);
            if (Rez != -1 && Rez < BufSize)
            {
                pBuf[Rez] = 0;	// trailing zero
                *this = pBuf;
            }
            delete[] pBuf;
            BufSize = BufSize * 2;
        } while(Rez == -1);
    }
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
//	std strings conversion
std::wstring StringToWstring(std::string Str)
{
    std::wstring WStr;
    int WSize = 0;
    const char *pSrc = Str.c_str();
    WSize = MultiByteToWideChar(CP_ACP, 0, pSrc, -1, NULL, 0);
    if (WSize)
    {
        WCHAR *pWBuf = new WCHAR[WSize];
        int Done;
        Done = MultiByteToWideChar(CP_ACP, 0, pSrc, -1, pWBuf, WSize);
        if (Done >= WSize)
        {
            WStr = pWBuf;	
        }
        delete[] pWBuf;
    }	
    return WStr;
}
//------------------------------------------------------------------------------
std::string WStringToString(std::wstring WStr)
{
    std::string Str;
    int Size = 0;
    const wchar_t *pWSrc = WStr.c_str();
    Size = WideCharToMultiByte(CP_ACP, 0, pWSrc, -1, NULL, 0, NULL, NULL);
    if (Size)
    {
        CHAR *pBuf = new CHAR[Size];
        int Done;
        Done = WideCharToMultiByte(CP_ACP, 0, pWSrc, -1, pBuf, Size, NULL, NULL);
        if (Done >= Size)
        {
            Str = pBuf;	
        }
        delete[] pBuf;
    }	
    return Str;
}
//------------------------------------------------------------------------------
std::wstring CreateWideString(const CHAR *ptr)
{
    return StringToWstring(std::string(ptr));
}
//------------------------------------------------------------------------------
std::wstring CreateWideString(const WCHAR *ptr)
{
    return std::wstring(ptr);
}
//------------------------------------------------------------------------------
std::wstring CreateWideString(const std::string Str)
{
    return StringToWstring(Str);
}
//------------------------------------------------------------------------------
std::wstring CreateWideString(const std::wstring Str)
{
    return Str;
}
//------------------------------------------------------------------------------
std::string CreateString(const CHAR *ptr)
{
    return std::string(ptr);
}
//------------------------------------------------------------------------------
std::string CreateString(const WCHAR *ptr)
{
    return WStringToString(std::wstring(ptr));
}
//------------------------------------------------------------------------------
std::string CreateString(const std::string Str)
{
    return Str;
}
//------------------------------------------------------------------------------
std::string CreateString(const std::wstring Str)
{
    return WStringToString(Str);
}
//------------------------------------------------------------------------------
std::string LcidToLocale(LCID Lcid)
{
    char Buf[MAX_PATH] = "";
    std::string strLanguage, strCountry, strCodePage;
    GetLocaleInfoA(Lcid, LOCALE_SENGLANGUAGE, Buf, MAX_PATH);
    strLanguage = Buf;
    Buf[0] = 0;
    GetLocaleInfoA(Lcid, LOCALE_SENGCOUNTRY, Buf, MAX_PATH);
    strCountry = Buf;
    Buf[0] = 0;
    GetLocaleInfoA(Lcid, LOCALE_IDEFAULTANSICODEPAGE, Buf, MAX_PATH);
    strCodePage = Buf;
    Buf[0] = 0;

    std::string strLocaleName;
    strLocaleName = strLanguage;
    if (!strCountry.empty())
    {
        strLocaleName += "_" + strCountry;
        if (!strCodePage.empty())
        {
            strLocaleName += "." + strCodePage;
        }
    }
    return strLocaleName;
}
//------------------------------------------------------------------------------
