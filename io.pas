unit io;

interface

var
  _std_out, _std_err, _std_debug: TextFile;

const
  s_out = 'strout.txt';
  s_err = 'stderr.txt';
  s_debug = 'stddebug.txt';

procedure printDebug(const msg: string);

procedure printError(const msg: string);

procedure printWarning(const msg: string);

var
  debugEnabled: Boolean = False;

implementation

procedure printDebug(const msg: string);
begin
  if debugEnabled then
    WriteLn(_std_debug, msg);
end;

procedure printError(const msg: string);
begin
  WriteLn(_std_err, 'Error: ', msg);
end;

procedure printWarning(const msg: string);
begin
  WriteLn(_std_err, 'Warning: ', msg);
end;

initialization

  AssignFile(_std_out, s_out);
  Rewrite(_std_out);
  AssignFile(_std_err, s_err);
  Rewrite(_std_err);
  AssignFile(_std_debug, s_debug);
  Rewrite(_std_debug);

  {$IFDEF DEBUG}
  debugEnabled := True;
  {$ENDIF}

finalization
  Closefile(_std_out);
  Closefile(_std_err);
  Closefile(_std_debug);

end.
