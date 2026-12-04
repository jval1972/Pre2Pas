unit mixer;

interface

implementation

end.


//#include 'mixer.h'
//#include 'sys.h'
//#include 'util.h'
//
//#include <libmodplug/modplug.h>
//
//typedef void (mix_repeat_sound_cb^)(const uint8_t **data, uint32_t *size);
//
//struct mixer_t
//begin
//  procedure (init^);
//procedure (fini^);
//procedure (play_sound^)(const uint8_t *data, uint32_t size, int freq, mix_repeat_sound_cb repeat_cb);
//procedure (play_music^)(const uint8_t *data, uint32_t size);
//  end;
//
//extern struct mixer_t g_mix;
//
//struct mixerchannel_t
//begin
//  const uint8_t *data;
//  pos: uint32_t;
//  step: uint32_t;
//  size: uint32_t;
//  mix_repeat_sound_cb repeat_cb;
//end;
//
//static const int _rate := SYS_AUDIO_FREQ;
//static struct mixerchannel_t _channel;
//static ModPlugFile *_mpf;
//
//procedure mix(param: Pointer; buf: ^uint8_t; len: Integer);
//begin
//  memset(buf, 0, len);
//  if _mpf then
//  begin
//    const int count := ModPlug_Read(_mpf, buf, len);
//    if count = 0 then
//      ModPlug_SeekOrder(_mpf, 0);
//  end;
//  if _channel.data then
//  begin
//    for (int i := 0; i < len; i +:= SizeOf(int16_t)) do
//    begin
//      pos: Integer;
//      pos := _channel.pos shr 16;
//      if pos >= _channel.size then
//      begin
//        _channel.data := 0;
//        if _channel.repeat_cb then
//          _channel.repeat_cb(@_channel.data, @_channel.size);
//        if not _channel.data then
//          Break;
//        _channel.pos := pos := 0;
//      end;
//      const int sample := *(int16_t *)(buf + i) + ((int8_t)_channel.data[pos]) * 256;
//      *(int16_t *)(buf + i) := (sample < -32768 ? -32768 : (sample > 32767 ? 32767 : sample));
//      _channel.pos := _channel.pos + _channel.step;
//    end;
//  end;
//end;
//
//procedure mixer_init;
//begin
//  ModPlug_Settings mp_settings;
//  memset(@mp_settings, 0, SizeOf(mp_settings));
//  ModPlug_GetSettings(@mp_settings);
//  mp_settings.mFlags := MODPLUG_ENABLE_OVERSAMPLING or MODPLUG_ENABLE_NOISE_REDUCTION;
//  mp_settings.mChannels := 1;
//  mp_settings.mBits := 16;
//  mp_settings.mFrequency := _rate;
//  mp_settings.mResamplingMode := MODPLUG_RESAMPLE_FIR;
//  mp_settings.mLoopCount := -1;
//  ModPlug_SetSettings(@mp_settings);
//  g_sys.start_audio(mix, 0);
//end;
//
//procedure mixer_done;
//begin
//  g_sys.stop_audio;
//end;
//
//procedure play_sound(const data: ^uint8_t; size: uint32_t; freq: Integer; repeat_cb: mix_repeat_sound_cb);
//begin
//  g_sys.lock_audio;
//  _channel.data := data;
//  _channel.pos := 0;
//  _channel.step := (freq shl 16) / _rate;
//  _channel.size := size;
//  _channel.repeat_cb := repeat_cb;
//  g_sys.unlock_audio;
//end;
//
//procedure play_music(const data: ^uint8_t; size: uint32_t);
//begin
//  g_sys.lock_audio;
//  if _mpf then
//  begin
//    ModPlug_Unload(_mpf);
//    _mpf := 0;
//  end;
//  _mpf := ModPlug_Load(data, size);
//  if _mpf then
//    print_debug(DBG_MIXER, 'Loaded module '$27'%s'$27, ModPlug_GetName(_mpf));
//  g_sys.unlock_audio;
//end;
//
//struct mixer_t g_mix :=
//begin
//  .init := mixer_init,
//  .fini := mixer_done,
//  .play_sound := play_sound,
//  .play_music := play_music,
//end;

