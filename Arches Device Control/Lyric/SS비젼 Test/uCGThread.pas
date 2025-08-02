// Chyron Á¦¾î

unit uCGThread;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, uGlobal, CPort;

type
  TCGThread = class(TThread)
  private
    FComPort: TComPort;
    FReadStr: string;
    FWriteStr: Widestring;

    FControlCode: integer;

    procedure ComPortRxChar(Sender: TObject; Count: Integer);
  protected
    procedure Execute; override;
  public
    constructor Create(aPort: string);
    destructor Destroy; override;

    procedure MakeCommand(aData: Widestring);

    property ControlCode: integer read FControlCode write FControlCode;
  end;


implementation

uses
  ufrmMain;

{ TCGThread }

constructor TCGThread.Create(aPort: string);
begin
  FreeOnTerminate := True;

  try
    FComPort := TComPort.Create(nil);
    FComPort.Port := aPort;
    FComPort.BaudRate := br9600;
    FComPort.OnRxChar := ComPortRxChar;
  except
    on E: Exception do
      frmMain.udp_AddLog(LOG_ERROR, E.Message + ' (ComPort Create)');
  end;

  FControlCode := CG_CONTROL_CODE_IDLE;

  inherited Create(False);
end;

procedure TCGThread.ComPortRxChar(Sender: TObject; Count: Integer);
begin
  FComPort.ReadStr(FReadStr, Count);
  frmMain.udp_AddLog(LOG_INFO, FReadStr);
end;

destructor TCGThread.Destroy;
begin
  FComPort.Close;
  FComPort.Free;

  inherited;
end;

procedure TCGThread.Execute;
var
  lp_Data: Pointer;
  li_Length: integer;
begin
  inherited;

  while not Terminated do
  begin
    if not FComPort.Connected then
    begin
      try
        FComPort.Open;
      except
        on E: Exception do
          ;//frmList.udp_AddLog(LOG_ERROR, E.Message + '(ComPort Connect Error)');
      end;
    end;

    if FComPort.Connected then
    begin
      case FControlCode of
        1:
        begin
          li_Length := Length(FWriteStr) * 2;
          //li_Length := Length(FWriteStr)* 1;
          lp_Data := pwideChar(FWriteStr);
          //lp_Data := pChar(FWriteStr);
          FComPort.Write(lp_Data^,li_Length);
          frmMain.udp_AddLog(LOG_INFO, FWriteStr);

          WaitForSingleObject(Handle, 50);

          FControlCode := CG_CONTROL_CODE_IDLE;
        end;
      end;
    end;

    WaitForSingleObject(Handle, 32);
  end;
end;

procedure TCGThread.MakeCommand(aData: Widestring);
var
  ls_Result: Widestring;
begin
  try
    ls_Result := aData;

    FWriteStr := ls_Result;
  except
    on E: Exception do
      frmMain.udp_AddLog(LOG_ERROR, E.Message + '(Make Command)');
  end;
end;

end.
