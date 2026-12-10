package aseprite_file_handler_utility

import "base:runtime"
import "core:time"

import ase ".."


// Errors
Palette_Error :: enum { 
    None,
    Color_Index_Out_of_Bounds, 
}
Blend_Error :: enum {
    None,
    Invalid_Mode,
    Unequal_Image_Sizes, 
}
Image_Error :: enum {
    None,
    Frame_Index_Out_Of_Bounds, 
    Indexed_BPP_No_Palette,
    Invalid_BPP,
    Cel_Out_Of_Bounds, 
    Cel_Size_Not_Of_BPP,
    Buffer_To_Small,
    Buffer_Size_Not_Match_Metadata,
    Buffer_Not_RGBA,
}
Animation_Error :: enum {
    None,
    Tag_Not_Found, 
    Tag_Index_Out_Of_Bounds,
}

Tileset_Error :: enum {
    None,
    Tileset_Cel_Sizes_Mismatch,
}

Sprite_Sheet_Error :: enum {
    None,
    Sprite_Size_to_Small,
    Row_Count_to_Small, 
    Column_Count_to_Small, 
    Invalid_Alignment,
    Invalid_Offset,
    Invalid_Spacing,
    Invalid_Boarder,
}

Errors :: union #shared_nil {
    runtime.Allocator_Error, 
    Image_Error, 
    Animation_Error, 
    Tileset_Error, 
    Blend_Error, 
    Palette_Error, 
    Sprite_Sheet_Error,
}

// Raw Types


B_Pixel :: [4]i32 // Big Pixel; Only used for blending
Pixel   :: [4]byte
Pixels  :: []byte

Vec2 :: [2]int

// ASE Document types

Precise_Bounds :: struct {
    // Truely fixpoint but I anit dealing with that shit
    x, y, width, height: f64,
}

Bounds :: struct {
    using pos:     Vec2,
    width, height: int,
}

Cel :: struct {
    using bounds: Bounds,
    opacity:      int,
    link:         int,
    layer:        int, 
    z_index:      int, // https://github.com/aseprite/aseprite/blob/main/docs/ase-file-specs.md#note5
    raw:          Pixels `fmt:"-"`, 
    tilemap:      Tilemap,
    extra:        Maybe(Precise_Bounds),
}

Tilemap :: struct {
    width:     int, 
    height:    int, 
    x_flip:    uint,
    y_flip:    uint,
    diag_flip: uint,
    tiles:     []int,
}

Layer :: struct {
    name:          string,
    opacity:       int,
    visiable:      bool,
    is_background: bool,
    is_referance:  bool,
    index:         int, 
    blend_mode:    Blend_Mode,
    tileset:       int,
}

Frame :: struct {
    duration: i64, // in milliseconds
    cels:     []Cel,
}

Tag :: struct {
    from:      int,
    to:        int,
    direction: ase.Tag_Loop_Dir,
    repeat:    int,
    name:      string,
}

Palette :: []Color

Color :: struct {
    using color: Pixel, 
    name:        string,
}

// Bits per pixel
Pixel_Depth :: enum {
    Indexed   = 8,
    Grayscale = 16, 
    RGBA      = 32,
}

// Not needed RN. We'll only ever handle sRGB.
Color_Space :: enum {
    None, 
    sRGB, 
    ICC,
}

Metadata :: struct {
    width:     int, 
    height:    int, 
    bpp:       Pixel_Depth, 
    trans_idx: u8,
}

Slice_Key :: struct {
    frame:  int, 
    x, y:   int, 
    w, h:   int,
    center: [4]int,
    pivot:  [2]int,
}

Slice :: struct {
    flags: ase.Slice_Flags,
    name:  string,
    keys:  []Slice_Key,
}

Tileset :: struct {
    id:     int,
    width:  int, 
    height: int, 
    num:    int,
    name:   string,
    tiles:  Pixels `fmt:"-"`, 
}


Info :: struct {
    frames:   []Frame,
    layers:   []Layer,
    tags:     []Tag,
    tilesets: []Tileset,
    slices:   []Slice,
    palette:  Palette,
    
    md:        Metadata,
    allocator: runtime.Allocator,
}



// Sprite Sheet
Sprite_Info :: struct {
    size:       [2]int, // Size of a sprite (Required).
    per_row:    int,    // Sprites per row (Required).
    per_column: int,    // Sprites per column (Optional).
    spacing:    [2]int, // Spacing between each sprite (Optional).
    boarder:    [2]int, // Boarder between sheet & image edge (Optional).
}

// Govern's how Frames are writen to a Sprite Sheet
Sprite_Write_Rules :: struct {

    // What point on the Frame & Sprite to align. 
    // Effective when Frame.size < Sprite.size.
    align:  Sprite_Alignment,

    // Offset from the alignment point.
    offset: [2]int,

    // Resulting Sheet's Background Color
    background_color: [4]u8,

    // Shrinks Frame to the bounds of its visable pixels.  
    // NOTE(blob):  
    //     Setting this may slighly change the positioning. 
    //     This is expected & intended behaviour. 
    shrink_to_pixels: bool,

    // Whether to use the Background Color
    // of the ase file or use `background_color`;
    // Only used for `Indexed` color mode.
    use_index_bg_color: bool,

    // Whether to ignore Background layers.
    ingore_bg_layers: bool,

    // Whether to ingore the Sprite size being
    // smaller then the Frame size.
    ingore_sprite_size: bool,

    // Whether to fill the sheet
    // with the Background Color. 
    fill_background: bool,
}

// Sprite Sheet Alignment https://www.desmos.com/geometry/miqzk9ijus
Sprite_Alignment :: enum {
    Top_Left, Top_Center, Top_Right,
    Mid_Left, Mid_Center, Mid_Right,
    Bot_Left, Bot_Center, Bot_Right,

    // Default Alignment
    Base   = Top_Left,

    // Some helpers... cause why not.
    Top    = Top_Center,
    Middle = Mid_Center,
    Bottom = Bot_Center,
    Left   = Mid_Left,
    Right  = Mid_Right,
}


// Precomputed Types. They own all their data.
@(raddbg_type_view)
Image :: struct {
    using md: Metadata, 
    data:     Pixels `fmt:"-" raddbg:"bitmap(data.data, md.width, md.height)"`, 
}

Animation :: struct {
    using md: Metadata,
    fps:      int,
    length:   time.Duration, 
    frames:   []Pixels, 
}

Sprite_Sheet :: struct {
    using img: Image,
    info: Sprite_Info,
}



Blend_Mode :: enum {
    Unspecified = -1,
    Src         = -2,
    Merge       = -3,
    Neg_BW      = -4,
    Red_Tint    = -5,
    Blue_Tint   = -6,
    Dst_Over    = -7,

    Normal      = 00,
    Multiply    = 01,
    Screen      = 02,
    Overlay     = 03,
    Darken      = 04,
    Lighten     = 05,
    Color_Dodge = 06,
    Color_Burn  = 07,
    Hard_Light  = 08,
    Soft_Light  = 09,
    Difference  = 10,
    Exclusion   = 11,
    Hue         = 12,
    Saturation  = 13,
    Color       = 14,
    Luminosity  = 15,
    Addition    = 16,
    Subtract    = 17,
    Divide      = 18,
}


DEFAULT_SPRITE_WRITE_RULES :: Sprite_Write_Rules {
    align               = .Mid_Center,
    offset              = {0, 0},
    background_color    = {0, 0, 0, 0},
    shrink_to_pixels    = false,
    use_index_bg_color  = true,
    ingore_bg_layers    = false,
    ingore_sprite_size  = false,
    fill_background     = true,
}

