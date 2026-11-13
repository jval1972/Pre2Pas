unit resources;

interface

const
  MAX_LEVEL_GATES     = 20;
  MAX_LEVEL_COLUMNS   = 15;
  MAX_LEVEL_BONUSES   = 80;
  MAX_LEVEL_ITEMS     = 70;
  MAX_LEVEL_PLATFORMS = 16;
  MAX_LEVEL_MONSTERS  = 150;

type
  level_gate_t = packed record
    EnterPos: Word;
    TileMapPos: Word;
    DstPos: Word;
    ScrollFlag: Byte;
  end;
  level_gate_p = ^level_gate_t;

  level_column_t = packed record
    TileMapPos: Word;
    W      : Byte;
    H      : Byte;
    TriggerPos: Word;
    TilesOffsetBuf: Word;
    YTarget: Byte;
    Unk9   : Byte;
  end;
  level_column_p = ^level_column_t;

  level_bonus_t = packed record
    TileNum0: Byte;
    TileNum1: Byte;
    Count: Byte;
    Pos: Word;
  end;
  level_bonus_p = ^level_bonus_t;

  level_item_t = packed record
    XPos: SmallInt;
    YPos: SmallInt;
    SprNum: Word;
    YDelta: ShortInt;
  end;
  level_item_p = ^level_item_t;

type
  level_platform_type8_t = packed record
    YVelocity: Byte;
    Unk8: Byte;
    Unk9: Byte;
    State: Byte;
    YDelta: Word;
    Counter: Byte;
  end;
  level_platform_type8_p= ^level_platform_type8_t;

  level_platform_other_t = packed record
    MaxVelocity: ShortInt;
    Unk9 : Byte;
    UnkA : Word;
    Counter: Word;
    Velocity: ShortInt;
  end;
  level_platform_other_p = ^level_platform_other_t;

  level_platform_t = packed record
    XPos: Word;
    YPos: Word;
    SprNum: Word;
    Flags: Byte;

    case Integer of
      0: (Type8: level_platform_type8_t);
      1: (Other: level_platform_other_t);
  end;
  level_platform_p = ^level_platform_t;

type
  level_monster_type2_t = packed record
    YRange: Byte;
    UnkE: ShortInt;
  end;
  level_monster_type2_p = ^level_monster_type2_t;

  level_monster_type3_t = packed record
    UnkD: Byte;
  end;
  level_monster_type3_p = ^level_monster_type3_t;

  level_monster_type4_t = packed record
    Radius: Byte;
    UnkE: Byte;
    Angle: Byte;
    AngleStep: Byte;
  end;
  level_monster_type4_p = ^level_monster_type4_t;

  level_monster_type5_t = packed record
    XRange: Byte;
    YRange: Byte;
    UnkF: Byte;
  end;
  level_monster_type5_p = ^level_monster_type5_t;

  level_monster_type6_t = packed record
    XRange: Byte;
    Pos: PByte;
  end;
  level_monster_type6_p = ^level_monster_type6_t;

  level_monster_type7_t = packed record
    UnkD: Byte;
    UnkE: Byte;
  end;
  level_monster_type7_p = ^level_monster_type7_t;

  level_monster_type8_t = packed record
    XRange: Byte;
    YStep: ShortInt;
    XStep: ShortInt;
    YRange: Byte;
  end;
  level_monster_type8_p = ^level_monster_type8_t;

  level_monster_type9_t = packed record
    UnkD: SmallInt;
    UnkF: SmallInt;
    XStep: ShortInt;
    XDist: Byte;
  end;
  level_monster_type9_p = ^level_monster_type9_t;

  level_monster_type10_t = packed record
    UnkD: Byte;
  end;
  level_monster_type10_p = ^level_monster_type10_t;

  level_monster_type11_t = packed record
    UnkD: Byte;
    UnkE: Byte;
    UnkF: Byte;
  end;
  level_monster_type11_p = ^level_monster_type11_t;

  level_monster_type12_t = packed record
    UnkD: Byte;
  end;
  level_monster_type12_p = ^level_monster_type12_t;

type
  level_monster_t = packed record
    Len   : Byte;
    MonsterType: Byte;

    SprNum: Word;

    Flags : Byte;
    Energy: Byte;

    RespawnTicks: Byte;
    CurrentTick: Byte;

    Score : Byte;

    XPos  : Word;
    YPos  : Word;

    case Integer of
      0: (Type2: level_monster_type2_t);
      1: (Type3: level_monster_type3_t);
      2: (Type4: level_monster_type4_t);
      3: (Type5: level_monster_type5_t);
      4: (Type6: level_monster_type6_t);
      5: (Type7: level_monster_type7_t);
      6: (Type8: level_monster_type8_t);
      7: (Type9: level_monster_type9_t);
      8: (Type10: level_monster_type10_t);
      9: (Type11: level_monster_type11_t);
      10: (Type12: level_monster_type12_t);
  end;
  level_monster_p = ^level_monster_t;

type
  level_t = packed record
    TileAttributes0: array[0..255] of Byte;
    TileAttributes1: array[0..255] of Byte;
    TileAttributes2: array[0..255] of Byte;

    ScrollingTop: Byte;

    StartXPos: Word;
    StartYPos: Word;

    TileMapW: Word;

    ScrollingMask: Word;

    FrontTilesLut: array[0..255] of Word;

    GatesTbl: array[0..MAX_LEVEL_GATES-1] of level_gate_t;
    ColumnsTbl: array[0..MAX_LEVEL_COLUMNS-1] of level_column_t;
    MonstersTbl: array[0..MAX_LEVEL_MONSTERS-1] of level_monster_t;

    MonstersCount: Byte;

    ItemsSprNumOffset: Word;
    MonstersSprNumOffset: Word;

    BonusesTbl: array[0..MAX_LEVEL_BONUSES-1] of level_bonus_t;

    TileAttributes3: array[0..255] of Byte;

    ItemsTbl: array[0..MAX_LEVEL_ITEMS-1] of level_item_t;
    PlatformsTbl: array[0..MAX_LEVEL_PLATFORMS-1] of level_platform_t;

    BossXMin: Word;
    BossXMax: Word;
    BossSpeed: Byte;

    BossEnergy: SmallInt;
    BossState: Byte;

    BossXPos: Word;
    BossYPos: Word;
  end;
  level_p = ^level_t;

type
  resource_t = packed record
    DosDemo: Boolean;

    Maps: PByte;
    Motif: PByte;
    AllFonts: PByte;
    Sprites: PByte;

    FrontDat: PByte;
    FrontLen: Integer;

    UnionDat: PByte;
    UnionLen: Integer;

    Keyb: PByte;
    KeybLen: Integer;

    LevelDat: PByte;
    LevelLen: Integer;

    VGA : PByte;
    Background: PByte;

    Level: level_t;
    Restart: level_t;

    Samples: PByte;

    SprMonstersOffset: Word;
    SprMonstersCount: Word;
  end;
  resource_p = ^resource_t;

var
  gRes: resource_t;
  gUncompressedSize: Integer;

procedure res_init(const path: string; vgaSize: Integer);

procedure res_fini;

procedure load_leveldat(p: PByte; level: level_p);

function load_file(const filename: string): PByte;

implementation

uses
  SysUtils, Classes, io;

const
  backgroundSize = 320 * 200;

  { Assumed values: the original resource.h was not provided. }
  maxLevelGates = 8;
  maxLevelColumns = 8;
  maxLevelMonsters = 50;
  maxLevelBonuses = 8;
  maxLevelItems = 16;
  maxLevelPlatforms = 16;

var
  debugEnabled: Boolean = False;
  datapath: string = '';

{ ---- Support routines (from util.h / unpack.h in the original project) ---- }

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

{ Case-insensitive file lookup inside a directory. Returns the resolved path
  (not an open handle). }
function fopenNocase(const dir, name: string; out resolved: string): Boolean;
var
  sr: TSearchRec;
begin
  Result := True;
  resolved := IncludeTrailingPathDelimiter(dir) + name;
  if FileExists(resolved) then
    Exit;

  if FindFirst(IncludeTrailingPathDelimiter(dir) + '*', faAnyFile, sr) = 0 then
  begin
    try
      repeat
        if SameText(sr.Name, name) and ((sr.Attr and faDirectory) = 0) then
        begin
          resolved := IncludeTrailingPathDelimiter(dir) + sr.Name;
          Exit;
        end;
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
  end;

  Result := False;
end;

{ Stand-in for the SQZ unpacker: reads the whole file as-is. See notes. }
function unpack(const fileName: string; out size: Integer): PByte;
var
  fs: TFileStream;
  p: Pointer;
begin
  fs := TFileStream.Create(fileName, fmOpenRead or fmShareDenyNone);
  try
    size := Integer(fs.Size);
    p := nil;
    GetMem(p, size);
    fs.ReadBuffer(p^, size);
    Result := PByte(p);
  finally
    fs.Free;
  end;
end;

{ ---- Helpers for the C macros and pointer operations ---- }

{ READ_LE_UINT16 }
function readLeUint16(p: PByte): Word;
begin
  Result := Word(PByteArray(p)[0]) or (Word(PByteArray(p)[1]) shl 8);
end;

{ READ_LE_UINT16(p); p += 2 }
function takeU16(var p: PByte): Word;
begin
  Result := readLeUint16(p);
  Inc(p, 2);
end;

{ *p++ for a byte }
function takeU8(var p: PByte): Byte;
begin
  Result := p^;
  Inc(p);
end;

{ malloc(size) }
function allocBuf(size: Integer): PByte;
var
  p: Pointer;
begin
  p := nil;
  GetMem(p, size);
  Result := PByte(p);
end;

{ free(p); p = 0 }
procedure freeBuf(var p: PByte);
begin
  FreeMem(p);
  p := nil;
end;

function load_file(const filename: string): PByte;
var
  fp: string;
begin
  if fopenNocase(datapath, filename, fp) then
  begin
    printDebug(Format('Loading ''%s''...', [filename]));
    Result := unpack(fp, gUncompressedSize);
    printDebug(Format('Uncompressed size %d', [gUncompressedSize]));
    Exit;
  end;
  printError(Format('Unable to open ''%s''', [filename]));
  Result := nil;
end;

procedure detectDosDemo;
var
  fp: string;
begin
  if fopenNocase(datapath, 'JOYSTICK.SQZ', fp) then
  begin
    gRes.dosDemo := True;
  end;
end;

procedure res_init(const path: string; vgaSize: Integer);
begin
  datapath := path;

  detectDosDemo;

  gRes.maps := load_file('MAP.SQZ');
  gRes.motif := load_file('MOTIF.SQZ');
  gRes.allfonts := load_file('ALLFONTS.SQZ');
  gRes.sprites := load_file('SPRITES.SQZ');
  gRes.frontdat := load_file('FRONT.SQZ');
  gRes.frontlen := gUncompressedSize;
  gRes.uniondat := load_file('UNION.SQZ');
  gRes.unionlen := gUncompressedSize;
  gRes.keyb := load_file('KEYB.SQZ');
  gRes.keyblen := gUncompressedSize;

  gRes.vga := allocBuf(vgaSize);
  if gRes.vga = nil then
  begin
    printError(Format('Failed to allocate vga buffer, %d bytes', [vgaSize]));
  end;

  gRes.background := allocBuf(backgroundSize);
  if gRes.background = nil then
  begin
    printError(Format('Failed to allocate background buffer, %d bytes', [backgroundSize]));
  end;

  if not gRes.dosDemo then
  begin
    gRes.samples := load_file('SAMPLE.SQZ');
  end;

  gRes.sprMonstersOffset := 312;
  if gRes.dosDemo then
    gRes.sprMonstersCount := 446
  else
    gRes.sprMonstersCount := 461;
end;

procedure res_fini;
begin
  freeBuf(gRes.maps);
  freeBuf(gRes.motif);
  freeBuf(gRes.allfonts);
  freeBuf(gRes.sprites);
  freeBuf(gRes.frontdat);
  freeBuf(gRes.uniondat);
  freeBuf(gRes.vga);
  freeBuf(gRes.background);
  freeBuf(gRes.samples);
end;

procedure load_leveldat(p: PByte; level: level_p);
var
  i: Integer;
  gate: level_gate_p;
  column: level_column_p;
  monsterAttr: PByte;
  monstersCount: Integer;
  len: Byte;
  type_: Byte;
  sprNum: Word;
  m: level_monster_p;
  bonus: level_bonus_p;
  item: level_item_p;
  plat: level_platform_p;
  total: Integer;
begin
  Move(p^, gRes.level.tileAttributes0, 256); Inc(p, 256);
  Move(p^, gRes.level.tileAttributes1, 256); Inc(p, 256);
  Move(p^, gRes.level.tileAttributes2, 256); Inc(p, 256);
  gRes.level.scrollingTop := takeU16(p);
  gRes.level.startXPos := takeU16(p);
  gRes.level.startYPos := takeU16(p);
  gRes.level.tilemapW := takeU16(p);
  gRes.level.scrollingMask := takeU8(p);
  for i := 0 to 255 do
  begin
    gRes.level.frontTilesLut[i] := takeU16(p);
  end;
  for i := 0 to maxLevelGates - 1 do
  begin
    gate := @gRes.level.gatesTbl[i];
    gate^.enterPos := takeU16(p);
    gate^.tilemapPos := takeU16(p);
    gate^.dstPos := takeU16(p);
    gate^.scrollFlag := takeU8(p);
  end;
  for i := 0 to maxLevelColumns - 1 do
  begin
    column := @gRes.level.columnsTbl[i];
    column^.tilemapPos := takeU16(p);
    column^.w := takeU8(p);
    column^.h := takeU8(p);
    column^.triggerPos := takeU16(p);
    column^.tilesOffsetBuf := takeU16(p);
    column^.yTarget := takeU8(p);
    column^.unk9 := takeU8(p);
  end;
  monsterAttr := p;
  monstersCount := 0;
  while p^ < 50 do
  begin
    len := PByteArray(p)[0];
    type_ := PByteArray(p)[1] and $7F;
    sprNum := readLeUint16(@PByteArray(p)[2]);
    printDebug(Format('monster %d len %d type %d spr %d', [monstersCount, len, type_, sprNum]));
    Assert(monstersCount < maxLevelMonsters);
    m := @gRes.level.monstersTbl[monstersCount];
    Inc(monstersCount);
    m^.len := len;
    m^.MonsterType := PByteArray(p)[1];
    m^.sprNum := sprNum;
    m^.flags := PByteArray(p)[4];
    m^.energy := PByteArray(p)[5];
    m^.respawnTicks := PByteArray(p)[6];
    m^.currentTick := PByteArray(p)[7];
    m^.score := PByteArray(p)[8];
    m^.xPos := readLeUint16(@PByteArray(p)[$9]);
    m^.yPos := readLeUint16(@PByteArray(p)[$B]);
    case type_ of
      { movement }
      0:
        begin
          Assert(len = 13);
        end;
      1:
        begin
          Assert(len = 13);
        end;
      2: { vertical (eg. spider) }
        begin
          Assert(len = 15);
          m^.type2.yRange := PByteArray(p)[$D];
          m^.type2.unkE := PByteArray(p)[$E];
        end;
      3:
        begin
          Assert(len = 14);
          m^.type3.unkD := PByteArray(p)[$D];
        end;
      4: { rotate (eg. spider) }
        begin
          Assert(len = 17);
          m^.type4.radius := PByteArray(p)[$D];
          m^.type4.unkE := PByteArray(p)[$E];
          m^.type4.angle := PByteArray(p)[$F];
          m^.type4.angleStep := PByteArray(p)[$10];
        end;
      5:
        begin
          Assert(len = 16);
          m^.type5.xRange := PByteArray(p)[$D];
          m^.type5.yRange := PByteArray(p)[$E];
          m^.type5.unkF := PByteArray(p)[$F];
        end;
      6:
        begin
          Assert(len = 21);
          m^.type6.xRange := PByteArray(p)[$D];
          m^.type6.pos := nil;
        end;
      7:
        begin
          Assert(len = 15);
          m^.type7.unkD := PByteArray(p)[$D];
          m^.type7.unkE := PByteArray(p)[$E];
        end;
      8: { jump }
        begin
          Assert(len = 17);
          m^.type8.xRange := PByteArray(p)[$D];
          m^.type8.yStep := PByteArray(p)[$E];
          m^.type8.xStep := PByteArray(p)[$F];
          m^.type8.yRange := PByteArray(p)[$10];
        end;
      9: { horizontal }
        begin
          Assert(len = 19);
          m^.type9.unkD := readLeUint16(@PByteArray(p)[$D]);
          m^.type9.unkF := readLeUint16(@PByteArray(p)[$F]);
          m^.type9.xStep := PByteArray(p)[$11];
          m^.type9.xDist := PByteArray(p)[$12];
        end;
      10: { come out of the ground }
        begin
          Assert(len = 14);
          m^.type10.unkD := PByteArray(p)[$D];
        end;
      11:
        begin
          Assert(len = 16);
          m^.type11.unkD := PByteArray(p)[$D];
          m^.type11.unkE := PByteArray(p)[$E];
          m^.type11.unkF := PByteArray(p)[$F];
        end;
      12:
        begin
          Assert(len = 15);
          m^.type12.unkD := PByteArray(p)[$D];
        end;
    else
      printWarning(Format('Unhandled monster type %d len %d', [type_, len]));
    end;
    Inc(p, len);
  end;
  gRes.level.monstersCount := monstersCount;
  p := @PByteArray(monsterAttr)[$800];
  gRes.level.itemsSprNumOffset := takeU16(p);
  gRes.level.monstersSprNumOffset := takeU16(p);
  for i := 0 to maxLevelBonuses - 1 do
  begin
    bonus := @gRes.level.bonusesTbl[i];
    bonus^.tileNum0 := takeU8(p);
    bonus^.tileNum1 := takeU8(p);
    bonus^.count := takeU8(p);
    bonus^.pos := takeU16(p);
  end;
  Move(p^, gRes.level.tileAttributes3, 256); Inc(p, 256);
  for i := 0 to maxLevelItems - 1 do
  begin
    item := @gRes.level.itemsTbl[i];
    item^.xPos := takeU16(p);
    item^.yPos := takeU16(p);
    item^.sprNum := takeU16(p);
    item^.yDelta := takeU8(p);
  end;
  for i := 0 to maxLevelPlatforms - 1 do
  begin
    plat := @gRes.level.platformsTbl[i];
    plat^.xPos := takeU16(p);
    plat^.yPos := takeU16(p);
    plat^.sprNum := takeU16(p);
    plat^.flags := takeU8(p);
    type_ := plat^.flags and 15;
    if type_ = 8 then
    begin
      plat^.type8.yVelocity := takeU8(p);
      plat^.type8.unk8 := takeU8(p);
      plat^.type8.unk9 := takeU8(p);
      plat^.type8.state := takeU8(p);
      plat^.type8.yDelta := takeU16(p);
      plat^.type8.counter := takeU8(p);
      Inc(p);
    end
    else
    begin
      plat^.other.maxVelocity := takeU8(p);
      Inc(p);
      plat^.other.unk9 := takeU8(p);
      plat^.other.unkA := takeU16(p);
      plat^.other.counter := takeU16(p);
      plat^.other.velocity := takeU8(p);
    end;
  end;
  gRes.level.bossXmin := takeU16(p);
  gRes.level.bossXmax := takeU16(p);
  gRes.level.bossSpeed := takeU8(p);
  gRes.level.bossEnergy := takeU16(p);
  gRes.level.bossState := takeU8(p);
  gRes.level.bossXPos := takeU16(p);
  gRes.level.bossYPos := takeU16(p);
  total := Integer(NativeInt(p) - NativeInt(gRes.leveldat));
  printDebug(Format('level total offset %d', [total]));
end;


end.
