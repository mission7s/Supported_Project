//---------------------------------------------------------------------------
//	File: 		TAppParameters.h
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

//---------------------------------------------------------------------------
//	Usage.

//	Define object of class TAppParameters in separate module, for example:

//	+++
//	In header declare params IDs

//	int InitParams();
//	extern TAppParameters *AppParams;

//	#define PARAM(ParamName) AppParams->ValueByID[ParamName##PID]
//	#define PARAMS(ParamName) AppParams->Value[ParamName]
//	#define DECLARE_PARAM_H(ParamName) extern int ParamName##PID;
//
//	DECLARE_PARAM_H(HiddenFloat	)
//										-----------

//	+++
//	In module define object and define  params ID

//	TAppParameters *AppParams = NULL;
//	#define DECLARE_PARAM(ParamName) int ParamName##PID;
//	#define DEFINE_PARAM(Name, a, b, c, d, e, f ,g)    Name##PID = AppParams->Items[AppParams->Add(new TAppParameter(#Name, a, b, c, d, e, f ,g))]->ID;
//
//	DECLARE_PARAM(FileName	)

//	+++
// 	In special function create object, set up parameters list object
//	and add app parameters to list using macro

//	int InitParams()
//	{
//	    AppParams = new TAppParameters;
//	    DEFINE_PARAM(FileName, "i", RegAll, "General", varString, "", "Form1.Edit1", "input file name")
//	}

//  After this function called once you'll can get and set option value via
//	PARAM(FileName) or
//	PARAMS("FileName") or
//  AppParams->Value["FileName"] or
//	AppParams->ValueByID[FileNamePID]
//	And use LoadValues, SaveValues, InitControlsState, SaveControlsState,
//	ParseCommandLine and PrintHelp methods
//
//	define USE_ALPHASKINS_IN_PARAMS
//	to enable support of AlphaSkins controls

//---------------------------------------------------------------------------

#ifndef TAppParametersH
#define TAppParametersH
//---------------------------------------------------------------------------
#include "DavisList.h"
enum StorePlaces { IniLocal, IniAll, IniAllDoc, IniUser, IniUserDoc, RegAll, RegUser, None };
const Shortint varCommand = varShortInt;	//	value type for command description
//	Holds info about one parameter
class TAppParameters;
class TAppParameter
{
	friend TAppParameters;
protected:
	//	static int	m_Counter;
	int			m_ID;
public:
	AnsiString 	Name;     				//	name of variable
	AnsiString	CliName;				//	name of option in command line (CL)
	AnsiString 	CliHelp;				//	help string for CL
	StorePlaces	StorePlace;				//  place to save parameter
	AnsiString 	StoreCategoryName;      //	category (for INI file) or subkey (for registry)
	AnsiString	VisualComponentName;	//	name of corresponding linked visual control
	//		in form "Form1.Edit1" for Form1->Edit1 editbox
	int			Type;					//	type of parameter value (see VarType)
	Variant 	Value;
	__property int ID  = { read = m_ID }; //	unique ID
	__fastcall TAppParameter(AnsiString AName,
							 AnsiString	ACliName,
							 StorePlaces	AStorePlace,
							 AnsiString 	AStoreCategoryName,
							 int			AType,
							 Variant 	AValue,
							 AnsiString	VisualComponentName,
							 AnsiString 	ACliHelp);
};
//---------------------------------------------------------------------------
class TAppParameters : public TCommonObjectList<TAppParameter>
{
protected:
	Variant __fastcall GetValue(AnsiString Name);
	Variant __fastcall SetValue(AnsiString Name, Variant NewValue);
	Variant __fastcall GetValueByID(int ID);
	Variant __fastcall SetValueByID(int ID, Variant NewValue);
	int __fastcall ValueToControl(TAppParameter *Par, TComponent *Control);
	int __fastcall ControlToValue(TAppParameter *Par, TComponent *Control);
	AnsiString m_CompanyName;
	AnsiString m_AppTitle;
	int	m_Counter;

public:
	int __fastcall Add(TAppParameter *AObject);
	void __fastcall Insert(int Index, TAppParameter *AObject);
	AnsiString IniLocalName;           	//	default - appname.ini
	AnsiString IniAllName;           	//	default - C:\Documents and Settings\All Users\Application Data\Davis Software\appname.ini
	AnsiString IniAllDocName;          //	default - C:\Documents and Settings\All Users\Documents\Davis Software\appname.ini
	AnsiString IniUserName;           	//	default - C:\Documents and Settings\<current_user_name>\Application Data\Davis Software\appname.ini
	AnsiString IniUserDocName;          //	default - C:\Documents and Settings\<current_user_name>\My Documents\Davis Software\appname.ini
	AnsiString KeyName;              	//	default - \SOFTWARE\Davis Software
	bool ThrowExceptionOnError;         //  when using Value[] property
	TStringList *Commands;              //	CL parameters with '--' prefix
	TStringList *Files;                 //	CL parameters without '-' prefix
	__property Variant 	Value[AnsiString Name] 	= {read = GetValue, write = SetValue};
	__property Variant 	ValueByID[int ID] 		= {read = GetValueByID, write = SetValueByID};
	TAppParameter *__fastcall FindParameter(AnsiString Name);
	TAppParameter *__fastcall FindParameter(int ID);
	TAppParameter *__fastcall FindParameterByCliName(AnsiString CliName);
	int __fastcall LoadValues();
	int __fastcall SaveValues();
	//	parameters - pointer to root component
	//	and it's name as in TAppParameter::VisualComponentName
	int __fastcall InitControlsState(AnsiString RootName, TComponent *Root);
	int __fastcall SaveControlsState(AnsiString RootName, TComponent *Root);
	AnsiString __fastcall PrintHelp();
	AnsiString __fastcall ParseCommandLine();
	__fastcall TAppParameters(AnsiString CompanyName, AnsiString AppTitle);
	__fastcall ~TAppParameters();
private:
	int __fastcall GiveMeID(void);

};
//---------------------------------------------------------------------------

#endif
