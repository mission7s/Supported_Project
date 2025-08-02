unit UnitGridTest;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.Grids, AdvObj, BaseGrid, AdvGrid,
  AdvCGrid;

const
  DEFAULT_ROWHEIGHT = 20;
  DEFAULT_COLWIDTH  = 58;
  DEFAULT_OUTWIDTH  = 42;

  IDX_COL_OUTCHANNELS = 0;
  IDX_COL_RANGECOMP = 1;
  IDX_COL_TRESHOLD = 1;
  IDX_COL_RATIO = 2;
  IDX_COL_INPUT = 3;

type
  TForm4 = class(TForm)
    AdvColumnGrid1: TAdvColumnGrid;
    procedure FormCreate(Sender: TObject);
    procedure AdvColumnGrid1CellsChanged(Sender: TObject; R: TRect);
    procedure AdvColumnGrid1EditChange(Sender: TObject; ACol, ARow: Integer;
      Value: string);
    procedure AdvColumnGrid1EditCellDone(Sender: TObject; ACol, ARow: Integer);
    procedure AdvColumnGrid1EditingDone(Sender: TObject);
  private
    { Private declarations }
    FInpinCount: Integer;
    FInpinChannels: Integer;
    FOutpinChannels: Integer;

    procedure InitGrid(AOutPin: Integer);
  public
    { Public declarations }
  end;

var
  Form4: TForm4;

implementation

{$R *.dfm}

procedure TForm4.AdvColumnGrid1CellsChanged(Sender: TObject; R: TRect);
var
  Value: Double;
begin
exit;
  with AdvColumnGrid1 do
  begin
    Value := StrToFloatDef(Cells[Col, Row], 0);

    if (Col = IDX_COL_TRESHOLD) then
    begin
      if (Value <= 0.0) or (Value > 1.0) then Value := 1.0;
    end
    else if (Col = IDX_COL_RATIO) then
    begin
      if (Value <= 0.0) then Value := 0.0
      else if (Value > 1.0) then  Value := 1.0;
    end
    else if (Col >= IDX_COL_INPUT) then
    begin
      if (Value <= 0.0) then Value := 0.0
      else if (Value > 10000.0) then  Value := 10000.0;
    end;

    Cells[Col, Row] := Format('%g', [Value]);
  end;
end;

procedure TForm4.AdvColumnGrid1EditCellDone(Sender: TObject; ACol,
  ARow: Integer);
var
  MatrixValue: Double;
begin
exit;
  if (ACol < 1) then exit;
  if (ARow < 2) then exit;

  MatrixValue := StrToFloatDef(AdvColumnGrid1.Cells[ACol, ARow], 0);

  if (ACol = IDX_COL_TRESHOLD) then
  begin
    if (MatrixValue <= 0.0) or (MatrixValue > 1.0) then MatrixValue := 1.0;
  end
  else if (ACol = IDX_COL_RATIO) then
  begin
    if (MatrixValue <= 0.0) then MatrixValue := 0.0
    else if (MatrixValue > 1.0) then  MatrixValue := 1.0;
  end
  else if (ACol >= IDX_COL_INPUT) then
  begin
    if (MatrixValue <= 0.0) then MatrixValue := 0.0
    else if (MatrixValue > 10000.0) then  MatrixValue := 10000.0;
  end;

  AdvColumnGrid1.Cells[ACol, ARow] := Format('%g', [MatrixValue]);
end;

procedure TForm4.AdvColumnGrid1EditChange(Sender: TObject; ACol, ARow: Integer;
  Value: string);
var
  MatrixValue: Double;
begin
exit;
  if (ACol < 1) then exit;
  if (ARow < 3) then exit;
  
  MatrixValue := StrToFloatDef(Value, 0);

  if (ACol = IDX_COL_TRESHOLD) then
  begin
    if (MatrixValue <= 0.0) or (MatrixValue > 1.0) then MatrixValue := 1.0;
  end
  else if (ACol = IDX_COL_RATIO) then
  begin
    if (MatrixValue <= 0.0) then MatrixValue := 0.0
    else if (MatrixValue > 1.0) then  MatrixValue := 1.0;
  end
  else if (ACol >= IDX_COL_INPUT) then
  begin
    if (MatrixValue <= 0.0) then MatrixValue := 0.0
    else if (MatrixValue > 10000.0) then  MatrixValue := 10000.0;
  end;

  Value := Format('%g', [MatrixValue]);
end;

procedure TForm4.AdvColumnGrid1EditingDone(Sender: TObject);
var
  MatrixValue: Double;
begin
exit;
  with AdvColumnGrid1 do
  begin
    if (Col < 1) then exit;
    if (Row < 2) then exit;

    MatrixValue := StrToFloatDef(AdvColumnGrid1.Cells[Col, Row], 0);

    if (Col = IDX_COL_TRESHOLD) then
    begin
      if (MatrixValue <= 0.0) or (MatrixValue > 1.0) then MatrixValue := 1.0;
    end
    else if (Col = IDX_COL_RATIO) then
    begin
      if (MatrixValue <= 0.0) then MatrixValue := 0.0
      else if (MatrixValue > 1.0) then  MatrixValue := 1.0;
    end
    else if (Col >= IDX_COL_INPUT) then
    begin
      if (MatrixValue <= 0.0) then MatrixValue := 0.0
      else if (MatrixValue > 10000.0) then  MatrixValue := 10000.0;
    end;

    Cells[Col, Row] := Format('%g', [MatrixValue]);
  end;
end;

procedure TForm4.FormCreate(Sender: TObject);
begin
  FInpinCount := 3;
  FInpinChannels := 2;

  FOutpinChannels := 8;

  InitGrid(0);
end;

procedure TForm4.InitGrid(AOutPin: Integer);
var
  I, J, K: Integer;
  InputHeaderIndex: Integer;
begin
  AdvColumnGrid1.DefaultRowHeight := DEFAULT_ROWHEIGHT;
  AdvColumnGrid1.DefaultColWidth  := DEFAULT_COLWIDTH;

  AdvColumnGrid1.ColCount := FInpinCount * FInpinChannels + 3;
  for I := 0 to AdvColumnGrid1.ColCount - 1 do
  begin
    if (I = 0) then AdvColumnGrid1.Columns[I].Width := DEFAULT_OUTWIDTH
    else AdvColumnGrid1.Columns[I].Width := DEFAULT_COLWIDTH;

    AdvColumnGrid1.Columns[I].Alignment := taCenter;
    AdvColumnGrid1.Columns[I].HeaderAlignment := taCenter;
    AdvColumnGrid1.Columns[I].Editor := edFloat;
    AdvColumnGrid1.Columns[I].EditLength := 8;
  end;

  AdvColumnGrid1.RowCount := FOutpinChannels + 2;

  AdvColumnGrid1.FixedCols := 1;
  AdvColumnGrid1.FixedRows := 2;


  // Outpin header merge
  AdvColumnGrid1.MergeCells(IDX_COL_OUTCHANNELS, 0, 1, 2);

  // Outpin header
  AdvColumnGrid1.Columns[IDX_COL_OUTCHANNELS].Rows[0] := Format('Out %d', [AOutpin + 1]);

  // Outpin channels header
  for I := 0 to FOutpinChannels - 1 do
  begin
    AdvColumnGrid1.Columns[IDX_COL_OUTCHANNELS].Rows[I + 2] := Format('%d', [I + 1]);
  end;

  // Range compression header merge
  AdvColumnGrid1.MergeCells(IDX_COL_RANGECOMP, 0, 2, 1);

  // Threshold header
  AdvColumnGrid1.Columns[IDX_COL_TRESHOLD].Rows[1] := 'Threshold';

  // Ratio header
  AdvColumnGrid1.Columns[IDX_COL_RATIO].Rows[1] := 'Ratio';

  // Set Threshold, Ratio value
  for I := 0 to FOutpinChannels - 1 do
  begin
    AdvColumnGrid1.Columns[IDX_COL_TRESHOLD].Rows[I + 2] := Format('%g', [1.0]);
    AdvColumnGrid1.Columns[IDX_COL_RATIO].Rows[I + 2] := Format('%g', [0.011111]);
  end;

  // Inputpin header merge, set header, set value
  InputHeaderIndex := IDX_COL_INPUT;
  for I := 0 to FInpinCount - 1 do
  begin
    AdvColumnGrid1.MergeCells(InputHeaderIndex, 0, FInpinChannels, 1);
    AdvColumnGrid1.Columns[InputHeaderIndex].Rows[0] := Format('In %d', [I + 1]);

    for J := 0 to FInpinChannels - 1 do
    begin
      AdvColumnGrid1.Columns[InputHeaderIndex + J].Rows[1] := Format('%d', [J + 1]);
      for K := 0 to FOutpinChannels - 1 do
      begin
        AdvColumnGrid1.Columns[InputHeaderIndex + J].Rows[K + 2] := Format('%g', [0.022222]);
      end;
    end;

    Inc(InputHeaderIndex, FInpinChannels);
  end;
end;

end.
