unit gamedefs;

interface

uses
  basetypes;
  
const
  { intern.h macros and constants }
  PANEL_H = 24;
  TILEMAP_SCROLL_W = 64;
  CHEATS_NO_HIT = 1 shl 0;
  CHEATS_UNLIMITED_LIFES = 1 shl 1;
  CHEATS_UNLIMITED_ENERGY = 1 shl 2;
  CHEATS_NO_WIND = 1 shl 3;

const
  MONSTERS_COUNT = 12;
  OBJECTS_COUNT = 116;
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
    start_level: Integer;
    start_xpos16: Integer;
    start_ypos16: Integer;
    screen_w: Integer;
    screen_h: Integer;
    dos_scrolling: Boolean;
    jump_button: Boolean;
    { 'bb' only options }
    amiga_copper_bars: Boolean;
    amiga_colors: Boolean;
    amiga_status_bar: Boolean;
    cga_colors: Boolean;
    { 'p2' only options }
    hybrid_color: Boolean;
  end;
  options_p = ^options_t;

  { struct game_t }
  game_t = packed record
    name: PChar;
    res_init: procedure(dataPath: PChar; vgaSize: Integer);
    res_fini: procedure;
    snd_init: procedure;
    snd_fini: procedure;
    run: procedure;
  end;
  game_p = ^game_t;

  { struct club_anim_t }
  club_anim_t = packed record
    anim: uint8_p; { uint16_t[4] : player spr, club spr, x, y }
    a: uint8_t;
    power: uint8_t; { damage }
    c: uint8_t;
  end;
  club_anim_p = ^club_anim_t;

  { struct player_t }
  player_t = packed record
    hdir: int16_t;          { left:-1 right:1 }
    current_anim_num: uint8_t;
    anim: uint8_p;
    y_velocity: int16_t;
    special_anim_num: uint8_t;    { idle, exhausted }
  end;
  player_p = ^player_t;

  { struct club_projectile_t }
  club_projectile_t = packed record
    anim: uint8_p;
    y_velocity: int16_t;
  end;
  club_projectile_p = ^club_projectile_t;

  { struct monster_t }
  monster_t = packed record
    flags: uint8_t;
    ref: Pointer;
    x_velocity: int16_t;
    y_velocity: int16_t;
    anim: uint8_p;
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
    case Integer of
      0: (p: player_t);          { objects[1] }
      1: (c: club_projectile_t);  { objects[2..5] }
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

  { struct boss_level5_leaf_t }
  boss_level5_leaf_t = packed record
    x_pos: int16_t;
    y_pos: int16_t;
    spr_num: uint16_t;
    yDelta: int16_t;
    xDelta: int16_t;
    dir: int8_t;
  end;
  boss_level5_leaf_p = ^boss_level5_leaf_t;

  { struct orb_t }
  orb_t = packed record
    x_pos: uint16_t;
    y_pos: uint16_t;
    indexTbl: uint8_t; { cos_/sin_tbl }
    radius: uint8_t;
  end;
  orb_p = ^orb_t;
  
  { struct fly_t }
  fly_t = packed record
    x_pos: uint16_t;
    y_pos: uint16_t;
    xDelta: int8_t;
    yDelta: int8_t;
    unk6: uint8_t;
    unk7: uint8_t;
  end;
  fly_p = ^fly_t;

  { struct sys_t (g_sys, defined in sys.h which is not provided; modelled with
    procedural fields so the call sites keep the same shape) }
  sysinput_t = packed record
    direction: Integer;
    space: Boolean;
    jump: Boolean;
    quit: Boolean;
    digit1: Boolean;
    digit2: Boolean;
  end;
  sysinput_p = ^sysinput_t;

  sys_t = packed record
    input: sysinput_t;
    processEvents: procedure;
    getTimestamp: function: LongWord;
    sleep: procedure(ms: Integer);
    setScreenPalette: procedure(palette: uint8_p; first, count, shift: Integer);
    copyBitmap: procedure(src: uint8_p; w, h: Integer);
    updateScreen: procedure;
    fadeInPalette: procedure;
    fadeOutPalette: procedure;
    renderSetSpritesClippingRect: procedure(x, y, w, h: Integer);
  end;
  sys_p = ^sys_t;

  { struct res_t (g_res, defined elsewhere; fields used by this file) }
  res_t = packed record
    vga: uint8_p;
    background: uint8_p;
    uniondat: uint8_p;
    unionlen: Integer;
    dosDemo: Boolean;
  end;
  res_p = ^res_t;

  vars_input_t = packed record
    keyLeft, keyRight, keyDown, keyUp, keySpace, keyJump: uint8_t;
    keyVdir, keyHdir: uint8_t;
    demoOffset: uint16_t;
    demoMask, demoCounter: uint8_t;
  end;
  vars_input_p = ^vars_input_t;

  { struct vars_t }
  vars_t = packed record
    starttime: LongWord;
    timestamp: LongWord;
    random: record
      a, b, c: uint8_t;
      d, e: uint16_t;
    end;
    input: vars_input_t;

    levelNum: uint8_t;
    score: LongWord;
    scoreExtraLife: uint16_t;

    levelCompleteSecretsCount: uint16_t;
    levelCompleteBonusesCount: uint16_t;
    levelCurrentSecretsCount: uint16_t;
    levelCurrentBonusesCount: uint16_t;

    levelCompletedFlag: uint8_t;
    restartLevelFlag: uint8_t;

    levelDrawCounter: uint16_t;

    shakeScreenCounter: uint8_t;
    shakeScreenVoffset: uint16_t;

    playerLifes: uint8_t;
    playerEnergy: int8_t;
    playerDeathFlag: uint8_t;
    playerFlyingFlag: Boolean;
    playerFlyingCounter: uint8_t;
    playerFlyingAnimIndex: uint8_t;
    playerBonusLettersMask: uint8_t;
    playerUtensilsMask: uint8_t;
    playerGravityFlag: uint8_t; { 0, 1 or 2 }
    playerRunupCounter: uint8_t;
    playerMovingCounter: uint8_t;
    playerAnim0x40Flag: uint8_t;
    playerAnim2Counter: uint8_t;
    playerPrevYPos: int16_t;
    playerBonusLettersBlinkingCounter: uint8_t;
    playerNojumpCounter: uint8_t;
    playerJumpingCounter: uint8_t;
    playerActionCounter: uint8_t;
    playerHitMonsterCounter: int16_t;
    playerJumpMonsterFlag: uint8_t;
    playerClubType: uint8_t;
    playerClubPower: uint8_t;
    playerClubPowerupDuration: uint8_t;
    playerClubAnimDuration: uint8_t;
    playerUsingClubFlag: Boolean;
    playerUpdateCounter: uint16_t;
    playerCurrentAnimType: uint8_t;
    playerTileFlags: uint8_t;

    levelItemsCountTbl: array[0..139] of uint8_t; { bonuses and items collected in the level }
    levelItemsTotalCount: uint8_t;
    levelBonusesCountTbl: array[0..79] of uint8_t;
    bonusEnergyCounter: int8_t;

    currentPlatformDx: int16_t;
    currentPlatformDy: int16_t;
    decorTile0Offset: uint16_t; { decor tile below the player }

    flyTbl: array[0..19] of fly_t;
    orbTbl: array[0..19] of orb_t; { spider webs }
    currentHitObject: object_p;
    objectsTbl: array[0..OBJECTS_COUNT - 1] of object_t;

    levelXscrollCenterFlag: uint8_t;
    levelYscrollCenterFlag: uint8_t;
    levelForceXScrollFlag: uint8_t;
    tilemapAdjustPlayerPosFlag: Boolean;
    tilemapNoscrollFlag: uint8_t;
    tilemapYscrollDiff: int16_t;
    tilemapStartXPos: uint16_t;
    tilemapStartYPos: uint16_t; { tilemap restart position }
    tileAttr2Flags: uint8_t; { current tilemap tile types (eg. front) }

    levelAnimatedTilesCounter: uint8_t; { animated tiles update counter }
    levelAnimatedTilesCurrentTbl: uint8_p; { pointer to current tile_tbl }
    tileTbl1: array[0..255] of uint8_t; { animated tile state 1 }
    tileTbl2: array[0..255] of uint8_t; { animated tile state 2 }
    tileTbl3: array[0..255] of uint8_t; { animated tile state 3 }
    animatedTileFlagTbl: array[0..255] of uint8_t; { 1 if tile is animated }

    columnsTilesBuf: array[0..255] of uint8_t;

    tilemap: record
      x, y: int16_t;
      prevX, prevY: int16_t;
      scrollDx, scrollDy: int8_t;
      redrawFlag2: uint8_t; { tilemap needs redraw }
      redrawFlag1: uint8_t; { force redraw even if tilemap origin did not change }
      h: uint8_t;
      size: uint16_t; { tilemap size h*256 }
    end;
    monster: record
      currentObject: object_p;
      type10Dist: uint8_t;
      hitMask: uint8_t;
      collideYDist: int16_t;
      type0Hdir: uint8_t;
    end;
    boss: record { gorilla }
      drawCounter: uint16_t;
      changeCounter: uint8_t;
      x_velocity: int16_t;
      y_velocity: int16_t;
      hdir: Boolean; { facing to the right }
      xDist: int16_t; { horizontal distance from player }
      stateCounter: int16_t;
      animNum: uint8_t;
      prevAnim: uint8_p;
      nextAnim: uint8_p;
      currentAnim: uint8_p;
      parts: array[0..4] of record
        x_pos: int16_t;
        y_pos: int16_t;
        spr_num: uint16_t;
      end;
      obj1: object_p;
      obj2: object_p;
      obj3: object_p;
    end;
    bossLevel5: record { tree }
      unk1: uint8_t;
      energy: uint8_t;
      state: uint8_t; { 3: boss dead }
      spr103Pos: uint8_t;
      spr106Pos: uint8_t;
      unk6: uint8_t;
      tickCounter: uint8_t;
      idleCounter: uint8_t;
      leafTbl: array[0..4] of boss_level5_leaf_t;
    end;
    bossLevel9: record { minotaur }
      energy: int16_t;
      seqCounter: uint8_t;
      hit_counter: uint8_t;
      seq: uint8_p;
      anim: PWord;
    end;
    currentBonus: record { bonus added }
      x_pos: int16_t;
      y_pos: int16_t;
      spr_num: uint16_t;
    end;
    snow: record
      value: uint16_t; { wind }
      counter: uint16_t;
      pattern: PWord;
      randomTbl: array[0..255] of uint16_t;
    end;
    light: record
      state: uint8_t; { 1: lights off, 0: lights on }
      paletteFlag1: uint8_t; { palette day time }
      paletteFlag2: uint8_t; { palette night time }
      paletteCounter: uint8_t;
    end;
    panel: record
      score: LongWord;
      lifes: uint8_t;
      energy: uint8_t;
      bonusLettersMask: uint8_t;
    end;
  end;
  vars_p = ^vars_t;

implementation

end.
 