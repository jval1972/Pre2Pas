unit io;

interface

uses
  basetypes;
  
var
  _std_out, _std_err, _std_debug: TextFile;

const
  s_out = 'stdout.txt';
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
  DBG_FILEIO = 2;
  DBG_RESOURCE = 4;
  DBG_MIXER = 8;
  DBG_SYSTEM = 16;
  DBG_UNPACK = 32;
  DBG_SCREEN = 64;
  DBG_SOUND = 128;

var
  g_debug_mask: int32_t = 0;

function CheckParam(const parm: string): Integer;

function CheckParamOpt(const parm: string; var Value: string): Integer; overload;

function CheckParamOpt(const parm: string; var Value1, Value2: string): Integer; overload;

function CheckParamOpt(const parm: string; var Value: Integer): Integer; overload;

function CheckParamOpt(const parm: string; const split: Char; var Value1, Value2: Integer): Integer; overload;

procedure read_alphabetic(var seq: string255_t; const c: Char);

procedure read_code(var seq: string255_t; const c: Char);

const
  CODE_LEN = 4;

implementation

uses
  Windows,
  SysUtils,
  sys_win,
  util;

procedure print_debug(const debug_channel: int32_t; const msg: string;
  const args: array of const);
begin
  if g_debug_mask and debug_channel <> 0 then
    WriteLn(_std_debug, Format(msg, args));
end;

procedure print_error(const msg: string; const args: array of const);
begin
  WriteLn(_std_err, 'Error: ', Format(msg, args));
  ShowMessageBox(Format(msg, args), 'Error', MB_OK or MB_ICONHAND);
  Halt(1);
end;

procedure print_warning(const msg: string; const args: array of const);
begin
  WriteLn(_std_err, 'Warning: ', Format(msg, args));
end;

procedure print_info(const msg: string; const args: array of const);
begin
  WriteLn(_std_out, Format(msg, args));
end;

function fmt(const msg: string; const args: array of const): string;
begin
  Result := Format(msg, args);
end;

function CheckParam(const parm: string): Integer;
var
  i: Integer;
  uparm: string;
begin
  uparm := UpperCase(parm);
  for i := 0 to ParamCount do
    if uparm = UpperCase(ParamStr(i)) then
    begin
      Result := i;
      Exit;
    end;
  Result := -1;
end;

function CheckParamOpt(const parm: string; var Value: string): Integer;
begin
  Result := CheckParam(parm);
  if (Result > 0) and (Result < ParamCount) then
    Value := ParamStr(Result + 1);
end;

function CheckParamOpt(const parm: string; var Value1, Value2: string): Integer;
begin
  Result := CheckParam(parm);
  if (Result > 0) and (Result < ParamCount - 1) then
  begin
    Value1 := ParamStr(Result + 1);
    Value2 := ParamStr(Result + 2);
  end;
end;

function CheckParamOpt(const parm: string; var Value: Integer): Integer;
var
  s: string;
  newv, c: Integer;
begin
  s := '';
  Result := CheckParamOpt(parm, s);
  if s <> '' then
  begin
    Val(s, newv, c);
    if c = 0 then
      Value := newv;
  end;
end;

function CheckParamOpt(const parm: string; const split: Char; var Value1, Value2: Integer): Integer;
var
  s1, s2: string;
  newv1, newv2, c1, c2, p: Integer;

  function _check_values: Boolean;
  begin
    if (s1 <> '') and (s2 <> '') then
    begin
      Val(s1, newv1, c1);
      Val(s2, newv2, c2);
      if (c1 = 0) and (c2 = 0) then
      begin
        Value1 := newv1;
        Value2 := newv2;
        Result := True;
        Exit;
      end;
    end;
    Result := False;
  end;

begin
  s1 := '';
  s2 := '';
  Result := CheckParamOpt(parm, s1, s2);
  if _check_values then
    Exit;

  if s1 = '' then
    Result := CheckParamOpt(parm, s1);
  if s1 <> '' then
  begin
    p := Pos(split, s1);
    s2 := '';
    for c1 := p + 1 to Length(s1) do
      s2 := s2 + s1[c1];
    SetLength(s1, p - 1);
    if _check_values then
      Exit;
  end;

  Result := -1;
end;

procedure read_alphabetic(var seq: string255_t; const c: Char);
var
  i: Integer;
begin
  if c = #8 then
  begin
    if Length(seq) > 0 then
      SetLength(seq, Length(seq) - 1);
    Exit;
  end;

  if (c in NUMBERS) or (c in ALPHABETIC) then
  begin
    if Length(seq) = 255 then
    begin
      for i := 2 to 255 do
        seq[i - 1] := seq[i];
      seq[255] := c
    end
    else
      seq := seq + c;
  end;
end;

procedure read_code(var seq: string255_t; const c: Char);
begin
  if c = #8 then
  begin
    if Length(seq) > 0 then
      SetLength(seq, Length(seq) - 1);
    Exit;
  end;

  if c in HEXNUMBERS then
  begin
    if Length(seq) >= CODE_LEN then
      Exit;
    seq := seq + c;
  end;
end;

var
  path: string;

initialization

  path := BaseDefault + 'data\';
  if not DirectoryExists(path) then
    MkDir(path);
  path := path + 'logs\';
  if not DirectoryExists(path) then
    MkDir(path);

  AssignFile(_std_out, path + s_out);
  Rewrite(_std_out);
  AssignFile(_std_err, path + s_err);
  Rewrite(_std_err);
  AssignFile(_std_debug, path + s_debug);
  Rewrite(_std_debug);

  {$IFDEF DEBUG}
  g_debug_mask := $FFFF;
  {$ENDIF}

finalization
  CloseFile(_std_out);
  CloseFile(_std_err);
  CloseFile(_std_debug);

end.
