object Form1: TForm1
  Left = 356
  Top = 144
  Width = 547
  Height = 339
  Caption = 'DirectShow Prompter'
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnClose = FormClose
  OnDestroy = FormDestroy
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 13
  object Label1: TLabel
    Left = 9
    Top = 128
    Width = 31
    Height = 13
    Caption = 'Speed'
  end
  object Label2: TLabel
    Left = 288
    Top = 128
    Width = 20
    Height = 13
    Caption = 'Size'
  end
  object Memo1: TMemo
    Left = 8
    Top = 8
    Width = 521
    Height = 113
    ImeName = 'Microsoft Office IME 2007'
    Lines.Strings = (
      'DirectShow FAQ'
      '3 out of 5 rated this helpful - Rate this topic '
      
        'This article answers many frequently asked questions about Micro' +
        'soft DirectShow.'
      'What operating systems does DirectShow support? '
      'DirectShow is available in all supported versions of Windows.'
      'How much COM knowledge do I need to program with DirectShow? '
      
        'For application development, you need to understand the basics o' +
        'f working with COM objects: how to '
      
        'instantiate them, access the interfaces they expose, and manage ' +
        'reference counts on those interfaces. Filter '
      'development requires more COM knowledge.'
      'What formats does DirectShow support?'
      
        'See Supported Formats in DirectShow <http://msdn.microsoft.com/e' +
        'n-us/library/dd407173(v=vs.85).aspx>.'
      'Is there a DirectShow Hardware Compatibility List (HCL)?'
      
        'No. DirectShow uses Microsoft DirectDraw and Microsoft DirectSou' +
        'nd hardware capabilities if they are '
      
        'available. When no special hardware is available, DirectShow use' +
        's GDI to draw video and the waveOut * '
      'multimedia APIs to play audio.'
      'What languages can I use to write a DirectShow application?'
      
        'DirectShow is designed primarily for C++ development. A small su' +
        'b-set of the DirectShow API is exposed '
      'through Visual Basic 6.0; however, this feature is deprecated.'
      'Will DirectShow ever be accessible through managed code?'
      
        'Microsoft has no current plans to implement a managed DirectShow' +
        ' API.'
      'What compiler do I need for DirectShow development?'
      
        'Any compiler capable of generating Component Object Model (COM) ' +
        'objects should work once the compiler'#39's '
      'environment has been configured correctly.'
      'How does DirectShow relate to Microsoft DirectX?'
      
        'Internally, DirectShow uses DirectSound and DirectDraw when the ' +
        'hardware supports it. The Video Renderer '
      
        'and Overlay Mixer filters use DirectDraw 3 and DirectDraw 5 surf' +
        'aces. The Video Mixing Renderer 7 '
      
        '(Windows XP only) uses DirectDraw 7 surfaces. The Video Mixing R' +
        'enderer 9 and the Enhanced Video '
      
        'Renderer use the latest Microsoft Direct3D APIs. You do not need' +
        ' to use the other DirectX APIs to write a '
      'DirectShow application, although it is possible to combine them.'
      'How does DirectShow relate to Microsoft ActiveMovie?'
      
        'ActiveMovie was the original name for DirectShow. The term Activ' +
        'eMovie is no longer used.'
      
        'Is the source code to the GraphEdit utility available? Can Graph' +
        'Edit be redistributed?'
      
        'No, the source is not available, and Graphedt.exe is not redistr' +
        'ibutable.'
      'Do DMOs replace DirectShow filters?'
      
        'Microsoft DirectX Media Objects (DMOs) can be used in a DirectSh' +
        'ow application. For encoders, decoders, '
      
        'and effects, you are encouraged to write a DMO instead of a Dire' +
        'ctShow filter. (Note: If you want to use '
      
        'DirectX Video Acceleration in your decoder, you must implement i' +
        't as a filter.) For other purposes, a '
      
        'DirectShow filter might be more appropriate. For more informatio' +
        'n about DMOs, see DirectX Media Objects '
      
        '<http://msdn.microsoft.com/en-us/library/dd375474(v=vs.85).aspx>' +
        '.'
      
        'I'#39'm playing an AVI format file with Windows Media Player. I can ' +
        'hear the audio, but there doesn'#39't seem to be '
      'any video-instead, I just see black. What'#39's wrong?'
      
        'Probably the file was encoded with a codec that is not present o' +
        'n your system. Although the AVI file format is '
      
        'common, AVI files can be created with many different compression' +
        ' formats (codecs). If you try to play an AVI '
      
        'file that uses an unsupported codec, you might hear the audio co' +
        'mponent, but the video will display as a '
      'black screen or the screen contents will remain unchanged.'
      
        'Note Windows Media Player often attempts to download and install' +
        ' a codec if it is not present on your system.'
      
        'How do I build my application? What libraries and header files d' +
        'o I need?'
      
        'See Setting Up the Build Environment <http://msdn.microsoft.com/' +
        'en-us/library/dd377592(v=vs.85).aspx>.'
      
        'GraphEdit displays a lot of filters that aren'#39't documented. What' +
        ' are these filters?'
      
        'GraphEdit enumerates all of the filters that are registered on y' +
        'our system in a filter category. This might include '
      
        'filters installed by third-party applications, or installed by o' +
        'ther Microsoft technologies, such as Windows Media '
      
        'or NetMeeting. Also, some DirectShow filters act as wrappers for' +
        ' codecs or hardware devices, with each '
      
        'codec or device appearing as a distinct filter. The Microsoft H.' +
        '263 Video Codec is used by NetMeeting and is '
      
        'no longer supported in DirectShow. For more information, see Enu' +
        'merating Devices and Filters '
      
        '<http://msdn.microsoft.com/en-us/library/dd375615(v=vs.85).aspx>' +
        '.'
      'I'#39'm having trouble building my custom graph programmatically.'
      
        'First try building the filter graph with GraphEdit. This tool en' +
        'ables you to simulate lots of possibilities quickly. '
      
        'GraphEdit is always a great place to test out the graph before a' +
        'ttempting to build it with source code.'
      
        'For more information about graph building, see the following art' +
        'icles:'
      
        'Building the Filter Graph <http://msdn.microsoft.com/en-us/libra' +
        'ry/dd318242(v=vs.85).aspx> '
      
        'Enumerating Objects in a Filter Graph <http://msdn.microsoft.com' +
        '/en-us/library/dd375619(v=vs.85).aspx> '
      
        'How can I detect whether DirectShow is installed on a given mach' +
        'ine? '
      
        'Call CoCreateInstance to create an instance of the Filter Graph ' +
        'Manager. If this call succeeds, DirectShow is '
      
        'installed on the machine. The following code shows how to do thi' +
        's:'
      'C++ '
      
        'Copy <javascript:if (window.epx.codeSnippet)window.epx.codeSnipp' +
        'et.copyCode'
      
        '('#39'CodeSnippetContainerCode_d69ca662-1f6a-40ed-b76e-add90571dcff'#39 +
        ');> '
      ''
      ''
      'IGraphBuilder *pGraph;'
      ''
      'HRESULT hr = CoCreateInstance(CLSID_FilterGraph,'
      '    NULL, CLSCTX_INPROC_SERVER,'
      '    IID_IGraphBuilder, (void **) &pGraph);'
      ''
      ''
      
        'How do I change a filter'#39's settings without displaying the prope' +
        'rty page?'
      
        'Most filters expose one or more interfaces for setting propertie' +
        's on the filter. Consult the reference page for the '
      
        'filter in question. (See DirectShow Filters <http://msdn.microso' +
        'ft.com/en-us/library/dd375464'
      '(v=vs.85).aspx>.)'
      'Can I test my filter with GraphEdit?'
      
        'While you are developing a filter, GraphEdit can help you to vis' +
        'ualize the connections between filters. It can '
      
        'also provide a quick test of a filter'#39's functionality. However, ' +
        'it is not meant as a robust test platform.'
      'At what privilege ring do filters run?'
      
        'Filters run at ring 3, although some filters control streaming d' +
        'evices that run at ring 0. For more information, see '
      
        'How Hardware Devices Participate in the Filter Graph <http://msd' +
        'n.microsoft.com/en-us/library/dd388914'
      '(v=vs.85).aspx>.'
      'Do I need to use a kernel debugger?'
      
        'That depends on your specific project. Installing the DirectX de' +
        'bug runtime libraries means that you are '
      
        'installing debug drivers and other kernel mode components, and t' +
        'hat if your application causes a debug '
      
        'assert in one of these components, your machine will automatical' +
        'ly reboot unless you have a kernel debugger '
      'attached to your process.'
      'When I run my application in the debugger, it crashes.'
      
        'Some decoders are designed not to work while the application is ' +
        'attached to the debugger. Try running the '
      'application outside the debugger.'
      'How does the DEFINE_GUID macro work?'
      
        'The DEFINE_GUID macro solves the problem of declaring extern ref' +
        'erences to GUID values in your source '
      
        'code. For example, suppose that your project has three source fi' +
        'les, Src1.cpp, Src2.cpp, and Src3.cpp, and '
      
        'all three files use a certain GUID value that you have defined. ' +
        'The GUID value must be defined exactly once '
      
        'in your project, and the other source files must declare extern ' +
        'references to it. With the DEFINE_GUID macro, '
      
        'you can use the same header file for both purposes. In your head' +
        'er file, declare the GUID as follows:'
      'C++ '
      
        'Copy <javascript:if (window.epx.codeSnippet)window.epx.codeSnipp' +
        'et.copyCode'
      
        '('#39'CodeSnippetContainerCode_39665543-0058-4116-9dcd-69fa28874adb'#39 +
        ');> '
      ''
      ''
      'DEFINE_GUID(CLSID_MyObject, '
      
        '0x00000000, 0x0000, 0x0000, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, ' +
        '0x00, 0x00);'
      ''
      ''
      
        '(Where this example has zeroes, put the actual GUID values.) You' +
        ' can use the Guidgen.exe utility to create a '
      
        'new GUID and paste it into the header file in the DEFINE_GUID fo' +
        'rmat. Include this header file in every '
      
        'source file that references the GUID. In exactly one of the sour' +
        'ce files, include the header file Initguid.h '
      'before your header file. For example:'
      'C++ '
      
        'Copy <javascript:if (window.epx.codeSnippet)window.epx.codeSnipp' +
        'et.copyCode'
      
        '('#39'CodeSnippetContainerCode_82db93b1-d177-430d-8d88-9aa1b36bb576'#39 +
        ');> '
      ''
      ''
      '// Src1.cpp'
      '#include <initguid.h>'
      '#include "MyGuids.h"'
      ''
      '// Src2.cpp'
      '#include "MyGuids.h"'
      ''
      '// Src3.cpp'
      '#include "MyGuids.h"'
      ''
      ''
      
        'Wherever the Initguid.h header file is not included, the DEFINE_' +
        'GUID macro creates an extern reference to '
      
        'the GUID value. When the Initguid.h header file is included, it ' +
        'redefines the DEFINE_GUID macro so that '
      'DEFINE_GUID creates a defining declaration of the GUID.'
      
        'If you do not include Initguid.h in any of the source files, you' +
        ' will get a link error "unresolved external symbol." '
      
        'If you include Initguid.h twice for the same GUID, you will get ' +
        'a compile error "redefinition; multiple '
      
        'initialization." To resolve these errors, make sure that Initgui' +
        'd.h is included exactly once. Also, do not include '
      
        'Initguid.h inside a precompiled header file, because in effect t' +
        'he precompiled header is included in every '
      'source file.'
      'Related topics')
    ScrollBars = ssBoth
    TabOrder = 0
  end
  object Button1: TButton
    Left = 8
    Top = 184
    Width = 75
    Height = 25
    Caption = 'Start'
    TabOrder = 1
    OnClick = Button1Click
  end
  object Button2: TButton
    Left = 104
    Top = 184
    Width = 75
    Height = 25
    Caption = 'Stop'
    TabOrder = 2
    OnClick = Button2Click
  end
  object EditSpeed: TEdit
    Left = 48
    Top = 128
    Width = 41
    Height = 21
    ImeName = 'Microsoft Office IME 2007'
    ReadOnly = True
    TabOrder = 3
    Text = '1'
  end
  object EditSize: TEdit
    Left = 312
    Top = 128
    Width = 49
    Height = 21
    ImeName = 'Microsoft Office IME 2007'
    TabOrder = 4
    Text = '120'
  end
  object ProgressBarPrepare: TProgressBar
    Left = 8
    Top = 216
    Width = 521
    Height = 17
    Min = 0
    Max = 100
    TabOrder = 5
  end
  object TrackBarSpeed: TTrackBar
    Left = 88
    Top = 128
    Width = 185
    Height = 45
    Max = 20
    Min = -20
    Orientation = trHorizontal
    Frequency = 1
    Position = 1
    SelEnd = 0
    SelStart = 0
    TabOrder = 6
    TickMarks = tmBottomRight
    TickStyle = tsAuto
    OnChange = TrackBarSpeedChange
  end
  object Button3: TButton
    Left = 376
    Top = 128
    Width = 75
    Height = 25
    Caption = 'FullScreen'
    TabOrder = 7
    OnClick = Button3Click
  end
end
