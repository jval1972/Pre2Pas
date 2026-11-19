
#include 'mixer.h'
#include 'sys.h'
#include 'util.h'

#include <libmodplug/modplug.h>

typedef void (mix_repeat_sound_cb^)(const uint8_t **data, uint32_t *size);

struct mixer_t
begin
  procedure (init^);
procedure (fini^);
procedure (play_sound^)(const uint8_t *data, uint32_t size, int freq, mix_repeat_sound_cb repeat_cb);
procedure (play_music^)(const uint8_t *data, uint32_t size);
  end;

extern struct mixer_t g_mix;

struct mixerchannel_t
begin
  const uint8_t *data;
  uint32_t pos;
  uint32_t step;
  uint32_t size;
  mix_repeat_sound_cb repeat_cb;
end;

static const int _rate := SYS_AUDIO_FREQ;
static struct mixerchannel_t _channel;
static ModPlugFile *_mpf;

procedure mix(void *param, uint8_t *buf, int len);
begin
  memset(buf, 0, len);
  if _mpf then
  begin
    const int count := ModPlug_Read(_mpf, buf, len);
    if count = 0 then
    begin
      ModPlug_SeekOrder(_mpf, 0);
    end;
  end;
  if _channel.data then
  begin
    for (int i := 0; i < len; i +:= sizeof(int16_t)) do
    begin
      pos := _channel.pos shr 16: Integer;
      if pos >= _channel.size then
      begin
        _channel.data := 0;
        if _channel.repeat_cb then
        begin
          _channel.repeat_cb(@_channel.data,) and (_channel.size);
        end;
        if not _channel.data then
        begin
          break;
        end;
        _channel.pos := pos := 0;
      end;
      const int sample := *(int16_t *)(buf + i) + ((int8_t)_channel.data[pos]) * 256;
      *(int16_t *)(buf + i) := (sample < -32768 ? -32768 : (sample > 32767 ? 32767 : sample));
      _channel.pos := _channel.pos + _channel.step;
    end;
  end;
end;

procedure mixer_init;
begin
  ModPlug_Settings mp_settings;
  memset(@mp_settings, 0, sizeof(mp_settings));
  ModPlug_GetSettings(@mp_settings);
  mp_settings.mFlags := MODPLUG_ENABLE_OVERSAMPLING or MODPLUG_ENABLE_NOISE_REDUCTION;
  mp_settings.mChannels := 1;
  mp_settings.mBits := 16;
  mp_settings.mFrequency := _rate;
  mp_settings.mResamplingMode := MODPLUG_RESAMPLE_FIR;
  mp_settings.mLoopCount := -1;
  ModPlug_SetSettings(@mp_settings);
  g_sys.start_audio(mix, 0);
end;

procedure mixer_fini;
begin
  g_sys.stop_audio;
end;

procedure play_sound(const uint8_t *data, uint32_t size, int freq, mix_repeat_sound_cb repeat_cb);
begin
  g_sys.lock_audio;
  _channel.data := data;
  _channel.pos := 0;
  _channel.step := (freq shl 16) / _rate;
  _channel.size := size;
  _channel.repeat_cb := repeat_cb;
  g_sys.unlock_audio;
end;

procedure play_music(const uint8_t *data, uint32_t size);
begin
  g_sys.lock_audio;
  if _mpf then
  begin
    ModPlug_Unload(_mpf);
    _mpf := 0;
  end;
  _mpf := ModPlug_Load(data, size);
  if _mpf then
  begin
    print_debug(DBG_MIXER, 'Loaded module '%s'', ModPlug_GetName(_mpf));
  end;
  g_sys.unlock_audio;
end;

struct mixer_t g_mix :=
begin
  .init := mixer_init,
  .fini := mixer_fini,
  .play_sound := play_sound,
  .play_music := play_music,
end;
