unit TestADCVDCPSyncMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, WMSerial, WMLouth;

const
  MAX_DLL_COUNT = 14;

  WM_SYNC_EVENT = WM_USER + 2001;

type
  TDLLCommandFunc = function(ADeviceID: Integer): Integer; stdcall;

  TForm1 = class(TForm)
    Memo1: TMemo;
    WMLouth1: TWMLouth;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    { Private declarations }
    procedure WndProc(var Message: TMessage); override;
  public
    { Public declarations }
  end;

  TSyncThread = class(TThread)
  private
    FID: Integer;
    FForm: TForm1;
  protected
    procedure Execute; override;
  public
    constructor Create(AID: Integer; AForm: TForm1);
    destructor Destroy; override;
  end;

var
  Form1: TForm1;
  SaveExit: pointer;
  DLLLoaded: array [0..MAX_DLL_COUNT - 1] of Boolean;
  DLLHandle: array [0..MAX_DLL_COUNT - 1] of THandle;
  DLLCommandFunc: array [0..MAX_DLL_COUNT - 1] of TDLLCommandFunc;
  SyncThread: array [0..MAX_DLL_COUNT - 1] of TSyncThread;
  SyncEvent: THandle;

implementation

{$R *.dfm}

procedure NewExit; far;
var
  I: Integer;
begin
  ExitProc := SaveExit;
  for I := 0 to MAX_DLL_COUNT - 1 do
  begin
    FreeLibrary(DLLHandle[I]);
  end;
end {NewExit};

procedure LoadDLL;
var
  I: Integer;
begin
  for I := 0 to MAX_DLL_COUNT - 1 do
  begin
    DLLHandle[I] := LoadLibrary('ADCVDCP.dll');
    if DLLHandle[I] >= 32 then
    begin
      DLLLoaded[I] := True;
      SaveExit := ExitProc;
      ExitProc := @NewExit;
    end
    else
    begin
      DLLLoaded[I] := False;
    end;

    if DLLLoaded[I] then
    begin
      @DLLCommandFunc[I] := GetProcAddress(DLLHandle[I], 'VDCPPlay');
    end;
  end;
end; {LoadDLL}

{ TStatusThread }

constructor TSyncThread.Create(AID: Integer; AForm: TForm1);
begin
  FID := AID;
  FForm := AForm;
  FreeOnTerminate := True;
  inherited Create(True);
end;

destructor TSyncThread.Destroy;
begin
  inherited Destroy;
end;

procedure TSyncThread.Execute;
var
  TickCount: Integer;
begin
  { Place thread code here }
  while not Terminated do
  begin
    if WaitForSingleObject(SyncEvent, INFINITE) = WAIT_OBJECT_0 then
    begin

    end;
  end;
end;

procedure TForm1.WndProc(var Message: TMessage);
begin
  case Message.Msg of
    WM_SYNC_EVENT:
    begin
      Memo1.Lines.Add(Format('ID: %d, TickCount: %d', [Message.WParam, Message.LParam]));
    end;
  end;
  inherited WndProc(Message);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  SyncEvent := CreateEvent(nil, True, False, nil);
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  CloseHandle(SyncEvent);
end;

begin
  LoadDLL;
end.
