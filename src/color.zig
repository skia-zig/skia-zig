const std = @import("std");
const c = @import("c.zig");

/// 32-bit unpremultiplied ARGB color (`0xAARRGGBB`), ABI-compatible with `SkColor`.
/// Packed LSB-to-MSB so `@backingInt(color)` is always `(a << 24) | (r << 16) | (g << 8) | b`.
pub const Color = packed struct(u32) {
    b: u8 = 0,
    g: u8 = 0,
    r: u8 = 0,
    a: u8 = 0xFF,

    pub const transparent: Color = fromU32(0x00000000);
    pub const black: Color = fromU32(0xFF000000);
    pub const dk_gray: Color = fromU32(0xFF444444);
    pub const gray: Color = fromU32(0xFF888888);
    pub const lt_gray: Color = fromU32(0xFFCCCCCC);
    pub const white: Color = fromU32(0xFFFFFFFF);
    pub const red: Color = fromU32(0xFFFF0000);
    pub const green: Color = fromU32(0xFF00FF00);
    pub const blue: Color = fromU32(0xFF0000FF);
    pub const yellow: Color = fromU32(0xFFFFFF00);
    pub const cyan: Color = fromU32(0xFF00FFFF);
    pub const magenta: Color = fromU32(0xFFFF00FF);

    pub inline fn fromArgb(a: u8, r: u8, g: u8, b: u8) Color {
        return .{ .a = a, .r = r, .g = g, .b = b };
    }

    pub inline fn fromRgb(r: u8, g: u8, b: u8) Color {
        return .{ .a = 0xFF, .r = r, .g = g, .b = b };
    }

    pub inline fn fromU32(argb: u32) Color {
        return @fromBackingInt(argb);
    }

    pub inline fn toU32(self: Color) u32 {
        return @backingInt(self);
    }

    pub inline fn withAlpha(self: Color, a: u8) Color {
        return .{ .a = a, .r = self.r, .g = self.g, .b = self.b };
    }

    pub inline fn toColor4f(self: Color) Color4f {
        const inv = 1.0 / 255.0;
        return .{
            .r = @as(f32, @floatFromInt(self.r)) * inv,
            .g = @as(f32, @floatFromInt(self.g)) * inv,
            .b = @as(f32, @floatFromInt(self.b)) * inv,
            .a = @as(f32, @floatFromInt(self.a)) * inv,
        };
    }

    /// Converts HSV (h in [0, 360), s in [0, 1], v in [0, 1]) + alpha to Color.
    pub fn fromHsv(h_deg: f32, s_in: f32, v_in: f32, alpha: u8) Color {
        const s = std.math.clamp(s_in, 0.0, 1.0);
        const v = std.math.clamp(v_in, 0.0, 1.0);
        const h = @mod(h_deg, 360.0);
        const c_val = v * s;
        const x = c_val * (1.0 - @abs(@mod(h / 60.0, 2.0) - 1.0));
        const m = v - c_val;
        const rgb: [3]f32 = if (h < 60)
            .{ c_val, x, 0 }
        else if (h < 120)
            .{ x, c_val, 0 }
        else if (h < 180)
            .{ 0, c_val, x }
        else if (h < 240)
            .{ 0, x, c_val }
        else if (h < 300)
            .{ x, 0, c_val }
        else
            .{ c_val, 0, x };
        return fromArgb(
            alpha,
            @intFromFloat(@round((rgb[0] + m) * 255.0)),
            @intFromFloat(@round((rgb[1] + m) * 255.0)),
            @intFromFloat(@round((rgb[2] + m) * 255.0)),
        );
    }

    pub inline fn eql(self: Color, other: Color) bool {
        return self.toU32() == other.toU32();
    }
};

/// Floating-point RGBA color, ABI-compatible with `SkColor4f`.
pub const Color4f = extern struct {
    r: f32 = 0,
    g: f32 = 0,
    b: f32 = 0,
    a: f32 = 1,

    pub const transparent: Color4f = .{ .r = 0, .g = 0, .b = 0, .a = 0 };
    pub const black: Color4f = .{ .r = 0, .g = 0, .b = 0, .a = 1 };
    pub const white: Color4f = .{ .r = 1, .g = 1, .b = 1, .a = 1 };
    pub const red: Color4f = .{ .r = 1, .g = 0, .b = 0, .a = 1 };
    pub const green: Color4f = .{ .r = 0, .g = 1, .b = 0, .a = 1 };
    pub const blue: Color4f = .{ .r = 0, .g = 0, .b = 1, .a = 1 };

    pub inline fn init(r: f32, g: f32, b: f32, a: f32) Color4f {
        return .{ .r = r, .g = g, .b = b, .a = a };
    }

    pub inline fn fromColor(color: Color) Color4f {
        return color.toColor4f();
    }

    pub inline fn toColor(self: Color4f) Color {
        return Color.fromArgb(
            @intFromFloat(@round(std.math.clamp(self.a, 0.0, 1.0) * 255.0)),
            @intFromFloat(@round(std.math.clamp(self.r, 0.0, 1.0) * 255.0)),
            @intFromFloat(@round(std.math.clamp(self.g, 0.0, 1.0) * 255.0)),
            @intFromFloat(@round(std.math.clamp(self.b, 0.0, 1.0) * 255.0)),
        );
    }

    pub inline fn withAlpha(self: Color4f, a: f32) Color4f {
        return .{ .r = self.r, .g = self.g, .b = self.b, .a = a };
    }

    pub inline fn eql(self: Color4f, other: Color4f) bool {
        return self.r == other.r and self.g == other.g and self.b == other.b and self.a == other.a;
    }
};

pub const AlphaType = enum(c_int) {
    unknown = 0,
    @"opaque" = 1,
    premul = 2,
    unpremul = 3,
};

pub const ColorType = enum(c_int) {
    unknown = 0,
    alpha_8 = 1,
    rgb_565 = 2,
    argb_4444 = 3,
    rgba_8888 = 4,
    rgb_888x = 5,
    bgra_8888 = 6,
    rgba_1010102 = 7,
    bgra_1010102 = 8,
    rgb_101010x = 9,
    bgr_101010x = 10,
    bgr_101010x_xr = 11,
    bgra_10101010_xr = 12,
    rgba_10x6 = 13,
    gray_8 = 14,
    rgba_f16_norm = 15,
    rgba_f16 = 16,
    rgb_f16f16f16x = 17,
    rgba_f32 = 18,
    r8g8_unorm = 19,
    a16_float = 20,
    r16_float = 21,
    r16g16_float = 22,
    a16_unorm = 23,
    r16_unorm = 24,
    r16g16_unorm = 25,
    r16g16b16a16_unorm = 26,
    srgba_8888 = 27,
    r8_unorm = 28,

    pub const n32: ColorType = if (@import("builtin").target.os.tag == .windows) .bgra_8888 else .rgba_8888;

    pub fn bytesPerPixel(self: ColorType) usize {
        return switch (self) {
            .unknown => 0,
            .alpha_8, .gray_8, .r8_unorm => 1,
            .rgb_565, .argb_4444, .r8g8_unorm, .a16_float, .r16_float, .a16_unorm, .r16_unorm => 2,
            .rgba_8888, .rgb_888x, .bgra_8888, .rgba_1010102, .bgra_1010102, .rgb_101010x, .bgr_101010x, .bgr_101010x_xr, .r16g16_float, .r16g16_unorm, .srgba_8888 => 4,
            .bgra_10101010_xr, .rgba_10x6, .rgba_f16_norm, .rgba_f16, .rgb_f16f16f16x, .r16g16b16a16_unorm => 8,
            .rgba_f32 => 16,
        };
    }
};

pub const BlendMode = enum(c_int) {
    clear = 0,
    src = 1,
    dst = 2,
    src_over = 3,
    dst_over = 4,
    src_in = 5,
    dst_in = 6,
    src_out = 7,
    dst_out = 8,
    src_atop = 9,
    dst_atop = 10,
    xor = 11,
    plus = 12,
    modulate = 13,
    screen = 14,
    overlay = 15,
    darken = 16,
    lighten = 17,
    color_dodge = 18,
    color_burn = 19,
    hard_light = 20,
    soft_light = 21,
    difference = 22,
    exclusion = 23,
    multiply = 24,
    hue = 25,
    saturation = 26,
    color = 27,
    luminosity = 28,
};

pub const TileMode = enum(c_int) {
    clamp = 0,
    repeat = 1,
    mirror = 2,
    decal = 3,
};

pub const FilterMode = enum(c_int) {
    nearest = 0,
    linear = 1,
};

pub const MipmapMode = enum(c_int) {
    none = 0,
    nearest = 1,
    linear = 2,
};

pub const PixelGeometry = enum(c_int) {
    unknown = 0,
    rgb_h = 1,
    bgr_h = 2,
    rgb_v = 3,
    bgr_v = 4,
};

pub const EncodedOrigin = enum(c_int) {
    top_left = 1,
    top_right = 2,
    bottom_right = 3,
    bottom_left = 4,
    left_top = 5,
    right_top = 6,
    right_bottom = 7,
    left_bottom = 8,
};

pub const TransferFn = c.SkzTransferFn;

/// Reference-counted Skia `SkColorSpace`.
pub const ColorSpace = struct {
    ptr: *c.SkzColorSpace,

    pub fn makeSrgb() ColorSpace {
        return .{ .ptr = c.skz_color_space_make_srgb() };
    }

    pub fn makeSrgbLinear() ColorSpace {
        return .{ .ptr = c.skz_color_space_make_srgb_linear() };
    }

    pub fn makeDisplayP3() ColorSpace {
        return .{ .ptr = c.skz_color_space_make_display_p3() };
    }

    pub fn makeRec2020() ColorSpace {
        return .{ .ptr = c.skz_color_space_make_rec2020() };
    }

    pub fn makeRgb(transfer_fn: TransferFn, gamut_3x3: [9]f32) ?ColorSpace {
        const p = c.skz_color_space_make_rgb(&transfer_fn, &gamut_3x3) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeIcc(icc_bytes: []const u8) ?ColorSpace {
        if (icc_bytes.len == 0) return null;
        const p = c.skz_color_space_make_icc(icc_bytes.ptr, icc_bytes.len) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeLinearGamma(self: ColorSpace) ColorSpace {
        return .{ .ptr = c.skz_color_space_make_linear_gamma(self.ptr) };
    }

    pub fn makeSrgbGamma(self: ColorSpace) ColorSpace {
        return .{ .ptr = c.skz_color_space_make_srgb_gamma(self.ptr) };
    }

    pub fn isSrgb(self: ColorSpace) bool {
        return c.skz_color_space_is_srgb(self.ptr);
    }

    pub fn gammaCloseToSrgb(self: ColorSpace) bool {
        return c.skz_color_space_gamma_close_to_srgb(self.ptr);
    }

    pub fn gammaIsLinear(self: ColorSpace) bool {
        return c.skz_color_space_gamma_is_linear(self.ptr);
    }

    pub fn eql(self: ColorSpace, other: ColorSpace) bool {
        return c.skz_color_space_equals(self.ptr, other.ptr);
    }

    pub fn clone(self: ColorSpace) ColorSpace {
        c.skz_color_space_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *ColorSpace) void {
        c.skz_color_space_unref(self.ptr);
        self.* = undefined;
    }
};
