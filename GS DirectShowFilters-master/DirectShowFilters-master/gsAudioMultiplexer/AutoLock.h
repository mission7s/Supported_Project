#pragma once
//------------------------------------------------------------------------------
#ifndef __GS_AUTOLOCK__
#define __GS_AUTOLOCK__

#include <windows.h>
//------------------------------------------------------------------------------
// wrapper for whatever critical section we have
class CCritSecL {

    // make copy constructor and assignment operator inaccessible

    CCritSecL(const CCritSecL &refCritSec);
    CCritSecL &operator=(const CCritSecL &refCritSec);

    CRITICAL_SECTION m_CritSec;

public:
    CCritSecL() {
        InitializeCriticalSection(&m_CritSec);
    };

    ~CCritSecL() {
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
class CAutoLockL {
    // make copy constructor and assignment operator inaccessible

    CAutoLockL(const CAutoLockL &refAutoLock);
    CAutoLockL &operator=(const CAutoLockL &refAutoLock);

protected:
    CCritSecL *m_pLock;

public:
    CAutoLockL(CCritSecL *pLock)
    {
        m_pLock = pLock;
		m_pLock->Lock();
    };

    ~CAutoLockL()
    {
		m_pLock->Unlock();
    };
};
#endif