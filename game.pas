unit game;

interface

{ Translation of the C source (intern.h declarations plus the game.c implementation).
  Free Pascal, console, single file. Externals referenced by the C code but defined in
  other C files are provided as stubs (see conversion notes). }

uses
  SysUtils, DateUtils;

const
  { intern.h macros and constants }
  PANEL_H = 24;
  TILEMAP_SCROLL_W = 64;
  CHEATS_NO_HIT = 1 shl 0;
  CHEATS_UNLIMITED_LIFES = 1 shl 1;
  CHEATS_UNLIMITED_ENERGY = 1 shl 2;
  CHEATS_NO_WIND = 1 shl 3;
  MONSTERS_COUNT = 12;
  OBJECTS_COUNT = 116;              

  { sys.h values (not provided in the C source; assumed bit values) }
  inputDirectionLeft = 1;
  inputDirectionRight = 2;
  inputDirectionUp = 4;
  inputDirectionDown = 8;

  { debug category used by print_debug (value assumed) }
  dbgGame = 1;

type
  byteArr = array[0..1024 * 1024 - 1] of Byte;
  pByteArr = ^byteArr;

  { struct options_t }
  options_t = packed record
    cheats: LongWord;
    startLevel: Integer;
    startXpos16: Integer;
    startYpos16: Integer;
    screenW: Integer;
    screenH: Integer;
    dosScrolling: Boolean;
    jumpButton: Boolean;
    { 'bb' only options }
    amigaCopperBars: Boolean;
    amigaColors: Boolean;
    amigaStatusBar: Boolean;
    cgaColors: Boolean;
    { 'p2' only options }
    hybridColor: Boolean;
  end;

  { struct game_t }
  game_t = packed record
    name: PChar;
    resInit: procedure(dataPath: PChar; vgaSize: Integer);
    resFini: procedure;
    sndInit: procedure;
    sndFini: procedure;
    run: procedure;
  end;

  { struct club_anim_t }
  club_anim_t = packed record
    anim: PByte; { uint16_t[4] : player spr, club spr, x, y }
    a: Byte;
    power: Byte; { damage }
    c: Byte;
  end;

  { struct player_t }
  player_t = packed record
    hdir: SmallInt;          { left:-1 right:1 }
    currentAnimNum: Byte;
    anim: PByte;
    yVelocity: SmallInt;
    specialAnimNum: Byte;    { idle, exhausted }
  end;

  { struct club_projectile_t }
  club_projectile_t = packed record
    anim: PByte;
    yVelocity: SmallInt;
  end;

  { struct monster_t }
  monster_t = packed record
    flags: Byte;
    ref: Pointer;
    xVelocity: SmallInt;
    yVelocity: SmallInt;
    anim: PByte;
    state: Byte;
    energy: ShortInt;
    hitJumpCounter: Byte;
  end;

  { struct thing_t }
  thing_t = packed record
    ref: Pointer;
    counter: SmallInt;
    yVelocity: SmallInt;
  end;

  objectPtr = ^object_t;

  object_data_t = packed record
    case Integer of
      0: (p: player_t);          { objects[1] }
      1: (c: club_projectile_t);  { objects[2..5] }
      2: (m: monster_t);         { objects[11..22] }
      3: (t: thing_t);           { objects[23..74] }
  end;

  { struct object_t }
  object_t = packed record
    xPos: SmallInt;
    yPos: SmallInt;
    sprNum: Word;
    xVelocity: SmallInt;
    xFriction: Byte;
    data: object_data_t;
    hitCounter: Byte;
  end;

  { struct boss_level5_leaf_t }
  boss_level5_leaf_t = packed record
    xPos: SmallInt;
    yPos: SmallInt;
    sprNum: Word;
    yDelta: SmallInt;
    xDelta: SmallInt;
    dir: ShortInt;
  end;

  { struct orb_t }
  orb_t = packed record
    xPos: Word;
    yPos: Word;
    indexTbl: Byte; { cos_/sin_tbl }
    radius: Byte;
  end;

  { struct fly_t }
  fly_t = packed record
    xPos: Word;
    yPos: Word;
    xDelta: ShortInt;
    yDelta: ShortInt;
    unk6: Byte;
    unk7: Byte;
  end;

  { struct sys_t (g_sys, defined in sys.h which is not provided; modelled with
    procedural fields so the call sites keep the same shape) }
  sysInputT = packed record
    direction: Integer;
    space: Boolean;
    jump: Boolean;
    quit: Boolean;
    digit1: Boolean;
    digit2: Boolean;
  end;

  sys_t = packed record
    input: sysInputT;
    processEvents: procedure;
    getTimestamp: function: LongWord;
    sleep: procedure(ms: Integer);
    setScreenPalette: procedure(palette: PByte; first, count, shift: Integer);
    copyBitmap: procedure(src: PByte; w, h: Integer);
    updateScreen: procedure;
    fadeInPalette: procedure;
    fadeOutPalette: procedure;
    renderSetSpritesClippingRect: procedure(x, y, w, h: Integer);
  end;

  { struct res_t (g_res, defined elsewhere; fields used by this file) }
  res_t = packed record
    vga: PByte;
    background: PByte;
    uniondat: PByte;
    unionlen: Integer;
    dosDemo: Boolean;
  end;

  vars_input_t = packed record
    keyLeft, keyRight, keyDown, keyUp, keySpace, keyJump: Byte;
    keyVdir, keyHdir: Byte;
    demoOffset: Word;
    demoMask, demoCounter: Byte;
  end;

  { struct vars_t }
  vars_t = packed record
    starttime: LongWord;
    timestamp: LongWord;
    random: record
      a, b, c: Byte;
      d, e: Word;
    end;
    input: vars_input_t;

    levelNum: Byte;
    score: LongWord;
    scoreExtraLife: Word;

    levelCompleteSecretsCount: Word;
    levelCompleteBonusesCount: Word;
    levelCurrentSecretsCount: Word;
    levelCurrentBonusesCount: Word;

    levelCompletedFlag: Byte;
    restartLevelFlag: Byte;

    levelDrawCounter: Word;

    shakeScreenCounter: Byte;
    shakeScreenVoffset: Word;

    playerLifes: Byte;
    playerEnergy: ShortInt;
    playerDeathFlag: Byte;
    playerFlyingFlag: Boolean;
    playerFlyingCounter: Byte;
    playerFlyingAnimIndex: Byte;
    playerBonusLettersMask: Byte;
    playerUtensilsMask: Byte;
    playerGravityFlag: Byte; { 0, 1 or 2 }
    playerRunupCounter: Byte;
    playerMovingCounter: Byte;
    playerAnim0x40Flag: Byte;
    playerAnim2Counter: Byte;
    playerPrevYPos: SmallInt;
    playerBonusLettersBlinkingCounter: Byte;
    playerNojumpCounter: Byte;
    playerJumpingCounter: Byte;
    playerActionCounter: Byte;
    playerHitMonsterCounter: SmallInt;
    playerJumpMonsterFlag: Byte;
    playerClubType: Byte;
    playerClubPower: Byte;
    playerClubPowerupDuration: Byte;
    playerClubAnimDuration: Byte;
    playerUsingClubFlag: Boolean;
    playerUpdateCounter: Word;
    playerCurrentAnimType: Byte;
    playerTileFlags: Byte;

    levelItemsCountTbl: array[0..139] of Byte; { bonuses and items collected in the level }
    levelItemsTotalCount: Byte;
    levelBonusesCountTbl: array[0..79] of Byte;
    bonusEnergyCounter: ShortInt;

    currentPlatformDx: SmallInt;
    currentPlatformDy: SmallInt;
    decorTile0Offset: Word; { decor tile below the player }

    flyTbl: array[0..19] of fly_t;
    orbTbl: array[0..19] of orb_t; { spider webs }
    currentHitObject: objectPtr;
    objectsTbl: array[0..OBJECTS_COUNT - 1] of object_t;

    levelXscrollCenterFlag: Byte;
    levelYscrollCenterFlag: Byte;
    levelForceXScrollFlag: Byte;
    tilemapAdjustPlayerPosFlag: Boolean;
    tilemapNoscrollFlag: Byte;
    tilemapYscrollDiff: SmallInt;
    tilemapStartXPos: Word;
    tilemapStartYPos: Word; { tilemap restart position }
    tileAttr2Flags: Byte; { current tilemap tile types (eg. front) }

    levelAnimatedTilesCounter: Byte; { animated tiles update counter }
    levelAnimatedTilesCurrentTbl: PByte; { pointer to current tile_tbl }
    tileTbl1: array[0..255] of Byte; { animated tile state 1 }
    tileTbl2: array[0..255] of Byte; { animated tile state 2 }
    tileTbl3: array[0..255] of Byte; { animated tile state 3 }
    animatedTileFlagTbl: array[0..255] of Byte; { 1 if tile is animated }

    columnsTilesBuf: array[0..255] of Byte;

    tilemap: record
      x, y: SmallInt;
      prevX, prevY: SmallInt;
      scrollDx, scrollDy: ShortInt;
      redrawFlag2: Byte; { tilemap needs redraw }
      redrawFlag1: Byte; { force redraw even if tilemap origin did not change }
      h: Byte;
      size: Word; { tilemap size h*256 }
    end;
    monster: record
      currentObject: objectPtr;
      type10Dist: Byte;
      hitMask: Byte;
      collideYDist: SmallInt;
      type0Hdir: Byte;
    end;
    boss: record { gorilla }
      drawCounter: Word;
      changeCounter: Byte;
      xVelocity: SmallInt;
      yVelocity: SmallInt;
      hdir: Boolean; { facing to the right }
      xDist: SmallInt; { horizontal distance from player }
      stateCounter: SmallInt;
      animNum: Byte;
      prevAnim: PByte;
      nextAnim: PByte;
      currentAnim: PByte;
      parts: array[0..4] of record
        xPos: SmallInt;
        yPos: SmallInt;
        sprNum: Word;
      end;
      obj1: objectPtr;
      obj2: objectPtr;
      obj3: objectPtr;
    end;
    bossLevel5: record { tree }
      unk1: Byte;
      energy: Byte;
      state: Byte; { 3: boss dead }
      spr103Pos: Byte;
      spr106Pos: Byte;
      unk6: Byte;
      tickCounter: Byte;
      idleCounter: Byte;
      leafTbl: array[0..4] of boss_level5_leaf_t;
    end;
    bossLevel9: record { minotaur }
      energy: SmallInt;
      seqCounter: Byte;
      hitCounter: Byte;
      seq: PByte;
      anim: PWord;
    end;
    currentBonus: record { bonus added }
      xPos: SmallInt;
      yPos: SmallInt;
      sprNum: Word;
    end;
    snow: record
      value: Word; { wind }
      counter: Word;
      pattern: PWord;
      randomTbl: array[0..255] of Word;
    end;
    light: record
      state: Byte; { 1: lights off, 0: lights on }
      paletteFlag1: Byte; { palette day time }
      paletteFlag2: Byte; { palette night time }
      paletteCounter: Byte;
    end;
    panel: record
      score: LongWord;
      lifes: Byte;
      energy: Byte;
      bonusLettersMask: Byte;
    end;
  end;

var
  { extern struct options_t g_options; (defined outside this file) }
  gOptions: options_t;
  { extern struct vars_t g_vars; }
  gVars: vars_t;
  { g_sys, g_res: defined outside this file }
  gSys: sys_t;
  gRes: res_t;
  { extern uint32_t g_uncompressed_size; (defined outside this file) }
  gUncompressedSize: LongWord;
  { EXPORT_SYMBOL struct game_t game_p2 }
  gameP2: game_t;

  { staticres.c data: defined outside this file, zero-initialised here }
  palettesTbl: array[0..15] of PByte;
  creditsPaletteData: array[0..47] of Byte;
  lightPaletteData: array[0..47] of Byte;
  presentPaletteData: array[0..767] of Byte;
  menuPaletteData: array[0..47] of Byte;
  gameoverPaletteData: array[0..47] of Byte;
  sprOffsTbl: array[0..921] of Byte;
  sprSizeTbl: array[0..921] of Byte;
  scoreTbl: array[0..16] of Word;
  scoreSprLut: array[0..109] of Byte;
  objectAnimTbl: array[0..0] of PByte; { size not given in the C declaration }
  clubAnimTbl: array[0..3] of club_anim_t;
  playerAnimLut: array[0..31] of Byte;
  playerFlyingAnimData: array[0..99] of Byte;
  vscrollOffsetsData: array[0..131] of Byte;
  cosTbl: array[0..255] of Byte;
  sinTbl: array[0..255] of Byte;
  monsterSprTbl: array[0..47] of Word;
  monsterAnimTbl: array[0..1099] of Byte;
  bossMinotaurSeqData: array[0..85] of Byte;
  bossGorillaData: array[0..189] of Word;
  bossGorillaSprTbl: array[0..137] of Word;
  snowPattern1Data: array[0..0] of Word;
  snowPattern2Data: array[0..9] of Word;
  demoAnimData: array[0..25] of Byte;
  gameoverAnim1Data: array[0..17] of Byte;
  gameoverAnim2Data: array[0..33] of Byte;
  gameoverAnim3Data: array[0..19] of Byte;

const
  { JOYSTICK palette data from game.c }
  joystickPaletteData: array[0..47] of Byte = (
    $08,$14,$22,$10,$00,$00,$18,$00,$00,$20,$00,$08,$06,$0F,$1A,$28,
    $10,$08,$28,$18,$08,$30,$20,$08,$30,$28,$08,$38,$30,$10,$38,$30,
    $18,$38,$30,$20,$38,$30,$28,$38,$30,$30,$38,$38,$38,$00,$00,$00
  );

implementation

uses
  util;

function read_be_uint32(p: PByte): LongWord;
begin
  Result := (LongWord(PByteArr(p)^[0]) shl 24) or
            (LongWord(PByteArr(p)^[1]) shl 16) or
            (LongWord(PByteArr(p)^[2]) shl 8) or
            LongWord(PByteArr(p)^[3]);
end;

function read_be_uint16(p: PByte): Word;
begin
  Result := Word((Word(PByteArr(p)^[0]) shl 8) or Word(PByteArr(p)^[1]));
end;

function read_le_uint16(p: PByte): Word;
begin
  Result := Word(Word(PByteArr(p)^[0]) or (Word(PByteArr(p)^[1]) shl 8));
end;

procedure write_le_uint16(p: PByte; value: Word);
begin
  PByteArr(p)^[0] := value and $FF;
  PByteArr(p)^[1] := value shr 8;
end;

{ C macro: GAME_SCREEN_W / GAME_SCREEN_H }
function game_screen_w: Integer;
begin
  Result := gOptions.screenW;
end;

function game_screen_h: Integer;
begin
  Result := gOptions.screenH;
end;

{ C macro: TILEMAP_SCREEN_W / TILEMAP_SCREEN_H }
function tilemap_screen_w: Integer;
begin
  Result := game_screen_w;
end;

function tilemap_screen_h: Integer;
begin
  Result := game_screen_h - PANEL_H;
end;

{ ---------- game.c ---------- }

procedure update_input;
begin
  gSys.processEvents;

  gVars.input.keyLeft  := ifByte((gSys.input.direction and inputDirectionLeft) <> 0);
  gVars.input.keyRight := ifByte((gSys.input.direction and inputDirectionRight) <> 0);
  gVars.input.keyUp    := ifByte((gSys.input.direction and inputDirectionUp) <> 0);
  gVars.input.keyDown  := ifByte((gSys.input.direction and inputDirectionDown) <> 0);
  gVars.input.keySpace := ifByte(gSys.input.space);
  gVars.input.keyJump  := ifByte(gSys.input.jump);
end;

procedure wait_input(timeout: Integer);
var
  endTime: LongWord; { C variable 'end' renamed: 'end' is a reserved word in Pascal }
begin
  endTime := gSys.getTimestamp() + LongWord(timeout * 10);
  while gSys.getTimestamp() < endTime do
  begin
    gSys.processEvents;
    if gSys.input.quit or gSys.input.space then
      Break;
    gSys.sleep(20);
  end;
end;

procedure do_programmed_in_1992_screen;
var
  year: Word;
  offset: Integer;
  str: string;
begin
  year := YearOf(Now);
  if year < 1996 then { || t->tm_year + 1900 >= 2067 }
    Exit;
  video_clear;
  gSys.setScreenPalette(@creditsPaletteData[0], 0, 16, 6);
  offset := $960;
  video_draw_string(offset, 5, PChar('YEAAA > > >'));
  str := Copy(Format('MY GAME IS STILL WORKING IN %04d <<', [year]), 1, 63); { snprintf into char[64] }
  offset := offset + $1E0;
  video_draw_string(offset, 0, PChar(str));
  offset := $1680;
  video_draw_string(offset, 1, PChar('PROGRAMMED IN 1992 ON AT >286 12MHZ>'));
  offset := offset + $1E0;
  video_draw_string(offset, 3, PChar('> > > ENJOY OLDIES<<'));
  gSys.copyBitmap(gRes.vga, 320, 200);
  gSys.updateScreen;
  wait_input(100);
  video_clear;
end;

procedure do_credits;
var
  offset: Integer;
begin
  gSys.setScreenPalette(@creditsPaletteData[0], 0, 16, 6);
  offset := $140;
  video_draw_string(offset, 1, PChar('CODER> DESIGNER AND ARTIST DIRECTOR>'));
  offset := offset + $230;
  video_draw_string(offset, 14, PChar('ERIC ZMIRO'));
  offset := offset + $460;
  video_draw_string(offset, 4, PChar('>MAIN GRAPHICS AND BACKGROUND>'));
  offset := offset + $230;
  video_draw_string(offset, 11, PChar('FRANCIS FOURNIER'));
  offset := offset + $460;
  video_draw_string(offset, 9, PChar('>MONSTERS AND HEROS>'));
  offset := offset + $230;
  video_draw_string(offset, 11, PChar('LYES  BELAIDOUNI'));
  offset := $1770;
  video_draw_string(offset, 15, PChar('THANKS TO'));
  offset := $1A40;
  video_draw_string(offset, 2, PChar('CRISTELLE> GIL ESPECHE AND CORINNE>'));
  offset := offset + $1E0;
  video_draw_string(offset, 0, PChar('SEBASTIEN BECHET AND OLIVIER AKA DELTA>'));
  gSys.copyBitmap(gRes.vga, 320, 200);
  gSys.updateScreen;
end;

procedure update_screen_img(src: PByte; present: Integer);
begin
  gSys.copyBitmap(src, 320, 200);
  if present <> 0 then
    gSys.updateScreen;
end;

procedure do_titus_screen;
var
  data: PByte;
begin
  data := load_file(PChar('TITUS.SQZ'));
  if data <> nil then
  begin
    gSys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    gSys.fadeInPalette;
    wait_input(70);
    gSys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

function fade_palettes(target: PByte; current: PByte): Boolean;
var
  flag: Boolean;
  i: Integer;
  al: Integer;
  diff: Integer;
begin
  flag := False;
  for i := 0 to 767 do
  begin
    al := PByteArr(current)^[i];
    diff := PByteArr(target)^[i] - al;
    if diff <> 0 then
    begin
      if Abs(diff) < 2 then
      begin
        flag := True;
        PByteArr(current)^[i] := PByteArr(target)^[i];
      end
      else
      begin
        if PByteArr(target)^[i] < al then
          PByteArr(current)^[i] := al - 2
        else
          PByteArr(current)^[i] := al + 2;
      end;
    end;
  end;
  Result := flag;
end;

procedure do_present_screen;
var
  data: PByte;
  palette: array[0..767] of Byte;
begin
  data := load_file(PChar('PRESENT.SQZ'));
  if data <> nil then
  begin
    if gUncompressedSize = 65536 + 768 then { demo version }
    begin
      gSys.setScreenPalette(data, 0, 256, 6);
      update_screen_img(ptrAdd(data, 768), 0);
      gSys.fadeInPalette;
    end
    else
    begin
      memMove(ptrAdd(data, $1030 * 16), ptrAdd(data, 768), 93 * 320);
      gSys.setScreenPalette(data, 0, 256, 6);
      update_screen_img(ptrAdd(data, 768), 0);
      gSys.fadeInPalette;
      Move(data^, palette[0], 256 * 3);
      while fade_palettes(@presentPaletteData[0], @palette[0]) and (not gSys.input.quit) do
      begin
        gSys.setScreenPalette(@palette[0], 0, 256, 6);
        update_screen_img(ptrAdd(data, 768), 1);
        wait_input(10);
      end;
    end;
    gSys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

procedure do_demo_screen;
var
  data: PByte;
begin
  data := load_file(PChar('JOYSTICK.SQZ'));
  if data <> nil then
  begin
    video_copy_img(data);
    gSys.setScreenPalette(@joystickPaletteData[0], 0, 16, 6);
    update_screen_img(gRes.background, 0);
    gSys.fadeInPalette;
    FreeMem(Pointer(data));
    wait_input(1000);
  end;
end;

procedure do_castle_screen;
var
  data: PByte;
begin
  data := load_file(PChar('CASTLE.SQZ'));
  if data <> nil then
  begin
    gSys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    gSys.fadeInPalette;
    FreeMem(Pointer(data));
    wait_input(1000);
  end;
end;

procedure do_gameover_screen;
var
  data: PByte;
begin
  data := load_file(PChar('GAMEOVER.SQZ'));
  if data <> nil then
  begin
    video_copy_img(data);
    gSys.setScreenPalette(@gameoverPaletteData[0], 0, 16, 6);
    update_screen_img(gRes.background, 0);
    do_gameover_animation;
    gSys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

procedure do_menu2;
var
  data: PByte;
begin
  data := load_file(PChar('MENU2.SQZ'));
  if data <> nil then
  begin
    video_copy_img(data);
    video_copy_background;
    gSys.setScreenPalette(ptrAdd(data, 32000), 0, 16, 6);
    gSys.copyBitmap(gRes.vga, game_screen_w, game_screen_h);
    gSys.fadeInPalette;
    do_demo_animation;
    gSys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

function do_menu: Boolean;
var
  data: PByte;
  start: LongWord;
begin
  Result := False;
  data := load_file(PChar('MENU.SQZ'));
  if data <> nil then
  begin
    gSys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    gSys.fadeInPalette;
    FreeMem(Pointer(data));
    start := gSys.getTimestamp();
    while not gSys.input.quit do
    begin
      update_input;
      if gSys.input.digit1 or gSys.input.space then
      begin
        gSys.input.space := False;
        gSys.fadeOutPalette;
        Break;
      end;
      if gSys.input.digit2 or (gVars.input.keyDown <> 0) then
      begin
        gSys.fadeOutPalette;
        Break;
      end;
      gSys.sleep(30);
      if (not gRes.dosDemo) and (gSys.getTimestamp() - start >= 15 * 1000) then
      begin
        gSys.fadeOutPalette;
        Result := True;
        Exit;
      end;
    end;
  end;
end;

procedure do_photos_screen;
begin
end;

procedure input_check_ctrl_alt_e;
begin
  if False then
  begin
    do_photos_screen;
  end;
end;

procedure input_check_ctrl_alt_w;
begin
  if False then
  begin
    do_credits;
    wait_input(60);
  end;
end;

procedure do_theend_screen;
var
  data: PByte;
begin
  data := load_file(PChar('THEEND.SQZ'));
  if data <> nil then
  begin
    gSys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    gSys.fadeInPalette;
    FreeMem(Pointer(data));
    wait_input(1000);
  end;
  if YearOf(Now) < 1994 then
    Exit;
  do_photos_screen;
end;

function timer_get_counter: LongWord;
var
  current: LongWord;
  prod: LongWord;
begin
  current := gSys.getTimestamp();
  { 32-bit unsigned wrap-around, as in the C uint32_t arithmetic }
  prod := (current - gVars.starttime) * LongWord(1193182);
  Result := (prod div $4000) div 1000;
end;

procedure random_reset;
begin
  gVars.random.a := 5;
  gVars.random.b := 34;
  gVars.random.c := 134;
  gVars.random.d := 58765;
end;

function random_get_number: Byte;
begin
  gVars.random.d := gVars.random.d + gVars.random.a;
  gVars.random.a := gVars.random.a + 3 + (gVars.random.d shr 8);

  gVars.random.b := gVars.random.b + gVars.random.c;
  gVars.random.b := gVars.random.b * 2;
  gVars.random.b := gVars.random.b + gVars.random.a;

  gVars.random.c := gVars.random.c xor gVars.random.a;
  gVars.random.c := gVars.random.c xor gVars.random.b;

  Result := gVars.random.b;
end;

function ror16(x: Word; c: Integer): Word;
begin
  Result := Word((x shr c) or (x shl (16 - c)));
end;

function random_get_number2: Word;
var
  x: Word;
begin
  x := Word(gVars.random.e + $9248);
  gVars.random.e := ror16(x, 3);
  Result := gVars.random.e;
end;

function rol16(x: Word; c: Integer): Word;
begin
  Result := Word((x shl c) or (x shr (16 - c)));
end;

{ original code returns a machine specific value, based on BIOS and CPU }
function random_get_number3(x: Word): Word;
begin
  x := x xor $55A3;
  x := Word(x * $B297); { to match dosbox }
  Result := rol16(x, 3);
end;

procedure game_run;
var
  levelNum: Byte;
begin
  video_init;
  video_convert_tiles(gRes.uniondat, gRes.unionlen);
  gVars.levelNum := Byte(gOptions.startLevel);
  do_programmed_in_1992_screen;
  if (not gSys.input.space) and (not gSys.input.quit) then
  begin
    do_titus_screen;
    play_music(3);
    do_present_screen;
  end;
  gSys.renderSetSpritesClippingRect(0, 0, tilemap_screen_w, tilemap_screen_h);
  gVars.random.e := $1234;
  gVars.starttime := gSys.getTimestamp();
  while not gSys.input.quit do
  begin
    if True then
    begin
      gVars.playerLifes := 2;
      gVars.playerBonusLettersMask := 0;
      gVars.playerClubPower := 20;
      gVars.playerClubType := 0;
      if gRes.dosDemo then
      begin
        do_demo_screen;
      end;
      while do_menu do
      begin
        do_menu2;
      end;
      if gSys.input.quit then
      begin
        Break;
      end;
    end;
    repeat
      levelNum := gVars.levelNum;
      if (gVars.levelNum >= 8) and (gVars.levelNum < 10) and False then { !g_vars.level_expert_flag }
      begin
        do_castle_screen;
        Break;
      end;
      do_level;
      print_debug(dbgGame, 'previous level %d current %d', levelNum, gVars.levelNum);
    until not ((not gRes.dosDemo) and (gVars.levelNum <> levelNum));
  end;
end;

begin
  { Wire up g_sys and game_p2 (the C code uses static initialisation) }
  gSys.input.direction := 0;
  gSys.input.space := False;
  gSys.input.jump := False;
  gSys.input.quit := False;
  gSys.input.digit1 := False;
  gSys.input.digit2 := False;
  gSys.processEvents := sysProcessEvents;
  gSys.getTimestamp := sysGetTimestamp;
  gSys.sleep := sysSleep;
  gSys.setScreenPalette := sysSetScreenPalette;
  gSys.copyBitmap := sysCopyBitmap;
  gSys.updateScreen := sysUpdateScreen;
  gSys.fadeInPalette := sysFadeInPalette;
  gSys.fadeOutPalette := sysFadeOutPalette;
  gSys.renderSetSpritesClippingRect := sysRenderSetSpritesClippingRect;

  gRes.vga := nil;
  gRes.background := nil;
  gRes.uniondat := nil;
  gRes.unionlen := 0;
  gRes.dosDemo := False;

  gameP2.name := PChar('Prehistorik 2');
  gameP2.resInit := res_init;
  gameP2.resFini := res_fini;
  gameP2.sndInit := sound_init;
  gameP2.sndFini := sound_fini;
  gameP2.run := game_run;

  gameP2.run;

  Writeln(string(gameP2.name), ' finished');
end.

