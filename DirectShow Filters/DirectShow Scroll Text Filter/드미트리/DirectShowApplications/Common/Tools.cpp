//---------------------------------------------------------------------------
#pragma hdrstop
#include "Tools.h"
//---------------------------------------------------------------------------
#pragma package(smart_init)
//---------------------------------------------------------------------------
//	Always use "." as decimal point separator
long double	__fastcall StrToFloatWP(const AnsiString S)
{
	char CurDecimalSeparator = DecimalSeparator;
	DecimalSeparator = '.';
	long double	Rez = StrToFloat(S);
	DecimalSeparator = CurDecimalSeparator;
	return Rez;
}
//---------------------------------------------------------------------------
//	Always use "." as decimal point separator
AnsiString	__fastcall FloatToStrWP(long double Value)
{
	char CurDecimalSeparator = DecimalSeparator;
	DecimalSeparator = '.';
	AnsiString	Rez = FloatToStr(Value);
	DecimalSeparator = CurDecimalSeparator;
	return Rez;
}
//---------------------------------------------------------------------------

