unit Sound;

interface

const
  MAX_SOUNDS = 11;

procedure sound_init;
procedure sound_fini;
procedure play_sound(num: Integer);
procedure play_music(num: Integer);

implementation

uses
  SysUtils, game, resource, mixer, util;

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
end;

procedure sound_fini;
begin
end;

procedure play_sound(num: Integer);
var
  sample_offset: Integer;
  sample_size: Integer;
begin
  Assert(num < MAX_SOUNDS);
  print_debug(DBG_SOUND, Format('play_sound %d', [num]));
  if g_res.samples = nil then
  begin
    { no SAMPLE. file with demo }
    Exit;
  end;
  sample_offset := sound_offsets_tbl[num];
  sample_size := sound_sizes_tbl[num];
  print_debug(DBG_SOUND, Format('sample num %d offset 0x%x size %d',
    [num, sample_offset, sample_size]));
  if sample_size = 0 then
    Exit;
  g_mix.play_sound(g_res.samples + sample_offset, sample_size, 8000, 0);
end;

procedure play_music(num: Integer);
var
  filename: string;
  data: PByte;
begin
  if g_res.dos_demo then
  begin
    { no .TRK files with demo }
    Exit;
  end;
  if _music_num = num then
    Exit;
  filename := trk_names_tbl[num];
  if filename <> '' then
  begin
    print_debug(DBG_SOUND, Format('play_music ''%s''', [filename]));
    data := load_file(filename);
    if data <> nil then
    begin
      g_mix.play_music(data, g_uncompressed_size);
      FreeMem(data);
      _music_num := num;
    end;
  end;
end;

end.