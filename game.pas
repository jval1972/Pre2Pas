unit game;

interface

{ Translation of the C source (intern.h declarations plus the game.c implementation).
  Free Pascal, console, single file. Externals referenced by the C code but defined in
  other C files are provided as stubs (see conversion notes). }

uses
  SysUtils,
  DateUtils,
  basetypes,
  gamedefs,
  sys_h;

var
  { extern struct options_t g_options; (defined outside this file) }
  g_options: options_t;
  { extern struct vars_t g_vars; }
  g_vars: vars_t;
  { g_sys, g_res: defined outside this file }
  g_sys: sys_t;
  { EXPORT_SYMBOL struct game_t game_p2 }
  game_p2: game_t;

const
  { JOYSTICK palette data from game.c }
  joystick_palette_data: packed array[0..47] of uint8_t = (
    $08, $14, $22, $10, $00, $00, $18, $00, $00, $20, $00, $08, $06, $0F, $1A, $28,
    $10, $08, $28, $18, $08, $30, $20, $08, $30, $28, $08, $38, $30, $10, $38, $30,
    $18, $38, $30, $20, $38, $30, $28, $38, $30, $30, $38, $38, $38, $00, $00, $00
  );

function GAME_SCREEN_W: Integer;

function GAME_SCREEN_H: Integer;

function TILEMAP_SCREEN_W: Integer;

function TILEMAP_SCREEN_H: Integer;

procedure random_reset;

function random_get_number: uint8_t;

function random_get_number2: uint16_t;

function random_get_number3(x: uint16_t): uint16_t;

procedure game_run;

function timer_get_counter: LongWord;

procedure input_check_ctrl_alt_w;

procedure do_theend_screen;

procedure input_check_ctrl_alt_e;

procedure do_gameover_screen;

procedure update_input;

const
  S_GAME_NAME = 'Prehistorik 2';

implementation

uses
  resources,
  staticres,
  util,
  screen,
  io,
  level,
  sound,
  motif;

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
  g_sys.process_events;

  g_vars.player_input.key_left  := ifByte(g_sys.player_input.direction and INPUT_DIRECTION_LEFT <> 0);
  g_vars.player_input.key_right := ifByte(g_sys.player_input.direction and INPUT_DIRECTION_RIGHT <> 0);
  g_vars.player_input.key_up    := ifByte(g_sys.player_input.direction and INPUT_DIRECTION_UP <> 0);
  g_vars.player_input.key_down  := ifByte(g_sys.player_input.direction and INPUT_DIRECTION_DOWN <> 0);
  g_vars.player_input.key_space := ifByte(g_sys.player_input.space);
  g_vars.player_input.key_jump  := ifByte(g_sys.player_input.jump);
end;

procedure wait_input(timeout: Integer);
var
  endTime: LongWord; { C variable 'end' renamed: 'end' is a reserved uint16_t in Pascal }
begin
  endTime := g_sys.get_timestamp + LongWord(timeout);
  while g_sys.get_timestamp < endTime do
  begin
    g_sys.process_events;
    if g_sys.player_input.quit or g_sys.player_input.space then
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
  g_sys.set_screen_palette(@credits_palette_data[0], 0, 16, 6);
  offset := $960;
  video_draw_string(offset, 5, 'YEAAA > > >');
  str := Format('MY GAME IS STILL WORKING IN %04d <<', [year]);
  offset := offset + $1E0;
  video_draw_string(offset, 0, str);
  offset := $1680;
  video_draw_string(offset, 1, 'PROGRAMMED IN 1992 ON AT >286 12MHZ>');
  offset := offset + $1E0;
  video_draw_string(offset, 3, '> > > ENJOY OLDIES<<');
  g_sys.copy_bitmap(g_res.vga, 320, 200);
  g_sys.update_screen;
  wait_input(1000);
  video_clear;
end;

procedure do_credits;
var
  offset: Integer;
begin
  g_sys.set_screen_palette(@credits_palette_data[0], 0, 16, 6);
  offset := $140;
  video_draw_string(offset, 1, 'CODER> DESIGNER AND ARTIST DIRECTOR>');
  offset := offset + $230;
  video_draw_string(offset, 14, 'ERIC ZMIRO');
  offset := offset + $460;
  video_draw_string(offset, 4, '>MAIN GRAPHICS AND BACKGROUND>');
  offset := offset + $230;
  video_draw_string(offset, 11, 'FRANCIS FOURNIER');
  offset := offset + $460;
  video_draw_string(offset, 9, '>MONSTERS AND HEROS>');
  offset := offset + $230;
  video_draw_string(offset, 11, 'LYES  BELAIDOUNI');
  offset := $1770;
  video_draw_string(offset, 15, 'THANKS TO');
  offset := $1A40;
  video_draw_string(offset, 2, 'CRISTELLE> GIL ESPECHE AND CORINNE>');
  offset := offset + $1E0;
  video_draw_string(offset, 0, 'SEBASTIEN BECHET AND OLIVIER AKA DELTA>');
  g_sys.copy_bitmap(g_res.vga, 320, 200);
  g_sys.update_screen;
end;

procedure update_screen_img(src: uint8_pa; present: Integer);
begin
  g_sys.copy_bitmap(src, 320, 200);
  if present <> 0 then
    g_sys.update_screen;
end;

procedure do_titus_screen;
var
  data: uint8_pa;
begin
  data := load_file('TITUS.SQZ');
  if data <> nil then
  begin
    g_sys.set_screen_palette(data, 0, 256, 6);
    update_screen_img(@data[768], 0);
    g_sys.fade_in_palette;
    wait_input(700);
    g_sys.fade_out_palette;
    FreeMem(data);
  end;
end;

procedure do_motif_screen;
var
  s: string;
begin
  if g_res.motif = nil then
    Exit;

  video_copy_img(g_res.motif);
  motif_init(g_res.background, 10);
  g_sys.set_screen_palette(@motif_palette_data[0], 0, 16, 6);
  repeat
    update_screen_img(motif_data, 0);
    video_load_sprites;
    video_draw_string2(12 * ORIG_W + 7, 'MODE');
    if g_vars.expert_flag then
      s := 'EXPERT'
    else
      s := 'BEGINNER';
    video_draw_string2(12 * ORIG_W + 16, s);
    g_sys.update_screen;
    wait_input(1);
    if g_sys.player_input.direction <> 0 then
    begin
      g_vars.expert_flag := not g_vars.expert_flag;
      g_sys.player_input.direction := 0;
    end;
    g_sys.render_clear_sprites;
    if g_sys.player_input.space then
      Break;
  until not ((g_vars.player_input.key_space = 0) or (not g_sys.player_input.quit));
  g_vars.player_input.key_space := 0;
  g_sys.fade_out_palette;
  motif_done;
end;

function check_code: Boolean;
var
  i: Integer;
  icheck: uint16_t;
  scheck: string;
begin
  Result := False;
  if Length(g_sys.player_input.charseq) <> 4 then
    Exit;

  for i := 0 to 7 do
  begin
    icheck := random_get_number3(i);
    scheck := IntToHex(icheck, 4);
    if SameText(scheck, g_sys.player_input.charseq) then
    begin
      g_vars.level_num := i;
      g_vars.expert_flag := False;
      Result := True;
      Exit;
    end;

    icheck := random_get_number3(i + 10);
    scheck := IntToHex(icheck, 4);
    if SameText(scheck, g_sys.player_input.charseq) then
    begin
      g_vars.level_num := i;
      g_vars.expert_flag := True;
      Result := True;
      Exit;
    end;

  end;

  if g_vars.password_flag < CODE_COUNT then
  begin
    if SameText(level_code[g_vars.password_flag], g_sys.player_input.charseq) then
    begin
      Inc(g_vars.password_flag);
      g_sys.player_input.charseq := '';
      Exit;
    end;
    g_vars.password_flag := 0;
  end
  else if g_vars.password_flag = CODE_COUNT then
  begin
    for i := 0 to NUM_CHEATPARAMS - 1 do
      if SameText(cheat_params[i].code, g_sys.player_input.charseq) then
      begin
        g_vars.level_num := cheat_params[i].level;
        g_vars.expert_flag := cheat_params[i].expert;
        g_vars.password_flag := 0;
        Result := True;
        Exit;
      end;
  end;
end;

procedure do_code_screen;
begin
  if g_res.motif = nil then
    Exit;

  g_sys.player_input.charseq := '';
  g_sys.player_input.read_input := read_code;
  g_vars.password_flag := 0;

  video_copy_img(g_res.motif);
  motif_init(g_res.background, 10);
  g_sys.set_screen_palette(@motif_palette_data[0], 0, 16, 6);
  repeat
    update_screen_img(motif_data, 0);
    video_load_sprites;
    video_draw_string2(12 * ORIG_W + 2, 'ENTER CODE');
    video_draw_string2(12 * ORIG_W + 24, g_sys.player_input.charseq);
    g_sys.update_screen;
    wait_input(1);
    g_sys.render_clear_sprites;
    if g_sys.player_input.space or check_code then
      Break;
  until not ((g_vars.player_input.key_space = 0) or (not g_sys.player_input.quit));
  g_sys.player_input.read_input := read_alphabetic;
  g_vars.player_input.key_space := 0;
  g_sys.fade_out_palette;
  motif_done;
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
  data: uint8_pa;
  palette: packed array[0..767] of uint8_t;
  nblocks, bsize: Integer;
begin
  data := load_file('PRESENT.SQZ');
  if data <> nil then
  begin
    if g_uncompressed_size = 65536 + 768 then { demo version }
    begin
      g_sys.set_screen_palette(data, 0, 256, 6);
      update_screen_img(@data[768], 0);
      g_sys.fade_in_palette;
    end
    else
    begin
      nblocks := 16;
      bsize := $1030;
      memmove(@data[768], @data[bsize * nblocks], 93 * 320);
      g_sys.set_screen_palette(data, 0, 256, 6);
      update_screen_img(@data[768], 0);
      g_sys.fade_in_palette;
      memcpy(@palette[0], @data[0], 256 * 3);
      while fade_palettes(@present_palette_data[0], @palette[0]) and not g_sys.player_input.quit do
      begin
        g_sys.set_screen_palette(@palette[0], 0, 256, 6);
        update_screen_img(@data[768], 1);
        wait_input(100);
      end;
    end;
    g_sys.fade_out_palette;
    FreeMem(data);
  end;
end;

procedure do_demo_screen;
var
  data: uint8_pa;
begin
  data := load_file('JOYSTICK.SQZ');
  if data <> nil then
  begin
    video_copy_img(data);
    g_sys.set_screen_palette(@joystick_palette_data[0], 0, 16, 6);
    update_screen_img(g_res.background, 0);
    g_sys.fade_in_palette;
    FreeMem(data);
    wait_input(10000);
  end;
end;

procedure do_map;
const
  spr_pos: array[0..1] of array[0..9] of uint16_t = (
    (53, 63,  95, 115, 106,  81,  74, 146,  76,  48),
    (0, 80, 120, 152, 232, 328, 424, 528, 600, 600)
  );
var
  pal: uint8_t;
  spr: uint16_t;
  data: uint8_pa;
  dst_offset, src_offset, blank_offset: Integer;
  pos_x, pos_y: uint16_t;
  x, y: Integer;
  y_offs: uint16_t;
  pitch: uint16_t;
  window_w: uint16_t;
begin
  pal := 13;
  spr := 457;
  data := load_file('MAP.SQZ');
  if data <> nil then
  begin
    g_res.map := malloc(MAP_W * MAP_H);
    video_copy_map(data);
    video_clear;
    if g_res.map <> nil then
    begin
      pos_y := spr_pos[0][g_vars.level_num];
      pos_x := spr_pos[1][g_vars.level_num];
      g_sys.set_screen_palette(palettes_tbl[pal], 0, 16, 6);
      video_load_sprites;
      x := 0;
      while x < MAP_W + maxI(0, (GAME_SCREEN_W - MAP_W) div 2) do
      begin // 640*200*4bpp pic
        Inc(x);
        y_offs := (GAME_SCREEN_H - ORIG_H) div 2;
        pitch := minI(x, GAME_SCREEN_W);
        if x < GAME_SCREEN_W then
          window_w := 0
        else
          window_w := x - GAME_SCREEN_W;
        g_sys.render_set_sprites_clipping_rect(0, 0, GAME_SCREEN_W, GAME_SCREEN_H);
        g_sys.render_clear_sprites;
        video_draw_sprite(spr, GAME_SCREEN_W - x + pos_x, pos_y + y_offs, False);
        for y := 0 to MAP_H - 1 do
        begin
          dst_offset := (y_offs + y) * GAME_SCREEN_W + GAME_SCREEN_W - pitch;
          src_offset := y * MAP_W + window_w;
          blank_offset := dst_offset + MAP_W;
          memcpy(@g_res.vga[dst_offset], @g_res.map[src_offset], pitch);
          if x > MAP_W then
            memset(@g_res.vga[blank_offset], 0, x mod MAP_W);
        end;
        g_sys.copy_bitmap(g_res.vga, ORIG_W, ORIG_H);
        g_sys.update_screen;

        wait_input(1);

        if g_sys.player_input.quit or g_sys.player_input.space then
          Break;

        wait_input(10);
      end;
      g_sys.sleep(1000);
      g_sys.fade_out_palette;
      FreeMem(g_res.map);
    end;
    FreeMem(data);
  end;
end;

procedure do_castle_screen;
var
  data: uint8_pa;
begin
  data := load_file('CASTLE.SQZ');
  if data <> nil then
  begin
    g_sys.set_screen_palette(data, 0, 256, 6);
    update_screen_img(@data[768], 0);
    g_sys.fade_in_palette;
    FreeMem(data);
    wait_input(10000);
  end;
end;

procedure do_gameover_screen;
var
  data: uint8_pa;
begin
  data := load_file('GAMEOVER.SQZ');
  if data <> nil then
  begin
    video_copy_img(data);
    g_sys.set_screen_palette(@gameover_palette_data[0], 0, 16, 6);
    update_screen_img(g_res.background, 0);
    do_gameover_animation;
    g_sys.fade_out_palette;
    FreeMem(data);
  end;
end;

procedure do_menu2;
var
  data: uint8_pa;
begin
  data := load_file('MENU2.SQZ');
  if data <> nil then
  begin
    video_copy_img(data);
    video_copy_background;
    g_sys.set_screen_palette(@data[32000], 0, 16, 6);
    g_sys.copy_bitmap(g_res.vga, GAME_SCREEN_W, GAME_SCREEN_H);
    g_sys.fade_in_palette;
    do_demo_animation;
    g_sys.fade_out_palette;
    FreeMem(data);
  end;
end;

function do_menu: Integer;
var
  data: uint8_pa;
  start: LongWord;
begin
  Result := 0;
  data := load_file('MENU.SQZ');
  if data <> nil then
  begin
    g_sys.set_screen_palette(data, 0, 256, 6);
    update_screen_img(@data[768], 0);
    g_sys.fade_in_palette;
    FreeMem(data);
    start := g_sys.get_timestamp;
    while not g_sys.player_input.quit do
    begin
      update_input;
      if g_sys.player_input.digit1 or g_sys.player_input.space then
      begin
        g_sys.player_input.space := False;
        g_sys.fade_out_palette;
        Result := 1;
        Break;
      end;
      if g_sys.player_input.digit2 then// or (g_vars.player_input.key_down <> 0) then
      begin
        g_sys.fade_out_palette;
        Result := 2;
        Break;
      end;
      g_sys.sleep(30);
      if not g_res.dos_demo and (g_sys.get_timestamp - start >= 15 * 1000) then
      begin
        g_sys.fade_out_palette;
        Result := 3;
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
    do_photos_screen;
end;

procedure input_check_ctrl_alt_w;
begin
  if False then
  begin
    do_credits;
    wait_input(600);
  end;
end;

procedure do_theend_screen;
var
  data: uint8_pa;
begin
  data := load_file('THEEND.SQZ');
  if data <> nil then
  begin
    g_sys.set_screen_palette(data, 0, 256, 6);
    update_screen_img(@data[768], 0);
    g_sys.fade_in_palette;
    FreeMem(data);
    wait_input(10000);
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
  current := g_sys.get_timestamp;
  { 32-bit unsigned wrap-around, as in the C uint32_t arithmetic }
  prod := (current - g_vars.starttime) * LongWord(1193182);
  Result := (prod div $4000) div 1000;
end;

procedure random_reset;
begin
  g_vars.randomizer.a := 5;
  g_vars.randomizer.b := 34;
  g_vars.randomizer.c := 134;
  g_vars.randomizer.d := 58765;
end;

function random_get_number: uint8_t;
begin
  g_vars.randomizer.d := g_vars.randomizer.d + g_vars.randomizer.a;
  g_vars.randomizer.a := g_vars.randomizer.a + 3 + (g_vars.randomizer.d shr 8);

  g_vars.randomizer.b := g_vars.randomizer.b + g_vars.randomizer.c;
  g_vars.randomizer.b := g_vars.randomizer.b * 2;
  g_vars.randomizer.b := g_vars.randomizer.b + g_vars.randomizer.a;

  g_vars.randomizer.c := g_vars.randomizer.c xor g_vars.randomizer.a;
  g_vars.randomizer.c := g_vars.randomizer.c xor g_vars.randomizer.b;

  Result := g_vars.randomizer.b;
end;

function ror16(x: uint16_t; c: Integer): uint16_t;
begin
  Result := uint16_t(RSHIFT16(x, c) or (x shl (16 - c)));
end;

function random_get_number2: uint16_t;
var
  x: uint16_t;
begin
  x := uint16_t(g_vars.randomizer.e + $9248);
  g_vars.randomizer.e := ror16(x, 3);
  Result := g_vars.randomizer.e;
end;

function rol16(x: uint16_t; c: Integer): uint16_t;
begin
  Result := uint16_t((x shl c) or RSHIFT32(x, (16 - c)));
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
  level_num: uint8_t;
  rc: Integer;
begin
  video_init;
  video_convert_tiles(g_res.uniondat, g_res.unionlen);
  g_vars.level_num := uint8_t(g_options.start_level);
  g_vars.expert_flag := g_options.expert;
  do_programmed_in_1992_screen;
  if (not g_sys.player_input.space) and (not g_sys.player_input.quit) then
  begin
    do_titus_screen;
    play_music(3);
    do_present_screen;
  end
  else
    play_music(3);
  g_sys.render_set_sprites_clipping_rect(0, 0, TILEMAP_SCREEN_W, TILEMAP_SCREEN_H);
  g_vars.randomizer.e := $1234;
  g_vars.starttime := g_sys.get_timestamp;
  while not g_sys.player_input.quit do
  begin
    if True then
    begin
      g_vars.player_lifes := 2;
      g_vars.player_bonus_letters_mask := 0;
      g_vars.player_club_power := 20;
      g_vars.player_club_type := 0;
      if g_res.dos_demo then
      begin
        do_demo_screen;
      end;
      while True do
      begin
        rc := do_menu;
        if rc <= 1 then
          Break;
        if rc = 2 then
        begin
          do_code_screen;
          if (g_vars.level_num > 0) or (g_vars.expert_flag) then
            Break;
        end
        else
          do_menu2;
      end;
      if g_sys.player_input.quit then
      begin
        Break;
      end;
    end;
    if not ((g_vars.level_num <> 0) or g_vars.expert_flag) then
      do_motif_screen;
    repeat
      level_num := g_vars.level_num;
      if (g_vars.level_num >= 8) and (g_vars.level_num < 10) and not g_vars.expert_flag then { !g_vars.level_expert_flag }
      begin
        do_castle_screen;
        Break;
      end;
      if (g_vars.level_num < 10) and g_options.show_map then
        do_map;
      if g_sys.player_input.quit then
        Break;
      do_level;
      print_debug(DBG_GAME, 'previous level %d current %d', [level_num, g_vars.level_num]);
    until not ((not g_res.dos_demo) and (g_vars.level_num <> level_num));
  end;
end;

end.

