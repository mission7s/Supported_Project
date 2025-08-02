//------------------------------------------------------------------------------
// Desc: Filter's class definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#include "FilterClass.h"
#include <Dvdmedia.h>

extern WCHAR g_wszName[];


//------------------------------------------------------------------------------
//	CgsBufferFilterOutputPin class
//------------------------------------------------------------------------------
CgsBufferFilterOutputPin::CgsBufferFilterOutputPin(TCHAR *pObjectName,
							CTransInPlaceFilter *pFilter,
							HRESULT             *phr,
							LPCWSTR              pName) 
: CTransInPlaceOutputPin(pObjectName, pFilter, phr, pName),
m_pOutputQueue(NULL)
{
}
//------------------------------------------------------------------------------
CgsBufferFilterOutputPin::~CgsBufferFilterOutputPin()
{
   // Delete the output queus associated with the pin.
    if(m_pOutputQueue)
    {
        delete m_pOutputQueue;
        m_pOutputQueue = NULL;
    }
}
//------------------------------------------------------------------------------
// This is called when we start running or go paused. We create the
// output queue object to send data to our associated peer pin
//------------------------------------------------------------------------------
HRESULT CgsBufferFilterOutputPin::Active()
{
    CAutoLock lock_it(m_pLock);
    HRESULT hr = NOERROR;

    // Make sure that the pin is connected
    if(m_Connected == NULL)
        return NOERROR;

    // Create the output queue if we have to
    if(m_pOutputQueue == NULL)
    {
		BOOL UseQueue = FALSE;
		hr = ((CgsBufferFilter *)m_pFilter)->GetBufferMode(&UseQueue, NULL);
		m_pOutputQueue = new COutputQueue(m_Connected, &hr, FALSE, UseQueue);
        if(m_pOutputQueue == NULL)
		{
            return E_OUTOFMEMORY;
		}

        // Make sure that the constructor did not return any error
        if(FAILED(hr))
        {
            delete m_pOutputQueue;
            m_pOutputQueue = NULL;
            return hr;
        }
    }

    // Pass the call on to the base class
    return CTransInPlaceOutputPin::Active();
} 
//------------------------------------------------------------------------------
// This is called when we stop streaming
// We delete the output queue at this time
//
HRESULT CgsBufferFilterOutputPin::Inactive()
{
    CAutoLock lock_it(m_pLock);

    // Delete the output queus associated with the pin.
    if(m_pOutputQueue)
    {
        delete m_pOutputQueue;
        m_pOutputQueue = NULL;
    }

    return CTransInPlaceOutputPin::Inactive();
} 
//------------------------------------------------------------------------------
HRESULT CgsBufferFilterOutputPin::Deliver(IMediaSample *pMediaSample)
{
    CheckPointer(pMediaSample, E_POINTER);

    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
	{
        return NOERROR;
	}

    pMediaSample->AddRef();
    return m_pOutputQueue->Receive(pMediaSample);
} 
//------------------------------------------------------------------------------
HRESULT CgsBufferFilterOutputPin::DeliverEndOfStream()
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
	{
        return NOERROR;
	}

    m_pOutputQueue->EOS();
    return NOERROR;

} 
//------------------------------------------------------------------------------
HRESULT CgsBufferFilterOutputPin::DeliverBeginFlush()
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
	{
        return NOERROR;
	}

    m_pOutputQueue->BeginFlush();
    return NOERROR;

} 
//------------------------------------------------------------------------------
HRESULT CgsBufferFilterOutputPin::DeliverEndFlush()
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
	{
        return NOERROR;
	}

    m_pOutputQueue->EndFlush();
    return NOERROR;

} 
//------------------------------------------------------------------------------
HRESULT CgsBufferFilterOutputPin::DeliverNewSegment(REFERENCE_TIME tStart, 
                                         REFERENCE_TIME tStop,  
                                         double dRate)
{
    // Make sure that we have an output queue
    if(m_pOutputQueue == NULL)
	{
        return NOERROR;
	}

	m_pOutputQueue->NewSegment(tStart, tStop, dRate);
    return S_OK;
} 
//------------------------------------------------------------------------------
//	CgsBufferFilterInputPin class
//------------------------------------------------------------------------------
CgsBufferFilterInputPin::CgsBufferFilterInputPin(TCHAR *pObjectName,
							CTransInPlaceFilter *pFilter,
							HRESULT             *phr,
							LPCWSTR              pName) 
: CTransInPlaceInputPin(pObjectName, pFilter, phr, pName)
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsBufferFilterInputPin::NotifyAllocator(IMemAllocator * pAllocator,
                                 BOOL bReadOnly)
{
	//	Let's tell base class that allocator is readonly to force
	//	filter to use different allocators and copy samples if m_bModifiesData is also TRUE
	HRESULT hrB = CTransInPlaceInputPin::NotifyAllocator(pAllocator, TRUE);
	IMemAllocator *pOutputAllocator = ((CgsBufferFilter *)m_pTIPFilter)->OutputPin()->PeekAllocator();
	HRESULT hr;
	//	Now we will correct buffers count
	if (pOutputAllocator && m_pTIPFilter)
	{
		BOOL IsBuffer = FALSE;
		int MinBuffers;
		hr = ((CgsBufferFilter *)m_pTIPFilter)->GetBufferMode(&IsBuffer, &MinBuffers); 
		if (SUCCEEDED(hr) && IsBuffer)
		{
			ALLOCATOR_PROPERTIES Props, Actual;
			hr = pOutputAllocator->GetProperties(&Props);
			if (SUCCEEDED(hr))
			{
				Props.cBuffers = max(Props.cBuffers, MinBuffers);	
			}
			hr = pOutputAllocator->SetProperties(&Props, &Actual);
		}
	}
	return hrB;
}
//------------------------------------------------------------------------------
//	CgsBufferFilter class
//------------------------------------------------------------------------------
CUnknown * WINAPI CgsBufferFilter::CreateInstance(LPUNKNOWN pUnk, HRESULT *phr)
{
    CgsBufferFilter *pFilter = new CgsBufferFilter((TCHAR *)g_wszName, pUnk, phr);
    if (pFilter == NULL) 
    {
        *phr = E_OUTOFMEMORY;
    }
    return pFilter;
}
//------------------------------------------------------------------------------
CgsBufferFilter::CgsBufferFilter(TCHAR *Name, LPUNKNOWN pUnk, HRESULT *phr)
: CTransInPlaceFilter(Name, pUnk, CLSID_gsBufferFilter, phr, FALSE) 
{
	m_bModifiesData = TRUE;	// TRUE:copy samples - using different allocators
	m_UsingBuffering = TRUE;
	m_MinBuffers	= 10;
}
//------------------------------------------------------------------------------
CgsBufferFilter::~CgsBufferFilter()
{
}
//------------------------------------------------------------------------------
STDMETHODIMP CgsBufferFilter::NonDelegatingQueryInterface(REFIID riid, void **ppv)
{
    CheckPointer(ppv, E_POINTER);

 /*   if (riid == __uuidof(IReferenceClock)) 
	{
        return GetInterface((IReferenceClock *) this, ppv);
    } */
    if (riid == __uuidof(IgsBufferCopy)) 
	{
        return GetInterface((IgsBufferCopy *) this, ppv);
    } 
	return CTransInPlaceFilter::NonDelegatingQueryInterface(riid, ppv);

} 
//------------------------------------------------------------------------------
HRESULT CgsBufferFilter::CheckInputType(const CMediaType* mtIn)
{
	if (mtIn->cbFormat && mtIn->pbFormat)
	{
		BITMAPINFOHEADER *pBmih = 0;
		if (mtIn->formattype == FORMAT_VideoInfo2)
		{
			VIDEOINFOHEADER2 *pVih = (VIDEOINFOHEADER2 *)mtIn->pbFormat;
			pBmih = &pVih->bmiHeader;
		}
		if (mtIn->formattype == FORMAT_VideoInfo)
		{
			VIDEOINFOHEADER *pVih = (VIDEOINFOHEADER *)mtIn->pbFormat;
			pBmih = &pVih->bmiHeader;
		}
		if (pBmih && pBmih->biHeight < 0)
		{
			//	we do not allow VMR renderer to connect
			return VFW_E_TYPE_NOT_ACCEPTED;
		}
	}
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT CgsBufferFilter::Transform(IMediaSample *pSample)
{
	BOOL dif = UsingDifferentAllocators();
	ALLOCATOR_PROPERTIES PropIn, PropOut;
	HRESULT hr, hr2;
	hr = ((CgsBufferFilterInputPin *)m_pInput)->PeekAllocator()->GetProperties(&PropIn);
	hr2 = ((CgsBufferFilterOutputPin *)m_pOutput)->PeekAllocator()->GetProperties(&PropOut);
	return S_OK;
}
//------------------------------------------------------------------------------
CBasePin *CgsBufferFilter::GetPin(int n)
{
    HRESULT hr = S_OK;

    // Create an input pin if not already done

    if (m_pInput == NULL) {

        m_pInput = new CgsBufferFilterInputPin( NAME("TransInPlace input pin")
                                            , this        // Owner filter
                                            , &hr         // Result code
                                            , L"Input"    // Pin name
                                            );

        // Constructor for CTransInPlaceInputPin can't fail
        ASSERT(SUCCEEDED(hr));
    }

    // Create an output pin if not already done

    if (m_pInput!=NULL && m_pOutput == NULL) {

        m_pOutput = new CgsBufferFilterOutputPin( NAME("TransInPlace output pin")
                                              , this       // Owner filter
                                              , &hr        // Result code
                                              , L"Output"  // Pin name
                                              );

        // a failed return code should delete the object

        ASSERT(SUCCEEDED(hr));
        if (m_pOutput == NULL) {
            delete m_pInput;
            m_pInput = NULL;
        }
    }

    // Return the appropriate pin

    ASSERT (n>=0 && n<=1);
    if (n == 0) {
        return m_pInput;
    } else if (n==1) {
        return m_pOutput;
    } else {
        return NULL;
    }

} 
//------------------------------------------------------------------------------
//	Control interface methods
//------------------------------------------------------------------------------
HRESULT __stdcall CgsBufferFilter::SetCopyMode(BOOL DoCopy)
{
	CAutoLock cParamslock(&m_ParamLock);
	CAutoLock cFilterState(&m_csFilter);
	if (m_bModifiesData != (DoCopy == TRUE))
	{
		if (m_pInput->IsConnected())
		{
			return VFW_E_WRONG_STATE;
		}
		m_bModifiesData = (DoCopy == TRUE);
	}
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsBufferFilter::GetCopyMode(BOOL *pDoCopy)
{
	CheckPointer(pDoCopy, E_INVALIDARG);
	CAutoLock cParamslock(&m_ParamLock);
	*pDoCopy = m_bModifiesData ? TRUE : FALSE; 
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsBufferFilter::SetBufferMode(BOOL DoBuffering, int MinBuffers)
{
	CAutoLock cParamslock(&m_ParamLock);
	CAutoLock cFilterState(&m_csFilter);

	if (!IsStopped())
	{
		return VFW_E_WRONG_STATE;
	}

	if (m_UsingBuffering != DoBuffering)
	{
		m_UsingBuffering = DoBuffering;
	}
	if (m_MinBuffers != MinBuffers && MinBuffers > 0)
	{
		m_MinBuffers = MinBuffers;
	}
	return S_OK;
}
//------------------------------------------------------------------------------
HRESULT __stdcall CgsBufferFilter::GetBufferMode(BOOL *pDoBuffering, int *pMinBuffers)
{
	CAutoLock cParamslock(&m_ParamLock);
	if (pDoBuffering)
	{
		*pDoBuffering = m_UsingBuffering;
	}
	if (pMinBuffers)
	{
		*pMinBuffers = m_MinBuffers;
	}
	return S_OK;
}
//------------------------------------------------------------------------------

