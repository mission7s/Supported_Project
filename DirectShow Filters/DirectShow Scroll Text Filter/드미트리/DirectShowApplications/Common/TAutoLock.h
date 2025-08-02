#ifndef TAutoLockH
#define TAutoLockH
#include <SyncObjs.hpp>

// locks a critical section, and unlocks it automatically
// when the lock goes out of scope
class TAutoLock
{

	// make copy constructor and assignment operator inaccessible

	TAutoLock(const TAutoLock &refAutoLock);
	TAutoLock &operator=(const TAutoLock &refAutoLock);

protected:
	TCriticalSection *m_pLock;

public:
	TAutoLock(TCriticalSection *plock)
	{
		m_pLock = plock;
		m_pLock->Enter();
	};

	~TAutoLock()
	{
		m_pLock->Leave();
	};
};

#ifdef _STLP_AUTO_PTR_H
//	To enable following definition include <memory> before this file

//	Extension for auto_ptr
//	Allows to use smart pointers with critical sections
//	without adding ->get() with TAutoLock
//	For example:
//  TDAutoPtr <TCriticalSection> MyLock = new TCriticalSection;	//	create crit section wrapped by smart pointer
//	TAutoLock Locker(&MyLock);	//	operator & returns pointer to original crit section
//
template <class _Tp> class TDAutoPtr : public std::auto_ptr<_Tp>
{
public:
	explicit TDAutoPtr(_Tp* __px) { this->__set(__px); }
	_Tp* operator&() const { return get(); }
};
#endif

#endif