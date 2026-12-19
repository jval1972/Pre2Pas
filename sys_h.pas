unit sys_h;

interface

uses
  basetypes;

const
  INPUT_DIRECTION_LEFT = 1;
  INPUT_DIRECTION_RIGHT = 2;
  INPUT_DIRECTION_UP = 4;
  INPUT_DIRECTION_DOWN = 8;

const
  SYS_AUDIO_FREQ = 22050;

const
  RENDER_SPR_GAME = 0;  (* player sprites *)
  RENDER_SPR_LEVEL = 1; (* level sprites *)
  RENDER_SPR_FG = 2;    (* foreground tiles *)
  RENDER_SPR_COUNT = 3;

type
  player_input_t = packed record
    direction: uint8_t;
    quit_request: Boolean;
    quit_comfirmed: Boolean;
    space: Boolean;
    jump: Boolean;
    digit1: Boolean;
    digit2: Boolean;
    digit3: Boolean;
    allowpause: Boolean;
    charseq: string255_t;
    read_input: procedure(var seq: string255_t; const c: Char);
    quit: function: Boolean;
  end;
  player_input_p = ^player_input_t;

type
  sys_audio_cb_proc = procedure (p: Pointer; data: uint8_pa; len: Integer); cdecl;

type
  sys_rect_t = record
    x, y: Integer;
    w, h: Integer;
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
    player_input: player_input_t;
    init: procedure;
    done: procedure;
    set_screen_size: procedure (w, h: Integer; const caption: string; scale: Integer; const filter: string; fullscreen: Boolean);
    set_screen_palette: procedure (const colors: uint8_pa; offset, count, depth: Integer);
    set_palette_amiga: procedure (const colors: uint16_pa; offset: Integer);
    set_copper_bars: procedure (const data: uint16_pa);
    set_palette_color: procedure (i: Integer; const colors: uint8_pa);
    fade_in_palette: procedure;
    fade_out_palette: procedure;
    copy_bitmap: procedure (const p: uint8_pa; w, h: Integer);
    update_screen: procedure;
    shake_screen: procedure (dx, dy: Integer);
    transition_screen: procedure (ttype: sys_transition_e; open: Boolean);
    process_events: procedure;
    sleep: procedure (duration: Integer);
    get_timestamp: function: uint32_t;
    start_audio: procedure (callback: sys_audio_cb_proc; param: Pointer);
    stop_audio: procedure;
    lock_audio: procedure;
    unlock_audio: procedure;
    sound_pause: procedure;
    sound_resume: procedure;
    render_load_sprites: procedure (spr_type, count: Integer; const r: sys_rect_pa; const data: uint8_pa; w, h: Integer; color_key: uint8_t; update_pal: Boolean);
    render_unload_sprites: procedure (spr_type: Integer);
    render_add_sprite: procedure (spr_type, frame, x, y: Integer; xflip: Boolean);
    render_clear_sprites: procedure;
    render_set_sprites_clipping_rect: procedure (x, y, w, h: Integer);
  end;
  sys_p = ^sys_t;

implementation

end.
