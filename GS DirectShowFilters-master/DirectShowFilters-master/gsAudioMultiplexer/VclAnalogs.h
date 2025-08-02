#pragma once
//------------------------------------------------------------------------------
#ifndef __GS_VCL_ANALOGS__
#define __GS_VCL_ANALOGS__

#include <tchar.h> 
#include <vector>
#include <windows.h>
#include <string>


//------------------------------------------------------------------------------
#ifdef _UNICODE
    #define _tstring wstring
#else
    #define _tstring string
#endif
//	std strings conversion
std::wstring StringToWstring(std::string Str);
std::string WStringToString(std::wstring WStr);
std::wstring CreateWideString(const CHAR *ptr);
std::wstring CreateWideString(const WCHAR *ptr);
std::wstring CreateWideString(const std::string Str);
std::wstring CreateWideString(const std::wstring Str);
std::string CreateString(const CHAR *ptr);
std::string CreateString(const WCHAR *ptr);
std::string CreateString(const std::string Str);
std::string CreateString(const std::wstring Str);
#ifdef _UNICODE
    #define CreateTString CreateWideString
#else
    #define CreateTString CreateString
#endif
//------------------------------------------------------------------------------
std::string LcidToLocale(LCID Lcid);
//------------------------------------------------------------------------------
class gsBSTR;
bool	FileExists(const TCHAR *pFileName);
bool	FileExists(const std::_tstring FileName);
bool	DirectoryExists(const TCHAR *pDirName);
bool	DirectoryExists(const std::_tstring DirName);
bool	ForceDirectories(const TCHAR *pDirName);
bool	ForceDirectories(const std::_tstring DirName);
void	ExtractFilePath(const TCHAR *pFileName, TCHAR *pDirName, int DirSize);
gsBSTR	ExtractFilePath(const TCHAR *pFileName);
std::_tstring ExtractFilePath(const std::_tstring FileName);
void	ExcludeTrailingDelimiter(TCHAR *pDirName);
std::_tstring ExcludeTrailingDelimiter(const std::_tstring DirName);


class gsBSTR
{
public:
    BSTR m_str;
    gsBSTR();
    gsBSTR(const char *pSrc);
    gsBSTR(const wchar_t *pSrc);
    gsBSTR(const gsBSTR& src);
    gsBSTR& operator=(const gsBSTR& src);
    gsBSTR& operator=(LPCOLESTR pSrc);
    ~gsBSTR();
    unsigned int Length() const;
    unsigned int ByteLength() const;
    operator BSTR() const;
    BSTR* operator&();
    BSTR Copy() const;
    HRESULT CopyTo(BSTR* pbstr) const;
    void Attach(BSTR src);
    BSTR Detach();
    void Empty();
    gsBSTR operator+(gsBSTR& bstrRight);
    void Sprintf(const wchar_t* pFormat, ...);

    // The semantics of this function are about allocation, not content
    bool operator!() const;
    bool operator!=(const gsBSTR& bstrSrc) const;
    bool operator!=(const TCHAR *pszSrc) const;
    bool operator!=(int nNull) const;
    bool operator!=(TCHAR *pszSrc) const;
    bool operator==(const gsBSTR& bstrSrc) const;
    bool operator==(TCHAR *pszSrc) const;
    bool operator==(const TCHAR *pszSrc) const;
    bool operator==(int nNull) const;
};
//------------------------------------------------------------------------------
template<class _Class>
class CCommonList
{
    typedef _Class * _Element;

protected:
    std::vector<_Element> m_List;

public:
    bool	Owned;
    CCommonList() {Owned = true;};
    ~CCommonList() {Clear();};
    void Clear()
    {
        if (Owned)
        {
            int i;
            for (i = 0; i < (int)m_List.size(); i++)
            {
                if (m_List[i] != NULL)
                {
                    delete m_List[i];
                }
            }
        }
        m_List.clear();
    }
    int Add(_Element pObject)
    {
        m_List.push_back(pObject);
        return int(m_List.size() - 1);
    }

    int Insert(int Pos, _Element pObject)
    {
        std::vector<_Element>::iterator Iter = m_List.begin();
        if (Pos >= 0 && Pos <= (int)m_List.size())
        {
            Iter = m_List.insert(m_List.begin() + Pos, pObject);
        }
        return Iter - m_List.begin();
    }

    void Delete(int Pos)
    {
        if (Owned && Pos >= 0 && Pos < (int)m_List.size() && m_List[Pos] != NULL)
        {
            delete m_List[Pos];
            m_List[Pos] = NULL;
        }
        m_List.erase(m_List.begin() + Pos);
    }
    _Element & operator[](int Index)
    {
        return m_List[Index];
    }

    int IndexOf(_Element pObject)
    {
        int i;
        for (i = 0; i < (int)m_List.size(); i++)
        {
            if (m_List[i] == pObject)
            {
                return i;
            }
        }
        return -1;
    }

    int IndexOfValue(_Class &Object)
    {
        int i;
        for (i = 0; i < (int)m_List.size(); i++)
        {
            if (*m_List[i] == Object)
            {
                return i;
            }
        }
        return -1;
    }

    void Move(int CurIndex, int NewIndex)
    {
        std::vector<_Element>::iterator Iter = m_List.begin();
        //	save ptr
        _Class *ptr = m_List[CurIndex];
        //	erase current item
        Iter = m_List.begin() + CurIndex;
        m_List.erase(Iter);
        //	correct index
        if (NewIndex > CurIndex)
        {
            NewIndex--;
        }
        this->Insert(NewIndex, ptr);
    }
    int Count()
    {
        return int(m_List.size());
    }
};
//------------------------------------------------------------------------------
//	Smart pointer class
// 	It can be inited with existing ptr in constructor
//	it deletes object in destructor
//	It does not do any "smart" assignment
template <class _T> class TSmartPtr
{
public:
    TSmartPtr(_T *pPtr)
    {
        pObject = pPtr;
    };
    TSmartPtr()
    {
        pObject = NULL;
    };
    ~TSmartPtr()
    {
        Delete();
    };
    void Delete()
    {
        if (pObject)
        {
            delete pObject;
            pObject = NULL;
        }
    }
    _T* Detach()
    {
        _T* pRet = pObject;
        pObject = NULL;
        return pRet;
    }
    _T*  operator->() 	{ return pObject; }
    _T&  operator*() 	{ return *pObject; }
    _T** operator&() 	{ return &pObject; }
         operator _T*()	{ return pObject; }

protected:
    _T *pObject;
    // prohibit assignment
    TSmartPtr(TSmartPtr &Right){};
    TSmartPtr& operator=(TSmartPtr &Right){};
    TSmartPtr& operator=(_T &Right){};
    TSmartPtr& operator=(_T *Right){};
};
//---------------------------------------------------------------------------
// Enhanced Smart pointer that can create object in constructor
template <class _T> class TSmartPtrEx : public TSmartPtr<_T>
{
public:
    TSmartPtrEx(_T *pPtr = NULL)
        : TSmartPtr<_T>(NULL)    
    {
        pObject = NULL;
        if (pPtr)
        {
            pObject = pPtr;
        }
        else
        {
            pObject = new _T;
        }
    };
};
//---------------------------------------------------------------------------
// Smart pointer that holds array
template <class _T, int _Size> class TSmartArray : public TSmartPtr<_T>
{
public:
    // This constructor stores given ptr or creates new array of specified in template size
    TSmartArray(_T *pPtr = NULL)
        : TSmartPtr<_T>(NULL) 
    {
        if (pPtr)
        {
            pObject = pPtr;
        }
        else
        {
            pObject = new _T[_Size];
        }
        m_Size = _Size;
    };
    // This constructor creates new array of given size as parameter
    TSmartArray(int Size)
    : TSmartPtr<_T>((_T*)1) // send nonzero to base constructor to prevent object creation
    {
        pObject = new _T[Size];
        m_Size = Size;
    };
    ~TSmartArray()
    {
        Delete();
    };
    void Delete()
    {
        if (pObject)
        {
            delete[] pObject;
            pObject = NULL;
            m_Size = 0;
        }
    }    
    int Size() { return m_Size; }
    int Count() { return m_Size; }
protected:
    int m_Size;
};
#ifndef AUTOLOCK_IS_KNOWN
//------------------------------------------------------------------------------
// wrapper for whatever critical section we have
class CCritSec {

    // make copy constructor and assignment operator inaccessible

    CCritSec(const CCritSec &refCritSec);
    CCritSec &operator=(const CCritSec &refCritSec);

    CRITICAL_SECTION m_CritSec;

public:
    CCritSec() {
        InitializeCriticalSection(&m_CritSec);
    };

    ~CCritSec() {
        DeleteCriticalSection(&m_CritSec);
    };

    void Lock() {
        EnterCriticalSection(&m_CritSec);
    };

    void Unlock() {
        LeaveCriticalSection(&m_CritSec);
    };
};
//------------------------------------------------------------------------------
// locks a critical section, and unlocks it automatically
// when the lock goes out of scope
class CAutoLock {
    // make copy constructor and assignment operator inaccessible

    CAutoLock(const CAutoLock &refAutoLock);
    CAutoLock &operator=(const CAutoLock &refAutoLock);

protected:
    CCritSec *m_pLock;

public:
    CAutoLock(CCritSec *pLock)
    {
        m_pLock = pLock;
        m_pLock->Lock();
    };

    ~CAutoLock()
    {
        m_pLock->Unlock();
    };
};
#endif

#endif