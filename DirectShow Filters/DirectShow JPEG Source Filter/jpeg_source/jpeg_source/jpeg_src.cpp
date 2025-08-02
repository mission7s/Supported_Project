//------------------------------------------------------------------------------
// File: jpeg_src.cpp
//
// Desc: Implementation of filter behaviors
//       for the jpeg source/parser filter.  
// Author: Anil Sasidharan (anilvpr@gmail.com)
//
//------------------------------------------------------------------------------

#include <streams.h>
#include <olectl.h>
#include <initguid.h>

#include <windows.h>


#pragma warning(disable:4710)  // 'function': function not inlined (optimzation)



#include "stdio.h"
#include "jpeglib.h"

#include "jpeg_src.h"

// Setup data

const AMOVIESETUP_MEDIATYPE sudOpPinTypes =
{
    &MEDIATYPE_Video,       // Major type
    &MEDIASUBTYPE_NULL      // Minor type
};

const AMOVIESETUP_PIN sudOpPin =
{
    L"Output",              // Pin string name
    FALSE,                  // Is it rendered
    TRUE,                   // Is it an output
    FALSE,                  // Can we have none
    FALSE,                  // Can we have many
    &CLSID_NULL,            // Connects to filter
    NULL,                   // Connects to pin
    1,                      // Number of types
    &sudOpPinTypes };       // Pin details

const AMOVIESETUP_FILTER sudJpegSrcFilter =
{
    &CLSID_JPEG_SrcDecFilter,    // Filter CLSID
    L"JPEG SrcDec Filter",       // String name
    MERIT_DO_NOT_USE,       // Filter merit
    1,                      // Number pins
    &sudOpPin               // Pin details
};


// COM global table of objects in this dll

CFactoryTemplate g_Templates[] = {
  { L"JPEG SrcDec Filter"
  , &CLSID_JPEG_SrcDecFilter
  , CJpegSrcDecFilter::CreateInstance
  , NULL
  , &sudJpegSrcFilter }
};
int g_cTemplates = sizeof(g_Templates) / sizeof(g_Templates[0]);


////////////////////////////////////////////////////////////////////////
//
// Exported entry points for registration and unregistration 
// (in this case they only call through to default implementations).
//
////////////////////////////////////////////////////////////////////////

//
// DllRegisterServer
//
// Exported entry points for registration and unregistration
//
STDAPI DllRegisterServer()
{
    return AMovieDllRegisterServer2(TRUE);

} // DllRegisterServer


//
// DllUnregisterServer
//
STDAPI DllUnregisterServer()
{
    return AMovieDllRegisterServer2(FALSE);

} // DllUnregisterServer


//
// DllEntryPoint
//
extern "C" BOOL WINAPI DllEntryPoint(HINSTANCE, ULONG, LPVOID);

BOOL APIENTRY DllMain(HANDLE hModule, 
                      DWORD  dwReason, 
                      LPVOID lpReserved)
{
	return DllEntryPoint((HINSTANCE)(hModule), dwReason, lpReserved);
}

//
// CreateInstance
//
//
CUnknown * WINAPI CJpegSrcDecFilter::CreateInstance(LPUNKNOWN lpunk, HRESULT *phr)
{
    ASSERT(phr);

    CUnknown *punk = new CJpegSrcDecFilter(lpunk, phr);
    if(punk == NULL)
    {
        if(phr)
            *phr = E_OUTOFMEMORY;
    }
    return punk;

} // CreateInstance


//
// Constructor
//

CJpegSrcDecFilter::CJpegSrcDecFilter(LPUNKNOWN lpunk, HRESULT *phr) :
    CSource(NAME("JPEG SrcDec Filter"), lpunk, CLSID_JPEG_SrcDecFilter)
{
    ASSERT(phr);
    CAutoLock cAutoLock(&m_cStateLock);

	
    m_paStreams = (CSourceStream **) new CJpegDecStream*[1];
    if(m_paStreams == NULL)
    {
        if(phr)
            *phr = E_OUTOFMEMORY;

        return;
    }

    this->m_pJpegStream = new CJpegDecStream(phr, this, L"JPEG SrcDec");

	m_paStreams[0] = this->m_pJpegStream;


    if(m_paStreams[0] == NULL)
    {
        if(phr)
            *phr = E_OUTOFMEMORY;

        return;
    }

	
} // (Constructor)


	
BOOL CJpegSrcDecFilter::ReadTheFile(LPCTSTR lpszFileName)
{
    
    // Open the requested file
    HANDLE hFile = CreateFile(lpszFileName,
                              GENERIC_READ,
                              FILE_SHARE_READ,
                              NULL,
                              OPEN_EXISTING,
                              0,
                              NULL);
    if (hFile == INVALID_HANDLE_VALUE) 
    {
        DbgLog((LOG_TRACE, 2, TEXT("Could not open %s\n"), lpszFileName));
        return FALSE;
    }


    // Close the file
    CloseHandle(hFile);

	
    return TRUE;
}


STDMETHODIMP CJpegSrcDecFilter::Load(LPCOLESTR lpwszFileName, const AM_MEDIA_TYPE *pmt)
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

		
        /*  Work out file type */
        cmt.bTemporalCompression = TRUE;	       //???
        cmt.lSampleSize = 1;


		char *file_extn;
		file_extn = &m_pDosFileName[cch - 4];

		if(strncmp(file_extn, "jpg", 3) && strncmp(file_extn, "JPG", 3) && strncmp(file_extn, "anl", 3))
		{
			/* The input file extension must be "jpg" or "JPG"*/
			MessageBox(0, m_pFileName, L"Unsupported File Type", MB_OK);
			goto out_err;
		}

		if(this->m_pJpegStream->DecodeFile() == FALSE)
		{
			goto out_err;
		}

		MessageBox(0, m_pFileName, L"[jpeg_src_filter] image decoded", MB_OK);

        return S_OK;

out_err:
		delete m_pFileName;
		delete m_pDosFileName;
#ifndef UNICODE
		delete lpszFileName;
#endif        
		return E_FAIL;
}





//
// Constructor
//
CJpegDecStream::CJpegDecStream(HRESULT *phr,
                         CJpegSrcDecFilter *pParent,
                         LPCWSTR pPinName) :
    CSourceStream(NAME("JPEG SrcDec"),phr, pParent, pPinName),
    m_iImageWidth(320),
    m_iImageHeight(240),
    m_iDefaultRepeatTime(20)
{
    ASSERT(phr);
    CAutoLock cAutoLock(&m_cSharedState);

	m_pParent = pParent;

	img_width = 0;
	img_height = 0;
	num_components = 0;
	m_lStride = 0;

} // (Constructor)




//
// Destructor
//
CJpegDecStream::~CJpegDecStream()
{
    CAutoLock cAutoLock(&m_cSharedState);


} // (Destructor)


unsigned char **CJpegDecStream::pic_calloc(unsigned char **p, int row, int col) 
{
  int i;
  
  p = (unsigned char **) calloc(row,sizeof(unsigned char *));
  if(!p){
    MessageBox(0, L"memory allocation error",L"Error", MB_OK);
    return NULL;
  }
  for(i=0;i<row;i++){
    p[i] = (unsigned char *) calloc(col,sizeof(unsigned char));
    if(!p[i]){
      MessageBox(0, L"memory allocation error",L"Error", MB_OK);
	  return NULL;
    }
  }
  return p;
}

void CJpegDecStream::pic_free(unsigned char **p, int row)
{
  int i;

  for (i=0; i<row; i++){
    free(p[i]);
  }

  free(p);
}



int CJpegDecStream::decompress_jpeg(char *file_name, struct jpeg_decompress_struct *cinfo)
{
	FILE *jpegin;
    unsigned char *scan_line;
  int i, j, in_width, in_height, out_width, out_height, quality;
  
  struct jpeg_error_mgr jerr;
  JSAMPROW row_pointer[1];

  //sprintf(file_name, "%s.jpg", "testimg");
  if((jpegin = fopen(file_name, "rb")) == NULL){
    fprintf(stderr, "cannot open %s\n", file_name);
    return -1;
  }

  cinfo->err = jpeg_std_error(&jerr);
  jpeg_create_decompress(cinfo);
  jpeg_stdio_src(cinfo, jpegin);
  jpeg_read_header(cinfo, TRUE);

  jpeg_start_decompress(cinfo);
	
	in_width = cinfo->output_width;
	in_height = cinfo->output_height;

 

	//pImgBuf = pic_calloc(pImgBuf, in_height, in_width*3);
	pImgBuf = pic_calloc(pImgBuf, in_height, (in_width * cinfo->output_components));

	if(pImgBuf != NULL)
	{
		while (cinfo->output_scanline < in_height) 
		{
			jpeg_read_scanlines(cinfo, &pImgBuf[cinfo->output_scanline], 1);
		}
	}
 
	jpeg_finish_decompress(cinfo);
  

  jpeg_destroy_decompress(cinfo);
  fclose(jpegin);

  return 0;
}


BOOL CJpegDecStream::DecodeFile(void)
{
	if(decompress_jpeg(this->m_pParent->GetSourceFile(), &this->m_cinfo) < 0)
	{
		MessageBox(0, L"decompress_jpeg failed", L"Error", MB_OK);
		return FALSE;
	}
	return TRUE;
}



//
// FillBuffer
//
//
HRESULT CJpegDecStream::FillBuffer(IMediaSample *pms)
{
	//static BOOL buffer_filled = false;

    CheckPointer(pms,E_POINTER);
   
	//if(buffer_filled == TRUE)
		//return S_FALSE;

	BYTE *pData;
    long lDataLen;

    pms->GetPointer(&pData);
    lDataLen = pms->GetSize();

	
	if(lDataLen < (this->m_cinfo.output_width * this->m_cinfo.image_height * this->m_cinfo.out_color_components))
	{
		printf("\nError");
	}

    ZeroMemory(pData, lDataLen);
    {
        CAutoLock cAutoLockShared(&m_cSharedState);
		
#if 0
		int data_size = (this->m_cinfo.image_width * this->m_cinfo.num_components);
		for(int i=0; i < this->m_cinfo.image_height; i++)
		{
			memcpy(&pData[(i*data_size)], pImgBuf[i], data_size);
		}
#endif

#if 1
 		int data_size = (this->m_cinfo.output_width * this->m_cinfo.out_color_components);
		int offset = 0;
		
		for(int i=0; i < this->m_cinfo.output_height; i++)
		{
			memcpy(&pData[offset], pImgBuf[i], data_size);
			offset += (data_size + (m_lStride - data_size));
		}
#endif
        // The current time is the sample's start
        CRefTime rtStart = m_rtSampleTime;

        // Increment to find the finish time
        m_rtSampleTime += (LONG)m_iRepeatTime;

        pms->SetTime((REFERENCE_TIME *) &rtStart,(REFERENCE_TIME *) &m_rtSampleTime);
    }

	//buffer_filled = true;

	pms->SetActualDataLength((this->m_cinfo.output_width * this->m_cinfo.image_height * this->m_cinfo.out_color_components));
    pms->SetSyncPoint(TRUE);
    return NOERROR;

} // FillBuffer


//
// Notify
//
// Alter the repeat rate according to quality management messages sent from
// the downstream filter (often the renderer).  Wind it up or down according
// to the flooding level - also skip forward if we are notified of Late-ness
//
STDMETHODIMP CJpegDecStream::Notify(IBaseFilter * pSender, Quality q)
{
    // Adjust the repeat rate.
    if(q.Proportion<=0)
    {
        m_iRepeatTime = 1000;        // We don't go slower than 1 per second
    }
    else
    {
        m_iRepeatTime = m_iRepeatTime*1000 / q.Proportion;
        if(m_iRepeatTime>1000)
        {
            m_iRepeatTime = 1000;    // We don't go slower than 1 per second
        }
        else if(m_iRepeatTime<10)
        {
            m_iRepeatTime = 10;      // We don't go faster than 100/sec
        }
    }

    // skip forwards
    if(q.Late > 0)
        m_rtSampleTime += q.Late;

    return NOERROR;

} // Notify


//
// GetMediaType
//
//
HRESULT CJpegDecStream::GetMediaType(int iPosition, CMediaType *pmt)
{
    CheckPointer(pmt,E_POINTER);

	CAutoLock cAutoLock(m_pFilter->pStateLock());
    if(iPosition < 0)
    {
        return E_INVALIDARG;
    }

    // Have we run off the end of types?

    if(iPosition > 0)
    {
        return VFW_S_NO_MORE_ITEMS;
    }

    VIDEOINFO *pvi = (VIDEOINFO *) pmt->AllocFormatBuffer(sizeof(VIDEOINFO));

    if(NULL == pvi)
        return(E_OUTOFMEMORY);

    ZeroMemory(pvi, sizeof(VIDEOINFO));

    switch(iPosition)
    {
        case 0:
        {   // Return our 24bit format

            pvi->bmiHeader.biCompression = BI_RGB;
            pvi->bmiHeader.biBitCount    = 24;

	        break;
        }

  
    }

	
    
    pvi->bmiHeader.biSize       = sizeof(BITMAPINFOHEADER);
    
	pvi->bmiHeader.biWidth      = this->m_cinfo.output_width;

    /*For BITMAP, the height must be given -ve. If biHeight is negative, the bitmap is a 
	top-down DIB and its origin is the upper-left corner. */
	pvi->bmiHeader.biHeight     = (0 - (this->m_cinfo.output_height)); 
	
    pvi->bmiHeader.biPlanes     = 1;
    pvi->bmiHeader.biSizeImage  = GetBitmapSize(&pvi->bmiHeader);
    pvi->bmiHeader.biClrImportant = 0;

    SetRectEmpty(&(pvi->rcSource)); // we want the whole image area rendered.
    SetRectEmpty(&(pvi->rcTarget)); // no particular destination rectangle

    pmt->SetType(&MEDIATYPE_Video);
    pmt->SetFormatType(&FORMAT_VideoInfo);
    pmt->SetTemporalCompression(FALSE);

    // Work out the GUID for the subtype from the header info.
    const GUID SubTypeGUID = GetBitmapSubtype(&pvi->bmiHeader);
    pmt->SetSubtype(&SubTypeGUID);
    pmt->SetSampleSize(pvi->bmiHeader.biSizeImage);

    return NOERROR;

} // GetMediaType


//
// CheckMediaType
//
// We will accept 8, 16, 24 or 32 bit video formats, in any
// image size that gives room to bounce.
// Returns E_INVALIDARG if the mediatype is not acceptable
//
HRESULT CJpegDecStream::CheckMediaType(const CMediaType *pMediaType)
{
    CheckPointer(pMediaType,E_POINTER);

    if((*(pMediaType->Type()) != MEDIATYPE_Video) ||   // we only output video
       !(pMediaType->IsFixedSize()))                   // in fixed size samples
    {                                                  
        return E_INVALIDARG;
    }

    // Check for the subtypes we support
    const GUID *SubType = pMediaType->Subtype();
    if (SubType == NULL)
        return E_INVALIDARG;

    if(*SubType != MEDIASUBTYPE_RGB24)
    {
        return E_INVALIDARG;
    }

    // Get the format area of the media type
    VIDEOINFO *pvi = (VIDEOINFO *) pMediaType->Format();

    if(pvi == NULL)
        return E_INVALIDARG;

    
    return S_OK;  // This format is acceptable.

} // CheckMediaType


//
// DecideBufferSize
//
// This will always be called after the format has been sucessfully
// negotiated. So we have a look at m_mt to see what size image we agreed.
// Then we can ask for buffers of the correct size to contain them.
//
HRESULT CJpegDecStream::DecideBufferSize(IMemAllocator *pAlloc,
                                      ALLOCATOR_PROPERTIES *pProperties)
{
    CheckPointer(pAlloc,E_POINTER);
    CheckPointer(pProperties,E_POINTER);

    CAutoLock cAutoLock(m_pFilter->pStateLock());
    HRESULT hr = NOERROR;


	VIDEOINFO *pvi = (VIDEOINFO *) m_mt.Format();
    pProperties->cBuffers = 1;
    
	//do not use image width while computing the output size requirement. Instead use the stride itself*/
	pProperties->cbBuffer = (this->m_cinfo.output_height * this->m_lStride); 

    ASSERT(pProperties->cbBuffer);

    // Ask the allocator to reserve us some sample memory, NOTE the function
    // can succeed (that is return NOERROR) but still not have allocated the
    // memory that we requested, so we must check we got whatever we wanted

    ALLOCATOR_PROPERTIES Actual;
    hr = pAlloc->SetProperties(pProperties,&Actual);
    if(FAILED(hr))
    {
        return hr;
    }

    // Is this allocator unsuitable

    if(Actual.cbBuffer < pProperties->cbBuffer)
    {
        return E_FAIL;
    }

    
    ASSERT(Actual.cBuffers == 1);
    return NOERROR;

} // DecideBufferSize


//
// SetMediaType
//
// Called when a media type is agreed between filters
//
HRESULT CJpegDecStream::SetMediaType(const CMediaType *pMediaType)
{
    CAutoLock cAutoLock(m_pFilter->pStateLock());

    // Pass the call up to my base class

    HRESULT hr = CSourceStream::SetMediaType(pMediaType);

    if(SUCCEEDED(hr))
    {
        //VIDEOINFO * pvi = (VIDEOINFO *) m_mt.Format();
		VIDEOINFO *pvi = (VIDEOINFO *)pMediaType->pbFormat;

        if (pvi == NULL)
            return E_UNEXPECTED;

  		
		m_lStride = ((pvi->bmiHeader.biWidth * pvi->bmiHeader.biBitCount) + 7) / 8;     
		m_lStride = (m_lStride + 3) & ~3; 

        return NOERROR;
    } 

    return hr;

} // SetMediaType


//
// OnThreadCreate
//
// As we go active reset the stream time to zero
//
HRESULT CJpegDecStream::OnThreadCreate()
{
    CAutoLock cAutoLockShared(&m_cSharedState);
    m_rtSampleTime = 0;

    // we need to also reset the repeat time in case the system
    // clock is turned off after m_iRepeatTime gets very big
    m_iRepeatTime = m_iDefaultRepeatTime;

    return NOERROR;

} // OnThreadCreate


//
// SetPaletteEntries
//
// If we set our palette to the current system palette + the colours we want
// the system has the least amount of work to do whilst plotting our images,
// if this stream is rendered to the current display. The first non reserved
// palette slot is at m_Palette[10], so put our first colour there. Also
// guarantees that black is always represented by zero in the frame buffer
//
HRESULT CJpegDecStream::SetPaletteEntries(Colour color)
{
    CAutoLock cAutoLock(m_pFilter->pStateLock());

    HDC hdc = GetDC(NULL);  // hdc for the current display.
    UINT res = GetSystemPaletteEntries(hdc, 0, iPALETTE_COLORS, (LPPALETTEENTRY) &m_Palette);
    ReleaseDC(NULL, hdc);

    if(res == 0)
        return E_FAIL;

    switch(color)
    {
        case Red:
            m_Palette[10].peBlue  = 0;
            m_Palette[10].peGreen = 0;
            m_Palette[10].peRed   = 0xff;
            break;

        case Yellow:
            m_Palette[10].peBlue  = 0x0;
            m_Palette[10].peGreen = 0x0;
            m_Palette[10].peRed   = 0x0;
            break;

        case Blue:
            m_Palette[10].peBlue  = 0xff;
            m_Palette[10].peGreen = 0;
            m_Palette[10].peRed   = 0;
            break;

        case Green:
            m_Palette[10].peBlue  = 0;
            m_Palette[10].peGreen = 0xff;
            m_Palette[10].peRed   = 0;
            break;
    }

    m_Palette[10].peFlags = 0;
    return NOERROR;

} // SetPaletteEntries


