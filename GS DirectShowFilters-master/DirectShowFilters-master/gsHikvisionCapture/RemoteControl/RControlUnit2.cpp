//---------------------------------------------------------------------------

#include <vcl.h>
#pragma hdrstop

#include "RControlUnit2.h"
//---------------------------------------------------------------------------
#pragma package(smart_init)
#pragma resource "*.dfm"
TForm2 *Form2;
//---------------------------------------------------------------------------
__fastcall TForm2::TForm2(TComponent* Owner)
	: TForm(Owner)
{
}
//---------------------------------------------------------------------------
bool TForm2::EditParams(CaptureParameters &Params)
{
#define PUT_PARAM(EditControlNum, ParamName) LabeledEdit##EditControlNum->Text = Params.##ParamName;
#define GET_PARAM(EditControlNum, ParamName) Params.##ParamName = LabeledEdit##EditControlNum->Text.ToInt();
	//	fill controls with current values
	PUT_PARAM(1, ChannelsCount);
	PUT_PARAM(2, ChannelNum);
	PUT_PARAM(3, IsOsdVisible);
	PUT_PARAM(4, OsdX);
	PUT_PARAM(5, OsdY);
    PUT_PARAM(6, OsdBrightness);
    PUT_PARAM(7, IQuantVal);
    PUT_PARAM(8, PQuantVal);
    PUT_PARAM(9, BQuantVal);
    PUT_PARAM(10, Maxbps);
    PUT_PARAM(11, KeyFrameIntervals);
    PUT_PARAM(12, BFrames);
    PUT_PARAM(13, PFrames);
    PUT_PARAM(14, FrameRate);
    PUT_PARAM(15, Brightness);
    PUT_PARAM(16, Contrast);
    PUT_PARAM(17, Saturation);
    PUT_PARAM(18, Hue);
    ComboBox1->ItemIndex = Params.BitrateControlMode;
    ComboBox2->ItemIndex = Params.EncoderPictureFormat;

    if (ShowModal() == mrOk)
    {
        GET_PARAM(2, ChannelNum);
        GET_PARAM(3, IsOsdVisible);
        GET_PARAM(4, OsdX);
        GET_PARAM(5, OsdY);
        GET_PARAM(6, OsdBrightness);
        GET_PARAM(7, IQuantVal);
        GET_PARAM(8, PQuantVal);
        GET_PARAM(9, BQuantVal);
        GET_PARAM(10, Maxbps);
        GET_PARAM(11, KeyFrameIntervals);
        GET_PARAM(12, BFrames);
        GET_PARAM(13, PFrames);
        GET_PARAM(14, FrameRate);
        GET_PARAM(15, Brightness);
        GET_PARAM(16, Contrast);
        GET_PARAM(17, Saturation);
        GET_PARAM(18, Hue);
	    Params.EncoderPictureFormat = ComboBox2->ItemIndex;

     	return true;
    }
    return false;
}
//---------------------------------------------------------------------------
