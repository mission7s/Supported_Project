//------------------------------------------------------------------------------
// File: jpeg_src.h
//
// Desc: Implementation of filter behaviors
//       for the jpeg source/parser filter.  
// Author: Anil Sasidharan (anilvpr@gmail.com)
//
//------------------------------------------------------------------------------



// {89283E90-6E4F-4a6a-928A-1B75F0420242}
DEFINE_GUID(CLSID_JPEG_SrcDecFilter, 
0x89283e90, 0x6e4f, 0x4a6a, 0x92, 0x8a, 0x1b, 0x75, 0xf0, 0x42, 0x2, 0x42);


//------------------------------------------------------------------------------
// Forward Declarations
//------------------------------------------------------------------------------
// The class managing the output pin
class CJpegDecStream;


class CJpegSrcDecFilter : public CSource, public IFileSourceFilter
{
public:

    static CUnknown * WINAPI CreateInstance(LPUNKNOWN lpunk, HRESULT *phr);

private:

    // It is only allowed to to create these objects with CreateInstance
    CJpegSrcDecFilter(LPUNKNOWN lpunk, HRESULT *phr);

	DECLARE_IUNKNOWN

    STDMETHODIMP NonDelegatingQueryInterface(REFIID riid, void **ppv)
    {
        if (riid == IID_IFileSourceFilter) {
            return GetInterface((IFileSourceFilter *)this, ppv);
        } else {
            return CSource::NonDelegatingQueryInterface(riid, ppv);
        }
    }

    /*  IFileSourceFilter methods */

    //  Load a (new) file
	STDMETHODIMP Load(LPCOLESTR lpwszFileName, const AM_MEDIA_TYPE *pmt);

#if 0
    STDMETHODIMP Load(LPCOLESTR lpwszFileName, const AM_MEDIA_TYPE *pmt)
    {
        CheckPointer(lpwszFileName, E_POINTER);

        // lstrlenW is one of the few Unicode functions that works on win95
        int cch = lstrlenW(lpwszFileName) + 1;

#ifndef UNICODE
        TCHAR *lpszFileName=0;
        lpszFileName = new char[cch * 2];
        if (!lpszFileName) {
      	    return E_OUTOFMEMORY;
        }
        WideCharToMultiByte(GetACP(), 0, lpwszFileName, -1,
    			lpszFileName, cch, NULL, NULL);
#else
        TCHAR lpszFileName[MAX_PATH]={0};
        lstrcpy(lpszFileName, lpwszFileName);
#endif
        //CAutoLock lck(&m_csFilter);

        /*  Check the file type */

		if (NULL == pmt) 
		{
			cmt.SetType(&MEDIATYPE_Stream);
			cmt.SetSubtype(&MEDIASUBTYPE_NULL);
	    } 
		else 
		{
			cmt = *pmt;
		}


        if (!ReadTheFile(lpszFileName)) {
#ifndef UNICODE
            delete [] lpszFileName;
#endif
            return E_FAIL;
        }


		m_pDosFileName = new char[cch];
		if(m_pDosFileName != NULL)
		{
			memset(m_pDosFileName, 0, cch);
			WideCharToMultiByte(CP_ACP, 
                        0, 
                        lpszFileName, 
                        -1, 
                        m_pDosFileName, 
                        cch, 
                        NULL, 
                        NULL);
		}

        m_pFileName = new WCHAR[cch];

        if (m_pFileName!=NULL)
    	    CopyMemory(m_pFileName, lpwszFileName, cch*sizeof(WCHAR));

		MessageBox(0, m_pFileName, L"File Name", MB_OK);

        /*  Work out file type */
        cmt.bTemporalCompression = TRUE;	       //???
        cmt.lSampleSize = 1;


        return S_OK;
    }
#endif


    // Modeled on IPersistFile::Load
    // Caller needs to CoTaskMemFree or equivalent.

    STDMETHODIMP GetCurFile(LPOLESTR * ppszFileName, AM_MEDIA_TYPE *pmt)
    {
        CheckPointer(ppszFileName, E_POINTER);
        *ppszFileName = NULL;

        if (m_pFileName!=NULL) {
        	DWORD n = sizeof(WCHAR)*(1+lstrlenW(m_pFileName));

            *ppszFileName = (LPOLESTR) CoTaskMemAlloc( n );
            if (*ppszFileName!=NULL) {
                  CopyMemory(*ppszFileName, m_pFileName, n);
            }
        }

        if (pmt!=NULL) {
            CopyMediaType(pmt, &cmt);
        }

        return NOERROR;
    }

public:
	char *GetSourceFile(void)
	{
		return m_pDosFileName;
	}

private:

	BOOL ReadTheFile(LPCTSTR lpszFileName);
	

private:
    LPWSTR		m_pFileName;
	char		*m_pDosFileName;
    LONGLONG	m_llSize;
    PBYTE		m_pbData;
    CMediaType	cmt;

	CJpegDecStream *m_pJpegStream;
	
}; 


class CJpegDecStream : public CSourceStream
{

public:

    CJpegDecStream(HRESULT *phr, CJpegSrcDecFilter *pParent, LPCWSTR pPinName);
    ~CJpegDecStream();

    HRESULT FillBuffer(IMediaSample *pms);

    HRESULT DecideBufferSize(IMemAllocator *pIMemAlloc,
                             ALLOCATOR_PROPERTIES *pProperties);

    HRESULT SetMediaType(const CMediaType *pMediaType);

    HRESULT CheckMediaType(const CMediaType *pMediaType);
    HRESULT GetMediaType(int iPosition, CMediaType *pmt);

    HRESULT OnThreadCreate(void);

    STDMETHODIMP Notify(IBaseFilter * pSender, Quality q);

	BOOL DecodeFile(void);

private:
	unsigned char **pic_calloc(unsigned char **, int, int);
	void pic_free(unsigned char **, int);
	int decompress_jpeg(char *file_name, struct jpeg_decompress_struct *cinfo);

private:

    int m_iImageHeight;                 // The current image height
    int m_iImageWidth;                  // And current image width
    int m_iRepeatTime;                  // Time in msec between frames
    const int m_iDefaultRepeatTime;     // Initial m_iRepeatTime

    int m_iPixelSize;                   // The pixel size in bytes
    PALETTEENTRY m_Palette[256];        // The optimal palette for the image

    CCritSec m_cSharedState;            
    CRefTime m_rtSampleTime;            // The time stamp for each sample
    
    // set up the palette appropriately
    enum Colour {Red, Blue, Green, Yellow};
    HRESULT SetPaletteEntries(Colour colour);

	/*for jpeg image data*/
	int img_width;
	int img_height;
	int num_components;
	
	CJpegSrcDecFilter *m_pParent;
	struct jpeg_decompress_struct m_cinfo;
	unsigned char **pImgBuf;
	LONG m_lStride;
	
}; 
    
