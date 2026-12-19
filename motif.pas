unit motif;

interface

uses
  basetypes;

procedure motif_init(const inbuf: uint8_pa; const strength: uint8_t);

procedure motif_done;

function motif_data: uint8_pa;

implementation

uses
  gamedefs,
  staticres,
  util,
  timer;

var
  indata, outdata: uint8_pa;
  motif_tic: Integer;
  motif_strength: uint8_t;
  ev_motif: LongWord;

procedure motif_transform(const tic: Integer; const strength: uint8_t; const inbuf, outbuf: uint8_pa);
const
  W_MUL = 3;
  H_MUL = 2;
var
  l: uint8_pa;
  x, y: Integer;
  x_add: Integer;
  newx, newy: Integer;
begin
  for y := 0 to ORIG_H - 1 do
  begin
    l := @outbuf[y * ORIG_W];
    x_add := (strength * (motif_cos_tbl[(W_MUL * (y + tic)) mod MOTIF_COS_SIZE] - 128)) div 256;
    for x := 0 to ORIG_W - 1 do
    begin
      newx := x + x_add;
      if newx < 0 then
        newx := newx + ORIG_W
      else if newx >= ORIG_W then
        newx := newx - ORIG_W;
      newy := y + (strength * (motif_cos_tbl[(H_MUL * (x + tic)) mod MOTIF_COS_SIZE] - 128)) div 256;
      if newy < 0 then
        newy := newy + ORIG_H
      else if newy >= ORIG_H then
        newy := newy - ORIG_H;
      l[x] := inbuf[newy * ORIG_W + newx];
    end;
  end;
end;

procedure motif_update;
begin
  Inc(motif_tic);
  motif_transform(motif_tic, motif_strength, indata, outdata);
end;

procedure motif_init(const inbuf: uint8_pa; const strength: uint8_t);
begin
  motif_tic := 0;
  motif_strength := strength;
  indata := inbuf;
  outdata := malloc(ORIG_W * ORIG_H);
  motif_update; // Initial tic
  ev_motif := pStartTimer(motif_update, 16);
end;

function motif_data: uint8_pa;
begin
  Result := outdata;
end;

procedure motif_done;
begin
  pStopTimer(ev_motif);
  FreeMem(outdata);
end;

end.
