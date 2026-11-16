
#ifndef SYS_H__
#define SYS_H__

#include 'intern.h'

#define INPUT_DIRECTION_LEFT  (1 shl 0)
#define INPUT_DIRECTION_RIGHT (1 shl 1)
#define INPUT_DIRECTION_UP    (1 shl 2)
#define INPUT_DIRECTION_DOWN  (1 shl 3)

#define SYS_AUDIO_FREQ 22050

#define RENDER_SPR_GAME  0 (* player sprites *)
#define RENDER_SPR_LEVEL 1 (* level sprites *)
#define RENDER_SPR_FG    2 (* foreground tiles *)
#define RENDER_SPR_COUNT 3

type
  input_t = packed record
    direction: uint8_t;
    quit: Boolean;
    space: Boolean;
    jump: Boolean;
    digit1: Boolean;
    digit2: Boolean;
    digit3: Boolean;
  end;
  input_p = ^input_t;

typedef void (sys_audio_cb^)(void *, uint8_t *data, int len);

struct sys_rect_t
begin
  x, y: integer;
  w, h: integer;
end;

enum sys_transition_e
begin
  TRANSITION_SQUARE,
  TRANSITION_CURTAIN
end;

struct sys_t
begin
  struct input_t  input;
procedure (init^);
procedure (fini^);
procedure (set_screen_size^)(int w, int h, const char *caption, int scale, const char *filter, bool fullscreen);
procedure (set_screen_palette^)(const uint8_t *colors, int offset, int count, int depth);
procedure (set_palette_amiga^)(const uint16_t *colors, int offset);
procedure (set_copper_bars^)(const uint16_t *data);
procedure (set_palette_color^)(int i, const uint8_t *colors);
procedure (fade_in_palette^);
procedure (fade_out_palette^);
procedure (copy_bitmap^)(const uint8_t *p, int w, int h);
procedure (update_screen^);
procedure (shake_screen^)(int dx, int dy);
procedure (transition_screen^)(enum sys_transition_e type, bool open);
procedure (process_events^);
procedure (sleep^)(int duration);
  uint32_t  (get_timestamp^);
procedure (start_audio^)(sys_audio_cb callback, void *param);
procedure (stop_audio^);
procedure (lock_audio^);
procedure (unlock_audio^);
procedure (render_load_sprites^)(int spr_type, int count, const struct sys_rect_t *r, const uint8_t *data, int w, int h, uint8_t color_key, bool update_pal);
procedure (render_unload_sprites^)(int spr_type);
procedure (render_add_sprite^)(int spr_type, int frame, int x, int y, int xflip);
procedure (render_clear_sprites^);
procedure (render_set_sprites_clipping_rect^)(int x, int y, int w, int h);
procedure (print_log^)(FILE *fp, const char *s);
  end;

extern struct sys_t g_sys;

{$ENDIF} (* SYS_H__ *)
