//------------------------------------------------------------------------------
#ifndef __GS_WORKER__
#define __GS_WORKER__
//------------------------------------------------------------------------------

class CWorker
{
typedef bool (*CWorkerProcessingMethod)(CWorker *Caller);
protected:
    HANDLE m_TerminateEvent;
    HANDLE m_StartEvent;
    HANDLE m_DoneEvent;
    HANDLE m_hThread;

    static DWORD WINAPI InitialThreadProc(LPVOID pv)
    {
        CWorker * pThis = (CWorker *) pv;
        return pThis->ThreadProc();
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
            //	process
            if (WorkerMethod)
            {
                if(!WorkerMethod(this))
                {
                    break;
                }
            }
            ResetEvent(m_StartEvent);
            SetEvent(m_DoneEvent);
        }while(1);
        return 0;
    }
public:
    CWorker()
    {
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
    ~CWorker()
    {
        Quit();
        CloseHandle(m_TerminateEvent);
        CloseHandle(m_StartEvent);
        CloseHandle(m_DoneEvent);
    };
    void Quit(bool Wait = true)
    {
        SetEvent(m_TerminateEvent);
        if (Wait)
        {
            WaitForSingleObject(m_hThread, INFINITE);
        }
        CloseHandle(m_hThread);
    }
    void BeginJob()
    {
        WaitDone();
        ResetEvent(m_DoneEvent);
        SetEvent(m_StartEvent);
    }
    void WaitDone()
    {
        WaitForSingleObject(m_DoneEvent, INFINITE);
    }
    CWorkerProcessingMethod WorkerMethod;
    LONG_PTR	Tag;
    int		    Index;
};
//------------------------------------------------------------------------------


#endif
