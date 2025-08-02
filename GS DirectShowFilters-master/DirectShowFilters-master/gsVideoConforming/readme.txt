//------------------------------------------------------------------------------
GeminiSoft Video Conforming DirectShow Filter
//------------------------------------------------------------------------------
Description.
//------------------------------------------------------------------------------
This filter designated to conform input video to some predefined parameters including frame dimensions, 
picture aspect ratio, frame interlacing, fields order, frames per second speed and color space.
To make things faster it uses Intel® Integrated Performance Primitives Library and also 
it parallelize processing onto all logical CPU in system.
IIPP linked statically so we don't need to include this package to our distributive.
//------------------------------------------------------------------------------
Control.
//------------------------------------------------------------------------------
There are two ways to set filter parameters: property page and IgsVideoConforming control interface.
//------------------------------------------------------------------------------
IgsVideoConforming interface.
//------------------------------------------------------------------------------
Interface has methods:

SetInputParamsForcing([in] gsConformingParams *pParams)
GetInputParamsForcing([out, retval] gsConformingParams *pParams)
    User can force several input stream parameters: picture aspect, frame interlacing and region of interest.
    In this case filter will not use auto-detected parameters of input stream but will use specified here.

GetInputVideoParams([out, retval] gsVideoParams *pParams)	
    Return real input video parameters. Without forcing rules applying.
    
SetParams([in] gsConformingParams *pParams)
GetParams([out, retval] gsConformingParams *pParams)
    Set and gets video processing parameters. All parameters stored in gsConformingParams struct. 
//------------------------------------------------------------------------------
Members of struct gsConformingParams:
//------------------------------------------------------------------------------
gsVideoParams		VideoParams;
    Parameters of output video. Look gsVideoParams description.	
                    
int					UseSize;
    Boolean value. If 1 - then change input video frame size to size specified in VideoParams. 
    If 0 - do not change frame size. Default: 0.
    
int					UseAspect;
    Boolean value. If 1 - then use picture aspect ratio specified in VideoParams. 
    If 0 - use square pixel aspect ratio. Default: 0.

int					UseRegion;
    Boolean value. If 1 - then change input video frame region of interest to one specified in VideoParams. 
    If 0 - do not change region. Default: 0.
    Used only in SetInputParamsForcing and GetInputParamsForcing methods.
    
gsResizeMethods		ResizeMethod;
    Select resize method: Stretch, Inscribe or Circumscribe. Default: Inscribe
    
gsResizeAlgorithms	ResizeAlgorithm;
    Select resize algorithm: Lanczos, Bicubic or Bilinear. Default: Lanczos
    
int					UseFrameDuration;
    Boolean value. If 1 - then change input video speed to speed specified in VideoParams. 
    If 0 - do not change speed.  Default: 0.
    Speed defined via frame duration specified in 100-nanoseconds units.
    This is default unit in DirectShow.
    
gsSpeedChangeAlgorithms	SpeedChangeAlgorithm;
    Select speed changing algorithm: DropNCopy, or Blend. Default: Blend.
    In DropNCopy output stream uses nearest input frame, so video may be jerky.
    In Blend each output frame/field created by blending two nearest input frames/fields.
    Result is very good.
    
int					UseInterlaced;
    Boolean value. If 1 - then change input video frame type to type specified in VideoParams. 
    If 0 - do not change frame type. Affects Interlaced and TopFieldFirst members of VideoParams.  
    Default: 0.

gsDeinterlaceAlgorithms	DeinterlaceAlgorithm;
    Select deinterlace algorithm: Blend or CAVT. Default: CAVT - Content adaptive vertical temporal
    
int					UseVideoInfo2;
    Boolean value. If 1 then filter will propose mediatypes with FORMAT_VideoInfo2 and FORMAT_VideoInfo format types.
    If 0 - only FORMAT_VideoInfo type. Default: 1.
    
int					EnableRGB32Output;
    Boolean value. If 1 then filter will propose MEDIASUBTYPE_RGB32 media subtype on output pin. Default: 1.
int					EnableRGB24Output;
    Boolean value. If 1 then filter will propose MEDIASUBTYPE_RGB24 media subtype on output pin. Default: 1.
int					EnableYV12Output;
    Boolean value. If 1 then filter will propose MEDIASUBTYPE_YV12 media subtype on output pin. Default: 1. 
int					EnableYUY2Output;
    Boolean value. If 1 then filter will propose MEDIASUBTYPE_YUY2 media subtype on output pin. Default: 1. 
//------------------------------------------------------------------------------
Members of gsVideoParams struct:
//------------------------------------------------------------------------------

int			Width;		
int			Height;		
    Frame width and height in pixels. Default: 0x0.
int			AspectX;	
int			AspectY;	
    Frame Picture Aspect Ratio. Default: 0x0.
__int64		FrameDuration;
    Average frame duration in 100-nanoseconds units. Default: 0.
int			Interlaced;
    Boolean value. 1 - if video is interlaced, 0 - if frame-based. Default: 0.
int			TopFieldFirst;
    Boolean value. 1 - if interlaced video has Top-Field-First order, 0 - if Bottom-Field-First order. Default: 0.
int			BottomUp;
    Used internally
RECT		Region;
    Describes region of interest of input video. Ignored in context of output video.

//------------------------------------------------------------------------------
IgsVideoConforming2 interface.
//------------------------------------------------------------------------------
Interface has methods:

SetAllowedInputFormats([in] int FormatsMask);
GetAllowedInputFormats([out, retval] int *pFormatsMask);
    Sets and gets ORed flags of allowed input video formats:
        enum gsInputFormats
        {
            ifRGB32		= 1,
            ifRGB24		= 2,
            ifYUY2		= 4,
            ifUYVY		= 8,
            ifYV12		= 16,
            ifHDYC		= 32,
        }
//------------------------------------------------------------------------------
Global parameters.
//------------------------------------------------------------------------------
It is possible to control some global parameters. 
At loading filter checks existance of this INI file: 
%ALLUSERSPROFILE%\Documents\Gemiso\gsVideoConforming\gsVideoConforming.ini in XP
%PUBLIC%\Documents\Gemiso\gsVideoConforming\gsVideoConforming.ini in Vista+
 
If file exists filter opens "General" section and tries to read values:
MaxWorkersCount     - used to limit workers count on multiprocessor systems to limit memory consumption. Default is 8
LogFile             - full log file name. It will be created if needed. 
                        If value is empty or absent then filter checks %PUBLIC%\Documents\Gemiso\gsVideoConforming\gsVideoConforming.log file and if it exists then logs into it.
                        Otherwise logging turned off. 
SaveParams			- if 1 then filter save gsConformingParams structure after each SetParams call into "Params" section of this INI file. Default is 0.
LoadParams			- if 1 then filter try to load gsConformingParams structure from "Params" section of this INI file just after creation. Default is 0.