unit UnitTestConsts;

interface

uses Winapi.Windows, Winapi.DirectShow9;

const
  CLSID_ScrollTextPushSource: TGUID = '{B9D1BD49-8E1B-4E01-AC25-BDE4C11ECBE9}';

  IID_ScrollTextPushSource: TGUID = '{C460FBF4-955D-46E9-88A3-10001D5DA2ED}';

type
  IScrollTextPushSource = interface(IunKnown)
  ['{C460FBF4-955D-46E9-88A3-10001D5DA2ED}']
    function SetScreenResolution(ScreenWidth, ScreenHeight: Integer): HRESULT; stdcall;
    function GetScreenResolution(out ScreenWidth, ScreenHeight: Integer): HRESULT; stdcall;
    function SetScreenDisplayPos(DisplayPos: Integer): HRESULT; stdcall;
    function GetScreenDisplayPos(out DisplayPos: Integer): HRESULT; stdcall;
    function SetText(Text: PChar): HRESULT; stdcall;
    function GetText(out Text: PChar): HRESULT; stdcall;
    function SetFont(FontHandle: HFont): HRESULT; stdcall;
    function GetFont(out FontHandle: HFont): HRESULT; stdcall;
    function SetFontColor(FontColor: COLORREF): HRESULT; stdcall;
    function GetFontColor(out FontColor: COLORREF): HRESULT; stdcall;
    function SetLineSpacing(LineSpacing: Integer): HRESULT; stdcall;
    function GetLineSpacing(out LineSpacing: Integer): HRESULT; stdcall;
    function SetBackgroundColor(BackgroundColor: COLORREF): HRESULT; stdcall;
    function GetBackgroundColor(out BackgroundColor: COLORREF): HRESULT; stdcall;
    function SetFrameRate(FrameRate: double): HRESULT; stdcall;
    function GetFrameRate(out FrameRate: double): HRESULT; stdcall;
    function SetScrollPixel(PixelCount: Int64): HRESULT; stdcall;
    function GetScrollPixel(out PixelCount: Int64): HRESULT; stdcall;
    function SetScrollRate(Rate: Double): HRESULT; stdcall;
    function GetScrollRate(out Rate: Double): HRESULT; stdcall;
    function SetPosition(Position: Int64): HRESULT; stdcall;
    function GetPosition(out Position: Int64): HRESULT; stdcall;
    function GetDuration(out Duration: Int64): HRESULT; stdcall;
  end;

implementation

end.
