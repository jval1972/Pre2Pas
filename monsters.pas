unit monsters;

interface

uses
  basetypes,
  gamedefs,
  game,
  resources,
  util;

procedure monster_change_prev_anim(const obj: object_p);

procedure monster_change_next_anim(const obj: object_p);

procedure monster_func1(const monster_type: Integer; const obj: object_p);

function monster_func2(const monster_type: Integer; const m: level_monster_p): Boolean;

implementation

uses
  io,
  staticres,
  level;

procedure monster_reset(const obj: object_p; const m: level_monster_p);
begin
  m.current_tick := 0;
  obj.spr_num := $FFFF;
  m.flags := m.flags and not 4;
  if m.flags and 2 = 0 then
    m.spr_num := $FFFF;
end;

procedure monster_func1_helper(const obj: object_p; const x_pos, y_pos: int16_t);
var
  m: level_monster_p;
  dx, dy: Integer;
begin
  if obj.data.m.state = $FF then
    Exit;

  if obj.spr_num and $2000 <> 0 then
    Exit;

  dx := abs(x_pos - g_vars.objects_tbl[PLAYER_OFFSET].x_pos);
  if dx <= TILEMAP_SCREEN_W then
  begin
    dy := abs(y_pos - g_vars.objects_tbl[PLAYER_OFFSET].y_pos);
    if dy <= TILEMAP_SCREEN_H + (300 - 176) then
      Exit;
  end;

  m := obj.data.m.ref;
  if obj.data.m.state < 10 then
  begin
    obj.spr_num := $FFFF;
    m.flags := m.flags and not 4;
    m.current_tick := 0;
  end
  else
    monster_reset(obj, m);
end;

function monster_next_tick(const m: level_monster_p): boolean;
begin
  if m.current_tick < UCHAR_MAX then
    Inc(m.current_tick);  

  Result := m.current_tick shr 2 < m.respawn_ticks;
end;

procedure monster_change_next_anim(const obj: object_p);
var
  p: uint8_pa;
begin
  p := obj.data.m.anim;
  while int16_t(READ_LE_UINT16(@p[0])) >= 0 do
    p := @p[2];
  p := @p[2];
  obj.data.m.anim := p;
end;

procedure monster_change_prev_anim(const obj: object_p);
var
  p: uint8_pa;
  offs: Integer;
begin
  offs := -2;

  p := obj.data.m.anim;
  repeat
    p := @p[offs];
  until int16_t(READ_LE_UINT16(@p[0])) < 0;

  obj.data.m.anim := p;
end;

function find_orb: orb_p;
var
  i: Integer;
begin
  for i := 0 to MAX_ORB - 1 do
  begin
    Result := @g_vars.orb_tbl[i];
    if Result.x_pos = $FFFF then
      Exit;
  end;
  Result := nil;
end;

procedure monster_add_orb(const m: level_monster_p; const index, step: Integer);
var
  i: Integer;
  radius: uint8_t;
  r: orb_p;
begin
  radius := RSHIFT32(step, 2);
  for i := 0 to 2 {3 - 1} do
  begin
    r := find_orb;
    if r <> nil then
    begin
      r.x_pos := m.x_pos;
      r.y_pos := m.y_pos - 24;
      r.radius := radius;
      r.index_tbl := index;
      radius := radius + RSHIFT32(step, 2);
    end;
  end;
end;

procedure monster_rotate_pos(const obj: object_p; const m: level_monster_p);
begin
  obj.x_pos := m.x_pos + RSHIFT16(m.type4.radius * RSHIFT16(int8_t(cos_tbl[m.type4.angle]), 2), 4);
  obj.y_pos := m.y_pos + RSHIFT16(m.type4.radius * RSHIFT16(int8_t(sin_tbl[m.type4.angle]), 2), 4);
  monster_add_orb(m, m.type4.angle, m.type4.radius);
end;

procedure monster_update_y_velocity(const obj: object_p; const m: level_monster_p);
begin
  if (m.flags and 1 <> 0) and ((obj.spr_num and $2000 <> 0) or (g_vars.objects_tbl[PLAYER_OFFSET].y_pos >= obj.y_pos)) then
  begin
    if obj.data.m.y_velocity < 240 then
      obj.data.m.y_velocity := obj.data.m.y_velocity + 15;
  end
  else
    monster_reset(obj, m);
end;

procedure monster_func1_type0(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  x_vel: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    if monster_next_tick(m) then
      Exit;

    if obj.y_pos - g_vars.objects_tbl[PLAYER_OFFSET].y_pos >= TILEMAP_SCREEN_H then
      monster_reset(obj, m)
    else
    begin
      m.flags := 8;
      obj.data.m.state := 1;
    end;
  end
  else if state = 1 then
  begin
    if obj.data.m.y_velocity <> 0 then
      Exit;

    obj.data.m.state := 2;
    if obj.x_pos < g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
      x_vel := 32
    else
      x_vel := -32;
    obj.data.m.x_velocity := x_vel;
    monster_change_next_anim(obj);
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type2(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  dy: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state < 2 then
  begin
    monster_add_orb(m, 0, obj.y_pos - m.y_pos);
    if state = 0 then
    begin
      obj.data.m.y_velocity := m.type2.unkE * 16;
      dy := obj.y_pos - m.y_pos;
      if m.type2.y_range >= dy then
        Exit;

      obj.data.m.state := 1;
      monster_change_next_anim(obj);
    end
    else if state = 1 then
    begin
      obj.data.m.y_velocity := -(m.type2.unkE * 16);
      dy := obj.y_pos - m.y_pos;
      if dy >= 0 then
        Exit;

      obj.data.m.state := 0;
      monster_change_prev_anim(obj);
    end;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type3(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  dx: Integer;
  lpos: uint16_t;
  tile_num: uint8_t;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    if monster_next_tick(m) then
      Exit;

    dx := m.x_pos - g_vars.objects_tbl[PLAYER_OFFSET].x_pos;
    if dx < 0 then
      dx := -dx;
     dx := RSHIFT32(dx, 4);
    if m.type3.unkD < dx then
      Exit;

    m.flags := m.flags and not $10;
    obj.data.m.state := 1;
    obj.data.m.y_velocity := 32;
    monster_change_next_anim(obj);
  end
  else if state = 1 then
  begin
    monster_add_orb(m, 0, obj.y_pos - m.y_pos);
    lpos := (RSHIFT16(obj.y_pos, 4) shl 8) or RSHIFT16(obj.x_pos, 4);
    tile_num := level_get_tile(lpos);
    if g_res.level.tile_attributes1[tile_num] = 0 then
      Exit;

    obj.y_pos := obj.y_pos and not 15;
    obj.data.m.y_velocity := 0;
    obj.data.m.state := 2;
    m.flags := m.flags or $48;
    if g_vars.objects_tbl[PLAYER_OFFSET].x_pos >= obj.x_pos then
      obj.data.m.x_velocity := 48
    else
      obj.data.m.x_velocity := -48;
    monster_change_next_anim(obj);
  end
  else if state = 2 then
  begin
    if obj.x_pos < 0 then
      obj.data.m.x_velocity := -obj.data.m.x_velocity;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type4(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  dy: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    if monster_next_tick(m) then
      Exit;

    dy := obj.y_pos - m.y_pos;
    monster_add_orb(m, 0, dy);
    if m.type4.radius > dy then
      obj.y_pos := obj.y_pos + 2
    else
      obj.data.m.state := 1;
  end
  else if state = 1 then
  begin
    monster_rotate_pos(obj, m);
    m.type4.angle := m.type4.angle + 4;
    if m.type4.angle >= m.type4.unkE then
    begin
      m.type4.angle := m.type4.unkE;
      obj.data.m.state := 2;
    end;
  end
  else if state = 2 then
  begin
    monster_rotate_pos(obj, m);
    if m.type4.angle and $80 <> 0 then
      Inc(m.type4.angle_step)
    else
      Dec(m.type4.angle_step);
    m.type4.angle := m.type4.angle + m.type4.angle_step;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type5(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  x_vel, x: Integer;
  dx, dy: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    if obj.x_pos <= g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
      x_vel := 1
    else
      x_vel := -1;
    obj.data.m.x_velocity := x_vel;

    dx := g_vars.objects_tbl[PLAYER_OFFSET].x_pos - obj.x_pos;
    if dx < 0 then
      dx := -dx;
    dx := RSHIFT32(dx, 4);
    if m.type5.x_range < dx then
      Exit;

    dy := g_vars.objects_tbl[PLAYER_OFFSET].y_pos - obj.y_pos;
    if dy < 0 then
      dy := -dy;
    dy := RSHIFT32(dy, 4);
    if m.type5.y_range < dy then
      Exit;

    obj.data.m.state := 10;
    x := m.type5.unkF * 16;
    obj.data.m.y_velocity := x;
    if obj.data.m.x_velocity < 0 then
      x := -x;
    obj.data.m.x_velocity := x;
  end
  else if state = 10 then
  begin
    if abs(obj.y_pos - g_vars.objects_tbl[PLAYER_OFFSET].y_pos) <= 8 then
    begin
      obj.data.m.state := 11;
      obj.data.m.y_velocity := 10;
    end;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

const
  type6_data: packed array[0..19] of uint8_t = (
    $40, $28, $50, $26, $10, $30, $20, $36, $10, $3C, $08, $32, $F8, $32, $F0,
    $30, $E0, $28, $F0, $FF
  );

procedure monster_func1_type6(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  x_vel: Integer;
  dx: Integer;
  p: uint8_pa;
  flag: Boolean;
  d, x, y: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  if obj.x_pos <= g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
    x_vel := 1
  else
    x_vel := -1;
  obj.data.m.x_velocity := x_vel;
  state := obj.data.m.state;
  if state = 0 then
  begin
    dx := g_vars.objects_tbl[PLAYER_OFFSET].x_pos - obj.x_pos;
    if dx < 0 then
      dx := -dx;
    dx := RSHIFT32(dx, 4);
    if m.type6.x_range < dx then
      Exit;

    obj.data.m.state := 1;
    m.type6.pos := @type6_data[0];
  end
  else if state = 1 then
  begin
    p := m.type6.pos;
    flag := False;
    d := 3;
    x := g_vars.objects_tbl[PLAYER_OFFSET].x_pos + int8_t(p[0]) - obj.x_pos;
    if x <= 0 then
    begin
      x := -x;
      d := -d;
    end;
    if x >= 3 then
    begin
      obj.x_pos := obj.x_pos + d;
      flag := True;
    end;
    y := int8_t(p[1]);
    if g_vars.player_anim_0x40_flag <> 0 then
      y := y + 5;
    y := g_vars.objects_tbl[PLAYER_OFFSET].y_pos - y - obj.y_pos;
    d := 3;
    if y <= 0 then
    begin
      y := -y;
      d := -d;
    end;
    if y >= 3 then
    begin
      obj.y_pos := obj.y_pos + d;
      flag := true;
    end;
    if flag then
    begin
      if p[2] = $FF then
        m.type6.pos := @type6_data[0]
      else
        m.type6.pos := @p[2];
    end;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type7(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  x_vel, dx, x: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    if obj.x_pos <= g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
      x_vel := 1
    else
      x_vel := -1;
    obj.data.m.x_velocity := x_vel;
    dx := g_vars.objects_tbl[PLAYER_OFFSET].x_pos - obj.x_pos;
    if dx < 0 then
      dx := -dx;
    dx := RSHIFT32(dx, 4);
    if m.type7.unkD < dx then
      Exit;

    obj.data.m.state := 10;
    x := m.type7.unkE * 16;
    obj.data.m.y_velocity := x;
    if obj.data.m.x_velocity and $5000 <> 0 then (* typo, should be $8000, eg. < 0 ? *) // SOS
      x := -x;
    obj.data.m.x_velocity := x;
    monster_change_next_anim(obj);
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type8_helper(const obj: object_p; const m: level_monster_p);
var
  x_vel: Integer;
begin
  obj.data.m.y_velocity := -(m.type8.y_step * 16);
  x_vel := m.type8.x_step * 16;
  if g_vars.objects_tbl[PLAYER_OFFSET].x_pos <= obj.x_pos then
    x_vel := -x_vel;
  obj.data.m.x_velocity := x_vel;
  obj.data.m.state := 10;
  m.flags := m.flags or $2C;
  monster_change_next_anim(obj);
end;

procedure monster_func1_type8(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  dx, dy: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;

  if obj.data.m.x_velocity = 0 then
  begin
    if obj.x_pos <= g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
      dx := 1
    else
      dx := -1;
    obj.data.m.x_velocity := dx;
  end;

  state := obj.data.m.state;
  if state = 0 then
  begin
    if monster_next_tick(m) then
      Exit;

    dx := g_vars.objects_tbl[PLAYER_OFFSET].x_pos - obj.x_pos;
    if dx < 0 then
      dx := -dx;
    dx := RSHIFT32(dx, 4);
    if m.type8.x_range < dx then
      Exit;

    dy := g_vars.objects_tbl[PLAYER_OFFSET].y_pos - obj.y_pos;
    if dy < 0 then
      dy := -dy;
    dy := RSHIFT32(dy, 4);
    if m.type8.y_range < dy then
      Exit;

    monster_func1_type8_helper(obj, m);
  end
  else if state = 10 then
  begin
    if obj.data.m.y_velocity < 0 then
      Exit;

    obj.data.m.state := 11;
    monster_change_next_anim(obj);
  end
  else if state = 11 then
  begin
    if obj.data.m.y_velocity > 0 then
      Exit;

    obj.data.m.state := 12;
    monster_change_prev_anim(obj);
    monster_change_prev_anim(obj);
    obj.data.m.x_velocity := 0;
    m.current_tick := 0;
  end
  else if state = 12 then
  begin
    if monster_next_tick(m) then
      Exit;

    monster_func1_type8_helper(obj, m);
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type9(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  dy, x: Integer;
begin
  m := obj.data.m.ref;
  if (obj.spr_num and $2000 = 0) and (obj.data.m.state <> $FF) then
  begin
    dy := abs(obj.y_pos - g_vars.objects_tbl[PLAYER_OFFSET].y_pos);
    if (dy >= 190) or
      ((g_vars.objects_tbl[PLAYER_OFFSET].x_pos < m.type9.unkD) and (g_vars.objects_tbl[PLAYER_OFFSET].x_pos + 480 < m.type9.unkD)) or
      ((g_vars.objects_tbl[PLAYER_OFFSET].x_pos >= m.type9.unkD) and (m.type9.unkF + 480 <= g_vars.objects_tbl[PLAYER_OFFSET].x_pos)) then
    begin
      obj.spr_num := $FFFF;
      m.flags := m.flags and not 4;
      Exit;
    end;
  end;
  state := obj.data.m.state;
  if state = 0 then
  begin
    obj.data.m.x_velocity := m.type9.x_step;
    x := m.type9.x_step + 3;
    if x <= m.type9.x_dist then
      m.type9.x_step := x;
    if m.type9.unkF < obj.x_pos then
      obj.data.m.state := 1;
  end
  else if state = 1 then
  begin
    obj.data.m.x_velocity := m.type9.x_step;
    x := m.type9.x_step - 3;
    if x >= -m.type9.x_dist then
      m.type9.x_step := x;
    if m.type9.unkD >= obj.x_pos then
      obj.data.m.state := 0;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1_type10(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  dx, x_vel: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if (g_vars.level_num = 5) and (g_vars.shake_screen_counter <> 0) and (state <> 3) and (state <> $FF) then
    m.current_tick := 1;

  if state = 0 then
  begin
    m.flags := m.flags or $18;
    if obj.data.m.y_velocity = 0 then
      obj.data.m.state := 1;
  end
  else if state = 1 then
  begin
    if obj.data.m.y_velocity <> 0 then
      obj.data.m.state := 0
    else
    begin
      m.current_tick := 30;
      obj.data.m.state := 2;
      monster_change_next_anim(obj);
    end;
  end
  else if state = 2 then
  begin
    dx := abs(obj.data.m.x_velocity);
    if dx < 16 then
    begin
      if g_vars.monster.hit_mask = 0 then
        Exit;

      m.flags := $F;
      x_vel := m.type10.unkD;
      if obj.x_pos >= g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
        x_vel := -x_vel;
      obj.data.m.x_velocity := x_vel;
    end;
    if g_vars.level_draw_counter and 3 = 0 then
    begin
      Dec(m.current_tick);
      if m.current_tick = 0 then
      begin
        obj.data.m.state := 3;
        obj.data.m.y_velocity := 0;
        if obj.data.m.x_velocity < 0 then
          obj.data.m.x_velocity := -1
        else
          obj.data.m.x_velocity := 0;
        m.flags := $36;
        monster_change_next_anim(obj);
      end;
    end;
  end
  else if state = 3 then
  begin
    if g_vars.monster.hit_mask = 0 then
      Exit;

    monster_reset(obj, m);
  end
  else if state = $FF then
  begin
    if (m.flags and 1 <> 0) and ((obj.data.m.flags and $20 <> 0) or (g_vars.objects_tbl[PLAYER_OFFSET].y_pos >= obj.y_pos)) then
    begin
      if obj.data.m.y_velocity < 240 then
        obj.data.m.y_velocity := obj.data.m.y_velocity + 15;
    end
    else
      monster_reset(obj, m);
  end;
end;

procedure monster_func1_type11(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  x_vel: Integer;
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    if g_vars.monster.hit_mask = 0 then
      Exit;

    obj.data.m.state := 1;
    m.flags := m.flags and not $10;
    x_vel := m.type11.unkD * 16;
    if g_vars.objects_tbl[PLAYER_OFFSET].x_pos <= obj.x_pos then
      x_vel := -x_vel;
    obj.data.m.x_velocity := x_vel;
    obj.data.m.y_velocity := -(m.type11.unkE * 16);
  end
  else if state = 1 then
  begin
    if obj.data.m.y_velocity < (m.type11.unkF * 16) then
      obj.data.m.y_velocity := obj.data.m.y_velocity + 8;
  end
  else if state = $FF then
  begin
    if (obj.data.m.flags and $20 <> 0) or (g_vars.objects_tbl[PLAYER_OFFSET].y_pos >= obj.y_pos) then
    begin
      if obj.data.m.y_velocity < 240 then
        obj.data.m.y_velocity := obj.data.m.y_velocity + 15;
    end
    else
      monster_reset(obj, m);
  end;
end;

procedure monster_func1_type12(const obj: object_p);
var
  state: uint8_t;
  m: level_monster_p;
  x_vel: Integer;
begin
  m := obj.data.m.ref;
  state := obj.data.m.state;
  if state = 0 then
  begin
    x_vel := m.type12.unkD;
    if g_vars.objects_tbl[PLAYER_OFFSET].x_pos < obj.x_pos then
      x_vel := -x_vel;
    obj.data.m.x_velocity := x_vel * 16;
    obj.data.m.state := 1;
  end
  else if state = 1 then
  begin
    if obj.data.m.flags and $20 <> 0 then
      m.current_tick := 0
    else
    begin
      Inc(m.current_tick);
      if m.current_tick >= 154 then
        obj.data.m.state := $FF;
    end;
  end
  else if state = $FF then
    monster_update_y_velocity(obj, m);
end;

procedure monster_func1(const monster_type: Integer; const obj: object_p);
begin
  case monster_type of
    0: monster_func1_type0(obj);
    1: monster_func1_helper(obj, obj.x_pos, obj.y_pos);
    2: monster_func1_type2(obj);
    3: monster_func1_type3(obj);
    4: monster_func1_type4(obj);
    5: monster_func1_type5(obj);
    6: monster_func1_type6(obj);
    7: monster_func1_type7(obj);
    8: monster_func1_type8(obj);
    9: monster_func1_type9(obj);
   10: monster_func1_type10(obj);
   11: monster_func1_type11(obj);
   12: monster_func1_type12(obj);
  else
    print_warning('monster_func1 unhandled monster type %d', [monster_type]);
  end;
end;

function find_object_monster: object_p;
var
  i: Integer;
begin
  for i := 0 to MONSTERS_COUNT - 1 do
  begin
    Result := @g_vars.objects_tbl[MONSTERS_OFFSET + i];
    if Result.spr_num = $FFFF then
      Exit;
  end;
  Result := nil;
end;

function monster_init_object(const m: level_monster_p): Boolean;
var
  obj: object_p;
begin
  obj := find_object_monster;
  if obj <> nil then
  begin
    obj.data.m.hit_jump_counter := 0;
    g_vars.monster.current_object := obj;
    obj.x_pos := m.x_pos;
    obj.y_pos := m.y_pos;
    obj.spr_num := m.spr_num;
    obj.data.m.ref := m;
    m.flags := $17;
    obj.data.m.x_velocity := 0;
    obj.data.m.y_velocity := 0;
    obj.data.m.state := 0;
    obj.data.m.energy := m.energy;
    Result := True;
    Exit;
  end;

  Result := False;
end;

function monster_is_visible(const x_pos, y_pos: Integer): Boolean;
var
  dx, dy: Integer;
begin
  dx := RSHIFT32(x_pos, 4) - g_vars.tilemap.x;
  if (dx < -2) or (dx > TILEMAP_SCREEN_W + 2) then
  begin
    Result := False;
    Exit;
  end;

  dy := RSHIFT32(y_pos, 4) - g_vars.tilemap.y;
  if (dy < -2) or (dy > TILEMAP_SCREEN_H + 2) then
  begin
    Result := False;
    Exit;
  end;

  Result := True;
end;

function monster_func2_type0(const m: level_monster_p): Boolean;
var
  x, y: uint16_t;
  dx, dy: Integer;
  obj: object_p;
begin
  x := m.x_pos;
  y := m.y_pos;
  dx := RSHIFT16(g_vars.objects_tbl[PLAYER_OFFSET].x_pos, 4) - (x and 255);
  if dx < 0 then
  begin
    Result := False;
    Exit;
  end;

  if y and 255 < dx then
  begin
    Result := False;
    Exit;
  end;

  dy := RSHIFT16(g_vars.objects_tbl[PLAYER_OFFSET].y_pos, 4) - (x shr 8);
  if dy < 0 then
  begin
    Result := False;
    Exit;
  end;

  if y shr 8 < dy then
  begin
    Result := False;
    Exit;
  end;

  obj := find_object_monster;
  if obj = nil then
  begin
    Result := False;
    Exit;
  end;

  obj.data.m.hit_jump_counter := 0;
  g_vars.monster.current_object := obj;
  g_vars.monster.type0_hdir := g_vars.monster.type0_hdir xor 1;
  if g_vars.monster.type0_hdir = 0 then
    obj.x_pos := g_vars.objects_tbl[PLAYER_OFFSET].x_pos + 192
  else
    obj.x_pos := g_vars.objects_tbl[PLAYER_OFFSET].x_pos - 192;
  obj.y_pos := g_vars.objects_tbl[PLAYER_OFFSET].y_pos - TILEMAP_SCREEN_H;
  obj.spr_num := m.spr_num;
  obj.data.m.ref := m;
  m.flags := 7;
  obj.data.m.x_velocity := 0;
  obj.data.m.y_velocity := 0;
  obj.data.m.state := 0;
  obj.data.m.energy := m.energy;
  Result := True;
end;

function monster_func2_type1(const m: level_monster_p): Boolean;
begin
  if not monster_is_visible(m.x_pos, m.y_pos) then
  begin
    Result := False;
    Exit;
  end;

  Result := monster_init_object(m);
end;

function monster_func2_type2(const m: level_monster_p): Boolean;
var
  obj: object_p;
begin
  if not monster_is_visible(m.x_pos, m.y_pos) then
  begin
    Result := False;
    Exit;
  end;

  obj := find_object_monster;
  if obj <> nil then
  begin
    obj.data.m.hit_jump_counter := 0;
    g_vars.monster.current_object := obj;
    obj.x_pos := m.x_pos;
    obj.y_pos := m.y_pos;
    obj.spr_num := m.spr_num;
    obj.data.m.ref := m;
    m.flags := 5;
    obj.data.m.y_velocity := 0;
    obj.data.m.x_velocity := 0;
    obj.data.m.state := 0;
    obj.data.m.energy := m.energy;
    Result := True;
    Exit;
  end;
  Result := False;
end;

function monster_func2_type3(const m: level_monster_p): Boolean;
begin
  if not monster_func2_type1(m) then
  begin
    Result := False;
    Exit;
  end;

  m.flags := $37;
  Result := True;
end;

function monster_func2_type4(const m: level_monster_p): Boolean;
begin
  if not monster_func2_type1(m) then
  begin
    Result := False;
    Exit;
  end;

  m.flags := 5;
  m.type4.angle := 0;
  m.type4.angle_step := 0;
  Result := True;
end;

function monster_func2_type5_6_7_8(const m: level_monster_p): Boolean;
begin
  if not monster_func2_type1(m) then
  begin
    Result := False;
    Exit;
  end;

  m.flags := 5;
  Result := True;
end;

function monster_func2_type9(const m: level_monster_p): Boolean;
var
  flags: uint8_t;
begin
  m.type9.x_step := 0;
  flags := m.flags;
  if not monster_func2_type1(m) then
  begin
    Result := False;
    Exit;
  end;

  flags := flags or 5;
  if g_vars.level_num = 6 then
    flags := flags or $80;
  m.flags := flags;
  Result := True;
end;

const
  dist_tbl: packed array[0..7] of int16_t = (
    120, 100, -90, 110, -120, 40, 80, 60
  );

function monster_func2_type10(const m: level_monster_p): Boolean;
var
  x, y: uint16_t;
  dx, dy: Integer;
  obj: object_p;
  bh, bl: uint8_t;
  lpos: uint16_t;
  i: Integer;
  tile_num0, tile_num1, tile_num2: uint8_t;
begin
  if (g_vars.level_num = 5) and ((g_vars.shake_screen_counter <> 0) or (g_vars.boss_level5.state = 3)) then
  begin
    Result := False;
    Exit;
  end;

  if m.current_tick < UCHAR_MAX then
    Inc(m.current_tick);

  if m.respawn_ticks > (m.current_tick div 4) then
  begin
    Result := False;
    Exit;
  end;

  x := m.x_pos;
  y := m.y_pos;
  dx := RSHIFT32(g_vars.objects_tbl[PLAYER_OFFSET].x_pos, 4) - (x and 255);
  if dx < 0 then
  begin
    Result := False;
    Exit;
  end;

  if y and 255 < dx then
  begin
    Result := False;
    Exit;
  end;

  dy := RSHIFT16(g_vars.objects_tbl[PLAYER_OFFSET].y_pos, 4) - (x shr 8);
  if dy < 0 then
  begin
    Result := False;
    Exit;
  end;

  if RSHIFT32(y, 8) < dy then
  begin
    Result := False;
    Exit;
  end;

  obj := find_object_monster;
  if obj = nil then
  begin
    Result := False;
    Exit;
  end;

  obj.data.m.hit_jump_counter := 0;
  g_vars.monster.current_object := obj;

  obj.x_pos := g_vars.objects_tbl[PLAYER_OFFSET].x_pos + dist_tbl[g_vars.monster.type10_dist and 7];
  Inc(g_vars.monster.type10_dist);
  obj.data.m.x_velocity := 0;
  bh := RSHIFT16(g_vars.objects_tbl[PLAYER_OFFSET].y_pos, 4) + 4;
  bl := RSHIFT16(obj.x_pos, 4);
  lpos := (bh shl 8) or bl;
  for i := 0 to 9 do 
  begin
    if lpos < $300 then
      Break;

    if lpos < g_vars.tilemap.h shl 8 then
    begin
      tile_num0 := level_get_tile(lpos);
      if g_res.level.tile_attributes1[tile_num0] = 0 then
      begin
        lpos := lpos - $100;
        Continue;
      end;

      tile_num1 := level_get_tile(lpos - $100);
      if g_res.level.tile_attributes1[tile_num1] <> 0 then
      begin
        lpos := lpos - $100;
        Continue;
      end;

      tile_num2 := level_get_tile(lpos - $200);
      if g_res.level.tile_attributes1[tile_num2] = 0 then
      begin
        obj.y_pos := RSHIFT32(lpos, 8) * 16;
        obj.spr_num := m.spr_num;
        obj.data.m.ref := m;
        m.flags := $17;
        obj.data.m.state := 0;
        obj.data.m.y_velocity := 0;
        obj.data.m.energy := m.energy;
        Result := True;
        Exit;
      end;

      lpos := lpos - $100;
    end;
  end;

  Result := False;
end;

function monster_func2_type11(const m: level_monster_p): Boolean;
begin
  if m.current_tick < UCHAR_MAX then
    Inc(m.current_tick);

  if (m.respawn_ticks > m.current_tick shr 2) or not monster_func2_type1(m) then
  begin
    Result := False;
    Exit;
  end;

  m.flags := $37;
  g_vars.monster.current_object.y_pos := g_vars.monster.current_object.y_pos - (random_get_number and $3F);
  Result := True;
end;

function monster_func2_type12(const m: level_monster_p): Boolean;
var
  dx, dy: Integer;
begin
  if g_vars.objects_tbl[PLAYER_OFFSET].y_pos <= m.y_pos then
  begin
    Result := False;
    Exit;
  end;

  dx := abs(m.x_pos - g_vars.objects_tbl[PLAYER_OFFSET].x_pos);
  if dx >= TILEMAP_SCREEN_W * 2 then
  begin
    Result := False;
    Exit;
  end;

  if dx <= TILEMAP_SCREEN_W then
  begin
    dy := g_vars.objects_tbl[PLAYER_OFFSET].y_pos - m.y_pos;
    if (dy >= 360) or (dy <= 180) then
    begin
      Result := False;
      Exit;
    end;
  end;

  if m.current_tick < UCHAR_MAX then
    Inc(m.current_tick);

  if m.respawn_ticks > m.current_tick shr 2 then
  begin
    Result := False;
    Exit;
  end;

  if not monster_init_object(m) then
  begin
    Result := False;
    Exit;
  end;

  m.flags := $8F;
  m.current_tick := 0;
  Result := True;
end;

function monster_func2(const monster_type: Integer; const m: level_monster_p): Boolean;
begin
  case monster_type of
    0: Result := monster_func2_type0(m);
    1: Result := monster_func2_type1(m);
    2: Result := monster_func2_type2(m);
    3: Result := monster_func2_type3(m);
    4: Result := monster_func2_type4(m);
    5, 6, 7, 8: Result := monster_func2_type5_6_7_8(m);
    9: Result := monster_func2_type9(m);
   10: Result := monster_func2_type10(m);
   11: Result := monster_func2_type11(m);
   12: Result := monster_func2_type12(m);
  else
    print_warning('monster_func2 unhandled monster type %d', [monster_type]);
    Result := False;
  end;
end;

end.
