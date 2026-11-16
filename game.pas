unit game;

interface

{ Translation of the C source (intern.h declarations plus the game.c implementation).
  Free Pascal, console, single file. Externals referenced by the C code but defined in
  other C files are provided as stubs (see conversion notes). }

uses
  SysUtils, DateUtils, gamedefs, sys_h;

var
  { extern struct options_t g_options; (defined outside this file) }
  g_options: options_t;
  { extern struct vars_t g_vars; }
  g_vars: vars_t;
  { g_sys, g_res: defined outside this file }
  g_sys: sys_t;
  r_res: res_t;
  { EXPORT_SYMBOL struct game_t game_p2 }
  gameP2: game_t;

  { staticres.c data: defined outside this file, zero-initialised here }
  palettesTbl: array[0..15] of uint8_p;
  creditsPaletteData: array[0..47] of uint8_t;
  lightPaletteData: array[0..47] of uint8_t;
  presentPaletteData: array[0..767] of uint8_t;
  menuPaletteData: array[0..47] of uint8_t;
  gameoverPaletteData: array[0..47] of uint8_t;
  sprOffsTbl: array[0..921] of uint8_t;
  sprSizeTbl: array[0..921] of uint8_t;
  scoreTbl: array[0..16] of uint16_t;
  scoreSprLut: array[0..109] of uint8_t;
  objectAnimTbl: array[0..0] of uint8_p; { size not given in the C declaration }
  clubAnimTbl: array[0..3] of club_anim_t;
  playerAnimLut: array[0..31] of uint8_t;
  playerFlyingAnimData: array[0..99] of uint8_t;
  vscrollOffsetsData: array[0..131] of uint8_t;
  cosTbl: array[0..255] of uint8_t;
  sinTbl: array[0..255] of uint8_t;
  monsterSprTbl: array[0..47] of uint16_t;
  monsterAnimTbl: array[0..1099] of uint8_t;
  bossMinotaurSeqData: array[0..85] of uint8_t;
  bossGorillaData: array[0..189] of uint16_t;
  bossGorillaSprTbl: array[0..137] of uint16_t;
  snowPattern1Data: array[0..0] of uint16_t;
  snowPattern2Data: array[0..9] of uint16_t;
  demoAnimData: array[0..25] of uint8_t;
  gameoverAnim1Data: array[0..17] of uint8_t;
  gameoverAnim2Data: array[0..33] of uint8_t;
  gameoverAnim3Data: array[0..19] of uint8_t;

const
  { JOYSTICK palette data from game.c }
  joystickPaletteData: array[0..47] of uint8_t = (
    $08,$14,$22,$10,$00,$00,$18,$00,$00,$20,$00,$08,$06,$0F,$1A,$28,
    $10,$08,$28,$18,$08,$30,$20,$08,$30,$28,$08,$38,$30,$10,$38,$30,
    $18,$38,$30,$20,$38,$30,$28,$38,$30,$30,$38,$38,$38,$00,$00,$00
  );

function GAME_SCREEN_W: Integer;

function GAME_SCREEN_H: Integer;

function TILEMAP_SCREEN_W: Integer;

function TILEMAP_SCREEN_H: Integer;

implementation

uses
  util;

{ C macro: GAME_SCREEN_W / GAME_SCREEN_H }
function GAME_SCREEN_W: Integer;
begin
  Result := g_options.screen_w;
end;

function GAME_SCREEN_H: Integer;
begin
  Result := g_options.screen_h;
end;

{ C macro: TILEMAP_SCREEN_W / TILEMAP_SCREEN_H }
function TILEMAP_SCREEN_W: Integer;
begin
  Result := GAME_SCREEN_W;
end;

function TILEMAP_SCREEN_H: Integer;
begin
  Result := GAME_SCREEN_H - PANEL_H;
end;

{ ---------- game.c ---------- }

procedure update_input;
begin
  g_sys.processEvents;

  g_vars.input.key_left  := ifByte((g_sys.input.direction and INPUT_DIRECTION_LEFT) <> 0);
  g_vars.input.key_right := ifByte((g_sys.input.direction and INPUT_DIRECTION_RIGHT) <> 0);
  g_vars.input.key_up    := ifByte((g_sys.input.direction and INPUT_DIRECTION_UP) <> 0);
  g_vars.input.key_down  := ifByte((g_sys.input.direction and INPUT_DIRECTION_DOWN) <> 0);
  g_vars.input.key_space := ifByte(g_sys.input.space);
  g_vars.input.key_jump  := ifByte(g_sys.input.jump);
end;

procedure wait_input(timeout: Integer);
var
  endTime: LongWord; { C variable 'end' renamed: 'end' is a reserved uint16_t in Pascal }
begin
  endTime := g_sys.getTimestamp() + LongWord(timeout * 10);
  while g_sys.getTimestamp() < endTime do
  begin
    g_sys.processEvents;
    if g_sys.input.quit or g_sys.input.space then
      Break;
    g_sys.sleep(20);
  end;
end;

procedure do_programmed_in_1992_screen;
var
  year: uint16_t;
  offset: Integer;
  str: string;
begin
  year := YearOf(Now);
  if year < 1996 then { || t->tm_year + 1900 >= 2067 }
    Exit;
  video_clear;
  g_sys.setScreenPalette(@creditsPaletteData[0], 0, 16, 6);
  offset := $960;
  video_draw_string(offset, 5, PChar('YEAAA > > >'));
  str := Copy(Format('MY GAME IS STILL WORKING IN %04d <<', [year]), 1, 63); { snprintf into char[64] }
  offset := offset + $1E0;
  video_draw_string(offset, 0, PChar(str));
  offset := $1680;
  video_draw_string(offset, 1, PChar('PROGRAMMED IN 1992 ON AT >286 12MHZ>'));
  offset := offset + $1E0;
  video_draw_string(offset, 3, PChar('> > > ENJOY OLDIES<<'));
  g_sys.copy_bitmap(r_res.vga, 320, 200);
  g_sys.updateScreen;
  wait_input(100);
  video_clear;
end;

procedure do_credits;
var
  offset: Integer;
begin
  g_sys.setScreenPalette(@creditsPaletteData[0], 0, 16, 6);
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
  g_sys.copy_bitmap(r_res.vga, 320, 200);
  g_sys.updateScreen;
end;

procedure update_screen_img(src: uint8_p; present: Integer);
begin
  g_sys.copy_bitmap(src, 320, 200);
  if present <> 0 then
    g_sys.updateScreen;
end;

procedure do_titus_screen;
var
  data: uint8_p;
begin
  data := load_file(PChar('TITUS.SQZ'));
  if data <> nil then
  begin
    g_sys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    g_sys.fadeInPalette;
    wait_input(70);
    g_sys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

function fade_palettes(target: uint8_p; current: uint8_p): Boolean;
var
  flag: Boolean;
  i: Integer;
  al: Integer;
  diff: Integer;
begin
  flag := False;
  for i := 0 to 767 do
  begin
    al := uint8_pa(current)^[i];
    diff := uint8_pa(target)^[i] - al;
    if diff <> 0 then
    begin
      if Abs(diff) < 2 then
      begin
        flag := True;
        uint8_pa(current)^[i] := uint8_pa(target)^[i];
      end
      else
      begin
        if uint8_pa(target)^[i] < al then
          uint8_pa(current)^[i] := al - 2
        else
          uint8_pa(current)^[i] := al + 2;
      end;
    end;
  end;
  Result := flag;
end;

procedure do_present_screen;
var
  data: uint8_p;
  palette: array[0..767] of uint8_t;
begin
  data := load_file(PChar('PRESENT.SQZ'));
  if data <> nil then
  begin
    if g_uncompressed_size = 65536 + 768 then { demo version }
    begin
      g_sys.setScreenPalette(data, 0, 256, 6);
      update_screen_img(ptrAdd(data, 768), 0);
      g_sys.fadeInPalette;
    end
    else
    begin
      memMove(ptrAdd(data, $1030 * 16), ptrAdd(data, 768), 93 * 320);
      g_sys.setScreenPalette(data, 0, 256, 6);
      update_screen_img(ptrAdd(data, 768), 0);
      g_sys.fadeInPalette;
      Move(data^, palette[0], 256 * 3);
      while fade_palettes(@presentPaletteData[0], @palette[0]) and (not g_sys.input.quit) do
      begin
        g_sys.setScreenPalette(@palette[0], 0, 256, 6);
        update_screen_img(ptrAdd(data, 768), 1);
        wait_input(10);
      end;
    end;
    g_sys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

procedure do_demo_screen;
var
  data: uint8_p;
begin
  data := load_file(PChar('JOYSTICK.SQZ'));
  if data <> nil then
  begin
    video_copy_img(data);
    g_sys.setScreenPalette(@joystickPaletteData[0], 0, 16, 6);
    update_screen_img(r_res.background, 0);
    g_sys.fadeInPalette;
    FreeMem(Pointer(data));
    wait_input(1000);
  end;
end;

procedure do_castle_screen;
var
  data: uint8_p;
begin
  data := load_file(PChar('CASTLE.SQZ'));
  if data <> nil then
  begin
    g_sys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    g_sys.fadeInPalette;
    FreeMem(Pointer(data));
    wait_input(1000);
  end;
end;

procedure do_gameover_screen;
var
  data: uint8_p;
begin
  data := load_file(PChar('GAMEOVER.SQZ'));
  if data <> nil then
  begin
    video_copy_img(data);
    g_sys.setScreenPalette(@gameoverPaletteData[0], 0, 16, 6);
    update_screen_img(r_res.background, 0);
    do_gameover_animation;
    g_sys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

procedure do_menu2;
var
  data: uint8_p;
begin
  data := load_file(PChar('MENU2.SQZ'));
  if data <> nil then
  begin
    video_copy_img(data);
    video_copy_background;
    g_sys.setScreenPalette(ptrAdd(data, 32000), 0, 16, 6);
    g_sys.copy_bitmap(r_res.vga, game_screen_w, GAME_SCREEN_H);
    g_sys.fadeInPalette;
    do_demo_animation;
    g_sys.fadeOutPalette;
    FreeMem(Pointer(data));
  end;
end;

function do_menu: Boolean;
var
  data: uint8_p;
  start: LongWord;
begin
  Result := False;
  data := load_file(PChar('MENU.SQZ'));
  if data <> nil then
  begin
    g_sys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    g_sys.fadeInPalette;
    FreeMem(Pointer(data));
    start := g_sys.getTimestamp();
    while not g_sys.input.quit do
    begin
      update_input;
      if g_sys.input.digit1 or g_sys.input.space then
      begin
        g_sys.input.space := False;
        g_sys.fadeOutPalette;
        Break;
      end;
      if g_sys.input.digit2 or (g_vars.input.key_down <> 0) then
      begin
        g_sys.fadeOutPalette;
        Break;
      end;
      g_sys.sleep(30);
      if (not r_res.dos_demo) and (g_sys.getTimestamp() - start >= 15 * 1000) then
      begin
        g_sys.fadeOutPalette;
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
  data: uint8_p;
begin
  data := load_file(PChar('THEEND.SQZ'));
  if data <> nil then
  begin
    g_sys.setScreenPalette(data, 0, 256, 6);
    update_screen_img(ptrAdd(data, 768), 0);
    g_sys.fadeInPalette;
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
  current := g_sys.getTimestamp();
  { 32-bit unsigned wrap-around, as in the C uint32_t arithmetic }
  prod := (current - g_vars.starttime) * LongWord(1193182);
  Result := (prod div $4000) div 1000;
end;

procedure random_reset;
begin
  g_vars.random.a := 5;
  g_vars.random.b := 34;
  g_vars.random.c := 134;
  g_vars.random.d := 58765;
end;

function random_get_number: uint8_t;
begin
  g_vars.random.d := g_vars.random.d + g_vars.random.a;
  g_vars.random.a := g_vars.random.a + 3 + (g_vars.random.d shr 8);

  g_vars.random.b := g_vars.random.b + g_vars.random.c;
  g_vars.random.b := g_vars.random.b * 2;
  g_vars.random.b := g_vars.random.b + g_vars.random.a;

  g_vars.random.c := g_vars.random.c xor g_vars.random.a;
  g_vars.random.c := g_vars.random.c xor g_vars.random.b;

  Result := g_vars.random.b;
end;

function ror16(x: uint16_t; c: Integer): uint16_t;
begin
  Result := uint16_t((x shr c) or (x shl (16 - c)));
end;

function random_get_number2: uint16_t;
var
  x: uint16_t;
begin
  x := uint16_t(g_vars.random.e + $9248);
  g_vars.random.e := ror16(x, 3);
  Result := g_vars.random.e;
end;

function rol16(x: uint16_t; c: Integer): uint16_t;
begin
  Result := uint16_t((x shl c) or (x shr (16 - c)));
end;

{ original code returns a machine specific value, based on BIOS and CPU }
function random_get_number3(x: uint16_t): uint16_t;
begin
  x := x xor $55A3;
  x := uint16_t(x * $B297); { to match dosbox }
  Result := rol16(x, 3);
end;

procedure game_run;
var
  levelNum: uint8_t;
begin
  video_init;
  video_convert_tiles(r_res.uniondat, r_res.unionlen);
  g_vars.levelNum := uint8_t(g_options.start_level);
  do_programmed_in_1992_screen;
  if (not g_sys.input.space) and (not g_sys.input.quit) then
  begin
    do_titus_screen;
    play_music(3);
    do_present_screen;
  end;
  g_sys.renderSetSpritesClippingRect(0, 0, TILEMAP_SCREEN_W, TILEMAP_SCREEN_H);
  g_vars.random.e := $1234;
  g_vars.starttime := g_sys.getTimestamp();
  while not g_sys.input.quit do
  begin
    if True then
    begin
      g_vars.playerLifes := 2;
      g_vars.playerBonusLettersMask := 0;
      g_vars.playerClubPower := 20;
      g_vars.playerClubType := 0;
      if r_res.dos_demo then
      begin
        do_demo_screen;
      end;
      while do_menu do
      begin
        do_menu2;
      end;
      if g_sys.input.quit then
      begin
        Break;
      end;
    end;
    repeat
      levelNum := g_vars.levelNum;
      if (g_vars.levelNum >= 8) and (g_vars.levelNum < 10) and False then { !g_vars.level_expert_flag }
      begin
        do_castle_screen;
        Break;
      end;
      do_level;
      print_debug(DBG_GAME, 'previous level %d current %d', levelNum, g_vars.levelNum);
    until not ((not r_res.dos_demo) and (g_vars.levelNum <> levelNum));
  end;
end;

begin
  { Wire up g_sys and game_p2 (the C code uses static initialisation) }
  g_sys.input.direction := 0;
  g_sys.input.space := False;
  g_sys.input.jump := False;
  g_sys.input.quit := False;
  g_sys.input.digit1 := False;
  g_sys.input.digit2 := False;
  g_sys.processEvents := sysProcessEvents;
  g_sys.getTimestamp := sysGetTimestamp;
  g_sys.sleep := sysSleep;
  g_sys.setScreenPalette := sysSetScreenPalette;
  g_sys.copy_bitmap := sysCopyBitmap;
  g_sys.updateScreen := sysUpdateScreen;
  g_sys.fadeInPalette := sysFadeInPalette;
  g_sys.fadeOutPalette := sysFadeOutPalette;
  g_sys.renderSetSpritesClippingRect := sysRenderSetSpritesClippingRect;

  r_res.vga := nil;
  r_res.background := nil;
  r_res.uniondat := nil;
  r_res.unionlen := 0;
  r_res.dos_demo := False;

  gameP2.name := PChar('Prehistorik 2');
  gameP2.resInit := res_init;
  gameP2.resFini := res_fini;
  gameP2.sndInit := sound_init;
  gameP2.sndFini := sound_fini;
  gameP2.run := game_run;

  gameP2.run;

  Writeln(string(gameP2.name), ' finished');
end.

