unit Unit1;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, WMTools, WMUtils, Vcl.ComCtrls, Winapi.MMSystem, Math,
  Vcl.StdCtrls;

const
  MAX_CHANNELS = 8;

type
  TRiffChunk = packed record
    Signature: array[0..3] of AnsiChar;
    ChunkSize: DWORD;  // filesize - 8
    Format:    array[0..3] of AnsiChar;
  end;

  TFmtSubChunk = packed record
    ID:            array[0..3] of AnsiChar;
    Size:          DWORD;
    AudioFmt:      Word;
    Channels:      Word;
    SampleRate:    DWORD;
    ByteRate:      DWORD;
    BlockAlign:    Word;
    BitsperSample: Word;
  end;

  TDataSubChunk = packed record
    ID:   array[0..3] of AnsiChar;
    Size: DWORD;
  end;

  TSample = Smallint;
  PSample = ^TSample;

  TPlayMode = (
    pmPlay,
    pmRec
    );

  TForm1 = class(TForm)
    AudioIn1: TWMAudioIn;
    WMVUMeter1: TWMVUMeter;
    WMVUMeter2: TWMVUMeter;
    WMVUMeter3: TWMVUMeter;
    WMVUMeter4: TWMVUMeter;
    WMVUMeter5: TWMVUMeter;
    WMVUMeter6: TWMVUMeter;
    WMVUMeter7: TWMVUMeter;
    WMVUMeter8: TWMVUMeter;
    ProgressBar1: TProgressBar;
    ProgressBar2: TProgressBar;
    ProgressBar3: TProgressBar;
    ProgressBar4: TProgressBar;
    ProgressBar5: TProgressBar;
    ProgressBar6: TProgressBar;
    ProgressBar7: TProgressBar;
    ProgressBar8: TProgressBar;
    btnSaveFile: TButton;
    btnRec: TButton;
    btnPause: TButton;
    edtFileName: TEdit;
    WMMixer1: TWMMixer;
    Button1: TButton;
    WMAudioOut1: TWMAudioOut;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    function AudioIn1BufferFilled(Buffer: PAnsiChar;
      var Size: Integer): Boolean;
    procedure btnSaveFileClick(Sender: TObject);
    procedure btnRecClick(Sender: TObject);
    procedure btnPauseClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
  private
    { Private declarations }
    FRecordMode: Boolean;
    FPCMDataStream: TMemoryStream;


    FSampleBuffer: PSample;
    FPeaksMin: array [0..MAX_CHANNELS - 1] of double;
    FPeaksMax: array [0..MAX_CHANNELS - 1] of double;


    LMin, LMax: Integer;
    RMin, RMax: Integer;


    function SaveToWaveFile(AFileName: String; PCMDataStream: TMemoryStream): Boolean;
  public
    { Public declarations }
  end;

var
  Form1: TForm1;
  VUMeterBars: array [0..MAX_CHANNELS - 1] of TWMVUMeter;
  VUMeterProgressBars: array [0..MAX_CHANNELS - 1] of TProgressBar;

implementation

{$R *.dfm}

function TForm1.SaveToWaveFile(AFileName: String; PCMDataStream: TMemoryStream): Boolean;
var
  OutFile: TFileStream;
  riffchunk: Triffchunk;
  fmtsubchunk: TFmtSubChunk;
  datasubchunk: TDataSubChunk;
begin
  PCMDataStream.Position := 0;//pcmdataoffset;

  outfile := TFileStream.Create(AFileName, fmcreate);
  try
    outfile.Size := Sizeof(Triffchunk);
    outfile.Position := Sizeof(Triffchunk);

    with fmtsubchunk do
    begin
      id := 'fmt ';
      Size := Sizeof(TFmtSubChunk) - 8;
      AudioFmt := WAVE_Format_PCM;// AudioIn1.WaveFmtEx.Format.wFormatTag;
      // Adjust the following WAVE info fields if necessary.
      Channels := AudioIn1.WaveFmtEx.Format.nChannels;
      SampleRate := AudioIn1.SamplesPerSec;
      ByteRate := AudioIn1.WaveFmtEx.Format.nAvgBytesPerSec;
      BlockAlign := AudioIn1.WaveFmtEx.Format.nBlockAlign;
      BitsperSample := AudioIn1.BitsperSample;
    end;
    outfile.Write(fmtsubchunk, Sizeof(TFmtSubChunk));

    datasubchunk.id := 'data';
    datasubchunk.Size := PCMDataStream.Size;
    outfile.Write(datasubchunk, Sizeof(TDataSubChunk));

    outfile.CopyFrom(PCMDataStream, PCMDataStream.Size);

    outfile.Position := 0;
      riffchunk.Signature := 'RIFF';
      riffchunk.ChunkSize := outfile.Size - 8;
      riffchunk.Format := 'WAVE';
    outfile.Write(riffchunk, Sizeof(riffchunk));
  finally
    outfile.Free;
  end;
end;

function TForm1.AudioIn1BufferFilled(Buffer: PAnsiChar;
  var Size: Integer): Boolean;
var
  Samples, Channels: Integer;
	UnsignedRange, MaxAvailableSignedValue: Int64;
  BytesPerSample: Integer;
  I, C, J: Integer;
  X: Int64;
  Peaks: array [0..MAX_CHANNELS - 1] of double;
  FullScaleDB, LevelDB: Double;
  Pos: Integer;

  SP: PSmallint;
  N,  vL, vR  : Integer;
  xLMin, xLMax : Integer;
  xRMin, xRMax : Integer;
  TempLMax, TempLMin : Integer;
  TempRMax, TempRMin : Integer;

  Channel: Integer;
  FullScale: Double;
begin
  if FRecordMode then
    FPCMDataStream.WriteBuffer(Buffer^, Size);

  Samples := Size Div (AudioIn1.WaveFmtEx.Format.nBlockAlign);
	UnsignedRange := Int64(1) shl AudioIn1.ValidBitsperSample;
	MaxAvailableSignedValue := UnsignedRange div 2 - 1;

  Channels := AudioIn1.Channels;

  for I := 0 to Channels - 1 do
  begin
    Peaks[I] := 0;
  end;

	BytesPerSample := AudioIn1.ValidBitsperSample div 8;
  for I := 0 to Samples - 1 do
  begin
    for C := 0 to Channels - 1 do
    begin
      X := 0;
      if (AudioIn1.ValidBitsperSample = 8) and (AudioIn1.BitsperSample = 8) then
      begin
        X := PByte(Buffer)^;
        Inc(PByte(Buffer));
      end
      else if (AudioIn1.ValidBitsperSample <= 64) and (AudioIn1.BitsperSample <= 64) then
      begin
				for J := 0 to BytesPerSample - 1do
        begin
          X := X + PByte(Buffer)^ shl (J * 8);
          Inc(PByte(Buffer));
        end;
				if (AudioIn1.BitsperSample > AudioIn1.ValidBitsperSample) then
				begin
        	// shift padded bits
					X := X shr (AudioIn1.BitsperSample - AudioIn1.ValidBitsperSample);
				end;
      end;

{      case AudioIn1.WaveFmtEx.Format.wBitsperSample of
        8:
          begin
            X := PByte(Buffer)^;
            Inc(PByte(Buffer));
          end;
        16:
          begin
            X := PSmallInt(Buffer)^;
            Inc(PSmallInt(Buffer));
          end;
        24:
          begin
            X := (PInt24(Buffer)^.vtSmallInt shl 8) + PInt24(Buffer)^.vtShortInt;
            Inc(PInt24(Buffer));
          end;
        32:
          begin
            X := PInteger(Buffer)^;
            Inc(PInteger(Buffer));
          end;
        64:
          begin
            X := PDouble(Buffer)^;
            Inc(PDouble(Buffer));
          end;
      end;  }

			// restore twos-complement arithmetics
			if (X > MaxAvailableSignedValue) then
				X := UnsignedRange - X;
			X := Abs(X);

{      if (X >= MaxAvailableSignedValue) then
        Inc(FClipCur[C])
      else if (FClipCur[C] <> 0) then
      begin
        if (FClipMax[C] < FClipCur[C]) then
          FClipMax[C] := FClipCur[C];
        FClipCur[C] := 0;
      end; }

      if (X > Peaks[C]) then
        Peaks[C] := X;
    end;
  end;

//  for I := 0 to MAX_CHANNELS - 1 do
//  begin
//    VUMeterBars[I].SetValue(Peaks[I] / MaxAvailableSignedValue);
//  end;

  for C := 0 to Channels - 1 do
    VUMeterBars[C].SetValue(Peaks[C] / MaxAvailableSignedValue);
  Caption := FloatToStr(Peaks[0]) + ' : ' + FloatToStr(Peaks[1]);

{  FullScaleDB := 6.02 * AudioIn1.WaveFmtEx.Format.wBitsperSample;
  FullScaleDB := FullScaleDB / 2;
  for C := 0 to Channels - 1 do
  begin
    Pos := 0;
    LevelDB := 0;
    if Peaks[C] > 0 then
    begin
      LevelDB := Log10(MaxAvailableSignedValue / Peaks[C]) * 20;
      if (LevelDB <> 0) and (not IsNan(LevelDB)) then LevelDB := -LevelDB;
    end;
    Pos := Round((FullScaleDB + LevelDB) * 100 / FullScaleDB);
    VUMeterProgressBars[C].Position := Pos;
    if C = 0 then

  Caption := FloatToStr(LevelDB);
  end; }

  Result := TRUE;

  exit;

  N := Size Div (AudioIn1.WaveFmtEx.Format.nBlockAlign);
  SP := Pointer(Buffer);


  For i := 0 to N-1 Do
     Begin
       vL := SP^; Inc(SP);
       vR := SP^; Inc(SP);
       if i = 0 then
       begin
        xLMin := vL;
        xLMax := xLMin;
        xRMin := vR;
        xRMax := xRMin;
       end;
       If (xLMin > vL) Then xLMin := vL;
       If (xLMax < vL) Then xLMax := vL;
       If (xRMin > vR) Then xRMin := vR;
       If (xRMax < vR) Then xRMax := vR;
     End;

  If (LMin > xLMin) Then LMin := xLMin;
  If (LMax < xLMax) Then LMax := xLMax;
  If (RMin > xRMin) Then RMin := xRMin;
  If (RMax < xRMax) Then RMax := xRMax;

  TempLMax := (xLMax);
  If (Abs(xLMin) > xLMax) Then TempLMax := Abs(xLMin);
  TempLMin := xLMin;

  TempRMax := (xRMax);
  If (Abs(xRMin) > xRMax) Then TempRMax := Abs(xRMin);
  TempRMin := xRMin;

  Result := TRUE;

  FullScale   := Int64(1) shl AudioIn1.WaveFmtEx.Format.wBitsperSample;
  FullScale   := FullScale / 2;
//  FBVUMeter1.SetValue(TempLMax / LMax, TempRMax / RMax);
  if LMax <> 0 then
    WMVUMeter1.SetValue(TempLMax / FullScale);
  if RMax <> 0 then
    WMVUMeter2.SetValue(TempRMax / FullScale);

    Caption := FloatToStr(TempLMax) + ':' + FloatToStr(TempRMax);

{  if AudioIn1.Stereo then
  begin
    WMVUMeterL.SetValue(abs(TempMin) / abs(min));
    WMVUMeterR.SetValue(TempMax / max);
    FBVUMeter1.SetValue(abs(TempMin) / abs(min), TempMax / max);
  end
  else
  begin
    WMVUMeterL.SetValue(TempMax / max);
    WMVUMeterR.SetValue(TempMax / max);
    FBVUMeter1.SetValue(TempMax / max, TempMax / max);
  end; }
end;

procedure TForm1.btnPauseClick(Sender: TObject);
begin
  FRecordMode := False;
end;

procedure TForm1.btnRecClick(Sender: TObject);
begin
  FRecordMode := True;
end;

procedure TForm1.btnSaveFileClick(Sender: TObject);
begin
//  Audioin1.StopAtOnce;
  SaveToWaveFile(edtFileName.Text, FPCMDataStream);
end;

procedure TForm1.Button1Click(Sender: TObject);
begin
  WMMixer1.SetMute(0, 0, True);
end;

procedure TForm1.FormCreate(Sender: TObject);
var
  I: Integer;
begin
  FRecordMode    := False;
  FPCMDataStream := TMemoryStream.Create;

  VUMeterBars[0] := WMVUMeter1;
  VUMeterBars[1] := WMVUMeter2;
  VUMeterBars[2] := WMVUMeter3;
  VUMeterBars[3] := WMVUMeter4;
  VUMeterBars[4] := WMVUMeter5;
  VUMeterBars[5] := WMVUMeter6;
  VUMeterBars[6] := WMVUMeter7;
  VUMeterBars[7] := WMVUMeter8;

  VUMeterProgressBars[0] := ProgressBar1;
  VUMeterProgressBars[1] := ProgressBar2;
  VUMeterProgressBars[2] := ProgressBar3;
  VUMeterProgressBars[3] := ProgressBar4;
  VUMeterProgressBars[4] := ProgressBar5;
  VUMeterProgressBars[5] := ProgressBar6;
  VUMeterProgressBars[6] := ProgressBar7;
  VUMeterProgressBars[7] := ProgressBar8;

  for I := 0 to MAX_CHANNELS - 1 do
  begin
    FPeaksMin[I] := 0;
    FPeaksMax[I] := 0;
  end;

  Audioin1.Start;
//  ShowMessage(IntToStr(Audioin1.FrameRate));
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  Audioin1.StopAtOnce;
  FreeAndNil(FPCMDataStream);
end;

end.
