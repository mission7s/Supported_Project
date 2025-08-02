//---------------------------------------------------------------------------
// my version of VCL functions
#ifndef ReplaceVCLH
#define ReplaceVCLH
//---------------------------------------------------------------------------
namespace ReplaceVCL
{
// FileExists in VCL can return wrong result in some cases  
__inline bool FileExists(const AnsiString FileName)
{
	return GetFileAttributesA(FileName.c_str()) != INVALID_FILE_ATTRIBUTES;
}
//---------------------------------------------------------------------------
__inline bool FileExists(const WideString FileName)
{
	return GetFileAttributesW(FileName.c_bstr()) != INVALID_FILE_ATTRIBUTES;
}
//---------------------------------------------------------------------------
} //namespace
using namespace ReplaceVCL;
//---------------------------------------------------------------------------
#endif