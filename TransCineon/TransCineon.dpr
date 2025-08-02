program TransCineon;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  System.Classes, Winapi.Windows, System.Types, System.IOUtils, System.SysUtils,
  NumCPULib, CineonImage;

const
  PIPE_NAME           = 'cineon_pipe';
  SERVER_MACHINE_NAME = '.'; // `.` = Local Machine

//  CINEON_EXTENTION    = '*.cin';

type
  TInput = record
    CriticalSection: TRTLCriticalSection;
    FrameNumber: Integer;
  end;

  TOutput = record
    CriticalSection: TRTLCriticalSection;
    FrameNumber: Integer;
  end;

  TWorker = class(TThread)
  private
    FFiles: TStringList;
    FPipeHandle: THandle;
    FCineonImage: TCineonImage;

//    FData: Pointer;
//    FDataSize: Integer;
  protected
    procedure Execute; override;
  public
    constructor Create(AFiles: TStringList; APipeHandle: THandle);
    destructor Destroy; override;
  end;

var
  IsProcessTerminaate: Boolean = False;
  Input: TInput;
  Output: TOutput;

function CtrlHandler(ACtrlType: UInt64): WordBool;
begin
	// If it returns True then the chain of managers is not continued.
	// If I return False then the next handler in the chain is also called.
  case ACtrlType of
    // Handle the CTRL-C signal.
    CTRL_C_EVENT:
      begin
        IsProcessTerminaate := True;
//        Winapi.Windows.Beep(750, 300);
        Writeln('Ctrl-C event');
        Result := True;
      end;
      // CTRL-CLOSE: confirm that the user wants to exit.
    CTRL_CLOSE_EVENT:
      begin
        IsProcessTerminaate := True;
//        Winapi.Windows.Beep(600, 200);
        Writeln('Ctrl-Close event');
        Result := True;    // The program will' close ...
      end;
      // Pass other signals to the next handler.
    CTRL_BREAK_EVENT:
      begin
        IsProcessTerminaate := True;
//        Winapi.Windows.Beep(900, 200);
        Writeln('Ctrl-Break event');
        Result := True;
      end;
    CTRL_LOGOFF_EVENT:
      begin
        IsProcessTerminaate := True;
//        Winapi.Windows.Beep(1000, 200);
        Writeln('Ctrl-Logoff event');
        Result := False;
      end;
    CTRL_SHUTDOWN_EVENT:
      begin
        IsProcessTerminaate := True;
//        Winapi.Windows.Beep(750, 500);
        Writeln('Ctrl-Shutdown event');
        Result := False;
      end;
    else
      Result := False;
  end;
end;

{ _.PIPE_WriteBuffer
Write to NamedPipe and append a CRLF to signify end of buffer }
procedure PIPE_WriteBuffer(const APipeHandle: THandle; ABuffer: Pointer; ABufferSize: Integer);
var
  TotalSize: Integer;
  BytesWritten: Cardinal;
begin
//  WriteFile(APipeHandle, ABuffer^, ABufferSize, ABytesWritten, nil);

{  if (not WriteFile(APipeHandle, ABuffer^, ABufferSize, ABytesWritten, nil)) then
  begin
    ABytesWritten := 0;
  end; }

  TotalSize := ABufferSize;
  while (TotalSize > 0) do
  begin
    if (not WriteFile(APipeHandle, ABuffer^, ABufferSize, BytesWritten, nil)) then break;
    Dec(TotalSize, BytesWritten);
  end;
end;

procedure Process(AFiles: TStringList; AThreadCount: Integer; APipeHandle: THandle);
var
  ThreadCount, Lcc: Integer;
  I: Integer;
  ThreadList: TThreadList;
  LockList: TList;
  Worker: TWorker;
begin
  ThreadList := TThreadList.Create;
  try
    if (AThreadCount = 0) then
    begin
      Lcc := TNumCPULib.GetLogicalCPUCount();
      ThreadCount := Lcc div 2;
    end
    else
      ThreadCount := AThreadCount;

    if (ThreadCount <= 1) then ThreadCount := 1;

//    Writeln(Format('Process using %d workers', [ThreadCount]));

    for I := 0 to ThreadCount - 1 do
    begin
      Worker := TWorker.Create(AFiles, APipeHandle);
      ThreadList.Add(Worker);
    end;

    try
      LockList := ThreadList.LockList;
      try
        for I := 0 to LockList.Count - 1 do
        begin
          Worker := LockList[I];
          Worker.Start;
        end;
      finally
        ThreadList.UnLockList;
      end;
    finally
      LockList := ThreadList.LockList;
      try
        for I := LockList.Count - 1 downto 0 do
        begin
          Worker := LockList[I];
          Worker.WaitFor;
          FreeAndNil(Worker);
        end;
      finally
        ThreadList.UnLockList;
      end;
    end;
  finally
    FreeAndNil(ThreadList);
  end;
end;

{ TWorker }

constructor TWorker.Create(AFiles: TStringList; APipeHandle: THandle);
begin
  FFiles := AFiles;
  FPipeHandle := APipeHandle;

  FCineonImage := TCineonImage.Create;

  FreeOnTerminate := False;

  inherited Create(True);
end;

destructor TWorker.Destroy;
begin
{  if (FData <> nil) then
  begin
    FreeMem(FData);
    FData := nil;
  end; }

  FreeAndNil(FCineonImage);

  inherited Destroy;
end;

procedure TWorker.Execute;
var
  FrameNumber: Integer;
  FileName: String;

  Size: Integer;
//  Data: Pointer;
begin
  { Place thread code here }
  while (not Terminated) and not (IsProcessTerminaate) do
  begin
    FrameNumber := -1;
    EnterCriticalSection(Input.CriticalSection);
    try
      Inc(Input.FrameNumber);
      if (Input.FrameNumber >= FFiles.Count) then break;

      FrameNumber := Input.FrameNumber;
      FileName := FFiles[FrameNumber];
    finally
      LeaveCriticalSection(Input.CriticalSection);
    end;

    FCineonImage.LoadFromFile(FileName);

    while (FrameNumber > (Output.FrameNumber + 1)) and (not IsProcessTerminaate) do ;
//    begin
//      Writeln(Format('FrameNumber %d, Output.FrameNumber %d', [FrameNumber, Output.FrameNumber]));
//      Sleep(1);
//    end;

    PIPE_WriteBuffer(FPipeHandle, FCineonImage.BmpData, FCineonImage.BmpDataSize);
{
    Size := FCineonImage.BmpDataSize;
    GetMem(Data, Size);
    try
      Move(FCineonImage.BmpData^, Data^, FCineonImage.BmpDataSize);

      while (FrameNumber > (Output.FrameNumber + 1)) and (not IsProcessTerminaate) do ;
//      begin
//        Writeln(Format('FrameNumber %d, Output.FrameNumber %d', [FrameNumber, Output.FrameNumber]));
//        Sleep(1);
//      end;

      PIPE_WriteBuffer(FPipeHandle, Data, Size);
    finally
      FreeMem(Data);
    end;
}

    EnterCriticalSection(Output.CriticalSection);
    try
      Inc(Output.FrameNumber);
    finally
      LeaveCriticalSection(Output.CriticalSection);
    end;


//    Writeln(Format('FrameNumber %d, ThreadId %d, Output.FrameNumber %d', [FrameNumber, ThreadID, Output.FrameNumber]));
  end;
end;

{ main procedure }

var
  FullPipeName: String;
  PipeHandle: THandle;

  SourceFolder: String;
  NamePattern: String;
  ThreadCount: Integer;

  Files: TStringList;
  SR: TSearchRec;
  IsFound: Boolean;

  IsConnected: Boolean;
begin
  FullPipeName := Format('\\.\pipe\%s', [PIPE_NAME]);

  PipeHandle := CreateNamedPipe(
    PWideChar(FullPipeName),
    PIPE_ACCESS_DUPLEX,
    PIPE_TYPE_BYTE OR PIPE_READMODE_BYTE OR PIPE_WAIT,
    PIPE_UNLIMITED_INSTANCES,
    0,
    0,
    0,
    nil
  );

  if (PipeHandle = INVALID_HANDLE_VALUE) then
  begin
    Writeln(Format('Cannot create pipe with name "%s". Error code: %d', [FullPipeName, GetLastError()]));
    exit;
  end;

Sleep(100);
    try
//    AllocConsole();

    InitializeCriticalSection(Output.CriticalSection);
    Output.FrameNumber := -1;
    try
      InitializeCriticalSection(Input.CriticalSection);
      Input.FrameNumber := -1;
      try

        // Implements ctrl-... handler
        SetConsoleCtrlHandler(@CtrlHandler, True);

//        Writeln(DateTimeToStr(Now)+' - Is running - press CTRL-C to terminate or the key "F2"');
//        Writeln('Cineon Transcoder 1.0.0.0 (c) 2023 Geminisoft.'#13#10);

        if (ParamCount < 1) then
        begin
          Writeln(Format('Usage: SourceFolder [FileNamePattern [ThreadCount]] | ffmpeg -r FRAMERATE -f %s -i - <processing options>', [PIPE_NAME]));
          exit;
        end;

        SourceFolder := ParamStr(1);
        if (not DirectoryExists(SourceFolder)) then
        begin
          Writeln(Format('SourceFolder not exist "%s"', [SourceFolder]));
          exit;
        end;

        if (ParamCount > 1) then NamePattern := ParamStr(2)
        else NamePattern := {PathDelim +} '\*.cin';

        if (ParamCount > 2) then
          ThreadCount := StrToIntDef(ParamStr(3), 0)
        else ThreadCount := 0;

//        Writeln(Format('Using source folder "%s" and filename pattern "%s" and threadcount %d', [SourceFolder, NamePattern, ThreadCount]));

        Files := TStringList.Create;
        try
          IsFound := (FindFirst(SourceFolder + NamePattern, faAnyFile, SR) = 0);
          while IsFound do
          begin
            Files.Add(SourceFolder + PathDelim + SR.Name);

            IsFound := FindNext(SR) = 0;
          end;
          FindClose(SR);

          if (Files.Count <= 0) then
          begin
            Writeln(Format('No such file, source folder "%s" and filename pattern "%s"', [SourceFolder, NamePattern]));
            exit;
          end;

          Files.Sort;

          if (not ConnectNamedPipe(PipeHandle, nil)) and (GetLastError() = ERROR_PIPE_CONNECTED) then
          begin
//            Writeln(Format('Client connected', []));
            Process(Files, ThreadCount, PipeHandle);
          end;


//          Writeln(Format('%d files found', [Files.Count]));

{          while (not ConnectNamedPipe(PipeHandle, nil)) and (not IsProcessTerminaate) do
          begin
//            if (ConnectNamedPipe(PipeHandle, nil)) then
            begin
              Process(Files, ThreadCount, PipeHandle);
              break;
            end;
          end; }

  {        while (not IsProcessTerminaate) do
          begin
            IsConnected := ConnectNamedPipe(PipeHandle, nil);
            if (not IsConnected) and (GetLastError() <> ERROR_PIPE_CONNECTED) then
              IsConnected := True;

            if (IsConnected) then
            begin
              Process(Files, ThreadCount, PipeHandle);
              DisconnectNamedPipe(PipeHandle);
              break;
            end;

            Sleep(10);
          end; }


{          while (not IsProcessTerminaate) do
          begin
            if (ConnectNamedPipe(PipeHandle, nil)) then
            begin
              Process(Files, ThreadCount, PipeHandle);
              break;
            end;
          end; }

{          if (ConnectNamedPipe(PipeHandle, nil)) then
            try
              Process(Files, ThreadCount, PipeHandle);
            finally
//              DisconnectNamedPipe(PipeHandle);
            end; }
        finally
          FreeAndNil(Files);
        end;
      finally
        DeleteCriticalSection(Input.CriticalSection);
      end;
    finally
      DeleteCriticalSection(Output.CriticalSection);
    end;
  finally
    if (PipeHandle <> INVALID_HANDLE_VALUE) then CloseHandle(PipeHandle);
  end;
end.

