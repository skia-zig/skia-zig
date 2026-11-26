const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const Data = @import("data.zig").Data;
const effects = @import("effects.zig");
const gpu = @import("gpu.zig");

pub const CubicResampler = struct {
    b: f32,
    c: f32,

    pub const mitchell: CubicResampler = .{ .b = 1.0 / 3.0, .c = 1.0 / 3.0 };
    pub const catmull_rom: CubicResampler = .{ .b = 0.0, .c = 0.5 };
};

pub const SamplingOptions = struct {
    max_aniso: i32 = 0,
    use_cubic: bool = false,
    cubic: CubicResampler = .{ .b = 0, .c = 0 },
    filter: color_mod.FilterMode = .nearest,
    mipmap: color_mod.MipmapMode = .none,

    pub const nearest: SamplingOptions = .{ .filter = .nearest, .mipmap = .none };
    pub const linear: SamplingOptions = .{ .filter = .linear, .mipmap = .none };
    pub const linear_mipmap: SamplingOptions = .{ .filter = .linear, .mipmap = .linear };
    pub const mitchell: SamplingOptions = .{ .use_cubic = true, .cubic = CubicResampler.mitchell };
    pub const catmull_rom: SamplingOptions = .{ .use_cubic = true, .cubic = CubicResampler.catmull_rom };

    pub fn aniso(max_aniso: i32) SamplingOptions {
        return .{ .max_aniso = @max(max_aniso, 1) };
    }

    pub fn toC(self: SamplingOptions) c.SkzSamplingOptions {
        return .{
            .max_aniso = self.max_aniso,
            .use_cubic = self.use_cubic,
            .cubic_b = self.cubic.b,
            .cubic_c = self.cubic.c,
            .filter = @backingInt(self.filter),
            .mipmap = @backingInt(self.mipmap),
        };
    }
};

pub const SrcRectConstraint = enum(c_int) {
    strict = 0,
    fast = 1,
};

/// Lightweight image pixel format descriptor (`SkImageInfo`).
pub const ImageInfo = struct {
    width: i32,
    height: i32,
    color_type: color_mod.ColorType = .n32,
    alpha_type: color_mod.AlphaType = .premul,
    color_space: ?color_mod.ColorSpace = null,

    pub fn makeN32Premul(width: i32, height: i32) ImageInfo {
        return .{ .width = width, .height = height, .color_type = .n32, .alpha_type = .premul };
    }

    pub fn makeRgba8888(width: i32, height: i32, alpha: color_mod.AlphaType) ImageInfo {
        return .{ .width = width, .height = height, .color_type = .rgba_8888, .alpha_type = alpha };
    }

    pub fn minRowBytes(self: ImageInfo) usize {
        if (self.width <= 0) return 0;
        return @as(usize, @intCast(self.width)) * self.color_type.bytesPerPixel();
    }

    pub fn computeByteSize(self: ImageInfo, row_bytes: usize) usize {
        if (self.height <= 0) return 0;
        return row_bytes * @as(usize, @intCast(self.height));
    }

    pub fn toC(self: ImageInfo) c.SkzImageInfo {
        return .{
            .width = self.width,
            .height = self.height,
            .color_type = @backingInt(self.color_type),
            .alpha_type = @backingInt(self.alpha_type),
            .color_space = if (self.color_space) |cs| cs.ptr else null,
        };
    }

    pub fn fromC(raw: c.SkzImageInfo) ImageInfo {
        return .{
            .width = raw.width,
            .height = raw.height,
            .color_type = @fromBackingInt(raw.color_type),
            .alpha_type = @fromBackingInt(raw.alpha_type),
            .color_space = if (raw.color_space) |cs| .{ .ptr = cs } else null,
        };
    }
};

/// Zero-copy borrowed pixel buffer view (`SkPixmap` equivalent).
pub const Pixmap = struct {
    info: ImageInfo,
    pixels: []const u8,
    row_bytes: usize,

    pub fn init(info: ImageInfo, pixels: []const u8, row_bytes: usize) Pixmap {
        std.debug.assert(row_bytes >= info.minRowBytes());
        std.debug.assert(pixels.len >= info.computeByteSize(row_bytes));
        return .{ .info = info, .pixels = pixels, .row_bytes = row_bytes };
    }

    pub fn scalePixels(self: Pixmap, dst_info: ImageInfo, dst_pixels: []u8, dst_row_bytes: usize, sampling: SamplingOptions) bool {
        std.debug.assert(dst_pixels.len >= dst_info.computeByteSize(dst_row_bytes));
        const raw_src = self.info.toC();
        const raw_dst = dst_info.toC();
        const s = sampling.toC();
        return c.skz_pixmap_scale_pixels(&raw_src, self.pixels.ptr, self.row_bytes, &raw_dst, dst_pixels.ptr, dst_row_bytes, &s);
    }
};

/// Immutable, reference-counted image (`SkImage`), raster or GPU-backed.
pub const Image = struct {
    ptr: *c.SkzImage,

    pub fn fromRasterCopy(pixmap: Pixmap) error{SkiaFailure}!Image {
        const raw_info = pixmap.info.toC();
        const p = c.skz_image_from_raster_copy(&raw_info, pixmap.pixels.ptr, pixmap.row_bytes) orelse
            return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn fromEncoded(data: Data) error{DecodeFailed}!Image {
        const p = c.skz_image_from_encoded(data.ptr) orelse return error.DecodeFailed;
        return .{ .ptr = p };
    }

    pub fn width(self: Image) i32 {
        return c.skz_image_width(self.ptr);
    }

    pub fn height(self: Image) i32 {
        return c.skz_image_height(self.ptr);
    }

    pub fn uniqueId(self: Image) u32 {
        return c.skz_image_unique_id(self.ptr);
    }

    pub fn isTextureBacked(self: Image) bool {
        return c.skz_image_is_texture_backed(self.ptr);
    }

    pub fn readPixels(self: Image, ctx: ?gpu.DirectContext, dst_info: ImageInfo, dst: []u8, dst_row_bytes: usize, src_x: i32, src_y: i32) bool {
        std.debug.assert(dst.len >= dst_info.computeByteSize(dst_row_bytes));
        const raw_info = dst_info.toC();
        return c.skz_image_read_pixels(
            self.ptr,
            if (ctx) |d| d.ptr else null,
            &raw_info,
            dst.ptr,
            dst_row_bytes,
            src_x,
            src_y,
        );
    }

    pub fn makeSubset(self: Image, subset: math.IRect) ?Image {
        const p = c.skz_image_make_subset(self.ptr, subset) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeRasterImage(self: Image, ctx: ?gpu.DirectContext) ?Image {
        const p = c.skz_image_make_raster_image(self.ptr, if (ctx) |d| d.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeNonTextureImage(self: Image, ctx: ?gpu.DirectContext) ?Image {
        const p = c.skz_image_make_non_texture_image(self.ptr, if (ctx) |d| d.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    /// Converts pixels into `target_cs` (pass `graphite_recorder` when converting a Graphite-backed image).
    pub fn makeColorSpace(self: Image, graphite_recorder: ?*c.SkzGraphiteRecorder, target_cs: ?color_mod.ColorSpace, mipmapped: bool) ?Image {
        const p = c.skz_image_make_color_space(
            self.ptr,
            graphite_recorder,
            if (target_cs) |cs| cs.ptr else null,
            mipmapped,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeColorTypeAndColorSpace(
        self: Image,
        graphite_recorder: ?*c.SkzGraphiteRecorder,
        target_color_type: color_mod.ColorType,
        target_cs: ?color_mod.ColorSpace,
        mipmapped: bool,
    ) ?Image {
        const p = c.skz_image_make_color_type_and_color_space(
            self.ptr,
            graphite_recorder,
            @backingInt(target_color_type),
            if (target_cs) |cs| cs.ptr else null,
            mipmapped,
        ) orelse return null;
        return .{ .ptr = p };
    }

    /// Re-tags this image with `new_cs` without converting pixel values.
    pub fn reinterpretColorSpace(self: Image, new_cs: ?color_mod.ColorSpace) ?Image {
        const p = c.skz_image_reinterpret_color_space(self.ptr, if (new_cs) |cs| cs.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub const FilteredImage = struct {
        image: Image,
        out_subset: math.IRect,
        offset: math.IPoint,
    };

    pub fn makeWithFilter(self: Image, filter: effects.ImageFilter, subset: math.IRect, clip_bounds: math.IRect) ?FilteredImage {
        var out_sub: math.IRect = undefined;
        var out_off: math.IPoint = undefined;
        const p = c.skz_image_make_with_filter(self.ptr, filter.ptr, subset, clip_bounds, &out_sub, &out_off) orelse return null;
        return .{ .image = .{ .ptr = p }, .out_subset = out_sub, .offset = out_off };
    }

    pub fn makeShader(self: Image, tmx: color_mod.TileMode, tmy: color_mod.TileMode, sampling: SamplingOptions, local_matrix: ?math.Matrix) ?effects.Shader {
        const s = sampling.toC();
        const p = c.skz_image_make_shader(
            self.ptr,
            @backingInt(tmx),
            @backingInt(tmy),
            &s,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn encodePng(self: Image, ctx: ?gpu.DirectContext, zlib_level: i32) error{EncodeFailed}!Data {
        const p = c.skz_encode_png_image(if (ctx) |d| d.ptr else null, self.ptr, zlib_level) orelse
            return error.EncodeFailed;
        return .{ .ptr = p };
    }

    pub fn encodeJpeg(self: Image, ctx: ?gpu.DirectContext, quality: i32) error{EncodeFailed}!Data {
        const p = c.skz_encode_jpeg_image(if (ctx) |d| d.ptr else null, self.ptr, quality) orelse
            return error.EncodeFailed;
        return .{ .ptr = p };
    }

    pub fn encodeWebp(self: Image, ctx: ?gpu.DirectContext, quality: f32, lossless: bool) error{EncodeFailed}!Data {
        const p = c.skz_encode_webp_image(if (ctx) |d| d.ptr else null, self.ptr, quality, lossless) orelse
            return error.EncodeFailed;
        return .{ .ptr = p };
    }

    pub fn clone(self: Image) Image {
        c.skz_image_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Image) void {
        c.skz_image_unref(self.ptr);
        self.* = undefined;
    }
};

/// Mutable owning pixel buffer (`SkBitmap`).
pub const Bitmap = struct {
    ptr: *c.SkzBitmap,

    pub fn init() Bitmap {
        return .{ .ptr = c.skz_bitmap_new() };
    }

    pub fn allocPixels(info: ImageInfo) error{OutOfMemory}!Bitmap {
        var bm = init();
        const raw_info = info.toC();
        if (!c.skz_bitmap_alloc_pixels(bm.ptr, &raw_info)) {
            bm.deinit();
            return error.OutOfMemory;
        }
        return bm;
    }

    pub fn deinit(self: *Bitmap) void {
        c.skz_bitmap_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn width(self: Bitmap) i32 {
        return c.skz_bitmap_width(self.ptr);
    }

    pub fn height(self: Bitmap) i32 {
        return c.skz_bitmap_height(self.ptr);
    }

    pub fn rowBytes(self: Bitmap) usize {
        return c.skz_bitmap_row_bytes(self.ptr);
    }

    pub fn pixels(self: Bitmap) ?[]u8 {
        const raw = c.skz_bitmap_get_pixels(self.ptr) orelse return null;
        const h = self.height();
        if (h <= 0) return &.{};
        const total = self.rowBytes() * @as(usize, @intCast(h));
        return @as([*]u8, @ptrCast(raw))[0..total];
    }

    pub fn eraseColor(self: Bitmap, col: color_mod.Color) void {
        c.skz_bitmap_erase_color(self.ptr, col.toU32());
    }

    pub fn readPixels(self: Bitmap, dst_info: ImageInfo, dst: []u8, dst_row_bytes: usize, src_x: i32, src_y: i32) bool {
        std.debug.assert(dst.len >= dst_info.computeByteSize(dst_row_bytes));
        const raw_info = dst_info.toC();
        return c.skz_bitmap_read_pixels(self.ptr, &raw_info, dst.ptr, dst_row_bytes, src_x, src_y);
    }

    pub fn extractSubset(self: Bitmap, subset: math.IRect) ?Bitmap {
        const p = c.skz_bitmap_extract_subset(self.ptr, subset) orelse return null;
        return .{ .ptr = p };
    }

    pub fn asImage(self: Bitmap) ?Image {
        const p = c.skz_bitmap_as_image(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeShader(self: Bitmap, tmx: color_mod.TileMode, tmy: color_mod.TileMode, sampling: SamplingOptions, local_matrix: ?math.Matrix) ?effects.Shader {
        const s = sampling.toC();
        const p = c.skz_bitmap_make_shader(self.ptr, @backingInt(tmx), @backingInt(tmy), &s, if (local_matrix) |*m| m else null) orelse return null;
        return .{ .ptr = p };
    }
};
