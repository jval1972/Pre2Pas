unit sys_h;

interface

uses
  basetypes;

const
  INPUT_DIRECTION_LEFT = 1 shl 0;
  INPUT_DIRECTION_RIGHT = 1 shl 1;
  INPUT_DIRECTION_UP = 1 shl 2;
  INPUT_DIRECTION_DOWN = 1 shl 3;

const
  SYS_AUDIO_FREQ = 22050;

const
  RENDER_SPR_GAME = 0;  (* player sprites *)
  RENDER_SPR_LEVEL = 1; (* level sprites *)
  RENDER_SPR_FG = 2;    (* foreground tiles *)
  RENDER_SPR_COUNT = 3;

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

type
  sys_audio_cb_proc = procedure (p: pointer; data: uint8_pa; len: integer);

type
  sys_rect_t = record
    x, y: integer;
    w, h: integer;
  end;
  sys_rect_p = ^sys_rect_t;
  sys_rect_a = array[0..$FFFF] of sys_rect_t;
  sys_rect_pa = ^sys_rect_a;

  sys_transition_e = (
    TRANSITION_SQUARE,
    TRANSITION_CURTAIN
  );

type
  sys_t = record
    input: input_t;
    init: procedure;
    fini: procedure;
    set_screen_size: procedure (w, h: integer; const caption: string; scale: integer; const filter: string; fullscreen: Boolean);
    set_screen_palette: procedure (const colors: uint8_pa; offset, count, depth: integer);
    set_palette_amiga: procedure (const colors: uint16_pa; offset: integer);
    set_copper_bars: procedure (const data: uint16_pa);
    set_palette_color: procedure (i: integer; const colors: uint8_pa);
    fade_in_palette: procedure;
    fade_out_palette: procedure;
    copy_bitmap: procedure (const p: uint8_pa; w, h: integer);
    update_screen: procedure;
    shake_screen: procedure (dx, dy: integer);
    transition_screen: procedure (ttype: sys_transition_e; open: Boolean);
    process_events: procedure;
    sleep: procedure (duration: integer);
    get_timestamp: function: uint32_t;
    start_audio: procedure (callback: sys_audio_cb_proc; param: pointer);
    stop_audio: procedure;
    lock_audio: procedure;
    unlock_audio: procedure;
    render_load_sprites: procedure (spr_type, count: integer; const r: sys_rect_pa; const data: uint8_pa; w, h: integer; color_key: uint8_t; update_pal: Boolean);
    render_unload_sprites: procedure (spr_type: integer);
    render_add_sprite: procedure (spr_type, frame, x, y, xflip: integer);
    render_clear_sprites: procedure;
    render_set_sprites_clipping_rect: procedure (x, y, w, h: integer);
    print_log: procedure (var fp: file; const s: string);
  end;
  sys_p = ^sys_t;

implementation

end.
