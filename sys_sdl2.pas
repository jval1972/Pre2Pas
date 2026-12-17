unit sys_sdl2;

interface

uses
  basetypes,
  sdl2,
  sdl2_arrays,
  sys_h;

const
  COPPER_BARS_H = 80;
  MAX_SPRITES = 256;
  FADE_STEPS = 16;

type
  spritesheet_t = packed record
    count: Integer;
    r: PSDL_RectArray;
    surface: PSDL_Surface;
    texture: PSDL_Texture;
  end;
  spritesheet_p = ^spritesheet_t;

var
  _spritesheets: packed array[0..RENDER_SPR_COUNT - 1] of spritesheet_t;

type
  sprite_t = packed record
    sheet: Integer;
    num: Integer;
    x, y: Integer;
    xflip: Boolean;
  end;
  sprite_p = ^sprite_t;

var
  _sprites: array[0..MAX_SPRITES - 1] of sprite_t;

var
  _sprites_count: Integer;
  _sprites_cliprect: TSDL_Rect;

  _screen_w, _screen_h: Integer;
  _shake_dx, _shake_dy: Integer;
  _window: PSDL_Window;
  _renderer: PSDL_Renderer;
  _texture: PSDL_Texture;
  _fmt: PSDL_PixelFormat;
  _palette: PSDL_Palette;
  _screen_palette: array[0..255] of uint32_t; // [0..256 - 1]
  _screen_buffer: uint32_pa;
  _copper_color_key: Integer;
  _copper_palette: array[0..COPPER_BARS_H - 1] of uint32_t;

  _controller: PSDL_GameController;
  _joystick: PSDL_Joystick;

procedure sdl2_init;

procedure sdl2_done;

function sdl2_get_window_handle: THandle;

procedure sdl2_set_screen_size(w, h: Integer; const caption: string; scale: Integer; const filter: string; fullscreen: Boolean);

procedure sdl2_set_palette_amiga(const colors: uint16_pa; offset: Integer);

procedure sdl2_set_copper_bars(const data: uint16_pa);

procedure sdl2_set_screen_palette(const colors: uint8_pa; offset, count, depth: Integer);

procedure sdl2_set_palette_color(i: Integer; const colors: uint8_pa);

procedure sdl2_fade_in_palette;

procedure sdl2_fade_out_palette;

procedure sdl2_transition_screen(ttype: sys_transition_e; open: Boolean);

procedure sdl2_copy_bitmap(const p: uint8_pa; w, h: Integer);

procedure sdl2_update_screen;

procedure sdl2_shake_screen(dx, dy: Integer);

procedure sdl2_process_events;

procedure sdl2_sleep(duration: Integer);

function sdl2_get_timestamp: uint32_t;

function sdl2_takescreenshot: Boolean;

procedure sdl2_start_audio(callback: sys_audio_cb_proc; param: Pointer);

procedure sdl2_stop_audio;

procedure sdl2_lock_audio;

procedure sdl2_unlock_audio;

procedure render_load_sprites(spr_type: Integer; count: Integer; const r: sys_rect_pa;
  const data: uint8_pa; w: Integer; h: Integer; color_key: uint8_t; update_pal: Boolean);

procedure render_unload_sprites(spr_type: Integer);

procedure render_add_sprite(spr_type: Integer; frame: Integer; x: Integer; y: Integer; xflip: Boolean);

procedure render_clear_sprites;

procedure render_set_sprites_clipping_rect(x: Integer; y: Integer; w: Integer; h: Integer);

implementation

uses
  util,
  io,
  game,
  gamedefs,
  screenshot;

procedure sdl2_init;
var
  i, cnt: Integer;
begin
  SDL_Init(SDL_INIT_VIDEO or SDL_INIT_AUDIO or SDL_INIT_JOYSTICK or SDL_INIT_GAMECONTROLLER);
  SDL_ShowCursor(SDL_DISABLE);
  _screen_w := 0;
  _screen_h := 0;
  memset(@_screen_palette[0], 0, SizeOf(_screen_palette));
  _palette := SDL_AllocPalette(256);
  _screen_buffer := nil;
  _copper_color_key := -1;
  SDL_GameControllerAddMappingsFromFile('gamecontrollerdb.txt');
  _controller := nil;
  cnt := SDL_NumJoysticks;
  if cnt > 0 then
  begin
    for i := 0 to cnt - 1 do
    begin
      if SDL_IsGameController(i) then
      begin
        _controller := SDL_GameControllerOpen(i);
        if _controller <> nil then
        begin
          print_info('Using controller ''%s''', [SDL_GameControllerName(_controller)]);
          Break;
        end;
      end;
    end;
    if _controller = nil then
    begin
      _joystick := SDL_JoystickOpen(0);
      if _joystick <> nil then
        print_info('Using joystick ''%s''', [SDL_JoystickName(_joystick)]);
    end;
  end;
end;

procedure sdl2_done;
begin
  if _fmt <> nil then
  begin
    SDL_FreeFormat(_fmt);
    _fmt := nil;
  end;
  if _palette <> nil then
  begin
    SDL_FreePalette(_palette);
    _palette := nil;
  end;
  if _texture <> nil then
  begin
    SDL_DestroyTexture(_texture);
    _texture := nil;
  end;
  if _renderer <> nil then
  begin
    SDL_DestroyRenderer(_renderer);
    _renderer := nil ;
  end;
  if _window <> nil then
  begin
    SDL_DestroyWindow(_window);
    _window := nil;
  end;
  FreeMem(_screen_buffer);
  if _controller <> nil then
  begin
    SDL_GameControllerClose(_controller);
    _controller := nil;
  end;
  if _joystick <> nil then
  begin
    SDL_JoystickClose(_joystick);
    _joystick := nil;
  end;
  SDL_Quit;
end;

function sdl2_get_window_handle: THandle;
var
  sysinf: TSDL_SysWMinfo;
begin
  SDL_VERSION(sysinf.version);
  SDL_GetWindowWMInfo(_window, @sysinf);
  Result := sysinf.win.window;
end;

procedure sdl2_set_screen_size(w, h: Integer; const caption: string; scale: Integer; const filter: string; fullscreen: Boolean);
var
  window_w, window_h, flags: Integer;
  pfmt: uint32_t;
begin
  assert((_screen_w = 0) and (_screen_h = 0)); // abort if called more than once
  _screen_w := w;
  _screen_h := h;
  if (filter = '') or (filter = 'nearest') then
    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, '0')
  else if filter = 'linear' then
    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, '1')
  else
    print_warning('Unhandled filter ''%s''', [filter]);
  window_w := w * scale;
  window_h := h * scale;
  if fullscreen then
    flags := SDL_WINDOW_FULLSCREEN_DESKTOP
  else
    flags := SDL_WINDOW_RESIZABLE;
  _window := SDL_CreateWindow(PChar(caption), SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, window_w, window_h, flags);
  _renderer := SDL_CreateRenderer(_window, -1, 0);
  SDL_RenderSetLogicalSize(_renderer, w, h);
  print_debug(DBG_SYSTEM, 'set_screen_size %d,%d', [_screen_w, _screen_h]);
  _screen_buffer := calloc(_screen_w * _screen_h, SizeOf(uint32_t));
  if _screen_buffer = nil then
    print_error('Failed to allocate screen buffer', []);
  pfmt := SDL_PIXELFORMAT_RGB888;
  _texture := SDL_CreateTexture(_renderer, pfmt, SDL_TEXTUREACCESS_STREAMING, _screen_w, _screen_h);
  _fmt := SDL_AllocFormat(pfmt);
  _sprites_cliprect.x := 0;
  _sprites_cliprect.y := 0;
  _sprites_cliprect.w := w;
  _sprites_cliprect.h := h;
end;

function convert_amiga_color(color: uint16_t): uint32_t; // static
var
  r, g, b: uint8_t;
begin
  r := (color shr 8) and 15;
  r := r or (r shl 4);
  g := (color shr 4) and 15;
  g := g or (g shl 4);
  b := color and 15;
  b := b or (b shl 4);
  Result := SDL_MapRGB(_fmt, r, g, b);
end;

procedure set_amiga_color(color: uint16_t; p: PSDL_Color);
var
  r, g, b: uint8_t;
begin
  r := (color shr 8) and 15;
  p.r := (r shl 4) or r;
  g := (color shr 4) and 15;
  p.g := (g shl 4) or g;
  b :=  color and 15;
  p.b := (b shl 4) or b;
end;

procedure sdl2_set_palette_amiga(const colors: uint16_pa; offset: Integer);
var
  palette_colors: PSDL_ColorArray;
  i: Integer;
begin
   palette_colors := @_palette.colors^;
   palette_colors := @palette_colors[offset];
  for i := 0 to 15 do {16 - 1}
  begin
    _screen_palette[offset + i] := convert_amiga_color(colors[i]);
    set_amiga_color(colors[i], @palette_colors[i]);
  end;
end;

procedure sdl2_set_copper_bars(const data: uint16_pa);
var
  src: uint16_pa;
  dst: uint16_p;
  i, j: Integer;
begin
  if data = nil then
    _copper_color_key := -1
  else
  begin
    _copper_color_key := (data[0] - $180) div 2;
    src := @data[1];
    dst := @_copper_palette[0];
    for i := 0 to (COPPER_BARS_H div 5) - 1 do
    begin
      j := i + 1;
      dst^ := convert_amiga_color(src[j]); Inc(dst);
      dst^ := convert_amiga_color(src[i]); Inc(dst);
      dst^ := convert_amiga_color(src[j]); Inc(dst);
      dst^ := convert_amiga_color(src[i]); Inc(dst);
      dst^ := convert_amiga_color(src[j]); Inc(dst);
    end;
  end;
end;

procedure sdl2_set_screen_palette(const colors: uint8_pa; offset, count, depth: Integer);
var
  palette_colors: PSDL_ColorArray;
  i, j, shift: Integer;
  r, g, b: Integer;
  sheet: spritesheet_p;
begin
  palette_colors := @_palette.colors^;
  palette_colors := @palette_colors[offset];
  shift := 8 - depth;
  j := 0;
  for i := 0 to count - 1 do
  begin
    r := colors[j];
    g := colors[j + 1];
    b := colors[j + 2];
    Inc(j, 3);
    if depth <> 8 then
    begin
      r := (r shl shift) or (r shr (depth - shift));
      g := (g shl shift) or (g shr (depth - shift));
      b := (b shl shift) or (b shr (depth - shift));
    end;
    _screen_palette[offset + i] := SDL_MapRGB(_fmt, r, g, b);
    palette_colors[i].r := r;
    palette_colors[i].g := g;
    palette_colors[i].b := b;
  end;
  for i := 0 to RENDER_SPR_COUNT - 1 do 
  begin
    sheet := @_spritesheets[i];
    if sheet.surface <> nil then
    begin
      SDL_DestroyTexture(sheet.texture);
      sheet.texture := SDL_CreateTextureFromSurface(_renderer, sheet.surface);
    end;
  end;
end;

procedure sdl2_set_palette_color(i: Integer; const colors: uint8_pa);
var
  r, g, b: Integer;
begin
  r := colors[0];
  r := (r shl 2) or (r shr 4);
  g := colors[1];
  g := (g shl 2) or (g shr 4);
  b := colors[2];
  b := (b shl 2) or (b shr 4);
  _screen_palette[i] := SDL_MapRGB(_fmt, r, g, b);
end;

procedure fade_palette_helper(inp: Integer);
var
  alpha: Integer;
  r: TSDL_Rect;
  i: Integer;
begin
  SDL_SetRenderDrawBlendMode(_renderer, SDL_BLENDMODE_BLEND);
  r.x := 0;
  r.y := 0;
  SDL_GetRendererOutputSize(_renderer, @r.w, @r.h);
  for i := 0 to FADE_STEPS do
  begin
    alpha := (255 * i) div FADE_STEPS;
    if inp <> 0 then
      alpha := 255 - alpha;
    SDL_SetRenderDrawColor(_renderer, 0, 0, 0, alpha);
    SDL_RenderClear(_renderer);
    SDL_RenderCopy(_renderer, _texture, nil, nil);
    SDL_RenderFillRect(_renderer, @r);
    SDL_RenderPresent(_renderer);
    SDL_Delay(30);
  end;
end;

procedure sdl2_fade_in_palette;
begin
  if not g_sys.player_input.quit then
    fade_palette_helper(1);
end;

procedure sdl2_fade_out_palette;
begin
  if not g_sys.player_input.quit then
    fade_palette_helper(0);
end;

procedure sdl2_transition_screen(ttype: sys_transition_e; open: Boolean);
var
  step_w, step_h: Integer;
  r: TSDL_Rect;
begin
  step_w := _screen_w div FADE_STEPS;
  step_h := _screen_h div FADE_STEPS;
  r.x := 0;
  r.w := 0;
  r.y := 0;
  if ttype = TRANSITION_CURTAIN then
    r.h := _screen_h
  else
    r.h := 0;

  repeat
    r.x := (_screen_w - r.w) div 2;
    if r.x < 0 then
      r.x := 0;
    r.w := r.w + step_w;
    if r.x + r.w > _screen_w then
      r.w := _screen_w - r.x;
    if ttype = TRANSITION_SQUARE then
    begin
      r.y := (_screen_h - r.h) div 2;
      if r.y < 0 then
        r.y := 0;
      r.h := r.h + step_h;
      if r.y + r.h > _screen_h then
        r.h := _screen_h - r.y;
    end;
    SDL_RenderClear(_renderer);
    SDL_RenderCopy(_renderer, _texture, @r, @r);
    SDL_RenderPresent(_renderer);
    SDL_Delay(30);
  until not ((r.x > 0) and ((ttype = TRANSITION_CURTAIN) or (r.y > 0)));
end;

procedure sdl2_copy_bitmap(const p: uint8_pa; w, h: Integer);
var
  color, i, j, k: Integer;
  line_color: uint32_t;
  offset_x, offset_y: Integer;
  p1: uint8_pa;
begin
  if (w <> _screen_w) or (h <> _screen_h) then
  begin
    memset(_screen_buffer, 0, _screen_w * _screen_h * SizeOf(uint32_t));
    offset_x := (_screen_w - w) div 2;
    offset_y := (_screen_h - h) div 2;
    k := 0;
    for j := 0 to h - 1 do
      for i := 0 to w - 1 do
      begin
        _screen_buffer[(offset_y + j) * _screen_w + (offset_x + i)] := _screen_palette[p[k]];
        Inc(k);
      end;
  end
  else if _copper_color_key <> -1 then
  begin
    p1 := p;
    for j := 0 to _screen_h - 1 do
    begin
      color := (j * 200 div _screen_h) div 2;
      if color < COPPER_BARS_H then
      begin
        line_color := _copper_palette[color];
        for i := 0 to _screen_w - 1 do
          if p1[i] = _copper_color_key then
            _screen_buffer[j * _screen_w + i] := line_color
          else
            _screen_buffer[j * _screen_w + i] := _screen_palette[p1[i]];
      end
      else
      begin
        for i := 0 to _screen_w - 1 do
          _screen_buffer[j * _screen_w + i] := _screen_palette[p1[i]];
      end;
      p1 := @p1[_screen_w];
    end;
  end
  else
  begin
    for i := 0 to _screen_w * _screen_h - 1 do
      _screen_buffer[i] := _screen_palette[p[i]];
  end;
  SDL_UpdateTexture(_texture, nil, _screen_buffer, _screen_w * SizeOf(uint32_t));
end;

procedure sdl2_update_screen;
var
  r: TSDL_Rect;
  i: Integer;
  spr: sprite_p;
  sheet: spritesheet_p;
begin
  r.x := _shake_dx;
  r.y := _shake_dy;
  r.w := _screen_w;
  r.h := _screen_h;
  SDL_RenderClear(_renderer);
  SDL_RenderCopy(_renderer, _texture, nil, @r);

  // sprites
  SDL_RenderSetClipRect(_renderer, @_sprites_cliprect);
  for i := 0 to _sprites_count - 1 do
  begin
    spr := @_sprites[i];
    sheet := @_spritesheets[spr.sheet];
    if spr.num >= sheet.count then
      Continue;
    r.x := spr.x + _shake_dx;
    r.y := spr.y + _shake_dy;
    r.w := sheet.r[spr.num].w;
    r.h := sheet.r[spr.num].h;
    if not spr.xflip then
      SDL_RenderCopy(_renderer, sheet.texture, @sheet.r[spr.num], @r)
    else
      SDL_RenderCopyEx(_renderer, sheet.texture, @sheet.r[spr.num], @r, 0.0, nil, SDL_FLIP_HORIZONTAL);
  end;
  SDL_RenderSetClipRect(_renderer, nil);

  SDL_RenderPresent(_renderer);
  if doscreenshot then
    sdl2_takescreenshot;
end;

procedure sdl2_shake_screen(dx, dy: Integer);
begin
  _shake_dx := dx;
  _shake_dy := dy;
end;

procedure handle_keyevent(keysym: Integer; keydown: Boolean; player_input: player_input_p; paused: PBoolean);
begin
  case keysym of
  SDLK_LEFT:
    if keydown then
      player_input.direction := player_input.direction or INPUT_DIRECTION_LEFT
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_LEFT;
  SDLK_RIGHT:
    if keydown then
      player_input.direction := player_input.direction or INPUT_DIRECTION_RIGHT
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_RIGHT;
  SDLK_UP:
    if keydown then
      player_input.direction := player_input.direction or INPUT_DIRECTION_UP
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_UP;
  SDLK_DOWN:
    if keydown then
      player_input.direction := player_input.direction or INPUT_DIRECTION_DOWN
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_DOWN;
  SDLK_RETURN,
  SDLK_SPACE:
    player_input.space := keydown;
  SDLK_LSHIFT,
  SDLK_RSHIFT:
    player_input.jump := keydown;
  SDLK_ESCAPE:
    if keydown then
      g_sys.player_input.quit_request := True;
  SDLK_0:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '0');
    end;
  SDLK_1:
    begin
      player_input.digit1 := keydown;
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '1');
    end;
  SDLK_2:
    begin
      player_input.digit2 := keydown;
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '2');
    end;
  SDLK_3:
    begin
      player_input.digit3 := keydown;
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '3');
    end;
  SDLK_4:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '4');
    end;
  SDLK_5:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '5');
    end;
  SDLK_6:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '6');
    end;
  SDLK_7:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '7');
    end;
  SDLK_8:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '8');
    end;
  SDLK_9:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, '9');
    end;
  SDLK_a:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'A');
    end;
  SDLK_b:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'B');
    end;
  SDLK_c:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'C');
    end;
  SDLK_d:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'D');
    end;
  SDLK_e:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'E');
    end;
  SDLK_f:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'F');
    end;
  SDLK_g:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'G');
    end;
  SDLK_h:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'H');
    end;
  SDLK_i:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'I');
    end;
  SDLK_j:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'J');
    end;
  SDLK_k:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'k');
    end;
  SDLK_l:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'L');
    end;
  SDLK_m:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'M');
    end;
  SDLK_n:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'N');
    end;
  SDLK_o:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'O');
    end;
  SDLK_p:
    begin
      if not keydown and g_sys.player_input.allowpause then
      begin
        paused^ :=  not paused^;
        if paused^ then
          g_sys.sound_pause
        else
          g_sys.sound_resume;
      end;
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'P');
    end;
  SDLK_q:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'Q');
    end;
  SDLK_r:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'R');
    end;
  SDLK_s:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'S');
    end;
  SDLK_t:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'T');
    end;
  SDLK_u:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'U');
    end;
  SDLK_v:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'V');
    end;
  SDLK_w:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'W');
    end;
  SDLK_x:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'X');
    end;
  SDLK_y:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'y');
    end;
  SDLK_z:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, 'z');
    end;
  SDLK_BACKSPACE:
    begin
      if keydown then
        g_sys.player_input.read_input(g_sys.player_input.charseq, #8);
    end;
  SDLK_PRINTSCREEN:
    doscreenshot := True;
  end;
end;

procedure handle_controlleraxis(axis: Integer; value: Integer; player_input: player_input_p);
const
  THRESHOLD = 3200;
begin
  case axis of
  SDL_CONTROLLER_AXIS_LEFTX,
  SDL_CONTROLLER_AXIS_RIGHTX:
    begin
      if value < -THRESHOLD then
        player_input.direction := player_input.direction or INPUT_DIRECTION_LEFT
      else
        player_input.direction := player_input.direction and not INPUT_DIRECTION_LEFT;
      if value > THRESHOLD then
        player_input.direction := player_input.direction or INPUT_DIRECTION_RIGHT
      else
        player_input.direction := player_input.direction and not INPUT_DIRECTION_RIGHT;
    end;
  SDL_CONTROLLER_AXIS_LEFTY,
  SDL_CONTROLLER_AXIS_RIGHTY:
    begin
      if value < -THRESHOLD then
        player_input.direction := player_input.direction or INPUT_DIRECTION_UP
      else
        player_input.direction := player_input.direction and not INPUT_DIRECTION_UP;
      if value > THRESHOLD then
        player_input.direction := player_input.direction or INPUT_DIRECTION_DOWN
      else
        player_input.direction := player_input.direction and not INPUT_DIRECTION_DOWN;
    end;
  end;
end;

procedure handle_controllerbutton(button: Integer; pressed: Boolean; player_input: player_input_p; paused: PBoolean); (*struct*)
begin
  case button of
  SDL_CONTROLLER_BUTTON_A:
    player_input.space := pressed;
  SDL_CONTROLLER_BUTTON_B:
    player_input.jump := pressed;
  SDL_CONTROLLER_BUTTON_START:
    if not pressed then
      paused^ :=  not paused^;
  SDL_CONTROLLER_BUTTON_DPAD_UP:
    if pressed then
      player_input.direction := player_input.direction or INPUT_DIRECTION_UP
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_UP;
  SDL_CONTROLLER_BUTTON_DPAD_DOWN:
    if pressed then
      player_input.direction := player_input.direction or INPUT_DIRECTION_DOWN
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_DOWN;
  SDL_CONTROLLER_BUTTON_DPAD_LEFT:
    if pressed then
      player_input.direction := player_input.direction or INPUT_DIRECTION_LEFT
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_LEFT;
  SDL_CONTROLLER_BUTTON_DPAD_RIGHT:
    if pressed then
      player_input.direction := player_input.direction or INPUT_DIRECTION_RIGHT
    else
      player_input.direction := player_input.direction and not INPUT_DIRECTION_RIGHT;
  end;
end;

procedure handle_joystickhatmotion(value: Integer; player_input: player_input_p);
begin
  player_input.direction := 0;
  if value and SDL_HAT_UP <> 0 then
    player_input.direction := player_input.direction or INPUT_DIRECTION_UP;
  if value and SDL_HAT_DOWN <> 0 then
    player_input.direction := player_input.direction or INPUT_DIRECTION_DOWN;
  if value and SDL_HAT_LEFT <> 0 then
    player_input.direction := player_input.direction or INPUT_DIRECTION_LEFT;
  if value and SDL_HAT_RIGHT <> 0 then
    player_input.direction := player_input.direction or INPUT_DIRECTION_RIGHT;
end;

procedure handle_joystickaxismotion(axis: Integer; value: Integer; player_input: player_input_p);
const
  THRESHOLD = 3200;
begin
  if axis = 0 then
  begin
    player_input.direction := player_input.direction and not (INPUT_DIRECTION_RIGHT or INPUT_DIRECTION_LEFT);
    if value > THRESHOLD then
      player_input.direction := player_input.direction or INPUT_DIRECTION_RIGHT
    else if value < -THRESHOLD then
      player_input.direction := player_input.direction or INPUT_DIRECTION_LEFT;
  end
  else if axis = 1 then
  begin
    player_input.direction := player_input.direction and not (INPUT_DIRECTION_UP or INPUT_DIRECTION_DOWN);
    if value > THRESHOLD then
      player_input.direction := player_input.direction or INPUT_DIRECTION_DOWN
    else if value < -THRESHOLD then
      player_input.direction := player_input.direction or INPUT_DIRECTION_UP;
  end;
end;

procedure handle_joystickbutton(button: Integer; pressed: Integer; player_input: player_input_p);
begin
  if button = 0 then
    player_input.space := pressed <> 0
  else if button = 1 then
    player_input.jump := pressed <> 0;
end;

function handle_event(const ev: PSDL_Event; paused: PBoolean): Integer; // static
begin
  case ev.type_ of
  SDL_QUITEV:
    g_sys.player_input.quit_request := True;
  SDL_WINDOWEVENT:
    case ev.window.event of
    SDL_WINDOWEVENT_FOCUS_GAINED,
    SDL_WINDOWEVENT_FOCUS_LOST:
      begin
        if g_sys.player_input.allowpause then
        begin
          paused^ := (ev.window.event = SDL_WINDOWEVENT_FOCUS_LOST);
          if paused^ then
            g_sys.sound_pause
          else
            g_sys.sound_resume;
        end;
      end;
    end;
  SDL_KEYUP:
    handle_keyevent(ev.key.keysym.sym, False, @g_sys.player_input, paused);
  SDL_KEYDOWN:
    handle_keyevent(ev.key.keysym.sym, True, @g_sys.player_input, paused);
  SDL_CONTROLLERDEVICEADDED:
    if _controller = nil then
    begin
      _controller := SDL_GameControllerOpen(ev.cdevice.which);
      if _controller <> nil then
        print_info('Using controller ''%s''', [SDL_GameControllerName(_controller)]);
    end;
  SDL_CONTROLLERDEVICEREMOVED:
    if _controller = SDL_GameControllerFromInstanceID(ev.cdevice.which) then
    begin
      print_info('Removed controller ''%s''', [SDL_GameControllerName(_controller)]);
      SDL_GameControllerClose(_controller);
      _controller := nil;
    end;
  SDL_CONTROLLERBUTTONUP:
    if _controller <> nil then
      handle_controllerbutton(ev.cbutton.button, False, @g_sys.player_input, paused);
  SDL_CONTROLLERBUTTONDOWN:
    if _controller <> nil then
      handle_controllerbutton(ev.cbutton.button, True, @g_sys.player_input, paused);
  SDL_CONTROLLERAXISMOTION:
    if _controller <> nil then
      handle_controlleraxis(ev.caxis.axis, ev.caxis.value, @g_sys.player_input);
  SDL_JOYHATMOTION:
    if _joystick <> nil then
      handle_joystickhatmotion(ev.jhat.value, @g_sys.player_input);
  SDL_JOYAXISMOTION:
    if _joystick <> nil then
      handle_joystickaxismotion(ev.jaxis.axis, ev.jaxis.value, @g_sys.player_input);
  SDL_JOYBUTTONUP:
    if _joystick <> nil then
      handle_joystickbutton(ev.jbutton.button, 0, @g_sys.player_input);
  SDL_JOYBUTTONDOWN:
    if _joystick <> nil then
      handle_joystickbutton(ev.jbutton.button, 1, @g_sys.player_input);
  else
    Result := -1;
    Exit;
  end;
  Result := 0;
end;

procedure sdl2_process_events;
var
  paused, prev: Boolean;
  ev: TSDL_Event;
begin
  paused := False;
  while True do
  begin
    while SDL_PollEvent(@ev) <> 0 do
    begin
      prev := paused;
      handle_event(@ev, @paused);
      if g_sys.player_input.quit_request then
        Break;
      if prev <> paused then
        SDL_PauseAudio(Ord(paused));
    end;
    if not paused then
      Break;
    SDL_Delay(100);
  end;
end;

procedure sdl2_sleep(duration: Integer);
begin
  SDL_Delay(duration);
end;

function sdl2_get_timestamp: uint32_t;
begin
  Result := SDL_GetTicks;
end;

function sdl2_takescreenshot: Boolean;
var
  _surface: PSDL_Surface;
  w, h: Integer;
begin
  _surface := nil;

  SDL_GetWindowSize(_window, @w, @h);

  // Create SDL_Surface with depth of 32 bits
  _surface := SDL_CreateRGBSurface(0, w, h, 32, 0, 0, 0, 0);

  // Check if the surface is created properly
  if _surface = nil then
  begin
    print_warning('Cannot create SDL_Surface: %s', [SDL_GetError]);
    Result := False;
    Exit;
  end;

  SDL_LockSurface(_surface);

  // Get data from SDL_Renderer and save them into surface
  if SDL_RenderReadPixels(_renderer, nil, _surface.format.format, _surface.pixels, _surface.pitch) <> 0 then
  begin
    print_warning('Cannot read data from SDL_Renderer: %s', [SDL_GetError]);

    // Don't forget to free memory
    SDL_FreeSurface(_surface);
    Result := False;
    Exit;
  end;

  // Adjust lettebox/pillarbox
  w := _surface.w;
  h := _surface.h;

  if h < w * ORIG_H div ORIG_W then
    w := h * ORIG_W div ORIG_H
  else if h > w * ORIG_H div ORIG_W then
    h := w * ORIG_H div ORIG_W;

  // Save screenshot as PNG file
  SaveScreenShot(_surface.pixels, w, h, _surface.pitch);

  SDL_UnLockSurface(_surface);

  // Free memory
  SDL_FreeSurface(_surface);
  Result := True;
end;

procedure sdl2_start_audio(callback: sys_audio_cb_proc; param: Pointer);
var
  desired: TSDL_AudioSpec;
begin
  memset(@desired, 0, SizeOf(desired));
  desired.freq := SYS_AUDIO_FREQ;
  desired.format := AUDIO_S16;
  desired.channels := 2;
  desired.samples := 2048;
  desired.callback := TSDL_AudioCallback(callback);
  desired.userdata := param;
  if SDL_OpenAudio(@desired, nil) = 0 then
    SDL_PauseAudio(0);
end;

procedure sdl2_stop_audio;
begin
  SDL_CloseAudio;
end;

procedure sdl2_lock_audio;
begin
  SDL_LockAudio;
end;

procedure sdl2_unlock_audio;
begin
  SDL_UnlockAudio;
end;

procedure render_load_sprites(spr_type: Integer; count: Integer; const r: sys_rect_pa;
  const data: uint8_pa; w: Integer; h: Integer; color_key: uint8_t; update_pal: Boolean);
var
  sheet: spritesheet_p;
  i: Integer;
  rs: PSDL_Rect;
  surface: PSDL_Surface;
begin
  assert(spr_type < RENDER_SPR_COUNT);  // ARRAYSIZE(_spritesheets)
  sheet := @_spritesheets[spr_type];
  sheet.count := count;
  sheet.r := malloc(count * SizeOf(TSDL_Rect));
  for i := 0 to count - 1 do
  begin
    rs := @sheet.r[i];
    rs.x := r[i].x;
    rs.y := r[i].y;
    rs.w := r[i].w;
    rs.h := r[i].h;
  end;
  surface := SDL_CreateRGBSurface(0, w, h, 8, $0, $0, $0, $0);
  SDL_SetSurfacePalette(surface, _palette);
  SDL_SetColorKey(surface, 1, color_key);
  SDL_LockSurface(surface);
  for i := 0 to h - 1 do
    memcpy(@uint8_pa(surface.pixels)[i * surface.pitch], @data[i * w], w);
  SDL_UnlockSurface(surface);
  sheet.texture := SDL_CreateTextureFromSurface(_renderer, surface);
  // update texture on palette change
  if update_pal then
  begin
    sheet.surface := surface;
  end
  else
    SDL_FreeSurface(surface);
end;

procedure render_unload_sprites(spr_type: Integer);
var
  sheet: spritesheet_p;
begin
  sheet := @_spritesheets[spr_type];
  FreeMem(sheet.r);
  if sheet.surface <> nil then
    SDL_FreeSurface(sheet.surface);
  if sheet.texture <> nil then
    SDL_DestroyTexture(sheet.texture);
  memset(sheet, 0, SizeOf(spritesheet_t));
end;

procedure render_add_sprite(spr_type: Integer; frame: Integer; x: Integer; y: Integer; xflip: Boolean);
var
  spr: sprite_p;
begin
  assert(_sprites_count < MAX_SPRITES); // ARRAYSIZE(_sprites)
  spr := @_sprites[_sprites_count];
  spr.sheet := spr_type;
  spr.num := frame;
  spr.x := x;
  spr.y := y;
  spr.xflip := xflip;
  Inc(_sprites_count);
end;

procedure render_clear_sprites;
begin
  _sprites_count := 0;
end;

procedure render_set_sprites_clipping_rect(x: Integer; y: Integer; w: Integer; h: Integer);
begin
  _sprites_cliprect.x := x;
  _sprites_cliprect.y := y;
  _sprites_cliprect.w := w;
  _sprites_cliprect.h := h;
end;

end.

