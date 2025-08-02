

/* this ALWAYS GENERATED file contains the definitions for the interfaces */


 /* File created by MIDL compiler version 7.00.0555 */
/* at Tue Dec 24 13:19:51 2013
 */
/* Compiler settings for gsPushSourceGenerator.idl:
    Oicf, W1, Zp8, env=Win32 (32b run), target_arch=X86 7.00.0555 
    protocol : dce , ms_ext, c_ext, robust
    error checks: allocation ref bounds_check enum stub_data 
    VC __declspec() decoration level: 
         __declspec(uuid()), __declspec(selectany), __declspec(novtable)
         DECLSPEC_UUID(), MIDL_INTERFACE()
*/
/* @@MIDL_FILE_HEADING(  ) */

#pragma warning( disable: 4049 )  /* more than 64k source lines */


/* verify that the <rpcndr.h> version is high enough to compile this file*/
#ifndef __REQUIRED_RPCNDR_H_VERSION__
#define __REQUIRED_RPCNDR_H_VERSION__ 475
#endif

#include "rpc.h"
#include "rpcndr.h"

#ifndef __RPCNDR_H_VERSION__
#error this stub requires an updated version of <rpcndr.h>
#endif // __RPCNDR_H_VERSION__


#ifndef __gsPushSourceGenerator_h_h__
#define __gsPushSourceGenerator_h_h__

#if defined(_MSC_VER) && (_MSC_VER >= 1020)
#pragma once
#endif

/* Forward Declarations */ 

#ifndef __IgsPushSourceGeneratorCallback_FWD_DEFINED__
#define __IgsPushSourceGeneratorCallback_FWD_DEFINED__
typedef interface IgsPushSourceGeneratorCallback IgsPushSourceGeneratorCallback;
#endif 	/* __IgsPushSourceGeneratorCallback_FWD_DEFINED__ */


#ifndef __IgsPushSourceGenerator_FWD_DEFINED__
#define __IgsPushSourceGenerator_FWD_DEFINED__
typedef interface IgsPushSourceGenerator IgsPushSourceGenerator;
#endif 	/* __IgsPushSourceGenerator_FWD_DEFINED__ */


#ifndef __gsPushSourceGenerator_FWD_DEFINED__
#define __gsPushSourceGenerator_FWD_DEFINED__

#ifdef __cplusplus
typedef class gsPushSourceGenerator gsPushSourceGenerator;
#else
typedef struct gsPushSourceGenerator gsPushSourceGenerator;
#endif /* __cplusplus */

#endif 	/* __gsPushSourceGenerator_FWD_DEFINED__ */


/* header files for imported files */
#include "oaidl.h"
#include "ocidl.h"
#include "strmif.h"

#ifdef __cplusplus
extern "C"{
#endif 



#ifndef __gsPushSourceGenerator_LIBRARY_DEFINED__
#define __gsPushSourceGenerator_LIBRARY_DEFINED__

/* library gsPushSourceGenerator */
/* [helpstring][version][uuid] */ 


EXTERN_C const IID LIBID_gsPushSourceGenerator;

#ifndef __IgsPushSourceGeneratorCallback_INTERFACE_DEFINED__
#define __IgsPushSourceGeneratorCallback_INTERFACE_DEFINED__

/* interface IgsPushSourceGeneratorCallback */
/* [object][helpstring][version][uuid] */ 


EXTERN_C const IID IID_IgsPushSourceGeneratorCallback;

#if defined(__cplusplus) && !defined(CINTERFACE)
    
    MIDL_INTERFACE("D2CC7FF0-5D5D-41E3-9AE5-EC6541198E35")
    IgsPushSourceGeneratorCallback : public IUnknown
    {
    public:
        virtual HRESULT __stdcall FillBuffer( 
            /* [in] */ IMediaSample *pSample,
            INT_PTR Cookie) = 0;
        
    };
    
#else 	/* C style interface */

    typedef struct IgsPushSourceGeneratorCallbackVtbl
    {
        BEGIN_INTERFACE
        
        HRESULT ( STDMETHODCALLTYPE *QueryInterface )( 
            IgsPushSourceGeneratorCallback * This,
            /* [in] */ REFIID riid,
            /* [annotation][iid_is][out] */ 
            __RPC__deref_out  void **ppvObject);
        
        ULONG ( STDMETHODCALLTYPE *AddRef )( 
            IgsPushSourceGeneratorCallback * This);
        
        ULONG ( STDMETHODCALLTYPE *Release )( 
            IgsPushSourceGeneratorCallback * This);
        
        HRESULT ( __stdcall *FillBuffer )( 
            IgsPushSourceGeneratorCallback * This,
            /* [in] */ IMediaSample *pSample,
            INT_PTR Cookie);
        
        END_INTERFACE
    } IgsPushSourceGeneratorCallbackVtbl;

    interface IgsPushSourceGeneratorCallback
    {
        CONST_VTBL struct IgsPushSourceGeneratorCallbackVtbl *lpVtbl;
    };

    

#ifdef COBJMACROS


#define IgsPushSourceGeneratorCallback_QueryInterface(This,riid,ppvObject)	\
    ( (This)->lpVtbl -> QueryInterface(This,riid,ppvObject) ) 

#define IgsPushSourceGeneratorCallback_AddRef(This)	\
    ( (This)->lpVtbl -> AddRef(This) ) 

#define IgsPushSourceGeneratorCallback_Release(This)	\
    ( (This)->lpVtbl -> Release(This) ) 


#define IgsPushSourceGeneratorCallback_FillBuffer(This,pSample,Cookie)	\
    ( (This)->lpVtbl -> FillBuffer(This,pSample,Cookie) ) 

#endif /* COBJMACROS */


#endif 	/* C style interface */




#endif 	/* __IgsPushSourceGeneratorCallback_INTERFACE_DEFINED__ */


#ifndef __IgsPushSourceGenerator_INTERFACE_DEFINED__
#define __IgsPushSourceGenerator_INTERFACE_DEFINED__

/* interface IgsPushSourceGenerator */
/* [object][helpstring][version][uuid] */ 


EXTERN_C const IID IID_IgsPushSourceGenerator;

#if defined(__cplusplus) && !defined(CINTERFACE)
    
    MIDL_INTERFACE("968E12E6-7861-4F8C-93B8-05D4F37F5333")
    IgsPushSourceGenerator : public IUnknown
    {
    public:
        virtual HRESULT __stdcall SetParam( 
            /* [in] */ AM_MEDIA_TYPE *pMediaType) = 0;
        
        virtual HRESULT __stdcall GetParam( 
            /* [out] */ AM_MEDIA_TYPE *pMediaType) = 0;
        
        virtual HRESULT __stdcall SetCallback( 
            /* [in] */ IgsPushSourceGeneratorCallback *pCallback,
            /* [in] */ INT_PTR Cookie) = 0;
        
    };
    
#else 	/* C style interface */

    typedef struct IgsPushSourceGeneratorVtbl
    {
        BEGIN_INTERFACE
        
        HRESULT ( STDMETHODCALLTYPE *QueryInterface )( 
            IgsPushSourceGenerator * This,
            /* [in] */ REFIID riid,
            /* [annotation][iid_is][out] */ 
            __RPC__deref_out  void **ppvObject);
        
        ULONG ( STDMETHODCALLTYPE *AddRef )( 
            IgsPushSourceGenerator * This);
        
        ULONG ( STDMETHODCALLTYPE *Release )( 
            IgsPushSourceGenerator * This);
        
        HRESULT ( __stdcall *SetParam )( 
            IgsPushSourceGenerator * This,
            /* [in] */ AM_MEDIA_TYPE *pMediaType);
        
        HRESULT ( __stdcall *GetParam )( 
            IgsPushSourceGenerator * This,
            /* [out] */ AM_MEDIA_TYPE *pMediaType);
        
        HRESULT ( __stdcall *SetCallback )( 
            IgsPushSourceGenerator * This,
            /* [in] */ IgsPushSourceGeneratorCallback *pCallback,
            /* [in] */ INT_PTR Cookie);
        
        END_INTERFACE
    } IgsPushSourceGeneratorVtbl;

    interface IgsPushSourceGenerator
    {
        CONST_VTBL struct IgsPushSourceGeneratorVtbl *lpVtbl;
    };

    

#ifdef COBJMACROS


#define IgsPushSourceGenerator_QueryInterface(This,riid,ppvObject)	\
    ( (This)->lpVtbl -> QueryInterface(This,riid,ppvObject) ) 

#define IgsPushSourceGenerator_AddRef(This)	\
    ( (This)->lpVtbl -> AddRef(This) ) 

#define IgsPushSourceGenerator_Release(This)	\
    ( (This)->lpVtbl -> Release(This) ) 


#define IgsPushSourceGenerator_SetParam(This,pMediaType)	\
    ( (This)->lpVtbl -> SetParam(This,pMediaType) ) 

#define IgsPushSourceGenerator_GetParam(This,pMediaType)	\
    ( (This)->lpVtbl -> GetParam(This,pMediaType) ) 

#define IgsPushSourceGenerator_SetCallback(This,pCallback,Cookie)	\
    ( (This)->lpVtbl -> SetCallback(This,pCallback,Cookie) ) 

#endif /* COBJMACROS */


#endif 	/* C style interface */




#endif 	/* __IgsPushSourceGenerator_INTERFACE_DEFINED__ */


EXTERN_C const CLSID CLSID_gsPushSourceGenerator;

#ifdef __cplusplus

class DECLSPEC_UUID("BF494D29-CCE4-4C70-9435-C0FD236F0D98")
gsPushSourceGenerator;
#endif
#endif /* __gsPushSourceGenerator_LIBRARY_DEFINED__ */

/* Additional Prototypes for ALL interfaces */

/* end of Additional Prototypes */

#ifdef __cplusplus
}
#endif

#endif


