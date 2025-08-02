#ifndef DAVIS_LISTH
#define DAVIS_LISTH
#include <Contnrs.hpp>
//	Modified 17.02.2014
//---------------------------------------------------------------------------
template <class T> class TCommonObjectList: public TObjectList
{
private:
	T *GetItem(int Index) { return (T *)TObjectList::GetItem(Index); };
	void SetItem(int Index, T *Item) { TObjectList::Items[Index] = (TObject *)Item; };
protected:
	virtual void __fastcall Notify(void *Ptr, Classes::TListNotification Action)
	{
		if (Action == lnDeleted && OwnsObjects)
		{
			delete(T *)Ptr;
		}
	};
public:
	int __fastcall Add(T *AObject) { return TObjectList::Add((TObject *)AObject); };
	void __fastcall Insert(int Index, T *AObject) { TObjectList::Insert(Index, (TObject *)AObject); };
	int __fastcall IndexOf(T *Item) { return TObjectList::IndexOf((TObject *) Item);};
	int __fastcall IndexOfValue(T &Item)
	{
		int i;
		for (i = 0; i < Count; i++)
		{
			if (*Items[i] == Item)
			{
				return i;
			}
		}
		return -1;
	};
	T *__fastcall First(void) { return (T *)TObjectList::First(); };
	T *__fastcall Last(void) { return (T *)TObjectList::Last(); };
	__property T *Items[int Index] = {read = GetItem, write = SetItem};
	T *operator[](int Index) { return Items[Index]; }
	T* __fastcall Extract(T* Item) {return (T *)TObjectList::Extract((TObject *) Item);} ;
	T* __fastcall Remove(T* Item) {return (T *)TObjectList::Remove((TObject *) Item);} ;
};
//---------------------------------------------------------------------------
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
    virtual void Delete()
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
    _T* Attach(_T *pNew)
    {
    	Delete();
        pObject = pNew;
        return pObject;
    };    
    _T*  operator->() 	{ return pObject; }
    _T&  operator*() 	{ return *pObject; }
    _T** operator&() 	{ return &pObject; }
    	 operator _T*()	{ return pObject; }

	// release current and get new
    TSmartPtr& operator=(_T *pRight)
    {
    	Attach(pRight);
        return *this;
    };
protected:
	_T *pObject;
    // prohibit assignment
    TSmartPtr& operator=(TSmartPtr &Right){};
    TSmartPtr& operator=(_T &Right){};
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
//	Specification for TCommonObjectList
template <class _T> class TCommonObjectListPtr : public TSmartPtrEx<TCommonObjectList<_T> > {};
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
        else if (_Size)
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
    Attach(_T *pPtr, int Size)
    {
     	Delete();
        pObject = pPtr;
        m_Size = Size;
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
//---------------------------------------------------------------------------
// Further is obsolete 
template <class T> class TDeleteArrayAdapter
{
public:
	T *m_ptr;
	TDeleteArrayAdapter(T *ptr)
	{
		m_ptr = ptr;
	};
	~TDeleteArrayAdapter()
	{
		if (m_ptr)
		{
			delete[] m_ptr;
		}
	};
};
//---------------------------------------------------------------------------
#define DEF_A_SMART_PTR(Name, Type, Size) Type *Name = new Type[Size]; \
	std::auto_ptr<TDeleteArrayAdapter<Type> > auto_ptr_##Name(new TDeleteArrayAdapter<Type>(Name));

#endif

