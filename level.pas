unit level;

interface

procedure level_completed_bonuses_animation;
procedure level_player_death_animation;

implementation

uses
  util, quicksort, io, gamedefs, resources;

var
  _score_8_digits: Boolean := true; (* maximum score 99.999.999 *)
  _demo_inputs: Boolean := false;
  _expert: Boolean := true;
  _redraw_panel: Boolean := true;
  _undefined: Boolean := $55AA;

const
  next_level_tbl: array[0..0] of uint8_t = (
     $FF, $0C, $0B, $0A, $FF, $FF, $00, $FF, $FF, $0E
  );

procedure set_level_palette;
var
  palette_buffer: array[0..16 * 3 - 1] of uint8_t;
begin
  if g_options.hybrid_color and g_vars.level_num = 2 then
  begin
    memcpy(palette_buffer, palettes_tbl[2], 16 * 3);
    palette_buffer[4] := $05;
    palette_buffer[5] := $32;
    g_sys.set_screen_palette(@palette_buffer, 0, 16, 6);
    exit;
  end;
  g_sys.set_screen_palette(palettes_tbl[g_vars.level_num], 0, 16, 6);
end;

const
  level_height_tbl: array[0..15] of uint8_t = (
    $31, $68, $31, $2D, $80, $80, $80, $56, $6E, $0C, $18, $33, $33, $26, $AD,
    $54
  );

function load_level_data_get_tilemap_size(num: Integer; const lev, uni: uint8_pa): Integer;
var
  i, tilemap_size, offset: Integer;
  x: uint16_t;
begin
  g_vars.tilemap.h := level_height_tbl[num];
  tilemap_size := level_height_tbl[num] shl 8;
  g_vars.tilemap.size := tilemap_size;
  offset := 0:
  for i := 0 to 511 do
  begin
    if Odd(i) then
      continue;

    x := READ_LE_UINT16(@lev[tilemap_size + i]);
    if x = $FFFF then
      continue;

    if x < $100 then
      offset := offset + 128;
    else
    begin
      (* 'UNION' tile *)
    end;
  end;
  result := tilemap_size + 512 + offset;
end;

function level_check_tilemap_offset(offset: uint16_t): Boolean;
var
  x, y: uint8_t;
begin
  x := offset and 255;
  y := offset shr 8;
  if y >= g_vars.tilemap.h then
  begin
    print_debug(DBG_GAME, 'invalid tilemap offset %d (%d,%d)', [offset, x, y]);
    Result := false;
    Exit;
  end;
  Result := True;
end;

function level_get_tile(offset: uint16_t): uint8_t;
begin
  if level_check_tilemap_offset(offset) then
    Result := g_res.leveldat[offset]
  else
    Result := 0;
end;

procedure level_set_tile(offset: uint16_t; tile_num: uint8_t);
begin
  if level_check_tilemap_offset(offset) then
    g_res.leveldat[offset] := tile_num;
end;

procedure load_level_data_init_animated_tiles;
var
  i, j: Integer;
begin
  i := 0;
  while i < 256 do
  begin
    if (g_res.level.tile_attributes2[i] and $80 = 0) then (* not animated *)
    begin
      g_vars.tile_tbl1[i] := i;
      g_vars.tile_tbl2[i] := i;
      g_vars.tile_tbl3[i] := i;
      g_vars.animated_tile_flag_tbl[i] := 0;
      Inc(i);
    end
    else
    begin
      j := i;

      g_vars.tile_tbl1[i] := j;
      g_vars.tile_tbl2[i + 2] := j;
      g_vars.tile_tbl3[i + 1] := j;
      Inc(j);

      g_vars.tile_tbl1[i + 1] := j;
      g_vars.tile_tbl2[i] := j;
      g_vars.tile_tbl3[i + 2] := j;
      Inc(j);

      g_vars.tile_tbl1[i + 2] := j;
      g_vars.tile_tbl2[i + 1] := j;
      g_vars.tile_tbl3[i] := j;

      g_vars.animated_tile_flag_tbl[i] := 1;
      g_vars.animated_tile_flag_tbl[i + 1] := 1;
      g_vars.animated_tile_flag_tbl[i + 2] := 1;

      Inc(i, 3);
    end;
  end;
  g_vars.level_animated_tiles_current_tbl := g_vars.tile_tbl1;
end;

procedure load_level_data_init_transparent_tiles;
var
  tiles_offset, tiles_count: Integer;
  count: Integer;
  tiledat: uint8_pa;
  i, j: Integer;
  num: uint8_t;
  mask_opaque: uint8_t;
  mask_transparent: uint8_t;
begin
  tiles_offset := g_vars.tilemap.size + 512;
  tiles_count := (g_res.levellen - tiles_offset) div 128;
  count := 1;
  for i := 0 to tiles_count - 1 do
  begin
    num := i;
    tiledat := @g_res.leveldat[tiles_offset + num * 128];
    mask_opaque := $FF;
    mask_transparent := 0;
    for j := 0 to 127 {128 - 1} do
    begin
      mask_opaque := mask_opaque and tiledat[j];
      mask_transparent := mask_transparent or tiledat[j];
    end;
    if mask_transparent = 0 then
    else if mask_opaque = $FF then
      g_vars.tilemap.redraw_flag2 := 1
    else
    begin
      Inc(count);
      g_vars.tilemap.redraw_flag2 := 1;
    end;
  end;
  print_debug(DBG_GAME, 'load_level_data_init_transparent_tiles() count = %d', [count]);
end;

procedure load_level_data_fix_items_spr_num;
var
  i: Integer;
  offset: int16_t;
  num: uint16_t;
begin
  offset := g_res.level.items_spr_num_offset;
  for i := 0 to MAX_LEVEL_ITEMS - 1 do
  begin
    num := g_res.level.items_tbl[i].spr_num;
    if num <> $FFFF then
      g_res.level.items_tbl[i].spr_num := num - offset + 53;
  end;
  for i := 0 to MAX_LEVEL_PLATFORMS - 1 do
  begin
    num := g_res.level.platforms_tbl[i].spr_num;
    if num <> $FFFF then
      g_res.level.platforms_tbl[i].spr_num := num - offset + 53;
  end;
end;

procedure load_level_data_fix_monsters_spr_num;
var
  i: Integer;
  num: uint16_t;
begin
  if g_res.level.items_spr_num_offset <> $FFFF then
  begin
    for i := 0 to g_res.level.monsters_count - 1 do
    begin
      num := g_res.level.monsters_tbl[i].spr_num;
      if num <> $FFFF then
      begin
        if num >= g_res.level.monsters_spr_num_offset then
        begin
          num := num - g_res.level.monsters_spr_num_offset;
          num := num + g_res.spr_monsters_offset;
          g_res.level.monsters_tbl[i].spr_num := num;
        end
        else if num >= g_res.level.items_spr_num_offset then
        begin
          num := num - g_res.level.items_spr_num_offset;
          num := num + 53;
          g_res.level.monsters_tbl[i].spr_num := num;
        end;
      end;
    end;
  end;
  g_res.level.items_spr_num_offset := 53;
  g_res.level.monsters_spr_num_offset := g_res.spr_monsters_offset;
end;

procedure load_level_data_init_secret_bonus_tiles;
var
  i, count: Integer;
  bonus: level_bonus_p;
  offset: uint16_t;
  tile_num: uint8_t; 
begin
  count := 0;
  for i := 0 to MAX_LEVEL_BONUSES - 1 do
  begin
    bonus := @g_res.level.bonuses_tbl[i];
    offset := bonus.pos;
    if offset <> $FFFF then
    begin
      tile_num := level_get_tile(offset);
      level_set_tile(offset, bonus.tile_num0);
      bonus.tile_num1 := tile_num;
      Inc(count);
    end;
  end;
  g_vars.level_complete_secrets_count := count;
end;

function compare_level_item_x_pos(item1, item2: Pointer): Integer;
begin
  Result := level_item_p(item2).x_pos - level_item_p(item1).x_pos;
end;

procedure load_level_data_init_password_items;
var
  i, j, count: Integer;
  items_ptr_tbl: array[0..MAX_LEVEL_ITEMS - 1] of level_item_p;
  item: level_item_p;
  num: uint16_t;
  r: uint16_t;
begin
  count := 0;
  for i := 0 to MAX_LEVEL_ITEMS - 1 do
  begin
    item := @g_res.level.items_tbl[i];
    num := item.spr_num - 283;
    if num > 15 then (* not 0-9A-F *)
      continue;
    items_ptr_tbl[count] := item;
    Inc(count);
  end;
  if (count = 0) or (count and 3 <> 0) then
    exit;

  myqsort(items_ptr_tbl, count, sizeof(struct level_item_p), compare_level_item_x_pos);

  (* level password *)
  if _expert then
    r := random_get_number3(g_vars.level_num + 10)
  else
    r := random_get_number3(g_vars.level_num);

  j := 0;
  while j < count do
  begin
    for i := 0 to 3 {4 - 1} do
    begin
      item := items_ptr_tbl[j + i];
      item.spr_num := 283 + (r shr ((3 - i) * 4)) and 15;
    end;
    j := j + 4;
  end;
end;

procedure load_level_data_init_columns;
var
  i, w, h: Integer;
  p: uint8_pa;
  column: level_column_p;
  offset: uint16_t;
begin
  p := g_vars.columns_tiles_buf;
  for i := 0 to MAX_LEVEL_COLUMNS - 1 do
  begin
    column := @g_res.level.columns_tbl[i];
    if column.tilemap_pos = $FFFF then
      continue;

    offset := column.tilemap_pos - (column.y_target shl 8);
    h := column.y_target + column.h;
    w := column.w;
    WRITE_LE_UINT16(@p[0], offset);
    p := @p[2];
    p[0] := h;
    p := @p[1];
    p[0] := w;
    p := @p[1];
    for y := 0 to h - 1 do
    begin
      memcpy(p, g_res.leveldat + offset, w);
      p := @p[w];
      offset := offset + $100;
    end;
    column.tiles_offset_buf := @p[-g_vars.columns_tiles_buf - w];
  end;
  WRITE_LE_UINT16(@p[0], $FFFF);
  p := @p[2];
  assert(CPOINTER(p) - CPOINTER(g_vars.columns_tiles_buf) <= SizeOf(g_vars.columns_tiles_buf));
end;

procedure level_reset_columns_tiles;
var
  y, w, h: Integer;
  p: uint8_pa;
  offset: uint16_t;
begin
  p := @g_vars.columns_tiles_buf;
  while true do
  begin
    offset := READ_LE_UINT16(p);
    p := @p[2];
    if offset = $FFFF then
      break;

    h := p[0];
    p := @p[1];
    w := p[0];
    p := @p[1];
    for y := 0 to h - 1 do
    begin
      memcpy(@g_res.leveldat[offset], p, w);
      p := @p[w];
      offset := offset + $100;
    end;
  end;
end;

procedure load_level_data(const num: integer);
const
  level_height_tbl: array[0..] of uint8_t = (
    $31, $68, $31, $2D, $80, $80, $80, $56, $6E, $0C, $18, $33, $33, $26, $AD, $54
  );
var
  name: string;
  data: uint8_pa;
  level: integer;
  offset: integer;
  i, count: integer;
  item: level_item_t;
  spr_num: uint16_t;
begin
  name := Format('BACK%d.SQZ', [num_tbl[num]]); 
  data := load_file(name);
  if data <> nil then
  begin 
    video_copy_img(data); 
    FreeMem(data);
  end;
  memset(@g_vars.objects_tbl[0], 0, SizeOf(object_t) * OBJECTS_COUNT);
  if num < 9 then
    level := Ord('1') + num
  else
    level := Ord('A') + num - 9;

  name := Format('LEVEL%c.SQZ', [Chr(level)];
  FreeMem(g_res.leveldat);
  g_res.leveldat := load_file(name);
  g_res.levellen := g_uncompressed_size;
  offset := load_level_data_get_tilemap_size(num, g_res.leveldat, data);
  print_debug(DBG_GAME, 'tilemap offset %d', [offset]);
  load_leveldat(@g_res.leveldat[offset], 0);
  video_convert_tiles(@g_res.leveldat[g_vars.tilemap.size + 512], offset - (g_vars.tilemap.size + 512));
  print_debug(DBG_GAME, 'start_pos %d,%d', [g_res.level.start_x_pos, g_res.level.start_y_pos]);
  load_level_data_init_animated_tiles;
  load_level_data_init_transparent_tiles;
  if g_vars.level_num <> 15 then
    g_vars.snow.pattern := snow_pattern1_data
  else
    g_vars.snow.pattern := snow_pattern2_data;
  g_vars.snow.counter := 0;
  g_vars.tilemap_start_x_pos := g_res.level.start_x_pos;
  g_vars.tilemap_start_y_pos := g_res.level.start_y_pos;
  load_level_data_fix_items_spr_num;
  load_level_data_fix_monsters_spr_num;
  load_level_data_init_secret_bonus_tiles;
  load_level_data_init_password_items;
  g_res.restart := g_res.level;
  load_level_data_init_columns;
  count := 0;
  for i := 0 to MAX_LEVEL_ITEMS - 1 do
  begin
    item := @g_res.level.items_tbl[i];
    spr_num := item.spr_num;
    if (spr_num >= 110) and (spr_num <= 219) then
      if (spr_num >= 128) or (spr_num <= 117) then
        Inc(count); 
  end;
  g_vars.level_complete_bonuses_count := count;
  if (g_vars.level_num < 10) and (next_level_tbl[g_vars.level_num] <> $FF) then
  begin
    g_vars.level_complete_bonuses_count := g_vars.level_complete_bonuses_count * 2;
    g_vars.level_complete_secrets_count := g_vars.level_complete_secrets_count * 2;
  end;
end;

procedure level_draw_tile(const tile_num: integer; const x, y: integer);
var
  num: integer;
  tiledat: uint8_pa;
begin
  num := READ_LE_UINT16(@g_res.leveldat[g_vars.tilemap.size + tile_num * 2]);
  if num < $100 then
    tiledat := @g_res.leveldat[g_vars.tilemap.size + 512 + num * 128]
  else
    tiledat := @g_res.uniondat[(num - 256) * 128];
  video_draw_tile(tiledat, x * 16 - g_vars.tilemap.scroll_dx, y * 16 - g_vars.tilemap.scroll_dy);
end;

procedure level_update_tilemap;
var
  mask: uint8_t;
  offset: uint16_t;
  tilemap_w, tilemap_h: Integer;
  x, y: integer;
  tile_num, num: uint8_t;
begin
  if g_vars.snow.value >= 20 then
    mask := 1
  else
    maske := 3;
  Inc(g_vars.level_animated_tiles_counter); 
  if g_vars.level_animated_tiles_counter and mask = 0 then
  begin
    if g_vars.level_animated_tiles_current_tbl = g_vars.tile_tbl1 then
      g_vars.level_animated_tiles_current_tbl := g_vars.tile_tbl2
    else if g_vars.level_animated_tiles_current_tbl = g_vars.tile_tbl2 then
      g_vars.level_animated_tiles_current_tbl := g_vars.tile_tbl3;
    else if g_vars.level_animated_tiles_current_tbl = g_vars.tile_tbl3 then
      g_vars.level_animated_tiles_current_tbl := g_vars.tile_tbl1;
  end;
  video_copy_background;
  g_vars.tile_attr2_flags := 0;
  offset := (g_vars.tilemap.y shl 8) or g_vars.tilemap.x;
  tilemap_w := (TILEMAP_SCREEN_W div 16) + 1;
  tilemap_h := (TILEMAP_SCREEN_H div 16) + 1;
  if (g_vars.level_num = 9) then (* minotaur boss expects original screen resolution *)
  begin
    offset := 0;
    tilemap_w := 320 div 16;
    tilemap_h := (200 - PANEL_H) div 16;
  end;
  for y := 0 to tilemap_h - 1 do
  begin
    for x := 0 to tilemap_w - 1 do
    begin
      tile_num := level_get_tile(offset + x);
      g_vars.tile_attr2_flags := g_vars.tile_attr2_flags or g_res.level.tile_attributes2[tile_num];
      num := g_vars.level_animated_tiles_current_tbl[tile_num];
      level_draw_tile(num, x, y);
    end;
    offset := offset + 256;
  end;
end;

function level_adjust_hscroll_left: Boolean;
begin
  if g_vars.tilemap.x = 0 then
  begin
    Result := True;
    Exit;
  end;
  Dec(g_vars.tilemap.x);  
  Result := False;
end;

function tilemap_end_xpos: uint16_t;
var
  x: Integer;
begin
  if g_vars.objects_tbl[1].x_pos shr 4 > g_res.level.tilemap_w + 20 then
    x := 256 (* gate *)
  else
    x := g_res.level.tilemap_w + 20;
  Result := x - (TILEMAP_SCREEN_W div 16);
end;

function level_adjust_hscroll_right: Boolean;
begin
  if g_vars.tilemap.x >= tilemap_end_xpos then
  begin
    Result := True;
    Exit;
  end;
  Inc(g_vars.tilemap.x);
  Result := False;
end;

procedure level_adjust_x_scroll;
var
  x1, x2: Integer;
  tilemap_xpos: Integer;
  player_xpos: Integer;
  tilemap_xend: Integer;
  x_pos: Integer;
begin
  if (not g_options.dos_scrolling) and (g_vars.tilemap_noscroll_flag = 0) then
  begin
    x1 := TILEMAP_SCROLL_W * 2;
    x2 := TILEMAP_SCREEN_W - TILEMAP_SCROLL_W * 2;
    tilemap_xpos := (g_vars.tilemap.x shl 4) + g_vars.tilemap.scroll_dx;
    player_xpos := g_vars.objects_tbl[1].x_pos - tilemap_xpos;
    if player_xpos > x2 then
    begin
      tilemap_xpos := tilemap_xpos + (player_xpos - x2);
      tilemap_xend := tilemap_end_xpos shl 4;
      if tilemap_xpos > tilemap_xend then
        tilemap_xpos := tilemap_xend;
    end
    else if player_xpos < x1 then
    begin
      tilemap_xpos := tilemap_xpos + (player_xpos - x1);
      if tilemap_xpos < 0 then
        tilemap_xpos := 0;
    end;
    g_vars.tilemap.x := (tilemap_xpos shr 4);
    g_vars.tilemap.scroll_dx := (tilemap_xpos) and (15);
    g_vars.tilemap.scroll_dx := g_vars.tilemap.scroll_dx and not 1;
    g_vars.level_xscroll_center_flag := 0;
    Exit;
  end;

  x_pos := (g_vars.objects_tbl[1].x_pos shr 4) - g_vars.tilemap.x;
  if (x_pos >= (TILEMAP_SCREEN_W div 16)) or (g_vars.level_force_x_scroll_flag <> 0) or (g_vars.objects_tbl[1].x_velocity <> 0) then
  begin
    if g_vars.level_xscroll_center_flag <> 0 then
    begin
      if g_vars.level_xscroll_center_flag <> 1 then
      begin
        if x_pos < 15 then
          if not level_adjust_hscroll_left then
            Exit;
      end
      else
      begin
        if x_pos > 5 then
          if not level_adjust_hscroll_right then
            Exit;
      end;
      g_vars.level_xscroll_center_flag := 0;
    end
    else
    begin
      if g_vars.objects_tbl[1].x_velocity <> 0 then
      begin
        if g_vars.objects_tbl[1].x_velocity < 0 then
        begin
          if x_pos <= 4 then
            g_vars.level_xscroll_center_flag := 2;
        end
        else
        begin
          if x_pos >= 16 then
            g_vars.level_xscroll_center_flag := 1;
        end;
      end
      else
      begin
        if x_pos < 10 then
        begin
          if x_pos <= 4 then
            g_vars.level_xscroll_center_flag := 2;
        end
        else
        begin
          if x_pos >= 16 then
            g_vars.level_xscroll_center_flag := 1;
        end;
      end;
    end;
  end
  else
    g_vars.level_xscroll_center_flag := 0;
end;

function level_adjust_vscroll_down(const dl: Integer): Boolean;
var
  end_y: Integer;
begin
  end_y := g_vars.tilemap.h - (TILEMAP_SCREEN_H div 16);
  if g_vars.tilemap.y >= end_y then
  begin
    Result := False;
    Exit;
  end;

  Inc(g_vars.tilemap.redraw_flag1);
  g_vars.tilemap.scroll_dy := g_vars.tilemap.scroll_dy + dl;
  if g_vars.tilemap.scroll_dy < 16 then
  begin
    Result := True;
    Exit;
  end;

  g_vars.tilemap.scroll_dy := g_vars.tilemap.scroll_dy - 16;
  Inc(g_vars.tilemap.y);
  if g_vars.tilemap.y >= end_y then
    g_vars.tilemap.scroll_dy := 0;
  Result := True;
end;

function level_adjust_vscroll_up(const dl: Integer): Boolean;
begin
  if g_vars.tilemap.y = 0 then
  begin
    Result := False;
    Exit;
  end;

  Inc(g_vars.tilemap.redraw_flag1);
  g_vars.tilemap.scroll_dy := g_vars.tilemap.scroll_dy - dl;
  if g_vars.tilemap.scroll_dy >= 0 then
  begin
    Result := True;
    Exit;
  end;
  g_vars.tilemap.scroll_dy := g_vars.tilemap.scroll_dy + 16;
  Dec(g_vars.tilemap.y);
  Result := True;
end;

procedure level_adjust_y_scroll;
var
  player_yorigin_diff: Integer;
  bottom: Integer;
  dl, dy, index;
begin
  if (not g_vars.tilemap_adjust_player_pos_flag) and (g_res.level.scrolling_mask and 4 <> 0) then
  begin
    level_adjust_vscroll_down(1);
    Exit;
  end;

  if g_vars.objects_tbl[1].data.p.y_velocity = 0 then
    g_vars.level_yscroll_center_flag := 0;

  player_yorigin_diff := (g_vars.objects_tbl[1].y_pos shr 4) - g_vars.tilemap.y;
  if g_vars.objects_tbl[1].data.p.y_velocity <> 0 then
  begin
    if player_yorigin_diff >= 9 then
    begin
      g_vars.tilemap_yscroll_diff := 3;
      Inc(g_vars.level_yscroll_center_flag);
    end
    else if player_yorigin_diff <= 2 then
    begin
      g_vars.tilemap_yscroll_diff := 8;
      Inc(g_vars.level_yscroll_center_flag);
    end;
  end
  else
  begin
    if g_res.level.scrolling_mask and 1 = 0 then
    begin
      if player_yorigin_diff >= 10 then
      begin
        g_vars.tilemap_yscroll_diff := 9;
        Inc(g_vars.level_yscroll_center_flag);
      end
      else if player_yorigin_diff <= 3 then
      begin
        g_vars.tilemap_yscroll_diff := 8;
        Inc(g_vars.level_yscroll_center_flag);
      end;
    end
    else
    begin
      if player_yorigin_diff >= 8 then
      begin
        g_vars.tilemap_yscroll_diff := 7;
        Inc(g_vars.level_yscroll_center_flag);
      end
      else if player_yorigin_diff <= 5 then
      begin
        g_vars.tilemap_yscroll_diff := 6;
        Inc(g_vars.level_yscroll_center_flag);
      end;
    end;
  end;

  if g_vars.level_yscroll_center_flag = 0 then
    Exit;

  bottom := (g_res.level.scrolling_top + (TILEMAP_SCREEN_H div 16)) shl 4;
  if (g_vars.objects_tbl[1].y_pos > bottom) or (g_res.level.scrolling_top >= g_vars.tilemap.y - 1) then
  begin
    if g_vars.level_yscroll_center_flag = 0 then
      Exit;
    if g_vars.tilemap_yscroll_diff = player_yorigin_diff then
    begin
      g_vars.level_yscroll_center_flag := 0;
      Exit;
    end;
    if g_vars.tilemap_yscroll_diff < player_yorigin_diff then
    begin
      if (g_vars.objects_tbl[1].y_pos <= bottom) and (g_vars.tilemap.y > g_res.level.scrolling_top) then
      begin
        g_vars.level_yscroll_center_flag := 0;
        Exit;
      end;
      dl := 16;
      if not g_vars.tilemap_adjust_player_pos_flag then
      begin
        dy := g_vars.objects_tbl[1].y_pos - g_vars.tilemap.scroll_dy;
        index := dy - ((g_vars.tilemap.y + g_vars.tilemap_yscroll_diff) shl 4);
        if (index >= 0) and (index < 132) then
          dl := vscroll_offsets_data[index]
        else
        begin
          print_debug(DBG_GAME, 'Invalid scroll down delta %d', [index]);
          Exit;
        end;
      end;
      if not level_adjust_vscroll_down(dl) then
        g_vars.level_yscroll_center_flag := 0;
      Exit;
    end;
  end;
  dl := 16;
  if not g_vars.tilemap_adjust_player_pos_flag then
  begin
    dy := g_vars.objects_tbl[1].y_pos - g_vars.tilemap.scroll_dy;
    index := ((g_vars.tilemap.y + g_vars.tilemap_yscroll_diff) shl 4) - dy;
    if (index >= 0) and (index < 132) then
      dl := vscroll_offsets_data[index]
    else
    begin
      print_debug(DBG_GAME, 'Invalid scroll up delta %d', [index]);
      Exit;
    end;
  end;

  if not level_adjust_vscroll_up(dl) then
    g_vars.level_yscroll_center_flag := 0;
end;

procedure level_update_scrolling;
begin
  if g_vars.tilemap_noscroll_flag <> 0 then
    Exit;

  if g_res.level.scrolling_mask and 2 = 0 then
    level_adjust_x_scroll;
  level_adjust_y_scroll;
end;

procedure level_init_tilemap;
var
  i, x: Integer;
begin
  video_transition_close;
  g_vars.tilemap.x := 0;
  g_vars.tilemap.y := 0;
  g_vars.tilemap.scroll_dx := 0;
  g_vars.tilemap.scroll_dy := 0;
  g_vars.level_animated_tiles_current_tbl := g_vars.tile_tbl1;
  repeat
    g_vars.tilemap_adjust_player_pos_flag := true;
    level_update_scrolling;
    g_vars.tilemap_adjust_player_pos_flag := false;
  until g_vars.level_yscroll_center_flag or g_vars.level_xscroll_center_flag = 0;
  print_debug(DBG_GAME, 'init_tilemap x_pos %d y_pos %d scrolling $%x', [g_vars.tilemap.x, g_vars.tilemap.y, g_res.level.scrolling_mask]);
  if g_res.level.scrolling_mask and 2 = 0 then
  begin
    x := (g_vars.objects_tbl[1].x_pos shr 4) - g_vars.tilemap.x;
    if x >= 12 then
    begin
      for i := 0 to 9 {10 - 1} do
        level_adjust_hscroll_right;
    end;
  end;
  g_vars.tilemap.redraw_flag2 := 1;
  g_vars.tilemap.prev_x := _undefined;
  g_vars.tilemap.prev_y := _undefined;
  video_transition_open;
end;

procedure level_player_die;
begin
  g_vars.restart_level_flag := 2;
  if g_vars.player_lifes <> 0 then
  begin
    if g_options.cheats and CHEATS_UNLIMITED_LIFES = 0 then
    begin
      Dec(g_vars.player_lifes);
      g_vars.player_energy := 0;
    end;
  end
  else
    g_vars.player_death_flag := 1;
end;

procedure level_player_reset;
begin
  if g_vars.player_nojump_counter > 0 then
    Dec(g_vars.player_nojump_counter);

  g_vars.player_anim2_counter := 0;
  g_vars.player_tile_flags := 2;
  g_vars.player_prev_y_pos := g_vars.objects_tbl[1].y_pos;
end;

procedure level_init_object_hit_from_player_pos;
var
  obj: object_p;
begin
  obj := g_vars.current_hit_object;
  obj.x_pos := g_vars.objects_tbl[1].x_pos;
  obj.y_pos := g_vars.objects_tbl[1].y_pos;
  obj.spr_num := 53;
  Dec(obj);
  if CPOINTER(obj) < CPOINTER(@g_vars.objects_tbl[6]) then
    obj := @g_vars.objects_tbl[10];
  g_vars.current_hit_object := obj;
end;

procedure level_init_object_hit_from_xy_pos(const x_pos, y_pos: int16_t );
var
  obj: object_p;
begin
  obj := g_vars.current_hit_object;
  obj.x_pos := x_pos;
  obj.y_pos := y_pos;
  obj.spr_num := 53;
  Dec(obj);
  if CPOINTER(obj) < CPOINTER(@g_vars.objects_tbl[6]) then
    obj := @g_vars.objects_tbl[10];
  g_vars.current_hit_object := obj;
end;

procedure level_update_tile_type_2(const tile_flag: Boolean);
begin
  if g_vars.level_num = 14 then
  begin
    g_vars.player_death_flag := $FF;
    Exit;
  end;

  if tile_flag and (g_options.cheats and CHEATS_NO_HIT <> 0) then
    Exit;

  level_player_die;
  g_vars.restart_level_flag := 2;
end;

function level_get_tile_player_offset(const attr: uint8_t): Integer;
begin
  if attr and $30 = 0 then
  begin
    Result := attr;
    Exit;
  end;

  Result := (g_vars.objects_tbl[1].x_pos and 15) div 3;
  if attr and $10 <> 0 then
    Result := (attr and 15) + Result
  else
    Result := (attr and 15) - Result;
end;

procedure level_update_tile_attr1_helper(const offset: uint16_t);
var
  al: uint8_t;
  bx, dy, ax: Integer;
begin
  g_vars.objects_tbl[1].x_friction := 0;
  if g_vars.objects_tbl[1].data.p.y_velocity < 0 then
  begin
    g_vars.player_tile_flags := g_vars.player_tile_flags or 1;
    Exit;
  end;
  g_vars.player_gravity_flag := 0;
  g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos and not 15;
  al := level_get_tile(offset);
  al := g_res.level.tile_attributes3[al];
  if al <> 0 then
  begin
    dy := level_get_tile_player_offset(al);
    bx := g_vars.objects_tbl[1].data.p.y_velocity shr 4;
    if (bx > 0) and (dy >= bx) then
      dy := bx;
    g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos + dy;
  end
  else
  begin
    al := level_get_tile(offset - $100);
    al := g_res.level.tile_attributes3[al];
    if al <> 0 then
    begin
      ax := level_get_tile_player_offset(al);
      if ax < 16 then
      begin
        ax := ax - 16;
        g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos + ax;
      end;
    end;
  end;
  if g_vars.player_jumping_counter > 4 then
  begin
    level_init_object_hit_from_player_pos;
    dy := g_vars.objects_tbl[1].y_pos - g_vars.player_prev_y_pos;
    if (dy >= 32) and (g_vars.objects_tbl[1].data.p.y_velocity >= 80) then
    begin
      g_vars.player_prev_y_pos := g_vars.objects_tbl[1].y_pos;
      if (g_vars.player_jumping_counter >= 20) and (g_vars.objects_tbl[1].data.p.y_velocity > 160) then
        g_vars.shake_screen_counter := 8;
      if g_vars.player_jumping_counter > 10 then
      begin
        if g_res.level.scrolling_mask and 1 = 0 then
          g_vars.objects_tbl[1].data.p.y_velocity := -32;
        g_vars.objects_tbl[1].spr_num := (g_vars.objects_tbl[1].spr_num and $E000) or 12;
        g_vars.player_jumping_counter := 0;
        Exit;
      end;
    end;
  end;
  g_vars.objects_tbl[1].data.p.y_velocity := 0;
  level_player_reset;
end;

procedure level_update_tile_attr1_type_1(const offset: uint16_t);
begin
  level_update_tile_attr1_helper(offset);
end;

procedure level_update_tile_attr1_type_2(const offset: uint16_t);
begin
  level_update_tile_attr1_helper(offset);
  g_vars.objects_tbl[1].x_friction := 1;
end;

procedure level_update_tile_attr1_type_3(const offset: uint16_t);
begin
  level_update_tile_attr1_helper(offset);
  g_vars.objects_tbl[1].x_friction := 2;
end;

procedure level_update_tile_attr1_type_4(const offset: uint16_t);
begin
  level_update_tile_attr1_helper(offset);
  g_vars.objects_tbl[1].x_friction := 3;
end;

procedure level_update_tile_attr1_type_5(const offset: uint16_t);
begin
  g_vars.objects_tbl[1].x_friction := 0;
  if g_vars.player_action_counter = 0 then
    level_update_tile_attr1_helper(offset)
  else
    g_vars.player_tile_flags := g_vars.player_tile_flags or 1;
end;

procedure level_update_tile_attr1_type_0(const offset: uint16_t);
var
  al: uint8_t;
begin
  if g_vars.objects_tbl[1].data.p.y_velocity = 0 then
  begin
    al := g_res.level.tile_attributes3[level_get_tile(offset + $100)];
    if (al <> 0) and (level_get_tile_player_offset(al) < 16) then
    begin
      g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos + 16;
      level_update_tile_attr1_type_1(offset + $100);
      Exit;
    end;
  end;
  g_vars.player_tile_flags := g_vars.player_tile_flags or 1;
end;

var
  level_update_tile_attr2_type1_data: array[0..5] of int16_t = (
    0, 0, 0, 0, 0, 0
  );

procedure level_update_tile_attr2_type1;
var
  spr_num: uint8_t;
  bl, bh: uint8_t;
  offset: uint16_t;
  tile_num: uint8_t;
  dx: Integer;
begin
  if g_vars.objects_tbl[1].data.p.y_velocity <> 0 then
  begin
    g_vars.objects_tbl[1].data.p.y_velocity := 0;
    g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos and not 15;
    g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos + 16;
    Exit;
  end;

  spr_num := g_vars.objects_tbl[1].spr_num;
  if (spr_num = 10) or (spr_num = 21) then
    Exit;

  bh := (level_update_tile_attr2_type1_data[1] shr 4) and 255;
  bl := (level_update_tile_attr2_type1_data[0] shr 4) and 255;
  offset := (bh shl 8) or bl;
  tile_num := level_get_tile(offset);
  if g_res.level.tile_attributes0[tile_num] and 1 <> 0 then
  begin
    dx := 16;
    tile_num := level_get_tile(offset - 1);
    if g_res.level.tile_attributes0[tile_num] and 1 = 0 then
      dx := -dx;
    level_update_tile_attr2_type1_data[0] := level_update_tile_attr2_type1_data[0] + dx;
  end;
end;

procedure level_update_player_jump; forward;

procedure level_update_tile0(const offset: uint16_t);
var
  offset_nextline: uint16_t;
  tile_num: Integer;
  attr1: uint8_t;
  offs: uint16_t;
  al, ah: uint8_t;
  dx: Integer;
begin
  if g_vars.objects_tbl[1].y_pos <= -1 then
  begin
    level_update_player_jump;
    g_vars.player_tile_flags := $FF;
    Exit;
  end;

  offset_nextline := offset + $100;
  tile_num := level_get_tile(offset_nextline);
  attr1 := g_res.level.tile_attributes1[tile_num];
  if g_vars.decor_tile0_offset <> offset_nextline then
  begin
    (* update tiles below the player *)
    if g_vars.decor_tile0_offset <> _undefined then
    begin
      tile_num := level_get_tile(g_vars.decor_tile0_offset);
      while true do
      begin
        Dec(tile_num);
        if ((g_res.level.tile_attributes2[tile_num]) and ($20) = 0) then
        begin
          g_vars.decor_tile0_offset := _undefined;
          Break;
        end;
        level_set_tile(g_vars.decor_tile0_offset, tile_num);
      end;
    end;
    tile_num := level_get_tile(offset_nextline);
    if (g_res.level.tile_attributes2[tile_num]) and ($20) then
    begin
      g_vars.decor_tile0_offset := offset_nextline;
      Inc(tile_num);
      level_set_tile(g_vars.decor_tile0_offset, tile_num);
    end;
  end;

  case attr1 of
    0: level_update_tile_attr1_type_0(offset_nextline);
    1: level_update_tile_attr1_type_1(offset_nextline);
    2: level_update_tile_attr1_type_2(offset_nextline);
    3: level_update_tile_attr1_type_3(offset_nextline);
    4: level_update_tile_attr1_type_4(offset_nextline);
    5: level_update_tile_attr1_type_5(offset_nextline);
    6: level_update_tile_type_2(1); (* spikes *)
  else
    print_warning('Unhandled level_update_tile0 attr1 %d', [attr1]);
  end;

  if (offset < $100) or (g_vars.objects_tbl[1].data.p.y_velocity >= 0) then
    Exit;

  offs:= offset - $100;
  ah := level_get_tile(offs);
  al := level_get_tile(offs + $100);
  al := g_res.level.tile_attributes0[al];
  SWAP(ah, al);
  al := g_res.level.tile_attributes2[al] and 15;

  case al of
    0: ;
    1: level_update_tile_attr2_type1;
    2: level_update_tile_type_2(1);
  else
    print_warning('Unhandled level_update_tile0 attr2 %d', [al]);
  end;

  if (ah and 1 = 0) or (g_vars.objects_tbl[1].y_pos <= 0) then
    Exit;

  if g_vars.objects_tbl[1].x_velocity > 0 then
    dx := -1
   else
    dx := 1;
  offs := offs + dx;
  al := level_get_tile(offs + $100);
  al := g_res.level.tile_attributes0[al];
  if al <> 0 then
  begin
    dx := -dx;
    offs := offs + 2 * dx;
    al := level_get_tile(offs + $100);
    al := g_res.level.tile_attributes0[al];
    if al <> 0 then
      Exit;

  end;
  g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + 2 * dx;
end;

procedure level_update_tile_type_0(const offset: uint16_t);
var
  tile_num: Integer;
  i: Integer;
  p: fly_p;
begin
  tile_num := level_get_tile(offset);
  if g_res.level.tile_attributes2[tile_num] and $10 = 0 then
    Exit;

  for i := 0 to 19 {20 - 1} do
  begin
    p := @g_vars.fly_tbl[i];
    if p.x_pos <> _undefined then
      Continue;

    p.x_pos := g_vars.objects_tbl[1].x_pos shl 3;
    p.y_pos := g_vars.objects_tbl[1].y_pos shl 3;
    p.x_delta := 0;
    p.y_delta := 0;
    p.unk7 := 0;
    Break;
  end;
end;

procedure level_update_tile_type_1(const offset: uint16_t);
begin
  g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos - g_vars.objects_tbl[1].x_velocity shr 4;
  g_vars.objects_tbl[1].x_velocity := 0;
end;

procedure level_update_tile1(const offset: uint16_t);
var
  tile_num: Integer;
  tile_type: uint8_t;
begin
  tile_num := level_get_tile(offset);
  tile_type := g_res.level.tile_attributes0[tile_num];
  case tile_type of
    0: level_update_tile_type_0(offset);
    1: level_update_tile_type_1(offset);
    2: level_update_tile_type_2(1);
  else
    print_warning('Unhandled level_update_tile1 type %d', [tile_type]);
  end;
end;

procedure level_update_tile2(const offset: uint16_t);
var
  tile_num: Integer;
  tile_type: uint8_t;
begin
  tile_num := level_get_tile(offset);
  tile_type := g_res.level.tile_attributes0[tile_num];
  if (tile_type = 2) or (tile_type = 4) then
  begin
    if tile_type = 2 then
      level_update_tile_type_2(1);
    else
      print_warning('Unhandled level_update_tile2 type %d', [tile_type]);
  end;
end;

procedure level_reset_objects;
var
  obj: object_p;
begin
  memset(@g_vars.objects_tbl[1], 0, SizeOf(struct object_t) * (OBJECTS_COUNT - 1));
  for i := 0 to OBJECTS_COUNT - 1 do
  begin
    obj := @g_vars.objects_tbl[i];
    obj.spr_num := $FFFF;
    obj.hit_counter := 0;
  end;
  if g_options.start_xpos16 < 0 then
    g_vars.objects_tbl[1].x_pos := g_res.level.start_x_pos
  else
    g_vars.objects_tbl[1].x_pos := g_options.start_xpos16 shl 4;
  if g_options.start_ypos16 < 0 then
    g_vars.objects_tbl[1].y_pos := g_res.level.start_y_pos
  else
    g_vars.objects_tbl[1].y_pos := g_options.start_ypos16 shl 4;
end;

procedure level_reset;
var
  al, ah: uint8_t;
begin
  g_vars.tilemap_noscroll_flag := 0;
  g_vars.player_nojump_counter := 0;
  g_vars.player_action_counter := 0;
  g_vars.restart_level_flag := 0;
  g_vars.player_death_flag := 0;
  g_vars.level_completed_flag := 0;
  g_vars.light.palette_flag1 := 0;
  g_vars.light.palette_flag2 := 0;
  g_vars.player_flying_flag := False;
  g_vars.player_gravity_flag := 0;

  g_vars.objects_tbl[1].data.p.special_anim_num := 0;
  g_vars.tilemap.prev_x := _undefined;
  g_vars.current_hit_object := @g_vars.objects_tbl[6];
  level_reset_objects;
  set_level_palette;
  for i := 0 to 255 {256 - 1} do
  begin
    dh := random_get_number;
    al := random_get_number;
    (* this matches disassembly but is likely a typo and should rather be '(dh shl 8)) or (al' *)
    // g_vars.snow.random_tbl[i] := (al shl 8) or al;
    g_vars.snow.random_tbl[i] := (ah shl 8) or al; // SOS -> Changed
  end;
  for i := 0 to 19 {20 - 1} do
    g_vars.fly_tbl[i].x_pos := _undefined;
  level_reset_columns_tiles;
  for i := 0 to 19 {20 - 1} do
    g_vars.orb_tbl[i].x_pos := $FFFF;
  memset(@g_vars.boss_level5.leaf_tbl, $FF, SizeOf(g_vars.boss_level5.leaf_tbl));
  g_vars.player_energy := 3;
  memset(@g_vars.boss_level9, 0, SizeOf(g_vars.boss_level9));

  g_vars.decor_tile0_offset := _undefined;
  g_vars.tilemap_yscroll_diff := 0;
end;

function level_get_player_tile_pos: uint16_t;
var
  x, y: integer;
begin
  y := g_vars.objects_tbl[1].y_pos shr 4;
  x := g_vars.objects_tbl[1].x_pos shr 4;
  Result := (y shl 8) or x;
end;

function level_add_object75_score(const ref_obj: object_p;const num: integer): object_p;
var
  score_index: Ineger;
  item: level_item_p;
begin
  score_index := num - 74;
  if (score_index >= 0) and (score_index <= 16) then
    g_vars.score := g_vars.score + score_tbl[score_index];

  for i := 0 to 15 {16 - 1} do
  begin
    Result := @g_vars.objects_tbl[75 + i];
    if Result.spr_num = $FFFF then
    begin
      Result.spr_num := num;
      Result.x_pos := ref_obj.x_pos;
      Result.y_pos := ref_obj.y_pos;
      Result.data.t.counter := 44;
      if ref_obj >= @g_vars.objects_tbl[23] then
      begin
        item := ref_obj.data.t.ref;
        if item <> nil then
        begin
          assert((CPOINTER(item) >= CPOINTER(@g_res.level.items_tbl[0])) and (CPOINTER(item) < CPOINTER(g_res.level.items_tbl[MAX_LEVEL_ITEMS])));
          item.spr_num := $FFFF;
        end;
      end;
      Exit;
    end;
  end;
  Result :=  nil;
end;

procedure level_update_object_anim(anim: uint8_p);
var
  num: int16_t;
begin
  num := READ_LE_UINT16(anim);
  if num < 0 then
  begin
    Inc(anim, num);
    num := READ_LE_UINT16(anim);
  end;
  g_vars.player_current_anim_type := num shr 8;
  g_vars.objects_tbl[1].spr_num := num and $1FFF;
  if g_vars.objects_tbl[1].data.p.hdir < 0 then
    g_vars.objects_tbl[1].spr_num := g_vars.objects_tbl[1].spr_num or $8000;
  Inc(anim, 2);
  g_vars.objects_tbl[1].data.p.anim := anim;
end;

procedure level_update_objects_hit_animation;
var
  obj: object_p;
  num, i: Integer;
begin
  obj := g_vars.current_hit_object;
  for i := 0 to 4 {5 - 1} do
  begin
    num := (obj.spr_num and $1FFF) + 1;
    Dec(obj.y_pos);
    if num < 58 then
      obj.spr_num := num;
    else
      obj.spr_num := $FFFF;
    Dec(obj);
    if CPOINTER(obj) < CPOINTER(@g_vars.objects_tbl[6]) then
      obj := @g_vars.objects_tbl[10];
  end;
end;

procedure level_add_object23_bonus(x_vel, y_vel: Integer; count: Integer);
var
  counter, i: Integer;
  obj: object_p;
begin
  counter := 0;
  for i := 0 to 31 {32 - 1} do
  begin
    obj := @g_vars.objects_tbl[23 + i];
    if obj.spr_num = $FFFF then
    begin
      obj.spr_num := g_vars.current_bonus.spr_num;
      obj.hit_counter := 0;
      obj.data.t.counter := 198;
      obj.x_pos := g_vars.current_bonus.x_pos;
      obj.y_pos := g_vars.current_bonus.y_pos;
      obj.x_velocity := x_vel;
      obj.data.t.y_velocity := y_vel;
      obj.data.t.ref := 0;
      x_vel := -x_vel;
      Inc(counter);
      if counter and 1 = 0 then
      begin
        if counter > 12 then
          x_vel := 0;
        x_vel := x_vel - 16;
        y_vel := y_vel - 16;
      end;
      Dec(count);
      if count = 0 then
        Exit;
    end;
  end;
end;

function level_objects_collide(si, di: object_p): Boolean;
var
  dx, dy: Integer;
  num, a, d: Integer;
  tmpi: Integer;
  tmpobj: Integer;
  b: Integer;
begin
  dx := abs(si.x_pos - di.x_pos);
  if dx >= 64 then
  begin
    Result := False;
    Exit;
  end;

  dy := abs(si.y_pos - di.y_pos);
  if dy >= 70 then
  begin
    Result := False;
    Exit;
  end;

  num := si.spr_num;
  a := si.y_pos;
  d := di.y_pos;
  if a < d then
  begin
    num := di.spr_num;
    tmpi := a;
    a := d;
    d := tmpi;
    tmpobj := si;
    si := di;
    di := tmpobj;
  end;
  num := num and $1FFF;
  b := spr_size_tbl[num * 2 + 1];
  a := a - b;
  if a >= d then
  begin
    Result := False;
    Exit;
  end;

  if not g_vars.player_using_club_flag then
  begin
    d := d - a;
    if (g_vars.objects_tbl[1].data.p.y_velocity >= 128) or ((d <= b shr 1) and (si <> @g_vars.objects_tbl[1])) then
    begin
      Inc(g_vars.player_jump_monster_flag);
      g_vars.monster.collide_y_dist := d;
    end;
  end;
  d := si.x_pos - spr_offs_tbl[(si.spr_num and $1FFF) * 2];
  a := di.x_pos - spr_offs_tbl[(di.spr_num and $1FFF) * 2];
  b := spr_size_tbl[(di.spr_num and $1FFF) * 2];
  if a >= d then
  begin
    tmpi := a;
    a := d;
    d := tmpi;
    b := spr_size_tbl[(si.spr_num and $1FFF) * 2];
  end;
  if not g_vars.player_using_club_flag then
    b := b shr 1;
  Result := (a + b) > d;
end;

procedure level_monster_update_anim(const obj: object_p);
var
  p: uint8_p;
begin
  p := obj.data.m.anim;
  repeat
    Inc(p, 2);
  until READ_LE_UINT16(p) = $7D00;
  Inc(p, 2);
  obj.data.m.anim := p;
end;

procedure level_monster_die(const obj: object_p; const m: level_monster_p; const obj_player: object_p);
const
  data: array[0..5] of uint8_t = (
    1, 2, 3, 4, 6, 8
  );
var
  num, count: Integer;
  x_pos, y_pos: Integer;
  score_obj: object_p;
  dx, dy: Integer;
begin
  num := m.score + 74;

  count := data[(obj.data.m.hit_jump_counter shr 3) and 7];
  x_pos := obj.x_pos;
  y_pos := obj.y_pos;
  repeat
    score_obj := level_add_object75_score(obj, num);
    if score_obj <> nil then
      score_obj.data.t.counter := count shl 2;
    obj.y_pos := obj.y_pos + 7;
    obj.x_pos := obj.x_pos + 9;
    Dec(count);
  until count = 0;
  obj.x_pos := x_pos;
  obj.y_pos := y_pos;
  obj.data.m.state := $FF;
  if m.flags and 1 = 0 then
  begin
    g_vars.current_bonus.x_pos := obj.x_pos;
    g_vars.current_bonus.y_pos := obj.y_pos;
    g_vars.current_bonus.spr_num := $2046; (* bones *)
    level_add_object23_bonus(48, -128, 6);
  end
  else
  begin
    level_monster_update_anim(obj);
    if m.flags and not $37 <> $88 then
      m.flags := m.flags and not 8;
    dy := MinI(g_vars.player_club_power, 25);
    dy := (-dy) shl 3;
    obj.data.m.y_velocity := dy;
    dx := dy shr 1;
    if obj_player.spr_num and $8000 = 0 then
      dx := -dx;
    obj.data.m.x_velocity := dx;
  end;
end;

function level_collide_axe_monsters(const axe_obj: object_p): Boolean;
var
  i: Integer;
  obj: object_p;
  m: level_monster_p;
begin
  for i := 0 to MONSTERS_COUNT - 1 do
  begin
    obj := @g_vars.objects_tbl[11 + i];
    if obj.spr_num = $FFFF then
      Continue;
    if obj.data.m.state = $FF then
      Continue;
    m := obj.data.m.ref;
    if m.flags and $10 <> 0 then
      Continue;
    if not level_objects_collide(axe_obj, obj) then
      Continue;
    obj.data.m.flags := obj.data.m.flags or $40;
    obj.data.m.energy := obj.data.m.energy - g_vars.player_club_power;
    if obj.data.m.energy < 0 then
    begin
      play_sound(2);
      level_monster_die(obj, m, axe_obj);
    end
    else
      obj.x_pos := obj.x_pos - obj.data.m.x_velocity shr 2;
    axe_obj.spr_num := $FFFF;
    Result := True;
    Exit;
  end;
  Result := False;
end;

function level_get_random_bonus_spr_num: uint16_t;
begin
  while true do
  begin
    Result := random_get_number and $7F;
    if Result < $5F then
      Break;
  end;
  Result := Result + $2080;
end;

procedure level_add_bonuses_4x;
var
  x_vel, y_vel, i: Integer;
begin
  x_vel := 32;
  y_vel := -160;
  for i := 0 to 3 {4 - 1} do
  begin
    g_vars.current_bonus.spr_num := level_get_random_bonus_spr_num;
    level_add_object23_bonus(x_vel, y_vel, 4);
    x_vel := -x_vel;
    if x_vel >= 0 then
    begin
      x_vel := x_vel - 16;
      y_vel := y_vel - 16;
    end;
  end;
end;

function level_update_found_bonus_tile(const bonus: level_bonus_p): Boolean;
var
  bpos: uint16_t;
  ah: int8_t;
begin
  Result := False;
  bpos := bonus.pos;
  bonus.pos := $FFFF;
  level_set_tile(bpos, bonus.tile_num1);
  al := (bpos and $FF) - g_vars.tilemap.x;

  if (al < 0) or (al >= (TILEMAP_SCREEN_W div 16)) then
    Exit;

  ah := (bpos shr 8) - g_vars.tilemap.y;

  if (ah < 0) or (ah >= (TILEMAP_SCREEN_H div 16) + 1) then
    Exit;

  Result := False; // SOS
end;

var
  draw_counter: uint16_t = 0;

function level_handle_bonuses_found(const obj: object_p; const bonus: level_bonus_p): Boolean;
var
  bpos: uint16_t;
  x_pos, y_pos: Integer;
  num: Integer;
  diff: Integer;
  x_vel, count: Integer;
begin
  bpos := bonus.pos;
  y_pos := ((bpos shr 8) shl 4) + 8;
  x_pos := ((bpos and $FF) shl 4) + 12;
  level_init_object_hit_from_xy_pos(x_pos, y_pos);
  if bonus.count and $80 <> 0 then
  begin
    Dec(bonus.count); 
    if bonus.count and $80 <> 0 then
    begin
      Result := False;
	  Exit;
    end;
    g_vars.current_bonus.x_pos := (bpos and $FF) shl 4;
    g_vars.current_bonus.y_pos := (bpos shr 8) shl 4;
    num := 0;
    while true do
    begin
      num := random_get_number and 7;
      if num <> 0 then
        break;
    end;
    g_vars.current_bonus.spr_num := 110 + num;
    g_vars.current_bonus.y_pos := g_vars.current_bonus.y_pos - 112;
    level_add_object23_bonus(0, 0, 1);
    Inc(g_vars.level_current_secrets_count);  
  end
  else
  begin
    diff := abs(g_vars.level_draw_counter - draw_counter);
    draw_counter := g_vars.level_draw_counter;
    if diff < 6 then
    begin
      Result := True;
      Exit;
    end;
    g_vars.current_bonus.x_pos := (bpos and $FF) shl 4;
    g_vars.current_bonus.y_pos := (bpos shr 8) shl 4;
    count := 1;
    if bonus.count and $40 <> 0 then
    begin
      if bonus.count = 64 then
      begin
        bonus.count := 0;
        if g_vars.level_num = 3 then
          g_vars.current_bonus.spr_num := 306
        else if (g_vars.level_num = 7) or (g_vars.level_num = 6) then
          g_vars.current_bonus.spr_num := 300
        else
          g_vars.current_bonus.spr_num := 308;
        level_add_object23_bonus(32, -48, 2);
        if g_vars.level_num = 8 then
        begin
          g_vars.current_bonus.spr_num := 310;
          count := 2;
        end
        else
        begin
          g_vars.current_bonus.spr_num := 229;
          count := 4;
        end;
      end
      else
      begin
        if g_vars.level_num = 3 then
          g_vars.current_bonus.spr_num := 306
        else if (g_vars.level_num = 7) or (g_vars.level_num = 6) then
          g_vars.current_bonus.spr_num := 300
        else
          g_vars.current_bonus.spr_num := 308;
        level_add_object23_bonus(48, -96, 4);
        Dec(bonus.count); 
        if bonus.count and $80 = 0 then
          Result := True
        else
          Result := level_update_found_bonus_tile(bonus);
        Exit;
      end;
    end
    else
    begin
      g_vars.current_bonus.spr_num := level_get_random_bonus_spr_num;
    end;
    x_vel := 48;
    if CPOINTER(obj) < CPOINTER(@g_vars.objects_tbl[1]) then
    begin
      if g_vars.objects_tbl[1].data.p.hdir >= 0 then
        x_vel := -x_vel;
    end
    else if obj.x_velocity >= 0 then
      x_vel := -x_vel;
    level_add_object23_bonus(x_vel, -112, count);
    Dec(bonus.count); 
    if bonus.count and $80 = 0 then
    begin
      Result := True;
      Exit;
    end;
  end;
  Result := level_update_found_bonus_tile(bonus);
end;

static bool level_collide_axe_bonuses(struct object_t *obj)
begin
  const int obj_x := obj.x_pos shr 4;
  const int obj_y := obj.y_pos - 16;
  for i := 0 to MAX_LEVEL_BONUSES - 1 do
  begin
    struct level_bonus_t *bonus := @g_res.level.bonuses_tbl[i];
    if bonus.pos = $FFFF then
    begin
      continue;
    end;
    const int bonus_x := bonus.pos and $FF;
    if (abs(bonus_x - obj_x) > 1) then
    begin
      continue;
    end;
    const int bonus_y := bonus.pos shr 8;
    if (abs((bonus_y shl 4) - obj_y) >= 16) then
    begin
      continue;
    end;
    obj.spr_num := $FFFF;
    if (level_handle_bonuses_found(obj, bonus)) then
    begin
      continue;
    end;
    memset(g_vars.level_bonuses_count_tbl, 0, 80);
  count := 0: Integer;
    const uint16_t pos := bonus.pos;
    for j := 0 to MAX_LEVEL_BONUSES - 1 do
    begin
      struct level_bonus_t *bonus2 := @g_res.level.bonuses_tbl[j];
      if (bonus2.pos = $FFFF) or (bonus2.pos = pos) then
      begin
        continue;
      end;
      if (abs((bonus2.pos) and ($FF) - bonus_x) > 1) then
      begin
        continue;
      end;
      if (abs((bonus2.pos shr 8) - bonus_y) > 1) then
      begin
        continue;
      end;
      if g_vars.level_bonuses_count_tbl[j] = 0 then
      begin
        Inc(g_vars.level_bonuses_count_tbl[j]); 
        Inc(g_vars.level_current_secrets_count);  
        Inc(count); 
      end;
    end;
    if count = 0 then
    begin
      return true;
    end;
  end;
  return false;
end;

procedure level_update_objects_axe;
begin
  g_vars.player_using_club_flag := true;
  for i := 0 to 3 {4 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[2 + i];
    if obj.spr_num = $FFFF then
    begin
      continue;
    end;
    if (level_collide_axe_monsters(obj)) or (level_collide_axe_bonuses(obj)) then
    begin
      continue;
    end;
  end;
  if not g_vars.player_flying_flag then
  begin
    struct object_t *obj := @g_vars.objects_tbl[0];
    if obj.spr_num <> $FFFF then
    begin
      if (level_collide_axe_monsters(obj)) or (level_collide_axe_bonuses(obj)) then
      begin
        if g_vars.objects_tbl[1].data.p.y_velocity <> 0 then
        begin
          g_vars.objects_tbl[1].data.p.y_velocity := -80;
        end;
      end;
    end;
    g_vars.player_using_club_flag := false;
  end;
end;


static int level_get_tile_monster_offset(uint8_t tile_num, struct object_t *obj)
begin
  const uint8_t attr := g_res.level.tile_attributes3[tile_num];
  if ((attr) and ($30) = 0) then
  begin
    return attr;
  end;
  x := (obj.x_pos) and (15) / 3: Integer;
  if (attr) and ($10) then
  begin
    x := (attr) and (15) + x;
  end;
  else
  begin
    x := (attr) and (15) - x;
  end;
  return x;
end;

procedure level_update_monster_pos(struct object_t *obj, struct level_monster_t *m);
begin
  const uint16_t pos := ((obj.y_pos shr 4) shl 8)) or ((obj.x_pos shr 4);
  uint8_t dl := level_get_tile(pos);
  uint8_t dh := level_get_tile(pos - $100);
  x_vel := obj.data.m.x_velocity: Integer;
  if x_vel <> 0 then
  begin
    x_vel := (x_vel < 0) ? -1 : 1;
  end;
  uint8_t al := level_get_tile(pos + x_vel - $100);
  al := g_res.level.tile_attributes0[al];
  if ((m.flags) and ($40) <> 0) and ((m.flags) and ($80) <> 0) then
  begin
    if al <> 0 then
    begin
      obj.x_pos -:= obj.data.m.x_velocity shr 4;
    end;
  else
  begin
    monster_change_prev_anim(obj);
      obj.data.m.y_velocity := 0;
      m.flags &:=  not 0x80;
      obj.y_pos := obj.y_pos - 16;
    end;
  end;
  else
  begin
    if al <> 0 then
    begin
      if (m.flags) and ($40) then
      begin
        monster_change_next_anim(obj);
        m.flags := m.flags or $80;
        obj.data.m.y_velocity := -16;
        obj.x_pos +:= obj.data.m.x_velocity shr 2;
        exit;
      end;
      obj.data.m.x_velocity := -obj.data.m.x_velocity;
      obj.x_pos +:= obj.data.m.x_velocity shr 4;
    end;
    obj.y_pos := obj.y_pos - 16;
    SWAP(dl, dh);
    al := g_res.level.tile_attributes1[dl];
    if al = 0 then
    begin
      obj.y_pos := obj.y_pos + 16;
      dl := dh;
      al := g_res.level.tile_attributes1[dl];
      if al = 0 then
      begin
        if obj.data.m.y_velocity < 256 then
        begin
          obj.data.m.y_velocity := obj.data.m.y_velocity + 16;
        end;
        exit;
      end;
    end;
    const int dy := level_get_tile_monster_offset(dl, obj);
    obj.y_pos &:=  not 15;
    obj.y_pos := obj.y_pos + dy;
    if ((m.flags) and ($20) = 0) then
    begin
      y_vel := (-obj.data.m.y_velocity) shr 1: Integer;
      if (abs(y_vel) <= 32) then
      begin
        y_vel := 0;
      end;
      obj.data.m.y_velocity := y_vel;
    end;
  else
  begin
    obj.data.m.y_velocity := 0;
  end;
end;
  end;

extern void boss_update;

extern void monster_func1(int type, struct object_t *obj); (* update *)
extern bool monster_func2(int type, struct level_monster_t *m); (* init *)

procedure level_update_objects_monsters;
begin
  boss_update;
  for i := 0 to MONSTERS_COUNT - 1 do
  begin
    struct object_t *obj := @g_vars.objects_tbl[11 + i];
    if obj.spr_num = $FFFF then
    begin
      continue;
    end;
    print_debug(DBG_GAME, 'monster #%d pos %d,%d spr %d', i, obj.x_pos, obj.y_pos, obj.spr_num);
    obj.y_pos +:= obj.data.m.y_velocity shr 4;
    if obj.data.m.x_velocity <> -1 then
    begin
      obj.x_pos +:= obj.data.m.x_velocity shr 4;
    end;
    struct level_monster_t *m := obj.data.m.ref;
    if (m.flags) and (8) then
    begin
      level_update_monster_pos(obj, m);
    end;
    const uint8_t *p := obj.data.m.anim;
    int16_t num;
    while true do
    begin
      num := READ_LE_UINT16(p);
      if num >= 0 then
      begin
        break;
      end;
      p := p + num;
    end;
    uint16_t dx := g_res.spr_monsters_offset + (num) and ($1FFF);
    g_vars.monster.hit_mask := ((num shr 8)) and ($E0)) or ((g_vars.player_hit_monster_counter) and ($FF);
    if g_vars.player_hit_monster_counter = 0 then
    begin
      obj.data.m.anim := p + 2;
    end;
  else
  begin
    if g_vars.player_hit_monster_counter = 7 then
      begin
        g_vars.shake_screen_counter := 9;
      end;
      const uint16_t *q := monster_spr_tbl;
      const uint16_t *end := @monster_spr_tbl[48];
      dx := dx and $1FFF;
      while q < end do
      begin
        if dx < q[0] then
        begin
          obj.data.m.anim := p + 2;
          break;
        end;
        if dx <= q[1] then
        begin
          dx := q[2] + 53;
          break;
        end;
        q := q + 3;
      end;
      if q >= end then
      begin
        print_warning('level_update_objects_monsters spr %d hit %d not found', dx, g_vars.player_hit_monster_counter);
        continue;
      end;
    end;
    dx := dx and $1FFF;
    if obj.data.m.x_velocity < 0 then
    begin
      dx := dx or $8000;
    end;
    obj.spr_num := obj.spr_num and $6000;
    obj.spr_num := obj.spr_num or dx;
    const int type := (m.type) and ($7F);
    monster_func1(type, obj);
  end;
  for i := 0 to g_res.level.monsters_count - 1 do
  begin
    struct level_monster_t *m := @g_res.level.monsters_tbl[i];
    if (m.spr_num <> $FFFF) and ((m.flags) and (4) = 0) and ((_expert) or ((m.type) and ($80) = 0)) then
    begin
      const int type := m.monster_type and $7F;
      if (not monster_func2(type, m)) then
      begin
        continue;
      end;
      (* monster type *)
      const uint8_t *p := monster_anim_tbl;
      const uint8_t *end := @monster_anim_tbl[1100];
    do
      begin
        p := p + 2;
      end; while (p < end) and ((READ_LE_UINT16(p) <> $7D01) or (READ_LE_UINT16(p + 2) <> type));
      p := p + 4;
      (* monster sprite *)
      const int spr_num := m.spr_num - g_res.spr_monsters_offset;
      while (p < end) and (READ_LE_UINT16(p) <> spr_num) do
      begin
        p := p + 2;
      end;
      if p >= end then
      begin
        print_warning('level_update_objects_monsters type %d spr %d not found', type, spr_num);
        continue;
      end;
      g_vars.monster.current_object.data.m.anim := p;
    end;
  end;
end;

procedure level_update_objects_club_projectiles;
begin
  for i := 0 to 3 {4 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[2 + i];
    if obj.spr_num = $FFFF then
    begin
      continue;
    end;
    if ((obj.spr_num) and ($2000) = 0) then
    begin
      obj.spr_num := $FFFF;
      continue;
    end;
    obj.x_pos +:= obj.x_velocity shr 4;
    obj.y_pos +:= obj.data.c.y_velocity shr 4;
    const uint8_t *anim := obj.data.c.anim;
    int16_t num := READ_LE_UINT16(anim);
    if num < 0 then
    begin
      anim := anim + num;
      num := READ_LE_UINT16(anim);
    end;
    obj.data.c.anim := anim + 2;
    obj.spr_num := num) or (((obj.x_velocity < 0) ? $8000 : 0);
    case obj.x_friction  of
    begin
      0:
      obj.data.c.y_velocity := obj.data.c.y_velocity + 32;
      break;
    1:
      obj.data.c.y_velocity := obj.data.c.y_velocity - 16;
      break;
    default:
      print_warning('Unhandled level_update_objects_club_projectiles type %d', obj.x_friction);
      break;
    end;
  end;
end;

procedure level_update_objects_bonuses;
begin
  for i := 0 to 31 {32 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[23 + i];
    if obj.spr_num = $FFFF then
    begin
      continue;
    end;
    Dec(obj.data.t.counter);  
    if obj.data.t.counter = 0 then
    begin
      obj.hit_counter := 15;
      continue;
    end;
    if obj.data.t.counter < 0 then
    begin
      if obj.hit_counter = 0 then
      begin
        obj.spr_num := $FFFF;
      end;
      continue;
    end;
    obj.x_pos +:= obj.x_velocity shr 4;
    if obj.x_pos < 0 then
    begin
      obj.x_pos := 0;
      obj.x_velocity := -obj.x_velocity;
    end;
    obj.y_pos := obj.y_pos + (obj.data.t.y_velocity shr 4);
    const int dy := obj.data.t.y_velocity + 9;
    if dy < 256 then
    begin
      obj.data.t.y_velocity := dy;
    end;
    const int num := obj.spr_num and $1FFF;
    if num = 229 then
    begin
      continue;
    end;
    if (num = 300) or (num = 306) or (num = 308) or (num = 310) then
    begin
      if obj.data.t.counter > 50 then
      begin
        obj.data.t.counter := 50;
      end;
      continue;
    end;
    const uint16_t pos := ((obj.y_pos shr 4) shl 8)) or ((obj.x_pos shr 4);
    if dy > 0 then
    begin
      const int tile_num := level_get_tile(pos);
      uint8_t al := g_res.level.tile_attributes1[tile_num];
      if al <> 0 then
      begin
        (* bounce on the ground *)
        obj.data.t.y_velocity := -obj.data.t.y_velocity;
        obj.data.t.y_velocity := obj.data.t.y_velocity shr 1;
        const bool x_direction := (obj.x_velocity < 0);
        const int dx := (obj.x_velocity < 0) ? -8 : 8;
        obj.x_velocity := obj.x_velocity - dx;
        if (x_direction <> (obj.x_velocity < 0)) then
        begin
          obj.x_velocity := 0;
        end;
      end;
    end;
  else
  begin
    const int tile_num := level_get_tile(pos - $100);
      uint8_t al := g_res.level.tile_attributes0[tile_num];
      if al <> 0 then
      begin
        obj.x_velocity := -obj.x_velocity;
        obj.x_pos +:= obj.x_velocity shr 4;
      end;
    end;
    if (g_vars.level_draw_counter) and (1) then
    begin
      continue;
    end;
    if obj.x_velocity = 0 then
    begin
      continue;
    end;
    if num < 73 then
    begin
      obj.spr_num := num + 1;
  end
  else if num = 73 then
  begin
    obj.spr_num := 70;
  end;
end;
  end;

procedure level_update_objects_bonus_scores;
begin
  for i := 0 to 15 {16 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[75 + i];
    if obj.spr_num <> $FFFF then
    begin
      Dec(obj.y_pos); 
      Dec(obj.data.t.counter);  
      if obj.data.t.counter = 0 then
      begin
        obj.spr_num := $FFFF;
      end;
    end;
  end;
end;

static bool level_update_objects_decors_helper(struct object_t *obj)
begin
  if g_vars.level_force_x_scroll_flag <> 0 then
  begin
    return false;
  end;
  if obj.y_pos <= g_vars.objects_tbl[1].y_pos then
  begin
    return false;
  end;
  const int prev_y_pos := g_vars.objects_tbl[1].y_pos;
  if g_vars.current_platform_dy >= 0 then
  begin
    g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos + g_vars.current_platform_dy;
  end;
  const int prev_spr_num := g_vars.objects_tbl[1].spr_num;
  g_vars.objects_tbl[1].spr_num := 7;
  const bool ret := level_objects_collide(@g_vars.objects_tbl[1], obj);
  g_vars.objects_tbl[1].y_pos := prev_y_pos;
  g_vars.objects_tbl[1].spr_num := prev_spr_num;
  if not ret then
  begin
    return false;
  end;
  g_vars.level_force_x_scroll_flag := 1;
  g_vars.objects_tbl[1].x_friction := 0;
  g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + g_vars.current_platform_dx;
  level_player_reset;
  const int y := obj.y_pos - spr_size_tbl[(obj.spr_num) and ($1FFF) * 2 + 1];
  if g_vars.objects_tbl[1].y_pos > y then
  begin
    g_vars.objects_tbl[1].y_pos := y + 1;
    g_vars.objects_tbl[1].data.p.y_velocity := 1;
  end;
  else
  begin
    g_vars.objects_tbl[1].data.p.y_velocity := g_vars.current_platform_dy shl 4;
  end;
  return true;
end;

procedure level_update_objects_decors;
begin
  g_vars.level_force_x_scroll_flag := 0;
  count := 7: Integer;
  struct object_t *obj := @g_vars.objects_tbl[91];
  for i := 0 to MAX_LEVEL_PLATFORMS - 1 do
  begin
    struct level_platform_t *platform := @g_res.level.platforms_tbl[i];
    if platform.spr_num = $FFFF then
    begin
      continue;
    end;
    if ((platform.flags) and (15) = 8) then
    begin
      g_vars.current_platform_dx := 0;
      platform.y_pos := platform.y_pos - platform.type8.y_delta;
      if platform.type8.state = 0 then
      begin
        a := platform.type8.y_delta - 8: Integer;
        if a < 0 then
        begin
          a := 0;
          platform.type8.y_velocity := 0;
        end;
        platform.type8.y_delta := a;
        if (platform.flags) and ($40) then (* player on the platform *)
        begin
          if (platform.type8.y_velocity <> 0) or (--platform.type8.counter = 0) then
          begin
            platform.type8.state := 1;
            platform.type8.y_velocity := 0;
          end;
        end;
  end
  else if platform.type8.state = 1 then
  begin
    y := platform.type8.y_velocity: Integer;
        if y < 192 then
        begin
          platform.type8.y_velocity := platform.type8.y_velocity + 8;
        end;
        y := y shr 4;
        g_vars.current_platform_dy := y;
        platform.type8.y_delta := platform.type8.y_delta + y;
        const int tile_x :=  platform.x_pos shr 4;
        const int tile_y := (platform.y_pos + platform.type8.y_delta) shr 4;
        const int y2 := g_vars.tilemap.h - 1 - tile_y;
        if y2 < 0 then
        begin
          if ((-y2) >= 3) then
          begin
            platform.type8.state := 2;
            platform.type8.counter := 22;
          end;
        end;
  else
  begin
    const uint8_t tile_num := level_get_tile((tile_y shl 8)) or (tile_x);
          const uint8_t tile_attr1 := g_res.level.tile_attributes1[tile_num];
          if (tile_attr1 <> 0) and (tile_attr1 <> 6) then
          begin
            platform.type8.state := 2;
            platform.type8.counter := 22;
          end;
        end;
  end
  else if platform.type8.state = 2 then
  begin
    if ((platform.flags) and ($40) = 0) and (--platform.type8.counter = 0) then
        begin
          platform.type8.state := 0;
          platform.type8.counter := platform.type8.unk9;
        end;
      end;
      platform.y_pos := platform.y_pos + platform.type8.y_delta;
    end;
  else
  begin
    g_vars.current_platform_dx := 0;
      g_vars.current_platform_dy := 0;
      if (platform.other.velocity <> 0) or (platform.other.max_velocity < 0) or ((platform.flags) and ($C0) <> 0) then
      begin
        if platform.other.max_velocity > platform.other.velocity then
        begin
          Inc(platform.other.velocity); 
  end
  else if platform.other.max_velocity < platform.other.velocity then
  begin
    Dec(platform.other.velocity); 
  end;
  al := platform.other.velocity: Integer;
  ah := platform.other.velocity: Integer;
        const int type := platform.flags and 7;
        if type = 0 then
        begin
          al := 0;
          ah := -ah;
  end
  else if type = 1 then
  begin
    ah := -ah;
  end
  else if type = 2 then
  begin
    ah := 0;
  end
  else if type = 4 then
  begin
    al := 0;
  end
  else if type = 5 then
  begin
    al := -al;
  end
  else if type = 6 then
  begin
    al := -al;
          ah := 0;
  end
  else if type = 7 then
  begin
    al := -al;
          ah := -ah;
        end;
        g_vars.current_platform_dx := al;
        platform.x_pos := platform.x_pos + al;
        g_vars.current_platform_dy := ah;
        platform.y_pos := platform.y_pos + ah;
        if platform.other.max_velocity = platform.other.velocity then
        begin
          uint16_t ax := platform.other.counter + 1;
          if platform.other.unkA = ax then
          begin
            platform.other.max_velocity := -platform.other.max_velocity;
            ax := 0;
          end;
          platform.other.counter := ax;
        end;
      end;
    end;
    const int x_pos := platform.x_pos - (g_vars.tilemap.x shl 4);
    if (x_pos >= TILEMAP_SCREEN_W + 32) or (x_pos <= -32) then
    begin
      continue;
    end;
    const int y_pos := platform.y_pos - (g_vars.tilemap.y shl 4);
    if (y_pos >= TILEMAP_SCREEN_H + 32) or (y_pos <= -32) then
    begin
      continue;
    end;
    obj.x_pos := platform.x_pos;
    obj.y_pos := platform.y_pos;
    obj.spr_num := platform.spr_num;
    obj.data.t.ref := platform;
    if g_vars.objects_tbl[1].data.p.y_velocity > -16 then
    begin
      platform.flags := platform.flags or $40;
      if (level_update_objects_decors_helper(obj)) then
      begin
        Inc(obj); 
        Dec(count); 
        if count = 0 then
        begin
          exit;
        end;
        continue;
      end;
    end;
    platform.flags &:=  not 0x40;
    obj.y_pos := obj.y_pos - 2;
    Inc(obj); 
    Dec(count); 
    if count = 0 then
    begin
      exit;
    end;
  end;
do
  begin
    obj.spr_num := $FFFF;
    Inc(obj); 
  end; while (--count <> 0);
end;

procedure level_update_player_x_velocity;
begin
  left := false: boolean;
  int x_vel := g_vars.objects_tbl[1].x_velocity;
  if x_vel < 0 then
  begin
    x_vel := -x_vel;
    left := true;
  end;
  x_vel -:= 12 shr g_vars.objects_tbl[1].x_friction;
  if x_vel < 0 then
  begin
    x_vel := 0;
  end;
  if left then
  begin
    x_vel := -x_vel;
  end;
  g_vars.objects_tbl[1].x_velocity := x_vel;
end;

procedure level_update_player_hdir_x_velocity(int x_vel);
begin
  int16_t f := 0;
  if g_vars.input.key_hdir then
  begin
    f := g_vars.objects_tbl[1].data.p.hdir shl 4;
  end;
  f := f shr g_vars.objects_tbl[1].x_friction;
  const int16_t dx := g_vars.objects_tbl[1].x_velocity + f;
  if dx < x_vel then
  begin
    x_vel := -x_vel;
    if dx > x_vel then
    begin
      x_vel := dx;
    end;
  end;
  g_vars.objects_tbl[1].x_velocity := x_vel;
end;

procedure level_update_screen_x_velocity;
begin
  if ((g_options.cheats) and (CHEATS_NO_WIND) = 0) then
  begin
    g_vars.objects_tbl[1].x_velocity -:= g_vars.snow.value shr 3;
  end;
  if g_vars.objects_tbl[1].x_velocity < -96 then
  begin
    g_vars.objects_tbl[1].x_velocity := -96;
  end;
end;

procedure level_update_player_y_velocity(int y_vel);
begin
  f := 16: Integer;
  if g_vars.player_gravity_flag = 1 then
  begin
    f := 4;
    y_vel := y_vel shr 3;
  end;
  const int y := g_vars.objects_tbl[1].data.p.y_velocity + f;
  if y < y_vel then
  begin
    y_vel := y;
  end;
  g_vars.objects_tbl[1].data.p.y_velocity := y_vel;
end;

procedure level_update_player_jump;
begin
  level_update_player_hdir_x_velocity(80);
  level_update_player_y_velocity(192);
  uint8_t num;
  if g_vars.player_flying_flag then
  begin
    num := 45;
    if g_vars.objects_tbl[1].data.p.y_velocity >= 0 then
    begin
      Inc(num); 
    end;
  end;
  else
  begin
    if g_vars.objects_tbl[1].data.p.y_velocity <= 0 then
    begin
      exit;
    end;
    g_vars.player_nojump_counter := 6;
    if g_vars.player_anim_0x40_flag <> 0 then
    begin
      exit;
    end;
    num := 12;
    if g_vars.player_jumping_counter >= 12 then
    begin
      Inc(num); 
    end;
  end;
  g_vars.objects_tbl[1].spr_num := num) or (((g_vars.objects_tbl[1].data.p.hdir < 0) ? $8000 : 0);
end;

static const uint8_t *level_update_player_anim1_num(uint8_t num, uint16_t anim)
begin
  assert((anim) and (1) = 0);
  assert(anim = num * 2);
  if g_vars.objects_tbl[1].data.p.special_anim_num <> num then
  begin
    g_vars.objects_tbl[1].data.p.special_anim_num := num;
    g_vars.objects_tbl[1].data.p.anim := object_anim_tbl[anim / 2];
  end;
  return g_vars.objects_tbl[1].data.p.anim;
end;

static const uint8_t *level_update_player_anim2_num(uint8_t num, uint16_t anim)
begin
  assert((anim) and (1) = 0);
  assert(anim = num * 2);
  if g_vars.objects_tbl[1].data.p.current_anim_num <> num then
  begin
    g_vars.objects_tbl[1].data.p.current_anim_num := num;
    g_vars.objects_tbl[1].data.p.anim := object_anim_tbl[anim / 2];
  end;
  return g_vars.objects_tbl[1].data.p.anim;
end;

static struct object_t *level_find_object_club_projectile
begin
  for i := 0 to 3 {4 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[2 + i];
    if obj.spr_num = $FFFF then
    begin
      return obj;
    end;
  end;
  return 0;
end;

procedure level_update_player_anim_3_6_7(uint8_t al);
begin
  const uint8_t *p := level_update_player_anim2_num(al, al * 2);
  level_update_object_anim(p);
  level_update_player_x_velocity;
  if g_vars.player_moving_counter < UCHAR_MAX then
  begin
    Inc(g_vars.player_moving_counter);  
  end;
  al := club_anim_tbl[g_vars.player_club_type].power;
  if g_vars.player_club_powerup_duration <> 0 then
  begin
    al := al shl 2;
  end;
  g_vars.player_club_power := al;
  g_vars.player_anim_0x40_flag := (g_vars.player_current_anim_type) and ($40)) xor ($40;
  if g_vars.player_anim_0x40_flag = 0 then
  begin
    g_vars.player_club_anim_duration := club_anim_tbl[g_vars.player_club_type].a;
    if g_vars.player_club_type = 0 then
    begin
      play_sound(5);
  end
  else if g_vars.player_club_type = 1 then
  begin
    play_sound(0);
  end;
  else
  begin
    play_sound(10);
  end;
    int16_t dy := 0;
    al := g_vars.objects_tbl[1].data.p.current_anim_num;
    if al <> 6 then
    begin
      dy := -32;
      if al <> 3 then
      begin
        dy := -48;
        if (g_vars.level_draw_counter) and (3) then
        begin
          level_init_object_hit_from_player_pos;
        end;
      end;
    end;
    if g_vars.level_force_x_scroll_flag = 0 then
    begin
      (* off the ground when using the club *)
      g_vars.objects_tbl[1].data.p.y_velocity := g_vars.objects_tbl[1].data.p.y_velocity + dy;
    end;
    al := club_anim_tbl[g_vars.player_club_type].c;
    if (al) and (1) then
    begin
      (* club with projectile *)
      struct object_t *obj := level_find_object_club_projectile;
      if obj then
      begin
        obj.x_friction := (al shr 1)) and (3;
        const uint8_t *p := club_anim_tbl[g_vars.player_club_type].anim;
      do
        begin
          p := p + 2;
        end; while (READ_LE_UINT16(p) <> $55AA);
        p := p + 6;
        obj.data.c.anim := p;
  num := READ_LE_UINT16(p): Integer;
        int16_t y_vel := READ_LE_UINT16(p - 2);
        int16_t x_vel := READ_LE_UINT16(p - 4);

        obj.data.c.y_velocity := y_vel;
        if g_vars.objects_tbl[1].data.p.hdir < 0 then
        begin
          num := num or $8000;
          x_vel := -x_vel;
        end;
        obj.spr_num := num;
        obj.x_velocity := x_vel;
        obj.x_pos := g_vars.objects_tbl[1].x_pos + (x_vel shr 4);
        obj.y_pos := g_vars.objects_tbl[1].y_pos + (y_vel shr 4);
        g_vars.objects_tbl[0].spr_num := $FFFF;
        exit;
      end;
    end;
    if g_vars.player_jumping_counter <> 0 then
    begin
      g_vars.objects_tbl[0].spr_num := $FFFF;
      exit;
    end;
  end;
  const uint16_t spr_num := g_vars.objects_tbl[1].spr_num;
  p := club_anim_tbl[g_vars.player_club_type].anim;
  while (READ_LE_UINT16(p) <> $55AA) do
  begin
    if (READ_LE_UINT16(p) = (spr_num) and ($1FFF)) then
    begin
      int16_t num := READ_LE_UINT16(p + 2);
      int16_t x := READ_LE_UINT16(p + 4);
      if (spr_num) and ($8000) then
      begin
        x := -x;
      end;
      int16_t y := READ_LE_UINT16(p + 6);
      g_vars.objects_tbl[0].spr_num := num) or ((spr_num) and ($8000);
      g_vars.objects_tbl[0].x_pos := g_vars.objects_tbl[1].x_pos + (g_vars.objects_tbl[1].x_velocity shr 4) - x;
      g_vars.objects_tbl[0].y_pos := g_vars.objects_tbl[1].y_pos + (g_vars.objects_tbl[1].data.p.y_velocity shr 4) - y;
      break;
    end;
    p := p + 8;
  end;
end;

procedure level_update_player_anim_0(uint8_t al);
begin
  if g_vars.player_anim_0x40_flag <> 0 then
  begin
    level_update_player_anim_3_6_7(g_vars.objects_tbl[1].data.p.current_anim_num);
    exit;
  end;
  g_vars.player_runup_counter := 0;
  level_update_screen_x_velocity;
  level_update_player_x_velocity;
  if (g_vars.level_force_x_scroll_flag = 0) and (g_vars.objects_tbl[1].data.p.y_velocity <> 0) then
  begin
    if g_vars.player_anim2_counter > 4 then
    begin
      level_update_screen_x_velocity;
    end;
    exit;
  end;
  const int x_vel := abs(g_vars.objects_tbl[1].x_velocity);
  if x_vel >= 8 then
  begin
    const bool same_direction := ((g_vars.objects_tbl[1].spr_num) and ($8000) <> 0)) and ((g_vars.objects_tbl[1].x_velocity < 0);
    if same_direction then
    begin
      const uint8_t *anim := level_update_player_anim1_num(18, 36);
      level_update_object_anim(anim);
      if ((g_vars.level_draw_counter) and (3) = 0) then
      begin
        level_init_object_hit_from_player_pos;
      end;
      g_vars.objects_tbl[1].data.p.current_anim_num := 0;
      exit;
    end;

  end
  else if x_vel = 0 then
  begin
    if g_vars.player_moving_counter >= 30 then
    begin
      if ((g_vars.input.key_right) and (g_vars.input.key_left) = 0) then
      begin
        (* player stopped moving, show exhausted animation *)
        g_vars.player_moving_counter := g_vars.player_moving_counter - 3;
        const uint8_t *anim := level_update_player_anim1_num(16, 32);
        level_update_object_anim(anim);
        g_vars.objects_tbl[1].data.p.current_anim_num := 0;
        exit;
      end;
    end;
  else
  begin
    if ((g_vars.input.key_right) and (g_vars.input.key_left) <> 0) then
      begin
        const uint8_t *anim := level_update_player_anim1_num(19, 38);
        level_update_object_anim(anim);
        if ((g_res.level.scrolling_mask) and (2) = 0) and (g_vars.tilemap_noscroll_flag = 0) then
        begin
          const int dx := (g_vars.objects_tbl[1].x_pos shr 4) - g_vars.tilemap.x;
          if ((g_vars.objects_tbl[1].spr_num) and ($8000) = 0) then
          begin
            if dx > 2 then
            begin
              level_adjust_hscroll_right;
            end;
          end;
  else
  begin
    if dx < 17 then
            begin
              level_adjust_hscroll_left;
            end;
          end;
        end;
        g_vars.objects_tbl[1].data.p.current_anim_num := 0;
        exit;
      end;
      (* show idle animation *)
      static const uint16_t data[] :=  begin  16, 96, 128, 176, 256, 512  end;
      const uint16_t timer := timer_get_counter and 511;
  offset := 0: Integer;
      while true do
      begin
        if timer < data[offset] then
        begin
          break;
        end;
        Inc(offset);  
        if timer < data[offset] then
        begin
          const uint8_t *anim := level_update_player_anim1_num(17, 34);
          level_update_object_anim(anim);
          g_vars.objects_tbl[1].data.p.current_anim_num := 0;
          exit;
        end;
        Inc(offset);  
      end;
    end;
  end;
  const uint8_t *p := object_anim_tbl[al];
  g_vars.objects_tbl[1].data.p.anim := p;
  g_vars.objects_tbl[1].spr_num := READ_LE_UINT16(p)) or (((g_vars.objects_tbl[1].data.p.hdir < 0) ? $8000 : 0);
  g_vars.objects_tbl[1].data.p.special_anim_num := 0;
  g_vars.objects_tbl[1].data.p.current_anim_num := 0;
end;

procedure level_update_player_anim_1(uint8_t al);
begin
  if g_vars.player_anim_0x40_flag <> 0 then
  begin
    level_update_player_anim_3_6_7(g_vars.objects_tbl[1].data.p.current_anim_num);
    exit;
  end;
  const int x_vel := abs(g_vars.objects_tbl[1].x_velocity);
  if (x_vel >= 64) and (g_vars.player_flying_flag) then
  begin
    if g_vars.player_runup_counter < UCHAR_MAX then
    begin
      Inc(g_vars.player_runup_counter); 
    end;
    if g_vars.player_runup_counter = 23 then
    begin
      level_init_object_hit_from_player_pos;
    end;
  end;
  if g_vars.player_moving_counter < UCHAR_MAX then
  begin
    Inc(g_vars.player_moving_counter);  
  end;
  level_update_player_hdir_x_velocity(80);
  level_update_screen_x_velocity;
  const uint8_t *p := level_update_player_anim2_num(al, al * 2);
  level_update_object_anim(p);
end;

procedure level_update_player_anim_2_helper(uint8_t al);
begin
  g_vars.level_force_x_scroll_flag := 0;
  const uint8_t value := g_vars.player_anim2_counter;
  Inc(g_vars.player_anim2_counter); 
  if value < 9 then
  begin
    static const int8_t y_tbl[] :=  begin  -65, -51, -35, -20, -10, -5, -2, -1, 0  end;
    int16_t ax := y_tbl[value];
    if g_vars.player_flying_flag then
    begin
      ax := ax shr 1;
    end;
    g_vars.objects_tbl[1].data.p.y_velocity := g_vars.objects_tbl[1].data.p.y_velocity + ax;
  end;
  else
  begin
    level_update_player_y_velocity(192);
  end;
  if g_vars.objects_tbl[1].x_velocity >= 48 then
  begin
    level_update_player_x_velocity;
  end;
  else
  begin
    level_update_player_hdir_x_velocity(48);
  end;
  const uint8_t *p := level_update_player_anim2_num(2, 4);
  level_update_object_anim(p);
  level_update_screen_x_velocity;
  level_update_screen_x_velocity;
end;

procedure level_update_player_anim_2(uint8_t al);
begin
  if g_vars.player_anim_0x40_flag <> 0 then
  begin
    level_update_player_anim_3_6_7(g_vars.objects_tbl[1].data.p.current_anim_num);
  end
  else if g_vars.player_nojump_counter <> 0 then
  begin
    level_update_player_anim_0(al);
  end;
  else
  begin
    level_update_player_anim_2_helper(al);
  end;
end;

procedure level_update_player_club_power;
begin
  if g_vars.player_club_powerup_duration <= 48 then
  begin
    g_vars.player_club_powerup_duration := g_vars.player_club_powerup_duration + 2;
  end;
end;

procedure level_update_player_anim_4(uint8_t al);
begin
  if g_vars.player_anim_0x40_flag <> 0 then
  begin
    level_update_player_anim_3_6_7(g_vars.objects_tbl[1].data.p.current_anim_num);
    exit;
  end;
  g_vars.player_moving_counter := 0;
  g_vars.player_action_counter := 4;
  level_update_player_club_power;
  const int x_vel := abs(g_vars.objects_tbl[1].x_velocity);
  if x_vel > 32 then
  begin
    level_update_player_anim_0(al);
  end;
  else
  begin
    level_update_player_hdir_x_velocity(32);
    const uint8_t *p := level_update_player_anim2_num(al, al * 2);
    level_update_object_anim(p);
  end;
end;

procedure level_update_player_anim_5(uint8_t al);
begin
  if g_vars.player_anim_0x40_flag <> 0 then
  begin
    level_update_player_anim_3_6_7(g_vars.objects_tbl[1].data.p.current_anim_num);
    exit;
  end;
  g_vars.player_runup_counter := 0;
  g_vars.player_action_counter := 4;
  level_update_player_club_power;
  const uint8_t *p := level_update_player_anim2_num(al, al * 2);
  level_update_object_anim(p);
  level_update_player_x_velocity;
  level_update_player_club_power;
end;

procedure level_update_player_anim_8(uint8_t al);
begin
  level_update_screen_x_velocity;
  level_update_player_x_velocity;
  const uint8_t *p := level_update_player_anim2_num(al, al * 2);
  level_update_object_anim(p);
end;

procedure level_update_player_anim_34(uint8_t al);
begin
  if g_vars.player_runup_counter < 24 then
  begin
    level_update_player_anim_2_helper(al);
  end;
  else
  begin
    g_vars.player_gravity_flag := 1;
    g_vars.player_flying_counter := 24;
    g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos - 3;
    g_vars.player_runup_counter := 0;
    level_update_screen_x_velocity;
    level_update_screen_x_velocity;
  end;
end;

procedure level_update_player_decor;
begin
  const int y_pos := (g_vars.objects_tbl[1].y_pos shr 4) - 1;
  const int spr_num := g_vars.objects_tbl[1].spr_num and $1FFF;
  int spr_h := spr_size_tbl[spr_num * 2 + 1];
  dx := 9: Integer;
  if g_vars.objects_tbl[1].x_velocity < 0 then
  begin
    dx := -9;
  end
  else if g_vars.objects_tbl[1].x_velocity = 0 then
  begin
    dx := 0;
  end;
  const int x_pos := g_vars.objects_tbl[1].x_pos shr 4;
  const int player_ypos_diff := abs((g_vars.objects_tbl[1].y_pos shr 4) - g_vars.tilemap.y);
  if (player_ypos_diff > (TILEMAP_SCREEN_H / 16)) then
  begin
    level_update_tile_type_2(0);
  end;
  else
  begin
    const int player_xpos_diff := abs((g_vars.objects_tbl[1].x_pos shr 4) - g_vars.tilemap.x);
    if (player_xpos_diff > (TILEMAP_SCREEN_W / 16)) then
    begin
      level_update_tile_type_2(0);
  end
  else if ((g_res.level.scrolling_mask) and (4) <> 0) and (g_vars.objects_tbl[1].y_pos < (g_vars.tilemap.y shl 4)) then
  begin
    level_update_tile_type_2(0);
  end
  else if (g_vars.objects_tbl[1].y_pos >= 0) and (g_vars.objects_tbl[1].y_pos > ((g_vars.tilemap.h + 1) shl 4)) then
  begin
    level_update_tile_type_2(0);
  end;
end;
  g_vars.player_tile_flags := 0;
  level_update_tile0((y_pos shl 8)) or (x_pos);
  if g_vars.player_tile_flags = 1 then
  begin
    if g_vars.level_force_x_scroll_flag <> 0 then
    begin
      level_player_reset;
      g_vars.player_jumping_counter := 0;
    end;
  else
  begin
    level_update_player_jump;
      if g_vars.objects_tbl[1].data.p.y_velocity > 0 then
      begin
        Inc(g_vars.player_jumping_counter); 
      end;
    end;
  end;
  else
  begin
    g_vars.player_jumping_counter := 0;
  end;
  if g_vars.objects_tbl[1].y_pos <= 0 then
  begin
    exit;
  end;
  int pos := (y_pos shl 8)) or (((dx + g_vars.objects_tbl[1].x_pos) shr 4);
  level_update_tile1(pos);
  while true do
  begin
    pos := pos - $100;
    if pos < 0 then
    begin
      break;
    end;
    spr_h := spr_h - 16;
    if spr_h <= 0 then
    begin
      break;
    end;
    level_update_tile2(pos);
  end;
end;

procedure level_update_player_flying;
begin
  if not g_vars.player_flying_flag then
  begin
    exit;
  end;
  if g_vars.player_gravity_flag <> 0 then
  begin
    const int x_vel := abs(g_vars.objects_tbl[1].x_velocity);
  num := 48: Integer;
    if x_vel <= 64 then
    begin
      Inc(num); 
      if x_vel <= 32 then
      begin
        Inc(num); 
      end;
    end;
    if g_vars.player_flying_anim_index < 3 then
    begin
      num := 51 - g_vars.player_flying_anim_index;
    end;
    g_vars.objects_tbl[1].spr_num := (g_vars.objects_tbl[1].spr_num) and ($8000)) or (num;
  end;
  const uint8_t *p := @player_flying_anim_data[14];
  if ((g_vars.input.key_up) or (g_vars.input.key_down) = 0) and (g_vars.player_flying_anim_index <> 3) then
  begin
    if g_vars.player_flying_anim_index < 3 then
    begin
      Inc(g_vars.player_flying_anim_index); 
    end;
  else
  begin
    Dec(g_vars.player_flying_anim_index); 
  end;
end;
  const uint16_t player_spr_num := g_vars.objects_tbl[1].spr_num;
  for (uint16_t num; (num := READ_LE_UINT16(p)) <> 0; p +:= 6) do
  begin
    if (num <> (player_spr_num) and ($1FFF)) then
    begin
      continue;
    end;
    int x_delta := (int8_t)p[4];
  spr_num := READ_LE_UINT16(p + 2): Integer;
    if spr_num >= 121 then
    begin
      spr_num := READ_LE_UINT16(player_flying_anim_data + g_vars.player_flying_anim_index * 2);
    end;
    if (player_spr_num) and ($8000) then
    begin
      spr_num := spr_num or $8000;
      x_delta := -x_delta;
    end;
    if (g_vars.player_runup_counter > 24) and ((spr_num) and ($1FFF) < 121) then
    begin
      Inc(spr_num); 
    end;
    g_vars.objects_tbl[0].spr_num := spr_num;
    g_vars.objects_tbl[0].x_pos := g_vars.objects_tbl[1].x_pos + x_delta;
    g_vars.objects_tbl[0].y_pos := g_vars.objects_tbl[1].y_pos + (int8_t)p[5];
    break;
  end;
end;

procedure level_update_player;
begin
  g_vars.objects_tbl[0].spr_num := $FFFF;
  input_check_ctrl_alt_w;
  if _demo_inputs then
  begin
    if g_vars.input.demo_offset < g_res.keyblen then
    begin
      if g_vars.input.demo_offset = 0 then
      begin
        if g_res.keyb[1] = $FF then
        begin
          g_vars.input.demo_offset := g_vars.input.demo_offset + 2;
        end;
      end;
      if g_vars.input.demo_counter = 0 then
      begin
        const uint16_t num := READ_LE_UINT16(g_res.keyb + g_vars.input.demo_offset);
        g_vars.input.demo_offset := g_vars.input.demo_offset + 2;
        g_vars.input.demo_mask := num and 255;
        g_vars.input.demo_counter := num shr 8;
      end;
  else
  begin
    Dec(g_vars.input.demo_counter); 
  end;
      g_vars.input.key_left := (g_vars.input.demo_mask) and (1) <> 0;
      g_vars.input.key_right := (g_vars.input.demo_mask) and (2) <> 0;
      g_vars.input.key_up := (g_vars.input.demo_mask) and (4) <> 0;
      g_vars.input.key_down := (g_vars.input.demo_mask) and (8) <> 0;
      g_vars.input.key_space := (g_vars.input.demo_mask) and ($10) <> 0;
    end;
  else
  begin
    g_vars.player_death_flag := 1;
  end;
end;
  g_vars.input.key_vdir := g_vars.input.key_up or g_vars.input.key_down;
  g_vars.input.key_hdir := g_vars.input.key_left or g_vars.input.key_right;
  if g_vars.input.key_right <> 0 then
  begin
    if g_vars.input.key_left = 0 then
    begin
      if g_vars.objects_tbl[1].data.p.hdir <> 1 then
      begin
        g_vars.objects_tbl[1].data.p.hdir := 1;
        g_vars.player_update_counter := 0;
      end;
    end;
  end;
  else
  begin
    if g_vars.input.key_left <> 0 then
    begin
      if g_vars.objects_tbl[1].data.p.hdir <> -1 then
      begin
        g_vars.objects_tbl[1].data.p.hdir := -1;
        g_vars.player_update_counter := 0;
      end;
    end;
  end;
  uint16_t mask := 0;
  mask |:= g_vars.input.key_right and 1;
  mask := mask shl 1;
  mask |:= g_vars.input.key_left and 1;
  mask := mask shl 1;
  mask |:= (g_options.jump_button ? g_vars.input.key_jump : g_vars.input.key_up)) and (1;
  mask := mask shl 1;
  mask |:= g_vars.input.key_down and 1;
  mask := mask shl 1;
  mask |:= g_vars.input.key_space and 1;
  if g_vars.player_club_anim_duration <> 0 then
  begin
    mask := 0;
  end;
  uint8_t dl := g_vars.objects_tbl[1].hit_counter;
  g_vars.objects_tbl[0].hit_counter := dl;
  uint8_t al := player_anim_lut[mask];
  if dl >= 22 then
  begin
    al := 8;
  end;
  if g_vars.objects_tbl[1].data.p.current_anim_num <> al then
  begin
    g_vars.player_update_counter := 0;
    g_vars.objects_tbl[1].data.p.special_anim_num := 0;
  end;
  if g_vars.player_update_counter < USHRT_MAX then
  begin
    Inc(g_vars.player_update_counter);  
  end;
  if g_vars.player_flying_flag then
  begin
    al := al + $20;
    if ((g_vars.player_gravity_flag &:= 1) <> 0) then
    begin
      if g_vars.input.key_up then
      begin
        if g_vars.player_flying_anim_index = 6 then
        begin
          if g_vars.objects_tbl[1].data.p.y_velocity > 16 then
          begin
            g_vars.player_gravity_flag := g_vars.player_gravity_flag or 2;
          end;
        end;
  else
  begin
    Inc(g_vars.player_flying_anim_index); 
  end;
        if g_vars.player_flying_counter <> 0 then
        begin
          Dec(g_vars.player_flying_counter);  
          if g_vars.player_flying_anim_index >= 4 then
          begin
            g_vars.objects_tbl[1].data.p.y_velocity := -64;
          end;
          goto update_pos;
        end;
      end;
      if g_vars.input.key_down then
      begin
        if g_vars.player_flying_counter <> 0 then
        begin
          Dec(g_vars.player_flying_counter);  
        end;
        goto update_pos;
      end;
  else
  begin
    if g_vars.player_flying_anim_index <> 0 then
        begin
          Dec(g_vars.player_flying_anim_index); 
        end;
        g_vars.player_gravity_flag := g_vars.player_gravity_flag or 2;
        if g_vars.player_flying_anim_index <= 1 then
        begin
          const int x := abs(g_vars.objects_tbl[1].x_velocity shr 4);
          if g_vars.player_flying_counter < x * 5 then
          begin
            g_vars.player_flying_counter := g_vars.player_flying_counter + x;
          end;
        end;
        goto update_pos;
      end;
    end;
  else
  begin
    if g_vars.objects_tbl[1].data.p.y_velocity > 160 then
      begin
        g_vars.player_gravity_flag := 1;
      end;
    end;
  end;
  case al  of
  begin
    0:
    level_update_player_anim_0(al);
    break;
  1:
    level_update_player_anim_1(al);
    break;
  2:
    level_update_player_anim_2(al);
    break;
  3:
  6:
  7:
    level_update_player_anim_3_6_7(al);
    break;
  4:
    level_update_player_anim_4(al);
    break;
  5:
    level_update_player_anim_5(al);
    break;
  8:
    level_update_player_anim_8(al);
    break;
  32:
  35:
  36:
  37:
  38:
  39:
    level_update_player_anim_5(al);
    break;
  33:
    level_update_player_anim_1(al);
    break;
  34:
    level_update_player_anim_34(al);
    break;
  default:
    print_warning('Unhandled anim_lut %d mask %d', al, mask);
    break;
  end;
update_pos:
begin
  const int x_pos := (g_vars.objects_tbl[1].x_velocity shr 4) + g_vars.objects_tbl[1].x_pos;
    const int end_x := (g_res.level.tilemap_w + 20) shl 4;
    if (end_x > x_pos) and (x_pos >= 8) and (x_pos < 511 * 8) then
    begin
      g_vars.objects_tbl[1].x_pos := x_pos;
    end;
  end;
  g_vars.objects_tbl[1].y_pos +:= g_vars.objects_tbl[1].data.p.y_velocity shr 4;
  level_update_player_decor;
  level_update_player_flying;
  if g_vars.player_club_powerup_duration > 0 then
  begin
    Dec(g_vars.player_club_powerup_duration); 
  end;
  if g_vars.player_club_anim_duration > 0 then
  begin
    Dec(g_vars.player_club_anim_duration);  
  end;
  if g_vars.shake_screen_counter > 0 then
  begin
    Dec(g_vars.shake_screen_counter); 
  end;
  if g_vars.restart_level_flag > 0 then
  begin
    Dec(g_vars.restart_level_flag); 
  end;
  if g_vars.player_action_counter > 0 then
  begin
    Dec(g_vars.player_action_counter);  
  end;
  if g_vars.player_bonus_letters_blinking_counter > 0 then
  begin
    Dec(g_vars.player_bonus_letters_blinking_counter);  
  end;
  if g_vars.player_hit_monster_counter > 0 then
  begin
    Dec(g_vars.player_hit_monster_counter); 
  end;
end;

procedure level_add_object23_bones;
begin
  g_vars.current_bonus.x_pos := g_vars.objects_tbl[1].x_pos;
  g_vars.current_bonus.y_pos := g_vars.objects_tbl[1].y_pos - 48;
  const int count := g_vars.player_energy * 6 + g_vars.bonus_energy_counter;
  if count <> 0 then
  begin
    g_vars.player_energy := 0;
    g_vars.bonus_energy_counter := 0;
    g_vars.current_bonus.spr_num := $2046; (* bones *)
    level_add_object23_bonus(48, -128, count);
  end;
end;

procedure level_clear_item(struct object_t *obj);
begin
  struct level_item_t *item := obj.data.t.ref;
  if item then
  begin
    assert(item >= @g_res.level.items_tbl[0]) and (item <) and (g_res.level.items_tbl[MAX_LEVEL_ITEMS]);
    item.spr_num := $FFFF;
  end;
end;

procedure level_update_player_collision;
begin
  struct object_t *obj_player := @g_vars.objects_tbl[1];
  (* monsters *)
  if g_vars.objects_tbl[1].hit_counter = 0 then
  begin
    for i := 0 to MONSTERS_COUNT - 1 do
    begin
      struct object_t *obj := @g_vars.objects_tbl[11 + i];
      if (obj.spr_num = $FFFF) or ((obj.spr_num) and ($2000) = 0) then
      begin
        continue;
      end;
      struct level_monster_t *m := obj.data.m.ref;
      if (m.flags) and ($10) then
      begin
        continue;
      end;
      if obj.data.m.state = $FF then
      begin
        continue;
      end;
      if (g_options.cheats) and (CHEATS_NO_HIT) then
      begin
        continue;
      end;
      if (not level_objects_collide(obj_player, obj)) then
      begin
        continue;
      end;
      if g_vars.player_hit_monster_counter <> 0 then
      begin
        level_monster_die(obj, m,) and (g_vars.objects_tbl[1]);
        continue;
      end;
      if (not g_vars.player_jump_monster_flag) or (g_vars.objects_tbl[1].data.p.y_velocity < 0) then
      begin
        play_sound(9);
        m.flags &:=  not 1;
        g_vars.objects_tbl[1].hit_counter := 44;
        g_vars.player_anim_0x40_flag := 0;
        g_vars.objects_tbl[1].data.p.y_velocity := -128;
        g_vars.objects_tbl[1].x_velocity := -(g_vars.objects_tbl[1].x_velocity shl 2);
        g_vars.player_gravity_flag := 0;
        if g_vars.player_flying_flag then
        begin
          g_vars.player_flying_flag := false;
        end;
  else
  begin
    if ((g_options.cheats) and (CHEATS_UNLIMITED_ENERGY) = 0) then
          begin
            Dec(g_vars.player_energy);  
            if g_vars.player_energy < 0 then
            begin
              level_player_die;
            end;
          end;
        end;
        exit;
      end;
      if not g_vars.player_gravity_flag then
      begin
        (* jumping on a monster *)
        play_sound(3);
  num := obj.data.m.hit_jump_counter shr 2: Integer;
        if num <> 11 then
        begin
          obj.data.m.hit_jump_counter := obj.data.m.hit_jump_counter + 4;
          Inc(num); 
          if ((num) and (1) = 0) then
          begin
            
const
  data: array[0..1] of uint16_t = (
    level_add_object75_score(obj_player, (int16_t)data[num shr 1]);
  );
end;
        g_vars.objects_tbl[1].data.p.y_velocity := (g_options.jump_button ? g_vars.input.key_jump : g_vars.input.key_up) ? -224 : -64;
        g_vars.player_jumping_counter := 0;
        g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos - g_vars.monster.collide_y_dist;
  end
  else if g_vars.objects_tbl[1].data.p.y_velocity <= 32 then
  begin
    g_vars.objects_tbl[1].data.p.y_velocity := -96;
        g_vars.player_jumping_counter := 0;
        g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos - g_vars.monster.collide_y_dist;
      end;
  else
  begin
    num := (obj.data.m.hit_jump_counter)) and (3: Integer;
        level_add_object75_score(obj_player, 82 + (num shl 1));
        obj.spr_num := obj.spr_num or $4000;
        if num = 2 then
        begin
          obj.data.m.state := $FF;
          level_monster_update_anim(obj);
          m.flags &:=  not 8;
          obj.data.m.y_velocity := -200;
          int delta := abs(g_vars.objects_tbl[1].data.p.y_velocity);
          if obj.x_pos <= g_vars.objects_tbl[1].x_pos then
          begin
            delta := -delta;
          end;
          obj.data.m.x_velocity := delta * 3;
        end;
  else
  begin
    Inc(obj.data.m.hit_jump_counter); 
          g_vars.objects_tbl[1].data.p.y_velocity := -96;
          g_vars.player_jumping_counter := 0;
          g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos - g_vars.monster.collide_y_dist;
        end;
      end;
      exit;
    end;
  end;
  (* bonuses *)
  for i := 0 to 51 {52 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[23 + i];
    if (obj.spr_num = $FFFF) or ((obj.spr_num) and ($2000) = 0) then
    begin
      continue;
    end;
    if obj.data.t.counter > 188 then
    begin
      continue;
    end;
    if (not level_objects_collide(obj, obj_player)) then
    begin
      continue;
    end;
    g_vars.current_bonus.spr_num := obj.spr_num;
    const int num := (obj.spr_num) and ($1FFF) - 53;
    obj.spr_num := $FFFF;
    if (num = 226) then (* end of level semaphore *)
    begin
      if g_vars.level_num = 2 then
      begin
        g_vars.level_num := 12;
  end
  else if g_vars.level_num = 13 then
  begin
    g_vars.level_num := 2;
  end
  else if g_vars.level_num = 6 then
  begin
    g_vars.level_num := 14;
  end
  else if g_vars.level_num = 15 then
  begin
    g_vars.level_num := 6;
  end;
      g_vars.level_completed_flag := 1;
      exit;
  end
  else if num = 258 then
  begin
    g_vars.level_completed_flag := $FF; (* game completed *)
      exit;
  end
  else if (num = 228)   (* checkpoint *) then
  begin
    g_vars.tilemap_start_x_pos := g_vars.objects_tbl[1].x_pos;
      g_vars.tilemap_start_y_pos := g_vars.objects_tbl[1].y_pos;
      for i := 0 to MAX_LEVEL_ITEMS - 1 do
      begin
        struct level_item_t *item := @g_res.level.items_tbl[i];
        if item.spr_num = 280 then
        begin
          Inc(item.spr_num);  
        end;
      end;
      struct level_item_t *item := obj.data.t.ref;
      if item then
      begin
        assert(item >= @g_res.level.items_tbl[0]) and (item <) and (g_res.level.items_tbl[MAX_LEVEL_ITEMS]);
        item.spr_num := item.spr_num - 1;
      end;
  end
  else if num = 174 then
  begin
    Inc(g_vars.player_lifes); 
      play_sound(4);
      level_add_object75_score(@g_vars.objects_tbl[1], 227);
      level_clear_item(obj);
  end
  else if num = 13 then
  begin
    play_sound(8);
      g_vars.player_club_type := 0;
      level_clear_item(obj);
  end
  else if num = 182 then
  begin
    play_sound(8);
      g_vars.player_club_type := 1;
      level_clear_item(obj);
  end
  else if num = 44 then
  begin
    play_sound(8);
      g_vars.player_club_type := 2;
      level_clear_item(obj);
  end
  else if num = 224 then
  begin
    play_sound(8);
      g_vars.player_club_type := 3;
      level_clear_item(obj);
  end
  else if num <= 20 then
  begin
    play_sound(8);
      level_clear_item(obj);
      Inc(g_vars.bonus_energy_counter); 
      if g_vars.bonus_energy_counter >= 6 then
      begin
        if g_vars.player_energy <> 3 then
        begin
          Inc(g_vars.player_energy);  
          g_vars.bonus_energy_counter := 0;
          level_add_object75_score(obj, 226);
        end;
      end;
  end
  else if num <= 44 then
  begin
    play_sound(8);
      const int index := num - 39;
      if (index >= 0) and (index <= 4) then
      begin
        g_vars.player_bonus_letters_mask := g_vars.player_bonus_letters_mask or (1 shl index);
        level_clear_item(obj);
      end;
  end
  else if num <= 50 then
  begin
    play_sound(8);
      g_vars.player_utensils_mask |:= 1 shl (num - 45);
      if (num = 46) then (* lighter *)
      begin
        for j := 0 to MAX_LEVEL_ITEMS - 1 do
        begin
          struct level_item_t *item := @g_res.level.items_tbl[j];
          if (item.spr_num = 278) then (* end of level semaphore *)
          begin
            Inc(item.spr_num);  
          end;
        end;
      end;
      level_clear_item(obj);
  end
  else if (num <= 64)   (* food *) then
  begin
    play_sound(4);
      if obj.data.t.y_velocity >= 128 then
      begin
        obj.data.t.y_velocity := -obj.data.t.y_velocity;
  x := 32: Integer;
        if ((random_get_number) and (1) <> 0) then
        begin
          x := -x;
          g_vars.shake_screen_counter := 7;
        end;
        obj.x_velocity := x;
        obj.spr_num := g_vars.current_bonus.spr_num;
      end;
  else
  begin
    const int index := num - 57;
        Inc(g_vars.level_items_count_tbl[index]); 
        Inc(g_vars.level_items_total_count);  
        level_add_object75_score(obj, score_spr_lut[index] + 74);
        if obj.data.t.ref then
        begin
          Inc(g_vars.level_complete_bonuses_count); 
        end;
      end;
  end
  else if num <= 74 then
  begin
    play_sound(8);
      if not g_vars.player_flying_flag then
      begin
        g_vars.player_flying_flag := true;
        g_vars.objects_tbl[1].data.p.current_anim_num := $FF;
        level_clear_item(obj);
      end;
  end
  else if num <= 166 then
  begin
    play_sound(8);
      if (num = 145) then (* tap *)
      begin
        for i := 0 to 19 {20 - 1} do
        begin
          g_vars.fly_tbl[i].x_pos := _undefined;
        end;
      end;
      const int index := num - 57;
      Inc(g_vars.level_items_count_tbl[index]); 
      Inc(g_vars.level_items_total_count);  
      level_add_object75_score(obj, score_spr_lut[index] + 74);
  end
  else if (num = 167) or (num = 168) then
  begin
    play_sound(1);
      g_vars.objects_tbl[1].hit_counter := 44;
      g_vars.objects_tbl[1].data.p.special_anim_num := 0;
      g_vars.objects_tbl[1].data.p.current_anim_num := 8;
      level_add_object23_bones;
      g_vars.shake_screen_counter := 7;
      level_clear_item(obj);
      level_add_object75_score(obj, 228);
  end
  else if num = 173 then
  begin
    play_sound(4);
      if g_vars.player_energy < 3 then
      begin
        Inc(g_vars.player_energy);  
        level_clear_item(obj);
      end;
  end
  else if num = 169 then
  begin
    play_sound(0);
      for i := 0 to MONSTERS_COUNT - 1 do
      begin
        struct object_t *obj := @g_vars.objects_tbl[11 + i];
        if obj.spr_num = $FFFF then
        begin
          continue;
        end;
        struct level_monster_t *m := obj.data.m.ref;
        if (m.flags) and ($10) then
        begin
          continue;
        end;
        if ((obj.spr_num) and ($2000) = 0) then
        begin
          continue;
        end;
        level_monster_die(obj, m, obj_player);
      end;
      g_vars.shake_screen_counter := 9;
      level_clear_item(obj);
      level_add_object75_score(obj, 230);
  end
  else if (num = 170)   (* bomb *) then
  begin
    play_sound(0);
      for i := 0 to MONSTERS_COUNT - 1 do
      begin
        struct object_t *obj := @g_vars.objects_tbl[11 + i];
        if obj.spr_num = $FFFF then
        begin
          continue;
        end;
        struct level_monster_t *m := obj.data.m.ref;
        if (m.flags) and ($10) then
        begin
          continue;
        end;
        if ((obj.spr_num) and ($2000) = 0) then
        begin
          continue;
        end;
        g_vars.current_bonus.x_pos := obj.x_pos;
        g_vars.current_bonus.y_pos := obj.y_pos;
        obj.data.m.state := $FF;
        obj.spr_num := $FFFF;
        level_add_bonuses_4x;
      end;
      level_clear_item(obj);
  end
  else if (num = 181)   (* light off *) then
  begin
    if g_vars.light.state <> 1 then
      begin
        play_sound(1);
        g_vars.light.palette_flag2 := 0;
        g_vars.light.palette_flag1 := 1;
        g_vars.light.palette_counter := 0;
        g_vars.light.state := 1;
      end;
      level_clear_item(obj);
  end
  else if (num = 180)   (* light on *) then
  begin
    if g_vars.light.state <> 0 then
      begin
        g_vars.light.palette_flag1 := 0;
        g_vars.light.palette_flag2 := 1;
        g_vars.light.palette_counter := 0;
        g_vars.light.state := 0;
      end;
      level_clear_item(obj);
  end
  else if (num = 458) or (num = 459)   (* boss projectiles *) then
  begin
    if (g_options.cheats) and (CHEATS_UNLIMITED_ENERGY) then
      begin
        continue;
      end;
      if g_vars.player_energy < 1 then
      begin
        level_player_die;
      end;
  else
  begin
    play_sound(1);
        g_vars.objects_tbl[1].hit_counter := 44;
        g_vars.objects_tbl[1].data.p.special_anim_num := 0;
        g_vars.objects_tbl[1].data.p.current_anim_num := 8;
        Dec(g_vars.player_energy);  
        const uint8_t energy := g_vars.player_energy;
        g_vars.player_energy := 1;
        level_add_object23_bones;
        g_vars.player_energy := energy;
      end;
    end;
  end;
end;

procedure level_update_objects_items;
begin
  struct object_t *obj := @g_vars.objects_tbl[55];
  count := 20: Integer;
  for i := 0 to MAX_LEVEL_ITEMS - 1 do
  begin
    struct level_item_t *level_item := @g_res.level.items_tbl[i];
    if level_item.spr_num = $FFFF then
    begin
      continue;
    end;
    const int16_t x := (level_item.x_pos shr 4) - g_vars.tilemap.x;
    if (x < 0) or (x > MAX(22, TILEMAP_SCREEN_W / 16 + 1)) then
    begin
      continue;
    end;
    const int16_t y := (level_item.y_pos shr 4) - g_vars.tilemap.y;
    if (y < 0) or (y > MAX(43, TILEMAP_SCREEN_H / 16 + 1)) then
    begin
      continue;
    end;
    obj.x_pos := level_item.x_pos;
    int16_t dy_pos := 0;
    if (g_vars.level_draw_counter) and (1) then
    begin
      dy_pos := level_item.y_delta + 1;
      level_item.y_delta := dy_pos;
      if dy_pos >= 4 then
      begin
        dy_pos := 1 - dy_pos;
        level_item.y_delta := dy_pos;
      end;
    end;
    level_item.y_pos := level_item.y_pos + dy_pos;
    obj.y_pos := level_item.y_pos;
    obj.spr_num := level_item.spr_num;
    obj.data.t.ref := level_item;
    Inc(obj); 
    Dec(if);  count = 0 then
    begin
      exit;
    end;
  end;
do
  begin
    obj.spr_num := $FFFF;
    Inc(obj); 
  end; while (--count <> 0);
end;

procedure level_update_gates;
begin
  if g_vars.player_action_counter = 0 then
  begin
    exit;
  end;
  if g_vars.player_flying_flag then
  begin
    exit;
  end;
  uint16_t pos := level_get_player_tile_pos;
  for i := 0 to MAX_LEVEL_GATES - 1 do
  begin
    struct level_gate_t *gate := @g_res.level.gates_tbl[i];
    if (gate.enter_pos = pos) and (g_vars.input.key_down) then
    begin
      g_vars.objects_tbl[1].x_velocity := 0;
      g_vars.objects_tbl[1].data.p.y_velocity := 0;
      video_transition_close;
      g_vars.tilemap.scroll_dy := 0;
      const uint8_t tmp := g_res.level.tilemap_w;
      g_res.level.tilemap_w := 256 - 20;
      const uint16_t dst_pos := gate.dst_pos;
      g_vars.objects_tbl[1].x_pos := (dst_pos) and (255) shl 4;
      g_vars.objects_tbl[1].y_pos := (dst_pos shr  8) shl 4;
      const uint8_t tilemap_y := gate.tilemap_pos shr 8;
      while g_vars.tilemap.y <> tilemap_y do
      begin
        if g_vars.tilemap.y > tilemap_y then
        begin
          level_adjust_vscroll_up(16);
        end;
  else
  begin
    level_adjust_vscroll_down(16);
  end;
end;
      const uint8_t tilemap_x := gate.tilemap_pos and 255;
      while g_vars.tilemap.x <> tilemap_x do
      begin
        if g_vars.tilemap.x > tilemap_x then
        begin
          level_adjust_hscroll_left;
        end;
  else
  begin
    level_adjust_hscroll_right;
  end;
end;
      g_res.level.tilemap_w := tmp;
      g_vars.tilemap_noscroll_flag := gate.scroll_flag;
      g_vars.player_action_counter := 0;
      if g_vars.level_num = 5 then
      begin
        (* exit to boss (tree) *)
        g_res.level.scrolling_mask := g_res.level.scrolling_mask and 1;
        g_vars.boss_level5.unk1 := 0;
        g_vars.boss_level5.energy := 10;
        g_vars.boss_level5.state := 0;
        g_vars.boss_level5.spr103_pos := 0;
        g_vars.boss_level5.spr106_pos := 1;
        g_vars.boss_level5.unk6 := 0;
        g_vars.boss_level5.tick_counter := 110;
        g_vars.boss_level5.idle_counter := 8;
        memset(@g_vars.objects_tbl[91], $FF, sizeof(struct object_t) * 6);
      end;
      level_update_objects_decors;
      level_update_objects_items;
      level_update_objects_monsters;
      video_transition_open;
      break;
    end;
  end;
end;

procedure level_update_columns;
begin
  const uint16_t player_pos := level_get_player_tile_pos;
  for i := 0 to MAX_LEVEL_COLUMNS - 1 do
  begin
    struct level_column_t *column := @g_res.level.columns_tbl[i];
    uint16_t pos := column.trigger_pos;
    if pos = $FFFF then
    begin
      continue;
    end;
    if pos <> $FFFE then
    begin
      const int x := -(pos - player_pos);
      if x <= 8 then
      begin
        column.trigger_pos := $FFFE;
        g_vars.shake_screen_counter := 7;
      end;
      continue;
    end;
    g_vars.shake_screen_counter := 7;
    if ((g_vars.level_draw_counter) and (3) <> 0) then
    begin
      continue;
    end;
    (* scroll the column up *)
    pos := column.tilemap_pos - $100;
    for y := 0 to column.h - 1 do
    begin
      for x := 0 to column.w - 1 do
      begin
        g_res.leveldat[pos + x] := g_res.leveldat[pos + $100 + x];
      end;
      pos := pos + $100;
    end;
    column.tilemap_pos := column.tilemap_pos - $100;
    const uint16_t offset := column.tiles_offset_buf;
    for x := 0 to column.w - 1 do
    begin
      g_res.leveldat[pos + x] := g_vars.columns_tiles_buf[offset + x];
    end;
    column.tiles_offset_buf := column.tiles_offset_buf - column.w;
    Dec(column.y_target); 
    if column.y_target = 0 then
    begin
      column.trigger_pos := $FFFF;
    end;
  end;
end;

procedure level_draw_front_tile(uint8_t tile_num, int x, int y);
begin
  const int num := g_res.level.front_tiles_lut[tile_num];
  assert(num < (g_res.frontlen / 128));
  g_sys.render_add_sprite(RENDER_SPR_FG, num, x * 16 - g_vars.tilemap.scroll_dx, y * 16 - g_vars.tilemap.scroll_dy, 0);
end;

procedure level_draw_front_tiles;
begin
  if ((g_vars.tile_attr2_flags) and ($40) = 0) then (* no front tiles *)
  begin
    exit;
  end;
  uint16_t offset := (g_vars.tilemap.y shl 8)) or (g_vars.tilemap.x;
  for (int y := 0; y < (TILEMAP_SCREEN_H / 16) + 1; ++y) do
  begin
    for (int x := 0; x < (TILEMAP_SCREEN_W / 16) + 1; ++x) do
    begin
      const uint8_t tile_num := level_get_tile(offset + x);
      if (g_res.level.tile_attributes2[tile_num]) and ($40) then
      begin
        level_draw_front_tile(tile_num, x, y);
      end;
    end;
    offset := offset + 256;
  end;
end;

procedure level_clear_items_spr_num_tbl;
begin
  memset(g_vars.level_items_count_tbl, 0, sizeof(g_vars.level_items_count_tbl));
  g_vars.level_items_total_count := 0;
end;

static bool level_update_objects_anim
begin
  if g_vars.level_completed_flag = 1 then
  begin
    if g_vars.level_num < 10 then
    begin
      level_completed_bonuses_animation;
    end;
    Inc(g_vars.level_num);  
    level_reset;
    return false;
  end
  else if (g_vars.level_completed_flag) and ($80) then
  begin
    if g_vars.level_num < 10 then
    begin
      g_vars.level_num := next_level_tbl[g_vars.level_num];
    end;
  else
  begin
    num := 0: Integer;
      while next_level_tbl[num] <> g_vars.level_num do
      begin
        Inc(num); 
      end;
      g_vars.level_num := num;
      if num < 10 then
      begin
        level_completed_bonuses_animation;
      end;
  else
  begin
    Inc(g_vars.level_num);  
  end;
end;
    level_reset;
    return false;
  end
  else if g_vars.restart_level_flag = 1 then
  begin
    level_player_death_animation;
    if g_vars.player_death_flag = 0 then
    begin
      uint16_t spr_num_tbl[MAX_LEVEL_ITEMS];
      for i := 0 to MAX_LEVEL_ITEMS - 1 do
      begin
        spr_num_tbl[i] := g_res.level.items_tbl[i].spr_num;
      end;
      for i := 0 to MAX_LEVEL_BONUSES - 1 do
      begin
        g_vars.level_bonuses_count_tbl[i] := (g_res.level.bonuses_tbl[i].pos <> $FFFF) ? 1 : 0;
      end;
      level_reset;
      g_vars.objects_tbl[1].x_pos := g_vars.tilemap_start_x_pos;
      g_vars.objects_tbl[1].y_pos := g_vars.tilemap_start_y_pos;
      level_init_tilemap;
      for i := 0 to MAX_LEVEL_ITEMS - 1 do
      begin
        const uint16_t spr_num := spr_num_tbl[i];
        const uint16_t num := spr_num - 53;
        if (num = 13) or (num = 44) or (num = 65) or (num = 169) or (num = 170) or (num = 182) or (num = 224) then
        begin
          continue;
        end;
        g_res.level.items_tbl[i].spr_num := spr_num;
      end;
      for i := 0 to MAX_LEVEL_BONUSES - 1 do
      begin
        if g_vars.level_bonuses_count_tbl[i] = 0 then
        begin
          g_res.level.bonuses_tbl[i].pos := $FFFF;
        end;
      end;
      level_clear_items_spr_num_tbl;
      return true;
    end;
  end
  else if g_vars.player_death_flag = 1 then
  begin
    level_player_death_animation;
  end
  else if g_vars.player_death_flag = $FF then
  begin
    do_theend_screen;
    return false;
  end;
  else
  begin
    return true;
  end;
  input_check_ctrl_alt_e;
  play_music(17);
  if not g_res.dos_demo then
  begin
    do_gameover_screen;
  end;
  g_vars.objects_tbl[1].spr_num := 13;
  g_vars.level_num := 0;
  g_vars.score := 0;
  g_vars.score_extra_life := 0;
  level_clear_items_spr_num_tbl;
  return false;
end;

procedure level_clear_panel;
begin
  g_vars.panel.score := $FFFFFFFF;
  g_vars.panel.lifes := $FF;
  g_vars.panel.energy := $FF;
  g_vars.panel.bonus_letters_mask := $FF;
  const uint8_t *src := g_res.allfonts + 41 * 48;
  video_draw_panel(src);
end;

procedure level_draw_panel;
begin
  const uint8_t *src := g_res.allfonts + 41 * 48;
  video_draw_panel(src);
  if (g_vars.player_lifes <> g_vars.panel.lifes) or (_redraw_panel) then
  begin
    g_vars.panel.lifes := g_vars.player_lifes;
    video_draw_panel_number($1CED, MIN(g_vars.panel.lifes, 9));
  end;
  if (g_vars.score <> g_vars.panel.score) or (_redraw_panel) then
  begin
    g_vars.panel.score := g_vars.score;
    const int score_digits := _score_8_digits ? 8 : 7;
    const int offset := _score_8_digits ? $1CF0 : $1CF1;
    int score := g_vars.score * 10;
    for i := 0 to score_digits - 1 do
    begin
      const int digit := score  mod  10;
      score := score / 10;
      video_draw_panel_number(offset + (score_digits - 1 - i) * 16 / 8, digit);
    end;
  end;
  if (g_vars.player_energy <> g_vars.panel.energy) or (_redraw_panel) then
  begin
    g_vars.panel.energy := g_vars.player_energy;
    for i := 0 to g_vars.player_energy - 1 do
    begin
      video_draw_panel_number($1D01 + i * 16 / 8, 10);
    end;
    if g_vars.player_energy > 3 then
    begin
      video_draw_panel_number($1D01 + 3 * 16 / 8, 11);
    end;
  end;
  uint8_t mask;
  if g_vars.player_bonus_letters_blinking_counter <> 0 then
  begin
    g_vars.panel.bonus_letters_mask := $FF;
    mask := $1F;
    if ((g_vars.level_draw_counter) and (1) = 0) then
    begin
      mask := 0;
    end;
  end;
  else
  begin
    mask := g_vars.player_bonus_letters_mask;
    if g_vars.player_bonus_letters_mask <> g_vars.panel.bonus_letters_mask then
    begin
      g_vars.panel.bonus_letters_mask := g_vars.player_bonus_letters_mask;
    end;
  end;

const
  panel_bonus_letters_pos_tbl: array[0..1] of uint16_t = (
    for (int i := 0; i < 5; ++i)  begin if ((mask) and ((1 shl i)) <> 0)  begin video_draw_panel_number(panel_bonus_letters_pos_tbl[i],
    12 + i);
  );
end;
  end;

procedure level_update_panel;
begin
  const int count := (g_vars.score / 25000) - g_vars.score_extra_life;
  if count <> 0 then
  begin
    g_vars.score_extra_life := g_vars.score_extra_life + count;
    g_vars.player_lifes := g_vars.player_lifes + count;
    level_add_object75_score(@g_vars.objects_tbl[1], 227);
  end;
  level_draw_panel;
end;

procedure level_update_light_palette;
begin
  if ((g_vars.light.palette_flag1) or (g_vars.light.palette_flag2) <> 0) then
  begin
    Inc(g_vars.light.palette_counter);  
    uint8_t palette[16 * 3];
    const uint8_t *src_pal := palettes_tbl[g_vars.level_num];
    const uint8_t *dst_pal := light_palette_data;
  changed := false: boolean;
    if g_vars.light.palette_flag2 <> 0 then
    begin
      SWAP(src_pal, dst_pal);
    end;
    for (int i := 0; i < 16 * 3; ++i) do
    begin
      int diff := src_pal[i] - dst_pal[i];
  step := g_vars.light.palette_counter: Integer;
      if diff < 0 then
      begin
        diff := -diff;
        step := -step;
      end;
      if diff <= g_vars.light.palette_counter then
      begin
        palette[i] := dst_pal[i];
      end;
  else
  begin
    palette[i] := src_pal[i] - step;
        changed := true;
      end;
    end;
    if not changed then
    begin
      g_vars.light.palette_flag1 := 0;
      g_vars.light.palette_flag2 := 0;
    end;
    g_sys.set_screen_palette(palette, 0, 16, 6);
  end;
end;

procedure level_wait;
begin
  update_input;
  const int diff := (g_vars.timestamp + (1000 / 30)) - g_sys.get_timestamp;
  g_sys.sleep(MAX(diff, 10));
  g_vars.timestamp := g_sys.get_timestamp;
end;

procedure level_sync;
begin
  g_sys.copy_bitmap(g_res.vga, GAME_SCREEN_W, GAME_SCREEN_H);
  g_sys.update_screen;
  g_sys.render_clear_sprites;
  level_wait;
end;

procedure level_draw_objects;
begin
  Inc(g_vars.level_draw_counter); 
  for (int i := OBJECTS_COUNT - 1; i >= 0; --i) do
  begin
    struct object_t *obj := @g_vars.objects_tbl[i];
    if obj.spr_num = $FFFF then
    begin
      continue;
    end;
    if obj.hit_counter <> 0 then
    begin
      Dec(obj.hit_counter); 
    end;
    print_debug(DBG_GAME, 'draw obj %d counter %d spr_num %d x_pos %d y_pos %d', i, obj.hit_counter, obj.spr_num, obj.x_pos, obj.y_pos);
    if (obj.hit_counter <> 0) and ((g_vars.level_draw_counter) and (3) <> 0) then
    begin
      continue;
    end;
    const int spr_num := obj.spr_num and $1FFF;
    const bool spr_hflip := (obj.spr_num) and ($8000) <> 0;
  spr_y_pos := obj.y_pos - ((g_vars.tilemap.y shl 4) + g_vars.tilemap.scroll_dy): Integer;
    int spr_h := spr_size_tbl[2 * spr_num + 1];
    spr_y_pos := spr_y_pos - spr_h;
    if (spr_y_pos > TILEMAP_SCREEN_H) or (spr_y_pos + spr_h < 0) then
    begin
      print_debug(DBG_GAME, 'spr_y_pos > TILEMAP_SCREEN_H');
      continue;
    end;
  spr_x_pos := obj.x_pos - ((g_vars.tilemap.x shl 4) + g_vars.tilemap.scroll_dx): Integer;
    int spr_w := spr_offs_tbl[2 * spr_num];
    if spr_hflip then
    begin
      spr_w := spr_size_tbl[2 * spr_num] - spr_w;
    end;
    spr_x_pos := spr_x_pos - spr_w;
    if (spr_x_pos > TILEMAP_SCREEN_W) or (spr_x_pos + spr_w < 0) then
    begin
      print_debug(DBG_GAME, 'spr_x_pos > TILEMAP_SCREEN_W');
      continue;
    end;
    video_draw_sprite(spr_num, spr_x_pos, spr_y_pos, spr_hflip);
    obj.spr_num := obj.spr_num or $2000;
    obj.spr_num &:=  not 0x4000;
  end;
end;

procedure level_draw_orbs;
begin
  for i := 0 to 19 {20 - 1} do
  begin
    struct orb_t *p := @g_vars.orb_tbl[i];
    if p.x_pos = $FFFF then
    begin
      continue;
    end;

    const int rx := ((int8_t)cos_tbl[p.index_tbl]) shr 2;
    p.x_pos +:= (rx * p.radius) shr 4;

    const int ry := ((int8_t)sin_tbl[p.index_tbl]) shr 2;
    p.y_pos +:= (ry * p.radius) shr 4;

    const int y_pos := p.y_pos - g_vars.tilemap.scroll_dy - (g_vars.tilemap.y shl 4);
    if (y_pos >= 0) and (y_pos < TILEMAP_SCREEN_H) then
    begin
      const int x_pos := p.x_pos - g_vars.tilemap.scroll_dx - (g_vars.tilemap.x shl 4);
      if (x_pos >= 0) and (x_pos < TILEMAP_SCREEN_W) then
      begin
        video_put_pixel(x_pos, y_pos, 15);
      end;
    end;
    p.x_pos := $FFFF;
  end;
end;

procedure level_draw_flies;
begin
  for i := 0 to 19 {20 - 1} do
  begin
    struct fly_t *p := @g_vars.fly_tbl[i];
    if p.x_pos = _undefined then
    begin
      continue;
    end;
    Dec(p.unk6);  
    if (p.unk6) and ($80) then
    begin
      p.unk6 := (random_get_number2) and (7) + 3;
    end;
  x_vel := random_get_number and 15: Integer;
    if (g_vars.objects_tbl[1].x_pos < (p.x_pos shr 3)) then
    begin
      x_vel := -x_vel;
    end;
    if (p.unk7) and (7) then
    begin
      x_vel := -x_vel;
    end;
  y_vel := random_get_number and 15: Integer;
    if (g_vars.objects_tbl[1].y_pos < (p.y_pos shr 3)) then
    begin
      y_vel := -y_vel;
    end;
    if (p.unk7) and (7) then
    begin
      y_vel := -y_vel;
    end;
    p.x_delta := random_get_number2 and 31;
    if x_vel < 0 then
    begin
      p.x_delta := -p.x_delta;
    end;
    if x_vel = 0 then
    begin
      p.y_delta := 2;
    end;
  else
  begin
    p.y_delta := MIN((abs(y_vel) shl 3) / abs(x_vel), 32);
  end;
    if y_vel < 0 then
    begin
      p.y_delta := -p.y_delta;
    end;
    if (p.unk7) and (7) then
    begin
      Dec(p.unk7);  
    end;
    p.x_pos := p.x_pos + p.x_delta;
    p.y_pos := p.y_pos + p.y_delta;
    if p.unk6 then
    begin
  end;
  else
  begin
end;
    const int x_pos := (p.x_pos shr 3) - ((g_vars.tilemap.x shl 4) + g_vars.tilemap.scroll_dx);
    if (x_pos < 0) or (x_pos >= TILEMAP_SCREEN_W) then
    begin
      continue;
    end;
    const int y_pos := (p.y_pos shr 3) - ((g_vars.tilemap.y shl 4) + g_vars.tilemap.scroll_dy);
    if (y_pos < 0) or (y_pos >= TILEMAP_SCREEN_H) then
    begin
      continue;
    end;
    video_put_pixel(x_pos, y_pos, 15);
  end;
end;

procedure level_draw_snow;
begin
  Inc(g_vars.snow.counter); 
  if ((g_vars.level_draw_counter) and (3) = 0) then
  begin
    const uint16_t *p := g_vars.snow.pattern;
    if p[0] <> $FFFF then
    begin
      if p[0] < g_vars.snow.counter then
      begin
        g_vars.snow.value := g_vars.snow.value + p[1];
        if p[3] < g_vars.snow.counter then
        begin
          g_vars.snow.counter := g_vars.snow.counter + 3;
        end;
      end;
      g_vars.snow.value := MIN(g_vars.snow.value, p[2]);
    end;
  end;
  if g_vars.snow.value = 0 then
  begin
    exit;
  end;
  const int half := g_vars.snow.value shr 1;
  uint16_t *p := g_vars.snow.random_tbl;
  for i := 0 to g_vars.snow.value - 1 do
  begin
    p[i] := p[i] + 79;
    uint8_t al := p[i];
    uint8_t cl := ((al shl 1)) or ((al shr 7))) and (3;
    uint16_t pos := (p[i] - g_vars.tilemap.x)) and ($1FFF;
    if pos >= 7000 then
    begin
      pos := pos - 7000;
      p[i] := pos;
    end;
    const int y_pos := (pos / 40);
    const int x_pos := (pos  mod  40) * 8 + cl * 2;
    video_put_pixel(x_pos, y_pos, 15);
    if ((g_vars.snow.value - i) > half) then
    begin
      video_put_pixel(x_pos, y_pos + 1, 15);
    end;
  end;
  const uint8_t num := random_get_number;
  const uint8_t hi := random_get_number;
  const uint8_t lo := random_get_number;
  g_vars.snow.random_tbl[num] := (hi shl 8)) or (lo;
end;

procedure level_update_player_bonuses;
begin
  if (g_vars.player_bonus_letters_mask = $1F) then (* found the 5 bonuses *)
  begin
    g_vars.current_bonus.x_pos := g_vars.objects_tbl[1].x_pos;
    g_vars.current_bonus.y_pos := g_vars.objects_tbl[1].y_pos - 112;
    g_vars.current_bonus.spr_num := 110;
    level_add_object23_bonus(0, 0, 1);
    g_vars.player_bonus_letters_mask := 0;
    g_vars.player_bonus_letters_blinking_counter := 44; (* blink the letters in the panel *)
  end
  else if ((g_vars.player_utensils_mask) and ($38) = $38) then
  begin
    g_vars.player_utensils_mask &:=  not 0x38;
    g_vars.player_hit_monster_counter := 660;
  end;
end;

procedure level_shake_screen;
begin
  if g_vars.shake_screen_counter < 1 then
  begin
    exit;
  end
  else if g_vars.shake_screen_counter = 1 then
  begin
    g_vars.shake_screen_voffset := 0;
  end
  else if ((g_vars.level_draw_counter) and (1) = 0) then
  begin
    g_vars.shake_screen_voffset := 0;
  end;
  else
  begin
    if (g_vars.objects_tbl[1].data.p.current_anim_num <> 5) and (g_vars.objects_tbl[1].data.p.current_anim_num <> 32) then
    begin
      g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos - 12;
    end;
    Inc(g_vars.shake_screen_counter); 
    g_vars.shake_screen_voffset := g_vars.shake_screen_counter;
  end;
  g_sys.shake_screen(0, g_vars.shake_screen_voffset);
end;

procedure level_player_death_animation;
begin
  play_sound(7);
  g_vars.objects_tbl[1].hit_counter := 0;
  g_vars.objects_tbl[1].spr_num := 33;
  g_vars.objects_tbl[1].data.p.y_velocity := 15;
  g_vars.objects_tbl[1].x_velocity := (g_vars.objects_tbl[1].x_pos < ((g_vars.tilemap.x + 10) shl 4)) ? 5 : -5;
  for i := 0 to 59 {60 - 1} do
  begin
    g_vars.objects_tbl[0].spr_num := $FFFF;
    level_update_objects_hit_animation;
    level_update_objects_monsters;
    level_update_objects_club_projectiles;
    level_update_objects_bonuses;
    level_update_objects_bonus_scores;
    level_update_tilemap;
    level_draw_panel;
    level_draw_orbs;
    level_draw_objects;
    level_draw_front_tiles;
    level_draw_flies;
    level_draw_snow;
    level_sync;
    g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + g_vars.objects_tbl[1].x_velocity;
    const int y_velocity := MAX(g_vars.objects_tbl[1].data.p.y_velocity - 1, -16);
    g_vars.objects_tbl[1].y_pos := g_vars.objects_tbl[1].y_pos - y_velocity;
    g_vars.objects_tbl[1].data.p.y_velocity := y_velocity;
  end;
  video_transition_close;
end;

procedure level_completed_bonuses_animation_draw_score;
begin
  const int score_digits := _score_8_digits ? 8 : 7;
  video_draw_string2($230, 'SCORE');
  int score := g_vars.score * 10;
  for i := 0 to score_digits - 1 do
  begin
    const int digit := score  mod  10;
    score := score / 10;
    video_draw_number($23C + (score_digits - 1 - i) * 16 / 8, digit);
  end;
  if g_res.dos_demo then
  begin
    exit;
  end;
  video_draw_string2($410, 'LEVEL COMPLETED');
  percentage := 100: Integer;
  const int total := g_vars.level_complete_secrets_count + g_vars.level_complete_bonuses_count;
  if total <> 0 then
  begin
    const int current := g_vars.level_current_secrets_count + g_vars.level_current_bonuses_count;
    percentage := (current * 100) / total;
  end;
  for i := 0 to 2 {3 - 1} do
  begin
    const int digit := percentage  mod  10;
    percentage := percentage / 10;
    video_draw_number($430 + (2 - i) * 16 / 8, digit);
    if percentage = 0 then
    begin
      break;
    end;
  end;
  video_draw_character_spr($436, $1A);
end;

procedure level_completed_bonuses_animation_fixup_object4_spr_num;
begin
  if (g_vars.level_draw_counter) and (3) then
  begin
    exit;
  end;
  int spr_num := (g_vars.objects_tbl[4].spr_num) and ($1FFF) + 1;
  if spr_num >= 110 then
  begin
    spr_num := 104;
  end;
  g_vars.objects_tbl[4].spr_num := spr_num;
end;

static int level_completed_bonuses_animation_helper
begin
  bp := 0: Integer;
do
  begin
    level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);
    video_clear;
    level_completed_bonuses_animation_fixup_object4_spr_num;
    level_draw_objects;
    level_completed_bonuses_animation_draw_score;
    level_sync;
    for i := 0 to 19 {20 - 1} do
    begin
      struct object_t *obj := @g_vars.objects_tbl[55 + i];
      if obj.spr_num = $FFFF then
      begin
        continue;
      end;
  y_velocity := obj.data.t.y_velocity: Integer;
      if y_velocity < 128 then
      begin
        y_velocity := y_velocity + 8;
        obj.data.t.y_velocity := y_velocity;
      end;
      obj.y_pos +:= y_velocity shr 4;
      Inc(bp);  
      if obj.y_pos >= 145 then
      begin
        const int spr_num := obj.spr_num and $1FFF;
        g_vars.score +:= score_tbl[score_spr_lut[spr_num - 110]];
        obj.spr_num := $FFFF;
        play_sound(8);
      end;
    end;
  end; while ((g_vars.level_draw_counter) and (7) <> 0);
  return bp;
end;

procedure level_completed_bonuses_animation;
begin
  video_set_sprite_pos_flags(1); (* center *)
  if g_vars.light.state <> 0 then
  begin
    g_vars.light.palette_flag1 := 0;
    g_vars.light.palette_flag2 := 1;
    g_vars.light.palette_counter := 0;
  end;
  play_music(15);
  g_vars.objects_tbl[1].y_pos -:= g_vars.tilemap.y shl 4;
  g_vars.objects_tbl[1].x_pos -:= g_vars.tilemap.x shl 4;
  g_vars.tilemap.y := 0;
  g_vars.tilemap.x := 0;
  g_vars.objects_tbl[1].data.p.hdir := 0;
  g_vars.objects_tbl[1].x_velocity := 0;
  level_completed_bonuses_animation_draw_score;
  g_vars.player_flying_flag := false;
  g_vars.objects_tbl[1].data.p.anim := object_anim_tbl[1];
  while true do
  begin
    level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);

  flag := false: boolean;

  x_pos := 60: Integer;
  x_offs := 2: Integer;
    const int dx := g_vars.objects_tbl[1].x_pos - x_pos;
    if dx < 0 then
    begin
      x_offs := -x_offs;
    end;
    if dx >= 2 then
    begin
      x_pos := g_vars.objects_tbl[1].x_pos - x_offs;
      flag := true;
    end;
    g_vars.objects_tbl[1].x_pos := x_pos;

  y_pos := 175: Integer;
  y_offs := 2: Integer;
    const int dy := g_vars.objects_tbl[1].y_pos - y_pos;
    if dy < 0 then
    begin
      y_offs := -y_offs;
    end;
    if dy >= 2 then
    begin
      y_pos := g_vars.objects_tbl[1].y_pos - y_offs;
      flag := true;
    end;
    g_vars.objects_tbl[1].y_pos := y_pos;

    video_clear;
    level_completed_bonuses_animation_draw_score;
    level_draw_objects;
    level_sync;
    if g_sys.input.quit then
    begin
      exit;
    end;
    if not flag then
    begin
      break;
    end;
  end;
  g_vars.objects_tbl[2].x_pos := 360;
  g_vars.objects_tbl[2].y_pos := 175;
  g_vars.objects_tbl[2].spr_num := 100;
  g_vars.objects_tbl[3].x_pos := 360;
  g_vars.objects_tbl[3].y_pos := 148;
  g_vars.objects_tbl[3].spr_num := 98;
  g_vars.objects_tbl[4].x_pos := 360;
  g_vars.objects_tbl[4].y_pos := 155;
  g_vars.objects_tbl[4].spr_num := 104;
do
  begin
    level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);
    video_clear;
    level_completed_bonuses_animation_fixup_object4_spr_num;
    level_completed_bonuses_animation_draw_score;
    level_draw_objects;
    level_sync;
    if g_sys.input.quit then
    begin
      exit;
    end;
    g_vars.objects_tbl[2].x_pos := g_vars.objects_tbl[2].x_pos - 3;
    g_vars.objects_tbl[3].x_pos := g_vars.objects_tbl[3].x_pos - 3;
    g_vars.objects_tbl[4].x_pos := g_vars.objects_tbl[4].x_pos - 3;
  end; while (g_vars.objects_tbl[2].x_pos > 155);
  if g_vars.level_items_total_count <> 0 then
  begin
    g_vars.objects_tbl[1].data.p.anim := object_anim_tbl[18];
    g_vars.objects_tbl[1].x_velocity := 64;
    g_vars.objects_tbl[1].x_friction := 2;
    while true do
    begin
      level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);
      video_clear;
      level_completed_bonuses_animation_fixup_object4_spr_num;
      level_completed_bonuses_animation_draw_score;
      level_draw_objects;
      level_sync;
      if g_sys.input.quit then
      begin
        exit;
      end;
      level_update_player_x_velocity;
      const int x_velocity := g_vars.objects_tbl[1].x_velocity shr 4;
      g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + x_velocity;
      if x_velocity = 0 then
      begin
        break;
      end;
    end;
    g_vars.objects_tbl[1].data.p.anim := object_anim_tbl[17];
    uint16_t di := 0;
    uint16_t bp := level_completed_bonuses_animation_helper;
    uint8_t al := 0;
    while not g_sys.input.quit do
    begin
      if di >= 113 then
      begin
        di := 0;
      end;
      if g_vars.level_items_count_tbl[di] <> 0 then
      begin
        for i := 0 to 19 {20 - 1} do
        begin
          struct object_t *obj := @g_vars.objects_tbl[55 + i];
          if obj.spr_num = $FFFF then
          begin
            obj.spr_num := 110 + di;
            obj.x_pos := 155;
            obj.y_pos := 0;
            obj.data.t.y_velocity := 0;
            Dec(g_vars.level_items_count_tbl[di]);  
            Inc(di);  
            break;
          end;
        end;
        bp := level_completed_bonuses_animation_helper;
        al := 0;
        continue;
      end;
      Inc(al);  
      if al < 113 then
      begin
        Inc(di);  
      end;
  else
  begin
    if bp = 0 then
        begin
          break;
        end;
        bp := level_completed_bonuses_animation_helper;
        al := 0;
      end;
    end;
  end;
  g_vars.objects_tbl[1].data.p.anim := object_anim_tbl[1];
do
  begin
    level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);
    video_clear;
    level_completed_bonuses_animation_fixup_object4_spr_num;
    level_completed_bonuses_animation_draw_score;
    level_draw_objects;
    level_sync;
    if g_sys.input.quit then
    begin
      exit;
    end;
    g_vars.objects_tbl[2].x_pos := g_vars.objects_tbl[2].x_pos - 2;
    g_vars.objects_tbl[3].x_pos := g_vars.objects_tbl[3].x_pos - 2;
    g_vars.objects_tbl[4].x_pos := g_vars.objects_tbl[4].x_pos - 2;
    if g_vars.objects_tbl[4].x_pos < 0 then
    begin
      g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + 3;
    end;
  else
  begin
    g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + 2;
  end;
  end; while (g_vars.objects_tbl[2].x_pos > -52);
  video_set_sprite_pos_flags(0);
end;

procedure update_object_demo_animation(struct object_t *obj);
begin
  const uint8_t *p := obj.data.m.anim;
  int16_t num := READ_LE_UINT16(p);
  if num < 0 then
  begin
    p := p + num;
    num := READ_LE_UINT16(p);
  end;
  spr_num := (num) and ($1FFF) + g_res.spr_monsters_offset: Integer;
  if obj.data.m.x_velocity < 0 then
  begin
    spr_num := spr_num or $8000;
  end;
  obj.spr_num := spr_num;
  obj.data.m.anim := p + 2;
end;

procedure do_demo_animation;
begin
  memset(@g_vars.objects_tbl[0], 0, sizeof(struct object_t) * OBJECTS_COUNT);
  for i := 0 to OBJECTS_COUNT - 1 do
  begin
    struct object_t *obj := @g_vars.objects_tbl[i];
    obj.spr_num := $FFFF;
  end;
  video_load_sprites;
  g_vars.tilemap.x := g_vars.tilemap.scroll_dx := 0;
  g_vars.tilemap.y := g_vars.tilemap.scroll_dy := 0;
  g_vars.objects_tbl[1].x_pos := 0;
  g_vars.objects_tbl[1].y_pos := 169;
  g_vars.objects_tbl[1].data.p.hdir := 0;
  g_vars.objects_tbl[1].x_velocity := 0;
  g_vars.objects_tbl[1].data.p.anim := demo_anim_data;
  g_vars.objects_tbl[2].x_pos := 48;
  g_vars.objects_tbl[2].y_pos := 169;
  g_vars.objects_tbl[2].data.m.x_velocity := 0;
  g_vars.objects_tbl[2].data.m.y_velocity := 0;
  g_vars.objects_tbl[2].data.m.anim := @monster_anim_tbl[$2EA];
  g_vars.player_flying_flag := false;
  counter := 0: Integer;
do
  begin
    Inc(counter); 
    level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);
    update_object_demo_animation(@g_vars.objects_tbl[2]);
    level_draw_objects;
    level_sync;
    if g_sys.input.quit then
    begin
      exit;
    end;
  dx := 5: Integer;
    g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos + dx;
    if ((counter) and (3) = 0) then
    begin
      Dec(dx);  
    end;
    g_vars.objects_tbl[2].x_pos := g_vars.objects_tbl[2].x_pos + dx;
  end; while ((g_vars.objects_tbl[1].spr_num) and ($2000) <> 0);
  g_vars.objects_tbl[1].data.p.hdir := -1;
  g_vars.objects_tbl[2].data.m.x_velocity := -1;
  g_vars.objects_tbl[2].data.m.y_velocity := 0;
  for i := 1 to 2 {3 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[2 + i];
    *obj := g_vars.objects_tbl[2];
  end;
  for i := 0 to 2 {3 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[2 + i];
    obj.x_pos := g_vars.objects_tbl[1].x_pos + i * 30;
    obj.y_pos := g_vars.objects_tbl[1].y_pos - i * 3;
  end;
do
  begin
    level_update_object_anim(g_vars.objects_tbl[1].data.p.anim);
    for i := 0 to 2 {3 - 1} do
    begin
      struct object_t *obj := @g_vars.objects_tbl[2 + i];
      obj.x_pos := obj.x_pos - 5;
      update_object_demo_animation(obj);
      if obj.y_pos > 169 then
      begin
        obj.data.m.y_velocity := -obj.data.m.y_velocity;
      end;
      obj.data.m.y_velocity := obj.data.m.y_velocity + 8;
      obj.y_pos := obj.y_pos + (obj.data.m.y_velocity shr 4);
    end;
    level_draw_objects;
    level_sync;
    if g_sys.input.quit then
    begin
      exit;
    end;
    g_vars.objects_tbl[1].x_pos := g_vars.objects_tbl[1].x_pos - 7;
  end; while (g_vars.objects_tbl[1].x_pos >= 0);
end;

static const int GAMEOVER_Y_OFFSET := 185;

procedure do_gameover_animation_helper;
begin
  if ((g_vars.level_draw_counter) and (3) = 0) then
  begin
    int spr_num := (g_vars.objects_tbl[21].spr_num) and ($1FFF) + 1;
    if spr_num >= 110 then
    begin
      spr_num := 104;
    end;
    g_vars.objects_tbl[21].spr_num := spr_num;
  end;
  for i := 0 to 7 {8 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[1 + i];
  y_vel := obj.data.m.y_velocity + 1: Integer;
    if y_vel >= 8 then
    begin
      y_vel := 1 - y_vel;
    end;
    obj.data.m.y_velocity := y_vel;
    obj.y_pos := obj.y_pos + y_vel;
  end;
  for i := 0 to 2 {3 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[31 + i];
    obj[-20].spr_num := $FFFF;
    const int rx := (((int8_t)cos_tbl[obj.x_friction]) * 65) shr 6;
    obj.x_pos := rx + 150;
    const int ry := (((int8_t)sin_tbl[obj.x_friction]) * 10) shr 6;
    obj.y_pos := ry + 309 - GAMEOVER_Y_OFFSET;
    obj.data.m.x_velocity := ry;
    obj.x_friction := obj.x_friction + 2;
    update_object_demo_animation(obj);
  end;
  for i := 0 to 1 {2 - 1} do
  begin
    struct object_t *si := @g_vars.objects_tbl[31 + i];
    struct object_t *di := si + 1;
    if di.y_pos >= si.x_pos then
    begin
      SWAP(*si, *di);
    end;
  end;
  for i := 0 to 1 {2 - 1} do
  begin
    struct object_t *di := @g_vars.objects_tbl[11 + i];
    struct object_t *si := @g_vars.objects_tbl[31 + i];
    if si.y_pos >= 309 - GAMEOVER_Y_OFFSET then
    begin
      *di := *si;
      si.spr_num := $FFFF;
    end;
  end;
end;

procedure do_gameover_animation;
begin
  memset(@g_vars.objects_tbl[0], 0, sizeof(struct object_t) * OBJECTS_COUNT);
  for i := 0 to OBJECTS_COUNT - 1 do
  begin
    g_vars.objects_tbl[i].spr_num := $FFFF;
  end;
  video_load_sprites;
  video_set_sprite_pos_flags(1); (* center *)
  g_vars.tilemap.x := g_vars.tilemap.scroll_dx := 0;
  g_vars.tilemap.y := g_vars.tilemap.scroll_dy := 0;
  static const char *gameover := 'GAMEOVER';
  x_pos := 44: Integer;
  for i := 0 to 7 {8 - 1} do
  begin
    struct object_t *obj := @g_vars.objects_tbl[1 + i];
    obj.spr_num := $B0 + gameover[i];
    obj.x_pos := x_pos;
    obj.y_pos := 224 - GAMEOVER_Y_OFFSET;
    obj.data.m.y_velocity := random_get_number and 7;
    if obj.data.m.y_velocity = 0 then
    begin
      obj.data.m.y_velocity := 1;
    end;
    x_pos := x_pos + 24;
    if i = 3 then
    begin
      x_pos := x_pos + 48;
    end;
  end;
  g_vars.objects_tbl[19].x_pos := 150;
  g_vars.objects_tbl[19].y_pos := 309 - GAMEOVER_Y_OFFSET;
  g_vars.objects_tbl[19].spr_num := $64;
  g_vars.objects_tbl[20].x_pos := 151;
  g_vars.objects_tbl[20].y_pos := 264 - GAMEOVER_Y_OFFSET;
  g_vars.objects_tbl[20].spr_num := $1C4;
  g_vars.objects_tbl[21].x_pos := 150;
  g_vars.objects_tbl[21].y_pos := 289 - GAMEOVER_Y_OFFSET;
  g_vars.objects_tbl[21].spr_num := $68;
  g_vars.objects_tbl[22].x_pos := 150;
  g_vars.objects_tbl[22].y_pos := 281 - GAMEOVER_Y_OFFSET;
  g_vars.objects_tbl[22].spr_num := $62;
  g_vars.objects_tbl[31].x_friction := 0;
  g_vars.objects_tbl[31].data.m.anim := gameover_anim1_data;
  g_vars.objects_tbl[32].x_friction := 85;
  g_vars.objects_tbl[32].data.m.anim := gameover_anim3_data;
  g_vars.objects_tbl[33].x_friction := 170;
  g_vars.objects_tbl[33].data.m.anim := gameover_anim3_data;
  timer_counter := 0: Integer;
do
  begin
    do_gameover_animation_helper;
    level_draw_objects;
    level_update_panel;
    g_sys.update_screen;
    g_sys.render_clear_sprites;
    level_wait;
    if g_sys.input.quit then
    begin
      exit;
    end;
  end; while (timer_counter < 630) and ( not g_sys.input.space);
  video_set_sprite_pos_flags(0);
end;

procedure do_level;
begin
  static const uint8_t music_tbl[] :=  begin  9, 9, 0, 0, 0, 13, 4, 4, 10, 13, 16, 16, 16, 9, 14, 4  end;
  play_music(music_tbl[g_vars.level_num]);
  load_level_data(g_vars.level_num);
  set_level_palette;
  video_load_sprites;
  video_load_front_tiles;
  video_clear;
  level_reset;
  level_reset_objects;
  level_init_tilemap;
  level_clear_panel;
  level_draw_panel;
  level_sync;
  g_vars.monster.type10_dist := 0;
  g_vars.monster.type0_hdir := 0;
  random_reset;
  while not g_sys.input.quit do
  begin
    level_update_objects_hit_animation;
    level_update_objects_axe;
    level_update_objects_monsters;
    level_update_objects_club_projectiles;
    level_update_objects_bonuses;
    level_update_objects_bonus_scores;
    level_update_objects_decors;
    level_update_player;
    level_update_player_collision;
    level_update_objects_items;
    level_update_gates;
    level_update_columns;
    g_vars.tilemap_adjust_player_pos_flag := false;
    level_update_scrolling;
    level_update_tilemap;
    level_draw_panel;
    level_draw_orbs;
    level_draw_objects;
    level_draw_front_tiles;
    level_draw_flies;
    level_draw_snow;
    if (not level_update_objects_anim) then
    begin
      break;
    end;
    level_update_panel;
    level_sync;
    level_update_light_palette;
    level_update_player_bonuses;
    level_shake_screen;
  end;
end;
