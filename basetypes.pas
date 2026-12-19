unit basetypes;

interface

type
  int8_t = ShortInt;
  int8_p = ^int8_t;
  int8_a = packed array[0..$FFFF] of int8_t;
  int8_pa = ^int8_a;

  uint8_t = Byte;
  uint8_p = ^uint8_t;
  uint8_a = packed array[0..$FFFF] of uint8_t;
  uint8_pa = ^uint8_a;

  int16_t = Smallint;
  int16_p = ^int16_t;
  int16_a = packed array[0..$FFFF] of int16_t;
  int16_pa = ^int16_a;

  uint16_t = Word;
  uint16_p = ^uint16_t;
  uint16_a = packed array[0..$FFFF] of uint16_t;
  uint16_pa = ^uint16_a;

  int32_t = Integer;
  int32_p = ^int32_t;
  int32_a = packed array[0..$FFFF] of int32_t;
  int32_pa = ^int32_a;

  uint32_t = LongWord;
  uint32_p = ^uint32_t;
  uint32_a = packed array[0..$FFFF] of uint32_t;
  uint32_pa = ^uint32_a;

  string255_t = string[255];

type
  CPOINTER = Int64;

const
  UCHAR_MAX = 255;
  USHRT_MAX = 65535;

implementation

end.
