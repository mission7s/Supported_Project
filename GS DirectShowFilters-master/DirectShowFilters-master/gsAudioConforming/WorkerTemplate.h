//------------------------------------------------------------------------------
// Desc: Worker class template definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------
#pragma once
//------------------------------------------------------------------------------
template<class _Class>
class CCommonWorker
{
	friend _Class;
protected:
	HANDLE	m_TerminateEvent;
    HANDLE	m_StartEvent;
    HANDLE	m_DoneEvent;
    HANDLE	m_hThread;
	HRESULT	m_hr;
	bool volatile m_bTerminated;
	_Class	*m_pFilter;


    static DWORD WINAPI InitialThreadProc(LPVOID pv)
    {
		HRESULT hrCoInit = CoInitializeEx(NULL, COINIT_DISABLE_OLE1DDE/* | COINIT_MULTITHREADED*/);  
        CCommonWorker *pThis = (CCommonWorker *) pv;
		DWORD dwRet = pThis->ThreadProc();
		if (hrCoInit == S_OK) 
		{
			CoUninitialize();
		}
        return dwRet;
    };
    DWORD __fastcall ThreadProc(void)
    {
    	HANDLE Events[2] = {m_TerminateEvent, m_StartEvent};
    	do
        {
        	DWORD ret = WaitForMultipleObjects(2, Events, FALSE, INFINITE);
            if (ret == WAIT_OBJECT_0)
            {
             	break;
            }
            if (ret != (WAIT_OBJECT_0 + 1))
            {
             	break;
            }
            ResetEvent(m_StartEvent);
            //	process
        	m_hr = WorkerMethod();
            SetEvent(m_DoneEvent);
        }while(1);
        return 0;
    }
    virtual HRESULT WorkerMethod() = 0;

public:
	CCommonWorker(_Class *pFilter)
    {
		m_hr = S_OK;
		m_bTerminated = false;
		m_pFilter = pFilter;
     	m_TerminateEvent = CreateEvent(0, TRUE, FALSE, 0);
     	m_StartEvent = CreateEvent(0, TRUE, FALSE, 0);
     	m_DoneEvent = CreateEvent(0, TRUE, TRUE, 0);
        DWORD dwThreadID;
	    m_hThread = CreateThread(NULL,
                                    0,
                                    InitialThreadProc,
                                    this,
                                    0,
                                    &dwThreadID);
    };
	~CCommonWorker()
    {
    	Quit();
    	CloseHandle(m_TerminateEvent);
    	CloseHandle(m_StartEvent);
    	CloseHandle(m_DoneEvent);
    };
    void Quit(bool Wait = true)
    {
       	SetEvent(m_TerminateEvent);
		m_bTerminated = true;
        if (Wait && m_hThread)
        {
	        WaitForSingleObject(m_hThread, INFINITE);
        }
		if (m_hThread)
		{
			CloseHandle(m_hThread);
			m_hThread = 0;
		}
    }
    void BeginJob()
    {
    	WaitDone();
        ResetEvent(m_DoneEvent);
       	SetEvent(m_StartEvent);
    }
    HRESULT WaitDone()
    {
        WaitForSingleObject(m_DoneEvent, INFINITE);
		return m_hr;
    }
	HANDLE GetDoneEventHandle() { return m_DoneEvent; };
	HANDLE GetThreadHandle() { return m_hThread; };
    DWORD			Tag;
};
//------------------------------------------------------------------------------
