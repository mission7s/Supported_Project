//------------------------------------------------------------------------------
#ifndef __GS_VCTOOLS__
#define __GS_VCTOOLS__
//------------------------------------------------------------------------------
#include <vector>

class gsBSTR
{
public:
	BSTR m_str;

	gsBSTR()
	{
		m_str = NULL;
	}

	gsBSTR(LPCOLESTR pSrc)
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

	gsBSTR(const gsBSTR& src)
	{
		m_str = src.Copy();
	}

	gsBSTR& operator=(const gsBSTR& src)
	{
		if (m_str != src.m_str)
		{
			::SysFreeString(m_str);
			m_str = src.Copy();
		}
		return *this;
	}

	gsBSTR& operator=(LPCOLESTR pSrc)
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
	~gsBSTR()
	{
		Empty();
	}
	
	unsigned int Length() const
	{
        return ::SysStringLen(m_str);
	}

	unsigned int ByteLength() const
	{
        return ::SysStringByteLen(m_str);
	}

	operator BSTR() const
	{
		return m_str;
	}
	BSTR* operator&()
	{
		return &m_str;
	}

	BSTR Copy() const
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
	HRESULT CopyTo(BSTR* pbstr) const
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

	void Attach(BSTR src)
	{
		if (m_str != src)
		{
			::SysFreeString(m_str);
			m_str = src;
		}
	}

	BSTR Detach()
	{
		BSTR s = m_str;
		m_str = NULL;
		return s;
	}

	void Empty()
	{
		::SysFreeString(m_str);
		m_str = NULL;
	}

	// The semantics of this function are about allocation, not content
	bool operator!() const
	{
		return (m_str == NULL);
	}
	bool operator!=(const gsBSTR& bstrSrc) const
	{
		return !operator==(bstrSrc);
	}
	bool operator!=(LPCOLESTR pszSrc) const
	{
		return !operator==(pszSrc);
	}
	bool operator!=(int nNull) const
	{
		return !operator==(nNull);
	}
	bool operator!=(LPOLESTR pszSrc) const
	{
		return operator!=((LPCOLESTR)pszSrc);
	}

	bool operator==(const gsBSTR& bstrSrc) const
	{
		return VarBstrCmp(m_str, bstrSrc.m_str, LOCALE_USER_DEFAULT, 0) == static_cast<HRESULT>(VARCMP_EQ);
	}
	bool operator==(LPCOLESTR pszSrc) const
	{
		gsBSTR bstr2(pszSrc);
		return operator==(bstr2);
	}
	bool operator==(LPOLESTR pszSrc) const
	{
		return operator==((LPCOLESTR)pszSrc);
	}
	
	bool operator==(int nNull) const
	{
		_ASSERTE(nNull == NULL);
		(void)nNull;
		return (!*this);
	}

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
		return (int)(Iter - m_List.begin());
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
		return (int)m_List.size();
	}
};
//------------------------------------------------------------------------------
/*class CgsCCritSec : public CCritSec
{
public:
	bool TryLock(DWORD dwTimeOut = INFINITE)
	{
		DWORD dwRet = ::WaitForSingleObject(m_CritSec.LockSemaphore, dwTimeout);
		if (dwRet == WAIT_OBJECT_0 || dwRet == WAIT_ABANDONED)
		{
			return true;
		}
		else
		{
			return false;
		}
	}

};*/
//------------------------------------------------------------------------------


#endif