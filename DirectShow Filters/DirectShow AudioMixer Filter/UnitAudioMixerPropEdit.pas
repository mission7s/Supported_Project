unit UnitAudioMixerPropEdit;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls,
  Vcl.Samples.Spin, Vcl.Grids, AdvObj, AdvGrid, AdvCGrid, Vcl.Mask,
  WMBaseClass, BaseGrid, UnitAudioMixer;

const
  CLSID_AudioMixerPropertyPage: TGUID = '{FDA73553-7A60-4B58-B6B0-1F753C069E98}';

  DEFAULT_ROWHEIGHT = 20;
  DEFAULT_COLWIDTH  = 58;
  DEFAULT_OUTWIDTH  = 42;

  IDX_COL_OUTCHANNELS = 0;
  IDX_COL_RANGECOMP = 1;
  IDX_COL_TRESHOLD = 1;
  IDX_COL_RATIO = 2;
  IDX_COL_INPUT = 3;

  WaveSamplsPerSecs: array [0..6] of Cardinal = (8000, 11025, 22050, 32000, 44100, 48000, 96000);
  WaveSamplsPerSecNames: array [0..6] of String = ('8,000 Hz', '11,025 Hz', '22,050 Hz', '32,000 Hz', '44,100 Hz', '48,000 Hz', '96,000 Hz');

  DefaultModeNames: array [DM_MONO..DM_CUSTOM] of String = (
    'Mono 1 output',
    'Stereo 1 output',
    '5.1 channel 1 output',
    '7.1 channel 1 output',
    'Custom output'
    );

type
  TfrmAudioMixerPropEdit = class(TFormPropertyPage)
    chkbWaitAllEndofStream: TCheckBox;
    Bevel2: TBevel;
    Label5: TLabel;
    cbOutputs: TComboBox;
    Label6: TLabel;
    cbOutputChannels: TComboBox;
    Label7: TLabel;
    cbOutputBits: TComboBox;
    Label8: TLabel;
    cbOutputSampleRate: TComboBox;
    Label1: TLabel;
    Label9: TLabel;
    cbDefaultMode: TComboBox;
    chkbFillGaps: TCheckBox;
    Label4: TLabel;
    cbMasterPin: TComboBox;
    Bevel1: TBevel;
    chkbDontCorrectDelay: TCheckBox;
    Label2: TLabel;
    speDelay: TSpinEdit;
    Label3: TLabel;
    Label10: TLabel;
    acgMatrix: TAdvColumnGrid;
    procedure FormActivate(Sender: TObject);
    procedure speDelayKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure chkbDontCorrectDelayClick(Sender: TObject);
    procedure chkbWaitAllEndofStreamClick(Sender: TObject);
    procedure chkbFillGapsClick(Sender: TObject);
    procedure speDelayChange(Sender: TObject);
    procedure cbMasterPinClick(Sender: TObject);
    procedure cbOutputsClick(Sender: TObject);
    procedure cbOutputChannelsClick(Sender: TObject);
    procedure cbOutputSampleRateClick(Sender: TObject);
    procedure cbOutputBitsClick(Sender: TObject);
    procedure acgMatrixEditCellDone(Sender: TObject; ACol, ARow: Integer);
    procedure acgMatrixEditingDone(Sender: TObject);
    procedure acgMatrixCellValidate(Sender: TObject; ACol, ARow: Integer;
      var Value: string; var Valid: Boolean);
    procedure cbDefaultModeClick(Sender: TObject);
    procedure FormResize(Sender: TObject);
  private
    { Private declarations }
    FFilter: IAudioMixer;

    FInputCount: Integer;
    FOutputCount: Integer;

    FSavedMode: TAudioMixerDefaultMode;

    FDefaultMode: TAudioMixerDefaultMode;
    FWaitAllEOS: Boolean;
    FDontCorrectDelay: Boolean;
    FDelay: Word;
    FFillGaps: Boolean;
    FMasterPinNum: Integer;

    FOutputNum: Integer;
    FOutputChannels: array [0..MAX_OUTPIN_COUNT - 1] of Word;
    FOutputSampleRate: array [0..MAX_OUTPIN_COUNT - 1] of DWORD;
    FOutputBits: array [0..MAX_OUTPIN_COUNT - 1] of Word;

    FThreshold: array [0..MAX_OUTPIN_COUNT - 1, 0..NCHANNELS - 1] of Double;
    FRatio: array [0..MAX_OUTPIN_COUNT - 1, 0..NCHANNELS - 1] of Double;
    FMatrix: array [0..MAX_INPIN_COUNT - 1] of TAudioSampleMatrix;

    function PopulateDefaultMode(AStrings: TStrings): HRESULT;
    function PopulateInputs(AStrings: TStrings): HRESULT;
    function PopulateOutputs(AStrings: TStrings): HRESULT;
    function PopulateOutputChannels(AStrings: TStrings): HRESULT;
    function PopulateOutputSampleRate(AStrings: TStrings): HRESULT;
    function PopulateOutputBits(AStrings: TStrings): HRESULT;

    function InitDialog: HRESULT;
    function InitMatrixGrid: HRESULT;
    function DisplayOutput(APinNum: Integer): HRESULT;
    function DisplayMatrix(APinNum: Integer): HRESULT;

    function GetOutputDefaultChannels: Word;
    function GetOutputChannels(Index: Integer): Word;
    function GetOutputSampleRate(Index: Integer): DWORD;
    function GetOutputBits(Index: Integer): Word;

    procedure SetDefaultMode(Value: TAudioMixerDefaultMode);
    procedure SetWaitAllEOS(Value: Boolean);
    procedure SetDontCorrectDelay(Value: Boolean);
    procedure SetDelay(Value: Word);
    procedure SetFillGaps(Value: Boolean);
    procedure SetMasterPinNum(Value: Integer);

    procedure SetOutputNum(Value: Integer);
    procedure SetOutputChannels(Index: Integer; Value: Word);
    procedure SetOutputSampleRate(Index: Integer; Value: DWORD);
    procedure SetOutputBits(Index: Integer; Value: Word);
  public
    { Public declarations }
    function OnConnect(Unknown: IUnknown): HRESULT; override;
    function OnDisconnect: HRESULT; override;
    function OnApplyChanges: HRESULT; override;

    property DefaultMode: TAudioMixerDefaultMode read FDefaultMode write SetDefaultMode;
    property WaitAllEOS: Boolean read FWaitAllEOS write SetWaitAllEOS;
    property DontCorrectDelay: Boolean read FDontCorrectDelay write SetDontCorrectDelay;
    property Delay: Word read FDelay write SetDelay;
    property FillGaps: Boolean read FFillGaps write SetFillGaps;
    property MasterPinNum: Integer read FMasterPinNum write SetMasterPinNum;

    property OutputNum: Integer read FOutputNum write SetOutputNum;
//    property OutputChannels: TChannels read FOutputChannels write SetOutputChannels;
    property OutputChannels[Index: Integer]: Word read GetOutputChannels write SetOutputChannels; Default;
//    property OutputSampleRate: DWORD read FOutputSampleRate write SetOutputSampleRate;
    property OutputSampleRate[Index: Integer]: DWORD read GetOutputSampleRate write SetOutputSampleRate;
//    property OutputBits: Word read FOutputBits write SetOutputBits;
    property OutputBits[Index: Integer]: Word read GetOutputBits write SetOutputBits;
  end;

var
  frmAudioMixerPropEdit: TfrmAudioMixerPropEdit;

implementation

{$R *.dfm}
{$R *.res}

function TfrmAudioMixerPropEdit.OnConnect(Unknown: IInterface): HRESULT;
var
  I, J, K, L: Integer;
begin
  Result := Unknown.QueryInterface(IAudioMixer, FFilter);
  if (Failed(Result)) then
  begin
    Result := E_NOINTERFACE;
    exit;
  end;

  Assert(FFilter <> nil);

  // Input pin count
  Result := FFilter.GetInputCount(FInputCount);
  if Failed(Result) then exit;

  // Output pin count
  Result := FFilter.GetOutputCount(FOutputCount);
  if Failed(Result) then exit;

  // Populate data
  PopulateDefaultMode(cbDefaultMode.Items);
  PopulateInputs(cbMasterPin.Items);
  PopulateOutputs(cbOutputs.Items);
  PopulateOutputChannels(cbOutputChannels.Items);
  PopulateOutputSampleRate(cbOutputSampleRate.Items);
  PopulateOutputBits(cbOutputBits.Items);

  // Get properties
  // Default mode
  Result := FFilter.GetDefaultMode(FDefaultMode);
  if Failed(Result) then exit;

  // Wait for EndOfStream from all input pins
  Result := FFilter.GetWaitAllEOS(FWaitAllEOS);
  if Failed(Result) then exit;

  // Delay
  Result := FFilter.GetDelay(FDontCorrectDelay, FDelay);
  if Failed(Result) then exit;

  // Fill gaps
  Result := FFilter.GetFillGaps(FFillGaps, FMasterPinNum);
  if Failed(Result) then exit;

  // Output pin property
  FillChar(FOutputChannels, SizeOf(FOutputChannels), 0);
  FillChar(FOutputSampleRate, SizeOf(FOutputSampleRate), 0);
  FillChar(FOutputBits, SizeOf(FOutputBits), 0);

  FillChar(FThreshold, SizeOf(FThreshold), 0);
  FillChar(FRatio, SizeOf(FRatio), 0);
  for I := 0 to FOutputCount - 1 do
  begin
    // Output channels
    Result := FFilter.GetOutputChannels(I, FOutputChannels[I]);
    if Failed(Result) then break;

    // Output samples per sec
    Result := FFilter.GetOutputSampleRate(I, FOutputSampleRate[I]);
    if Failed(Result) then break;

    // Output bits per sec
    Result := FFilter.GetOutputBits(I, FOutputBits[I]);
    if Failed(Result) then break;

    for J := 0 to NCHANNELS - 1 do
    begin
      // Output channel dynamic range compression
      Result := FFilter.GetRangeCompression(I, J, FThreshold[I, J], FRatio[I, J]);
      if Failed(Result) then break;
    end;
  end;

  // Input pin gain matrix
  FillChar(FMatrix, SizeOf(FMatrix), 0);
  for I := 0 to FInputCount - 1 do
  begin
    for J := 0 to NCHANNELS - 1 do
    begin
      for K := 0 to FOutputCount - 1 do
      begin
        for L := 0 to NCHANNELS - 1 do
        begin
          Result := FFilter.GetGain(I, J, K, L, FMatrix[I][K, L, J]);
          if Failed(Result) then break;
        end;
      end;
    end;
  end;

{  FillChar(FMatrixArray, SizeOf(FMatrixArray), 0);
  for I := 0 to MAX_INPIN_COUNT - 1 do
  begin
    // Input audio sample matrix
    Result := FFilter.GetMatrix(I, FMatrixArray[I]);
    if Failed(Result) then break;
  end; }

  FSavedMode := FDefaultMode;

  InitDialog;
  InitMatrixGrid;

  Result := NOERROR;
end;

function TfrmAudioMixerPropEdit.OnDisconnect: HRESULT;
begin
  // Release of Interface after setting the appropriate old effect value
  if Assigned(FFilter) then
    FFilter := nil;

  Result := NOERROR;
end;

function TfrmAudioMixerPropEdit.GetOutputDefaultChannels: Word;
begin
  case FDefaultMode of
    DM_MONO: Result := 1;
    DM_STEREO: Result := 2;
    DM_5_1: Result := 6;
    DM_7_1: Result := 8;
    else
      Result := FOutputChannels[FOutputNum];
  end;
end;

function TfrmAudioMixerPropEdit.GetOutputChannels(Index: Integer): Word;
begin
  if (Index < 0) or (Index > MAX_OUTPIN_COUNT - 1) then
    exit;

  Result := FOutputChannels[Index];
end;

function TfrmAudioMixerPropEdit.GetOutputSampleRate(Index: Integer): DWORD;
begin
  if (Index < 0) or (Index > MAX_OUTPIN_COUNT - 1) then
    exit;

  Result := FOutputSampleRate[Index];
end;

function TfrmAudioMixerPropEdit.GetOutputBits(Index: Integer): Word;
begin
  if (Index < 0) or (Index > MAX_OUTPIN_COUNT - 1) then
    exit;

  Result := FOutputBits[Index];
end;

procedure TfrmAudioMixerPropEdit.SetDefaultMode(Value: TAudioMixerDefaultMode);
var
  I, J, K, L: Integer;
begin
  if (FDefaultMode <> Value) then
  begin
    FDefaultMode := Value;
  end;

//  if (FDefaultMode <> FSavedMode) then
  begin
    cbOutputs.Enabled        := (FSavedMode = DM_CUSTOM) and (FSavedMode = FDefaultMode);
    cbOutputChannels.Enabled := cbOutputs.Enabled;

    acgMatrix.Enabled        := (FSavedMode = FDefaultMode);

    if (cbOutputs.Enabled) then
      cbOutputs.Color := clWindow
    else cbOutputs.Color := clSilver;

    if (cbOutputChannels.Enabled) then
      cbOutputChannels.Color := clWhite
    else cbOutputChannels.Color := clSilver;

    if (acgMatrix.Enabled) then
    begin
      acgMatrix.Color := clWhite;
      acgMatrix.GridLineColor := clSilver;
//      for I := 0 to acgMatrix.ColCount - 1 do
//        acgMatrix.Columns[I].Color := clWindow;
    end
    else
    begin
      acgMatrix.Color := clSilver;
      acgMatrix.GridLineColor := clGray;
//      for I := 0 to acgMatrix.ColCount - 1 do
//        acgMatrix.Columns[I].Color := clSilver;
    end;

{    if (FSavedMode <> FDefaultMode) then
    begin
      for I := 0 to FInputCount - 1 do
      begin
        for J := 0 to NCHANNELS - 1 do
        begin
          for K := 0 to FOutputCount - 1 do
          begin
            for L := 0 to NCHANNELS - 1 do
            begin
              FMatrix[I][K, L, J] := 0;
            end;
          end;
        end;
      end;
    end; }
  end;
end;

procedure TfrmAudioMixerPropEdit.SetWaitAllEOS(Value: Boolean);
begin
  FWaitAllEOS := Value;
end;

procedure TfrmAudioMixerPropEdit.SetDontCorrectDelay(Value: Boolean);
begin
  FDontCorrectDelay := Value;

  speDelay.Enabled := not FDontCorrectDelay;
  if (FDontCorrectDelay) then
  begin
    speDelay.Color   := clSilver;
    speDelay.Button.DownGlyph.Handle := LoadBitmap(HInstance, 'Spin_Down_Disable');
    speDelay.Button.UpGlyph.Handle := LoadBitmap(HInstance, 'Spin_Up_Disable');
    speDelay.Text := 'INFINTE';
  end
  else
  begin
    speDelay.Color   := clWindow;
    speDelay.Button.DownGlyph.Handle := LoadBitmap(HInstance, 'Spin_Down_Enable');
    speDelay.Button.UpGlyph.Handle := LoadBitmap(HInstance, 'Spin_Up_Enable');
    speDelay.Value := FDelay;
  end;
end;

procedure TfrmAudioMixerPropEdit.SetDelay(Value: Word);
begin
  FDelay := Value;
end;

procedure TfrmAudioMixerPropEdit.SetFillGaps(Value: Boolean);
begin
  FFillGaps := Value;

  cbMasterPin.Enabled := FFillGaps;
  if (FFillGaps) then
    cbMasterPin.Color := clWindow
  else
    cbMasterPin.Color := clSilver;
end;

procedure TfrmAudioMixerPropEdit.SetMasterPinNum(Value: Integer);
begin
  FMasterPinNum := Value;
end;

procedure TfrmAudioMixerPropEdit.SetOutputNum(Value: Integer);
begin
  FOutputNum := Value;

  // Output
  DisplayOutput(FOutputNum);

  // Matrix grid
//  DisplayMatrix(FOutputNum);
end;

procedure TfrmAudioMixerPropEdit.SetOutputChannels(Index: Integer; Value: Word);
begin
  if (Index < 0) or (Index > MAX_OUTPIN_COUNT - 1) then
    exit;

  FOutputChannels[Index] := Value;
  DisplayMatrix(FOutputNum);
end;

procedure TfrmAudioMixerPropEdit.SetOutputSampleRate(Index: Integer; Value: DWORD);
begin
  if (Index < 0) or (Index > MAX_OUTPIN_COUNT - 1) then
    exit;

  FOutputSampleRate[Index] := Value;
end;

procedure TfrmAudioMixerPropEdit.SetOutputBits(Index: Integer; Value: Word);
begin
  if (Index < 0) or (Index > MAX_OUTPIN_COUNT - 1) then
    exit;

  FOutputBits[Index] := Value;
end;

procedure TfrmAudioMixerPropEdit.speDelayChange(Sender: TObject);
begin
  if (speDelay.Focused) then
  begin
    Delay := speDelay.Value;
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.speDelayKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) then
    // Property editor disappear bug
    Key := 0
  else if (Key = VK_TAB) then
  begin
    // Next focus not moving bug
    if (ssShift in Shift) then
      chkbDontCorrectDelay.SetFocus
    else
      chkbFillGaps.SetFocus;
    Key := 0;
  end;
end;

procedure TfrmAudioMixerPropEdit.FormActivate(Sender: TObject);
begin
  // TMS AdvcolumnGrid bug fix
  // Enabled is true when design time
  // if grid bottom position grater then screen bottom, grey appear
//  PropertyPage.SetPageDirty;
//  speDelay.Text := 'INFINITE';
//  AdvSpinEdit1.Text := 'INFINITE';

  Assert(FFilter <> nil);

  DisplayOutput(FOutputNum);
  DisplayMatrix(FOutputNum);
end;

procedure TfrmAudioMixerPropEdit.FormResize(Sender: TObject);
begin
  // When resizing border erase bug
  // Look : Standard
  // DrawingStyle : Classic
  // ScrollType : Metro
  acgMatrix.BorderStyle := bsNone;
  acgMatrix.BorderStyle := bsSingle;
end;

function TfrmAudioMixerPropEdit.OnApplyChanges: HRESULT;
var
  I, J, K, L: Integer;
begin
  Assert(FFilter <> nil);

  // Set properties
  // Default mode
  Result := FFilter.SetDefaultMode(FDefaultMode);
  if Failed(Result) then exit;

  // Wait for EndOfStream from all input pins
  Result := FFilter.SetWaitAllEOS(FWaitAllEOS);
  if Failed(Result) then exit;

  // Delay
  Result := FFilter.SetDelay(FDontCorrectDelay, FDelay);
  if Failed(Result) then exit;

  // Fill gaps
  Result := FFilter.SetFillGaps(FFillGaps, FMasterPinNum);
  if Failed(Result) then exit;

  for I := 0 to FOutputCount - 1 do
  begin
    if (FDefaultMode = DM_CUSTOM) then
    begin
      // Output channels
      Result := FFilter.SetOutputChannels(I, FOutputChannels[I]);
      if Failed(Result) then break;
    end;

    // Output samples per sec
    Result := FFilter.SetOutputSampleRate(I, FOutputSampleRate[I]);
    if Failed(Result) then break;

    // Output bits per sec
    Result := FFilter.SetOutputBits(I, FOutputBits[I]);
    if Failed(Result) then break;

    for J := 0 to NCHANNELS - 1 do
    begin
      // Output channel dynamic range compression
      Result := FFilter.SetRangeCompression(I, J, FThreshold[I, J], FRatio[I, J]);
      if Failed(Result) then break;
    end;
  end;

  if (FDefaultMode = FSavedMode) then
  begin
    // Input pin gain matrix
    for I := 0 to FInputCount - 1 do
    begin
      for J := 0 to NCHANNELS - 1 do
      begin
        for K := 0 to FOutputCount - 1 do
        begin
          for L := 0 to NCHANNELS - 1 do
          begin
            Result := FFilter.SetGain(I, J, K, L, FMatrix[I][K, L, J]);
            if Failed(Result) then break;
          end;
        end;
      end;
    end;
  end;

  if (FDefaultMode <> FSavedMode) then
  begin
    FSavedMode := FDefaultMode;
    FOutputNum := 0;

    // Input pin gain matrix
    FillChar(FMatrix, SizeOf(FMatrix), 0);
    for I := 0 to FInputCount - 1 do
    begin
      for J := 0 to NCHANNELS - 1 do
      begin
        for K := 0 to FOutputCount - 1 do
        begin
          for L := 0 to NCHANNELS - 1 do
          begin
            Result := FFilter.GetGain(I, J, K, L, FMatrix[I][K, L, J]);
            if Failed(Result) then break;
          end;
        end;
      end;
    end;

    SetDefaultMode(FDefaultMode);
    SetOutputChannels(FOutputNum, GetOutputDefaultChannels);
    SetOutputNum(FOutputNum);
  end;

  result := NOERROR;
end;

function TfrmAudioMixerPropEdit.PopulateDefaultMode(AStrings: TStrings): HRESULT;
var
  I: TAudioMixerDefaultMode;
begin
  if (AStrings = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  AStrings.Clear;
  for I := DM_MONO to DM_CUSTOM do
    AStrings.AddObject(DefaultModeNames[I], TObject(I));

  Result := S_OK;
end;

function TfrmAudioMixerPropEdit.PopulateInputs(AStrings: TStrings): HRESULT;
var
  I: Integer;
begin
  if (FFilter = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  if (AStrings = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  AStrings.Clear;
  AStrings.AddObject('By clock', TObject(-1));
  for I := 0 to FInputCount - 1 do
    AStrings.AddObject(Format('In %d', [I + 1]), TObject(I));

  Result := S_OK;
end;

function TfrmAudioMixerPropEdit.PopulateOutputs(AStrings: TStrings): HRESULT;
var
  I: Integer;
begin
  if (FFilter = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  if (AStrings = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  AStrings.Clear;
  for I := 0 to FOutputCount - 1 do
    AStrings.AddObject(Format('Out %d', [I + 1]), TObject(I));

  Result := S_OK;
end;

function TfrmAudioMixerPropEdit.PopulateOutputChannels(AStrings: TStrings): HRESULT;
var
  I: Integer;
begin
  if (AStrings = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  AStrings.Clear;
  for I := 0 to NCHANNELS - 1 do
    AStrings.AddObject(Format('%d', [I + 1]), TObject(I + 1));

  Result := S_OK;
end;

function TfrmAudioMixerPropEdit.PopulateOutputSampleRate(AStrings: TStrings): HRESULT;
var
  I: Integer;
begin
  if (AStrings = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  AStrings.Clear;
  for I := Low(WaveSamplsPerSecs) to High(WaveSamplsPerSecs) do
    AStrings.AddObject(WaveSamplsPerSecNames[I], TObject(WaveSamplsPerSecs[I]));

  Result := S_OK;
end;

function TfrmAudioMixerPropEdit.PopulateOutputBits(AStrings: TStrings): HRESULT;
var
  I: Integer;
begin
  if (AStrings = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  AStrings.Clear;
  for I := MIN_OUTPIN_BITS to MAX_OUTPIN_BITS do
    AStrings.AddObject(Format('%d Bit', [I]), TObject(I));

  Result := S_OK;
end;

function TfrmAudioMixerPropEdit.InitDialog: HRESULT;
begin
  Assert(FFilter <> nil);

  // Output num
  FOutputNum := 0;

  cbDefaultMode.ItemIndex := cbDefaultMode.Items.IndexOfObject(TObject(FDefaultMode));
  SetDefaultMode(FDefaultMode);

  chkbWaitAllEndofStream.Checked := FWaitAllEOS;

  chkbDontCorrectDelay.Checked := FDontCorrectDelay;
  SetDontCorrectDelay(FDontCorrectDelay);

  chkbFillGaps.Checked  := FFillGaps;
  SetFillGaps(FFillGaps);
  cbMasterPin.ItemIndex := cbMasterPin.Items.IndexOfObject(TObject(FMasterPinNum));
  cbMasterPin.Enabled   := FFillGaps;

  cbOutputs.ItemIndex := cbOutputs.Items.IndexOfObject(TObject(FOutputNum));

  Result := NOERROR;
end;

function TfrmAudioMixerPropEdit.InitMatrixGrid: HRESULT;
var
  InCount: Integer;
  InChannels: Word;

//  OutChannels: Word;
//  OutThreshold, OutRatio: Double;

//  Matrix: TAudioSampleMatrix;

  ColCount: Integer;
  InputHeaderIndex: Integer;
  I, J: Integer;
begin
  if (FFilter = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  Result := FFilter.GetInputCount(InCount);
  if Failed(Result) then exit;

  ColCount := 0;
  for I := 0 to InCount - 1 do
  begin
    Result := FFilter.GetInputChannels(I, InChannels);
    if Failed(Result) then exit;

    Inc(ColCount, InChannels);
  end;

  acgMatrix.DefaultRowHeight := DEFAULT_ROWHEIGHT;
  acgMatrix.DefaultColWidth  := DEFAULT_COLWIDTH;

  acgMatrix.ColCount := ColCount + 3;
  for I := 0 to acgMatrix.ColCount - 1 do
  begin
    if (I = 0) then acgMatrix.Columns[I].Width := DEFAULT_OUTWIDTH
    else acgMatrix.Columns[I].Width := DEFAULT_COLWIDTH;

    acgMatrix.Columns[I].Alignment := taCenter;
    acgMatrix.Columns[I].HeaderAlignment := taCenter;
    acgMatrix.Columns[I].Editor := edFloat;
    acgMatrix.Columns[I].EditLength := 8;
  end;

  acgMatrix.RowCount := 3;

  acgMatrix.FixedCols := 1;
  acgMatrix.FixedRows := 2;

  // Outpin header merge
  acgMatrix.MergeCells(IDX_COL_OUTCHANNELS, 0, 1, 2);

  // Range compression header merge
  acgMatrix.MergeCells(IDX_COL_RANGECOMP, 0, 2, 1);

  // Threshold header
  acgMatrix.Columns[IDX_COL_TRESHOLD].Rows[1] := 'Threshold';

  // Ratio header
  acgMatrix.Columns[IDX_COL_RATIO].Rows[1] := 'Ratio';

  // Inputpin header merge, set header, set value
  InputHeaderIndex := IDX_COL_INPUT;
  for I := 0 to InCount - 1 do
  begin
    Result := FFilter.GetInputChannels(I, InChannels);
    if Failed(Result) then exit;

    acgMatrix.MergeCells(InputHeaderIndex, 0, InChannels, 1);
    acgMatrix.Columns[InputHeaderIndex].Rows[0] := Format('In %d', [I + 1]);

    for J := 0 to InChannels - 1 do
    begin
      acgMatrix.Columns[InputHeaderIndex + J].Rows[1] := Format('%d', [J + 1]);
    end;

    Inc(InputHeaderIndex, InChannels);
  end;

  Result := S_OK;
end;

procedure TfrmAudioMixerPropEdit.acgMatrixEditingDone(Sender: TObject);
var
  Col, Row: Integer;
  Value: Double;

  HR: HResult;
  InCount: Integer;
  InChannels: Word;
  InputColIndex: Integer;
  I, J: Integer;
begin
exit;
  Col := acgMatrix.Col;
  Row := acgMatrix.Row;

//  ShowMessage(acgMatrix.Cells[Col, Row]);
  Value := StrToFloatDef(acgMatrix.Cells[Col, Row], 0);
//  ShowMessage(FloatToStr(Value));



  if (Col = IDX_COL_TRESHOLD) then             // Threshold
    FThreshold[FOutputNum, Row - 2] := Value
  else if (Col = IDX_COL_RATIO) then           // Ratio
    FRatio[FOutputNum, Row - 2] := Value
  else if (Col > IDX_COL_RATIO) then
  begin
    HR := FFilter.GetInputCount(InCount);
    if Failed(HR) then exit;

    InputColIndex := IDX_COL_INPUT;
    for I := 0 to InCount - 1 do
    begin
      HR := FFilter.GetInputChannels(I, InChannels);
      if Failed(HR) then exit;

      for J := 0 to InChannels - 1 do
      begin
        if (Col <= InputColIndex) then
        begin
          FMatrix[I][FOutputNum, Row - 2, J] := Value;
          exit;
        end;
        Inc(InputColIndex);
      end;
    end;
  end;
end;

procedure TfrmAudioMixerPropEdit.cbDefaultModeClick(Sender: TObject);
begin
  if (cbDefaultMode.Focused) then
  begin
    DefaultMode := TAudioMixerDefaultMode(cbDefaultMode.Items.Objects[cbDefaultMode.ItemIndex]);
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.cbMasterPinClick(Sender: TObject);
begin
  if (cbMasterPin.Focused) then
  begin
    MasterPinNum := Integer(cbMasterPin.Items.Objects[cbMasterPin.ItemIndex]);
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.cbOutputBitsClick(Sender: TObject);
begin
  if (cbOutputBits.Focused) then
  begin
    OutputBits[FOutputNum] := Integer(cbOutputBits.Items.Objects[cbOutputBits.ItemIndex]);
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.cbOutputChannelsClick(Sender: TObject);
begin
  if (cbOutputChannels.Focused) then
  begin
    OutputChannels[FOutputNum] := Integer(cbOutputChannels.Items.Objects[cbOutputChannels.ItemIndex]);
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.cbOutputSampleRateClick(Sender: TObject);
begin
  if (cbOutputSampleRate.Focused) then
  begin
    OutputSampleRate[FOutputNum] := Integer(cbOutputSampleRate.Items.Objects[cbOutputSampleRate.ItemIndex]);
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.cbOutputsClick(Sender: TObject);
begin
  if (cbOutputs.Focused) then
  begin
    OutputNum := Integer(cbOutputs.Items.Objects[cbOutputs.ItemIndex]);
    OutputChannels[OutputNum] := Integer(cbOutputChannels.Items.Objects[cbOutputChannels.ItemIndex]);
  end;
end;

procedure TfrmAudioMixerPropEdit.chkbDontCorrectDelayClick(Sender: TObject);
begin
  if (chkbDontCorrectDelay.Focused) then
  begin
    DontCorrectDelay := chkbDontCorrectDelay.Checked;
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.chkbFillGapsClick(Sender: TObject);
begin
  if (chkbFillGaps.Focused) then
  begin
    FillGaps := chkbFillGaps.Checked;
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.chkbWaitAllEndofStreamClick(Sender: TObject);
begin
  if (chkbWaitAllEndofStream.Focused) then
  begin
    WaitAllEOS := chkbWaitAllEndofStream.Checked;
    PropertyPage.SetPageDirty;
  end;
end;

procedure TfrmAudioMixerPropEdit.acgMatrixCellValidate(Sender: TObject; ACol,
  ARow: Integer; var Value: string; var Valid: Boolean);
var
  DblValue: Double;
begin
  DblValue := StrToFloatDef(Value, 0.0);

  // Threahold
  if (ACol = 1) then
    Valid := (DblValue > 0.0) and (DblValue <= 1.0)
  else
    Valid := (DblValue >= 0.0) and (DblValue <= 1.0);

  if (Valid) then
    Value := FormatFloat('0.0#####', DblValue);
end;

procedure TfrmAudioMixerPropEdit.acgMatrixEditCellDone(Sender: TObject; ACol,
  ARow: Integer);
var
  DblValue: Double;

  HR: HResult;
  InCount: Integer;
  InChannels: Word;
  InputColIndex: Integer;
  I, J: Integer;
begin
  DblValue := StrToFloatDef(acgMatrix.Cells[ACol, ARow], 0);

  if (ACol = IDX_COL_TRESHOLD) then
  begin
    // Threshold
    if (FThreshold[FOutputNum, ARow - 2] <> DblValue) then
    begin
      FThreshold[FOutputNum, ARow - 2] := DblValue;
      PropertyPage.SetPageDirty;
    end;
  end
  else if (ACol = IDX_COL_RATIO) then
  begin
    // Ratio
    if (FRatio[FOutputNum, ARow - 2] <> DblValue) then
    begin
      FRatio[FOutputNum, ARow - 2] := DblValue;
      PropertyPage.SetPageDirty;
    end;
  end
  else if (ACol > IDX_COL_RATIO) then
  begin
    HR := FFilter.GetInputCount(InCount);
    if Failed(HR) then exit;

    InputColIndex := IDX_COL_INPUT;
    for I := 0 to InCount - 1 do
    begin
      HR := FFilter.GetInputChannels(I, InChannels);
      if Failed(HR) then exit;

      for J := 0 to InChannels - 1 do
      begin
        if (ACol <= InputColIndex) then
        begin
          if (FMatrix[I][FOutputNum, ARow - 2, J] <> DblValue) then
          begin
            FMatrix[I][FOutputNum, ARow - 2, J] := DblValue;
            PropertyPage.SetPageDirty;
          end;
          exit;
        end;
        Inc(InputColIndex);
      end;
    end;
  end;
end;

function TfrmAudioMixerPropEdit.DisplayOutput(APinNum: Integer): HRESULT;
begin
  // Output num
  cbOutputs.ItemIndex := cbOutputs.Items.IndexOfObject(TObject(APinNum));

  // Output channels
  cbOutputChannels.ItemIndex := cbOutputChannels.Items.IndexOfObject(TObject(FOutputChannels[APinNum]));

  // Output samples per sec
  cbOutputSampleRate.ItemIndex := cbOutputSampleRate.Items.IndexOfObject(TObject(FOutputSampleRate[APinNum]));

  // Output bits per sample
  cbOutputBits.ItemIndex := cbOutputBits.Items.IndexOfObject(TObject(FOutputBits[APinNum]));

  // Output header
  acgMatrix.Columns[IDX_COL_OUTCHANNELS].Rows[0] := Format('Out %d', [APinNum + 1]);
end;

function TfrmAudioMixerPropEdit.DisplayMatrix(APinNum: Integer): HRESULT;
var
  InChannels: Word;

//  OutChannels: Word;
//  OutThreshold, OutRatio: Double;

//  Matrix: TAudioSampleMatrix;

  ColCount: Integer;
  InputHeaderIndex: Integer;
  I, J, K: Integer;
begin
  if (FFilter = nil) then
  begin
    Result := E_FAIL;
    exit;
  end;

  acgMatrix.RowCount := FOutputChannels[APinNum] + 2;

  // Outpin channels header
  for I := 0 to FOutputChannels[APinNum] - 1 do
  begin
    acgMatrix.Columns[IDX_COL_OUTCHANNELS].Rows[I + 2] := Format('%d', [I + 1]);
  end;

  // Set Threshold, Ratio value
  for I := 0 to FOutputChannels[APinNum] - 1 do
  begin
    acgMatrix.Columns[IDX_COL_TRESHOLD].Rows[I + 2] := FormatFloat('0.0#####', FThreshold[APinNum, I]);
    acgMatrix.Columns[IDX_COL_RATIO].Rows[I + 2] := FormatFloat('0.0#####', FRatio[APinNum, I]);
  end;

  // Inputpin set value
  InputHeaderIndex := IDX_COL_INPUT;
  for I := 0 to FInputCount - 1 do
  begin
    Result := FFilter.GetInputChannels(I, InChannels);
    if Failed(Result) then exit;

    for J := 0 to InChannels - 1 do
    begin
      for K := 0 to FOutputChannels[APinNum] - 1 do
      begin
        acgMatrix.Columns[InputHeaderIndex + J].Rows[K + 2] := FormatFloat('0.0#####', FMatrix[I][APinNum, K, J]);
      end;
    end;

    Inc(InputHeaderIndex, InChannels);
  end;

  Result := S_OK;
end;

initialization
  TBCClassFactory.CreatePropertyPage(TfrmAudioMixerPropEdit, CLSID_AudioMixerPropertyPage);

end.
