
(* monsters logic *)

#include 'game.h'
#include 'resource.h'
#include 'util.h'

procedure monster_reset(struct object_t *obj, struct level_monster_t *m);
begin
  m.current_tick := 0;
  obj.spr_num := $FFFF;
  m.flags &:=  not 4;
  if ((m.flags) and (2) = 0) then
  begin
    m.spr_num := $FFFF;
  end;
end;

procedure monster_func1_helper(struct object_t *obj, int16_t x_pos, int16_t y_pos);
begin
  struct level_monster_t *m := obj.data.m.ref;
  if obj.data.m.state = $FF then
  begin
    exit;
  end;
  if (obj.spr_num) and ($2000) then
  begin
    exit;
  end;
  const int dx := abs(x_pos - g_vars.objects_tbl[1].x_pos);
  if dx <= TILEMAP_SCREEN_W then
  begin
    const int dy := abs(y_pos - g_vars.objects_tbl[1].y_pos);
    if (dy <= TILEMAP_SCREEN_H + (300 - 176)) then
    begin
      exit;
    end;
  end;
  if obj.data.m.state < 10 then
  begin
    obj.spr_num := $FFFF;
    m.flags &:=  not 4;
    m.current_tick := 0;
  end;
  else
  begin
    monster_reset(obj, m);
  end;
end;

static bool monster_next_tick(struct level_monster_t *m)
begin
  if m.current_tick < UCHAR_MAX then
  begin
    Inc(m.current_tick);  
  end;
  return ((m.current_tick shr 2) < m.respawn_ticks);
end;

procedure monster_change_next_anim(struct object_t *obj);
begin
  const uint8_t *p := obj.data.m.anim;
  while ((int16_t)READ_LE_UINT16(p) >= 0) do
  begin
    p := p + 2;
  end;
  obj.data.m.anim := p + 2;
end;

procedure monster_change_prev_anim(struct object_t *obj);
begin
  const uint8_t *p := obj.data.m.anim;
do
  begin
    p := p - 2;
  end; while ((int16_t)READ_LE_UINT16(p) >= 0);
  obj.data.m.anim := p;
end;

static struct orb_t *find_orb
begin
  for i := 0 to 19 {20 - 1} do
  begin
    struct orb_t *r := @g_vars.orb_tbl[i];
    if r.x_pos = $FFFF then
    begin
      return r;
    end;
  end;
  return 0;
end;

procedure monster_add_orb(struct level_monster_t *m, int index, int step);
begin
  step := step shr 2;
  uint8_t radius := step;
  for i := 0 to 2 {3 - 1} do
  begin
    struct orb_t *r := find_orb;
    if r then
    begin
      r.x_pos := m.x_pos;
      r.y_pos := m.y_pos - 24;
      r.radius := radius;
      r.index_tbl := index;
      radius := radius + step;
    end;
  end;
end;

procedure monster_rotate_pos(struct object_t *obj, struct level_monster_t *m);
begin
  obj.x_pos := m.x_pos + ((m.type4.radius * (((int8_t)cos_tbl[m.type4.angle]) shr 2)) shr 4);
  obj.y_pos := m.y_pos + ((m.type4.radius * (((int8_t)sin_tbl[m.type4.angle]) shr 2)) shr 4);
  monster_add_orb(m, m.type4.angle, m.type4.radius);
end;

procedure monster_update_y_velocity(struct object_t *obj, struct level_monster_t *m);
begin
  if ((m.flags) and (1) <> 0) and (((obj.spr_num) and ($2000) <> 0) or (g_vars.objects_tbl[1].y_pos >= obj.y_pos)) then
  begin
    if obj.data.m.y_velocity < 240 then
    begin
      obj.data.m.y_velocity := obj.data.m.y_velocity + 15;
    end;
  end;
  else
  begin
    monster_reset(obj, m);
  end;
end;

procedure monster_func1_type0(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    if (monster_next_tick(m)) then
    begin
      exit;
    end;
    if obj.y_pos - g_vars.objects_tbl[1].y_pos >= TILEMAP_SCREEN_H then
    begin
      monster_reset(obj, m);
    end;
  else
  begin
    m.flags := 8;
      obj.data.m.state := 1;
    end;
  end
  else if state = 1 then
  begin
    if obj.data.m.y_velocity <> 0 then
    begin
      exit;
    end;
    obj.data.m.state := 2;
    const int x_vel := (obj.x_pos < g_vars.objects_tbl[1].x_pos) ? 32 : -32;
    obj.data.m.x_velocity := x_vel;
    monster_change_next_anim(obj);
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type2(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state < 2 then
  begin
    monster_add_orb(m, 0, obj.y_pos - m.y_pos);
    if state = 0 then
    begin
      obj.data.m.y_velocity := m.type2.unkE shl 4;
      const int dy := obj.y_pos - m.y_pos;
      if m.type2.y_range >= dy then
      begin
        exit;
      end;
      obj.data.m.state := 1;
      monster_change_next_anim(obj);
  end
  else if state = 1 then
  begin
    obj.data.m.y_velocity := -(m.type2.unkE shl 4);
      const int dy := obj.y_pos - m.y_pos;
      if dy >= 0 then
      begin
        exit;
      end;
      obj.data.m.state := 0;
      monster_change_prev_anim(obj);
    end;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type3(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    if (monster_next_tick(m)) then
    begin
      exit;
    end;
    const int dx := abs(m.x_pos - g_vars.objects_tbl[1].x_pos) shr 4;
    if m.type3.unkD < dx then
    begin
      exit;
    end;
    m.flags &:=  not 0x10;
    obj.data.m.state := 1;
    obj.data.m.y_velocity := 32;
    monster_change_next_anim(obj);
  end
  else if state = 1 then
  begin
    monster_add_orb(m, 0, obj.y_pos - m.y_pos);
    const uint16_t pos := ((obj.y_pos shr 4) shl 8)) or ((obj.x_pos shr 4);
    const uint8_t tile_num := level_get_tile(pos);
    if g_res.level.tile_attributes1[tile_num] = 0 then
    begin
      exit;
    end;
    obj.y_pos &:=  not 15;
    obj.data.m.y_velocity := 0;
    obj.data.m.state := 2;
    m.flags := m.flags or $48;
    obj.data.m.x_velocity := (g_vars.objects_tbl[1].x_pos >= obj.x_pos) ? 48 : -48;
    monster_change_next_anim(obj);
  end
  else if state = 2 then
  begin
    if obj.x_pos < 0 then
    begin
      obj.data.m.x_velocity := -obj.data.m.x_velocity;
    end;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type4(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    if (monster_next_tick(m)) then
    begin
      exit;
    end;
    const int dy := obj.y_pos - m.y_pos;
    monster_add_orb(m, 0, dy);
    if m.type4.radius > dy then
    begin
      obj.y_pos := obj.y_pos + 2;
    end;
  else
  begin
    obj.data.m.state := 1;
  end;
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
    if (m.type4.angle) and ($80) then
    begin
      Inc(m.type4.angle_step);  
    end;
  else
  begin
    Dec(m.type4.angle_step);  
  end;
    m.type4.angle := m.type4.angle + m.type4.angle_step;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type5(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    const int x_vel := (obj.x_pos <= g_vars.objects_tbl[1].x_pos) ? 1 : -1;
    obj.data.m.x_velocity := x_vel;
    const int dx := abs(g_vars.objects_tbl[1].x_pos - obj.x_pos) shr 4;
    if m.type5.x_range < dx then
    begin
      exit;
    end;
    const int dy := abs(g_vars.objects_tbl[1].y_pos - obj.y_pos) shr 4;
    if m.type5.y_range < dy then
    begin
      exit;
    end;
    obj.data.m.state := 10;
  x := m.type5.unkF shl 4: integer;
    obj.data.m.y_velocity := x;
    if obj.data.m.x_velocity < 0 then
    begin
      x := -x;
    end;
    obj.data.m.x_velocity := x;
  end
  else if state = 10 then
  begin
    if (abs(obj.y_pos - g_vars.objects_tbl[1].y_pos) <= 8) then
    begin
      obj.data.m.state := 11;
      obj.data.m.y_velocity := 10;
    end;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type6(struct object_t *obj);
begin
  
const
  data: array[0..19] of uint8_t = (
    $40, $28, $50, $26, $10, $30, $20, $36, $10, $3C, $08, $32, $F8, $32, $F0,
    $30, $E0, $28, $F0, $FF
  );
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const int x_vel := (obj.x_pos <= g_vars.objects_tbl[1].x_pos) ? 1 : -1;
  obj.data.m.x_velocity := x_vel;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    const int dx := abs(g_vars.objects_tbl[1].x_pos - obj.x_pos) shr 4;
    if m.type6.x_range < dx then
    begin
      exit;
    end;
    obj.data.m.state := 1;
    m.type6.pos := data;
  end
  else if state = 1 then
  begin
    const uint8_t *p := m.type6.pos;
  flag := false: boolean;
  d := 3: integer;
    int x := g_vars.objects_tbl[1].x_pos + (int8_t)p[0] - obj.x_pos;
    if x <= 0 then
    begin
      x := -x;
      d := -d;
    end;
    if x >= 3 then
    begin
      obj.x_pos := obj.x_pos + d;
      flag := true;
    end;
    int y := (int8_t)p[1];
    if g_vars.player_anim_0x40_flag <> 0 then
    begin
      y := y + 5;
    end;
    y := g_vars.objects_tbl[1].y_pos - y - obj.y_pos;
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
      begin
        m.type6.pos := data;
      end;
  else
  begin
    m.type6.pos := p + 2;
  end;
end;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type7(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    const int x_vel := (obj.x_pos <= g_vars.objects_tbl[1].x_pos) ? 1 : -1;
    obj.data.m.x_velocity := x_vel;
    const int dx := abs(g_vars.objects_tbl[1].x_pos - obj.x_pos) shr 4;
    if m.type7.unkD < dx then
    begin
      exit;
    end;
    obj.data.m.state := 10;
  x := m.type7.unkE shl 4: integer;
    obj.data.m.y_velocity := x;
    if (obj.data.m.x_velocity) and ($5000) then (* typo, should be $8000, eg. < 0 ? *)
    begin
      x := -x;
    end;
    obj.data.m.x_velocity := x;
    monster_change_next_anim(obj);
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type8_helper(struct object_t *obj, struct level_monster_t *m);
begin
  obj.data.m.y_velocity := -(m.type8.y_step shl 4);
  x_vel := m.type8.x_step shl 4: integer;
  if g_vars.objects_tbl[1].x_pos <= obj.x_pos then
  begin
    x_vel := -x_vel;
  end;
  obj.data.m.x_velocity := x_vel;
  obj.data.m.state := 10;
  m.flags := m.flags or $2C;
  monster_change_next_anim(obj);
end;

procedure monster_func1_type8(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  if obj.data.m.x_velocity = 0 then
  begin
    const int dx := (obj.x_pos <= g_vars.objects_tbl[1].x_pos) ? 1 : -1;
    obj.data.m.x_velocity := dx;
  end;
  const uint8_t state := obj.data.m.state;
  if (state = 0) and ( not monster_next_tick(m)) then
  begin
    const int dx := abs(g_vars.objects_tbl[1].x_pos - obj.x_pos);
    if (m.type8.x_range < (dx shr 4)) then
    begin
      exit;
    end;
    const int dy := abs(g_vars.objects_tbl[1].y_pos - obj.y_pos);
    if (m.type8.y_range < (dy shr 4)) then
    begin
      exit;
    end;
    monster_func1_type8_helper(obj, m);
  end
  else if state = 10 then
  begin
    if obj.data.m.y_velocity < 0 then
    begin
      exit;
    end;
    obj.data.m.state := 11;
    monster_change_next_anim(obj);
  end
  else if state = 11 then
  begin
    if obj.data.m.y_velocity > 0 then
    begin
      exit;
    end;
    obj.data.m.state := 12;
    monster_change_prev_anim(obj);
    monster_change_prev_anim(obj);
    obj.data.m.x_velocity := 0;
    m.current_tick := 0;
  end
  else if (state = 12) and ( not monster_next_tick(m)) then
  begin
    monster_func1_type8_helper(obj, m);
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type9(struct object_t *obj);
begin
  struct level_monster_t *m := obj.data.m.ref;
  if ((obj.spr_num) and ($2000) = 0) and (obj.data.m.state <> $FF) then
  begin
    const int dy := abs(obj.y_pos - g_vars.objects_tbl[1].y_pos);
    if (dy >= 190) or ((g_vars.objects_tbl[1].x_pos < m.type9.unkD) and (g_vars.objects_tbl[1].x_pos + 480 < m.type9.unkD)) or ((g_vars.objects_tbl[1].x_pos >= m.type9.unkD) and (m.type9.unkF + 480 <= g_vars.objects_tbl[1].x_pos)) then
    begin
      obj.spr_num := $FFFF;
      m.flags &:=  not 4;
      exit;
    end;
  end;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    obj.data.m.x_velocity := m.type9.x_step;
    const int x := m.type9.x_step + 3;
    if x <= m.type9.x_dist then
    begin
      m.type9.x_step := x;
    end;
    if m.type9.unkF < obj.x_pos then
    begin
      obj.data.m.state := 1;
    end;
  end
  else if state = 1 then
  begin
    obj.data.m.x_velocity := m.type9.x_step;
    const int x := m.type9.x_step - 3;
    if x >= -m.type9.x_dist then
    begin
      m.type9.x_step := x;
    end;
    if m.type9.unkD >= obj.x_pos then
    begin
      obj.data.m.state := 0;
    end;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1_type10(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if (g_vars.level_num = 5) and (g_vars.shake_screen_counter <> 0) and (state <> 3) and (state <> $FF) then
  begin
    m.current_tick := 1;
  end;
  if state = 0 then
  begin
    m.flags := m.flags or $18;
    if obj.data.m.y_velocity = 0 then
    begin
      obj.data.m.state := 1;
    end;
  end
  else if state = 1 then
  begin
    if obj.data.m.y_velocity <> 0 then
    begin
      obj.data.m.state := 0;
    end;
  else
  begin
    m.current_tick := 30;
      obj.data.m.state := 2;
      monster_change_next_anim(obj);
    end;
  end
  else if state = 2 then
  begin
    const int dx := abs(obj.data.m.x_velocity);
    if dx < 16 then
    begin
      if g_vars.monster.hit_mask = 0 then
      begin
        exit;
      end;
      m.flags := $F;
  x_vel := m.type10.unkD: integer;
      if obj.x_pos >= g_vars.objects_tbl[1].x_pos then
      begin
        x_vel := -x_vel;
      end;
      obj.data.m.x_velocity := x_vel;
    end;
    if ((g_vars.level_draw_counter) and (3) = 0) then
    begin
      Dec(m.current_tick);  
      if m.current_tick = 0 then
      begin
        obj.data.m.state := 3;
        obj.data.m.y_velocity := 0;
        obj.data.m.x_velocity := (obj.data.m.x_velocity < 0) ? -1 : 0;
        m.flags := $36;
        monster_change_next_anim(obj);
      end;
    end;
  end
  else if state = 3 then
  begin
    if g_vars.monster.hit_mask = 0 then
    begin
      exit;
    end;
    monster_reset(obj, m);
  end
  else if state = $FF then
  begin
    if ((m.flags) and (1) <> 0) and (((obj.data.m.flags) and ($20) <> 0) or (g_vars.objects_tbl[1].y_pos >= obj.y_pos)) then
    begin
      if obj.data.m.y_velocity < 240 then
      begin
        obj.data.m.y_velocity := obj.data.m.y_velocity + 15;
      end;
    end;
  else
  begin
    monster_reset(obj, m);
  end;
end;
  end;

procedure monster_func1_type11(struct object_t *obj);
begin
  monster_func1_helper(obj, obj.x_pos, obj.y_pos);
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    if g_vars.monster.hit_mask = 0 then
    begin
      exit;
    end;
    obj.data.m.state := 1;
    m.flags &:=  not 0x10;
  x_vel := m.type11.unkD shl 4: integer;
    if g_vars.objects_tbl[1].x_pos <= obj.x_pos then
    begin
      x_vel := -x_vel;
    end;
    obj.data.m.x_velocity := x_vel;
    obj.data.m.y_velocity := -(m.type11.unkE shl 4);
  end
  else if state = 1 then
  begin
    if (obj.data.m.y_velocity < (m.type11.unkF shl 4)) then
    begin
      obj.data.m.y_velocity := obj.data.m.y_velocity + 8;
    end;
  end
  else if state = $FF then
  begin
    if ((obj.data.m.flags) and ($20) <> 0) or (g_vars.objects_tbl[1].y_pos >= obj.y_pos) then
    begin
      if obj.data.m.y_velocity < 240 then
      begin
        obj.data.m.y_velocity := obj.data.m.y_velocity + 15;
      end;
    end;
  else
  begin
    monster_reset(obj, m);
  end;
end;
  end;

procedure monster_func1_type12(struct object_t *obj);
begin
  struct level_monster_t *m := obj.data.m.ref;
  const uint8_t state := obj.data.m.state;
  if state = 0 then
  begin
    x_vel := m.type12.unkD: integer;
    if g_vars.objects_tbl[1].x_pos < obj.x_pos then
    begin
      x_vel := -x_vel;
    end;
    obj.data.m.x_velocity := x_vel shl 4;
    obj.data.m.state := 1;
  end
  else if state = 1 then
  begin
    if (obj.data.m.flags) and ($20) then
    begin
      m.current_tick := 0;
    end;
  else
  begin
    Inc(m.current_tick);  
      if m.current_tick >= 154 then
      begin
        obj.data.m.state := $FF;
      end;
    end;
  end
  else if state = $FF then
  begin
    monster_update_y_velocity(obj, m);
  end;
end;

procedure monster_func1(int type, struct object_t *obj);
begin
  case type  of
  begin
    0:
    monster_func1_type0(obj);
    break;
  1:
    monster_func1_helper(obj, obj.x_pos, obj.y_pos);
    break;
  2:
    monster_func1_type2(obj);
    break;
  3:
    monster_func1_type3(obj);
    break;
  4:
    monster_func1_type4(obj);
    break;
  5:
    monster_func1_type5(obj);
    break;
  6:
    monster_func1_type6(obj);
    break;
  7:
    monster_func1_type7(obj);
    break;
  8:
    monster_func1_type8(obj);
    break;
  9:
    monster_func1_type9(obj);
    break;
  10:
    monster_func1_type10(obj);
    break;
  11:
    monster_func1_type11(obj);
    break;
  12:
    monster_func1_type12(obj);
    break;
  default:
    print_warning('monster_func1 unhandled monster type %d', type);
    break;
  end;
end;

static struct object_t *find_object_monster
begin
  for i := 0 to MONSTERS_COUNT - 1 do
  begin
    struct object_t *obj := @g_vars.objects_tbl[11 + i];
    if obj.spr_num = $FFFF then
    begin
      return obj;
    end;
  end;
  return 0;
end;

static bool monster_init_object(struct level_monster_t *m)
begin
  struct object_t *obj := find_object_monster;
  if obj then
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
    return true;
  end;
  return false;
end;

static bool monster_is_visible(int x_pos, int y_pos)
begin
  const int dx := (x_pos shr 4) - g_vars.tilemap.x;
  if (dx < -2) or (dx > (TILEMAP_SCREEN_W + 2)) then
  begin
    return false;
  end;
  const int dy := (y_pos shr 4) - g_vars.tilemap.y;
  if (dy < -2) or (dy > (TILEMAP_SCREEN_H + 2)) then
  begin
    return false;
  end;
  return true;
end;

static bool monster_func2_type0(struct level_monster_t *m)
begin
  const uint16_t x := m.x_pos;
  const uint16_t y := m.y_pos;
  const int dx := (g_vars.objects_tbl[1].x_pos shr 4) - (x) and (255);
  if dx < 0 then
  begin
    return false;
  end;
  if ((y) and (255) < dx) then
  begin
    return false;
  end;
  const int dy := (g_vars.objects_tbl[1].y_pos shr 4) - (x shr 8);
  if dy < 0 then
  begin
    return false;
  end;
  if ((y shr 8) < dy) then
  begin
    return false;
  end;
  struct object_t *obj := find_object_monster;
  if not obj then
  begin
    return false;
  end;
  obj.data.m.hit_jump_counter := 0;
  g_vars.monster.current_object := obj;
  g_vars.monster.type0_hdir := g_vars.monster.type0_hdir xor 1;
  obj.x_pos := g_vars.objects_tbl[1].x_pos + ((g_vars.monster.type0_hdir = 0) ? 192 : -192);
  obj.y_pos := g_vars.objects_tbl[1].y_pos - TILEMAP_SCREEN_H;
  obj.spr_num := m.spr_num;
  obj.data.m.ref := m;
  m.flags := 7;
  obj.data.m.x_velocity := 0;
  obj.data.m.y_velocity := 0;
  obj.data.m.state := 0;
  obj.data.m.energy := m.energy;
  return true;
end;

static bool monster_func2_type1(struct level_monster_t *m)
begin
  if (not monster_is_visible(m.x_pos, m.y_pos)) then
  begin
    return false;
  end;
  return monster_init_object(m);
end;

static bool monster_func2_type2(struct level_monster_t *m)
begin
  if (not monster_is_visible(m.x_pos, m.y_pos)) then
  begin
    return false;
  end;
  struct object_t *obj := find_object_monster;
  if obj then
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
    return true;
  end;
  return false;
end;

static bool monster_func2_type3(struct level_monster_t *m)
begin
  if (not monster_func2_type1(m)) then
  begin
    return false;
  end;
  m.flags := $37;
  return true;
end;

static bool monster_func2_type4(struct level_monster_t *m)
begin
  if (not monster_func2_type1(m)) then
  begin
    return false;
  end;
  m.flags := 5;
  m.type4.angle := 0;
  m.type4.angle_step := 0;
  return true;
end;

static bool monster_func2_type5_6_7_8(struct level_monster_t *m)
begin
  if (not monster_func2_type1(m)) then
  begin
    return false;
  end;
  m.flags := 5;
  return true;
end;

static bool monster_func2_type9(struct level_monster_t *m)
begin
  m.type9.x_step := 0;
  uint8_t flags := m.flags;
  if (not monster_func2_type1(m)) then
  begin
    return false;
  end;
  flags := flags or 5;
  if g_vars.level_num = 6 then
  begin
    flags := flags or $80;
  end;
  m.flags := flags;
  return true;
end;

static bool monster_func2_type10(struct level_monster_t *m)
begin
  if (g_vars.level_num = 5) and ((g_vars.shake_screen_counter <> 0) or (g_vars.boss_level5.state = 3)) then
  begin
    return false;
  end;
  if m.current_tick < UCHAR_MAX then
  begin
    Inc(m.current_tick);  
  end;
  if (m.respawn_ticks > (m.current_tick shr 2)) then
  begin
    return false;
  end;
  const uint16_t x := m.x_pos;
  const uint16_t y := m.y_pos;
  const int dx := (g_vars.objects_tbl[1].x_pos shr 4) - (x) and (255);
  if dx < 0 then
  begin
    return false;
  end;
  if ((y) and (255) < dx) then
  begin
    return false;
  end;
  const int dy := (g_vars.objects_tbl[1].y_pos shr 4) - (x shr 8);
  if dy < 0 then
  begin
    return false;
  end;
  if ((y shr 8) < dy) then
  begin
    return false;
  end;
  struct object_t *obj := find_object_monster;
  if not obj then
  begin
    return false;
  end;
  obj.data.m.hit_jump_counter := 0;
  g_vars.monster.current_object := obj;

const
  dist_tbl: array[0..1] of int16_t = (
    obj.x_pos := g_vars.objects_tbl[1].x_pos + dist_tbl[g_vars.monster.type10_dist) and (7]; ++g_vars.monster.type10_dist; obj.data.m.x_velocity := 0; uint8_t bh := (g_vars.objects_tbl[1].y_pos shr 4) + 4; uint8_t bl := (obj.x_pos shr 4); uint16_t pos := (bh shl 8)) or (bl; for (int i := 0; i < 10) and (pos >= $300; ++i,
    pos -:= $100)  begin if (pos < (g_vars.tilemap.h shl 8))  begin const uint8_t tile_num0 := level_get_tile(pos); if (g_res.level.tile_attributes1[tile_num0] = 0)  begin continue;
  );
      const uint8_t tile_num1 := level_get_tile(pos - $100);
      if g_res.level.tile_attributes1[tile_num1] <> 0 then
      begin
        continue;
      end;
      const uint8_t tile_num2 := level_get_tile(pos - $200);
      if g_res.level.tile_attributes1[tile_num2] = 0 then
      begin
        obj.y_pos := (pos shr 8) shl 4;
        obj.spr_num := m.spr_num;
        obj.data.m.ref := m;
        m.flags := $17;
        obj.data.m.state := 0;
        obj.data.m.y_velocity := 0;
        obj.data.m.energy := m.energy;
        return true;
      end;
    end;
  end;
  return false;
end;

static bool monster_func2_type11(struct level_monster_t *m)
begin
  if m.current_tick < UCHAR_MAX then
  begin
    Inc(m.current_tick);  
  end;
  if (m.respawn_ticks > (m.current_tick shr 2)) or ( not monster_func2_type1(m)) then
  begin
    return false;
  end;
  m.flags := $37;
  g_vars.monster.current_object.y_pos -:= (random_get_number) and ($3F);
  return true;
end;

static bool monster_func2_type12(struct level_monster_t *m)
begin
  if g_vars.objects_tbl[1].y_pos <= m.y_pos then
  begin
    return false;
  end;
  const int dx := abs(m.x_pos - g_vars.objects_tbl[1].x_pos);
  if dx >= TILEMAP_SCREEN_W * 2 then
  begin
    return false;
  end;
  if dx <= TILEMAP_SCREEN_W then
  begin
    const int dy := g_vars.objects_tbl[1].y_pos - m.y_pos;
    if (dy >= 360) or (dy <= 180) then
    begin
      return false;
    end;
  end;
  if m.current_tick < UCHAR_MAX then
  begin
    Inc(m.current_tick);  
  end;
  if (m.respawn_ticks > (m.current_tick shr 2)) then
  begin
    return false;
  end;
  if (not monster_init_object(m)) then
  begin
    return false;
  end;
  m.flags := $8F;
  m.current_tick := 0;
  return true;
end;

bool monster_func2(int type, struct level_monster_t *m)
begin
  case type  of
  begin
    0:
    return monster_func2_type0(m);
  1:
    return monster_func2_type1(m);
  2:
    return monster_func2_type2(m);
  3:
    return monster_func2_type3(m);
  4:
    return monster_func2_type4(m);
  5:
  6:
  7:
  8:
    return monster_func2_type5_6_7_8(m);
  9:
    return monster_func2_type9(m);
  10:
    return monster_func2_type10(m);
  11:
    return monster_func2_type11(m);
  12:
    return monster_func2_type12(m);
  default:
    print_warning('monster_func2 unhandled monster type %d', type);
    break;
  end;
  return false;
end;
