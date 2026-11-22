unit unpacklib;

interface

uses
  Classes,
  basetypes;

function unpack(const inp: TStream; var uncompressed_size: Integer): uint8_pa;

implementation

uses
  io,
  util;
  
type
  unpack_eat_t = packed record
    fp: TStream;
    len: uint8_t;
    bits: uint16_t;
    dst: uint8_pa;
  end;
  unpack_eat_p = ^unpack_eat_t;

function next_bit(const u: unpack_eat_p): Integer;
begin
  Result := Ord((u.bits and (1 shl (16 - u.len))) <> 0);
  Dec(u.len);
  if u.len = 0 then
  begin
    u.bits := fread_le16(u.fp);
    u.len := 16;
  end;
end;

function zero_bits(const u: unpack_eat_p; const count: Integer): Integer;
begin
  Result := 0;
  while Result < count do
  begin
    if next_bit(u) <> 0 then
      Exit;
    Inc(Result);
  end;
end;

function get_bits(const u: unpack_eat_p; const count: Integer): uint8_t;
var
  i: Integer;
begin
  assert(count < 8);
  Result := 0;
  for i := 0 to count - 1 do
    Result := (Result shl 1) or next_bit(u);
end;

procedure copy_reference(const u: unpack_eat_p; const count: Integer; const offset_hi, offset_lo: Integer);
var
  i: Integer;
  offset: int16_t;
  v: uint8_t;
begin
  offset := offset_hi * 256 + offset_lo;
  for i := 0 to count - 1 do
  begin
    v := u.dst[offset];
    u.dst[0] := v;
    u.dst := @u.dst[1];
  end;
end;

function unpack_eat(const inp: TStream; const u: unpack_eat_p): Integer;
const
  H_SIZE = 17;
var
  buffer: packed array[0..H_SIZE - 1] of uint8_t;
  header_size, output_size: Integer;
  crc: uint16_t;
  output_buffer: uint8_pa;
  i, b, n:Integer;
  offset_lo, offset_hi: Integer;
  b8: uint8_t;
begin
  header_size := inp.Read(buffer, H_SIZE);
  if (header_size <> H_SIZE) or (READ_LE_UINT16(@buffer[4]) <> $899D) or (READ_LE_UINT16(@buffer[6]) <> $6C64) then
  begin
    print_error('Unexpected signature for .eat file', []);
    Result := 0;
    Exit;
  end;

  crc := READ_LE_UINT16(@buffer[12]);
  output_size := (buffer[14] shl 14) + READ_LE_UINT16(@buffer[15]);
  print_debug(DBG_UNPACK, 'uncompressed size %d crc $%04x', [output_size, crc]);

  output_buffer := malloc(output_size);
  if output_buffer = nil then
  begin
    print_error('Failed to allocate EAT unpack buffer, %d bytes', [output_size]);
    Result := 0;
    Exit;
  end;

  u.fp := inp;
  u.dst := output_buffer;
  u.len := 16;
  u.bits := fread_le16(u.fp);
  while true do
  begin
    while next_bit(u) <> 0 do
    begin
      inp.Read(u.dst[0], 1);
      u.dst := @u.dst[1];
    end;

    b := next_bit(u);
    inp.Read(b8, 1);
    offset_lo := b8;
    if b <> 0 then
    begin
      offset_hi := $FE or next_bit(u);
      if next_bit(u) = 0 then
      begin
        i := 1;
        while (i < 4) and (next_bit(u) = 0) do
        begin
          offset_hi := (offset_hi shl 1) or next_bit(u);
          Inc(i);
        end;
        offset_hi := offset_hi - (1 shl i);
      end;
      n := zero_bits(u, 4);
      if n <> 4 then
        copy_reference(u, n + 3, offset_hi, offset_lo)
      else if next_bit(u) <> 0 then
        copy_reference(u, next_bit(u) + 7, offset_hi, offset_lo)
      else if next_bit(u) = 0 then
        copy_reference(u, get_bits(u, 3) + 9, offset_hi, offset_lo)
      else
      begin
        inp.Read(b8, 1);
        copy_reference(u, b8 + 17, offset_hi, offset_lo);
      end;
    end
    else
    begin
      if next_bit(u) <> 0 then
      begin
        offset_hi := $F8 or get_bits(u, 3) - 1;
        copy_reference(u, 2, offset_hi, offset_lo);
      end
      else if offset_lo = $FF then
        Break
      else
        copy_reference(u, 2, $FF, offset_lo);
    end;
  end;
  assert(CPOINTER(u.dst) - CPOINTER(output_buffer) = output_size);
  u.dst := output_buffer;
  Result := output_size;
end;

type
  unpack_sqz_t = packed record
    top_code: uint16_t;
    code_size: uint8_t;
    new_codes: uint16_t;
    dst: uint8_pa;
    bits_left: Integer;
    current_bits: uint32_t;
    last_code: uint8_t;
    previous_code: uint16_t;
    prefix: array[0..$1000 - 1] of uint16_t;
    str: array[0..$1000 - 1] of uint8_t;
    stack: array[0..$1000 - 1] of uint8_t;
  end;
  unpack_sqz_p = ^unpack_sqz_t;

const
  SQZ_CODE_WIDTH = 9;
  SQZ_CODE_BASE = 1 shl (SQZ_CODE_WIDTH - 1);

  SQZ_CLEAR_CODE = SQZ_CODE_BASE;
  SQZ_END_CODE = SQZ_CODE_BASE + 1;
  SQZ_NEW_CODES = SQZ_CODE_BASE + 2;

var
  unsqz: unpack_sqz_t;

function unpack_sqz_get_bits(const inp: TStream; const u: unpack_sqz_p; const count: Integer): uint16_t;
var
  b: uint8_t;
begin
  u.current_bits := u.current_bits shl 8;
  inp.Read(b, 1);
  u.current_bits := u.current_bits or b;
  u.bits_left := u.bits_left + 8;
  if u.bits_left < count then
  begin
    u.current_bits := u.current_bits shl 8;
    inp.Read(b, 1);
    u.current_bits := u.current_bits or b;
    u.bits_left := u.bits_left + 8;
  end;
  Result := u.current_bits shr (u.bits_left - count);
  u.bits_left := u.bits_left - count;
  u.current_bits := u.current_bits and ((1 shl u.bits_left) - 1);
end;

function unpack_sqz_get_code(const inp: TStream; const u: unpack_sqz_p): uint16_t;
begin
  if (u.top_code = u.new_codes) and (u.code_size <> 12) then
  begin
    Inc(u.code_size);
    u.top_code := u.top_code shl 1;
  end;
  Result := unpack_sqz_get_bits(inp, u, u.code_size);
end;

function unpack_sqz_clear_code(const inp: TStream; const u: unpack_sqz_p): uint16_t;
begin
  u.top_code := 1 shl SQZ_CODE_WIDTH;
  u.code_size := SQZ_CODE_WIDTH;
  u.new_codes := SQZ_NEW_CODES;
  Result := unpack_sqz_get_code(inp, u);
  if Result <> SQZ_END_CODE then
  begin
    u.previous_code := Result;
    u.last_code := Result and 255;
    u.dst[0] := Result and 255;
    u.dst := @u.dst[1];
  end;
end;

function unpack_sqz(const inp: TStream; const u: unpack_sqz_p): Integer;
var
  buf: packed array[0..3] of uint8_t;
  output_size: Integer;
  output_buffer: uint8_pa;
  code, current_code: uint16_t;
  sp: uint8_pa;
  idx: Integer;
  index: uint16_t;  
begin
  inp.Read(buf, SizeOf(buf));
  assert(buf[1] and $F0 = $10);

  output_size := ((buf[0] and 15) shl 16) or READ_LE_UINT16(@buf[2]);
  print_debug(DBG_UNPACK, 'SQZ uncompressed size %d', [output_size]);

  output_buffer := malloc(output_size);
  if output_buffer = nil then
  begin
    print_error('Failed to allocate SQZ unpack buffer, %d bytes', [output_size]);
    Result := 0;
    Exit;
  end;

  u.dst := output_buffer;
  code := unpack_sqz_clear_code(inp, u);
  assert(code <> SQZ_END_CODE);
  while true do
  begin
    code := unpack_sqz_get_code(inp, u);
    if code = SQZ_END_CODE then
    begin
      print_debug(DBG_UNPACK, 'lzw end code', []);
      Break;
    end
    else if code = SQZ_CLEAR_CODE then
    begin
      print_debug(DBG_UNPACK, 'lzw clear code', []);
      unpack_sqz_clear_code(inp, u);
      Continue;
    end;

    current_code := code;
    sp := @u.stack[0];
    if u.new_codes <= code then
    begin
      sp[0] := u.last_code;
      sp := @sp[1];
      code := u.previous_code;
    end;

    while code >= SQZ_CODE_BASE do
    begin
      sp[0] := u.str[code];
      sp := @sp[1];
      code := u.prefix[code];
    end;

    u.last_code := code and 255;
    sp[0] := code and 255;
    sp := @sp[1];
    idx := -1;
    repeat
      sp := @sp[idx];
      u.dst[0] := sp[0];
      u.dst := @u.dst[1];
    until CPOINTER(sp) = CPOINTER(@u.stack[0]);

    index := u.new_codes;
    if index < $1000 then
    begin
      u.str[index] := u.last_code;
      u.prefix[index] := u.previous_code;
      Inc(u.new_codes);
    end;
    u.previous_code := current_code;
  end;

  Result := CPOINTER(u.dst) - CPOINTER(output_buffer);
  print_debug(DBG_UNPACK, 'lzw output size %d (expected %d)', [Result, output_size]);
  assert(Result = output_size);
  u.dst := output_buffer;
end;

type
  unpack_sqv_t = packed record
    dict_buf: packed array[0..$200 * 2 - 1] of uint8_t;
    rd: packed array[0..$1000 - 1] of uint8_t;
    dst: uint8_pa;
  end;
  unpack_sqv_p = ^unpack_sqv_t;

var
  unsqv: unpack_sqv_t;

function unpack_sqv(const inp: TStream; const u: unpack_sqv_p): Integer;
var
  uncompressed_size, dict_len: Integer;
  output_buffer, dst: uint8_pa;
  src: uint8_pa;
  bits_count: Integer;
  bytes_count: Integer;
  state: Integer;
  count: Integer;
  code, prev: uint8_t;
  bits, v: uint16_t;
  carry: Boolean;
begin
  inp.Read(u.rd, 6);

  uncompressed_size := (READ_LE_UINT16(@u.rd[0]) shl 16) + READ_LE_UINT16(@u.rd[2]);
  dict_len := READ_LE_UINT16(@u.rd[4]);
  print_debug(DBG_UNPACK, 'SQV uncompressed size %d dict_len %d', [uncompressed_size, dict_len]);
  assert(dict_len <= $400);

  inp.Read(u.dict_buf, dict_len);

  output_buffer := malloc(uncompressed_size);
  if output_buffer = nil then
  begin
    print_error('Failed to allocate SQV unpack buffer, %d bytes', [uncompressed_size]);
    Result := 0;
    Exit;
  end;

  dst := output_buffer;
  src := @u.rd[0];
  bits_count := 1;
  bytes_count := 2;
  state := 0;
  count := 0;
  prev := 0;
  bits := 0;
  v := 0;

  while CPOINTER(dst) - CPOINTER(output_buffer) < uncompressed_size do
  begin
    Dec(bits_count);  
    if bits_count = 0 then
    begin
      bytes_count := bytes_count - 2;
      if bytes_count = 0 then
      begin
        bytes_count := inp.Read(u.rd, $1000);
        if bytes_count = 0 then
          Break;

        bytes_count := bytes_count + (bytes_count and 1);
        src := @u.rd[0];
      end;
      bits := READ_BE_UINT16(@src[0]);
      src := @src[2];
      bits_count := 16;
    end;
    carry := bits and $8000 <> 0;
    bits := bits shl 1;
    if carry then
      v := v + 2;
    assert(v and 1 = 0);
    assert(v < dict_len);
    v := READ_LE_UINT16(@u.dict_buf[v]);
    if v and $8000 = 0 then
      Continue;

    v := v and not $8000;
    case state of
      0:
        begin
          code := v and 255;
          if v shr 8 <> 0 then
          begin
            case code of
              0: state := 1;
              1: state := 2;
            else
              memset(dst, prev, code);
              dst := @dst[code];
            end;
          end
          else
          begin
            prev := code;
            dst[0] := code;
            dst := @dst[1];
          end;
        end;
      1:
        begin
          memset(dst, prev, v);
          dst := @dst[v];
          state := 0;
        end;
      2:
        begin
          count := (v and 255) shl 8;
          state := 3;
        end;
      3:
        begin
          count := count or (v and 255);
          memset(dst, prev, count);
          dst := @dst[count];
          state := 0;
        end;
    end;
    v := 0;
  end;
  assert(CPOINTER(dst) - CPOINTER(output_buffer) = uncompressed_size);
  u.dst := output_buffer;
  Result := uncompressed_size;
end;


function unpack(const inp: TStream; var uncompressed_size: Integer): uint8_pa;
var
  uneat: unpack_eat_t;
  sig: uint16_t;
begin
  sig := fread_le16(inp);
  inp.Position := 0;
  if sig = $4CB4 then
  begin
    memset(@uneat, 0, SizeOf(uneat));
    uncompressed_size := unpack_eat(inp, @uneat);
    Result := uneat.dst;
    Exit;
  end
  else if sig shr 8 = $10 then
  begin
    memset(@unsqz, 0, SizeOf(unsqz));
    uncompressed_size := unpack_sqz(inp, @unsqz);
    Result := unsqz.dst;
    Exit;
  end
  else
  begin
    memset(@unsqv, 0, SizeOf(unsqv));
    uncompressed_size := unpack_sqv(inp, @unsqv);
    Result := unsqv.dst;
    Exit;
  end;

  uncompressed_size := 0;
  Result := nil;
end;

end.
