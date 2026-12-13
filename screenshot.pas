unit screenshot;

interface

uses
  basetypes;

var
  doscreenshot: boolean = false;

procedure SaveScreenShot(const src: uint8_pa; const W, H, P: integer);

implementation

uses
  SysUtils,
  pngimage,
  io,
  util;

procedure Save_24_Bit_PNG(const filename: string; const buf: uint8_pa; const W, H, P: integer);
var
  png: TPngObject;
  r, c: integer;
  lpng, lsrc: uint8_pa;
begin
  png := TPngObject.CreateBlank(COLOR_RGB, 8, W, H);
  try
    for r := 0 to H - 1 do
    begin
      lpng := png.Scanline[r];
      lsrc := @buf[r * P];
      for c := 0 to W - 1 do
      begin
        lpng[c * 3] := lsrc[c * 4];
        lpng[c * 3 + 1] := lsrc[c * 4 + 1];
        lpng[c * 3 + 2] := lsrc[c * 4 + 2];
      end;
    end;
    png.SaveToFile(filename);
  finally
    png.Free;
  end;
end;

procedure SaveScreenShot(const src: uint8_pa; const W, H, P: integer);
var
  imgname, shortname: string;
  dir: string;
begin
  DateTimeToString(shortname, 'yyyymmdd_hhnnsszzz', Now);
  dir := BaseDefault + 'data\';
  if not DirectoryExists(dir) then
    MkDir(dir);
  dir := dir + 'ScreenShots\';
  if not DirectoryExists(dir) then
    MkDir(dir);
  shortname := 'pre2_' + shortname + '.png';
  imgname := dir + shortname;
  Save_24_Bit_PNG(imgname, src, W, H, P);
  print_info('Screenshot saved at %s', [shortname]);
  doscreenshot := false;
end;

end.
