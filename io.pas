unit io;

interface

var
  _std_out, _std_err, _std_debug: TextFile;

const
  s_out = 'strout.txt';
  s_err = 'stderr.txt';
  s_debug = 'stddebug.txt';

implementation

initialization

  AssignFile(_std_out, s_out);
  Rewrite(_std_out);
  AssignFile(_std_err, s_err);
  Rewrite(_std_err);
  AssignFile(_std_debug, s_debug);
  Rewrite(_std_debug);

finalization
  Closefile(_std_out);
  Closefile(_std_err);
  Closefile(_std_debug);

end.
