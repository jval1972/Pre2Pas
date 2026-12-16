unit util;

interface

uses
  SysUtils, Classes, basetypes;

const
  NUMBERS: set of char = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  HEXNUMBERS: set of char = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A'..'F', 'a'..'f'];
  ALPHABETIC: set of char = ['A'..'Z', 'a'..'z'];
  ALPHABETIC_LO: set of char = ['a'..'z'];
  ALPHABETIC_HI: set of char = ['A'..'Z'];

function minI(a: int32_t; b: int32_t): int32_t;
function maxI(a: int32_t; b: int32_t): int32_t;

{ ---------- Pointer and memory helpers ---------- }

function ptrAdd(p: uint8_p; n: int32_t): uint8_p;

function memmove(const dst, src: Pointer; cnt: Integer): Pointer;

function memset(const dst: Pointer; const v: Integer; const cnt: Integer): Pointer;

procedure memcpy(const dst, src: Pointer; cnt: Integer);

function ifByte(cond: Boolean): Byte;

function fread_le16(fp: TStream): uint16_t;

function READ_BE_UINT32(p: uint8_p): uint32_t;

function READ_BE_UINT16(p: uint8_p): uint16_t;

function READ_LE_UINT16(p: uint8_p): uint16_t;

procedure WRITE_LE_UINT16(p: uint8_p; value: uint16_t);

function malloc(const size: Integer): Pointer;

function calloc(const nrecs, size: Integer): Pointer;

function RSHIFT16(Value: int16_t; Shift: Byte): int16_t;

function RSHIFT32(Value: int32_t; Shift: Byte): int32_t;

procedure WriteFile(const fn: string; const p: Pointer; const size: Integer);

function BaseDefault: string;

function pOp(const p: pointer; const offs: integer): pointer;

implementation

// Equivalent of string_lower: converts ASCII 'A'..'Z' to lowercase
function string_lower(const S: string): string;
begin
  Result := LowerCase(S);
end;

// Equivalent of string_upper: converts ASCII 'a'..'z' to uppercase
function string_upper(const S: string): string;
begin
  Result := UpperCase(S);
end;

// Opens a file in a case-insensitive manner.
// Returns nil if the file could not be opened.
function fopen_nocase(const path, filename: string): TFileStream;
var
  fullPath, candidate: string;
  transforms: array[0..1] of function(const S: string): string;
  i: int32_t;
begin
  Result := nil;
  fullPath := path + '/' + filename;

  if FileExists(fullPath) then
  begin
    Result := TFileStream.Create(fullPath, fmOpenRead or fmShareDenyNone);
    Exit;
  end;

  transforms[0] := @string_upper;
  transforms[1] := @string_lower;

  for i := 0 to High(transforms) do
  begin
    candidate := transforms[i](filename);
    if candidate <> filename then
    begin
      fullPath := path + '/' + candidate;
      if FileExists(fullPath) then
      begin
        Result := TFileStream.Create(fullPath, fmOpenRead or fmShareDenyNone);
        Exit;
      end;
    end;
  end;
end;

// Reads a 16-bit little-endian value from the stream.
function fread_le16(fp: TStream): uint16_t;
var
  lo, hi: Byte;
begin
  fp.ReadBuffer(lo, 1);
  fp.ReadBuffer(hi, 1);
  Result := uint16_t(lo or (hi shl 8));
end;

function minI(a: int32_t; b: int32_t): int32_t;
begin
  if a < b then Result := a else Result := b;
end;

function maxI(a: int32_t; b: int32_t): int32_t;
begin
  if a > b then Result := a else Result := b;
end;

{ ---------- Pointer and memory helpers ---------- }

function ptrAdd(p: uint8_p; n: int32_t): uint8_p;
begin
  Result := uint8_p(int32_t(p) + n);
end;

function memmove(const dst, src: Pointer; cnt: Integer): Pointer;
begin
  Move(src^, dst^, cnt);
  Result := dst;
end;

function memset(const dst: Pointer; const v: Integer; const cnt: Integer): Pointer;
begin
  FillChar(dst^, cnt, v);
  Result := dst;
end;

procedure memcpy(const dst, src: Pointer; cnt: Integer);
begin
  Move(src^, dst^, cnt);
end;

function ifByte(cond: Boolean): Byte;
begin
  if cond then
    Result := $FF
  else
    Result := 0;
end;

function READ_BE_UINT32(p: uint8_p): uint32_t;
begin
  Result := (uint32_t(uint8_pa(p)^[0]) shl 24) or
            (uint32_t(uint8_pa(p)^[1]) shl 16) or
            (uint32_t(uint8_pa(p)^[2]) shl 8) or
            uint32_t(uint8_pa(p)^[3]);
end;

function READ_BE_UINT16(p: uint8_p): uint16_t;
begin
  Result := uint16_t((uint16_t(uint8_pa(p)^[0]) shl 8) or uint16_t(uint8_pa(p)^[1]));
end;

function READ_LE_UINT16(p: uint8_p): uint16_t;
begin
  Result := uint16_t(uint16_t(uint8_pa(p)^[0]) or (uint16_t(uint8_pa(p)^[1]) shl 8));
end;

procedure WRITE_LE_UINT16(p: uint8_p; value: uint16_t);
begin
  uint8_pa(p)^[0] := value and $FF;
  uint8_pa(p)^[1] := value shr 8;
end;

function malloc(const size: Integer): Pointer;
begin
  if size = 0 then
    result := nil
  else
    GetMem(result, size);
end;

function calloc(const nrecs, size: Integer): Pointer;
begin
  Result := malloc(nrecs * size);
end;

function RSHIFT16(Value: int16_t; Shift: Byte): int16_t;
begin
  Shift := Shift and 15;
  if Value < 0 then
    Result := not ((not Value) shr Shift)
  else
    Result := Value shr Shift;
end;

function RSHIFT32(Value: int32_t; Shift: Byte): int32_t;
{$IFDEF CPUX86}
asm
  // Value is in EAX, Shift is in DL
  mov cl, dl
  sar eax, cl
  // Result is returned in EAX
end;
{$ELSE}
{$IFDEF CPUX64}
asm
  // Value is in ECX, Shift is in DL
  mov eax, ecx
  mov cl, dl
  sar eax, cl
  // Result is returned in EAX
end;
{$ELSE}
// Pure Pascal fallback for non-x86 platforms (e.g., ARM)
begin
  Shift := Shift and 31;
  if Value < 0 then
    Result := not ((not Value) shr Shift)
  else
    Result := Value shr Shift;
end;
{$ENDIF}
{$ENDIF}

procedure WriteFile(const fn: string; const p: Pointer; const size: Integer);
var
  f: TFileStream;
begin
  f := TFileStream.Create(fn, fmCreate);
  try
    f.Write(p^, size);
  finally
    f.Free;
  end;
end;

function BaseDefault: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
end;

function pOp(const p: pointer; const offs: integer): pointer;
begin
  result := pointer(CPOINTER(p) + offs);
end;

end.
