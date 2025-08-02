#ifndef __ICODECPROP_H_5427
#define __ICODECPROP_H_5427

// ICodecProp
// {0F817204-82C8-4c12-884A-F45FB2F33A6E}
DEFINE_GUID(IID_ICodecProp, 
0xf817204, 0x82c8, 0x4c12, 0x88, 0x4a, 0xf4, 0x5f, 0xb2, 0xf3, 0x3a, 0x6e);

MIDL_INTERFACE("0F817204-82C8-4c12-884A-F45FB2F33A6E")
ICodecProp: public IUnknown
{
	STDMETHOD(SetProperty(const GUID *GUID, void *prop)) = 0;
	STDMETHOD(GetProperty(const GUID *GUID, void *prop)) = 0;
};

#endif // __ICODECPROP_H_5427
