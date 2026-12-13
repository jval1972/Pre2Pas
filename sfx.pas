unit sfx;

interface

uses
  sys_win,
  basetypes;

procedure sfx_init;

procedure sfx_done;

procedure sfx_update_sound_params(handle: integer; vol: integer; sep: integer);

// Starts a sound in a particular sound channel.
function sfx_start_sound(id: integer; vol: integer; sep: integer): integer;

// Stops a sound channel.
procedure sfx_stop_sound(handle: integer);

function sfx_is_sound_playing(handle: integer): boolean;

const
  MAX_SOUNDS = 11;

const
  sound_sizes_tbl: array[0..MAX_SOUNDS - 1] of uint16_t = (
    $188E, $1C80, $235E, $19E6, $0AB2, $0912, $0000, $35D2,
    $06C4, $1C86, $0E2E
  );

var
  sound_offsets_tbl: array[0..MAX_SOUNDS - 1] of uint16_t;

implementation

uses
  DirectX,
  mmsystem,
  sys_sdl2,
  io,
  util,
  resources;

// The number of internal mixing channels,
//  the samples calculated for each mixing step,
//  the size of the 16bit, 2 hardware channel (stereo)
//  mixing buffer, and the samplerate of the raw data.

// Needed for calling the actual sound output.
const
  NUM_CHANNELS = 16;

type
  LPDIRECTSOUND = IDirectSound;
  LPDIRECTSOUNDBUFFER = IDirectSoundBuffer;

var
  pDS: LPDIRECTSOUND = nil;
  pDSBPrimary: LPDIRECTSOUNDBUFFER = nil;
  HandleCount: integer = 1;

type
  sfxparams_t = record
    len: uint16_t;
    freq: uint16_t;
    samples: int8_t;
    data: int8_pa;
  end;
  sfxparams_p = ^sfxparams_t;

var
  SFX_PARMS: array[0..MAX_SOUNDS - 1] of sfxparams_t;

var
// The sound in channel handles,
//  determined on registration,
//  might be used to unregister/stop/modify,
//  currently unused.
  channelhandles: array[0..NUM_CHANNELS - 1] of integer;

// SFX id of the playing sound effect.
// Used to catch duplicates
  channelids: array[0..NUM_CHANNELS - 1] of integer;

//actual data buffers
  ChannelBuffers: array[0..NUM_CHANNELS - 1] of LPDIRECTSOUNDBUFFER;
  ChannelActive: packed array[0..NUM_CHANNELS - 1] of boolean;

var
  SampleFormat: TWAVEFORMATEX;

procedure sfx_init;
var
  hres: HRESULT;
  dsbd: DSBUFFERDESC;
  i: integer;
  offset: Integer;
begin
  offset := 0;
  for i := 0 to MAX_SOUNDS - 1 do
  begin
    sound_offsets_tbl[i] := offset;
    offset := offset + sound_sizes_tbl[i];
  end;

  hres := DirectSoundCreate(nil, pDS, nil);
  if hres <> DS_OK then
  begin
    pDS := nil;
    print_warning('sfx_init(): DirectSoundCreate Failed, Result = %d', [hres]);
    Exit;
  end;

  hres := pDS.SetCooperativeLevel(sdl2_get_window_handle, DSSCL_PRIORITY);
  if hres <> DS_OK then
    print_error('sfx_init(): DirectSound.SetCooperativeLevel Failed, Result = %d',
      [hres]);

  SampleFormat.wFormatTag := WAVE_FORMAT_PCM;
  SampleFormat.nChannels := 1;
  SampleFormat.cbSize := 0;
  SampleFormat.nBlockAlign := 2;
  SampleFormat.nSamplesPerSec := 11025;
  SampleFormat.nAvgBytesPerSec := 22050;
  SampleFormat.wBitsPerSample := 16;

  memset(@dsbd, 0, SizeOf(DSBUFFERDESC));
  dsbd.dwSize := SizeOf(DSBUFFERDESC);
  dsbd.dwFlags := DSBCAPS_PRIMARYBUFFER;
  dsbd.dwBufferBytes := 0;
  dsbd.lpwfxFormat := nil;

  hres := pDS.CreateSoundBuffer(dsbd, pDSBPrimary, nil);
  if hres <> DS_OK then
  begin
    print_warning('sfx_init(): Unable to access primary sound buffer, Result = %d', [hres]);
    pDSBPrimary := nil;
  end
  else
  begin
    hres := pDSBPrimary.SetFormat(SampleFormat);
    if hres <> DS_OK then
      print_warning('sfx_init(): Unable to set primary sound buffer format, Result = %d',
        [hres]);
    pDSBPrimary.Play(0, 0, DSBPLAY_LOOPING);
  end;

  for i := 0 to NUM_CHANNELS - 1 do
    ChannelBuffers[i] := nil;

  for i := 0 to MAX_SOUNDS - 1 do
    SFX_PARMS[i].data := nil;
end;

procedure sfx_kill_channel(channel: integer);
begin
  if pDS <> nil then
  begin
    if ChannelBuffers[channel] <> nil then
    begin
      ChannelBuffers[channel].Stop;
      ClearInterface(IInterface(ChannelBuffers[channel]));
    end;
  end;
end;

procedure sfx_done;
var
  i: integer;
begin
  if pDS <> nil then
  begin
    for i := 0 to NUM_CHANNELS - 1 do
      sfx_kill_channel(i);
  end;

  if pDSBPrimary <> nil then
    ClearInterface(IInterface(pDSBPrimary));

  if pDS <> nil then
    ClearInterface(IInterface(pDS));
end;

function sfx_is_channel_playing(channel: integer): boolean;
var
  status: LongWord;
begin
  if pDS = nil then
  begin
    Result := False;
    Exit;
  end;

  if ChannelBuffers[channel] = nil then
  begin
    Result := False;
    Exit;
  end;

  if not ChannelActive[channel] then
  begin
    Result := False;
    Exit;
  end;

  ChannelBuffers[channel].GetStatus(status);
  if status and DSBSTATUS_PLAYING <> 0 then
    Result := True
  else
  begin
    ChannelActive[channel] := False;
    Result := False;
  end;
end;

const
  vulumetrans: array[0..15] of integer = (
      0,  96, 128, 168, 186, 200, 212, 222,
    230, 237, 243, 248, 250, 252, 254, 255
  );

  vulumetransshift = 8;

function sfx_adjust_pan(const sep: integer): integer;
begin
  Result := DSBPAN_CENTER + sep; { +
    (DSBPAN_RIGHT - DSBPAN_LEFT) * (sep * sep - 128 * 128) div
      (4 * 128 * 128);      }
end;

function sfx_adjust_volume(const vol: integer): integer;
begin
  Result := DSBVOLUME_MAX;
end;

procedure sfx_update_sound_params(handle: integer; vol: integer; sep: integer);
var
  channel: integer;
  dsb: LPDIRECTSOUNDBUFFER;
begin
  if pDS = nil then
    Exit;

  for channel := 0 to NUM_CHANNELS - 1 do
  begin
    if sfx_is_channel_playing(channel) and (channelhandles[channel] = handle) then
    begin
      dsb := ChannelBuffers[channel];
      dsb.SetPan(sfx_adjust_pan(sep));
      dsb.SetVolume(sfx_adjust_volume(vol));
      Exit;
    end;
  end;
end;

function sfx_restart_channel(channel: integer; vol: integer; sep: integer): integer;
var
  dsb: LPDIRECTSOUNDBUFFER;
begin
  if pDS = nil then
  begin
    Result := HandleCount;
    Inc(HandleCount);
    Exit;
  end;

  ChannelActive[channel] := True;
  dsb := ChannelBuffers[channel];
  if dsb = nil then
    print_error('sfx_restart_channel(): Restarting dead sound at channel %d', [channel]);

  dsb.Stop;
  dsb.SetCurrentPosition(0);
  dsb.SetPan(sfx_adjust_pan(sep));
  dsb.SetVolume(sfx_adjust_volume(vol));
  dsb.Play(0, 0, 0);
  channelhandles[channel] := HandleCount;
  Result := HandleCount;
  Inc(HandleCount);
end;

procedure SetSfxFormat(const sfxid: integer);
begin
  SFX_PARMS[sfxid].len := sound_sizes_tbl[sfxid];
  SFX_PARMS[sfxid].freq := 8000;
  SFX_PARMS[sfxid].samples := 8;
  SFX_PARMS[sfxid].data := @g_res.samples[sound_offsets_tbl[sfxid]];
end;

function sfx_start_sound(id: integer; vol: integer; sep: integer): integer;
var
  channel: integer;
  dsb: LPDIRECTSOUNDBUFFER;
  hres: HRESULT;
  dsbd: DSBUFFERDESC;
  oldchannel: integer;
  oldhandle: integer;
  freechannel: integer;
  p: pointer;
  p2: pointer;
  s: LongWord;
  s2: LongWord;
begin
  if pDS = nil then
  begin
    Result := HandleCount;
    Inc(HandleCount);
    Exit;
  end;

  oldhandle := 0;
  oldchannel := 0;
  freechannel := NUM_CHANNELS;
  for channel := 0 to NUM_CHANNELS - 1 do
  begin
    if ChannelBuffers[channel] <> nil then
    begin
      if (channelids[channel] = id) and not sfx_is_channel_playing(channel) then
      begin
        Result := sfx_restart_channel(channel, vol, sep);
        Exit;
      end;
      if HandleCount - channelhandles[channel] > oldhandle then
      begin
        oldhandle := HandleCount - channelhandles[channel];
        oldchannel := channel;
      end;
    end
    else
      freechannel := channel;
  end;

  if freechannel <> 0 then
    channel := freechannel
  else
    channel := oldchannel;
  SetSfxFormat(id);
  memset(@dsbd, 0, SizeOf(DSBUFFERDESC));
  dsbd.dwSize := Sizeof(DSBUFFERDESC);
  dsbd.dwFlags := DSBCAPS_CTRLVOLUME or DSBCAPS_CTRLFREQUENCY or
    DSBCAPS_CTRLPAN or DSBCAPS_GETCURRENTPOSITION2 or DSBCAPS_STATIC;
  dsbd.dwBufferBytes := SFX_PARMS[id].len;
  SampleFormat.nBlockAlign := SampleFormat.nChannels * SampleFormat.wBitsPerSample div 8;
  SampleFormat.cbSize := 0;
  dsbd.lpwfxFormat := @SampleFormat;

  hres := pDS.CreateSoundBuffer(dsbd, dsb, nil);
  if hres <> DS_OK then
    print_error('CreateSoundBuffer() failed, Result = %d', [hres]);

  hres := dsb.Lock(0, SFX_PARMS[id].len, p, s, p2, s2, 0);
  if hres <> DS_OK then
    print_error('SoundBuffer.Lock() failed, Result = %d', [hres]);

  memcpy(p, SFX_PARMS[id].data, s);
  hres := dsb.Unlock(p, s, p2, s2);
  if hres <> DS_OK then
    print_error('SoundBuffer.Unlock() failed, Result = %d', [hres]);

  ChannelBuffers[channel] := dsb;
  channelids[channel] := id;
  Result := sfx_restart_channel(channel, vol, sep);
end;

procedure sfx_stop_sound(handle: integer);
var
  channel: integer;
begin
  if pDS = nil then
    Exit;

  for channel := 0 to NUM_CHANNELS - 1 do
  begin
    if sfx_is_channel_playing(channel) and (channelhandles[channel] = handle) then
    begin
      ChannelBuffers[channel].Stop;
      ChannelActive[channel] := False;
    end;
  end;
end;

function sfx_is_sound_playing(handle: integer): boolean;
var
  channel: integer;
begin
  if pDS = nil then
  begin
    Result := False;
    Exit;
  end;

  for channel := 0 to NUM_CHANNELS - 1 do
  begin
    if (channelhandles[channel] = handle) and sfx_is_channel_playing(channel) then
    begin
      Result := True;
      Exit;
    end;
  end;
  Result := False;
end;

end.

