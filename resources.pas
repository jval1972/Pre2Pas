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
    scroll_flag: uint8_t;
  end;
  level_gate_p = ^level_gate_t;

  level_column_t = packed record
    tilemap_pos: uint16_t;
    W      : uint8_t;
    H      : uint8_t;
    trigger_pos: uint16_t;
    tiles_offset_buf: uint16_t;
    y_target: uint8_t;
    unk9   : uint8_t;
  end;
  level_column_p = ^level_column_t;

  level_bonus_t = packed record
    tile_num0: uint8_t;
    tile_num1: uint8_t;
    Count: uint8_t;
    pos: uint16_t;
  end;
  level_bonus_p = ^level_bonus_t;

  level_item_t = packed record
    x_pos: int16_t;
    y_pos: int16_t;
    spr_num: uint16_t;
    y_delta: int8_t;
  end;
  level_item_p = ^level_item_t;

type
  level_platform_type8_t = packed record
    y_velocity: uint8_t;
    unk8: uint8_t;
    unk9: uint8_t;
    state: uint8_t;
    y_delta: uint16_t;
    counter: uint8_t;
  end;
  level_platform_type8_p= ^level_platform_type8_t;

  level_platform_other_t = packed record
    max_velocity: int8_t;
    unk9 : uint8_t;
    unkA : uint16_t;
    counter: uint16_t;
    velocity: int8_t;
  end;
  level_platform_other_p = ^level_platform_other_t;

  level_platform_t = packed record
    x_pos: uint16_t;
    y_pos: uint16_t;
    spr_num: uint16_t;
    flags: uint8_t;

    case Integer of
      0: (type8: level_platform_type8_t);
      1: (other: level_platform_other_t);
  end;
  level_platform_p = ^level_platform_t;

type
  level_monster_type2_t = packed record
    y_range: uint8_t;
    unkE: int8_t;
  end;
  level_monster_type2_p = ^level_monster_type2_t;

  level_monster_type3_t = packed record
    unkD: uint8_t;
  end;
  level_monster_type3_p = ^level_monster_type3_t;

  level_monster_type4_t = packed record
    radius: uint8_t;
    unkE: uint8_t;
    angle: uint8_t;
    angle_step: uint8_t;
  end;
  level_monster_type4_p = ^level_monster_type4_t;

  level_monster_type5_t = packed record
    x_range: uint8_t;
    y_range: uint8_t;
    unkF: uint8_t;
  end;
  level_monster_type5_p = ^level_monster_type5_t;

  level_monster_type6_t = packed record
    x_range: uint8_t;
    pos: uint8_pa;
  end;
  level_monster_type6_p = ^level_monster_type6_t;

  level_monster_type7_t = packed record
    unkD: uint8_t;
    unkE: uint8_t;
  end;
  level_monster_type7_p = ^level_monster_type7_t;

  level_monster_type8_t = packed record
    x_range: uint8_t;
    y_step: int8_t;
    x_step: int8_t;
    y_range: uint8_t;
  end;
  level_monster_type8_p = ^level_monster_type8_t;

  level_monster_type9_t = packed record
    unkD: int16_t;
    unkF: int16_t;
    x_step: int8_t;
    x_dist: uint8_t;
  end;
  level_monster_type9_p = ^level_monster_type9_t;

  level_monster_type10_t = packed record
    unkD: uint8_t;
  end;
  level_monster_type10_p = ^level_monster_type10_t;

  level_monster_type11_t = packed record
    unkD: uint8_t;
    unkE: uint8_t;
    unkF: uint8_t;
  end;
  level_monster_type11_p = ^level_monster_type11_t;

  level_monster_type12_t = packed record
    unkD: uint8_t;
  end;
  level_monster_type12_p = ^level_monster_type12_t;

type
  level_monster_t = packed record
    Len   : uint8_t;
    monster_type: uint8_t;

    spr_num: uint16_t;

    flags : uint8_t;
    energy: uint8_t;

    respawn_ticks: uint8_t;
    current_tick: uint8_t;

    score : uint8_t;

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
    tile_attributes0: packed array[0..255] of uint8_t;
    tile_attributes1: packed array[0..255] of uint8_t;
    tile_attributes2: packed array[0..255] of uint8_t;

    scrolling_top: uint8_t;

    start_x_pos: uint16_t;
    start_y_pos: uint16_t;

    tilemap_w: uint16_t;

    scrolling_mask: uint16_t;

    front_tiles_lut: packed array[0..255] of uint16_t;

    gates_tbl: packed array[0..MAX_LEVEL_GATES - 1] of level_gate_t;
    columns_tbl: packed array[0..MAX_LEVEL_COLUMNS - 1] of level_column_t;
    monsters_tbl: packed array[0..MAX_LEVEL_MONSTERS - 1] of level_monster_t;

    monsters_count: uint8_t;

    items_spr_num_offset: uint16_t;
    monsters_spr_num_offset: uint16_t;

    bonuses_tbl: packed array[0..MAX_LEVEL_BONUSES - 1] of level_bonus_t;

    tile_attributes3: packed array[0..255] of uint8_t;

    items_tbl: packed array[0..MAX_LEVEL_ITEMS - 1] of level_item_t;
    platforms_tbl: packed array[0..MAX_LEVEL_PLATFORMS - 1] of level_platform_t;

    boss_xmin: uint16_t;
    boss_xmax: uint16_t;
    boss_speed: uint8_t;

    boss_energy: int16_t;
    boss_state: uint8_t;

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
  g_res: resource_t;
  g_uncompressed_size: Integer;

procedure res_init(const path: string; vgaSize: Integer);

procedure res_fini;

procedure load_leveldat(p: uint8_p; level: level_p);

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
function readLeUint16(p: uint8_p): uint16_t;
begin
  Result := uint16_t(uint8_pa(p)[0]) or (uint16_t(uint8_pa(p)[1]) shl 8);
end;

{ READ_LE_UINT16(p); p += 2 }
function takeU16(var p: uint8_p): uint16_t;
begin
  Result := readLeUint16(p);
  Inc(p, 2);
end;

{ *p++ for a byte }
function takeU8(var p: uint8_p): uint8_t;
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
    g_res.dos_demo := True;
  end;
end;

procedure res_init(const path: string; vgaSize: Integer);
begin
  datapath := path;

  detectDosDemo;

  g_res.maps := load_file('MAP.SQZ');
  g_res.motif := load_file('MOTIF.SQZ');
  g_res.allfonts := load_file('ALLFONTS.SQZ');
  g_res.sprites := load_file('SPRITES.SQZ');
  g_res.frontdat := load_file('FRONT.SQZ');
  g_res.frontlen := g_uncompressed_size;
  g_res.uniondat := load_file('UNION.SQZ');
  g_res.unionlen := g_uncompressed_size;
  g_res.keyb := load_file('KEYB.SQZ');
  g_res.keyblen := g_uncompressed_size;

  g_res.vga := allocBuf(vgaSize);
  if g_res.vga = nil then
  begin
    print_error('Failed to allocate vga buffer, %d bytes', [vgaSize]);
  end;

  g_res.background := allocBuf(BACKGROUND_SIZE);
  if g_res.background = nil then
  begin
    print_error('Failed to allocate background buffer, %d bytes', [BACKGROUND_SIZE]);
  end;

  if not g_res.dos_demo then
  begin
    g_res.samples := load_file('SAMPLE.SQZ');
  end;

  g_res.spr_monsters_offset := 312;
  if g_res.dos_demo then
    g_res.spr_monsters_count := 446
  else
    g_res.spr_monsters_count := 461;
end;

procedure res_fini;
begin
  freeBuf(g_res.maps);
  freeBuf(g_res.motif);
  freeBuf(g_res.allfonts);
  freeBuf(g_res.sprites);
  freeBuf(g_res.frontdat);
  freeBuf(g_res.uniondat);
  freeBuf(g_res.vga);
  freeBuf(g_res.background);
  freeBuf(g_res.samples);
end;

procedure load_leveldat(p: uint8_p; level: level_p);
var
  i: Integer;
  gate: level_gate_p;
  column: level_column_p;
  monsterAttr: uint8_pa;
  monsters_count: Integer;
  len: uint8_t;
  type_: uint8_t;
  spr_num: uint16_t;
  m: level_monster_p;
  bonus: level_bonus_p;
  item: level_item_p;
  plat: level_platform_p;
  total: Integer;
begin
  Move(p^, g_res.level.tile_attributes0, 256); Inc(p, 256);
  Move(p^, g_res.level.tile_attributes1, 256); Inc(p, 256);
  Move(p^, g_res.level.tile_attributes2, 256); Inc(p, 256);
  g_res.level.scrolling_top := takeU16(p);
  g_res.level.start_x_pos := takeU16(p);
  g_res.level.start_y_pos := takeU16(p);
  g_res.level.tilemap_w := takeU16(p);
  g_res.level.scrolling_mask := takeU8(p);
  for i := 0 to 255 do
  begin
    g_res.level.front_tiles_lut[i] := takeU16(p);
  end;
  for i := 0 to MAX_LEVEL_GATES - 1 do
  begin
    gate := @g_res.level.gates_tbl[i];
    gate^.enter_pos := takeU16(p);
    gate^.tilemap_pos := takeU16(p);
    gate^.dst_pos := takeU16(p);
    gate^.scroll_flag := takeU8(p);
  end;
  for i := 0 to MAX_LEVEL_COLUMNS - 1 do
  begin
    column := @g_res.level.columns_tbl[i];
    column^.tilemap_pos := takeU16(p);
    column^.w := takeU8(p);
    column^.h := takeU8(p);
    column^.trigger_pos := takeU16(p);
    column^.tiles_offset_buf := takeU16(p);
    column^.y_target := takeU8(p);
    column^.unk9 := takeU8(p);
  end;
  monsterAttr := uint8_pa(p);
  monsters_count := 0;
  while p^ < 50 do
  begin
    len := uint8_pa(p)[0];
    type_ := uint8_pa(p)[1] and $7F;
    spr_num := readLeUint16(@uint8_pa(p)[2]);
    print_debug(DBG_RESOURCE, 'monster %d len %d type %d spr %d', [monsters_count, len, type_, spr_num]);
    Assert(monsters_count < MAX_LEVEL_MONSTERS);
    m := @g_res.level.monsters_tbl[monsters_count];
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
          m^.type2.y_range := uint8_pa(p)[$D];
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
          m^.type4.angle_step := uint8_pa(p)[$10];
        end;
      5:
        begin
          Assert(len = 16);
          m^.type5.x_range := uint8_pa(p)[$D];
          m^.type5.y_range := uint8_pa(p)[$E];
          m^.type5.unkF := uint8_pa(p)[$F];
        end;
      6:
        begin
          Assert(len = 21);
          m^.type6.x_range := uint8_pa(p)[$D];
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
          m^.type8.x_range := uint8_pa(p)[$D];
          m^.type8.y_step := uint8_pa(p)[$E];
          m^.type8.x_step := uint8_pa(p)[$F];
          m^.type8.y_range := uint8_pa(p)[$10];
        end;
      9: { horizontal }
        begin
          Assert(len = 19);
          m^.type9.unkD := readLeUint16(@uint8_pa(p)[$D]);
          m^.type9.unkF := readLeUint16(@uint8_pa(p)[$F]);
          m^.type9.x_step := uint8_pa(p)[$11];
          m^.type9.x_dist := uint8_pa(p)[$12];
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
  g_res.level.monsters_count := monsters_count;
  p := @monsterAttr[$800];
  g_res.level.items_spr_num_offset := takeU16(p);
  g_res.level.monsters_spr_num_offset := takeU16(p);
  for i := 0 to MAX_LEVEL_BONUSES - 1 do
  begin
    bonus := @g_res.level.bonuses_tbl[i];
    bonus^.tile_num0 := takeU8(p);
    bonus^.tile_num1 := takeU8(p);
    bonus^.count := takeU8(p);
    bonus^.pos := takeU16(p);
  end;
  Move(p^, g_res.level.tile_attributes3, 256);
  Inc(p, 256);
  for i := 0 to MAX_LEVEL_ITEMS - 1 do
  begin
    item := @g_res.level.items_tbl[i];
    item^.x_pos := takeU16(p);
    item^.y_pos := takeU16(p);
    item^.spr_num := takeU16(p);
    item^.y_delta := takeU8(p);
  end;
  for i := 0 to MAX_LEVEL_PLATFORMS - 1 do
  begin
    plat := @g_res.level.platforms_tbl[i];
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
  g_res.level.boss_xmin := takeU16(p);
  g_res.level.boss_xmax := takeU16(p);
  g_res.level.boss_speed := takeU8(p);
  g_res.level.boss_energy := takeU16(p);
  g_res.level.boss_state := takeU8(p);
  g_res.level.boss_x_pos := takeU16(p);
  g_res.level.boss_y_pos := takeU16(p);
  total := Integer(NativeInt(p) - NativeInt(g_res.leveldat));
  print_debug(DBG_RESOURCE, 'level total offset %d', [total]);
end;


end.
