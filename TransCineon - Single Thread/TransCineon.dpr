program TransCineon;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  System.Classes, Winapi.Windows, System.Types, System.IOUtils, System.SysUtils,
  CineonImage;

const
  PIPE_NAME           = 'cineon_pipe';
  SERVER_MACHINE_NAME = '.'; // `.` = Local Machine

//  CINEON_EXTENTION    = '*.cin';

type
  TWorker = class(TThread)
  private
    FFiles: TStringList;
    FCineonImage: TCineonImage;
    FFrameNumber: Integer;
    FPipeHandle: THandle;

    procedure DoProcess;
  protected
    procedure Execute; override;
  public
    constructor Create(AFiles: TStringList);
    destructor Destroy; override;
  end;


var
  IsProcessTerminaate: Boolean = False;

function CtrlHandler(ACtrlType: UInt64): WordBool;
begin
	// If it returns TRUE then the chain of managers is not continued.
	// If I return FALSE then the next handler in the chain is also called.
  case ACtrlType of
    // Handle the CTRL-C signal.
    CTRL_C_EVENT:
      begin
        IsProcessTerminaate := True;
        Winapi.Windows.Beep(750, 300);
        //Writeln('Ctrl-C event');
        Result := True;
      end;
      // CTRL-CLOSE: confirm that the user wants to exit.
    CTRL_CLOSE_EVENT:
      begin
        IsProcessTerminaate := True;
        Winapi.Windows.Beep(600, 200);
        //Writeln('Ctrl-Close event');
        Result := True;    // The program will' close ...
      end;
      // Pass other signals to the next handler.
    CTRL_BREAK_EVENT:
      begin
        IsProcessTerminaate := True;
        Winapi.Windows.Beep(900, 200);
        //Writeln('Ctrl-Break event');
        Result := True;
      end;
    CTRL_LOGOFF_EVENT:
      begin
        IsProcessTerminaate := True;
        Winapi.Windows.Beep(1000, 200);
        //Writeln('Ctrl-Logoff event');
        Result := False;
      end;
    CTRL_SHUTDOWN_EVENT:
      begin
        IsProcessTerminaate := True;
        Winapi.Windows.Beep(750, 500);
        //Writeln('Ctrl-Shutdown event');
        Result := FALSE;
      end;
    else
      Result := FALSE;
  end;
end;

{ _.PIPE_WriteBuffer
Write to NamedPipe and append a CRLF to signify end of buffer }
procedure PIPE_WriteBuffer(const APipeHandle: THandle; ABuffer: Pointer; ABufferSize: Integer);
var
  ABytesWritten: Cardinal;
begin
  WriteFile(APipeHandle, ABuffer^, ABufferSize, ABytesWritten, nil);
end;

procedure Process(AFiles: TStringList; AThreadCount: Integer);
var
  Worker: TWorker;
begin
  Worker := TWorker.Create(AFiles);
  Worker.Resume;
  try
    Worker.WaitFor;
  finally
    FreeAndNil(Worker);
  end;

end;

{ TWorker }

constructor TWorker.Create(AFiles: TStringList);
begin
  FFiles := AFiles;

  FCineonImage := TCineonImage.Create;
  FFrameNumber := 0;

  FreeOnTerminate := False;

  inherited Create(False);
end;

destructor TWorker.Destroy;
begin
  FreeAndNil(FCineonImage);

  inherited Destroy;
end;

procedure TWorker.DoProcess;
var
  Data: Pointer;
  Size: Integer;
  I: Integer;
begin

  FCineonImage.LoadFromFile(FFiles[FFrameNumber]);
//  FCineonImage.ScanLine[0];
//

{  Size := FCineonImage.Bitmap.Width * FCineonImage.Bitmap.Height * 4;
//  Size := 100 * 100 * 3;
  GetMem(Data, Size);

  for I := 0 to FCineonImage.Bitmap.Height - 1 do
  begin
    Move(FCineonImage.Bitmap.ScanLine[I]^, Data^, FCineonImage.Bitmap.Width * 4);
//    Inc(Data, 1);
//
  end;


  PIPE_WriteBuffer(FPipeHandle, Data, Size);

  FreeMem(Data); }
//

  Size := FCineonImage.Bitmap.Width * 4;
  GetMem(Data, Size);
  try
    for I := 0 to FCineonImage.Bitmap.Height - 1 do
    begin
      Move(FCineonImage.Bitmap.ScanLine[I]^, Data^, Size);
      PIPE_WriteBuffer(FPipeHandle, Data, Size);
  //    Inc(Data, 1);
  //
    end;
  finally
    FreeMem(Data);
  end;


  Inc(FFrameNumber);

  //Writeln(Format('Process %d frame %s', [FFrameNumber, FFiles[FFrameNumber]]));
end;

procedure TWorker.Execute;
begin
  { Place thread code here }
  //Writeln('1');

  FPipeHandle := INVALID_HANDLE_VALUE;
  try
    FPipeHandle := CreateNamedPipeW(
      PWideChar(Format('\\.\pipe\%s', [PIPE_NAME])),
      PIPE_ACCESS_DUPLEX,
      PIPE_TYPE_MESSAGE or PIPE_READMODE_MESSAGE or PIPE_WAIT,
      1,
      0,
      0,
      0,
      nil
    );

  //Writeln('2');
    if (FPipeHandle = INVALID_HANDLE_VALUE) then
      exit;

  //Writeln('3');

      //Writeln('4');
      //Writeln(format('Handle %d', [FPipeHandle]));
      if (not ConnectNamedPipe(FPipeHandle, nil)) then exit;
      //Writeln('5');
try
    while (not Terminated) do
    begin
      if (IsProcessTerminaate) then break;


      DoProcess;

      if (FFrameNumber >= FFiles.Count) then break;
    end;
finally
  DisconnectNamedPipe(FPipeHandle);
end;
  finally
    if (FPipeHandle <> INVALID_HANDLE_VALUE) then
      CloseHandle(FPipeHandle);
  end;
end;

{ main procedure }

var
  SourceFolder: String;
  NamePattern: String;
  ThreadCount: Integer;

  Files: TStringList;
  SR: TSearchRec;
  IsFound: Boolean;
begin
  try
    { TODO -oUser -cConsole Main : Insert code here }

    AllocConsole();

    // Implements ctrl-... handler
    SetConsoleCtrlHandler(@CtrlHandler, True);

  //  //Writeln(DateTimeToStr(Now)+' - Is running - press CTRL-C to terminate or the key "F2"');
    //Writeln('Cineon Transcoder 1.0.0.0 (c) 2023 Geminisoft.'#13#10);

    if (ParamCount < 1) then
    begin
      //Writeln(Format('Usage: SourceFolder [FileNamePattern [ThreadCount]] | ffmpeg -r FRAMERATE -f %s -i - <processing options>', [PIPE_NAME]));
      exit;
    end;

    SourceFolder := ParamStr(1);
    if (ParamCount > 1) then NamePattern := ParamStr(2)
    else NamePattern := {PathDelim +} '\*.cin';
    //Writeln(Format('Using source folder "%s" and filename pattern "%s"', [SourceFolder, NamePattern]));

    if (ThreadCount > 1) then ThreadCount := StrToIntDef(ParamStr(3), 1)
    else ThreadCount := 1;

    Files := TStringList.Create;
    try
      IsFound := (FindFirst(SourceFolder + NamePattern, faAnyFile, SR) = 0);
      while IsFound do
      begin
        Files.Add(SourceFolder + PathDelim + SR.Name);

        IsFound := FindNext(SR) = 0;
      end;
      FindClose(SR);

      Files.Sort;

  //    //Writeln(Format('Files : %s', [Files.Text]));
      //Writeln(Format('%d files found', [Files.Count]));

      Process(Files, ThreadCount);
    finally
      FreeAndNil(Files);
    end;
  except
    on E: Exception do
      //Writeln(E.ClassName, ': ', E.Message);
  end;
end.
