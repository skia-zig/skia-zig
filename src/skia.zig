//! skia-zig: High-performance, idiomatic Zig 0.17 bindings for Skia.

pub const c = @import("c.zig");
pub const math = @import("math.zig");
pub const color = @import("color.zig");
pub const data = @import("data.zig");
pub const paint = @import("paint.zig");
pub const path = @import("path.zig");
pub const canvas = @import("canvas.zig");
pub const image = @import("image.zig");
pub const codec = @import("codec.zig");
pub const effects = @import("effects.zig");
pub const picture = @import("picture.zig");
pub const text = @import("text.zig");
pub const paragraph = @import("paragraph.zig");
pub const pdf = @import("pdf.zig");
pub const svg = @import("svg.zig");
pub const skottie = @import("skottie.zig");
pub const gpu = @import("gpu.zig");
pub const graphite = @import("graphite.zig");

// Top-level convenience re-exports for everyday 2D ergonomics
pub const Scalar = math.Scalar;
pub const IPoint = math.IPoint;
pub const Point = math.Point;
pub const Vector = math.Vector;
pub const Point3 = math.Point3;
pub const ISize = math.ISize;
pub const Size = math.Size;
pub const IRect = math.IRect;
pub const Rect = math.Rect;
pub const RRect = math.RRect;
pub const Matrix = math.Matrix;
pub const M44 = math.M44;
pub const RSXform = math.RSXform;
pub const ScaleToFit = math.ScaleToFit;

pub const Color = color.Color;
pub const Color4f = color.Color4f;
pub const ColorSpace = color.ColorSpace;
pub const TransferFn = color.TransferFn;
pub const ColorType = color.ColorType;
pub const AlphaType = color.AlphaType;
pub const BlendMode = color.BlendMode;
pub const TileMode = color.TileMode;
pub const FilterMode = color.FilterMode;
pub const MipmapMode = color.MipmapMode;
pub const PixelGeometry = color.PixelGeometry;

pub const Data = data.Data;
pub const MemoryStream = data.MemoryStream;
pub const DynamicMemoryWStream = data.DynamicMemoryWStream;

pub const Paint = paint.Paint;
pub const PaintOptions = paint.PaintOptions;
pub const PaintStyle = paint.PaintStyle;
pub const StrokeCap = paint.StrokeCap;
pub const StrokeJoin = paint.StrokeJoin;

pub const Path = path.Path;
pub const PathBuilder = path.PathBuilder;
pub const PathMeasure = path.PathMeasure;
pub const PathIter = path.PathIter;
pub const PathVerb = path.PathVerb;
pub const ContourMeasureIter = path.ContourMeasureIter;
pub const ContourMeasure = path.ContourMeasure;
pub const ContourMatrixFlags = path.ContourMatrixFlags;
pub const PathOp = path.PathOp;
pub const OpBuilder = path.OpBuilder;
pub const PathFillType = path.PathFillType;
pub const PathDirection = path.PathDirection;

pub const Surface = canvas.Surface;
pub const SurfaceProps = canvas.SurfaceProps;
pub const RescaleGamma = canvas.RescaleGamma;
pub const RescaleMode = canvas.RescaleMode;
pub const AsyncReadPlanes = canvas.AsyncReadPlanes;
pub const ResourceProvider = svg.ResourceProvider;
pub const Canvas = canvas.Canvas;
pub const OwnedCanvas = canvas.OwnedCanvas;
pub const SaveLayerFlags = canvas.SaveLayerFlags;
pub const Lattice = canvas.Lattice;
pub const LatticeRectType = canvas.LatticeRectType;
pub const ShadowFlags = canvas.ShadowFlags;
pub const Region = canvas.Region;
pub const ClipOp = canvas.ClipOp;
pub const PointMode = canvas.PointMode;
pub const RegionOp = canvas.RegionOp;

pub const Image = image.Image;
pub const ImageInfo = image.ImageInfo;
pub const Pixmap = image.Pixmap;
pub const Bitmap = image.Bitmap;
pub const SamplingOptions = image.SamplingOptions;
pub const CubicResampler = image.CubicResampler;
pub const SrcRectConstraint = image.SrcRectConstraint;

pub const Codec = codec.Codec;
pub const CodecResult = codec.CodecResult;
pub const EncodedImageFormat = codec.EncodedImageFormat;

pub const Shader = effects.Shader;
pub const ColorFilter = effects.ColorFilter;
pub const MaskFilter = effects.MaskFilter;
pub const ImageFilter = effects.ImageFilter;
pub const PathEffect = effects.PathEffect;
pub const Blender = effects.Blender;
pub const RuntimeEffect = effects.RuntimeEffect;
pub const RuntimeChild = effects.RuntimeChild;
pub const RuntimeShaderBuilder = effects.RuntimeShaderBuilder;
pub const BlurStyle = effects.BlurStyle;
pub const GainmapInfo = effects.GainmapInfo;

pub const Picture = picture.Picture;
pub const PictureRecorder = picture.PictureRecorder;
pub const Vertices = picture.Vertices;
pub const VertexMode = picture.VertexMode;
pub const MeshMode = picture.MeshMode;
pub const MeshAttributeType = picture.MeshAttributeType;
pub const MeshVaryingType = picture.MeshVaryingType;
pub const MeshAttribute = picture.MeshAttribute;
pub const MeshVarying = picture.MeshVarying;
pub const MeshSpec = picture.MeshSpec;
pub const MeshVertexBuffer = picture.MeshVertexBuffer;
pub const MeshIndexBuffer = picture.MeshIndexBuffer;
pub const Mesh = picture.Mesh;

pub const FontMgr = text.FontMgr;
pub const FontStyleSet = text.FontStyleSet;
pub const Typeface = text.Typeface;
pub const VariationCoordinate = text.VariationCoordinate;
pub const VariationAxis = text.VariationAxis;
pub const ShaperFeature = text.ShaperFeature;
pub const Font = text.Font;
pub const FontStyle = text.FontStyle;
pub const FontWeight = text.FontWeight;
pub const FontWidth = text.FontWidth;
pub const FontSlant = text.FontSlant;
pub const FontMetrics = text.FontMetrics;
pub const FontEdging = text.FontEdging;
pub const FontHinting = text.FontHinting;
pub const TextBlob = text.TextBlob;
pub const TextBlobBuilder = text.TextBlobBuilder;
pub const Shaper = text.Shaper;
pub const TextEncoding = text.TextEncoding;

pub const AbiVersion = c.SkzAbiVersion;

pub const FeatureFlags = packed struct(u32) {
    codecs: bool = false,
    pdf: bool = false,
    svg: bool = false,
    paragraph: bool = false,
    skottie: bool = false,
    metal: bool = false,
    graphite: bool = false,
    _reserved: u25 = 0,
};

pub const Graphics = struct {
    pub fn init() void {
        c.skz_graphics_init();
    }
    pub fn getFontCacheLimit() usize {
        return c.skz_graphics_get_font_cache_limit();
    }
    pub fn setFontCacheLimit(bytes: usize) usize {
        return c.skz_graphics_set_font_cache_limit(bytes);
    }
    pub fn getFontCacheUsed() usize {
        return c.skz_graphics_get_font_cache_used();
    }
    pub fn purgeFontCache() void {
        c.skz_graphics_purge_font_cache();
    }
    pub fn getResourceCacheTotalByteLimit() usize {
        return c.skz_graphics_get_resource_cache_total_byte_limit();
    }
    pub fn setResourceCacheTotalByteLimit(new_limit: usize) usize {
        return c.skz_graphics_set_resource_cache_total_byte_limit(new_limit);
    }
    pub fn getResourceCacheTotalBytesUsed() usize {
        return c.skz_graphics_get_resource_cache_total_bytes_used();
    }
    pub fn purgeResourceCache() void {
        c.skz_graphics_purge_resource_cache();
    }
    pub fn purgeAllCaches() void {
        c.skz_graphics_purge_all_caches();
    }
};

pub fn abiVersion() AbiVersion {
    return c.skz_get_abi_version();
}

pub fn featureFlags() FeatureFlags {
    return @fromBackingInt(c.skz_get_feature_flags());
}
