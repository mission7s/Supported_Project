//------------------------------------------------------------------------------
// Desc: Filter's control interface definition
//
// Copyright (c) GeminiSoft Co., Ltd.  All rights reserved.
//------------------------------------------------------------------------------

#ifndef __IgsFramerateFixer__
#define __IgsFramerateFixer__

#ifdef __cplusplus
extern "C" {
#endif


    DECLARE_INTERFACE_(IgsFramerateFixer, IUnknown)
    {
        STDMETHOD(get_Enabled) (THIS_
            BOOL *bEnabled
        ) PURE;

        STDMETHOD(put_Enabled) (THIS_
            BOOL bEnabled
        ) PURE;

        STDMETHOD(get_AvgTimePerFrame) (THIS_
            LONGLONG *iAvgTimePerFrame
        ) PURE;

        STDMETHOD(put_AvgTimePerFrame) (THIS_
            LONGLONG iAvgTimePerFrame
        ) PURE;
  
    };

#ifdef __cplusplus
}
#endif

#endif // __IgsFramerateFixer__