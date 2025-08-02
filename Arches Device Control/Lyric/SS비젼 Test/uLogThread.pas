unit uLogThread;

interface
uses
  Classes, uGlobal, Windows;

type
  TLogThread = class(TThread)
  private
    { Private declaration }
  protected
    { Protected declaration }
    procedure Execute; override;
  public
    { public declaration }
    constructor Create;
    destructor Destroy; override;
  end;

implementation

uses ufrmMain;

{ TLogThread }

constructor TLogThread.Create;
begin
  FreeOnTerminate := True;

  inherited Create(False);  
end;

destructor TLogThread.Destroy;
begin
  inherited;
end;

procedure TLogThread.Execute;
var
  li_Count: integer;
begin
  inherited;

  repeat
    if Assigned(LOG_SECTION) then
    begin
      LOG_SECTION.Acquire;
      try
        li_Count := frmMain.LogList.Count;
      finally
        LOG_SECTION.Release;
      end;
    end
    else
      li_Count := frmMain.LogList.Count;

    if li_Count > 0 then
    begin
      if Assigned(LOG_SECTION) then
      begin
        LOG_SECTION.Acquire;
        try
          frmMain.udp_SaveLog(frmMain.LogList[0]);
          //frmMain.Memo1.Lines.Add(frmMain.LogList[0]);
          frmMain.LogList.Delete(0);
        finally
          LOG_SECTION.Release;
        end;
      end
      else frmMain.LogList.Delete(0);
    end;
    WaitForSingleObject(Handle, 32);
  until Terminated;
end;
end.
