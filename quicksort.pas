unit quicksort;

interface

uses
  basetypes;

type
  comparefunc_t = function(a, b: Pointer): Integer;

procedure myqsort(baseP: Pointer; nElem: CPOINTER; sz: CPOINTER; compar: comparefunc_t);

implementation

var
  Fmycmp: comparefunc_t;
  qsSize: Cardinal;

function Adv(p: PByte; n: CPOINTER): PByte;
begin
  Result := PByte(CPOINTER(p) + n);
end;

function Sub(p: PByte; n: CPOINTER): PByte;
begin
  Result := PByte(CPOINTER(p) - n);
end;

procedure Exchange(leftP, rightP: PByte);
var
  i: Cardinal;
  c: Byte;
  lp, rp: PByte;
begin
  lp := leftP;
  rp := rightP;
  for i := 0 to qsSize - 1 do
  begin
    c := rp^;
    rp^ := lp^;
    lp^ := c;
    rp := Adv(rp, 1);
    lp := Adv(lp, 1);
  end;
end;

procedure myqSortHelper(pivotP: PByte; nElem: CPOINTER);
var
  leftP, rightP, pivotEnd, pivotTemp, leftTemp: PByte;
  lNum: Cardinal;
  retval: Integer;
label
  tailRecursion, qBreak;
begin
tailRecursion:
  if nElem <= 2 then
  begin
    if nElem = 2 then
    begin
      rightP := Adv(pivotP, qsSize);
      if Fmycmp(pivotP, rightP) > 0 then
        Exchange(pivotP, rightP);
    end;
    Exit;
  end;

  rightP := Adv(pivotP, (nElem - 1) * qsSize);
  leftP := Adv(pivotP, (nElem shr 1) * qsSize);

  if Fmycmp(leftP, rightP) > 0 then
    Exchange(leftP, rightP);
  if Fmycmp(leftP, pivotP) > 0 then
    Exchange(leftP, pivotP)
  else if Fmycmp(pivotP, rightP) > 0 then
    Exchange(pivotP, rightP);

  if nElem = 3 then
  begin
    Exchange(pivotP, leftP);
    Exit;
  end;

  leftP := Adv(pivotP, qsSize);
  pivotEnd := leftP;

  repeat
    while True do
    begin
      retval := Fmycmp(leftP, pivotP);
      if retval > 0 then
        Break;
      if retval = 0 then
      begin
        Exchange(leftP, pivotEnd);
        pivotEnd := Adv(pivotEnd, qsSize);
      end;
      if CPOINTER(leftP) < CPOINTER(rightP) then
        leftP := Adv(leftP, qsSize)
      else
        goto qBreak;
    end;

    while CPOINTER(leftP) < CPOINTER(rightP) do
    begin
      retval := Fmycmp(pivotP, rightP);
      if retval < 0 then
        rightP := Sub(rightP, qsSize)
      else
      begin
        Exchange(leftP, rightP);
        if retval <> 0 then
        begin
          leftP := Adv(leftP, qsSize);
          rightP := Sub(rightP, qsSize);
        end;
        Break;
      end;
    end;
  until not (CPOINTER(leftP) < CPOINTER(rightP));

qBreak:

  if Fmycmp(leftP, pivotP) <= 0 then
    leftP := Adv(leftP, qsSize);

  leftTemp := Sub(leftP, qsSize);

  pivotTemp := pivotP;

  while (CPOINTER(pivotTemp) < CPOINTER(pivotEnd)) and
        (CPOINTER(leftTemp) >= CPOINTER(pivotEnd)) do
  begin
    Exchange(pivotTemp, leftTemp);
    pivotTemp := Adv(pivotTemp, qsSize);
    leftTemp := Sub(leftTemp, qsSize);
  end;

  lNum := (CPOINTER(leftP) - CPOINTER(pivotEnd)) div qsSize;
  nElem := ((nElem * qsSize + CPOINTER(pivotP)) - CPOINTER(leftP)) div qsSize;

  if nElem < lNum then
  begin
    myqSortHelper(leftP, nElem);
    nElem := lNum;
  end
  else
  begin
    myqSortHelper(pivotP, lNum);
    pivotP := leftP;
  end;

  goto tailRecursion;
end;

procedure myqsort(baseP: Pointer; nElem: CPOINTER; sz: CPOINTER; compar: comparefunc_t);
begin
  qsSize := sz;
  if qsSize = 0 then
    Exit;

  if nElem <= 1 then
    Exit;
    
  Fmycmp := compar;

  myqSortHelper(PByte(baseP), nElem);
end;

end.
