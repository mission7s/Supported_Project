unit WMStreamThread;

interface

uses
  Classes;

type
  TTimerThread = class;

  TWMStreamThread = class(TThread)
  private
    { Private declarations }
    FCriticalSection: TCriticalSection;

    FTaskInfo: PWMFTaskInfo;
    FTaskID: Integer;
    FTaskType: TWMFType;
    FTaskFileCount: Integer;
    FTaskFileInfos: TWMFAryTaskFileInfos;
    FTaskStatusInfo: TWMFTaskStatusInfo;
  protected
    procedure Execute; override;
  end;

implementation

{ Important: Methods and properties of objects in visual components can only be
  used in a method called using Synchronize, for example,

      Synchronize(UpdateCaption);

  and UpdateCaption could look like,

    procedure TWMStreamThread.UpdateCaption;
    begin
      Form1.Caption := 'Updated in a thread';
    end; }

{ TWMStreamThread }

procedure TWMStreamThread.Execute;
begin
  { Place thread code here }
end;

end.
