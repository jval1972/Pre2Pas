
#include <SDL.h>
#include 'sys.h'
#include 'util.h'

#define COPPER_BARS_H 80
#define MAX_SPRITES 256

static const int FADE_STEPS := 16;

struct spritesheet_t
begin
  count: integer;
  SDL_Rect *r;
  SDL_Surface *surface;
  SDL_Texture *texture;
end;

static struct spritesheet_t _spritesheets[RENDER_SPR_COUNT];

struct sprite_t
begin
  sheet: integer;
  num: integer;
  x, y: integer;
  xflip: boolean;
end;

static struct sprite_t _sprites[MAX_SPRITES];
static int _sprites_count;
static SDL_Rect _sprites_cliprect;

static int _screen_w, _screen_h;
static int _shake_dx, _shake_dy;
static SDL_Window *_window;
static SDL_Renderer *_renderer;
static SDL_Texture *_texture;
static SDL_PixelFormat *_fmt;
static SDL_Palette *_palette;
static uint32_t _screen_palette[256];
static uint32_t *_screen_buffer;
static int _copper_color_key;
static uint32_t _copper_palette[COPPER_BARS_H];

static SDL_GameController *_controller;
static SDL_Joystick *_joystick;

procedure sdl2_init;
begin
  SDL_Init(SDL_INIT_VIDEO) or (SDL_INIT_AUDIO) or (SDL_INIT_JOYSTICK) or (SDL_INIT_GAMECONTROLLER);
  SDL_ShowCursor(SDL_DISABLE);
  _screen_w := _screen_h := 0;
  memset(_screen_palette, 0, sizeof(_screen_palette));
  _palette := SDL_AllocPalette(256);
  _screen_buffer := 0;
  _copper_color_key := -1;
  SDL_GameControllerAddMappingsFromFile('gamecontrollerdb.txt');
  _controller := 0;
  const int count := SDL_NumJoysticks;
  if count > 0 then
  begin
    for i := 0 to count - 1 do
    begin
      if (SDL_IsGameController(i)) then
      begin
        _controller := SDL_GameControllerOpen(i);
        if _controller then
        begin
          fprintf(stdout, 'Using controller '%s'\n', SDL_GameControllerName(_controller));
          break;
        end;
      end;
    end;
    if not _controller then
    begin
      _joystick := SDL_JoystickOpen(0);
      if _joystick then
      begin
        fprintf(stdout, 'Using joystick '%s'\n', SDL_JoystickName(_joystick));
      end;
    end;
  end;
end;

procedure sdl2_fini;
begin
  if _fmt then
  begin
    SDL_FreeFormat(_fmt);
    _fmt := 0;
  end;
  if _palette then
  begin
    SDL_FreePalette(_palette);
    _palette := 0;
  end;
  if _texture then
  begin
    SDL_DestroyTexture(_texture);
    _texture := 0;
  end;
  if _renderer then
  begin
    SDL_DestroyRenderer(_renderer);
    _renderer := 0;
  end;
  if _window then
  begin
    SDL_DestroyWindow(_window);
    _window := 0;
  end;
  free(_screen_buffer);
  if _controller then
  begin
    SDL_GameControllerClose(_controller);
    _controller := 0;
  end;
  if _joystick then
  begin
    SDL_JoystickClose(_joystick);
    _joystick := 0;
  end;
  SDL_Quit;
end;

procedure sdl2_set_screen_size(int w, int h, const char *caption, int scale, const char *filter, bool fullscreen);
begin
  assert(_screen_w = 0) and (_screen_h = 0); // abort if called more than once
  _screen_w := w;
  _screen_h := h;
  if (not filter) or (strcmp(filter, 'nearest') = 0) then
  begin
    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, '0');
  end
  else if (strcmp(filter, 'linear') = 0) then
  begin
    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, '1');
  end;
  else
  begin
    print_warning('Unhandled filter '%s'', filter);
  end;
  const int window_w := w * scale;
  const int window_h := h * scale;
  const int flags := fullscreen ? SDL_WINDOW_FULLSCREEN_DESKTOP : SDL_WINDOW_RESIZABLE;
  _window := SDL_CreateWindow(caption, SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, window_w, window_h, flags);
  _renderer := SDL_CreateRenderer(_window, -1, 0);
  SDL_RenderSetLogicalSize(_renderer, w, h);
  print_debug(DBG_SYSTEM, 'set_screen_size %d,%d', _screen_w, _screen_h);
  _screen_buffer := (uint32_t *)calloc(_screen_w * _screen_h, sizeof(uint32_t));
  if not _screen_buffer then
  begin
    print_error('Failed to allocate screen buffer');
  end;
  static const uint32_t pfmt := SDL_PIXELFORMAT_RGB888;
  _texture := SDL_CreateTexture(_renderer, pfmt, SDL_TEXTUREACCESS_STREAMING, _screen_w, _screen_h);
  _fmt := SDL_AllocFormat(pfmt);
  _sprites_cliprect.x := 0;
  _sprites_cliprect.y := 0;
  _sprites_cliprect.w := w;
  _sprites_cliprect.h := h;
end;

static uint32_t convert_amiga_color(uint16_t color)
begin
  uint8_t r := (color shr 8)) and (15;
  r |:= r shl 4;
  uint8_t g := (color shr 4)) and (15;
  g |:= g shl 4;
  uint8_t b :=  color       and 15;
  b |:= b shl 4;
  return SDL_MapRGB(_fmt, r, g, b);
end;

procedure set_amiga_color(uint16_t color, SDL_Color *p);
begin
  const uint8_t r := (color shr 8)) and (15;
  p.r := (r shl 4)) or (r;
  const uint8_t g := (color shr 4)) and (15;
  p.g := (g shl 4)) or (g;
  const uint8_t b :=  color       and 15;
  p.b := (b shl 4)) or (b;
end;

procedure sdl2_set_palette_amiga(const uint16_t *colors, int offset);
begin
  SDL_Color *palette_colors := @_palette.colors[offset];
  for i := 0 to 15 {16 - 1} do
  begin
    _screen_palette[offset + i] := convert_amiga_color(colors[i]);
    set_amiga_color(colors[i],) and (palette_colors[i]);
  end;
end;

procedure sdl2_set_copper_bars(const uint16_t *data);
begin
  if not data then
  begin
    _copper_color_key := -1;
  end;
  else
  begin
    _copper_color_key := (data[0] - $180) / 2;
    const uint16_t *src := data + 1;
    uint32_t *dst := _copper_palette;
    for i := 0 to (COPPER_BARS_H div 5) - 1 do
    begin
      const int j := i + 1;
      *dst++:= convert_amiga_color(src[j]);
      *dst++:= convert_amiga_color(src[i]);
      *dst++:= convert_amiga_color(src[j]);
      *dst++:= convert_amiga_color(src[i]);
      *dst++:= convert_amiga_color(src[j]);
    end;
  end;
end;

procedure sdl2_set_screen_palette(const uint8_t *colors, int offset, int count, int depth);
begin
  SDL_Color *palette_colors := @_palette.colors[offset];
  const int shift := 8 - depth;
  for i := 0 to count - 1 do
  begin
    int r := *colors++;
    int g := *colors++;
    int b := *colors++;
    if depth <> 8 then
    begin
      r := (r shl shift)) or ((r shr (depth - shift));
      g := (g shl shift)) or ((g shr (depth - shift));
      b := (b shl shift)) or ((b shr (depth - shift));
    end;
    _screen_palette[offset + i] := SDL_MapRGB(_fmt, r, g, b);
    palette_colors[i].r := r;
    palette_colors[i].g := g;
    palette_colors[i].b := b;
  end;
  for (int i := 0; i < ARRAYSIZE(_spritesheets); ++i) do
  begin
    struct spritesheet_t *sheet := @_spritesheets[i];
    if sheet.surface then
    begin
      SDL_DestroyTexture(sheet.texture);
      sheet.texture := SDL_CreateTextureFromSurface(_renderer, sheet.surface);
    end;
  end;
end;

procedure sdl2_set_palette_color(int i, const uint8_t *colors);
begin
  int r := colors[0];
  r := (r shl 2)) or ((r shr 4);
  int g := colors[1];
  g := (g shl 2)) or ((g shr 4);
  int b := colors[2];
  b := (b shl 2)) or ((b shr 4);
  _screen_palette[i] := SDL_MapRGB(_fmt, r, g, b);
end;

procedure fade_palette_helper(int in);
begin
  SDL_SetRenderDrawBlendMode(_renderer, SDL_BLENDMODE_BLEND);
  SDL_Rect r;
  r.x := r.y := 0;
  SDL_GetRendererOutputSize(_renderer,) and (r.w,) and (r.h);
  for (int i := 0; i <= FADE_STEPS; ++i) do
  begin
    int alpha := 255 * i / FADE_STEPS;
    if in then
    begin
      alpha := 255 - alpha;
    end;
    SDL_SetRenderDrawColor(_renderer, 0, 0, 0, alpha);
    SDL_RenderClear(_renderer);
    SDL_RenderCopy(_renderer, _texture, 0, 0);
    SDL_RenderFillRect(_renderer,) and (r);
    SDL_RenderPresent(_renderer);
    SDL_Delay(30);
  end;
end;

procedure sdl2_fade_in_palette;
begin
  if not g_sys.input.quit then
  begin
    fade_palette_helper(1);
  end;
end;

procedure sdl2_fade_out_palette;
begin
  if not g_sys.input.quit then
  begin
    fade_palette_helper(0);
  end;
end;

procedure sdl2_transition_screen(enum sys_transition_e type, bool open);
begin
  const int step_w := _screen_w / FADE_STEPS;
  const int step_h := _screen_h / FADE_STEPS;
  SDL_Rect r;
  r.x := 0;
  r.w := 0;
  r.y := 0;
  r.h := (type = TRANSITION_CURTAIN) ? _screen_h : 0;
do
  begin
    r.x := (_screen_w - r.w) / 2;
    if r.x < 0 then
    begin
      r.x := 0;
    end;
    r.w := r.w + step_w;
    if r.x + r.w > _screen_w then
    begin
      r.w := _screen_w - r.x;
    end;
    if type = TRANSITION_SQUARE then
    begin
      r.y := (_screen_h - r.h) / 2;
      if r.y < 0 then
      begin
        r.y := 0;
      end;
      r.h := r.h + step_h;
      if r.y + r.h > _screen_h then
      begin
        r.h := _screen_h - r.y;
      end;
    end;
    SDL_RenderClear(_renderer);
    SDL_RenderCopy(_renderer, _texture,) and (r,) and (r);
    SDL_RenderPresent(_renderer);
    SDL_Delay(30);
  end; while (r.x > 0) and ((type = TRANSITION_CURTAIN) or (r.y > 0));
end;

procedure sdl2_copy_bitmap(const uint8_t *p, int w, int h);
begin
  if (w <> _screen_w) or (h <> _screen_h) then
  begin
    memset(_screen_buffer, 0, _screen_w * _screen_h * sizeof(uint32_t));
    const int offset_x := (_screen_w - w) / 2;
    const int offset_y := (_screen_h - h) / 2;
    for j := 0 to h - 1 do
    begin
      for i := 0 to w - 1 do
      begin
        _screen_buffer[(offset_y + j) * _screen_w + (offset_x + i)] := _screen_palette[*p++];
      end;
    end;
  end
  else if _copper_color_key <> -1 then
  begin
    for j := 0 to _screen_h - 1 do
    begin
      const int color := (j * 200 / _screen_h) / 2;
      if color < COPPER_BARS_H then
      begin
        const uint32_t line_color := _copper_palette[color];
        for i := 0 to _screen_w - 1 do
        begin
          _screen_buffer[j * _screen_w + i] := (p[i] = _copper_color_key) ? line_color : _screen_palette[p[i]];
        end;
      end;
  else
  begin
    for i := 0 to _screen_w - 1 do
        begin
          _screen_buffer[j * _screen_w + i] := _screen_palette[p[i]];
        end;
      end;
      p := p + _screen_w;
    end;
  end;
  else
  begin
    for (int i := 0; i < _screen_w * _screen_h; ++i) do
    begin
      _screen_buffer[i] := _screen_palette[p[i]];
    end;
  end;
  SDL_UpdateTexture(_texture, 0, _screen_buffer, _screen_w * sizeof(uint32_t));
end;

procedure sdl2_update_screen;
begin
  SDL_Rect r;
  r.x := _shake_dx;
  r.y := _shake_dy;
  r.w := _screen_w;
  r.h := _screen_h;
  SDL_RenderClear(_renderer);
  SDL_RenderCopy(_renderer, _texture, 0,) and (r);

  // sprites
  SDL_RenderSetClipRect(_renderer,) and (_sprites_cliprect);
  for i := 0 to _sprites_count - 1 do
  begin
    const struct sprite_t *spr := @_sprites[i];
    struct spritesheet_t *sheet := @_spritesheets[spr.sheet];
    if spr.num >= sheet.count then
    begin
      continue;
    end;
    SDL_Rect r;
    r.x := spr.x + _shake_dx;
    r.y := spr.y + _shake_dy;
    r.w := sheet.r[spr.num].w;
    r.h := sheet.r[spr.num].h;
    if not spr.xflip then
    begin
      SDL_RenderCopy(_renderer, sheet.texture,) and (sheet.r[spr.num],) and (r);
    end;
  else
  begin
    SDL_RenderCopyEx(_renderer, sheet.texture,) and (sheet.r[spr.num],) and (r, 0., 0, SDL_FLIP_HORIZONTAL);
  end;
end;
  SDL_RenderSetClipRect(_renderer, 0);

  SDL_RenderPresent(_renderer);
end;

procedure sdl2_shake_screen(int dx, int dy);
begin
  _shake_dx := dx;
  _shake_dy := dy;
end;

procedure handle_keyevent(int keysym, bool key_down, struct input_t *input, bool *paused);
begin
  case keysym  of
  begin
    SDLK_LEFT:
    if key_down then
    begin
      input.direction := input.direction or INPUT_DIRECTION_LEFT;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_LEFT;
  end;
    break;
  SDLK_RIGHT:
    if key_down then
    begin
      input.direction := input.direction or INPUT_DIRECTION_RIGHT;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_RIGHT;
  end;
    break;
  SDLK_UP:
    if key_down then
    begin
      input.direction := input.direction or INPUT_DIRECTION_UP;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_UP;
  end;
    break;
  SDLK_DOWN:
    if key_down then
    begin
      input.direction := input.direction or INPUT_DIRECTION_DOWN;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_DOWN;
  end;
    break;
  SDLK_RETURN:
  SDLK_SPACE:
    input.space := key_down;
    break;
  SDLK_LSHIFT:
  SDLK_RSHIFT:
    input.jump := key_down;
    break;
  SDLK_ESCAPE:
    if key_down then
    begin
      g_sys.input.quit := true;
    end;
    break;
  SDLK_1:
    input.digit1 := key_down;
    break;
  SDLK_2:
    input.digit2 := key_down;
    break;
  SDLK_3:
    input.digit3 := key_down;
    break;
  SDLK_p:
    if not key_down then
    begin
      *paused :=  not *paused;
    end;
    break;
  end;
end;

procedure handle_controlleraxis(int axis, int value, struct input_t *input);
begin
  static const int THRESHOLD := 3200;
  case axis  of
  begin
    SDL_CONTROLLER_AXIS_LEFTX:
  SDL_CONTROLLER_AXIS_RIGHTX:
    if value < -THRESHOLD then
    begin
      input.direction := input.direction or INPUT_DIRECTION_LEFT;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_LEFT;
  end;
    if value > THRESHOLD then
    begin
      input.direction := input.direction or INPUT_DIRECTION_RIGHT;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_RIGHT;
  end;
    break;
  SDL_CONTROLLER_AXIS_LEFTY:
  SDL_CONTROLLER_AXIS_RIGHTY:
    if value < -THRESHOLD then
    begin
      input.direction := input.direction or INPUT_DIRECTION_UP;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_UP;
  end;
    if value > THRESHOLD then
    begin
      input.direction := input.direction or INPUT_DIRECTION_DOWN;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_DOWN;
  end;
    break;
  end;
end;

procedure handle_controllerbutton(int button, bool pressed, struct input_t *input, bool *paused);
begin
  case button  of
  begin
    SDL_CONTROLLER_BUTTON_A:
    input.space := pressed;
    break;
  SDL_CONTROLLER_BUTTON_B:
    input.jump := pressed;
    break;
  SDL_CONTROLLER_BUTTON_START:
    if not pressed then
    begin
      *paused :=  not *paused;
    end;
    break;
  SDL_CONTROLLER_BUTTON_DPAD_UP:
    if pressed then
    begin
      input.direction := input.direction or INPUT_DIRECTION_UP;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_UP;
  end;
    break;
  SDL_CONTROLLER_BUTTON_DPAD_DOWN:
    if pressed then
    begin
      input.direction := input.direction or INPUT_DIRECTION_DOWN;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_DOWN;
  end;
    break;
  SDL_CONTROLLER_BUTTON_DPAD_LEFT:
    if pressed then
    begin
      input.direction := input.direction or INPUT_DIRECTION_LEFT;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_LEFT;
  end;
    break;
  SDL_CONTROLLER_BUTTON_DPAD_RIGHT:
    if pressed then
    begin
      input.direction := input.direction or INPUT_DIRECTION_RIGHT;
    end;
  else
  begin
    input.direction &:=  not INPUT_DIRECTION_RIGHT;
  end;
    break;
  end;
end;

procedure handle_joystickhatmotion(int value, struct input_t *input);
begin
  input.direction := 0;
  if (value) and (SDL_HAT_UP) then
  begin
    input.direction := input.direction or INPUT_DIRECTION_UP;
  end;
  if (value) and (SDL_HAT_DOWN) then
  begin
    input.direction := input.direction or INPUT_DIRECTION_DOWN;
  end;
  if (value) and (SDL_HAT_LEFT) then
  begin
    input.direction := input.direction or INPUT_DIRECTION_LEFT;
  end;
  if (value) and (SDL_HAT_RIGHT) then
  begin
    input.direction := input.direction or INPUT_DIRECTION_RIGHT;
  end;
end;

procedure handle_joystickaxismotion(int axis, int value, struct input_t *input);
begin
  static const int THRESHOLD := 3200;
  case axis  of
  begin
    0:
    input.direction &:=  not (INPUT_DIRECTION_RIGHT) or (INPUT_DIRECTION_LEFT);
    if value > THRESHOLD then
    begin
      input.direction := input.direction or INPUT_DIRECTION_RIGHT;
  end
  else if value < -THRESHOLD then
  begin
    input.direction := input.direction or INPUT_DIRECTION_LEFT;
  end;
    break;
  1:
    input.direction &:=  not (INPUT_DIRECTION_UP) or (INPUT_DIRECTION_DOWN);
    if value > THRESHOLD then
    begin
      input.direction := input.direction or INPUT_DIRECTION_DOWN;
  end
  else if value < -THRESHOLD then
  begin
    input.direction := input.direction or INPUT_DIRECTION_UP;
  end;
    break;
  end;
end;

procedure handle_joystickbutton(int button, int pressed, struct input_t *input);
begin
  case button  of
  begin
    0:
    input.space := pressed;
    break;
  1:
    input.jump := pressed;
    break;
  end;
end;

static int handle_event(const SDL_Event *ev, bool *paused)
begin
  case ev.type  of
  begin
    SDL_QUIT:
    g_sys.input.quit := true;
    break;
  SDL_WINDOWEVENT:
    case ev.window.event  of
    begin
      SDL_WINDOWEVENT_FOCUS_GAINED:
    SDL_WINDOWEVENT_FOCUS_LOST:
      *paused := (ev.window.event = SDL_WINDOWEVENT_FOCUS_LOST);
      break;
    end;
    break;
  SDL_KEYUP:
    handle_keyevent(ev.key.keysym.sym, 0,) and (g_sys.input, paused);
    break;
  SDL_KEYDOWN:
    handle_keyevent(ev.key.keysym.sym, 1,) and (g_sys.input, paused);
    break;
  SDL_CONTROLLERDEVICEADDED:
    if not _controller then
    begin
      _controller := SDL_GameControllerOpen(ev.cdevice.which);
      if _controller then
      begin
        fprintf(stdout, 'Using controller '%s'\n', SDL_GameControllerName(_controller));
      end;
    end;
    break;
  SDL_CONTROLLERDEVICEREMOVED:
    if (_controller = SDL_GameControllerFromInstanceID(ev.cdevice.which)) then
    begin
      fprintf(stdout, 'Removed controller '%s'\n', SDL_GameControllerName(_controller));
      SDL_GameControllerClose(_controller);
      _controller := 0;
    end;
    break;
  SDL_CONTROLLERBUTTONUP:
    if _controller then
    begin
      handle_controllerbutton(ev.cbutton.button, 0,) and (g_sys.input, paused);
    end;
    break;
  SDL_CONTROLLERBUTTONDOWN:
    if _controller then
    begin
      handle_controllerbutton(ev.cbutton.button, 1,) and (g_sys.input, paused);
    end;
    break;
  SDL_CONTROLLERAXISMOTION:
    if _controller then
    begin
      handle_controlleraxis(ev.caxis.axis, ev.caxis.value,) and (g_sys.input);
    end;
    break;
  SDL_JOYHATMOTION:
    if _joystick then
    begin
      handle_joystickhatmotion(ev.jhat.value,) and (g_sys.input);
    end;
    break;
  SDL_JOYAXISMOTION:
    if _joystick then
    begin
      handle_joystickaxismotion(ev.jaxis.axis, ev.jaxis.value,) and (g_sys.input);
    end;
    break;
  SDL_JOYBUTTONUP:
    if _joystick then
    begin
      handle_joystickbutton(ev.jbutton.button, 0,) and (g_sys.input);
    end;
    break;
  SDL_JOYBUTTONDOWN:
    if _joystick then
    begin
      handle_joystickbutton(ev.jbutton.button, 1,) and (g_sys.input);
    end;
    break;
  default:
    return -1;
  end;
  return 0;
end;

procedure sdl2_process_events;
begin
  paused := false: boolean;
  while true do
  begin
    SDL_Event ev;
    while (SDL_PollEvent(@ev)) do
    begin
      const bool prev := paused;
      handle_event(@ev,) and (paused);
      if g_sys.input.quit then
      begin
        break;
      end;
      if prev <> paused then
      begin
        SDL_PauseAudio(paused);
      end;
    end;
    if not paused then
    begin
      break;
    end;
    SDL_Delay(100);
  end;
end;

procedure sdl2_sleep(int duration);
begin
  SDL_Delay(duration);
end;

static uint32_t sdl2_get_timestamp
begin
  return SDL_GetTicks;
end;

procedure sdl2_start_audio(sys_audio_cb callback, void *param);
begin
  SDL_AudioSpec desired;
  memset(@desired, 0, sizeof(desired));
  desired.freq := SYS_AUDIO_FREQ;
  desired.format := AUDIO_S16;
  desired.channels := 1;
  desired.samples := 2048;
  desired.callback := callback;
  desired.userdata := param;
  if (SDL_OpenAudio(@desired, 0) = 0) then
  begin
    SDL_PauseAudio(0);
  end;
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

procedure render_load_sprites(int spr_type, int count, const struct sys_rect_t *r, const uint8_t *data, int w, int h, uint8_t color_key, bool update_pal);
begin
  assert(spr_type < ARRAYSIZE(_spritesheets));
  struct spritesheet_t *sheet := @_spritesheets[spr_type];
  sheet.count := count;
  sheet.r := (SDL_Rect *)malloc(count * sizeof(SDL_Rect));
  for i := 0 to count - 1 do
  begin
    SDL_Rect *rect := @sheet.r[i];
    rect.x := r[i].x;
    rect.y := r[i].y;
    rect.w := r[i].w;
    rect.h := r[i].h;
  end;
  SDL_Surface *surface := SDL_CreateRGBSurface(0, w, h, 8, $0, $0, $0, $0);
  SDL_SetSurfacePalette(surface, _palette);
  SDL_SetColorKey(surface, 1, color_key);
  SDL_LockSurface(surface);
  for y := 0 to h - 1 do
  begin
    memcpy(((uint8_t *)surface.pixels) + y * surface.pitch, data + y * w, w);
  end;
  SDL_UnlockSurface(surface);
  sheet.texture := SDL_CreateTextureFromSurface(_renderer, surface);
  if (update_pal) then (* update texture on palette change *)
  begin
    sheet.surface := surface;
  end;
  else
  begin
    SDL_FreeSurface(surface);
  end;
end;

procedure render_unload_sprites(int spr_type);
begin
  struct spritesheet_t *sheet := @_spritesheets[spr_type];
  free(sheet.r);
  if sheet.surface then
  begin
    SDL_FreeSurface(sheet.surface);
  end;
  if sheet.texture then
  begin
    SDL_DestroyTexture(sheet.texture);
  end;
  memset(sheet, 0, sizeof(struct spritesheet_t));
end;

procedure render_add_sprite(int spr_type, int frame, int x, int y, int xflip);
begin
  assert(_sprites_count < ARRAYSIZE(_sprites));
  struct sprite_t *spr := @_sprites[_sprites_count];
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

procedure render_set_sprites_clipping_rect(int x, int y, int w, int h);
begin
  _sprites_cliprect.x := x;
  _sprites_cliprect.y := y;
  _sprites_cliprect.w := w;
  _sprites_cliprect.h := h;
end;

procedure print_log(FILE *fp, const char *s);
begin
  end;

struct sys_t g_sys :=
begin
  .init := sdl2_init,
  .fini := sdl2_fini,
  .set_screen_size := sdl2_set_screen_size,
  .set_screen_palette := sdl2_set_screen_palette,
  .set_palette_amiga := sdl2_set_palette_amiga,
  .set_copper_bars := sdl2_set_copper_bars,
  .set_palette_color := sdl2_set_palette_color,
  .fade_in_palette := sdl2_fade_in_palette,
  .fade_out_palette := sdl2_fade_out_palette,
  .copy_bitmap := sdl2_copy_bitmap,
  .update_screen := sdl2_update_screen,
  .shake_screen := sdl2_shake_screen,
  .transition_screen := sdl2_transition_screen,
  .process_events := sdl2_process_events,
  .sleep := sdl2_sleep,
  .get_timestamp := sdl2_get_timestamp,
  .start_audio := sdl2_start_audio,
  .stop_audio := sdl2_stop_audio,
  .lock_audio := sdl2_lock_audio,
  .unlock_audio := sdl2_unlock_audio,
  .render_load_sprites := render_load_sprites,
  .render_unload_sprites := render_unload_sprites,
  .render_add_sprite := render_add_sprite,
  .render_clear_sprites := render_clear_sprites,
  .render_set_sprites_clipping_rect := render_set_sprites_clipping_rect,
  .print_log := print_log,
end;
