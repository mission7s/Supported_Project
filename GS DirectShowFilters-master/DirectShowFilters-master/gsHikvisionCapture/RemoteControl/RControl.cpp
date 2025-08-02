//---------------------------------------------------------------------------

#include <vcl.h>
#pragma hdrstop
#include <objbase.h>
//---------------------------------------------------------------------------
USEFORM("RControlUnit1.cpp", Form1);
USEFORM("RControlUnit2.cpp", Form2);
//---------------------------------------------------------------------------
WINAPI WinMain(HINSTANCE, HINSTANCE, LPSTR, int)
{
	try
	{
	    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
		Application->Initialize();
		Application->CreateForm(__classid(TForm1), &Form1);
		Application->CreateForm(__classid(TForm2), &Form2);
		Application->Run();
	}
	catch (Exception &exception)
	{
		Application->ShowException(&exception);
	}
	catch (...)
	{
		try
		{
			throw Exception("");
		}
		catch (Exception &exception)
		{
			Application->ShowException(&exception);
		}
	}
	return 0;
}
//---------------------------------------------------------------------------
