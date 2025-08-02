library DSEncoder;

{ Important note about DLL memory management: ShareMem must be the
  first unit in your library's USES clause AND your project's (select
  Project-View Source) USES clause if your DLL exports any procedures or
  functions that pass strings as parameters or function results. This
  applies to all strings passed to and from your DLL--even those that
  are nested in records and classes. ShareMem is the interface unit to
  the BORLNDMM.DLL shared memory manager, which must be deployed along
  with your DLL. To avoid using BORLNDMM.DLL, pass string information
  using PChar or ShortString parameters. }

uses
  System.SysUtils,
  System.Classes,
  System.SyncObjs,
  Winapi.Windows,
  UnitEncodeThread in 'UnitEncodeThread.pas',
  UnitProfileConsts in 'UnitProfileConsts.pas',
  UnitEncodeWMVThread in 'UnitEncodeWMVThread.pas',
  UnitConsts in 'UnitConsts.pas';

{$R *.res}

var
  SaveExit: Pointer;

procedure NewExit; far;
begin
  ExitProc := SaveExit;
end {NewExit};

procedure NewDllProc(Reason: Integer);
var
  ALockList: TList;
  I: Integer;
begin
  case Reason of
    DLL_PROCESS_ATTACH:
      begin
        GV_LogCS := TCriticalSection.Create;
        GV_ThreadList := TThreadList.Create;
      end;
    DLL_PROCESS_DETACH:
      begin
        ALockList := GV_ThreadList.LockList;
        try
          for I := ALockList.Count - 1 downto 0 do
            if (ALockList[I] <> nil) then
            begin
              TEncodeThread(ALockList[I]).Terminate;
      //        TEncodeThread(ALockList[I]).Free;
            end;
          ALockList.Clear;
        finally
          GV_ThreadList.UnlockList;
        end;
        FreeAndNil(GV_ThreadList);

        if Assigned(@GV_TaskStatusCallBack) then GV_TaskStatusCallBack := nil;

        FreeAndNil(GV_LogCS);
      end;
  end;
end;

begin
  { Library initialization code }
  SaveExit := ExitProc;  { Save exit procedure chain }
  ExitProc := @NewExit;  { Install NewExit exit procedure }
  DllProc := @NewDllProc;
  NewDllProc(DLL_PROCESS_ATTACH);
end.
