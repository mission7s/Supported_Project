#ifndef _DAVIS_RESULT_CHECKS_
#define _DAVIS_RESULT_CHECKS_

#if !defined(LOGS)
#error Please define LOGS macro for strings logging
#endif

#if !defined(DXUtilsH)
#error Please include DXUtils.h
#endif
//---------------------------------------------------------------------------
// useful log/check/control macros
// LOGS(Level, String) must be defined
// for example:
// #define LOGS(Level, Str) if (m_Logger && m_Logger->Acceptable(Level)) {Log(Level, (WideString(Str) + WideSprintf(L". Line:%d", __LINE__)));}

// logging
#define LOG(Level, Str) LOGS(Level, WideSprintf Str )
#define LOGD(Str) LOG(lmlDebug, Str)
#define LOGSD(Str) LOGS(lmlDebug, Str)
#define LOGE(Str) LOG(lmlError, Str)
#define LOGSE(Str) LOGS(lmlError, Str)

// result checking
//---------------------------------------------------------------------------
// logs DirectShow error for given hr
#define LOG_DX_ERROR(hr) LOG(lmlError, (L"DX Error '%ls', hr=0x%X", FormatDXError(hr), hr))
// logs bad pointer error
#define LOG_PTR_ERROR(ptr) LOG(lmlError, (L"Bad pointer '" #ptr "'"));
// if hr failed then logs error message with method name included
#define LOG_IF_FAIL(hr, method) if (FAILED(hr)) { LOG(lmlError, (L"Method '" #method "' failed"));}
// if hr failed then logs error message 
#define LOG_STR_IF_FAIL(hr, Str) if (FAILED(hr)) { LOG(lmlError, Str);}

// if hr is bad then logs DX error and return retval
#define CHECK_DX_RETURN_VAL(hr, retval)  if FAILED(hr) { LOG_DX_ERROR(hr); return retval;}
// same as before but return E_FAIL
#define CHECK_DX_RETURN(hr) CHECK_DX_RETURN_VAL(hr, E_FAIL)
// if COM object ptr is NULL then logs error and returns retval
#define CHECK_OBJECT_RETURN_VAL(ptr, retval)  if (ptr == NULL) { LOG_PTR_ERROR(ptr); return retval;}
// same as before but return E_FAIL
#define CHECK_OBJECT_RETURN(ptr) CHECK_OBJECT_RETURN_VAL(ptr, E_FAIL)
// same as before but return E_POINTER
#define CHECK_POINTER_RETURN(ptr)  CHECK_OBJECT_RETURN_VAL(ptr, E_POINTER)

// if hr failed then logs error mesage with method name included and return retval
#define CHECK_RETURN_VAL(hr, method, retval) if (FAILED(hr)) { LOG_IF_FAIL(hr, method); return retval;}
// if hr failed then logs wrror mesage with method name included and return E_FAIL
#define CHECK_RETURN(hr, method) CHECK_RETURN_VAL(hr, method, E_FAIL)

// if hr failed then logs error mesage and return retval
#define CHECK_RETURN_STR_VAL(hr, Str, retval) if (FAILED(hr)) { LOG_STR_IF_FAIL(hr, Str); return retval;}
// if hr failed then logs error mesage and return E_FAIL
#define CHECK_RETURN_STR(hr, Str) CHECK_RETURN_STR_VAL(hr, Str, E_FAIL)

// return retval if hr failed
#define CHECK_NOLOG_RETURN_VAL(hr, retval)  if FAILED(hr) { return retval;}
// return E_FAIL if hr failed
#define CHECK_NOLOG_RETURN(hr) CHECK_NOLOG_RETURN_VAL(hr, E_FAIL)

//---------------------------------------------------------------------------
#endif
