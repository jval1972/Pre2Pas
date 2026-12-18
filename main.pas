unit main;

interface

procedure Pre2main;

implementation

uses
  Windows,
  SysUtils,
  sys_sdl2,
  sys_win,
  io,
  detect,
  game,
  gamedefs,
  resources,
  sound,
  util;

procedure InitOptions;
begin
  g_options.cheats := 0;
  g_options.start_level := 0;
  g_options.start_xpos16 := -1;
  g_options.start_ypos16 := -1;
  g_options.screen_w := ORIG_W;
  g_options.screen_h := ORIG_H;
  g_options.dos_scrolling := False;
  g_options.jump_button := False;
  g_options.amiga_copper_bars := True;
  g_options.amiga_colors := True;
  g_options.amiga_status_bar := True;
  g_options.cga_colors := False;
  g_options.hybrid_color := False;
end;

procedure InitVars;
begin
  memset(@g_vars, 0, SizeOf(vars_t));
end;

procedure InitRes;
begin
  memset(@g_res, 0, SizeOf(resource_t));
end;

function confirm_quit: Boolean;
begin
  Result := False;
  if not g_sys.player_input.quit_request then
    Exit;

  if g_sys.player_input.quit_comfirmed then
    Result := True
  else if ShowMessageBox('Do you really want to quit?', S_GAME_NAME, MB_YESNO or MB_ICONQUESTION or MB_DEFBUTTON2) = ID_YES then
  begin
    Result := True;
    g_sys.player_input.quit_comfirmed := True;
  end
  else
    g_sys.player_input.quit_request := False;
end;

procedure InitSys;
begin
  g_sys.player_input.direction := 0;
  g_sys.player_input.quit_request := False;
  g_sys.player_input.quit_comfirmed := False;
  g_sys.player_input.space := False;
  g_sys.player_input.jump := False;
  g_sys.player_input.digit1 := False;
  g_sys.player_input.digit2 := False;
  g_sys.player_input.digit3 := False;
  g_sys.player_input.allowpause := True;
  g_sys.player_input.charseq := '';
  g_sys.player_input.read_input := read_alphabetic;
  g_sys.player_input.quit := confirm_quit;
  g_sys.init := sdl2_init;
  g_sys.done := sdl2_done;
  g_sys.set_screen_size := sdl2_set_screen_size;
  g_sys.set_screen_palette := sdl2_set_screen_palette;
  g_sys.set_palette_amiga := sdl2_set_palette_amiga;
  g_sys.set_copper_bars := sdl2_set_copper_bars;
  g_sys.set_palette_color := sdl2_set_palette_color;
  g_sys.fade_in_palette := sdl2_fade_in_palette;
  g_sys.fade_out_palette := sdl2_fade_out_palette;
  g_sys.copy_bitmap := sdl2_copy_bitmap;
  g_sys.update_screen := sdl2_update_screen;
  g_sys.shake_screen := sdl2_shake_screen;
  g_sys.transition_screen := sdl2_transition_screen;
  g_sys.process_events := sdl2_process_events;
  g_sys.sleep := sdl2_sleep;
  g_sys.get_timestamp := sdl2_get_timestamp;
  g_sys.start_audio := sdl2_start_audio;
  g_sys.stop_audio := sdl2_stop_audio;
  g_sys.lock_audio := sdl2_lock_audio;
  g_sys.unlock_audio := sdl2_unlock_audio;
  g_sys.sound_pause := sound_pause;
  g_sys.sound_resume := sound_resume;
  g_sys.render_load_sprites := render_load_sprites;
  g_sys.render_unload_sprites := render_unload_sprites;
  g_sys.render_add_sprite := render_add_sprite;
  g_sys.render_clear_sprites := render_clear_sprites;
  g_sys.render_set_sprites_clipping_rect := render_set_sprites_clipping_rect;
end;

procedure InitGame;
begin
  game_p2.name := S_GAME_NAME;
  game_p2.res_init := res_init;
  game_p2.res_done := res_done;
  game_p2.snd_init := sound_init;
  game_p2.snd_done := sound_done;
  game_p2.run := game_run;
end;

const
  DEFAULT_DATA_PATH = '.';
  DEFAULT_SCALE_FACTOR = 2;
  DEFAULT_SCALE_FILTER = 'nearest'; // nearest pixel sampling

  MSG_USAGE =
    'Usage: %s [OPTIONS]...'#13#10 +
    '  -datapath PATH   Path to data files (default ''.'')'#13#10 +
    '  -level NUM       Start at level NUM'#13#10 +
    '  -cheats MASK     Cheats mask'#13#10 +
    '  -startpos XxY    Start at position (X,Y)'#13#10 +
    '  -fullscreen      Enable fullscreen'#13#10 +
    '  -window          Disable fullscreen'#13#10 +
    '  -scale N         Graphics scaling factor (default 2)'#13#10 +
    '  -filter NAME     Graphics scaling filter (default ''nearest'')'#13#10 +
    '  -screensize WxH  Graphics screen size (default 320x200)'#13#10 +
    '  -cga             Enable CGA colors'#13#10 +
    '  -vga             Disable CGA colors'#13#10 +
    '  -dosscroll       Enable DOS style screen scrolling'#13#10 +
    '  -smoothscroll    Disable DOS style screen scrolling'#13#10 +
    '  -expert          Start in expert mode'#13#10 +
    '  -beginner        Start in beginner mode'#13#10 +
    '  -hybrid          Enable fuchsia color as in Hybrid crack'#13#10 +
    '  -nomap           Do not scroll map before each level'#13#10;


procedure Pre2main;
var
  data_path: string;
  scale_factor: Integer;
  scale_filter: string;
  cheats: Integer;
  fullscreen: Boolean;
  game: game_p;
begin
  data_path := get_p2_directory_local;
  if data_path = '' then
    data_path := get_p2_directory_steam;
  if data_path = '' then
    data_path := get_p2_directory_gog;
  if data_path = '' then
    data_path := DEFAULT_DATA_PATH;
  scale_factor := DEFAULT_SCALE_FACTOR;
  scale_filter := DEFAULT_SCALE_FILTER;
  fullscreen := False;
  InitOptions;
  InitVars;
  InitRes;
  InitSys;
  InitGame;

  if (ParamCount = 1) and DirectoryExists(ParamStr(1)) then
    data_path := ParamStr(1);

  if (CheckParam('-help') > 0) or (CheckParam('-h') > 0) or (CheckParam('/?') > 0) then
  begin
    print_info(MSG_USAGE, [ExtractFileName(ParamStr(0))]);
    Halt(1);
  end;

  CheckParamOpt('-datapath', data_path);
  CheckParamOpt('-level', g_options.start_level);
  CheckParamOpt('-debug', g_debug_mask);
  if CheckParamOpt('-cheats', cheats) > 0 then
    g_options.cheats := cheats;
  CheckParamOpt('-startpos', 'x', g_options.start_xpos16, g_options.start_ypos16);
  if CheckParam('-fullscreen') > 0 then
    fullscreen := True;
  if CheckParam('-window') > 0 then
    fullscreen := False;
  CheckParamOpt('-scale', scale_factor);
  CheckParamOpt('-filter', scale_filter);
  if CheckParamOpt('-screensize', 'x', g_options.screen_w, g_options.screen_h) > 0 then
  begin
    // align to tile 16x16
    g_options.screen_w := (g_options.screen_w + 15) and not 15;
    g_options.screen_h := (g_options.screen_h + 15) and not 15 + 40; // PANEL_H;
    // do not allow lower resolution than the original
    if g_options.screen_w < ORIG_W then
      g_options.screen_w := ORIG_W;
    if g_options.screen_h < ORIG_H then
      g_options.screen_h := ORIG_H;
  end;
  if CheckParam('-cga') > 0 then
    g_options.cga_colors := True;
  if CheckParam('-vga') > 0 then
    g_options.cga_colors := False;
  if CheckParam('-dosscroll') > 0 then
    g_options.dos_scrolling := True;
  if CheckParam('-smoothscroll') > 0 then
    g_options.dos_scrolling := False;
  if CheckParam('-expert') > 0 then
    g_options.expert := True;
  if CheckParam('-beginner') > 0 then
    g_options.expert := False;
  if CheckParam('-hybrid') > 0 then
    g_options.hybrid_color := True;
  g_options.show_map := CheckParam('-nomap') <= 0;

  game := @game_p2;

  g_sys.init;
  g_sys.set_screen_size(GAME_SCREEN_W, GAME_SCREEN_H, game.name, scale_factor, scale_filter, fullscreen);
  game.res_init(data_path, GAME_SCREEN_W * GAME_SCREEN_H);
  game.snd_init;
  game.run;
  game.snd_done;
  game.res_done;
  g_sys.done;
end;

end.
