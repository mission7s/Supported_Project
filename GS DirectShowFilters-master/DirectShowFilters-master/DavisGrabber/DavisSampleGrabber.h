//------------------------------------------------------------------------------
// File: DavisSampleGrabber.h
//
// Desc: DirectShow sample code - Header file for the SampleGrabber
//       example filter
//
// Copyright (c) Microsoft Corporation.  All rights reserved.
//------------------------------------------------------------------------------
//------------------------------------------------------------------------------
// Define new GUID and IID for the sample grabber example so that they do NOT
// conflict with the official DirectX SampleGrabber filter
//------------------------------------------------------------------------------

// {55AA3777-B489-48C7-AA6E-ACC477BBCFC6}
DEFINE_GUID(CLSID_DavisSampleGrabber, 
0x55aa3777, 0xb489, 0x48c7, 0xaa, 0x6e, 0xac, 0xc4, 0x77, 0xbb, 0xcf, 0xc6);

// {4D3BC595-6F81-4D71-8540-C0B7812ECD5B}
DEFINE_GUID(IID_IDavisSampleGrabber, 
0x4d3bc595, 0x6f81, 0x4d71, 0x85, 0x40, 0xc0, 0xb7, 0x81, 0x2e, 0xcd, 0x5b);

#ifndef DAVIS_SAMPLE_GRABBER_H
#define DAVIS_SAMPLE_GRABBER_H

// We define a callback typedef for this example. 
// Normally, you would make the SampleGrabber support a COM interface, 
// and in one of its methods you would pass in a pointer to a COM interface 
// used for calling back. See the DirectX documentation for the SampleGrabber
// for more information.

typedef HRESULT (__stdcall *SAMPLECALLBACK) (
    IMediaSample *pSample, 
	BOOL *bDeliverSample,
	INT_PTR Cookie);


// We define the interface the app can use to program us
MIDL_INTERFACE("4D3BC595-6F81-4D71-8540-C0B7812ECD5B")
IDavisSampleGrabber : public IUnknown
{
    public:
        
        virtual HRESULT STDMETHODCALLTYPE SetAcceptedMediaTypes( 
            const AM_MEDIA_TYPE *pTypes, int TypesCount) = 0;
        
        virtual HRESULT STDMETHODCALLTYPE GetConnectedMediaType( 
            AM_MEDIA_TYPE *pType) = 0;
        
        virtual HRESULT STDMETHODCALLTYPE SetCallback( 
            SAMPLECALLBACK Callback, INT_PTR Cookie) = 0;
        
        virtual HRESULT STDMETHODCALLTYPE SetDeliveryBuffer( 
            ALLOCATOR_PROPERTIES props,
            BYTE *pBuffer) = 0;
};
#endif