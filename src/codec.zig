const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const Data = @import("data.zig").Data;
const image = @import("image.zig");

pub const EncodedImageFormat = enum(c_int) {
    bmp = 0,
    gif = 1,
    ico = 2,
    jpeg = 3,
    png = 4,
    wbmp = 5,
    webp = 6,
    pkm = 7,
    ktx = 8,
    astc = 9,
    dng = 10,
    heif = 11,
    avif = 12,
    jpegxl = 13,
    unknown = -1,
};

pub const CodecResult = enum(c_int) {
    success = 0,
    incomplete_input = 1,
    error_in_input = 2,
    invalid_conversion = 3,
    invalid_scale = 4,
    invalid_parameters = 5,
    invalid_input = 6,
    could_not_rewind = 7,
    internal_error = 8,
    unimplemented = 9,
    _,
};

pub const DisposalMethod = enum(c_int) {
    keep = 1,
    restore_bg_color = 2,
    restore_previous = 3,
    _,
};

pub const AnimationBlend = enum(c_int) {
    src_over = 0,
    src = 1,
    _,
};

pub const FrameInfo = struct {
    required_frame: i32,
    duration_ms: i32,
    fully_received: bool,
    alpha_type: color_mod.AlphaType,
    has_alpha_within_bounds: bool,
    disposal_method: DisposalMethod,
    blend: AnimationBlend,
    frame_rect: math.IRect,
};

pub const EncoderFrame = struct {
    pixmap: image.Pixmap,
    duration_ms: i32,
};

pub const no_frame: i32 = -1;
pub const repetition_count_infinite: i32 = -1;

/// Image decoder supporting PNG, JPEG, WebP, GIF, BMP, ICO, including multi-frame animations (`SkCodec`).
pub const Codec = struct {
    ptr: *c.SkzCodec,

    pub fn fromData(data: Data) error{UnsupportedFormat}!Codec {
        const p = c.skz_codec_new_from_data(data.ptr) orelse return error.UnsupportedFormat;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *Codec) void {
        c.skz_codec_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn getInfo(self: Codec) image.ImageInfo {
        return image.ImageInfo.fromC(c.skz_codec_get_info(self.ptr));
    }

    pub fn getOrigin(self: Codec) color_mod.EncodedOrigin {
        return @fromBackingInt(c.skz_codec_get_origin(self.ptr));
    }

    pub fn getScaledDimensions(self: Codec, desired_scale: f32) math.ISize {
        return c.skz_codec_get_scaled_dimensions(self.ptr, desired_scale);
    }

    pub fn getEncodedFormat(self: Codec) EncodedImageFormat {
        const raw = c.skz_codec_get_encoded_format(self.ptr);
        return if (raw >= 0 and raw <= 13) @fromBackingInt(raw) else .unknown;
    }

    pub fn getFrameCount(self: Codec) i32 {
        return c.skz_codec_get_frame_count(self.ptr);
    }

    pub fn getRepetitionCount(self: Codec) i32 {
        return c.skz_codec_get_repetition_count(self.ptr);
    }

    pub fn getFrameInfo(self: Codec, index: i32) ?FrameInfo {
        var raw: c.SkzCodecFrameInfo = .{};
        if (!c.skz_codec_get_frame_info(self.ptr, index, &raw)) return null;
        return .{
            .required_frame = raw.required_frame,
            .duration_ms = raw.duration_ms,
            .fully_received = raw.fully_received,
            .alpha_type = @fromBackingInt(raw.alpha_type),
            .has_alpha_within_bounds = raw.has_alpha_within_bounds,
            .disposal_method = @fromBackingInt(raw.disposal_method),
            .blend = @fromBackingInt(raw.blend),
            .frame_rect = raw.frame_rect,
        };
    }

    pub fn getPixels(self: Codec, dst_info: image.ImageInfo, dst: []u8, row_bytes: usize) CodecResult {
        std.debug.assert(dst.len >= dst_info.computeByteSize(row_bytes));
        const raw_info = dst_info.toC();
        return @fromBackingInt(c.skz_codec_get_pixels(self.ptr, &raw_info, dst.ptr, row_bytes));
    }

    pub fn getPixelsForFrame(self: Codec, dst_info: image.ImageInfo, dst: []u8, row_bytes: usize, frame_index: i32, prior_frame: i32) CodecResult {
        std.debug.assert(dst.len >= dst_info.computeByteSize(row_bytes));
        const raw_info = dst_info.toC();
        return @fromBackingInt(c.skz_codec_get_pixels_frame(self.ptr, &raw_info, dst.ptr, row_bytes, frame_index, prior_frame));
    }

    pub fn startIncrementalDecode(self: Codec, dst_info: image.ImageInfo, dst: []u8, row_bytes: usize, frame_index: i32, prior_frame: i32) CodecResult {
        std.debug.assert(dst.len >= dst_info.computeByteSize(row_bytes));
        const raw_info = dst_info.toC();
        return @fromBackingInt(c.skz_codec_start_incremental_decode(self.ptr, &raw_info, dst.ptr, row_bytes, frame_index, prior_frame));
    }

    pub fn incrementalDecode(self: Codec, out_rows_decoded: ?*i32) CodecResult {
        return @fromBackingInt(c.skz_codec_incremental_decode(self.ptr, out_rows_decoded));
    }
};

pub fn encodePng(pixmap: image.Pixmap, zlib_level: i32) error{EncodeFailed}!Data {
    const raw_info = pixmap.info.toC();
    const p = c.skz_encode_png_pixmap(&raw_info, pixmap.pixels.ptr, pixmap.row_bytes, zlib_level) orelse
        return error.EncodeFailed;
    return .{ .ptr = p };
}

pub fn encodeJpeg(pixmap: image.Pixmap, quality: i32) error{EncodeFailed}!Data {
    const raw_info = pixmap.info.toC();
    const p = c.skz_encode_jpeg_pixmap(&raw_info, pixmap.pixels.ptr, pixmap.row_bytes, quality) orelse
        return error.EncodeFailed;
    return .{ .ptr = p };
}

pub fn encodeWebp(pixmap: image.Pixmap, quality: f32, lossless: bool) error{EncodeFailed}!Data {
    const raw_info = pixmap.info.toC();
    const p = c.skz_encode_webp_pixmap(&raw_info, pixmap.pixels.ptr, pixmap.row_bytes, quality, lossless) orelse
        return error.EncodeFailed;
    return .{ .ptr = p };
}

pub fn encodeAnimatedWebp(allocator: std.mem.Allocator, frames: []const EncoderFrame, quality: f32, lossless: bool) error{ OutOfMemory, EncodeFailed }!Data {
    if (frames.len == 0) return error.EncodeFailed;
    const raw_frames = try allocator.alloc(c.SkzEncoderFrame, frames.len);
    defer allocator.free(raw_frames);
    for (frames, raw_frames) |f, *out| {
        out.* = .{
            .info = f.pixmap.info.toC(),
            .pixels = f.pixmap.pixels.ptr,
            .row_bytes = f.pixmap.row_bytes,
            .duration_ms = f.duration_ms,
        };
    }
    const p = c.skz_encode_animated_webp(raw_frames.ptr, raw_frames.len, quality, lossless) orelse
        return error.EncodeFailed;
    return .{ .ptr = p };
}
