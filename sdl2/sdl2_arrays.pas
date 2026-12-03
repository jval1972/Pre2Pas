unit sdl2_arrays;

interface

{$I jedi.inc}
{$I sdl2_defs7.inc}

uses
  sdl2;

type
  TSDL_ColorArray = array[0..255] of TSDL_Color;
  PSDL_ColorArray = ^TSDL_ColorArray;

  TSDL_SurfaceArray = array[0..$FFFF] of TSDL_Surface;
  PSDL_SurfaceArray = ^TSDL_SurfaceArray;

  PSDL_TextureArray = array[0..$FFFF] of PSDL_Texture;
  PPSDL_TextureArray = ^PSDL_TextureArray;

  TSDL_RectArray = array[0..$FFFF] of TSDL_Rect;
  PSDL_RectArray = ^TSDL_RectArray;

  TSDL_PixelFormatArray = array[0..$FFFF] of TSDL_PixelFormat;
  PSDL_PixelFormatArray = ^TSDL_PixelFormatArray;

  TSDL_PaletteArray = array[0..$FFFF] of TSDL_Palette;
  PSDL_PaletteArray = ^TSDL_PaletteArray;

  PSDL_WindowPArray = array[0..$FFFF] of PSDL_Window;
  PPSDL_WindowPArray = ^PSDL_WindowPArray;

  PSDL_RendererPArray = array[0..$FFFF] of PSDL_Renderer;
  PPSDL_RendererPArray = ^PSDL_RendererPArray;


implementation

end.
