unit io;

interface

uses
  basetypes;
  
var
  _std_out, _std_err, _std_debug: TextFile;

const
  s_out = 'strout.txt';
  s_err = 'stderr.txt';
  s_debug = 'stddebug.txt';

procedure print_debug(const debug_channel: int32_t; const msg: string;
  const args: array of const);

procedure print_error(const msg: string; const args: array of const);

procedure print_warning(const msg: string; const args: array of const);

procedure print_info(const msg: string; const args: array of const);

function fmt(const msg: string; const args: array of const): string;

const
  DBG_GAME = 1;
  DBG_FILEIO = 1 shl 1;
  DBG_RESOURCE = 1 shl 2;
  DBG_MIXER = 1 shl 3;
  DBG_SYSTEM = 1 shl 4;
  DBG_UNPACK = 1 shl 5;
  DBG_SCREEN = 1 shl 6;
  DBG_SOUND = 1 shl 7;

var
  g_debug_mask: int32_t = 0;

implementation

uses
  SysUtils;

procedure print_debug(const debug_channel: int32_t; const msg: string;
  const args: array of const);
begin
  if g_debug_mask and debug_channel <> 0 then
    WriteLn(_std_debug, Format(msg, args));
end;

procedure print_error(const msg: string; const args: array of const);
begin
  WriteLn(_std_err, 'Error: ', Format(msg, args));
  Halt(1);
end;

procedure print_warning(const msg: string; const args: array of const);
begin
  WriteLn(_std_err, 'Warning: ', Format(msg, args));
end;

procedure print_info(const msg: string; const args: array of const);
begin
  WriteLn(_std_err, Format(msg, args));
end;

function fmt(const msg: string; const args: array of const): string;
begin
  Result := Format(msg, args);
end;

initialization

  AssignFile(_std_out, s_out);
  Rewrite(_std_out);
  AssignFile(_std_err, s_err);
  Rewrite(_std_err);
  AssignFile(_std_debug, s_debug);
  Rewrite(_std_debug);

  {$IFDEF DEBUG}
  g_debug_mask := $FFFF;
  {$ENDIF}

finalization
  CloseFile(_std_out);
  CloseFile(_std_err);
  CloseFile(_std_debug);

end.
