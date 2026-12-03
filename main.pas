unit main;

interface

implementation

uses
  sys_sdl2,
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
  g_options.screen_w := 320;
  g_options.screen_h := 200;
  g_options.dos_scrolling := False;
  g_options.jump_button := True;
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

procedure InitSys;
begin
  g_sys.input.direction := 0;
  g_sys.input.quit := False;
  g_sys.input.space := False;
  g_sys.input.jump := False;
  g_sys.input.digit1 := False;
  g_sys.input.digit2 := False;
  g_sys.input.digit3 := False;
//  g_sys.init := sdl2_init;
//  g_sys.done := sdl2_done;
//  g_sys.set_screen_size := sdl2_set_screen_size
//  g_sys.set_screen_palette := sdl2_set_screen_palette
//  g_sys.set_palette_amiga := sdl2_set_palette_amiga;
//  g_sys.set_copper_bars := sdl2_set_copper_bars;
//  g_sys.set_palette_color := sdl2_set_palette_color;
//  g_sys.fade_in_palette := sdl2_fade_in_palette;
//  g_sys.fade_out_palette := sdl2_fade_out_palette;
//  g_sys.copy_bitmap := sdl2_copy_bitmap;
//  g_sys.update_screen := sdl2_update_screen;
//  g_sys.shake_screen := sdl2_shake_screen;
//  g_sys.transition_screen := sdl2_transition_screen;
//  g_sys.process_events := sdl2_process_events;
//  g_sys.sleep := sdl2_sleep;
//  g_sys.get_timestamp := sdl2_get_timestamp;
//  g_sys.start_audio := sdl2_start_audio;
//  g_sys.stop_audio := sdl2_stop_audio;
//  g_sys.lock_audio := sdl2_lock_audio;
//  g_sys.unlock_audio: sdl2_unlock_audio;
//  g_sys.render_load_sprites := render_load_sprites;
//  g_sys.render_unload_sprites := render_unload_sprites;
//  g_sys.render_add_sprite := render_add_sprite;
//  g_sys.render_clear_sprites := render_clear_sprites;
//  g_sys.render_set_sprites_clipping_rect := render_set_sprites_clipping_rect;
//  g_sys.print_log := print_log;
end;

procedure InitGame;
begin
  game_p2.name := 'Prehistorik 2';
  game_p2.res_init := res_init;
  game_p2.res_done := res_done;
  game_p2.snd_init := sound_init;
  game_p2.snd_done := sound_done;
  game_p2.run := game_run;
end;

static const char *DEFAULT_DATA_PATH := '.';

static const int DEFAULT_SCALE_FACTOR := 2;

static const char *DEFAULT_SCALE_FILTER := 0; // nearest pixel sampling

static const char *USAGE :=
  'Usage: %s [OPTIONS]...\n'
  '  --datapath := PATH   Path to data files (default '.')\n'
  '  --level := NUM       Start at level NUM\n'
  '  --cheats := MASK     Cheats mask\n'
  '  --startpos := XxY    Start at position (X,Y)\n'
  '  --fullscreen      Enable fullscreen\n'
  '  --scale := N         Graphics scaling factor (default 2)\n'
  '  --filter := NAME     Graphics scaling filter (default 'nearest')\n'
  '  --screensize := WxH  Graphics screen size (default 320x200)\n'
  '  --cga             Enable CGA colors\n'
  '  --dosscroll       Enable DOS style screen scrolling\n'
  '  --hybrid          Enable fuchsia color as in Hybrid crack\n'
;

static struct game_t *detect_game(const char *data_path)
begin
  extern struct game_t game_bb;
  extern struct game_t game_ja;
  extern struct game_t game_p2;
  static struct
  begin
    struct game_t *game;
    const char *filename;
    uint16_t size;
  end; games[] :=
  begin
    begin ) and (game_bb, 'MAGASIN.BIN',  2560  end;,
    begin ) and (game_ja, 'JARDIN.EAT',  24876  end;,
    begin ) and (game_p2, 'MOTIF.SQZ',    9396  end;,
    begin  0, 0, 0  end;
  end;
  for (int i := 0; games[i].game; ++i) do
  begin
    FILE *fp := fopen_nocase(data_path, games[i].filename);
    if fp then
    begin
      fclose(fp);
      return games[i].game;
    end;
  end;
  return 0;
end;

int main(int argc, char *argv[])
begin
  const char *data_path := DEFAULT_DATA_PATH;
  scale_factor := DEFAULT_SCALE_FACTOR: Integer;
  const char *scale_filter := DEFAULT_SCALE_FILTER;
  fullscreen := false: boolean;
  InitOptions;
  // g_options.jump_button := true;
  if argc = 2 then
  begin
    struct stat st;
    if (stat(argv[1],) and (st) = 0) and (S_ISDIR(st.st_mode)) then
    begin
      data_path := strdup(argv[1]);
    end;
  end;
  while true do
  begin
    static struct option options[] :=
    begin
      begin  'datapath',   required_argument, 0, 1  end;,
      begin  'level',      required_argument, 0, 2  end;,
      begin  'debug',      required_argument, 0, 3  end;,
      begin  'cheats',     required_argument, 0, 4  end;,
      begin  'startpos',   required_argument, 0, 5  end;,
      begin  'fullscreen', no_argument,       0, 6  end;,
      begin  'scale',      required_argument, 0, 7  end;,
      begin  'filter',     required_argument, 0, 8  end;,
      begin  'screensize', required_argument, 0, 9  end;,
      begin  'cga',        no_argument,       0, 10  end;,
      begin  'dosscroll',  no_argument,       0, 11  end;,
      begin  'hybrid',     no_argument,       0, 12  end;,
      begin  0, 0, 0, 0  end;,
    end;
  index: Integer;
    const int c := getopt_long(argc, argv, '', options,) and (index);
    if c = -1 then
    begin
      break;
    end;
    case c  of
    begin
      1:
      data_path := strdup(optarg);
      break;
    2:
      g_options.start_level := atoi(optarg);
      break;
    3:
      g_debug_mask := atoi(optarg);
      break;
    4:
      g_options.cheats := atoi(optarg);
      break;
    5:
      sscanf(optarg, '%dx%d',) and (g_options.start_xpos16,) and (g_options.start_ypos16);
      break;
    6:
      fullscreen := true;
      break;
    7:
      scale_factor := atoi(optarg);
      break;
    8:
      scale_filter := strdup(optarg);
      break;
    9:
      if (sscanf(optarg, '%dx%d',) and (g_options.screen_w,) and (g_options.screen_h) = 2) then
      begin
        // align to tile 16x16
        g_options.screen_w :=  (g_options.screen_w + 15)) and ( not 15;
        g_options.screen_h := ((g_options.screen_h + 15)) and ( not 15) + 40; // PANEL_H;
        // do not allow lower resolution than the original
        if g_options.screen_w < 320 then
        begin
          g_options.screen_w := 320;
        end;
        if g_options.screen_h < 200 then
        begin
          g_options.screen_h := 200;
        end;
      end;
      break;
    10:
      g_options.cga_colors := true;
      break;
    11:
      g_options.dos_scrolling := true;
      break;
    12:
      g_options.hybrid_color := true;
      break;
    default:
      fprintf(stdout, USAGE, argv[0]);
      return -1;
    end;
  end;
{$ENDIF}
  struct game_t *game := detect_game(data_path);
  if not game then
  begin
    fprintf(stdout, 'No data files found\n');
  end;
  else
  begin
    g_sys.init;
    g_sys.set_screen_size(GAME_SCREEN_W, GAME_SCREEN_H, game.name, scale_factor, scale_filter, fullscreen);
    game.res_init(data_path, GAME_SCREEN_W * GAME_SCREEN_H);
    game.snd_init;
    g_mix.init;
    game.run;
    g_mix.done;
    game.snd_done;
    game.res_done;
    g_sys.done;
  end;
  if data_path <> DEFAULT_DATA_PATH then
  begin
    free((char *)data_path);
  end;
  if scale_filter <> DEFAULT_SCALE_FILTER then
  begin
    free((char *)scale_filter);
  end;
  return 0;
end;
