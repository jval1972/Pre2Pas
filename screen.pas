unit screen;

interface

uses
  basetypes;

const
  MAX_SPRITES = 480;
  MAX_SPRITESHEET_W = 2048;
  MAX_SPRITESHEET_H = 1024;
  MAX_FRONT_TILES = 168;

procedure video_init;

procedure video_clear;

procedure video_clear_background;

procedure video_draw_string(offset, hspace: Integer; const s: string);

procedure video_copy_img(const src: uint8_pa);

procedure video_copy_map(const src: uint8_pa);

procedure video_copy_background;

procedure video_convert_tiles(const data: uint8_pa; const len: Integer);

procedure video_draw_tile(src: uint8_pa; x_offset, y_offset: Integer);

procedure video_transition_open;

procedure video_transition_close;

procedure video_load_sprites;

procedure video_draw_panel(const src: uint8_pa);

procedure video_draw_panel_number(const offset: Integer; const num: Integer);

procedure video_draw_sprite(const num, x, y: Integer; const xflip: Boolean);

procedure video_draw_string2(offset: Integer; const s: string);

procedure video_draw_number(const offset: Integer; const num: Integer);

procedure video_draw_character_spr(const offset: Integer; const chr: uint8_t);

procedure video_set_sprite_pos_flags(const flags: Integer);

procedure video_put_pixel(const x, y: Integer; const color: uint8_t);

procedure video_load_front_tiles;

implementation

uses
  util,
  io,
  game,
  gamedefs,
  resources,
  staticres,
  sys_h;

var
  _spr_pos_flags: Integer;

  _offset_x_center, _offset_y_center: Integer;

procedure video_init;
begin
  if GAME_SCREEN_W > ORIG_W then
    _offset_x_center := (GAME_SCREEN_W - ORIG_W) div 2
  else
    _offset_x_center := 0;
  if GAME_SCREEN_H > ORIG_H then
    _offset_y_center := (GAME_SCREEN_H - ORIG_H) div 2
  else
    _offset_y_center := 0;
end;

procedure decode_planar(src, dst: uint8_pa; const dst_pitch, w, h: Integer; const transparent_color: uint8_t);
var
  plane_size: Integer;
  x, y, i, b: Integer;
  mask, color: uint8_t;
begin
  plane_size := (h * w) div 8;
  for y := 0 to h - 1 do
  begin
    for x := 0 to (w div 8) - 1 do
    begin
      for i := 0 to 7 {8 - 1} do
      begin
        mask := 1 shl (7 - i);
        color := 0;
        for b := 0 to 3 {4 - 1} do
          if src[b * plane_size] and mask <> 0 then
            color := color or (1 shl b);
        if color <> transparent_color then
          dst[x * 8 + i] := color;
      end;
      src := @src[1];
    end;
    dst := @dst[dst_pitch];
  end;
end;

procedure convert_planar_tile_4bpp(src, dst: uint8_pa; const dst_pitch: Integer);
const
  TILE_H = 16;
  TILE_W = 16;
  PLANE_SIZE = 16 * (16 div 8);
var
  x, y, i, b: Integer;
  mask, color: uint8_t;
begin
  for y := 0 to TILE_H - 1 do
  begin
    for x := 0 to (TILE_W div 8) - 1 do
    begin
      for i := 0 to 7 {8 - 1} do
      begin
        mask := 1 shl (7 - i);
        color := 0;
        for b := 0 to 3 {4 - 1} do
        begin
          if src[b * PLANE_SIZE] and mask <> 0 then
            color := color or (1 shl b);
        end;
        if i and 1 <> 0 then
          dst[x * 4 + (i shr 1)] := dst[x * 4 + (i shr 1)] or color
        else
          dst[x * 4 + (i shr 1)] := color shl 4;
      end;
      src := @src[1];
    end;
    dst := @dst[dst_pitch];
  end;
end;

procedure video_draw_string(offset, hspace: Integer; const s: string);
var
  i: Integer;
  dst: uint8_pa;
  code: uint8_t;
begin
  offset := offset + hspace;
  dst := @g_res.vga[offset * 8];
  for i := 1 to Length(s) do
  begin
    code := Ord(s[i]);
    if code <> $20 then
    begin
      code := code - $30;
      if code > 9 then
        code := code - 2;
      decode_planar(@g_res.allfonts[code * 48], dst, 320, 8, 12, 0);
    end;
    dst := @dst[8];
  end;
end;

procedure video_draw_panel_number(const offset: Integer; const num: Integer);
var
  fnt: uint8_pa;
  x, y: Integer;
begin
  fnt := @g_res.allfonts[48 * 41 + 160 * 23];
  y := (offset * 8) div ORIG_W + (GAME_SCREEN_H - ORIG_H);
  x := (offset * 8) mod ORIG_W + (GAME_SCREEN_W - ORIG_W) div 2;
  decode_planar(@fnt[num * 96], @g_res.vga[y * GAME_SCREEN_W + x], GAME_SCREEN_W, 16, 12, 0);
end;

procedure video_draw_number(const offset: Integer; const num: Integer);
var
  fnt: uint8_pa;
  x, y: Integer;
begin
  fnt := @g_res.allfonts[$1C70];
  y := (offset * 8) div ORIG_W;
  x := (offset * 8) mod ORIG_W;
  decode_planar(@fnt[num * 88], @g_res.vga[y * GAME_SCREEN_W + x], GAME_SCREEN_W, 16, 11, 0);
end;

procedure video_draw_sprite(const num, x, y: Integer; const xflip: Boolean);
begin
  if _spr_pos_flags <> 0 then
    g_sys.render_add_sprite(RENDER_SPR_GAME, num, x + _offset_x_center, y + _offset_y_center, xflip)
  else
    g_sys.render_add_sprite(RENDER_SPR_GAME, num, x, y, xflip);
end;

procedure video_draw_character_spr(const offset: Integer; const chr: uint8_t);
var
  x, y: Integer;
begin
  y := (offset * 8) div ORIG_W;
  x := (offset * 8) mod ORIG_W;
  video_draw_sprite(241 + chr, x, y, False);
end;

procedure video_draw_string2(offset: Integer; const s: string);
var
  i: Integer;
  chr: Char;
begin
  for i := 1 to Length(s) do
  begin
    chr := s[i];
    if chr <> ' ' then
    begin
      if chr in ALPHABETIC_LO then
        video_draw_character_spr(offset, Ord(chr) - $20)
      else if chr in ALPHABETIC_HI then
        video_draw_character_spr(offset, Ord(chr) - $41)
      else if chr in NUMBERS then
        video_draw_character_spr(offset, Ord(chr) - 6);
    end;
    offset := offset + 2;
  end;
end;

procedure video_clear;
begin
  memset(g_res.vga, 0, GAME_SCREEN_W * GAME_SCREEN_H);
end;

procedure video_clear_background;
begin
  memset(g_res.background, 0, BACKGROUND_SIZE);
end;

procedure video_copy_img(const src: uint8_pa);
begin
  decode_planar(src, g_res.background, ORIG_W, ORIG_W, ORIG_H, $FF);
end;

procedure video_copy_map(const src: uint8_pa);
begin
  decode_planar(src, g_res.map, MAP_W, MAP_W, MAP_H, $FF);
end;

procedure video_copy_background;
var
  x, y: Integer;
begin
  if GAME_SCREEN_W * GAME_SCREEN_H = ORIG_W * ORIG_H then
    memcpy(g_res.vga, g_res.background, ORIG_W * ORIG_H)
  else
  begin
    memset(g_res.vga, 0, GAME_SCREEN_W * GAME_SCREEN_H);
    for y := 0 to MinI(ORIG_H, GAME_SCREEN_H) - 1 do
    begin
      x := 0;
      while x < GAME_SCREEN_W do
      begin
        memcpy(@g_res.vga[y * GAME_SCREEN_W + x], @g_res.background[y * ORIG_W], MinI(ORIG_W, GAME_SCREEN_W - x));
        x := x + ORIG_W
      end;
    end;
  end;
end;

procedure video_draw_panel(const src: uint8_pa);
var
  x, h: Integer;
begin
  h := GAME_SCREEN_H - PANEL_H;
  x := (GAME_SCREEN_W - ORIG_W) div 2;
  decode_planar(src, @g_res.vga[h * GAME_SCREEN_W + x], GAME_SCREEN_W, ORIG_W, 23, $FF);
end;

procedure video_draw_tile(src: uint8_pa; x_offset, y_offset: Integer);
var
  tile_w: Integer;
  tile_h: Integer;
  dst: uint8_pa;
  x, y: Integer;
  color, c1, c2: uint8_t;
begin
  tile_w := 16;
  if x_offset < 0 then
  begin
    tile_w := tile_w + x_offset;
    src := @src[- x_offset div 2];
    x_offset := 0;
  end;
  if x_offset + tile_w > TILEMAP_SCREEN_W then
    tile_w := TILEMAP_SCREEN_W - x_offset;

  if tile_w <= 0 then
    Exit;

  tile_h := 16;
  if y_offset < 0 then
  begin
    tile_h := tile_h + y_offset;
    src := @src[- y_offset * 8];
    y_offset := 0;
  end;

  if y_offset + tile_h > TILEMAP_SCREEN_H then
    tile_h := TILEMAP_SCREEN_H - y_offset;

  if tile_h <= 0 then
    Exit;

  dst := @g_res.vga[y_offset * TILEMAP_SCREEN_W + x_offset];
  for y := 0 to tile_h - 1 do
  begin
    for x := 0 to (tile_w div 2) - 1 do
    begin
      color := src[x];
      c1 := color shr 4;
      if c1 <> 0 then
        dst[x * 2] := c1;
      c2 := color and 15;
      if c2 <> 0 then
        dst[x * 2 + 1] := c2;
    end;
    src := @src[8];
    dst := @dst[TILEMAP_SCREEN_W];
  end;
end;

procedure video_convert_tiles(const data: uint8_pa; const len: Integer);
var
  offset: Integer;
  buffer: packed array[0..16 * 8 - 1] of uint8_t;
begin
  offset := 0;
  while offset < (len and not 127) do 
  begin
    convert_planar_tile_4bpp(@data[offset], @buffer, 8);
    memcpy(@data[offset], @buffer[0], 16 * 8);
    offset := offset + 128;
  end;
end;

procedure video_load_front_tiles;
const
  FTILE_W = 256;
  FTILE_H = 192;
var
  count: Integer;
  r: array[0..MAX_FRONT_TILES - 1] of sys_rect_t;
  x, y, tile: Integer;
begin
  g_sys.render_unload_sprites(RENDER_SPR_FG);
  assert(g_res.frontlen and 127 = 0);
  count := g_res.frontlen div (16 * 8);
  assert(count <= MAX_FRONT_TILES);
  memset(g_res.vga, 0, FTILE_W * FTILE_H);
  tile := 0;
  y := 0;
  while y < FTILE_H do
  begin
    x := 0;
    while x < FTILE_W do
    begin
      r[tile].x := x;
      r[tile].y := y;
      r[tile].w := 16;
      r[tile].h := 16;
      decode_planar(@g_res.frontdat[tile * 16 * 8], @g_res.vga[y * FTILE_W + x], FTILE_W, 16, 16, 0);
      Inc(tile);
      if tile = count then
      begin
        g_sys.render_load_sprites(RENDER_SPR_FG, count, @r[0], g_res.vga, FTILE_W, FTILE_H, $0, True);
        Exit;
      end;
      x := x + 16;
    end;
    y := y + 16;
  end;
end;

procedure video_transition_close;
begin
end;

procedure video_transition_open;
begin
end;

procedure video_load_sprites;
var
  r: array[0..MAX_SPRITES - 1] of sys_rect_t;
  current_x, current_y: Integer;
  max_w, max_h: Integer;
  offset, count: Integer;
  value: uint8_t;
  data: uint8_pa;
  i, j: Integer;
  h, w, size: Integer;
begin
  data := calloc(MAX_SPRITESHEET_W * MAX_SPRITESHEET_H, 1);
  assert(data <> nil);

  current_x := 0;
  max_w := 0;
  current_y := 0;
  max_h := 0;

  offset := 0;
  count := 0;

  i := 0;
  while count < g_res.spr_monsters_count do
  begin
    if g_res.dos_demo and (i >= 305) and (i < 312) then
    begin
      (* demo is missing 7 (monster) sprites compared to full game *)
      Inc(i);
      continue;
    end;
    j := i * 2;

    value := spr_size_tbl[j];
    value := (value shr 3) or ((value and 7) shl 5);
    if value and $E0 <> 0 then
    begin
      value := value and not $E0;
      Inc(value);
    end;
    h := spr_size_tbl[j + 1];
    w := value * 8;
    assert(spr_size_tbl[j] = w);
    size := (h * value) * 4;

    if current_x + w > MAX_SPRITESHEET_W then
    begin
      current_y := current_y + max_h;
      if current_x > max_w then
        max_w := current_x;
      current_x := 0;
      max_h := h;
    end
    else if h > max_h then
        max_h := h;

    decode_planar(@g_res.sprites[offset], @data[current_y * MAX_SPRITESHEET_W + current_x], MAX_SPRITESHEET_W, w, h, $FF);
    offset := offset + size;

    r[i].x := current_x;
    r[i].y := current_y;
    r[i].w := w;
    r[i].h := h;
    current_x := current_x + w;

    Inc(count);
    Inc(i);
  end;
  assert(count <= MAX_SPRITES);
  assert(max_w <= MAX_SPRITESHEET_W);
  assert(current_y + max_h <= MAX_SPRITESHEET_H);
  g_sys.render_unload_sprites(RENDER_SPR_GAME);
  g_sys.render_load_sprites(RENDER_SPR_GAME, count, @r[0], data, MAX_SPRITESHEET_W, current_y + max_h, $0, True);
  FreeMem(data);
  print_debug(DBG_SCREEN, 'sprites total_size %d count %d', [offset, count]);
end;

procedure video_set_sprite_pos_flags(const flags: Integer);
begin
  _spr_pos_flags := flags;
end;

procedure video_put_pixel(const x, y: Integer; const color: uint8_t);
begin
  g_res.vga[y * GAME_SCREEN_W + x] := color;
end;

end.
