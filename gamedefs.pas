unit gamedefs;

interface

uses
  basetypes;
  
const
  { intern.h macros and constants }
  PANEL_H = 24;
  TILEMAP_SCROLL_W = 64;
  CHEATS_NO_HIT = 1;
  CHEATS_UNLIMITED_LIVES = 2;
  CHEATS_UNLIMITED_ENERGY = 4;
  CHEATS_NO_WIND = 8;
  CHEATS_GOD = CHEATS_NO_HIT or CHEATS_UNLIMITED_LIVES or
               CHEATS_UNLIMITED_ENERGY or CHEATS_NO_WIND;

const
  MAP_W = 640;
  MAP_H = 200;

const  
  ORIG_W = 320;
  ORIG_H = 200;

const
  SPRITES_OFFSET = 53;
  CLUB_OFFSET = 0;
  CLUB_COUNT = 1;
  PLAYER_OFFSET = CLUB_OFFSET + CLUB_COUNT; // 1
  PLAYER_COUNT = 1;
  AXE_OFFSET = PLAYER_OFFSET + PLAYER_COUNT; // 2
  AXE_COUNT = 4;
  CLUBS_OFFSET = AXE_OFFSET + AXE_COUNT; // 6
  CLUBS_COUNT = 5;
  MONSTERS_OFFSET = CLUBS_OFFSET + CLUBS_COUNT; // 11
  MONSTERS_COUNT = 12;
  BONUSES_OFFSET = MONSTERS_OFFSET + MONSTERS_COUNT; // 23
  BONUSES_COUNT = 32;
  ITEMS_OFFSET = BONUSES_OFFSET + BONUSES_COUNT; // 55
  ITEMS_COUNT = 50; // was 20
  SCORES_OFFSET = ITEMS_OFFSET + ITEMS_COUNT; // 75
  SCORES_COUNT = 16;
  DECOR_OFFSET = SCORES_OFFSET + SCORES_COUNT; // 91
  DECOR_COUNT = 7;
  TREE_OFFSET = DECOR_OFFSET + DECOR_COUNT; // 98
  TREE_COUNT = 5;
  PROJECTILES_OFFSET = TREE_OFFSET + TREE_COUNT; // 103
  PROJECTILES_COUNT = 5;
  BARS_OFFSET = PROJECTILES_OFFSET + PROJECTILES_COUNT; // 108
  BARS_COUNT = 8;
  OBJECTS_COUNT = BARS_OFFSET + BARS_COUNT; // 116

const
  JUMP_FLAG_DELAY = 64;  

const
  MAX_FLY = 20;
  MAX_ORB = 20;
(*
 offset count
      0     1 : club
      1     1 : player
      2     4 : axe
      6     5 : club hitting decor frames
     11    12 : monsters
     23    32 : secret bonuses
     55    20 : items
     75    16 : scores
     91     7 : decor
     98     5 : boss level 5 (tree)
    103     5 : boss projectiles
    108     8 : boss energy bars
*)


type
  { struct options_t }
  options_t = packed record
    cheats: uint32_t;
    start_level: int32_t;
    start_xpos16: int32_t;
    start_ypos16: int32_t;
    screen_w: int32_t;
    screen_h: int32_t;
    dos_scrolling: Boolean;
    jump_button: Boolean;
    { 'bb' only options }
    amiga_copper_bars: Boolean;
    amiga_colors: Boolean;
    amiga_status_bar: Boolean;
    cga_colors: Boolean;
    { 'p2' only options }
    hybrid_color: Boolean;
    show_map: Boolean;
    expert: Boolean;
  end;
  options_p = ^options_t;

  { struct game_t }
  game_t = packed record
    name: string[20];
    res_init: procedure(const path: string; vgaSize: int32_t);
    res_done: procedure;
    snd_init: procedure;
    snd_done: procedure;
    run: procedure;
  end;
  game_p = ^game_t;

  { struct club_anim_t }
  club_anim_t = packed record
    anim: uint8_pa; { uint16_t[4] : player spr, club spr, x, y }
    a: uint8_t;
    power: uint8_t; { damage }
    c: uint8_t;
  end;
  club_anim_p = ^club_anim_t;

  { struct player_t }
  player_t = packed record
    hdir: int16_t;          { left:-1 right:1 }
    current_anim_num: uint8_t;
    anim: uint8_pa;
    y_velocity: int16_t;
    special_anim_num: uint8_t;    { idle, exhausted }
  end;
  player_p = ^player_t;

  { struct club_projectile_t }
  club_projectile_t = packed record
    anim: uint8_pa;
    y_velocity: int16_t;
  end;
  club_projectile_p = ^club_projectile_t;

  { struct monster_t }
  monster_t = packed record
    flags: uint8_t;
    ref: Pointer;
    x_velocity: int16_t;
    y_velocity: int16_t;
    anim: uint8_pa;
    state: uint8_t;
    energy: int8_t;
    hit_jump_counter: uint8_t;
  end;
  monster_p = ^monster_t;

  { struct thing_t }
  thing_t = packed record
    ref: Pointer;
    counter: int16_t;
    y_velocity: int16_t;
  end;
  thing_p = ^thing_t;

  object_data_t = packed record
    case int32_t of
      0: (p: player_t);          { objects[1] }
      1: (c: club_projectile_t); { objects[2..5] }
      2: (m: monster_t);         { objects[11..22] }
      3: (t: thing_t);           { objects[23..74] }
  end;
  object_data_p = ^object_data_t;

  { struct object_t }
  object_t = packed record
    x_pos: int16_t;
    y_pos: int16_t;
    spr_num: uint16_t;
    x_velocity: int16_t;
    x_friction: uint8_t;
    data: object_data_t;
    hit_counter: uint8_t;
  end;
  object_p = ^object_t;
  object_a = array[0..$FFFF] of object_t;
  object_pa = ^object_a;

  { struct boss_level5_leaf_t }
  boss_level5_leaf_t = packed record
    x_pos: int16_t;
    y_pos: int16_t;
    spr_num: uint16_t;
    y_delta: int16_t;
    x_delta: int16_t;
    dir: int8_t;
  end;
  boss_level5_leaf_p = ^boss_level5_leaf_t;

  { struct orb_t }
  orb_t = packed record
    x_pos: uint16_t;
    y_pos: uint16_t;
    index_tbl: uint8_t; { cos_/sin_tbl }
    radius: uint8_t;
  end;
  orb_p = ^orb_t;
  
  { struct fly_t }
  fly_t = packed record
    x_pos: uint16_t;
    y_pos: uint16_t;
    x_delta: int8_t;
    y_delta: int8_t;
    unk6: uint8_t;
    unk7: uint8_t;
  end;
  fly_p = ^fly_t;

  vars_input_t = packed record
    key_left, key_right, key_down, key_up, key_space, key_jump: uint8_t;
    key_vdir, key_hdir: uint8_t;
    demo_offset: uint16_t;
    demo_mask, demo_counter: uint8_t;
  end;
  vars_input_p = ^vars_input_t;

  { struct vars_t }
  vars_t = packed record
    starttime: uint32_t;
    timestamp: uint32_t;
    randomizer: packed record
      a, b, c: uint8_t;
      d, e: uint16_t;
    end;
    player_input: vars_input_t;

    level_num: uint8_t;
    expert_flag: Boolean;
    password_flag: uint8_t;
    score: uint32_t;
    score_extra_life: uint16_t;

    level_complete_secrets_count: uint16_t;
    level_complete_bonuses_count: uint16_t;
    level_current_secrets_count: uint16_t;
    level_current_bonuses_count: uint16_t;

    level_completed_flag: uint8_t;
    restart_level_flag: uint8_t;

    level_draw_counter: uint16_t;

    shake_screen_counter: uint8_t;
    shake_screen_voffset: uint16_t;

    player_lives: uint8_t;
    player_energy: int8_t;
    player_death_flag: uint8_t;
    player_flying_flag: Boolean;
    player_flying_counter: uint8_t;
    player_flying_anim_index: uint8_t;
    player_bonus_letters_mask: uint8_t;
    player_utensils_mask: uint8_t;
    player_gravity_flag: uint8_t; { 0, 1 or 2 }
    player_runup_counter: uint8_t;
    player_moving_counter: uint8_t;
    player_anim_0x40_flag: uint8_t;
    player_anim2_counter: uint8_t;
    player_prev_y_pos: int16_t;
    player_bonus_letters_blinking_counter: uint8_t;
    player_nojump_counter: uint8_t;
    player_jumping_counter: uint8_t;
    player_action_counter: uint8_t;
    player_hit_monster_counter: int16_t;
    player_jump_monster_flag: uint8_t;
    player_club_type: uint8_t;
    player_club_power: uint8_t;
    player_club_powerup_duration: uint8_t;
    player_club_anim_duration: uint8_t;
    player_using_club_flag: Boolean;
    player_update_counter: uint16_t;
    player_current_anim_type: uint8_t;
    player_tile_flags: uint8_t;

    level_items_count_tbl: packed array[0..139] of uint8_t; { bonuses and items collected in the level }
    level_items_total_count: uint8_t;
    level_bonuses_count_tbl: packed array[0..79] of uint8_t;
    bonus_energy_counter: int8_t;

    current_platform_dx: int16_t;
    current_platform_dy: int16_t;
    decor_tile0_offset: uint16_t; { decor tile below the player }

    fly_tbl: packed array[0..MAX_FLY - 1] of fly_t;
    orb_tbl: packed array[0..MAX_ORB - 1] of orb_t; { spider webs }
    current_hit_object: object_p;
    objects_tbl: packed array[0..OBJECTS_COUNT - 1] of object_t;

    level_xscroll_center_flag: uint8_t;
    level_yscroll_center_flag: uint8_t;
    level_force_x_scroll_flag: uint8_t;
    tilemap_adjust_player_pos_flag: Boolean;
    tilemap_noscroll_flag: uint8_t;
    tilemap_yscroll_diff: int16_t;
    tilemap_start_x_pos: uint16_t;
    tilemap_start_y_pos: uint16_t; { tilemap restart position }
    tile_attr2_flags: uint8_t; { current tilemap tile types (eg. front) }

    level_animated_tiles_counter: uint8_t; { animated tiles update counter }
    level_animated_tiles_current_tbl: uint8_pa; { pointer to current tile_tbl }
    tile_tbl1: packed array[0..255] of uint8_t; { animated tile state 1 }
    tile_tbl2: packed array[0..255] of uint8_t; { animated tile state 2 }
    tile_tbl3: packed array[0..255] of uint8_t; { animated tile state 3 }
    animated_tile_flag_tbl: packed array[0..255] of uint8_t; { 1 if tile is animated }

    columns_tiles_buf: packed array[0..255] of uint8_t;

    tilemap: packed record
      x, y: int16_t;
      prev_x, prev_y: int16_t;
      scroll_dx, scroll_dy: int8_t;
      redraw_flag2: uint8_t; { tilemap needs redraw }
      redraw_flag1: uint8_t; { force redraw even if tilemap origin did not change }
      h: uint8_t;
      size: uint16_t; { tilemap size h*256 }
    end;
    monster: packed record
      current_object: object_p;
      type10_dist: uint8_t;
      hit_mask: uint8_t;
      collide_y_dist: int16_t;
      type0_hdir: uint8_t;
    end;
    boss: packed record { gorilla }
      draw_counter: uint16_t;
      change_counter: uint8_t;
      x_velocity: int16_t;
      y_velocity: int16_t;
      hdir: Boolean; { facing to the right }
      x_dist: int16_t; { horizontal distance from player }
      state_counter: int16_t;
      anim_num: uint8_t;
      prev_anim: uint8_pa;
      next_anim: uint8_pa;
      current_anim: uint8_pa;
      parts: packed array[0..4] of record
        x_pos: int16_t;
        y_pos: int16_t;
        spr_num: uint16_t;
      end;
      obj1: object_p;
      obj2: object_p;
      obj3: object_p;
    end;
    boss_level5: packed record { tree }
      unk1: uint8_t;
      energy: uint8_t;
      state: uint8_t; { 3: boss dead }
      spr103_pos: uint8_t;
      spr106_pos: uint8_t;
      unk6: uint8_t;
      tick_counter: uint8_t;
      idle_counter: uint8_t;
      leaf_tbl: packed array[0..4] of boss_level5_leaf_t;
    end;
    boss_level9: packed record { minotaur }
      energy: int16_t;
      seq_counter: uint8_t;
      hit_counter: uint8_t;
      seq: uint8_pa;
      anim: uint16_pa;
    end;
    current_bonus: packed record { bonus added }
      x_pos: int16_t;
      y_pos: int16_t;
      spr_num: uint16_t;
    end;
    snow: packed record
      value: uint16_t; { wind }
      counter: uint16_t;
      pattern: uint16_pa;
      random_tbl: packed array[0..255] of uint16_t;
    end;
    light: packed record
      state: uint8_t; { 1: lights off, 0: lights on }
      palette_flag1: uint8_t; { palette day time }
      palette_flag2: uint8_t; { palette night time }
      palette_counter: uint8_t;
    end;
    panel: packed record
      score: uint32_t;
      lives: uint8_t;
      energy: uint8_t;
      bonus_letters_mask: uint8_t;
    end;
  end;
  vars_p = ^vars_t;

implementation

end.
 