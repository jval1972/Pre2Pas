(*
  MikMod sound library
  (c) 1998, 1999 Miodrag Vallat and others - see file AUTHORS for
  complete list.

  This library is free software; you can redistribute it and/or modify
  it under the terms of the GNU Library General Public License as
  published by the Free Software Foundation; either version 2 of
  the License, or (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU Library General Public License for more details.

  You should have received a copy of the GNU Library General Public
  License along with this library; if not, write to the Free Software
  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
  02111-1307, USA.
*)

(*==============================================================================

  MikMod sound library import unit

  Translated by Jörg Mensmann 09.01.99 last edited 15.02.99

==============================================================================*)

unit mikmod;

interface

uses
  Windows, DirectX;

(*
 *  ========== Library version
 *)
const
  LIBMIKMOD_VERSION_MAJOR = 3;
  LIBMIKMOD_VERSION_MINOR = 1;
  LIBMIKMOD_REVISION = 5;

  LIBMIKMOD_VERSION =
    (LIBMIKMOD_VERSION_MAJOR shl 16) or
    (LIBMIKMOD_VERSION_MINOR shl 8) or
    (LIBMIKMOD_REVISION);

var
  MikMod_GetVersion: function: longint; cdecl;

(*
 *  ========== Platform independent-type definitions
 *)
type
  SBYTE = shortint;        // 1 byte, signed
  UBYTE = byte;            // 1 byte, unsigned
  SWORD = smallint;        // 2 bytes, signed
  UWORD = word;            // 2 bytes, unsigned
  SLONG = longint;         // 4 bytes, signed
  ULONG = longint;         // 4 bytes, unsigned
  BOOL = longbool;         // 0=false, <>0 true

(*
 *  ========== Error codes
 *)

type
  mmErrors = (
    MMERR_EMPTY,
    MMERR_OPENING_FILE,
    MMERR_OUT_OF_MEMORY,

    MMERR_SAMPLE_TOO_BIG,
    MMERR_OUT_OF_HANDLES,
    MMERR_UNKNOWN_WAVE_TYPE,

    MMERR_LOADING_PATTERN,
    MMERR_LOADING_TRACK,
    MMERR_LOADING_HEADER,
    MMERR_LOADING_SAMPLEINFO,
    MMERR_NOT_A_MODULE,
    MMERR_NOT_A_STREAM,
    MMERR_MED_SYNTHSAMPLES,
    MMERR_ITPACK_INVALID_DATA,

    MMERR_DETECTING_DEVICE,
    MMERR_INVALID_DEVICE,
    MMERR_INITIALIZING_MIXER,
    MMERR_OPENING_AUDIO,
    MMERR_16BIT_ONLY,
    MMERR_NON_BLOCK,

    MMERR_AF_AUDIO_PORT,

    MMERR_AIX_CONFIG_INIT,
    MMERR_AIX_CONFIG_CONTROL,
    MMERR_AIX_CONFIG_START,

    MMERR_HP_SETSAMPLESIZE,
    MMERR_HP_SETSPEED,
    MMERR_HP_CHANNELS,
    MMERR_HP_AUDIO_OUTPUT,
    MMERR_HP_AUDIO_DESC,
    MMERR_HP_GETGAINS,
    MMERR_HP_SETGAINS,
    MMERR_HP_BUFFERSIZE,

    MMERR_OSS_SETFRAGMENT,
    MMERR_OSS_SETSAMPLESIZE,
    MMERR_OSS_SETSTEREO,
    MMERR_OSS_SETSPEED,

    MMERR_SGI_SPEED,
    MMERR_SGI_16BIT,
    MMERR_SGI_8BIT,
    MMERR_SGI_STEREO,
    MMERR_SGI_MONO,

    MMERR_SUN_INIT,
    MMERR_SUN_16BIT_ULAW,

    MMERR_OS2_MIXSETUP,
    MMERR_OS2_SEMAPHORE,
    MMERR_OS2_TIMER,
    MMERR_OS2_THREAD,

    MMERR_MAX);

(*
 *  ========== Error handling
 *)

var
  MikMod_strerror: function (err: integer): PChar; cdecl;

(*
 *  ========== Library initialization and core functions
 *)

  MikMod_RegisterAllDrivers: procedure cdecl;

  MikMod_InfoDriver: function: PChar; cdecl;

  MikMod_Init: function: BOOL; cdecl;
  MikMod_Exit: procedure cdecl;
  MikMod_Reset: function: BOOL; cdecl;
  MikMod_SetNumVoices: function(a, b: integer): BOOL; cdecl;
  MikMod_Active: function: BOOL; cdecl;
  MikMod_EnableOutput: function: BOOL; cdecl;
  MikMod_DisableOutput: procedure cdecl;
  MikMod_Update: procedure cdecl;

(*
 *  ========== Samples
 *)

const
  // Sample playback should not be interrupted
  SFX_CRITICAL = 1;

  // Sample format [loading and in-memory] flags:
  SF_16BITS = $0001;
  SF_STEREO = $0002;
  SF_SIGNED = $0004;
  SF_BIG_ENDIAN = $0008;
  SF_DELTA = $0010;
  SF_ITPACKED = $0020;

  SF_FORMATMASK = $003F;

  // General Playback flags

  SF_LOOP = $0040;
  SF_BIDI = $0080;
  SF_REVERSE = $0100;
  SF_SUSTAIN = $0200;

  SF_PLAYBACKMASK = $03C0;

  // Module-only Playback Flags

  SF_OWNPAN = $0400;
  SF_UST_LOOP = $0800;

  SF_EXTRAPLAYBACKMASK = $0C00;

  // Panning constants
  PAN_LEFT = 0;
  PAN_CENTER = 128;
  PAN_RIGHT = 255;
  PAN_SURROUND = 512;  // panning value for Dolby Surround

(*
 *  ========== Module loaders
 *)

var
  MikMod_InfoLoader: function: PChar; cdecl;
  MikMod_RegisterAllLoaders: procedure cdecl;

(*
 *  ========== Module player
 *)
type
  PMODULE = Pointer;

var
  Player_LoadFP: function(f: integer; MaxVoices: integer; b: BOOL): PMODULE; cdecl;
  Player_Load: function(Filename: PChar; MaxVoices: integer; b: BOOL): PMODULE; cdecl;
  Player_LoadTitle: function(Title: PChar): PChar; cdecl;
  Player_Free: procedure(module: PMODULE); cdecl;
  Player_Start: procedure(module: PMODULE); cdecl;
  Player_Active: function: BOOL; cdecl;
  Player_Stop: procedure cdecl;
  Player_TogglePause: procedure cdecl;
  Player_Paused: function: BOOL; cdecl;
  Player_Muted: function(u: UBYTE): BOOL; cdecl;
  Player_SetVolume: procedure(vol: SWORD); cdecl;
  Player_GetModule: function: PMODULE; cdecl;
  Player_Unmute: procedure(s: SLONG); cdecl;
  Player_Mute: procedure(s: SLONG); cdecl;
  Player_ToggleMute: procedure (s: SLONG); cdecl;

const
  MUTE_EXCLUSIVE = 32000;
  MUTE_INCLUSIVE = 32001;

(*
 *  ========== Drivers
 *)

const
  MD_MUSIC = 0;
  MD_SNDFX = 1;

const
  MD_HARDWARE = 0;
  MD_SOFTWARE = 1;

  // Mixing flags

  (* These ones take effect only after MikMod_Init or MikMod_Reset *)
  DMODE_16BITS = 1;(* enable 16 bit output *)
  DMODE_STEREO = 2;(* enable stereo output *)
  DMODE_SOFT_SNDFX = 4;(* Process sound effects via software mixer *)
  DMODE_SOFT_MUSIC = 8;(* Process music via software mixer *)
  DMODE_HQMIXER = 16;(* Use high-quality (slower) software mixer *)
  (* These take effect immediately. *)
  DMODE_SURROUND = 16;(* enable surround sound *)
  DMODE_INTERP = 32;(* enable interpolation *)
  DMODE_REVERSE = 64;(* reverse stereo *)

var
(* Threaded playing routines *)
  Player_Start_threaded: procedure (module: PMODULE); cdecl;

(* functions for exporting variables through a DLL *)
  set_MikMod_errno: procedure (errno: integer); cdecl;
  get_MikMod_errno: function: integer; cdecl;
  set_md_volume: procedure(vol: UBYTE); cdecl;
  get_md_volume: function: UBYTE; cdecl;
  set_md_musicvolume: procedure(vol: UBYTE); cdecl;
  get_md_musicvolume: function: UBYTE; cdecl;
  set_md_sndfxvolume: procedure(vol: UBYTE); cdecl;
  get_md_sndfxvolume: function: UBYTE; cdecl;
  set_md_reverb: procedure(rev: UBYTE); cdecl;
  get_md_reverb: function: UBYTE; cdecl;
  set_md_pansep: procedure(pan: UBYTE); cdecl;
  get_md_pansep: function: UBYTE; cdecl;
  set_md_device: procedure(dev: UWORD); cdecl;
  get_md_device: function: UWORD; cdecl;
  set_md_mixfreq: procedure(freq: UWORD); cdecl;
  get_md_mixfreq: function: UWORD; cdecl;
  set_md_mode: procedure(mode: UWORD); cdecl;
  get_md_mode: function: UWORD; cdecl;

type
  LPDIRECTSOUND = ^IDIRECTSOUND;
  LPDIRECTSOUNDBUFFER = ^IDIRECTSOUNDBUFFER;

var
  set_ds: procedure(ds: LPDIRECTSOUND); cdecl;
  set_dsbprimary: procedure(b: LPDIRECTSOUNDBUFFER); cdecl;
  set_ds_hwnd: procedure(wnd: HWND); cdecl;
  set_ds_buffersize: procedure(size: integer); cdecl;

  MikWin_Init: function(mixfreq: UWORD; stereo, bits16, interpolation: BOOL; wnd: THandle; buffersize: integer): BOOL; cdecl;
  MikWin_Free: procedure cdecl;
  MikWin_Load: function(filename: PChar): BOOL; cdecl;
  MikWin_Play: procedure(loop: BOOL); cdecl;
  MikWin_Stop: procedure cdecl;
  MikWin_Pause: procedure cdecl;
  MikWin_Paused: function: BOOL; cdecl;
  MikWin_Update: procedure cdecl;
  MikWin_Playing: function: BOOL; cdecl;
  MikWin_GetModule: function: PMODULE; cdecl;
  MikWin_GetErrorText: function: PChar; cdecl;

//==============================================================================
//
// MikWin_LoadLibrary
//
//==============================================================================
function MikWin_LoadLibrary: boolean;

//==============================================================================
//
// MikWin_FreeLibrary
//
//==============================================================================
procedure MikWin_FreeLibrary;

implementation

uses
  BTMemoryModule, mikmodlib;

var
  mw_MemoryModule: PBTMemoryModule;

//==============================================================================
//
// MikWin_LoadLibrary
//
//==============================================================================
function MikWin_LoadLibrary: boolean;
begin
  mw_MemoryModule := BTMemoryLoadLibary(@_MIKWIN, _MIKWIN_SIZE);
  if mw_MemoryModule = nil then
  begin
    Result := False;
    Exit;
  end;

  @MikMod_GetVersion := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_GetVersion');
  @MikMod_strerror := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_strerror');
  @MikMod_RegisterAllDrivers := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_RegisterAllDrivers');
  @MikMod_InfoDriver := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_InfoDriver');
  @MikMod_Init := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_Init');
  @MikMod_Exit := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_Exit');
  @MikMod_Reset := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_Reset');
  @MikMod_SetNumVoices := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_SetNumVoices');
  @MikMod_Active := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_Active');
  @MikMod_EnableOutput := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_EnableOutput');
  @MikMod_DisableOutput := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_DisableOutput');
  @MikMod_Update := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_Update');
  @MikMod_InfoLoader := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_InfoLoader');
  @MikMod_RegisterAllLoaders := BTMemoryGetProcAddress(mw_MemoryModule, 'MikMod_RegisterAllLoaders');
  @Player_LoadFP := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_LoadFP');
  @Player_Load := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Load');
  @Player_LoadTitle := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_LoadTitle');
  @Player_Free := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Free');
  @Player_Start := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Start');
  @Player_Active := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Active');
  @Player_Stop := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Stop');
  @Player_TogglePause := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_TogglePause');
  @Player_Paused := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Paused');
  @Player_Muted := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Muted');
  @Player_SetVolume := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_SetVolume');
  @Player_GetModule := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_GetModule');
  @Player_Unmute := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Unmute');
  @Player_Mute := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Mute');
  @Player_ToggleMute := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_ToggleMute');
  @Player_Start_threaded := BTMemoryGetProcAddress(mw_MemoryModule, 'Player_Start_threaded');
  @set_MikMod_errno := BTMemoryGetProcAddress(mw_MemoryModule, 'set_MikMod_errno');
  @get_MikMod_errno := BTMemoryGetProcAddress(mw_MemoryModule, 'get_MikMod_errno');
  @set_md_volume := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_volume');
  @get_md_volume := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_volume');
  @set_md_musicvolume := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_musicvolume');
  @get_md_musicvolume := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_musicvolume');
  @set_md_sndfxvolume := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_sndfxvolume');
  @get_md_sndfxvolume := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_sndfxvolume');
  @set_md_reverb := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_reverb');
  @get_md_reverb := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_reverb');
  @set_md_pansep := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_pansep');
  @get_md_pansep := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_pansep');
  @set_md_device := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_device');
  @get_md_device := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_device');
  @set_md_mixfreq := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_mixfreq');
  @get_md_mixfreq := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_mixfreq');
  @set_md_mode := BTMemoryGetProcAddress(mw_MemoryModule, 'set_md_mode');
  @get_md_mode := BTMemoryGetProcAddress(mw_MemoryModule, 'get_md_mode');
  @set_ds := BTMemoryGetProcAddress(mw_MemoryModule, 'set_ds');
  @set_dsbprimary := BTMemoryGetProcAddress(mw_MemoryModule, 'set_dsbprimary');
  @set_ds_hwnd := BTMemoryGetProcAddress(mw_MemoryModule, 'set_ds_hwnd');
  @set_ds_buffersize := BTMemoryGetProcAddress(mw_MemoryModule, 'set_ds_buffersize');
  @MikWin_Init := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Init');
  @MikWin_Free := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Free');
  @MikWin_Load := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Load');
  @MikWin_Play := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Play');
  @MikWin_Stop := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Stop');
  @MikWin_Pause := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Pause');
  @MikWin_Paused := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Paused');
  @MikWin_Update := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Update');
  @MikWin_Playing := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_Playing');
  @MikWin_GetModule := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_GetModule');
  @MikWin_GetErrorText := BTMemoryGetProcAddress(mw_MemoryModule, 'MikWin_GetErrorText');

  Result := True;
end;

//==============================================================================
//
// MikWin_FreeLibrary
//
//==============================================================================
procedure MikWin_FreeLibrary;
begin
  if mw_MemoryModule <> nil then
    BTMemoryFreeLibrary(mw_MemoryModule);
end;

end.
