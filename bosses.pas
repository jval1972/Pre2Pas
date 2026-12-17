unit bosses;

interface

procedure boss_update;

implementation

uses
  basetypes,
  io,
  util,
  game,
  gamedefs,
  sound,
  level,
  resources,
  staticres;
  
procedure level_update_objects_boss_energy(count: Integer);
var
  obj: object_p;
  i: Integer;
begin
  if count > BARS_COUNT then
    count := BARS_COUNT;

  if count <> 0 then
  begin
    play_music(13);
    for i := 0 to count - 1 do
    begin
      obj := @g_vars.objects_tbl[BARS_OFFSET + i];
      obj.spr_num := $135;
      obj.x_pos := 8 + i * 5;
      obj.y_pos := 170;
    end;
  end;

  for i := count to BARS_COUNT - 1 do
    g_vars.objects_tbl[BARS_OFFSET + i].spr_num := $FFFF;
end;

procedure level_update_objects_boss_hit_player;
var
  x_vel, y_vel: Integer;
begin
  Dec(g_vars.bonus_energy_counter);
  if g_vars.bonus_energy_counter < 0 then
  begin
    g_vars.bonus_energy_counter := 5;
    if g_options.cheats and CHEATS_UNLIMITED_ENERGY = 0 then
    begin
      Dec(g_vars.player_energy);
      if g_vars.player_energy < 0 then
        level_player_die;
    end;
  end;
  g_vars.current_bonus.x_pos := g_vars.objects_tbl[PLAYER_OFFSET].x_pos;
  g_vars.current_bonus.y_pos := g_vars.objects_tbl[PLAYER_OFFSET].y_pos - 48;
  g_vars.current_bonus.spr_num := $2046; (* bones *)
  if g_vars.bonus_energy_counter and 1 <> 0 then
    x_vel := -48
  else
    x_vel := 48;
  y_vel := -128;
  level_add_object23_bonus(x_vel, y_vel, 1);
end;

procedure level_update_boss_gorilla_collide_proj(const obj_player, obj: object_p);
var
  count: Integer;
begin
  if (obj.spr_num = $FFFF) or (obj.spr_num and $2000 = 0) then
    Exit;

  if not level_objects_collide(obj_player, obj) then
    Exit;

  count := 4 - g_res.level.boss_speed;
  if g_vars.boss.change_counter < count then
    g_vars.boss.change_counter := 0
  else
    g_vars.boss.change_counter := g_vars.boss.change_counter - count;

  if g_options.cheats and CHEATS_NO_HIT <> 0 then
    Exit;

  level_update_objects_boss_hit_player;
  play_sound(1);
  obj_player.hit_counter := 44;
  g_vars.player_anim_0x40_flag := 0;
  obj_player.data.p.y_velocity := -128;
  obj_player.x_friction := 3;
  if g_vars.objects_tbl[PLAYER_OFFSET].x_pos >= g_res.level.boss_x_pos then
    obj_player.x_velocity := 128
  else
    obj_player.x_velocity := -128;
  g_vars.player_gravity_flag := 0;
end;

procedure level_update_boss_gorilla_hit_player;
var
  y_vel: Integer;
begin
  if g_vars.restart_level_flag <> 0 then
    Exit;

  level_update_boss_gorilla_collide_proj(@g_vars.objects_tbl[PLAYER_OFFSET], g_vars.boss.obj2);
  level_update_boss_gorilla_collide_proj(@g_vars.objects_tbl[PLAYER_OFFSET], g_vars.boss.obj1);

  if level_objects_collide(@g_vars.objects_tbl[PLAYER_OFFSET], g_vars.boss.obj3) then
  begin
    if g_vars.player_jump_monster_flag <> 0 then
    begin
      y_vel := -64;
      if g_vars.player_input.key_up <> 0 then
      begin
        play_sound(3);
        y_vel := -128;
      end;
      g_vars.objects_tbl[PLAYER_OFFSET].data.p.y_velocity := y_vel;
    end;
  end;
end;

procedure level_update_boss_gorilla_tick;
begin
  if g_vars.boss.change_counter < UCHAR_MAX then
    Inc(g_vars.boss.change_counter);
end;

function level_update_boss_gorilla_find_pos(const num1, num2: uint16_t): uint16_t;
var
  p, finish: uint32_t;
begin
  finish := 138;
  p := 0;
  while p + 3 <= finish do
  begin
    if (boss_gorilla_spr_tbl[p] = num1) and (boss_gorilla_spr_tbl[p + 1] = num2) then
    begin
      Result := boss_gorilla_spr_tbl[p + 2]; (* dy,dx packed as a uint16_t *)
      Exit;
    end;
    p := p + 3;
  end;
  print_warning('boss_gorilla spr range (%d,%d) not found', [num1, num2]);
  Result := $FFFF;
end;

procedure level_update_boss_gorilla_init_objects(p: uint16_p);
var
  i: Integer;
  d: uint16_t;
  dx, dy: int8_t;
  obj: object_p;
  addr: uint16_t;
  num: Integer;
begin
  g_vars.boss.parts[0].spr_num := p^;
  Inc(p);
  g_vars.boss.parts[1].spr_num := p^;
  Inc(p);

  d := level_update_boss_gorilla_find_pos(g_vars.boss.parts[0].spr_num, g_vars.boss.parts[1].spr_num);
  dx := d and 255;
  if g_vars.boss.hdir then
    dx := -dx;

  g_vars.boss.parts[1].x_pos := dx + g_vars.boss.parts[0].x_pos;
  dy := RSHIFT16(d, 8);
  g_vars.boss.parts[1].y_pos := dy + g_vars.boss.parts[0].y_pos;
  for i := 2 to 4 do
  begin
    g_vars.boss.parts[i].spr_num := p^;
    Inc(p);
    d := level_update_boss_gorilla_find_pos(g_vars.boss.parts[1].spr_num, g_vars.boss.parts[i].spr_num);
    dx := d and 255;
    if g_vars.boss.hdir then
      dx := -dx;
    g_vars.boss.parts[i].x_pos := dx + g_vars.boss.parts[1].x_pos;
    dy := RSHIFT16(d, 8);
    g_vars.boss.parts[i].y_pos := dy + g_vars.boss.parts[1].y_pos;
  end;

  if g_vars.boss.anim_num and $40 <> 0 then
  begin
    g_vars.boss.parts[1].y_pos := g_vars.boss.parts[1].y_pos + 2;
    Inc(g_vars.boss.parts[2].y_pos);
    Inc(g_vars.boss.parts[4].y_pos);
    Inc(g_vars.boss.parts[3].y_pos);
  end;
  if g_vars.boss.hdir then
  begin
    for i := 0 to 4 {5 - 1} do
      g_vars.boss.parts[i].spr_num := g_vars.boss.parts[i].spr_num or $8000;
  end;
  for i := 0 to PROJECTILES_COUNT - 1 do
  begin
    obj := @g_vars.objects_tbl[PROJECTILES_OFFSET + i];
    addr := p^;
    Inc(p);
    case addr of
      $A609:
        g_vars.boss.obj1 := obj;
      $A60F:
        g_vars.boss.obj2 := obj;
      $A603:
        g_vars.boss.obj3 := obj;
    end;
    if (addr <> $A5F7) and (addr <> $A5FD) and (addr = $A603) and (addr = $A609) and (addr = $A60F) then
      print_error('level_update_boss_gorilla_init_objects(): Invalid addr=%d', [addr]);
    num := (addr - $A5F7) div 6;
    obj.x_pos := g_vars.boss.parts[num].x_pos;
    obj.y_pos := g_vars.boss.parts[num].y_pos;
    obj.spr_num := g_vars.boss.parts[num].spr_num;
  end;
end;

function level_update_boss_gorilla_collides_obj3(const obj: object_p): boolean;
var
  spr_num: Integer;
begin
  if obj.spr_num = $FFFF then
  begin
    Result := False;
    Exit;
  end;
  spr_num := g_vars.boss.obj1.spr_num and $1FFF;
  if ((spr_num = $196) or (spr_num = $195)) and level_objects_collide(obj, g_vars.boss.obj1) then
  begin
    obj.spr_num := $FFFF;
    Result := False;
    Exit;
  end;
  Result := level_objects_collide(obj, g_vars.boss.obj3);
end;

procedure level_update_boss_gorilla_helper2;
var
  obj: object_p;
  i, j: Integer;
begin
  for i := 0 to 5 {6 - 1} do
  begin
    if i = 1 then
      Continue;

    obj := @g_vars.objects_tbl[i];
    if not level_update_boss_gorilla_collides_obj3(obj) then
      Continue;

    if abs(g_vars.level_draw_counter - g_vars.boss.draw_counter) <= 22 then
      Break;

    play_sound(8);
    g_vars.boss.draw_counter := g_vars.level_draw_counter;
    for j := PROJECTILES_OFFSET to PROJECTILES_OFFSET + PROJECTILES_COUNT - 1 do
      g_vars.objects_tbl[j].spr_num := g_vars.objects_tbl[j].spr_num or $4000;

    g_vars.player_flying_flag := False;
    level_update_boss_gorilla_tick;
    g_res.level.boss_energy := g_res.level.boss_energy - g_vars.player_club_power;
    if g_res.level.boss_energy < 0 then
    begin
      g_res.level.boss_state := 6;
      g_vars.boss.y_velocity := -240;
      Break;
    end;

    if g_vars.player_club_power > 20 then
    begin
      if g_res.level.boss_x_pos >= g_vars.objects_tbl[PLAYER_OFFSET].x_pos then
        g_vars.boss.x_velocity := 48
      else
        g_vars.boss.x_velocity := -48;
      if g_vars.boss.y_velocity > 0 then
        g_vars.boss.y_velocity := -128
      else
        g_vars.boss.y_velocity := -64;
      g_res.level.boss_state := 5;
    end;
    g_vars.boss.state_counter := 0;
    obj.spr_num := $FFFF;
    Break;
  end;
end;

const
  data_st0: packed array[0..12] of uint8_t = (
    $00, $00, $00, $00, $00, $00, $40, $40, $40, $40, $40, $40, $F4
  );

  data_st1: packed array[0..6] of uint8_t = (
    $00, $00, $00, $40, $40, $40, $FA
  );

  data_st2a: packed array[0..1] of uint8_t = (
    $04, $FF
  );

  data_st2b: packed array[0..1] of uint8_t = (
    $07, $FF
  );

  data_st2c: packed array[0..1] of uint8_t = (
    $03, $FF
  );

  data_st2d: packed array[0..34] of uint8_t = (
    $10, $50, $10, $11, $51, $11, $10, $50, $10, $11, $51, $11, $10, $50, $10,
    $11, $51, $11, $00, $00, $40, $40, $00, $00, $40, $40, $00, $00, $40, $40,
    $00, $00, $40, $40, $DE
  );

  data_st2e: packed array[0..1] of uint8_t = (
    $03, $FF
  );

  data_st3a: packed array[0..4] of uint8_t = (
    $0D, $0D, $0E, $0E, $FC
  );

  data_st3b: packed array[0..4] of uint8_t = (
    $0D, $0D, $0C, $0C, $FC
  );

  data_st3c: packed array[0..1] of uint8_t = (
    $03, $FF
  );

  data_st3d: packed array[0..6] of uint8_t = (
    $0D, $0D, $0D, $0E, $0E, $0E, $FA
  );


  data_st4: packed array[0..8] of uint8_t = (
    $12, $12, $52, $12, $0E, $0E, $4E, $0E, $F8
  );

  data_st5: packed array[0..1] of uint8_t = (
    $05, $FF
  );

  data_st6: packed array[0..4] of uint8_t = (
    $05, $05, $0F, $0F, $FC
  );

  data_st7a: packed array[0..1] of uint8_t = (
    $03, $FF
  );

  data_st7b: packed array[0..1] of uint8_t = (
    $04, $FF
  );

procedure level_update_boss_gorilla;
var
  x: Integer;
  p: uint16_t;
  tile_num: uint8_t;
  i: Integer;
  dx, x_vel, y_vel: Integer;
  counter: Integer;
  pp: uint8_pa;
  pu: uint16_p;
  num: uint8_t;
begin
  if (g_vars.objects_tbl[PROJECTILES_OFFSET].spr_num = $FFFF) or (g_res.level.boss_state = 6) or (g_vars.objects_tbl[PROJECTILES_OFFSET].spr_num and $2000 = 0) then
    level_update_objects_boss_energy(0)
  else
    level_update_objects_boss_energy(RSHIFT16(g_res.level.boss_energy, 3));

  x := (RSHIFT16(g_vars.boss.x_velocity, 4)) + g_res.level.boss_x_pos;
  if x >= 0 then
    if (g_res.level.boss_xmin <= x) and (g_res.level.boss_xmax >= x) then
      g_res.level.boss_x_pos := x;

  g_res.level.boss_y_pos := g_res.level.boss_y_pos + RSHIFT16(g_vars.boss.y_velocity, 4);
  if g_vars.boss.y_velocity >= 0 then
  begin
    p := (RSHIFT16(g_res.level.boss_y_pos, 4) shl 8) or RSHIFT16(g_res.level.boss_x_pos, 4);
    tile_num := level_get_tile(p);
    if g_res.level.tile_attributes1[tile_num] <> 0 then
    begin
      g_res.level.boss_y_pos := g_res.level.boss_y_pos and not 15;
      if g_vars.boss.y_velocity <> 0 then
        g_vars.shake_screen_counter := 7;
      g_vars.boss.y_velocity := 0;
      g_vars.boss.x_velocity := 0;
    end
    else if g_vars.boss.y_velocity < 224 then
      g_vars.boss.y_velocity := g_vars.boss.y_velocity + 16;
  end
  else if g_vars.boss.y_velocity < 224 then
    g_vars.boss.y_velocity := g_vars.boss.y_velocity + 16;
  g_vars.boss.hdir := (g_res.level.boss_x_pos < g_vars.objects_tbl[PLAYER_OFFSET].x_pos);
  g_vars.boss.x_dist := abs(g_vars.objects_tbl[PLAYER_OFFSET].x_pos - g_res.level.boss_x_pos);
  if g_vars.boss.x_dist > 400 then
    Exit;
  if abs(g_vars.objects_tbl[PLAYER_OFFSET].y_pos - g_res.level.boss_y_pos) > 250 then
    Exit;
  if g_res.level.boss_state = 0 then (* waiting player to be near *)
  begin
    if g_vars.boss.x_dist >= 250 then
    begin
      g_vars.boss.change_counter := 0;
      g_vars.boss.next_anim := @data_st0[0];
    end
    else
    begin
      g_vars.boss.state_counter := 0;
      g_res.level.boss_state := 1;
    end;
  end
  else if g_res.level.boss_state = 1 then
  begin
    if g_vars.boss.x_dist >= 250 then
      g_res.level.boss_state := 0
    else
    begin
      Inc(g_vars.boss.state_counter);
      if g_res.level.boss_energy < 60 then
        g_res.level.boss_state := 2
      else
      begin
        g_vars.boss.next_anim := @data_st1[0];
        if g_vars.boss.state_counter >= 110 then
        begin
          g_res.level.boss_state := 2;
          level_update_boss_gorilla_tick;
          g_vars.boss.state_counter := 0;
        end
        else if (g_vars.player_anim_0x40_flag <> 0) and (g_vars.level_draw_counter and 7 = 0) then
          level_update_boss_gorilla_tick
        else if g_vars.boss.change_counter >= 10 then
        begin
          g_res.level.boss_state := 3;
          g_vars.boss.state_counter := 0;
        end
        else if g_vars.boss.change_counter > 3 then
        begin
          g_res.level.boss_state := 2;
          g_vars.boss.state_counter := 0;
        end;
      end;
    end;
  end
  else if g_res.level.boss_state = 2 then
  begin
    Inc(g_vars.boss.state_counter);
    if g_vars.boss.state_counter <> 44 then
    begin
      if g_vars.boss.state_counter > 44 then
      begin
        if g_vars.boss.y_velocity > 0 then
        begin
          if g_res.level.boss_energy >= 100 then
            g_vars.boss.next_anim := @data_st2a[0]
          else
            g_vars.boss.next_anim := @data_st2b[0];
        end;
        if g_vars.boss.x_dist <= 80 then
        begin
          g_vars.boss.state_counter := 0;
          g_res.level.boss_state := 3;
          g_vars.boss.change_counter := 11;
        end
        else if g_vars.boss.state_counter = 88 then
        begin
          g_vars.boss.next_anim := @data_st2c[0];
          dx := g_res.level.boss_x_pos - g_vars.objects_tbl[PLAYER_OFFSET].x_pos;
          x_vel := 48;
          y_vel := abs(dx);
          if y_vel > g_res.level.boss_speed * 80 then
            y_vel := -96
          else
          begin
            y_vel := (y_vel div 14) shl 4;
            x_vel := RSHIFT16(y_vel, 1);
            y_vel := -y_vel;
          end;
          g_vars.boss.y_velocity := y_vel;
          if dx >= 0 then
            x_vel := -x_vel;
          g_vars.boss.x_velocity := x_vel;
        end
        else if g_vars.boss.state_counter > 88 then
        begin
          if g_vars.boss.y_velocity = 0 then
          begin
            g_vars.boss.change_counter := 3;
            g_vars.boss.state_counter := 0;
            g_res.level.boss_state := 1;
          end;
        end;
      end
      else
      begin
        level_update_boss_gorilla_hit_player;
        if g_vars.boss.x_dist < 75 then
        begin
          g_res.level.boss_state := 3;
          g_vars.boss.state_counter := 0;
        end
        else
          g_vars.boss.next_anim := @data_st2d[0];
      end;
    end
    else
    begin
      level_update_boss_gorilla_hit_player;
      g_vars.boss.y_velocity := -224;
      if (g_res.level.boss_energy < 40) and (g_vars.boss.x_dist < 80) then
      begin
        g_res.level.boss_state := 4;
        g_vars.boss.state_counter := 0;
      end;
      g_vars.boss.next_anim := @data_st2e[0];
    end;
  end
  else if g_res.level.boss_state = 3 then (* attack player *)
  begin
    level_update_boss_gorilla_hit_player;
    if abs(g_res.level.boss_energy - 50) > 25 then
      counter := 66
    else
      counter := 154;
    if g_vars.boss.state_counter > counter then
    begin
      g_vars.boss.state_counter := 0;
      g_res.level.boss_state := 2;
    end
    else
    begin
      if g_vars.boss.y_velocity = 0 then
      begin
        if g_vars.boss.x_dist < 100 then
        begin
          if g_vars.boss.x_dist <= 25 then
          begin
            g_vars.boss.next_anim := @data_st3a[0];
          end
          else if g_vars.boss.x_dist <= 35 then
          begin
            g_res.level.boss_state := 4;
            g_vars.boss.state_counter := 0;
          end
          else
          begin
            if g_vars.boss.change_counter = 0 then
            begin
              g_res.level.boss_state := 7;
              g_vars.boss.state_counter := 0;
            end;
            g_vars.boss.next_anim := @data_st3b[0];
          end;
        end
        else
        begin
          g_vars.boss.y_velocity := -81;
          if g_vars.objects_tbl[PLAYER_OFFSET].x_pos > g_res.level.boss_x_pos then
            g_vars.boss.x_velocity := 80
          else
            g_vars.boss.x_velocity := -80;
        end;
      end
      else if g_vars.boss.y_velocity < 0 then
        g_vars.boss.next_anim := @data_st3c[0]
      else
        g_vars.boss.next_anim := @data_st3d[0];
    end;
  end
  else if g_res.level.boss_state = 4 then
  begin
    level_update_boss_gorilla_hit_player;
    Inc(g_vars.boss.state_counter);
    if g_vars.boss.state_counter > 66 then
    begin
      g_res.level.boss_state := 3;
      g_vars.boss.state_counter := 0;
    end
    else
    begin
      g_vars.boss.next_anim := @data_st4;
      if g_vars.boss.y_velocity = 0 then
        g_vars.shake_screen_counter := 4;
    end;
  end
  else if g_res.level.boss_state = 5 then (* hit by player *)
  begin
    Inc(g_vars.boss.state_counter);
    if g_vars.boss.state_counter > 19 then
    begin
      g_vars.boss.state_counter := 0;
      g_res.level.boss_state := 1;
    end
    else
      g_vars.boss.next_anim := @data_st5[0];
  end
  else if g_res.level.boss_state = 6 then (* defeated *)
  begin
    g_vars.boss.next_anim := @data_st6[0];
    if g_vars.boss.y_velocity >= 0 then
    begin
      g_res.level.boss_state := $FF;
      for i := 0 to PROJECTILES_COUNT - 1 do
        g_vars.objects_tbl[PROJECTILES_OFFSET + i].spr_num := $FFFF;
      g_vars.current_bonus.x_pos := g_vars.objects_tbl[PROJECTILES_OFFSET].x_pos;
      g_vars.current_bonus.y_pos := g_vars.objects_tbl[PROJECTILES_OFFSET].y_pos;
      level_add_bonuses_4x;
      g_vars.current_bonus.x_pos := g_vars.current_bonus.x_pos + 32;
      g_vars.current_bonus.y_pos := g_vars.current_bonus.y_pos + 32;
      level_add_bonuses_4x;
      g_vars.current_bonus.x_pos := g_vars.current_bonus.x_pos - 64;
      level_add_bonuses_4x;
      g_vars.current_bonus.x_pos := g_vars.current_bonus.x_pos - 32;
      g_vars.current_bonus.y_pos := g_vars.current_bonus.y_pos - 64;
      level_add_bonuses_4x;
      g_vars.current_bonus.spr_num := 99; (* end of level lighter *)
      level_add_object23_bonus(0, 0, 1);
      Exit;
    end;
  end
  else if g_res.level.boss_state = 7 then
  begin
    Inc(g_vars.boss.state_counter);
    if g_vars.boss.state_counter > 44 then
      g_res.level.boss_state := 1
    else
    begin
      g_vars.boss.next_anim := @data_st7a;
      if g_vars.boss.y_velocity = 0 then
      begin
        g_vars.boss.y_velocity := -97;
        if g_vars.objects_tbl[PLAYER_OFFSET].x_pos > g_res.level.boss_x_pos then
          g_vars.boss.x_velocity := -48
        else
          g_vars.boss.x_velocity := 48;
      end
      else if g_vars.boss.y_velocity > 0 then
        g_vars.boss.next_anim := @data_st7b;
    end;
  end;

  if g_vars.boss.prev_anim <> g_vars.boss.next_anim then
  begin
    g_vars.boss.prev_anim := g_vars.boss.next_anim;
    g_vars.boss.current_anim := g_vars.boss.next_anim;
  end;

  pp := g_vars.boss.current_anim;
  while True do
  begin
    num := pp[0];
    if num and $80 <> 0 then
      pp := @pp[int8_t(num)]
    else
    begin
      g_vars.boss.current_anim := @pp[1];
      g_vars.boss.anim_num := num;
      g_vars.boss.parts[0].x_pos := g_res.level.boss_x_pos;
      g_vars.boss.parts[0].y_pos := g_res.level.boss_y_pos;
      pu := @boss_gorilla_data[(num and not $40) * 20 div SizeOf(uint16_t)];
      level_update_boss_gorilla_init_objects(pu);
      level_update_boss_gorilla_helper2;
      Break;
    end;
  end;
end;

const
  pos1_data: packed array[0..23] of uint16_t = (
    $3A9, $7D4, $1A4, $3D1, $7B9, $1A5, $3A2, $7A6, $1A6, $3B4, $79F, $1A7, $396,
    $78A, $1A8, $3B6, $79C, $1A9, $3E0, $795, $1B6, 0, 0, $FFFF
  );

  pos2_data: packed array[0..23] of uint16_t = (
    $3D5, $7C1, $1AA, $3FA, $7B6, $1AB, $3E8, $7A8, $1AC, $3FF, $788, $1AD, $3D9,
    $79B, $1AE, $3FF, $7A8, $1AF, $405, $7A9, $1B7, 0, 0, $FFFF
  );

  pos3_data: packed array[0..8] of uint16_t = (
    $3E3, $773, $1B0, $3E4, $771, $1B1, $3E4, $773, $1B2
  );

procedure level_update_boss_tree;
var
  i, j: Integer;
  obj_player, obj: object_p;
  leaf: boss_level5_leaf_p;
  dx: Integer;
  spr_num: uint16_t;
  p, q: uint16_pa;
  ah: uint8_t;
  r: uint8_t;
  _di, _si, _si2: object_p;
  ret: Boolean;
begin
  level_update_objects_boss_energy((2 - g_vars.boss_level5.state) shl 1);
  obj_player := @g_vars.objects_tbl[PLAYER_OFFSET];
  for i := 0 to TREE_COUNT - 1 do
  begin
    leaf := @g_vars.boss_level5.leaf_tbl[i];
    if leaf.spr_num = $FFFF then
      Continue;
    obj := @g_vars.objects_tbl[TREE_OFFSET + i];
    if (g_vars.restart_level_flag = 0) and level_objects_collide(obj_player, obj) then
    begin
      obj_player.hit_counter := 44;
      g_vars.player_anim_0x40_flag := 0;
      obj_player.data.p.y_velocity := -128;
      obj_player.x_friction := 3;
      obj_player.x_velocity := -128;
      level_update_objects_boss_hit_player;
      leaf.spr_num := $FFFF;
      obj.spr_num := $FFFF;
    end
    else
    begin
      leaf.y_pos := leaf.y_pos + RSHIFT16(leaf.y_delta, 4);
      leaf.x_delta := leaf.x_delta + leaf.dir;
      dx := leaf.x_delta;
      if (dx >= 32) or (dx < -32) then
        leaf.dir := -leaf.dir;
      spr_num := leaf.spr_num;
      dx := RSHIFT16(dx, 4);
      if dx <> 0 then
      begin
        if dx > 0 then
          spr_num := spr_num + 1
        else
          spr_num := spr_num + 2;
      end;
      leaf.x_pos := leaf.x_pos + dx;
      obj.x_pos := leaf.x_pos;
      obj.y_pos := leaf.y_pos;
      if obj.y_pos > 2008 then
      begin
        leaf.spr_num := $FFFF;
        obj.spr_num := $FFFF;
      end
      else
        obj.spr_num := spr_num;
    end;
  end;
  g_vars.objects_tbl[PROJECTILES_OFFSET + 2].spr_num := $FFFF;
  g_vars.objects_tbl[PROJECTILES_OFFSET + 1].spr_num := $FFFF;
  if g_vars.boss_level5.state < 2 then
  begin
    p := @pos2_data[g_vars.boss_level5.state * 6];
    g_vars.objects_tbl[PROJECTILES_OFFSET + 2].x_pos := p[0];
    g_vars.objects_tbl[PROJECTILES_OFFSET + 2].y_pos := p[1];
    g_vars.objects_tbl[PROJECTILES_OFFSET + 2].spr_num := p[2];
    g_vars.objects_tbl[PROJECTILES_OFFSET + 1].x_pos := p[3];
    g_vars.objects_tbl[PROJECTILES_OFFSET + 1].y_pos := p[4];
    g_vars.objects_tbl[PROJECTILES_OFFSET + 1].spr_num := p[5];
  end;

  p := @pos1_data[g_vars.boss_level5.spr106_pos * 6];
  g_vars.objects_tbl[PROJECTILES_OFFSET + 4].x_pos := p[0];
  g_vars.objects_tbl[PROJECTILES_OFFSET + 4].y_pos := p[1];
  g_vars.objects_tbl[PROJECTILES_OFFSET + 4].spr_num := p[2];
  g_vars.objects_tbl[PROJECTILES_OFFSET + 3].x_pos := p[3];
  g_vars.objects_tbl[PROJECTILES_OFFSET + 3].y_pos := p[4];
  g_vars.objects_tbl[PROJECTILES_OFFSET + 3].spr_num := p[5];

  q := @pos3_data[g_vars.boss_level5.spr103_pos * 3];
  g_vars.objects_tbl[PROJECTILES_OFFSET].x_pos := q[0];
  g_vars.objects_tbl[PROJECTILES_OFFSET].y_pos := q[1];

  if g_vars.boss_level5.state <> 0 then
    g_vars.objects_tbl[PROJECTILES_OFFSET].spr_num := $FFFF
  else
    g_vars.objects_tbl[PROJECTILES_OFFSET].spr_num := q[2];

  if g_vars.level_draw_counter and 3 = 0 then
  begin
    Inc(g_vars.boss_level5.spr103_pos);
    if g_vars.boss_level5.spr103_pos > 2 then
      g_vars.boss_level5.spr103_pos := 0;
  end;

  if g_vars.boss_level5.unk1 >= 1 then
  begin
    if g_vars.boss_level5.unk1 = 1 then
    begin
      g_vars.boss_level5.unk6 := 2;
      Dec(g_vars.boss_level5.spr106_pos); 
      g_vars.boss_level5.tick_counter := g_vars.boss_level5.tick_counter + 5;
    end;
    Dec(g_vars.boss_level5.unk1); 
  end
  else if g_vars.boss_level5.tick_counter = 0 then
  begin
    Inc(g_vars.boss_level5.unk6);
    if g_vars.boss_level5.unk6 > 2 then
      g_vars.boss_level5.unk6 := 0;
    Inc(g_vars.boss_level5.spr106_pos);
    if g_vars.boss_level5.spr106_pos > 2 then
      g_vars.boss_level5.spr106_pos := 0;
    ah := 1;
    if g_vars.boss_level5.spr106_pos <> 1 then
    begin
      ah := 3;
      g_vars.shake_screen_counter := 4;
      obj_player.x_pos := obj_player.x_pos + 2;
      for i := 0 to 4 {5 - 1} do
      begin
        leaf := @g_vars.boss_level5.leaf_tbl[i];
        if leaf.spr_num = $FFFF then
        begin
          leaf.spr_num := $1B3;
          leaf.y_pos := obj_player.y_pos - 150;
          r := random_get_number;
          dx := r and $7C;
          if r and 4 <> 0 then
            leaf.x_pos := obj_player.x_pos + dx
          else
            leaf.x_pos := obj_player.x_pos - dx;
          leaf.y_delta := ((r and 3) + 1) shl 4;
          leaf.x_delta := 0;
          leaf.dir := 4;
          Break;
        end;
      end;
    end;
    g_vars.boss_level5.tick_counter := ah;
    Dec(g_vars.boss_level5.idle_counter);
    if g_vars.boss_level5.idle_counter = 0 then
    begin
      g_vars.boss_level5.idle_counter := (random_get_number and 15) * 8;
      g_vars.boss_level5.tick_counter := 64 + ((random_get_number and 15) * 8);
      g_vars.boss_level5.unk6 := 0;
    end;
    if g_vars.restart_level_flag = 0 then
    begin
      if level_objects_collide(obj_player, @g_vars.objects_tbl[PROJECTILES_OFFSET + 4]) or level_objects_collide(obj_player, @g_vars.objects_tbl[PROJECTILES_OFFSET + 3]) then
      begin
        obj_player.data.p.y_velocity := -160;
        if obj_player.y_pos > 1979 then
        begin
          obj_player.data.p.y_velocity := -160;
          obj_player.hit_counter := 44;
          g_vars.player_anim_0x40_flag := 0;
          obj_player.x_friction := 3;
          obj_player.x_velocity := -128;
          level_update_objects_boss_hit_player;
          level_update_objects_boss_hit_player;
          level_update_objects_boss_hit_player;
        end;
      end;
    end;
  end
  else if g_vars.restart_level_flag = 0 then
  begin
    if level_objects_collide(obj_player,@g_vars.objects_tbl[PROJECTILES_OFFSET + 4]) and (g_vars.player_jump_monster_flag <> 0) then
    begin
      if g_vars.player_input.key_up <> 0 then
        obj_player.data.p.y_velocity := -128
      else
        obj_player.data.p.y_velocity := -64;
    end;
  end;

  if g_vars.restart_level_flag = 0 then
  begin
    _si := @g_vars.objects_tbl[PROJECTILES_OFFSET + g_vars.boss_level5.state * 2];
    _si2 := @g_vars.objects_tbl[PROJECTILES_OFFSET + g_vars.boss_level5.state * 2 - 1];
    for i := 0 to 5 {6 - 1} do
    begin
      _di := @g_vars.objects_tbl[i];
      if (_di.spr_num = $FFFF) or (_di = obj_player) then
        Continue;
      g_vars.player_using_club_flag := True;
      ret := level_objects_collide(_si, _di);
      g_vars.player_using_club_flag := False;
      if ret then
      begin
        _si.spr_num := _si.spr_num xor $4000;
        if g_vars.boss_level5.state <> 0 then
          _si2.spr_num := _si2.spr_num xor $4000;
        _di.spr_num := $FFFF;
        g_vars.boss_level5.unk1 := 6;
        if g_vars.boss_level5.state < 2 then
        begin
          g_vars.boss_level5.unk6 := 3;
          g_vars.boss_level5.spr106_pos := 3;
        end;
        Dec(g_vars.boss_level5.energy);
        if g_vars.boss_level5.energy = 0 then
        begin
          g_vars.boss_level5.energy := 7;
          Inc(g_vars.boss_level5.state);
          if g_vars.boss_level5.state = 3 then
          begin
            (* boss defeated *)
            g_vars.current_bonus.x_pos := g_vars.objects_tbl[PROJECTILES_OFFSET].x_pos - 200;
            g_vars.current_bonus.y_pos := g_vars.objects_tbl[PROJECTILES_OFFSET].y_pos;
            level_add_bonuses_4x;
            g_vars.current_bonus.x_pos := g_vars.current_bonus.x_pos + 32;
            g_vars.current_bonus.y_pos := g_vars.current_bonus.y_pos + 32;
            level_add_bonuses_4x;
            g_vars.current_bonus.x_pos := g_vars.current_bonus.x_pos - 64;
            level_add_bonuses_4x;
            g_vars.current_bonus.x_pos := g_vars.current_bonus.x_pos - 32;
            g_vars.current_bonus.y_pos := g_vars.current_bonus.y_pos - 64;
            level_add_bonuses_4x;
            g_vars.current_bonus.spr_num := 99; (* end of level lighter *)
            level_add_object23_bonus(0, 0, 1);
            for j := 0 to TREE_COUNT - 1 do
              g_vars.objects_tbl[TREE_OFFSET + j].spr_num := $FFFF;
            for j := 0 to PROJECTILES_COUNT - 1 do
              g_vars.objects_tbl[PROJECTILES_OFFSET + j].spr_num := $FFFF;
          end;
        end;
        Break;
      end;
    end;
    if obj_player.x_pos > 984 then
    begin
      obj_player.hit_counter := 44;
      g_vars.player_anim_0x40_flag := 0;
      obj_player.data.p.y_velocity := -144;
      obj_player.x_friction := 3;
      obj_player.x_velocity := -160;
      level_update_objects_boss_hit_player;
    end;
  end;
  if g_vars.boss_level5.tick_counter > 0 then
    Dec(g_vars.boss_level5.tick_counter);
end;

procedure level_update_boss_minotaur_set_frame(const num: Integer);
var
  offset: Integer;
  x, y: Integer;
begin
  offset := (num * 6 + 20);
  for y := 0 to 6 {7 - 1} do
    for x := 0 to 5 {6 - 1} do
      g_res.leveldat[(y shl 8) + 12 + x] := g_res.leveldat[(y shl 8) + offset + x];
end;

procedure level_update_boss_minotaur_add_spr_0x137; (* boss defeated, bonus *)
var
  i: Integer;
  x_vel, y_vel: Integer;
begin
  g_vars.current_bonus.x_pos := 185;
  g_vars.current_bonus.y_pos := 30;
  g_vars.current_bonus.spr_num := $2137;
  x_vel := 32;
  y_vel := -160;
  for i := 0 to 3 {4 - 1} do
  begin
    level_add_object23_bonus(x_vel, y_vel, 1);
    x_vel := -x_vel;
    if x_vel >= 0 then
    begin
      x_vel := x_vel - 16;
      y_vel := y_vel - 16;
    end;
  end;
end;

procedure level_update_boss_minotaur_add_spr_0x1CA; (* rock *)
var
  i: Integer;
  obj: object_p;
begin
  for i := 0 to BONUSES_COUNT - 1 do
  begin
    obj := @g_vars.objects_tbl[BONUSES_OFFSET + i];
    if obj.spr_num <> $FFFF then
      Continue;
    obj.spr_num := $1CA;
    obj.x_pos := 200;
    obj.y_pos := 88;
    obj.hit_counter := 0;
    obj.data.t.counter := 132;
    obj.data.t.ref := nil;
    obj.x_velocity := -((random_get_number and 15) * 8);
    obj.data.t.y_velocity := 0;
    Break;
  end;
end;

procedure level_update_boss_minotaur_add_spr_0x1CB   (* ceiling chandelier *);
var
  i: Integer;
  obj: object_p;
begin
  for i := 0 to BONUSES_COUNT - 1 do
  begin
    obj := @g_vars.objects_tbl[BONUSES_OFFSET + i];
    if obj.spr_num <> $FFFF then
      Continue;
    obj.spr_num := $1CB;
    obj.x_pos := (random_get_number and $7F) - 16;
    obj.y_pos := 0;
    obj.hit_counter := 0;
    obj.data.t.counter := 66;
    obj.data.t.ref := nil;
    obj.x_velocity := 0;
    obj.data.t.y_velocity := 0;
    Break;
  end;
end;

const
  minotaur_data: packed array[0..12] of uint16_t = (
    $A70F, 5, $A74E, 1, $A70F, 3, $A74E, 2, $A70F, 2, $A734, 1, $FFFF
  );

procedure level_update_boss_minotaur;
var
  i: Integer;
  obj: object_p;
  p: uint16_pa;
  b: uint8_pa;
begin
  if g_vars.boss_level9.seq = nil then
  begin
    g_vars.boss_level9.anim := @minotaur_data;
    g_vars.boss_level9.energy := 24;
    g_vars.boss_level9.seq_counter := 0;
    g_vars.boss_level9.hit_counter := 3;
  end;

  level_update_objects_boss_energy(RSHIFT16(g_vars.boss_level9.energy, 2));
  if g_vars.boss_level9.energy = 0 then
  begin
    level_update_boss_minotaur_set_frame(2);
    Exit;
  end;

  if g_vars.boss_level9.seq_counter = 0 then
  begin
    p := g_vars.boss_level9.anim;
    if p[0] = $FFFF then
      p := @minotaur_data[0];
    assert(p[0] >= $A70F);
    g_vars.boss_level9.seq := @boss_minotaur_seq_data[p[0] - $A70F];
    g_vars.boss_level9.seq_counter := p[1];
    g_vars.boss_level9.anim := @p[2];
  end;

  for i := 0 to AXE_COUNT - 1 do
  begin
    obj := @g_vars.objects_tbl[AXE_OFFSET + i];
    if obj.spr_num = $FFFF then
      Continue;
    if (obj.x_pos >= 235) or (obj.y_pos >= 80) then
      Continue;
    g_vars.boss_level9.seq := @boss_minotaur_seq_data[$19];
    if g_vars.boss_level9.energy > 0 then
      Dec(g_vars.boss_level9.energy);
    if g_vars.boss_level9.energy = 0 then
      level_update_boss_minotaur_add_spr_0x137;
    Inc(g_vars.boss_level9.hit_counter);
    g_vars.boss_level9.hit_counter := g_vars.boss_level9.hit_counter and 3;
    if g_vars.boss_level9.hit_counter = 0 then
      g_vars.boss_level9.seq := @boss_minotaur_seq_data[$25];
    Break;
  end;

  b := g_vars.boss_level9.seq;
  while True do
  begin
    if b[0] = $FF then
    begin
      level_update_boss_minotaur_add_spr_0x1CA;
      b := @b[1];
    end
    else if b[0] = $FE then
    begin
      level_update_boss_minotaur_add_spr_0x1CB;
      b := @b[1];
    end
    else if b[0] = $FD then
    begin
      play_sound(2);
      b := @b[1];
    end
    else if b[0] and $80 = 0 then
    begin
      g_vars.boss_level9.seq := @g_vars.boss_level9.seq[1];
      level_update_boss_minotaur_set_frame(b[0]);
      Break;
    end
    else
    begin
      if g_vars.boss_level9.seq_counter > 0 then
        Dec(g_vars.boss_level9.seq_counter);
      b := @b[int8_t(b[0])];
      g_vars.boss_level9.seq := b;
    end;
  end;
end;

procedure boss_update;
begin
  if g_res.level.boss_state <> $FF then
    level_update_boss_gorilla;

  if (g_vars.level_num = 5) and (g_res.level.scrolling_mask and not 1 = 0) then
    level_update_boss_tree;

  if g_vars.level_num = 9 then
    level_update_boss_minotaur;
end;

end.
