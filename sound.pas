unit Sound;

interface

const
  MAX_SOUNDS = 11;

procedure sound_init;
procedure sound_done;
procedure sound_pause;
procedure sound_resume;
procedure play_sound(num: Integer);
procedure play_music(num: Integer);
procedure update_sound;

implementation

uses
  SysUtils,
  basetypes,
  io,
  game,
  resources,
  sys_sdl2,
  mikmod,
  timer,
  util;

const
  sound_sizes_tbl: array[0..MAX_SOUNDS - 1] of Word = (
    $188E, $1C80, $235E, $19E6, $0AB2, $0912, $0000, $35D2,
    $06C4, $1C86, $0E2E
  );

  trk_names_tbl: array[0..17] of string = (
    'PRES.TRK',
    'CODE.TRK',
    'CARTE.TRK',
    'PRESENTA.TRK',
    'GLACE.TRK',
    '',
    '',
    '',
    '',
    'MINES.TRK',
    'MYSTERY.TRK',
    '',
    '',
    'MONSTER.TRK',
    'FINAL.TRK',
    'BRAVO.TRK',
    'KOOL.TRK',
    'BOULA.TRK'
  );

var
  _music_num: Integer;
  sound_offsets_tbl: array[0..MAX_SOUNDS - 1] of Word;
  ev_sound: LongWord;

procedure sound_init;
var
  offset: Word;
  i: Integer;
begin
  offset := 0;
  for i := 0 to MAX_SOUNDS - 1 do
  begin
    sound_offsets_tbl[i] := offset;
    offset := offset + sound_sizes_tbl[i];
  end;
  _music_num := -1;
  MikWin_LoadLibrary;
  MikWin_Init(44100, True, True, True, sdl2_get_window_handle, 0);
  ev_sound := pStartTimer(update_sound, 100);
end;

procedure sound_done;
begin
  pStopTimer(ev_sound);
  MikWin_Free;
  MikWin_FreeLibrary;
end;

procedure play_sound(num: Integer);
var
  sample_offset: Integer;
  sample_size: Integer;
begin
  Assert(num < MAX_SOUNDS);
  print_debug(DBG_SOUND, 'play_sound %d', [num]);
  if g_res.samples = nil then
  begin
    { no SAMPLE. file with demo }
    Exit;
  end;
  sample_offset := sound_offsets_tbl[num];
  sample_size := sound_sizes_tbl[num];
  print_debug(DBG_SOUND, 'sample num %d offset 0x%x size %d', [num, sample_offset, sample_size]);
  if sample_size = 0 then
    Exit;
//  g_mix.play_sound(g_res.samples + sample_offset, sample_size, 8000, 0);
end;

var
  music_track_playing: string;

procedure play_music(num: Integer);
var
  filename: string;
  path: string;
  data: uint8_pa;
begin
  if g_res.dos_demo then
  begin
    { no .TRK files with demo }
    Exit;
  end;
  if _music_num = num then
    Exit;
  filename := trk_names_tbl[num];
  if (filename <> '') and (filename <> music_track_playing) then
  begin
    music_track_playing := filename;
    print_debug(DBG_SOUND, 'play_music ''%s''', [filename]);
    data := load_file(filename);
    if data <> nil then
    begin
      path := BaseDafault + 'data\';
      if not DirectoryExists(path) then
        MkDir(path);
      path := path + 'music\';
      if not DirectoryExists(path) then
        MkDir(path);
      path := path + filename + '.UNCOMPRESSED';
      WriteFile(path, data, g_uncompressed_size);
      if FileExists(path) then
      begin
        MikWin_Stop;
        if not MikWin_Load(PAnsiChar(path)) then
          print_error('Can not load %s: %s', [filename, StrPas(MikWin_GetErrorText)])
        else
        begin
          MikWin_Play(True);
          sound_resume;
        end;
      end;
      FreeMem(data);
      _music_num := num;
    end;
  end;
end;

procedure sound_pause;
begin
  if not MikWin_Paused then
    MikWin_Pause;
end;

procedure sound_resume;
begin
  if MikWin_Paused then
    MikWin_Pause;
end;

procedure update_sound;
begin
//  if g_sys.player_input.paused <> MikWin_Paused then
//    MikWin_Pause;

  if not MikWin_Paused then
    MikWin_Update;
end;

end.
