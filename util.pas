unit util;

interface

uses
  SysUtils, Classes, basetypes;

const
  DBG_GAME = 1;
  DBG_FILEIO = 1 shl 1;
  DBG_RESOURCE = 1 shl 2;
  DBG_MIXER = 1 shl 3;
  DBG_SYSTEM = 1 shl 4;
  DBG_UNPACK = 1 shl 5;
  DBG_SCREEN = 1 shl 6;
  DBG_SOUND = 1 shl 7;

var
  g_debug_mask: int32_t = 0;

function minI(a: int32_t; b: int32_t): int32_t;
function maxI(a: int32_t; b: int32_t): int32_t;

{ ---------- pointer and memory helpers ---------- }

function ptrAdd(p: PByte; n: int32_t): PByte;

procedure memMove(src: PByte; dst: PByte; n: int32_t);

function ifByte(cond: Boolean): Byte;

function READ_BE_UINT32(p: PByte): LongWord;

function READ_BE_UINT16(p: PByte): Word;

function READ_LE_UINT16(p: PByte): Word;

procedure WRITE_LE_UINT16(p: PByte; value: Word);

procedure print_debug(debug_channel: int32_t; const msg: string;
  const args: array of const);

procedure print_warning(const msg: string; const args: array of const);

procedure print_error(const msg: string; const args: array of const);

procedure print_info(const msg: string; const args: array of const);

implementation

// Placeholder for the g_sys.print_log callback from the original C code.
// Replace with the actual logging implementation.
procedure g_sys_print_log(var F: Text; const Msg: string);
begin
  // Intentionally empty: original logging hook not provided.
end;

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

procedure print_debug(debug_channel: int32_t; const msg: string;
  const args: array of const);
var
  buf: string;
begin
  if (g_debug_mask and debug_channel) <> 0 then
  begin
    buf := Format(msg, args);
    WriteLn(Output, buf);
    g_sys_print_log(Output, buf);
  end;
end;

procedure print_warning(const msg: string; const args: array of const);
var
  buf: string;
begin
  buf := Format(msg, args);
  WriteLn(ErrOutput, 'WARNING: ', buf);
  g_sys_print_log(ErrOutput, buf);
end;

procedure print_error(const msg: string; const args: array of const);
var
  buf: string;
begin
  buf := Format(msg, args);
  WriteLn(ErrOutput, 'ERROR: ', buf, '!');
  g_sys_print_log(ErrOutput, buf);
  Halt(255);
end;

procedure print_info(const msg: string; const args: array of const);
var
  buf: string;
begin
  buf := Format(msg, args);
  WriteLn(Output, buf);
  g_sys_print_log(Output, buf);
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
function fread_le16(fp: TStream): Word;
var
  lo, hi: Byte;
begin
  fp.ReadBuffer(lo, 1);
  fp.ReadBuffer(hi, 1);
  Result := Word(lo or (hi shl 8));
end;

function minI(a: int32_t; b: int32_t): int32_t;
begin
  if a < b then Result := a else Result := b;
end;

function maxI(a: int32_t; b: int32_t): int32_t;
begin
  if a > b then Result := a else Result := b;
end;

{ ---------- pointer and memory helpers ---------- }

function ptrAdd(p: PByte; n: int32_t): PByte;
begin
  Result := PByte(int32_t(p) + n);
end;

procedure memMove(src: PByte; dst: PByte; n: int32_t);
begin
  Move(src^, dst^, n);
end;

function ifByte(cond: Boolean): Byte;
begin
  if cond then
    Result := $FF
  else
    Result := 0;
end;

function READ_BE_UINT32(p: PByte): LongWord;
begin
  Result := (LongWord(uint8_pa(p)^[0]) shl 24) or
            (LongWord(uint8_pa(p)^[1]) shl 16) or
            (LongWord(uint8_pa(p)^[2]) shl 8) or
            LongWord(uint8_pa(p)^[3]);
end;

function READ_BE_UINT16(p: PByte): Word;
begin
  Result := Word((Word(uint8_pa(p)^[0]) shl 8) or Word(uint8_pa(p)^[1]));
end;

function READ_LE_UINT16(p: PByte): Word;
begin
  Result := Word(Word(uint8_pa(p)^[0]) or (Word(uint8_pa(p)^[1]) shl 8));
end;

procedure WRITE_LE_UINT16(p: PByte; value: Word);
begin
  uint8_pa(p)^[0] := value and $FF;
  uint8_pa(p)^[1] := value shr 8;
end;

end.
