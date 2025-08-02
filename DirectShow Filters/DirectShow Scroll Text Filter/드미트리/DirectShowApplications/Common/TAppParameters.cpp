//---------------------------------------------------------------------------
//	File: 		TAppParameters.cpp
//
//	Version:	1.2
//
//	Summary: 	Declares classes wich offers methods for application's
//         		options support - saving in INI file or Windows registry,
//				loading, linking to visual controls, etc.
//
//	Classes:    TAppParameters, TAppParameter
//
//	Functions:
//
//	Author:		Dmitry Sinitsyn, www.davisr.com
//---------------------------------------------------------------------------
#define NO_WIN32_LEAN_AND_MEAN
#pragma hdrstop
#include <shlobj.h>
#include <vcl.h>
#include "TAppParameters.h"
#include <IniFiles.hpp>
#include <StrUtils.hpp>
#include <CheckLst.hpp>
#include <Registry.hpp>
#ifdef USE_ALPHASKINS_IN_PARAMS
#include <sCheckListBox.hpp>
#include <sComboBox.hpp>
#include <sCheckBox.hpp>
#endif
#pragma package(smart_init)
char *CannotFindFormatString = "Error: cannot find parameter '%s'";
char *CannotFindFormatStringID = "Error: cannot find parameter with ID '%d'";
//---------------------------------------------------------------------------
__fastcall TAppParameter::TAppParameter(AnsiString 	AName,
										AnsiString	ACliName,
										StorePlaces	AStorePlace,
										AnsiString 	AStoreCategoryName,
										int			AType,
										Variant 	AValue,
										AnsiString	AVisualComponentName,
										AnsiString 	ACliHelp)
{
	Name				= AName;
	CliName				= ACliName;
	CliHelp				= ACliHelp;
	StorePlace			= AStorePlace;
	StoreCategoryName	= AStoreCategoryName;
	Type				= AType;
	Value				= AValue.AsType(AType);
	VisualComponentName	= AVisualComponentName;
	m_ID				= -1;
	if (AType == varCommand)
	{
		//	this is command description
		//	used only ih PrintHelp method
		StorePlace = None;
		VisualComponentName = "";
	}
}
//---------------------------------------------------------------------------
Variant __fastcall TAppParameters::GetValue(AnsiString Name)
{
	TAppParameter *Par = FindParameter(Name);
	Variant Ret;
	Ret.Clear();
	if (Par)
	{
		Ret = Par->Value;
	}
	else if (ThrowExceptionOnError)
	{
		throw Exception(AnsiString().sprintf(CannotFindFormatString, Name));
	}
	return Ret;
}
//---------------------------------------------------------------------------
Variant __fastcall TAppParameters::SetValue(AnsiString Name, Variant NewValue)
{
	TAppParameter *Par = FindParameter(Name);
	Variant Ret;
	Ret.Clear();
	if (Par)
	{
		Ret = Par->Value = NewValue;
	}
	else if (ThrowExceptionOnError)
	{
		throw Exception(AnsiString().sprintf(CannotFindFormatString, Name));

	}
	return Ret;
}
//---------------------------------------------------------------------------
Variant __fastcall TAppParameters::GetValueByID(int ID)
{
	TAppParameter *Par = FindParameter(ID);
	Variant Ret;
	Ret.Clear();
	if (Par)
	{
		Ret = Par->Value;
	}
	else if (ThrowExceptionOnError)
	{
		throw Exception(AnsiString().sprintf(CannotFindFormatStringID, ID));

	}
	return Ret;
}
//---------------------------------------------------------------------------
Variant __fastcall TAppParameters::SetValueByID(int ID, Variant NewValue)
{
	TAppParameter *Par = FindParameter(ID);
	Variant Ret;
	Ret.Clear();
	if (Par)
	{
		Ret = Par->Value = NewValue;
	}
	else if (ThrowExceptionOnError)
	{
		throw Exception(AnsiString().sprintf(CannotFindFormatStringID, ID));

	}
	return Ret;
}
//---------------------------------------------------------------------------
TAppParameter *__fastcall TAppParameters::FindParameter(AnsiString Name)
{
	int i;
	for (i = 0; i < Count; i++)
	{
		if (Items[i]->Name == Name)
		{
			return Items[i];
		}
	}
	return NULL;
}
//---------------------------------------------------------------------------
TAppParameter *__fastcall TAppParameters::FindParameter(int ID)
{
	int i;
	for (i = 0; i < Count; i++)
	{
		if (Items[i]->ID == ID)
		{
			return Items[i];
		}
	}
	return NULL;
}
//---------------------------------------------------------------------------
TAppParameter *__fastcall TAppParameters::FindParameterByCliName(AnsiString CliName)
{
	int i;
	for (i = 0; i < Count; i++)
	{
		if (Items[i]->CliName == CliName)
		{
			return Items[i];
		}
	}
	return NULL;
}
//---------------------------------------------------------------------------

__fastcall TAppParameters::TAppParameters(AnsiString CompanyName, AnsiString AppTitle)
{
	Files 		= new TStringList();
	Commands 	= new TStringList();
	ThrowExceptionOnError = true;
	m_CompanyName	= CompanyName;
	m_AppTitle		= AppTitle;
	m_Counter		= -1;
	if (m_CompanyName.IsEmpty())
	{
		m_CompanyName = "DefaultCompany";
	}
	if (m_AppTitle.IsEmpty())
	{
		m_AppTitle = "DefaultApplication";
	}

	IniLocalName 	= ChangeFileExt(Application->ExeName, ".ini");
	KeyName 		= "\\Software\\" + m_CompanyName + "\\" + m_AppTitle;
	char buf[MAX_PATH];
	IniUserName = "nul:";
	if (SHGetSpecialFolderPath(NULL, buf, CSIDL_APPDATA, FALSE))
	{
		IniUserName = AnsiString(buf) + "\\" + m_CompanyName + "\\"
					  + m_AppTitle + "\\" + ExtractFileName(IniLocalName);
	}
	IniUserDocName = "nul:";
	if (SHGetSpecialFolderPath(NULL, buf, CSIDL_MYDOCUMENTS, FALSE))
	{
		IniUserDocName = AnsiString(buf) + "\\" + m_CompanyName + "\\"
						 + m_AppTitle + "\\" + ExtractFileName(IniLocalName);
	}
	IniAllName = "nul:";
	if (SHGetSpecialFolderPath(NULL, buf, CSIDL_COMMON_APPDATA , FALSE))
	{
		IniAllName = AnsiString(buf) + "\\" + m_CompanyName + "\\"
					 + m_AppTitle + "\\" + ExtractFileName(IniLocalName);
	}
	IniAllDocName = "nul:";
	if (SHGetSpecialFolderPath(NULL, buf, CSIDL_COMMON_DOCUMENTS , FALSE))
	{
		IniAllDocName = AnsiString(buf) + "\\" + m_CompanyName + "\\"
						+ m_AppTitle + "\\" + ExtractFileName(IniLocalName);
	}
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::LoadValues()
{
	int i;
	TIniFile *Ini = NULL;
	TIniFile *pIniLocal = new TIniFile(IniLocalName);
	TIniFile *pIniAll = new TIniFile(IniAllName);
	TIniFile *pIniUser = new TIniFile(IniUserName);
	TIniFile *pIniAllDoc = new TIniFile(IniAllDocName);
	TIniFile *pIniUserDoc = new TIniFile(IniUserDocName);
	TRegistry *Reg = new TRegistry(KEY_READ);
	TAppParameter *Par;
	AnsiString Str, Str2;

	for (i = 0; i < Count; i++)
	{
		Par = Items[i];
		switch (Par->StorePlace)
		{
		case IniLocal: 	Ini = pIniLocal; break;
		case IniAll: 	Ini = pIniAll; break;
		case IniUser: 	Ini = pIniUser; break;
		case IniAllDoc: 	Ini = pIniAllDoc; break;
		case IniUserDoc: 	Ini = pIniUserDoc; break;
		default: 		Ini = NULL;
		}
		if (Ini)
		{
			switch (Par->Type)
			{
			case varString:
				Par->Value = Ini->ReadString(Par->StoreCategoryName, Par->Name, Par->Value);
				break;
			case varBoolean:
				Par->Value = Ini->ReadBool(Par->StoreCategoryName, Par->Name, Par->Value);
				break;
			case varDouble:
				//	Always use '.' as decimal dot
				Str = Ini->ReadString(Par->StoreCategoryName, Par->Name, "");
				if (!Str.IsEmpty())
				{
					Par->Value = atof(Str.c_str());
				}
				break;
			case varCommand:
				break;
			default:
				Par->Value = Ini->ReadInteger(Par->StoreCategoryName, Par->Name, Par->Value.AsType(varInteger));
				break;
			}
			continue;
		}

		if (Par->StorePlace == RegAll || Par->StorePlace == RegUser)
		{
			if (Par->StorePlace == RegAll)
			{
				Reg->RootKey = HKEY_LOCAL_MACHINE;
			}
			else
			{
				Reg->RootKey = HKEY_CURRENT_USER;
			}
			Str2 = KeyName;
			if (!Par->StoreCategoryName.IsEmpty())
			{
				Str2 += "\\" + Par->StoreCategoryName;
			}
			try
			{
				if (Reg->OpenKeyReadOnly(Str2) && Reg->ValueExists(Par->Name))
				{

					switch (Par->Type)
					{
					case varString:
						Par->Value = Reg->ReadString(Par->Name);
						break;
					case varBoolean:
						Par->Value = Reg->ReadBool(Par->Name);
						break;
					case varDouble:
						//	Always use '.' as decimal dot
						Str = Reg->ReadString(Par->Name);
						if (!Str.IsEmpty())
						{
							Par->Value = atof(Str.c_str());
						}
						break;
					case varCommand:
						break;
					default:
						Par->Value = Reg->ReadInteger(Par->Name);
						break;
					}
					Reg->CloseKey();
				}
			}
			catch (...) {}
			continue;
		}
	}
	delete pIniAll;
	delete pIniUser;
	delete pIniLocal;
	delete Reg;
	return 0;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::SaveValues()
{
	int i;
	TIniFile *Ini = NULL;
	TIniFile *pIniLocal = new TIniFile(IniLocalName);
	TIniFile *pIniAll = new TIniFile(IniAllName);
	TIniFile *pIniUser = new TIniFile(IniUserName);
	TIniFile *pIniAllDoc = new TIniFile(IniAllDocName);
	TIniFile *pIniUserDoc = new TIniFile(IniUserDocName);
	TRegistry *Reg = new TRegistry(KEY_ALL_ACCESS);
	TAppParameter *Par;
	AnsiString Str, Str2;

	for (i = 0; i < Count; i++)
	{
		Par = Items[i];

		switch (Par->StorePlace)
		{
		case IniLocal: 	Ini = pIniLocal; break;
		case IniAll: 	Ini = pIniAll; break;
		case IniUser: 	Ini = pIniUser; break;
		case IniAllDoc: 	Ini = pIniAllDoc; break;
		case IniUserDoc: 	Ini = pIniUserDoc; break;
		default: 		Ini = NULL;
		}
		//	Ini file
		if (Ini)
		{
			if (!DirectoryExists(ExtractFileDir(Ini->FileName)))
			{
				ForceDirectories(ExtractFileDir(Ini->FileName));
			}
			try
			{
				switch (Par->Type)
				{
				case varString:
					Ini->WriteString(Par->StoreCategoryName, Par->Name, Par->Value);
					break;
				case varBoolean:
					Ini->WriteBool(Par->StoreCategoryName, Par->Name, Par->Value);
					break;
				case varDouble:
					//	Always use '.' as decimal dot
					Str = AnsiString(Par->Value);
					Str = AnsiReplaceText(Str, ",", ".");
					Ini->WriteString(Par->StoreCategoryName, Par->Name, Str);
					break;
				case varCommand:
					break;
				default:
					Ini->WriteInteger(Par->StoreCategoryName, Par->Name, Par->Value.AsType(varInteger));
					break;
				}
			}
			catch (...) {}
			continue;
		}
		//	Registry
		if (Par->StorePlace == RegUser || Par->StorePlace == RegAll)
		{
			if (Par->StorePlace == RegAll)
			{
				Reg->RootKey = HKEY_LOCAL_MACHINE;
			}
			else
			{
				Reg->RootKey = HKEY_CURRENT_USER;
			}
			Str2 = KeyName;
			if (!Par->StoreCategoryName.IsEmpty())
			{
				Str2 += "\\" + Par->StoreCategoryName;
			}
			try
			{
				if (Reg->OpenKey(Str2, true))
				{
					switch (Par->Type)
					{
					case varString:
						Reg->WriteString(Par->Name, Par->Value);
						break;
					case varBoolean:
						Reg->WriteBool(Par->Name, Par->Value);
						break;
					case varDouble:
						//	Always use '.' as decimal dot
						Str = AnsiString((double)Par->Value);
						Str = AnsiReplaceText(Str, ",", ".");
						Reg->WriteString(Par->Name, Str);
						break;
					case varCommand:
						break;
					default:
						Reg->WriteInteger(Par->Name, Par->Value.AsType(varInteger));
						break;
					}
					Reg->CloseKey();
				}
			}
			catch (...) {}
			continue;
		}
	}
	delete pIniAll;
	delete pIniUser;
	delete pIniLocal;
	delete Reg;
	return 0;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::InitControlsState(AnsiString RootName, TComponent *Root)
{
	int i;
	int y;

	if (!Root)
	{
		return 1;
	}

	TAppParameter *Par;
	AnsiString Str;
	TComponent *Comp;

	for (i = 0; i < Count; i++)
	{
		Par = Items[i];
		if (!AnsiStartsStr(RootName, Par->VisualComponentName))
		{
			continue;
		}
		Str = RightStr(Par->VisualComponentName, Par->VisualComponentName.Length() - RootName.Length());
		if (Str.IsEmpty())
		{
			//	This value linked to root itself
			ValueToControl(Par, Root);
			continue;
		}
		//	Cut off dot character
		Str = RightStr(Str, Str.Length() - 1);
		if ((y = Str.Pos(".")) == 0)
		{
			//	This is direct child of root
			Comp = Root->FindComponent(Str);
			if (Comp)
			{
				ValueToControl(Par, Comp);
			}
			continue;
		}
		//	Current value linked to component wich is children of Root component
		//	So use recursion
		Str = Str.SubString(1, y - 1);
		InitControlsState(RootName + "." + Str, Root->FindComponent(Str));
	}

	return 0;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::SaveControlsState(AnsiString RootName, TComponent *Root)
{
	int i;
	int y;

	if (!Root)
	{
		return 1;
	}

	TAppParameter *Par;
	AnsiString Str;
	TComponent *Comp;

	for (i = 0; i < Count; i++)
	{
		Par = Items[i];
		if (!AnsiStartsStr(RootName, Par->VisualComponentName))
		{
			continue;
		}
		Str = RightStr(Par->VisualComponentName, Par->VisualComponentName.Length() - RootName.Length());
		if (Str.IsEmpty())
		{
			//	This value linked to root itself
			ControlToValue(Par, Root);
			continue;
		}
		//	Cut off dot character
		Str = RightStr(Str, Str.Length() - 1);
		if ((y = Str.Pos(".")) == 0)
		{
			//	This is direct child of root
			Comp = Root->FindComponent(Str);
			if (Comp)
			{
				ControlToValue(Par, Comp);
			}
			continue;
		}
		//	Current value linked to component wich is children of Root component
		//	So use recursion
		Str = Str.SubString(1, y - 1);
		InitControlsState(RootName + "." + Str, Root->FindComponent(Str));
	}

	return 0;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::ValueToControl(TAppParameter *Par, TComponent *Control)
{
	AnsiString Str;
	if (!Par || !Control)
	{
		return 1;
	}
	Str = Control->ClassName();

	//	AlphaSkins versions ================
#ifdef USE_ALPHASKINS_IN_PARAMS
	if (Control->InheritsFrom(__classid(TsCheckListBox)))
	{
		TsCheckListBox *C = (TsCheckListBox *)Control;
		if (Par->Type == varString)
		{
			TStringList *List = new TStringList;
			List->Text = AnsiReplaceStr(Par->Value, "\\r\\n", "\r\n");
			for (int i = 0; i < List->Count; i++)
			{
				int ind = C->Items->IndexOf(List->Strings[i]);
				if (ind != -1)
				{
					C->Checked[ind] = true;
				}
			}
			delete List;
		}
		else if (Par->Type == varInteger)
		{
			C->ItemIndex = Par->Value;
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TsComboBox)))
	{
		TsComboBox *C = (TsComboBox *)Control;
		if (Par->Type == varString)
		{
			int ind = C->Items->IndexOf(Par->Value);
			C->ItemIndex = ind;
			C->Text = Par->Value;
		}
		else if (Par->Type == varInteger)
		{
			C->ItemIndex = Par->Value;
		}
		if (C->OnClick)
		{
			C->OnClick(NULL);
		}
		if (C->OnChange)
		{
			C->OnChange(NULL);
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TsCheckBox)))
	{
		TsCheckBox *C = (TsCheckBox *)Control;
		C->Checked = Par->Value;
		if (C->OnClick)
		{
			C->OnClick(NULL);
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TsListBox)))
	{
		TsListBox *C = (TsListBox *)Control;
		if (Par->Type == varString)
		{
			C->ItemIndex = C->Items->IndexOf(Par->Value);
		}
		else if (Par->Type == varInteger)
		{
			C->ItemIndex = Par->Value;
		}
		return 0;
	}

#endif
	//	VCL versions ================
	if (Control->InheritsFrom(__classid(TCheckListBox)))
	{
		TCheckListBox *C = (TCheckListBox *)Control;
		if (Par->Type == varString)
		{
			TStringList *List = new TStringList;
			List->Text = AnsiReplaceStr(Par->Value, "\\r\\n", "\r\n");
			for (int i = 0; i < List->Count; i++)
			{
				int ind = C->Items->IndexOf(List->Strings[i]);
				if (ind != -1)
				{
					C->Checked[ind] = true;
				}
			}
			delete List;
		}
		else if (Par->Type == varInteger)
		{
			C->ItemIndex = Par->Value;
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TComboBox)))
	{
		TComboBox *C = (TComboBox *)Control;
		if (Par->Type == varString)
		{
			int ind = C->Items->IndexOf(Par->Value);
			C->ItemIndex = ind;
			C->Text = Par->Value;
		}
		else if (Par->Type == varInteger)
		{
			C->ItemIndex = Par->Value;
		}
		if (C->OnClick)
		{
			C->OnClick(NULL);
		}
		if (C->OnChange)
		{
			C->OnChange(NULL);
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TCustomEdit)))
	{
		TCustomEdit *C = (TCustomEdit *)Control;
		C->Text = Par->Value;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TStaticText)))
	{
		TStaticText *C = (TStaticText *)Control;
		C->Caption = Par->Value;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TCheckBox)))
	{
		TCheckBox *C = (TCheckBox *)Control;
		C->Checked = Par->Value;
		if (C->OnClick)
		{
			C->OnClick(NULL);
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TMenuItem)))
	{
		TMenuItem *C = (TMenuItem *)Control;
		C->Checked = Par->Value;
		if (C->OnClick)
		{
			C->OnClick(NULL);
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TCustomGroupBox)) || Control->InheritsFrom(__classid(TPanel)))
	{
		TWinControl *C = (TWinControl *) Control;
		int ind = -1;
		int i;
		for (i = 0; i < C->ControlCount; i++)
		{
			//	We interesting only in radiobuttons
			if (!C->Controls[i]->InheritsFrom(__classid(TRadioButton)))
			{
				continue;
			}
			TRadioButton *R = (TRadioButton *)C->Controls[i];
			ind++;
			if (ind == Par->Value)
			{
				R->Checked = true;
				break;
			}
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TListBox)))
	{
		TListBox *C = (TListBox *)Control;
		if (Par->Type == varString)
		{
			C->ItemIndex = C->Items->IndexOf(Par->Value);
		}
		else if (Par->Type == varInteger)
		{
			C->ItemIndex = Par->Value;
		}
		return 0;
	}


	return 2;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::ControlToValue(TAppParameter *Par, TComponent *Control)
{
	AnsiString Str;
	if (!Par || !Control)
	{
		return 1;
	}
	Str = Control->ClassName();
	//	AlphaSkins versions ================
#ifdef USE_ALPHASKINS_IN_PARAMS
	if (Control->InheritsFrom(__classid(TsCheckListBox)))
	{
		TsCheckListBox *C = (TsCheckListBox *)Control;
		if (Par->Type == varString)
		{
			Str = "";
			for (int i = 0; i < C->Count; i++)
			{
				if (C->Checked[i])
				{
					Str = Str + C->Items->Strings[i] + "\\r\\n";
				}
			}
			Par->Value = Str;
		}
		else if (Par->Type == varInteger)
		{
			Par->Value = C->ItemIndex;
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TsComboBox)))
	{
		TsComboBox *C = (TsComboBox *)Control;
		if (Par->Type == varString)
		{
			Par->Value = C->Text;
		}
		else if (Par->Type == varInteger)
		{
			Par->Value = C->ItemIndex;
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TsCheckBox)))
	{
		TsCheckBox *C = (TsCheckBox *)Control;
		Par->Value = C->Checked;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TsListBox)))
	{
		TsListBox *C = (TsListBox *)Control;
		if (Par->Type == varString)
		{
			if (C->ItemIndex == -1)
			{
				Par->Value = "";

			}
			else
			{
				Par->Value = C->Items->Strings[C->ItemIndex];
			}
		}
		else if (Par->Type == varInteger)
		{
			Par->Value = C->ItemIndex;
		}

		return 0;
	}

#endif
	//	VCL versions ================
	if (Control->InheritsFrom(__classid(TCheckListBox)))
	{
		TCheckListBox *C = (TCheckListBox *)Control;
		if (Par->Type == varString)
		{
			Str = "";
			for (int i = 0; i < C->Count; i++)
			{
				if (C->Checked[i])
				{
					Str = Str + C->Items->Strings[i] + "\\r\\n";
				}
			}
			Par->Value = Str;
		}
		else if (Par->Type == varInteger)
		{
			Par->Value = C->ItemIndex;
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TComboBox)))
	{
		TComboBox *C = (TComboBox *)Control;
		if (Par->Type == varString)
		{
			Par->Value = C->Text;
		}
		else if (Par->Type == varInteger)
		{
			Par->Value = C->ItemIndex;
		}
		return 0;
	}
	if (Control->InheritsFrom(__classid(TCustomEdit)))
	{
		TCustomEdit *C = (TCustomEdit *)Control;
		Par->Value = C->Text;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TStaticText)))
	{
		TStaticText *C = (TStaticText *)Control;
		Par->Value = C->Caption;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TCheckBox)))
	{
		TCheckBox *C = (TCheckBox *)Control;
		Par->Value = C->Checked;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TMenuItem)))
	{
		TMenuItem *C = (TMenuItem *)Control;
		Par->Value = C->Checked;
		return 0;
	}
	if (Control->InheritsFrom(__classid(TCustomGroupBox)) || Control->InheritsFrom(__classid(TPanel)))
	{
		TWinControl *C = (TWinControl *) Control;
		int ind = -1;
		int i;
		for (i = 0; i < C->ControlCount; i++)
		{
			//	We interesting only in radiobuttons
			if (!C->Controls[i]->InheritsFrom(__classid(TRadioButton)))
			{
				continue;
			}
			TRadioButton *R = (TRadioButton *) C->Controls[i];
			ind++;
			if (R->Checked)
			{
				Par->Value = ind;
				return 0;
			}
		}
		Par->Value = -1;
		return 0;

	}
	if (Control->InheritsFrom(__classid(TListBox)))
	{
		TListBox *C = (TListBox *)Control;
		if (Par->Type == varString)
		{
			if (C->ItemIndex == -1)
			{
				Par->Value = "";

			}
			else
			{
				Par->Value = C->Items->Strings[C->ItemIndex];
			}
		}
		else if (Par->Type == varInteger)
		{
			Par->Value = C->ItemIndex;
		}

		return 0;
	}

	return 2;
}
//---------------------------------------------------------------------------
int __fastcall CompareParameters(void *Item1, void *Item2)
{
	return CompareText(((TAppParameter *)Item1)->CliName, ((TAppParameter *)Item2)->CliName);
}
//---------------------------------------------------------------------------
AnsiString __fastcall TAppParameters::PrintHelp()
{
	int i;
	AnsiString Ret, Str;
	Sort(CompareParameters);
	Ret = "";
	Ret += "Options:\r\n";
	TAppParameter *Par;
	bool HaveCommands = false;
	for (i = 0; i < Count; i++)
	{
		Par = Items[i];
		switch (Par->Type)
		{
		case varInteger: 	Str = "integer";
			break;
		case varString: 	Str = "string";
			break;
		case varBoolean: 	Str = "boolean";
			break;
		case varDouble: 	Str = "float";
			break;
		case varCommand:	HaveCommands = true;
			continue;
		default: 			Str = "value";
		}

		Str = Par->CliName + " " + Str;
		Str = AnsiString().sprintf("-%-15s  %s\r\n", Str.c_str(),  Par->CliHelp.c_str());
		Ret += Str;
	}
	if (HaveCommands)
	{
		Ret += "\r\nCommands:\r\n";
		for (i = 0; i < Count; i++)
		{
			Par = Items[i];
			if (Par->Type != varCommand)
			{
				continue;
			}
			Str = Par->CliName;
			Str = AnsiString().sprintf("-%-15s  %s\r\n", Str.c_str(),  Par->CliHelp.c_str());
			Ret += Str;
		}
	}
	Ret += "\r\nOptions types:\r\n";
	Ret += AnsiString().sprintf("%-12s character string\r\n", "string");
	Ret += AnsiString().sprintf("%-12s 0 or 1. 0 - false, 1 - true\r\n", "boolean");
	Ret += AnsiString().sprintf("%-12s integer number\r\n", "integer");
	Ret += AnsiString().sprintf("%-12s floating-point number\r\n", "float");

	return Ret;
}
//---------------------------------------------------------------------------
AnsiString __fastcall TAppParameters::ParseCommandLine()
{
	AnsiString Str, Arg, Ret;
	Ret = "";
	int i;
	TAppParameter *Par;

	Files->Clear();
	Commands->Clear();

	//	params base is 1
	for (i = 1; i <= ParamCount() ; i++)
	{
		Str = ParamStr(i);
		//	string base is 1
		if (Str[1] != '-')
		{
			//	This is file name for processing
			Files->Add(Str);
			continue;
		}

		if (Str.Length() <= 1)
		{
			//	This is just '-' symbol
			continue;
		}
		//	cut off '-' symbol from begin
		Str = RightStr(Str, Str.Length() - 1);
		Par = FindParameterByCliName(Str);
		if (!Par)
		{
			return AnsiString().sprintf("Unrecognized option '-%s'", Str);
		}
		if (Par->Type == varCommand)
		{
			Par->Value = (Par->Value == 0 ? 1 : 0);
		}
		else
		{
			if (i == ParamCount())
			{
				return AnsiString().sprintf("Missing argument for option '-%s'", Str);
			}
			Par->Value = Variant(Arg).AsType(Par->Type);
			i++;
		}
	}

	return Ret;
}
//---------------------------------------------------------------------------
__fastcall TAppParameters::~TAppParameters()
{
	delete Files;
	delete Commands;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::GiveMeID(void)
{
	return ++m_Counter;
}
//---------------------------------------------------------------------------
int __fastcall TAppParameters::Add(TAppParameter *AObject)
{

	int index = TObjectList::Add((TObject *)AObject);
	AObject->m_ID = GiveMeID();
	return index;
}
//---------------------------------------------------------------------------
void __fastcall TAppParameters::Insert(int Index, TAppParameter *AObject)
{
	TObjectList::Insert(Index, (TObject *)AObject);
	AObject->m_ID = GiveMeID();
}
//---------------------------------------------------------------------------


