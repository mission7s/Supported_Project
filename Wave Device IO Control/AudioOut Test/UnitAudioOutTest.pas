unit UnitAudioOutTest;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, MMSystem, DirectShow9, WMTools;

const
  MAX_WRITE_BUFSIZE = 65536;

type
  TForm1 = class(TForm)
    Label1: TLabel;
    edtFileName: TEdit;
    WMAudioOut: TWMAudioOut;
    btnPlay: TButton;
    Button1: TButton;
    procedure btnPlayClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure WMAudioOutStop(Sender: TObject);
    function WMAudioOutFillBuffer(Buffer: PAnsiChar;
      var Size: Integer): Boolean;
  private
    { Private declarations }
    FWaveDataStream: TMemoryStream;
    FWaveFormatEx: TWaveFormatExtensible;

    FChannelDivide: Double;
    FSampleDivide: Double;
    FReadSize: Integer;
    FReadBuffer: PByte;
  public
    { Public declarations }
    function OpenWaveFile(AFileName: String): Boolean;
    function SetupStart(AFileName: String): Boolean;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

procedure TForm1.btnPlayClick(Sender: TObject);
var
  FileName: String;
begin
  FileName := ExtractFilePath(Application.ExeName) + edtFileName.Text;
  if not (SetupStart(FileName)) then exit;
  
  WMAudioOut.Start;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  FWaveDataStream := TMemoryStream.Create;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  FWaveDataStream.Free;
end;

function TForm1.OpenWaveFile(AFileName: String): Boolean;
var
  H: HMMIO;
  MR: MMResult;
  ParentChunk, ChildChunk: MMCKINFO; //parent chunk information
  FormatData, Data: Pointer;
  FormatSize, DataSize: Integer;

  ReadSize, WriteSize: Integer;
begin
  Result := False;
  FWaveDataStream.Size := 0;

  // RIFF 파일을 연다.
  H := mmioOpen(PChar(AFileName), nil, MMIO_READ or MMIO_ALLOCBUF);
  if H = 0 then
  begin
//    MessageDlg('Failed to open file', mtError, [mbOK], 0);
    exit;
  end;

  // RIFF 파일의 선두에서 seek한다.
  mmioSeek(H, 0, SEEK_SET);

  // 부모 정크를 찾기 위해서
  ParentChunk.fccType := mmioStringToFOURCC('WAVE', 0);
  // 현재 위치에서 하위 정크로 내려간다.
  MR := mmioDescend(H, @ParentChunk, nil, MMIO_FINDRIFF);
  if MR <> MMSYSERR_NOERROR then
  begin
//    MessageDlg('Not a waveform-audio file.', mtError, [mbOK], 0);
    exit;
  end;

  // 포멧 정크를 찾기 위해서
  ChildChunk.ckid := mmioStringToFOURCC('fmt ', 0);
  // 현재 위치에서 하위 정크로 내려간다.
  MR := mmioDescend(H, @ChildChunk, @ParentChunk, MMIO_FINDCHUNK);
  if MR <> MMSYSERR_NOERROR then
  begin
//    MessageDlg('Unable to locate fmt chunk.', mtError, [mbOK], 0);
    exit;
  end;

  // 데이터를 읽어오기 위해서
  FormatSize := ChildChunk.cksize;
  GetMem(FormatData, FormatSize);
  try
    if (mmioRead(H, FormatData, FormatSize) <> FormatSize) then
    begin
  //    MessageDlg('Error reading fmt chunk.', mtError, [mbOK], 0);
      exit;
    end;

    CopyMemory(@FWaveFormatEx, FormatData, FormatSize);
//    SetWaveformFormat(FWaveformFormat);

    // 현재 위치에서 위 정크로 올라간다.
    mmioAscend(H, @ChildChunk, 0);
    // 데이터 정크로 내려가기 위해서
    ChildChunk.ckid := mmioStringToFOURCC('data', 0);
    MR := mmioDescend(H, @ChildChunk, @ParentChunk, MMIO_FINDCHUNK);
    if MR <> MMSYSERR_NOERROR then
    begin
  //    MessageDlg('Unable to locate data chunk', mtError, [mbOK], 0);
      exit;
    end;

    // 데이터를 읽어오기 위해서
    DataSize := ChildChunk.cksize;
    GetMem(Data, MAX_WRITE_BUFSIZE);
    try
      if FWaveDataStream.Size > 0 then
      begin
        FWaveDataStream.Position := FWaveDataStream.Size;
        mmioSeek(H, FWaveDataStream.Position, SEEK_CUR);
        Dec(DataSize, FWaveDataStream.Size);
      end;

      while DataSize > 0 do
      begin
        ReadSize := mmioRead(H, Data, MAX_WRITE_BUFSIZE);
        if ReadSize <= 0 then
        begin
    //      MessageDlg('Error reading data chunk.', mtError, [mbOK], 0);
          exit;
        end;

        WriteSize := FWaveDataStream.Write(Data^, ReadSize);
        if ReadSize <> WriteSize then
        begin
          mmioSeek(H, (WriteSize - ReadSize), SEEK_CUR);
        end;
        Dec(DataSize, WriteSize);
      end;
    finally
      FreeMem(Data);
    end;
//    SetWaveformMaxData;
//    SetWaveformData;
  finally
    FreeMem(FormatData);
  end;

  mmioClose(H, 0);
  Result := True;
  FWaveDataStream.Position := 0;
end;

function TForm1.SetupStart(AFileName: String): Boolean;
begin
  Result := False;

  if not (OpenWaveFile(AFileName)) then
  begin
    Result := False;
    exit;
  end;

  { Setup all the sampling parameters }
  WMAudioOut.SamplesPerSec := FWaveFormatEx.Format.nSamplesPerSec;
  WMAudioOut.Channels := FWaveFormatEx.Format.nChannels;
  WMAudioOut.BitsPerSample := FWaveFormatEx.Format.wBitsPerSample;// 8;//16;

//  FChannelDivide := (WMAudioOut.Channels / FWaveFormatEx.Format.nChannels);
//  FSampleDivide := ((WMAudioOut.SamplesPerSec / FWaveFormatEx.Format.nSamplesPerSec) *
//                    (WMAudioOut.BitsPerSample / FWaveFormatEx.Format.wBitsPerSample));
////                    (WMAudioOut.Channels / FWaveFormatEx.Format.nChannels));
//  FReadSize := Trunc(WMAudioOut.BufferSize / FSampleDivide);
  FSampleDivide := 1;
  FReadSize := WMAudioOut.BufferSize;

  GetMem(FReadBuffer, FReadSize);
  if (FReadBuffer = nil) then
  begin
    ShowMessage('Could Not alloc buffer');
    Result := False;
    exit;
  end;

  Result := True;
end;

function TForm1.WMAudioOutFillBuffer(Buffer: PAnsiChar;
  var Size: Integer): Boolean;
Var
  Samples, Channels: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  BytesPerSample: Integer;

  SrcValidBitsperSample: Integer;
  SrcBitsperSample: Integer;
  SrcBytesPerSample: Integer;

  I, C, J, N, K: Integer;
  X: Int64;

  ReadBuf: PByte;

  SP, DP, SPL, SPR, DPR, DPL : ^SmallInt;
  vl, vr : Smallint;
  br, ts : Integer;
//  x : Real;

  A: PByte;
begin
  { This will happen on an error }
  if (Size <= 0) or (not Active) then
  begin
    Result := False;
    exit;
  end;

  { Read in a buffer }
  FillMemory(FReadBuffer,FReadSize, 0);
//  br := UAF_Read(UAF, Buffer, ReadSize div UAF.FrameSize, lPos);
//  If (Br = 0) Then
//    Begin
//      Result := FALSE;
//      Exit;
//    End;

//  if FWaveDataStream.Size - FWaveDataStream.Position < FReadSize then
//  begin
//    FReadSize := FWaveDataStream.Size - FWaveDataStream.Position;
//  end;
  br := FWaveDataStream.Read(FReadBuffer^, FReadSize);
  Size := Trunc(br * FSampleDivide);
  if br = 0 then
  begin
    Result := False;
    exit;
  end;

//  br := 512;
//          SP := Pointer(Buffer);
//          For i := 0 to ReadSize div UAF.FrameSize -1 Do
//          begin
//            if SP^ <> 0 then
//            ShowMessage(Format('%d, %d', [I, SP^]));
//            Inc(SP);
//          end;
//  lPos := lPos + br;

  Samples := Size Div (WMAudioOut.WaveFmtEx.Format.nBlockAlign);
	UnsignedRange := Int64(1) shl WMAudioOut.ValidBitsperSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

//           if br = 233 then
//           begin
//            ShowMessage('1');
//           end;
  Channels := WMAudioOut.Channels;
	BytesPerSample := WMAudioOut.ValidBitsperSample div 8;


  SrcBitsperSample := FWaveFormatEx.Format.wBitsPerSample;
  SrcValidBitsperSample := SrcBitsperSample;
  if FWaveFormatEx.Format.wFormatTag = WAVE_FORMAT_EXTENSIBLE then
    SrcValidBitsperSample := FWaveFormatEx.Samples.wValidBitsPerSample;

	SrcBytesPerSample := SrcValidBitsperSample div 8;
  ReadBuf := FReadBuffer;
  N := 0;
  for I := 0 to Samples - 1 do
  begin
    for C := 0 to Channels - 1 do
    begin
      X := 0;
      if (SrcValidBitsperSample = 8) and (SrcBitsperSample = 8) then
      begin
        X := X + Trunc(ReadBuf^ * FSampleDivide);
{        if Trunc((I * Channels + C) / FSampleDivide) <> N then
        begin
          Inc(ReadBuf);
          N := Trunc((I * Channels + C) / FSampleDivide);
        end;   }
        Inc(ReadBuf);
      end
      else if (SrcValidBitsperSample <= 64) and (SrcBitsperSample <= 64) then
      begin
        for J := 0 to SrcBytesPerSample - 1 do
        begin
          X := X + ReadBuf^ shl (J * 8);
          Inc(ReadBuf);
        end;
        if (SrcBitsperSample > SrcValidBitsperSample) then
        begin
          // shift padded bits
          X := X shr (SrcBitsperSample - SrcValidBitsperSample);
        end;

{        if Trunc((I * Channels + C) / FSampleDivide) <> N then
        begin
          Dec(ReadBuf, SrcBytesPerSample);
        end;
          N := Trunc((I * Channels + C) / FSampleDivide); }
      end;

      if (WMAudioOut.ValidBitsperSample = 8) and (WMAudioOut.BitsperSample = 8) then
      begin
        PByte(Buffer)^ := X;
        Inc(Buffer);
      end
      else if (WMAudioOut.ValidBitsperSample <= 64) and (WMAudioOut.BitsperSample <= 64) then
      begin
				for J := 0 to BytesPerSample - 1 do
        begin
          PByte(Buffer)^ := X shr (J * 8);
          Inc(Buffer);
        end;
      end;
    end;
  end;
  if FWaveDataStream.Size <= FWaveDataStream.Position then
  begin
    Result := False;
    exit;
  end;
  Result := True;

  exit;


  { The input for UAF files is ALWAYS PCM, Signed Small Integer }

    { If the file was mono, fade left to right }
       { File is stereo, just mix left into right and visa versa }
       begin
         SPL := Pointer(FReadBuffer);
         SPR := SPL;
         Inc(SPR);
         DPL := Pointer(Buffer);
         DPR := DPL;
         Inc(DPR);

         { NOTE! we change the size of N, BE careful, only do so if you really
           want a less number of points to be played }
         Size := br;//*UAF.FrameSize;
         for i := 0 to (Size div 4) - 1 do
           begin
            { Now compute the fade rate from one channel to another. Not interesting }
//             x := ((WMAudioOut.FilledBuffers*ReadSize div UAF.FrameSize) + i) / UAF.Frames;
             vl := SPL^;
             vr := SPR^;
//            Caption := Format('%d, %d', [vl, vr]);
//             DPL^ := Round((1-x)*vr + x*vl);
//             DPR^ := Round(x*vr + (1-x)*vl);
             DPL^ := Round(vl);
             DPR^ := Round(vr);
             Inc(SPR,2); Inc(SPL,2);
             Inc(DPR,2); Inc(DPL,2);
            end;
       end;

  Result := True;
end;

procedure TForm1.WMAudioOutStop(Sender: TObject);
begin
  if (FReadBuffer <> nil) then FreeMem(FReadBuffer, FReadSize);
  FReadBuffer := nil;
end;

end.
