unit resources;

interface

uses
  basetypes;

const
  MAX_LEVEL_GATES     = 20;
  MAX_LEVEL_COLUMNS   = 15;
  MAX_LEVEL_BONUSES   = 80;
  MAX_LEVEL_ITEMS     = 70;
  MAX_LEVEL_PLATFORMS = 16;
  MAX_LEVEL_MONSTERS  = 150;

const
  BACKGROUND_SIZE = 320 * 200;

type
  level_gate_t = packed record
    enter_pos: uint16_t;
    tilemap_pos: uint16_t;
    dst_pos: uint16_t;
    scroll_flag: Byte;
  end;
  level_gate_p = ^level_gate_t;

  level_column_t = packed record
    tilemap_pos: uint16_t;
    W      : Byte;
    H      : Byte;
    trigger_pos: uint16_t;
    tiles_offset_buf: uint16_t;
    y_target: Byte;
    unk9   : Byte;
  end;
  level_column_p = ^level_column_t;

  level_bonus_t = packed record
    tile_num0: Byte;
    tile_num1: Byte;
    Count: Byte;
    Pos: uint16_t;
  end;
  level_bonus_p = ^level_bonus_t;

  level_item_t = packed record
    x_pos: SmallInt;
    y_pos: SmallInt;
    spr_num: uint16_t;
    y_delta: ShortInt;
  end;
  level_item_p = ^level_item_t;

type
  level_platform_type8_t = packed record
    y_velocity: Byte;
    unk8: Byte;
    unk9: Byte;
    state: Byte;
    y_delta: uint16_t;
    counter: Byte;
  end;
  level_platform_type8_p= ^level_platform_type8_t;

  level_platform_other_t = packed record
    max_velocity: ShortInt;
    unk9 : Byte;
    unkA : uint16_t;
    counter: uint16_t;
    velocity: ShortInt;
  end;
  level_platform_other_p = ^level_platform_other_t;

  level_platform_t = packed record
    x_pos: uint16_t;
    y_pos: uint16_t;
    spr_num: uint16_t;
    flags: Byte;

    case Integer of
      0: (type8: level_platform_type8_t);
      1: (other: level_platform_other_t);
  end;
  level_platform_p = ^level_platform_t;

type
  level_monster_type2_t = packed record
    YRange: Byte;
    unkE: ShortInt;
  end;
  level_monster_type2_p = ^level_monster_type2_t;

  level_monster_type3_t = packed record
    unkD: Byte;
  end;
  level_monster_type3_p = ^level_monster_type3_t;

  level_monster_type4_t = packed record
    Radius: Byte;
    unkE: Byte;
    Angle: Byte;
    AngleStep: Byte;
  end;
  level_monster_type4_p = ^level_monster_type4_t;

  level_monster_type5_t = packed record
    XRange: Byte;
    YRange: Byte;
    unkF: Byte;
  end;
  level_monster_type5_p = ^level_monster_type5_t;

  level_monster_type6_t = packed record
    XRange: Byte;
    Pos: PByte;
  end;
  level_monster_type6_p = ^level_monster_type6_t;

  level_monster_type7_t = packed record
    unkD: Byte;
    unkE: Byte;
  end;
  level_monster_type7_p = ^level_monster_type7_t;

  level_monster_type8_t = packed record
    XRange: Byte;
    YStep: ShortInt;
    XStep: ShortInt;
    YRange: Byte;
  end;
  level_monster_type8_p = ^level_monster_type8_t;

  level_monster_type9_t = packed record
    unkD: SmallInt;
    unkF: SmallInt;
    XStep: ShortInt;
    XDist: Byte;
  end;
  level_monster_type9_p = ^level_monster_type9_t;

  level_monster_type10_t = packed record
    unkD: Byte;
  end;
  level_monster_type10_p = ^level_monster_type10_t;

  level_monster_type11_t = packed record
    unkD: Byte;
    unkE: Byte;
    unkF: Byte;
  end;
  level_monster_type11_p = ^level_monster_type11_t;

  level_monster_type12_t = packed record
    unkD: Byte;
  end;
  level_monster_type12_p = ^level_monster_type12_t;

type
  level_monster_t = packed record
    Len   : Byte;
    monster_type: Byte;

    spr_num: uint16_t;

    flags : Byte;
    energy: Byte;

    respawn_ticks: Byte;
    current_tick: Byte;

    score : Byte;

    x_pos  : uint16_t;
    y_pos  : uint16_t;

    case Integer of
      0: (type2: level_monster_type2_t);
      1: (type3: level_monster_type3_t);
      2: (type4: level_monster_type4_t);
      3: (type5: level_monster_type5_t);
      4: (type6: level_monster_type6_t);
      5: (type7: level_monster_type7_t);
      6: (type8: level_monster_type8_t);
      7: (type9: level_monster_type9_t);
      8: (type10: level_monster_type10_t);
      9: (type11: level_monster_type11_t);
      10: (type12: level_monster_type12_t);
  end;
  level_monster_p = ^level_monster_t;

type
  level_t = packed record
    tile_attributes0: array[0..255] of Byte;
    tile_attributes1: array[0..255] of Byte;
    tile_attributes2: array[0..255] of Byte;

    scrolling_top: Byte;

    start_x_pos: uint16_t;
    start_y_pos: uint16_t;

    tilemap_w: uint16_t;

    scrolling_mask: uint16_t;

    front_tiles_lut: array[0..255] of uint16_t;

    gates_tbl: array[0..MAX_LEVEL_GATES - 1] of level_gate_t;
    columns_tbl: array[0..MAX_LEVEL_COLUMNS - 1] of level_column_t;
    monsters_tbl: array[0..MAX_LEVEL_MONSTERS - 1] of level_monster_t;

    monsters_count: Byte;

    items_spr_num_offset: uint16_t;
    monsters_spr_num_offset: uint16_t;

    bonuses_tbl: array[0..MAX_LEVEL_BONUSES - 1] of level_bonus_t;

    tile_attributes3: array[0..255] of Byte;

    items_tbl: array[0..MAX_LEVEL_ITEMS - 1] of level_item_t;
    platforms_tbl: array[0..MAX_LEVEL_PLATFORMS - 1] of level_platform_t;

    boss_xmin: uint16_t;
    boss_xmax: uint16_t;
    boss_speed: Byte;

    boss_energy: SmallInt;
    boss_state: Byte;

    boss_x_pos: uint16_t;
    boss_y_pos: uint16_t;
  end;
  level_p = ^level_t;

type
  resource_t = packed record
    dos_demo: Boolean;

    maps: uint8_pa;
    motif: uint8_pa;
    allfonts: uint8_pa;
    sprites: uint8_pa;

    frontdat: uint8_pa;
    frontlen: Integer;

    uniondat: uint8_pa;
    unionlen: Integer;

    keyb: uint8_pa;
    keyblen: Integer;

    leveldat: uint8_pa;
    levellen: Integer;

    vga: uint8_pa;
    background: uint8_pa;

    level: level_t;
    restart: level_t;

    samples: uint8_pa;

    spr_monsters_offset: uint16_t;
    spr_monsters_count: uint16_t;
  end;
  resource_p = ^resource_t;

var
  r_res: resource_t;
  g_uncompressed_size: Integer;

procedure res_init(const path: string; vgaSize: Integer);

procedure res_fini;

procedure load_leveldat(p: uint8_pa; level: level_p);

function load_file(const filename: string): uint8_pa;

implementation

uses
  SysUtils, Classes, io;

var
  debugEnabled: Boolean = False;
  datapath: string = '';

{ Case-insensitive file lookup inside a directory. Returns the resolved path
  (not an open handle). }
function fopenNocase(const dir, name: string; out resolved: string): Boolean;
var
  sr: TSearchRec;
begin
  Result := True;
  resolved := IncludeTrailingPathDelimiter(dir) + name;
  if FileExists(resolved) then
    Exit;

  if FindFirst(IncludeTrailingPathDelimiter(dir) + '*', faAnyFile, sr) = 0 then
  begin
    try
      repeat
        if SameText(sr.Name, name) and ((sr.Attr and faDirectory) = 0) then
        begin
          resolved := IncludeTrailingPathDelimiter(dir) + sr.Name;
          Exit;
        end;
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
  end;

  Result := False;
end;

{ Stand-in for the SQZ unpacker: reads the whole file as-is. See notes. }
function unpack(const fileName: string; out size: Integer): uint8_pa;
var
  fs: TFileStream;
  p: Pointer;
begin
  fs := TFileStream.Create(fileName, fmOpenRead or fmShareDenyNone);
  try
    size := Integer(fs.Size);
    p := nil;
    GetMem(p, size);
    fs.ReadBuffer(p^, size);
    Result := uint8_pa(p);
  finally
    fs.Free;
  end;
end;

{ ---- Helpers for the C macros and pointer operations ---- }

{ READ_LE_UINT16 }
function readLeUint16(p: PByte): uint16_t;
begin
  Result := uint16_t(uint8_pa(p)[0]) or (uint16_t(uint8_pa(p)[1]) shl 8);
end;

{ READ_LE_UINT16(p); p += 2 }
function takeU16(var p: PByte): uint16_t;
begin
  Result := readLeUint16(p);
  Inc(p, 2);
end;

{ *p++ for a byte }
function takeU8(var p: PByte): Byte;
begin
  Result := p^;
  Inc(p);
end;

{ malloc(size) }
function allocBuf(size: Integer): uint8_pa;
var
  p: Pointer;
begin
  p := nil;
  GetMem(p, size);
  Result := uint8_pa(p);
end;

{ free(p); p = 0 }
procedure freeBuf(var p: uint8_pa);
begin
  FreeMem(p);
  p := nil;
end;

function load_file(const filename: string): uint8_pa;
var
  fp: string;
begin
  if fopenNocase(datapath, filename, fp) then
  begin
    print_debug(DBG_RESOURCE, 'Loading ''%s''...', [filename]);
    Result := unpack(fp, g_uncompressed_size);
    print_debug(DBG_RESOURCE, 'Uncompressed size %d', [g_uncompressed_size]);
    Exit;
  end;
  print_error('Unable to open ''%s''', [filename]);
  Result := nil;
end;

procedure detectDosDemo;
var
  fp: string;
begin
  if fopenNocase(datapath, 'JOYSTICK.SQZ', fp) then
  begin
    r_res.dos_demo := True;
  end;
end;

procedure res_init(const path: string; vgaSize: Integer);
begin
  datapath := path;

  detectDosDemo;

  r_res.maps := load_file('MAP.SQZ');
  r_res.motif := load_file('MOTIF.SQZ');
  r_res.allfonts := load_file('ALLFONTS.SQZ');
  r_res.sprites := load_file('SPRITES.SQZ');
  r_res.frontdat := load_file('FRONT.SQZ');
  r_res.frontlen := g_uncompressed_size;
  r_res.uniondat := load_file('UNION.SQZ');
  r_res.unionlen := g_uncompressed_size;
  r_res.keyb := load_file('KEYB.SQZ');
  r_res.keyblen := g_uncompressed_size;

  r_res.vga := allocBuf(vgaSize);
  if r_res.vga = nil then
  begin
    print_error('Failed to allocate vga buffer, %d bytes', [vgaSize]);
  end;

  r_res.background := allocBuf(BACKGROUND_SIZE);
  if r_res.background = nil then
  begin
    print_error('Failed to allocate background buffer, %d bytes', [BACKGROUND_SIZE]);
  end;

  if not r_res.dos_demo then
  begin
    r_res.samples := load_file('SAMPLE.SQZ');
  end;

  r_res.spr_monsters_offset := 312;
  if r_res.dos_demo then
    r_res.spr_monsters_count := 446
  else
    r_res.spr_monsters_count := 461;
end;

procedure res_fini;
begin
  freeBuf(r_res.maps);
  freeBuf(r_res.motif);
  freeBuf(r_res.allfonts);
  freeBuf(r_res.sprites);
  freeBuf(r_res.frontdat);
  freeBuf(r_res.uniondat);
  freeBuf(r_res.vga);
  freeBuf(r_res.background);
  freeBuf(r_res.samples);
end;

procedure load_leveldat(p: uint8_pa; level: level_p);
var
  i: Integer;
  gate: level_gate_p;
  column: level_column_p;
  monsterAttr: uint8_pa;
  monsters_count: Integer;
  len: Byte;
  type_: Byte;
  spr_num: uint16_t;
  m: level_monster_p;
  bonus: level_bonus_p;
  item: level_item_p;
  plat: level_platform_p;
  total: Integer;
begin
  Move(p^, r_res.level.tile_attributes0, 256); p := @p[256];
  Move(p^, r_res.level.tile_attributes1, 256); p := @p[256];
  Move(p^, r_res.level.tile_attributes2, 256); p := @p[256];
  r_res.level.scrolling_top := takeU16(PByte(p));
  r_res.level.start_x_pos := takeU16(PByte(p));
  r_res.level.start_y_pos := takeU16(PByte(p));
  r_res.level.tilemap_w := takeU16(PByte(p));
  r_res.level.scrolling_mask := takeU8(PByte(p));
  for i := 0 to 255 do
  begin
    r_res.level.front_tiles_lut[i] := takeU16(PByte(p));
  end;
  for i := 0 to MAX_LEVEL_GATES - 1 do
  begin
    gate := @r_res.level.gates_tbl[i];
    gate^.enter_pos := takeU16(PByte(p));
    gate^.tilemap_pos := takeU16(PByte(p));
    gate^.dst_pos := takeU16(PByte(p));
    gate^.scroll_flag := takeU8(PByte(p));
  end;
  for i := 0 to MAX_LEVEL_COLUMNS - 1 do
  begin
    column := @r_res.level.columns_tbl[i];
    column^.tilemap_pos := takeU16(PByte(p));
    column^.w := takeU8(PByte(p));
    column^.h := takeU8(PByte(p));
    column^.trigger_pos := takeU16(PByte(p));
    column^.tiles_offset_buf := takeU16(PByte(p));
    column^.y_target := takeU8(PByte(p));
    column^.unk9 := takeU8(PByte(p));
  end;
  monsterAttr := p;
  monsters_count := 0;
  while p[0] < 50 do
  begin
    len := p[0];
    type_ := p[1] and $7F;
    spr_num := readLeUint16(@p[2]);
    print_debug(DBG_RESOURCE, 'monster %d len %d type %d spr %d', [monsters_count, len, type_, spr_num]);
    Assert(monsters_count < MAX_LEVEL_MONSTERS);
    m := @r_res.level.monsters_tbl[monsters_count];
    Inc(monsters_count);
    m^.len := len;
    m^.monster_type := uint8_pa(p)[1];
    m^.spr_num := spr_num;
    m^.flags := uint8_pa(p)[4];
    m^.energy := uint8_pa(p)[5];
    m^.respawn_ticks := uint8_pa(p)[6];
    m^.current_tick := uint8_pa(p)[7];
    m^.score := uint8_pa(p)[8];
    m^.x_pos := readLeUint16(@uint8_pa(p)[$9]);
    m^.y_pos := readLeUint16(@uint8_pa(p)[$B]);
    case type_ of
      { movement }
      0:
        begin
          Assert(len = 13);
        end;
      1:
        begin
          Assert(len = 13);
        end;
      2: { vertical (eg. spider) }
        begin
          Assert(len = 15);
          m^.type2.yRange := uint8_pa(p)[$D];
          m^.type2.unkE := uint8_pa(p)[$E];
        end;
      3:
        begin
          Assert(len = 14);
          m^.type3.unkD := uint8_pa(p)[$D];
        end;
      4: { rotate (eg. spider) }
        begin
          Assert(len = 17);
          m^.type4.radius := uint8_pa(p)[$D];
          m^.type4.unkE := uint8_pa(p)[$E];
          m^.type4.angle := uint8_pa(p)[$F];
          m^.type4.angleStep := uint8_pa(p)[$10];
        end;
      5:
        begin
          Assert(len = 16);
          m^.type5.xRange := uint8_pa(p)[$D];
          m^.type5.yRange := uint8_pa(p)[$E];
          m^.type5.unkF := uint8_pa(p)[$F];
        end;
      6:
        begin
          Assert(len = 21);
          m^.type6.xRange := uint8_pa(p)[$D];
          m^.type6.pos := nil;
        end;
      7:
        begin
          Assert(len = 15);
          m^.type7.unkD := uint8_pa(p)[$D];
          m^.type7.unkE := uint8_pa(p)[$E];
        end;
      8: { jump }
        begin
          Assert(len = 17);
          m^.type8.xRange := uint8_pa(p)[$D];
          m^.type8.yStep := uint8_pa(p)[$E];
          m^.type8.xStep := uint8_pa(p)[$F];
          m^.type8.yRange := uint8_pa(p)[$10];
        end;
      9: { horizontal }
        begin
          Assert(len = 19);
          m^.type9.unkD := readLeUint16(@uint8_pa(p)[$D]);
          m^.type9.unkF := readLeUint16(@uint8_pa(p)[$F]);
          m^.type9.xStep := uint8_pa(p)[$11];
          m^.type9.xDist := uint8_pa(p)[$12];
        end;
      10: { come out of the ground }
        begin
          Assert(len = 14);
          m^.type10.unkD := uint8_pa(p)[$D];
        end;
      11:
        begin
          Assert(len = 16);
          m^.type11.unkD := uint8_pa(p)[$D];
          m^.type11.unkE := uint8_pa(p)[$E];
          m^.type11.unkF := uint8_pa(p)[$F];
        end;
      12:
        begin
          Assert(len = 15);
          m^.type12.unkD := uint8_pa(p)[$D];
        end;
    else
      print_warning('Unhandled monster type %d len %d', [type_, len]);
    end;
    Inc(p, len);
  end;
  r_res.level.monsters_count := monsters_count;
  p := @monsterAttr[$800];
  r_res.level.items_spr_num_offset := takeU16(p);
  r_res.level.monsters_spr_num_offset := takeU16(p);
  for i := 0 to MAX_LEVEL_BONUSES - 1 do
  begin
    bonus := @r_res.level.bonuses_tbl[i];
    bonus^.tile_num0 := takeU8(p);
    bonus^.tile_num1 := takeU8(p);
    bonus^.count := takeU8(p);
    bonus^.pos := takeU16(p);
  end;
  Move(p^, r_res.level.tile_attributes3, 256); Inc(p, 256);
  for i := 0 to MAX_LEVEL_ITEMS - 1 do
  begin
    item := @r_res.level.items_tbl[i];
    item^.x_pos := takeU16(p);
    item^.y_pos := takeU16(p);
    item^.spr_num := takeU16(p);
    item^.y_delta := takeU8(p);
  end;
  for i := 0 to MAX_LEVEL_PLATFORMS - 1 do
  begin
    plat := @r_res.level.platforms_tbl[i];
    plat^.x_pos := takeU16(p);
    plat^.y_pos := takeU16(p);
    plat^.spr_num := takeU16(p);
    plat^.flags := takeU8(p);
    type_ := plat^.flags and 15;
    if type_ = 8 then
    begin
      plat^.type8.y_velocity := takeU8(p);
      plat^.type8.unk8 := takeU8(p);
      plat^.type8.unk9 := takeU8(p);
      plat^.type8.state := takeU8(p);
      plat^.type8.y_delta := takeU16(p);
      plat^.type8.counter := takeU8(p);
      Inc(p);
    end
    else
    begin
      plat^.other.max_velocity := takeU8(p);
      Inc(p);
      plat^.other.unk9 := takeU8(p);
      plat^.other.unkA := takeU16(p);
      plat^.other.counter := takeU16(p);
      plat^.other.velocity := takeU8(p);
    end;
  end;
  r_res.level.boss_xmin := takeU16(p);
  r_res.level.boss_xmax := takeU16(p);
  r_res.level.boss_speed := takeU8(p);
  r_res.level.boss_energy := takeU16(p);
  r_res.level.boss_state := takeU8(p);
  r_res.level.boss_x_pos := takeU16(p);
  r_res.level.boss_y_pos := takeU16(p);
  total := Integer(NativeInt(p) - NativeInt(r_res.leveldat));
  print_debug(DBG_RESOURCE, 'level total offset %d', [total]);
end;


end.
