const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const Data = @import("data.zig").Data;
const path_mod = @import("path.zig");
const image_mod = @import("image.zig");
const picture_mod = @import("picture.zig");

pub const BlurStyle = enum(c_int) {
    normal = 0,
    solid = 1,
    outer = 2,
    inner = 3,
};

pub const TrimMode = enum(c_int) {
    normal = 0,
    inverted = 1,
};

pub const Path1DStyle = enum(c_int) {
    translate = 0,
    rotate = 1,
    morph = 2,
};

/// HDR Gainmap metadata parameters (ISO 21496-1 / UltraHDR).
pub const GainmapInfo = struct {
    pub const BaseImageType = enum(c_int) {
        sdr = 0,
        hdr = 1,
    };
    pub const Type = enum(c_int) {
        default = 0,
        apple = 1,
    };

    gainmap_ratio_min: color_mod.Color4f = .{ .r = 1, .g = 1, .b = 1, .a = 1 },
    gainmap_ratio_max: color_mod.Color4f = .{ .r = 2, .g = 2, .b = 2, .a = 1 },
    gainmap_gamma: color_mod.Color4f = .{ .r = 1, .g = 1, .b = 1, .a = 1 },
    epsilon_sdr: color_mod.Color4f = .{ .r = 0, .g = 0, .b = 0, .a = 1 },
    epsilon_hdr: color_mod.Color4f = .{ .r = 0, .g = 0, .b = 0, .a = 1 },
    display_ratio_sdr: f32 = 1.0,
    display_ratio_hdr: f32 = 2.0,
    base_image_type: BaseImageType = .sdr,
    type: Type = .default,
    gainmap_math_color_space: ?color_mod.ColorSpace = null,

    pub fn toC(self: GainmapInfo) c.SkzGainmapInfo {
        return .{
            .gainmap_ratio_min = self.gainmap_ratio_min,
            .gainmap_ratio_max = self.gainmap_ratio_max,
            .gainmap_gamma = self.gainmap_gamma,
            .epsilon_sdr = self.epsilon_sdr,
            .epsilon_hdr = self.epsilon_hdr,
            .display_ratio_sdr = self.display_ratio_sdr,
            .display_ratio_hdr = self.display_ratio_hdr,
            .base_image_type = @backingInt(self.base_image_type),
            .type = @backingInt(self.type),
            .gainmap_math_color_space = if (self.gainmap_math_color_space) |cs| cs.ptr else null,
        };
    }

    pub fn serialize(self: GainmapInfo) ?Data {
        const raw = self.toC();
        const p = c.skz_gainmap_info_serialize(&raw) orelse return null;
        return .{ .ptr = p };
    }

    /// Parses an ISO 21496-1 gainmap metadata blob.
    /// If `gainmap_math_color_space` is non-null on the returned struct, caller owns its ref and must call `.deinit()`.
    pub fn parse(bytes: []const u8) ?GainmapInfo {
        if (bytes.len == 0) return null;
        var raw: c.SkzGainmapInfo = .{};
        if (!c.skz_gainmap_info_parse(bytes.ptr, bytes.len, &raw)) return null;
        return .{
            .gainmap_ratio_min = raw.gainmap_ratio_min,
            .gainmap_ratio_max = raw.gainmap_ratio_max,
            .gainmap_gamma = raw.gainmap_gamma,
            .epsilon_sdr = raw.epsilon_sdr,
            .epsilon_hdr = raw.epsilon_hdr,
            .display_ratio_sdr = raw.display_ratio_sdr,
            .display_ratio_hdr = raw.display_ratio_hdr,
            .base_image_type = @fromBackingInt(raw.base_image_type),
            .type = @fromBackingInt(raw.type),
            .gainmap_math_color_space = if (raw.gainmap_math_color_space) |cs| .{ .ptr = cs } else null,
        };
    }

    pub fn isUltraHdrV1Compatible(self: GainmapInfo) bool {
        const raw = self.toC();
        return c.skz_gainmap_info_is_ultrahdr_v1_compatible(&raw);
    }
};

pub const ColorChannel = enum(c_int) {
    r = 0,
    g = 1,
    b = 2,
    a = 3,
};

pub const InvertStyle = enum(c_int) {
    no_invert = 0,
    invert_brightness = 1,
    invert_lightness = 2,
};

pub const GradientColorSpace = enum(u8) {
    destination = 0,
    srgb_linear = 1,
    lab = 2,
    oklab = 3,
    oklab_gamut_map = 4,
    lch = 5,
    oklch = 6,
    oklch_gamut_map = 7,
    srgb = 8,
    hsl = 9,
    hwb = 10,
    display_p3 = 11,
    rec2020 = 12,
    prophoto_rgb = 13,
    a98_rgb = 14,
};

pub const GradientHueMethod = enum(u8) {
    shorter = 0,
    longer = 1,
    increasing = 2,
    decreasing = 3,
};

pub const GradientInterpolation = struct {
    in_premul: bool = false,
    color_space: GradientColorSpace = .destination,
    hue_method: GradientHueMethod = .shorter,

    pub fn toC(self: GradientInterpolation) c.SkzGradientInterpolation {
        return .{
            .in_premul = self.in_premul,
            .color_space = @backingInt(self.color_space),
            .hue_method = @backingInt(self.hue_method),
        };
    }
};

pub const HighContrastConfig = struct {
    grayscale: bool = false,
    invert_style: InvertStyle = .no_invert,
    contrast: f32 = 0.0,

    pub fn toC(self: HighContrastConfig) c.SkzHighContrastConfig {
        return .{
            .grayscale = self.grayscale,
            .invert_style = @backingInt(self.invert_style),
            .contrast = self.contrast,
        };
    }
};

pub const RuntimeUniformType = enum(c_int) {
    float = 0,
    float2 = 1,
    float3 = 2,
    float4 = 3,
    float2x2 = 4,
    float3x3 = 5,
    float4x4 = 6,
    int = 7,
    int2 = 8,
    int3 = 9,
    int4 = 10,
};

pub const RuntimeChildType = enum(c_int) {
    shader = 0,
    color_filter = 1,
    blender = 2,
};

pub const RuntimeUniformInfo = struct {
    name: []const u8,
    offset: usize,
    type: RuntimeUniformType,
    count: i32,
    flags: u32,
};

pub const RuntimeChildInfo = struct {
    name: []const u8,
    type: RuntimeChildType,
    index: i32,
};

/// Reference-counted `SkShader`.
pub const Shader = struct {
    ptr: *c.SkzShader,

    pub fn empty() Shader {
        return .{ .ptr = c.skz_shader_make_empty() };
    }

    pub fn makeColor(col: color_mod.Color) Shader {
        return .{ .ptr = c.skz_shader_make_color(col.toU32()) };
    }

    pub fn makeColor4f(col: color_mod.Color4f, cs: ?color_mod.ColorSpace) Shader {
        return .{ .ptr = c.skz_shader_make_color4f(col, if (cs) |v| v.ptr else null) };
    }

    pub fn makeBlend(mode: color_mod.BlendMode, dst: Shader, src: Shader) ?Shader {
        const p = c.skz_shader_make_blend(@backingInt(mode), dst.ptr, src.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeLinearGradient(
        p0: math.Point,
        p1: math.Point,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        return makeLinearGradientEx(p0, p1, colors, positions, tile_mode, null, .{}, local_matrix);
    }

    pub fn makeLinearGradientEx(
        p0: math.Point,
        p1: math.Point,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        cs: ?color_mod.ColorSpace,
        interp: GradientInterpolation,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        if (colors.len == 0) return null;
        if (positions) |pos| std.debug.assert(pos.len == colors.len);
        const raw_interp = interp.toC();
        const p = c.skz_shader_make_linear_gradient_ex(
            p0,
            p1,
            colors.ptr,
            if (positions) |pos| pos.ptr else null,
            colors.len,
            @backingInt(tile_mode),
            if (cs) |v| v.ptr else null,
            &raw_interp,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    /// Creates an HDR Gainmap shader blending `base_img` and `gainmap_img` for a display with `dst_hdr_ratio`.
    pub fn makeGainmap(
        base_img: image_mod.Image,
        base_rect: math.Rect,
        base_sampling: image_mod.SamplingOptions,
        gainmap_img: image_mod.Image,
        gainmap_rect: math.Rect,
        gainmap_sampling: image_mod.SamplingOptions,
        info: GainmapInfo,
        dst_rect: math.Rect,
        dst_hdr_ratio: f32,
        dst_cs: ?color_mod.ColorSpace,
    ) ?Shader {
        const bs = base_sampling.toC();
        const gs = gainmap_sampling.toC();
        const raw_info = info.toC();
        const p = c.skz_shader_make_gainmap(
            base_img.ptr,
            base_rect,
            &bs,
            gainmap_img.ptr,
            gainmap_rect,
            &gs,
            &raw_info,
            dst_rect,
            dst_hdr_ratio,
            if (dst_cs) |cs| cs.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeRadialGradient(
        center: math.Point,
        radius: f32,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        return makeRadialGradientEx(center, radius, colors, positions, tile_mode, null, .{}, local_matrix);
    }

    pub fn makeRadialGradientEx(
        center: math.Point,
        radius: f32,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        cs: ?color_mod.ColorSpace,
        interp: GradientInterpolation,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        if (colors.len == 0) return null;
        if (positions) |pos| std.debug.assert(pos.len == colors.len);
        const raw_interp = interp.toC();
        const p = c.skz_shader_make_radial_gradient_ex(
            center,
            radius,
            colors.ptr,
            if (positions) |pos| pos.ptr else null,
            colors.len,
            @backingInt(tile_mode),
            if (cs) |v| v.ptr else null,
            &raw_interp,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeTwoPointConicalGradient(
        start: math.Point,
        start_radius: f32,
        end: math.Point,
        end_radius: f32,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        return makeTwoPointConicalGradientEx(start, start_radius, end, end_radius, colors, positions, tile_mode, null, .{}, local_matrix);
    }

    pub fn makeTwoPointConicalGradientEx(
        start: math.Point,
        start_radius: f32,
        end: math.Point,
        end_radius: f32,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        cs: ?color_mod.ColorSpace,
        interp: GradientInterpolation,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        if (colors.len == 0) return null;
        if (positions) |pos| std.debug.assert(pos.len == colors.len);
        const raw_interp = interp.toC();
        const p = c.skz_shader_make_two_point_conical_gradient_ex(
            start,
            start_radius,
            end,
            end_radius,
            colors.ptr,
            if (positions) |pos| pos.ptr else null,
            colors.len,
            @backingInt(tile_mode),
            if (cs) |v| v.ptr else null,
            &raw_interp,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeSweepGradient(
        center: math.Point,
        start_angle: f32,
        end_angle: f32,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        return makeSweepGradientEx(center, start_angle, end_angle, colors, positions, tile_mode, null, .{}, local_matrix);
    }

    pub fn makeSweepGradientEx(
        center: math.Point,
        start_angle: f32,
        end_angle: f32,
        colors: []const color_mod.Color4f,
        positions: ?[]const f32,
        tile_mode: color_mod.TileMode,
        cs: ?color_mod.ColorSpace,
        interp: GradientInterpolation,
        local_matrix: ?math.Matrix,
    ) ?Shader {
        if (colors.len == 0) return null;
        if (positions) |pos| std.debug.assert(pos.len == colors.len);
        const raw_interp = interp.toC();
        const p = c.skz_shader_make_sweep_gradient_ex(
            center,
            start_angle,
            end_angle,
            colors.ptr,
            if (positions) |pos| pos.ptr else null,
            colors.len,
            @backingInt(tile_mode),
            if (cs) |v| v.ptr else null,
            &raw_interp,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeFractalNoise(freq_x: f32, freq_y: f32, octaves: i32, seed: f32, tile_size: ?math.ISize) ?Shader {
        const p = c.skz_shader_make_fractal_noise(freq_x, freq_y, octaves, seed, if (tile_size) |*ts| ts else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeTurbulence(freq_x: f32, freq_y: f32, octaves: i32, seed: f32, tile_size: ?math.ISize) ?Shader {
        const p = c.skz_shader_make_turbulence(freq_x, freq_y, octaves, seed, if (tile_size) |*ts| ts else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn withLocalMatrix(self: Shader, local_matrix: math.Matrix) Shader {
        return .{ .ptr = c.skz_shader_with_local_matrix(self.ptr, &local_matrix) };
    }

    pub fn clone(self: Shader) Shader {
        c.skz_shader_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Shader) void {
        c.skz_shader_unref(self.ptr);
        self.* = undefined;
    }
};

/// Reference-counted `SkColorFilter`.
pub const ColorFilter = struct {
    ptr: *c.SkzColorFilter,

    pub fn makeBlend(col: color_mod.Color, mode: color_mod.BlendMode) ?ColorFilter {
        const p = c.skz_color_filter_make_blend(col.toU32(), @backingInt(mode)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeBlend4f(col: color_mod.Color4f, cs: ?color_mod.ColorSpace, mode: color_mod.BlendMode) ?ColorFilter {
        const p = c.skz_color_filter_make_blend4f(col, if (cs) |v| v.ptr else null, @backingInt(mode)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeMatrix(row_major_20: [20]f32) ColorFilter {
        return .{ .ptr = c.skz_color_filter_make_matrix(&row_major_20) };
    }

    pub fn makeHslaMatrix(row_major_20: [20]f32) ColorFilter {
        return .{ .ptr = c.skz_color_filter_make_hsla_matrix(&row_major_20) };
    }

    pub fn makeCompose(outer: ColorFilter, inner: ColorFilter) ?ColorFilter {
        const p = c.skz_color_filter_make_compose(outer.ptr, inner.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeLerp(t: f32, dst: ColorFilter, src: ColorFilter) ?ColorFilter {
        const p = c.skz_color_filter_make_lerp(t, dst.ptr, src.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeTable(table: [256]u8) ?ColorFilter {
        const p = c.skz_color_filter_make_table(&table) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeTableArgb(table_a: ?*const [256]u8, table_r: ?*const [256]u8, table_g: ?*const [256]u8, table_b: ?*const [256]u8) ?ColorFilter {
        const p = c.skz_color_filter_make_table_argb(table_a, table_r, table_g, table_b) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeLighting(mul: color_mod.Color, add: color_mod.Color) ?ColorFilter {
        const p = c.skz_color_filter_make_lighting(mul.toU32(), add.toU32()) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeLuma() ColorFilter {
        return .{ .ptr = c.skz_color_filter_make_luma() };
    }

    pub fn makeSrgbToLinear() ColorFilter {
        return .{ .ptr = c.skz_color_filter_make_srgb_to_linear() };
    }

    pub fn makeLinearToSrgb() ColorFilter {
        return .{ .ptr = c.skz_color_filter_make_linear_to_srgb() };
    }

    pub fn makeHighContrast(cfg: HighContrastConfig) ?ColorFilter {
        const raw = cfg.toC();
        const p = c.skz_color_filter_make_high_contrast(&raw) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: ColorFilter) ColorFilter {
        c.skz_color_filter_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *ColorFilter) void {
        c.skz_color_filter_unref(self.ptr);
        self.* = undefined;
    }
};

/// Reference-counted `SkMaskFilter`.
pub const MaskFilter = struct {
    ptr: *c.SkzMaskFilter,

    pub fn makeBlur(style: BlurStyle, sigma: f32, respect_ctm: bool) ?MaskFilter {
        const p = c.skz_mask_filter_make_blur(@backingInt(style), sigma, respect_ctm) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeShader(shader: Shader) ?MaskFilter {
        const p = c.skz_mask_filter_make_shader(shader.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: MaskFilter) MaskFilter {
        c.skz_mask_filter_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *MaskFilter) void {
        c.skz_mask_filter_unref(self.ptr);
        self.* = undefined;
    }
};

/// Reference-counted `SkImageFilter`.
pub const ImageFilter = struct {
    ptr: *c.SkzImageFilter,

    pub fn makeBlur(sigma_x: f32, sigma_y: f32, tile_mode: color_mod.TileMode, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_blur(sigma_x, sigma_y, @backingInt(tile_mode), if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDropShadow(dx: f32, dy: f32, sigma_x: f32, sigma_y: f32, col: color_mod.Color, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_drop_shadow(dx, dy, sigma_x, sigma_y, col.toU32(), if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDropShadowOnly(dx: f32, dy: f32, sigma_x: f32, sigma_y: f32, col: color_mod.Color, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_drop_shadow_only(dx, dy, sigma_x, sigma_y, col.toU32(), if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeOffset(dx: f32, dy: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_offset(dx, dy, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeColorFilter(cf: ColorFilter, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_color_filter(cf.ptr, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeCompose(outer: ImageFilter, inner: ImageFilter) ?ImageFilter {
        const p = c.skz_image_filter_make_compose(outer.ptr, inner.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeBlend(mode: color_mod.BlendMode, bg: ?ImageFilter, fg: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_blend(@backingInt(mode), if (bg) |b| b.ptr else null, if (fg) |f| f.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeBlendWithBlender(blender: Blender, bg: ?ImageFilter, fg: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_blend_with_blender(blender.ptr, if (bg) |b| b.ptr else null, if (fg) |f| f.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeArithmetic(k1: f32, k2: f32, k3: f32, k4: f32, enforce_pm: bool, bg: ?ImageFilter, fg: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_arithmetic(k1, k2, k3, k4, enforce_pm, if (bg) |b| b.ptr else null, if (fg) |f| f.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeCrop(rect: math.Rect, tile_mode: color_mod.TileMode, input: ?ImageFilter) ?ImageFilter {
        const p = c.skz_image_filter_make_crop(rect, @backingInt(tile_mode), if (input) |i| i.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDisplacementMap(x_ch: ColorChannel, y_ch: ColorChannel, scale: f32, displacement: ?ImageFilter, color_input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_displacement_map(@backingInt(x_ch), @backingInt(y_ch), scale, if (displacement) |d| d.ptr else null, if (color_input) |ci| ci.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeImage(img: image_mod.Image, src_rect: math.Rect, dst_rect: math.Rect, sampling: image_mod.SamplingOptions) ?ImageFilter {
        const s = sampling.toC();
        const p = c.skz_image_filter_make_image(img.ptr, src_rect, dst_rect, &s) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeMagnifier(lens_bounds: math.Rect, zoom_amount: f32, inset: f32, sampling: image_mod.SamplingOptions, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const s = sampling.toC();
        const p = c.skz_image_filter_make_magnifier(lens_bounds, zoom_amount, inset, &s, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeMatrixConvolution(kernel_size: math.ISize, kernel: []const f32, gain: f32, bias: f32, kernel_offset: math.IPoint, tile_mode: color_mod.TileMode, convolve_alpha: bool, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        std.debug.assert(kernel.len == @as(usize, @intCast(kernel_size.width)) * @as(usize, @intCast(kernel_size.height)));
        const p = c.skz_image_filter_make_matrix_convolution(kernel_size, kernel.ptr, gain, bias, kernel_offset, @backingInt(tile_mode), convolve_alpha, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeMatrixTransform(matrix: math.Matrix, sampling: image_mod.SamplingOptions, input: ?ImageFilter) ?ImageFilter {
        const s = sampling.toC();
        const p = c.skz_image_filter_make_matrix_transform(&matrix, &s, if (input) |i| i.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeMerge(filters: []const ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        var ptrs: [16]?*c.SkzImageFilter = @splat(null);
        std.debug.assert(filters.len <= ptrs.len);
        for (filters, 0..) |f, i| ptrs[i] = if (f) |v| v.ptr else null;
        const p = c.skz_image_filter_make_merge(&ptrs, filters.len, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makePicture(pic: picture_mod.Picture, target_rect: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_picture(pic.ptr, if (target_rect) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeShader(shader: Shader, dither: bool, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_shader(shader.ptr, dither, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeTile(src: math.Rect, dst: math.Rect, input: ?ImageFilter) ?ImageFilter {
        const p = c.skz_image_filter_make_tile(src, dst, if (input) |i| i.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDilate(rx: f32, ry: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_dilate(rx, ry, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeErode(rx: f32, ry: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_erode(rx, ry, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDistantLitDiffuse(dir: math.Point3, light_color: color_mod.Color, surface_scale: f32, kd: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_distant_lit_diffuse(dir, light_color.toU32(), surface_scale, kd, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makePointLitDiffuse(loc: math.Point3, light_color: color_mod.Color, surface_scale: f32, kd: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_point_lit_diffuse(loc, light_color.toU32(), surface_scale, kd, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeSpotLitDiffuse(loc: math.Point3, target: math.Point3, falloff_exp: f32, cutoff_angle: f32, light_color: color_mod.Color, surface_scale: f32, kd: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_spot_lit_diffuse(loc, target, falloff_exp, cutoff_angle, light_color.toU32(), surface_scale, kd, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDistantLitSpecular(dir: math.Point3, light_color: color_mod.Color, surface_scale: f32, ks: f32, shininess: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_distant_lit_specular(dir, light_color.toU32(), surface_scale, ks, shininess, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makePointLitSpecular(loc: math.Point3, light_color: color_mod.Color, surface_scale: f32, ks: f32, shininess: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_point_lit_specular(loc, light_color.toU32(), surface_scale, ks, shininess, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeSpotLitSpecular(loc: math.Point3, target: math.Point3, falloff_exp: f32, cutoff_angle: f32, light_color: color_mod.Color, surface_scale: f32, ks: f32, shininess: f32, input: ?ImageFilter, crop: ?math.Rect) ?ImageFilter {
        const p = c.skz_image_filter_make_spot_lit_specular(loc, target, falloff_exp, cutoff_angle, light_color.toU32(), surface_scale, ks, shininess, if (input) |i| i.ptr else null, if (crop) |*r| r else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeRuntimeShader(effect: RuntimeEffect, uniforms: ?[]const u8, child_shader_name: [:0]const u8, sample_radius: f32, input: ?ImageFilter) ?ImageFilter {
        const p = c.skz_image_filter_make_runtime_shader(
            effect.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
            child_shader_name.ptr,
            sample_radius,
            if (input) |i| i.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: ImageFilter) ImageFilter {
        c.skz_image_filter_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *ImageFilter) void {
        c.skz_image_filter_unref(self.ptr);
        self.* = undefined;
    }
};

/// Reference-counted `SkPathEffect`.
pub const PathEffect = struct {
    ptr: *c.SkzPathEffect,

    pub fn makeDash(intervals: []const f32, phase: f32) ?PathEffect {
        if (intervals.len == 0) return null;
        const p = c.skz_path_effect_make_dash(intervals.ptr, intervals.len, phase) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeCorner(radius: f32) ?PathEffect {
        const p = c.skz_path_effect_make_corner(radius) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDiscrete(seg_length: f32, dev: f32, seed: u32) ?PathEffect {
        const p = c.skz_path_effect_make_discrete(seg_length, dev, seed) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeTrim(start_t: f32, stop_t: f32, mode: TrimMode) ?PathEffect {
        const p = c.skz_path_effect_make_trim(start_t, stop_t, @backingInt(mode)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makePath1D(path: path_mod.Path, advance: f32, phase: f32, style: Path1DStyle) ?PathEffect {
        const p = c.skz_path_effect_make_path_1d(path.ptr, advance, phase, @backingInt(style)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeLine2D(width: f32, matrix: math.Matrix) ?PathEffect {
        const p = c.skz_path_effect_make_line_2d(width, &matrix) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makePath2D(matrix: math.Matrix, path: path_mod.Path) ?PathEffect {
        const p = c.skz_path_effect_make_path_2d(&matrix, path.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeCompose(outer: PathEffect, inner: PathEffect) ?PathEffect {
        const p = c.skz_path_effect_make_compose(outer.ptr, inner.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeSum(first: PathEffect, second: PathEffect) ?PathEffect {
        const p = c.skz_path_effect_make_sum(first.ptr, second.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn filterPath(self: PathEffect, src: path_mod.Path, paint: @import("paint.zig").Paint, cull_rect: ?math.Rect, ctm: ?math.Matrix) ?path_mod.Path {
        const p = c.skz_path_effect_filter_path(
            self.ptr,
            src.ptr,
            paint.ptr,
            if (cull_rect) |*r| r else null,
            if (ctm) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: PathEffect) PathEffect {
        c.skz_path_effect_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *PathEffect) void {
        c.skz_path_effect_unref(self.ptr);
        self.* = undefined;
    }
};

/// Reference-counted `SkBlender`.
pub const Blender = struct {
    ptr: *c.SkzBlender,

    pub fn makeMode(mode: color_mod.BlendMode) Blender {
        return .{ .ptr = c.skz_blender_make_mode(@backingInt(mode)) };
    }

    pub fn makeArithmetic(k1: f32, k2: f32, k3: f32, k4: f32, enforce_pm: bool) ?Blender {
        const p = c.skz_blender_make_arithmetic(k1, k2, k3, k4, enforce_pm) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: Blender) Blender {
        c.skz_blender_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Blender) void {
        c.skz_blender_unref(self.ptr);
        self.* = undefined;
    }
};

pub const RuntimeChild = union(enum) {
    none: void,
    shader: Shader,
    color_filter: ColorFilter,
    blender: Blender,

    pub fn toC(self: RuntimeChild) c.SkzRuntimeChild {
        return switch (self) {
            .none => .{ .kind = 0, .ptr = null },
            .shader => |s| .{ .kind = 1, .ptr = s.ptr },
            .color_filter => |cf| .{ .kind = 2, .ptr = cf.ptr },
            .blender => |b| .{ .kind = 3, .ptr = b.ptr },
        };
    }
};

/// SkSL programmable shader / color filter / blender (`SkRuntimeEffect`).
pub const RuntimeEffect = struct {
    ptr: *c.SkzRuntimeEffect,

    pub const CompileResult = union(enum) {
        ok: RuntimeEffect,
        err: Data,

        pub fn deinit(self: *CompileResult) void {
            switch (self.*) {
                .ok => |*e| e.deinit(),
                .err => |*d| d.deinit(),
            }
        }
    };

    pub fn makeForShader(sksl: []const u8) CompileResult {
        var err_data: ?*c.SkzData = null;
        if (c.skz_runtime_effect_make_for_shader(sksl.ptr, sksl.len, &err_data)) |p| {
            return .{ .ok = .{ .ptr = p } };
        }
        return .{ .err = .{ .ptr = err_data orelse c.skz_data_new_empty() } };
    }

    pub fn makeForColorFilter(sksl: []const u8) CompileResult {
        var err_data: ?*c.SkzData = null;
        if (c.skz_runtime_effect_make_for_color_filter(sksl.ptr, sksl.len, &err_data)) |p| {
            return .{ .ok = .{ .ptr = p } };
        }
        return .{ .err = .{ .ptr = err_data orelse c.skz_data_new_empty() } };
    }

    pub fn makeForBlender(sksl: []const u8) CompileResult {
        var err_data: ?*c.SkzData = null;
        if (c.skz_runtime_effect_make_for_blender(sksl.ptr, sksl.len, &err_data)) |p| {
            return .{ .ok = .{ .ptr = p } };
        }
        return .{ .err = .{ .ptr = err_data orelse c.skz_data_new_empty() } };
    }

    pub fn uniformSize(self: RuntimeEffect) usize {
        return c.skz_runtime_effect_uniform_size(self.ptr);
    }

    pub fn uniformCount(self: RuntimeEffect) usize {
        return c.skz_runtime_effect_uniform_count(self.ptr);
    }

    pub fn getUniform(self: RuntimeEffect, index: usize) ?RuntimeUniformInfo {
        var raw: c.SkzRuntimeUniformInfo = .{};
        if (!c.skz_runtime_effect_get_uniform(self.ptr, index, &raw)) return null;
        return .{
            .name = raw.name[0..raw.name_len],
            .offset = raw.offset,
            .type = @fromBackingInt(raw.type),
            .count = raw.count,
            .flags = raw.flags,
        };
    }

    pub fn childCount(self: RuntimeEffect) usize {
        return c.skz_runtime_effect_child_count(self.ptr);
    }

    pub fn getChild(self: RuntimeEffect, index: usize) ?RuntimeChildInfo {
        var raw: c.SkzRuntimeChildInfo = .{};
        if (!c.skz_runtime_effect_get_child(self.ptr, index, &raw)) return null;
        return .{
            .name = raw.name[0..raw.name_len],
            .type = @fromBackingInt(raw.type),
            .index = raw.index,
        };
    }

    pub fn makeShader(self: RuntimeEffect, uniforms: ?[]const u8, child_shaders: []const ?Shader, local_matrix: ?math.Matrix) ?Shader {
        var child_ptrs: [16]?*c.SkzShader = @splat(null);
        std.debug.assert(child_shaders.len <= child_ptrs.len);
        for (child_shaders, 0..) |ch, i| {
            child_ptrs[i] = if (ch) |s| s.ptr else null;
        }
        const p = c.skz_runtime_effect_make_shader(
            self.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
            if (child_shaders.len > 0) &child_ptrs else null,
            child_shaders.len,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeShaderWithChildren(self: RuntimeEffect, uniforms: ?[]const u8, children: []const RuntimeChild, local_matrix: ?math.Matrix) ?Shader {
        var raw_children: [16]c.SkzRuntimeChild = @splat(.{});
        std.debug.assert(children.len <= raw_children.len);
        for (children, 0..) |ch, i| raw_children[i] = ch.toC();
        const p = c.skz_runtime_effect_make_shader_ex(
            self.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
            if (children.len > 0) &raw_children else null,
            children.len,
            if (local_matrix) |*m| m else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeColorFilter(self: RuntimeEffect, uniforms: ?[]const u8) ?ColorFilter {
        const p = c.skz_runtime_effect_make_color_filter(
            self.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeColorFilterWithChildren(self: RuntimeEffect, uniforms: ?[]const u8, children: []const RuntimeChild) ?ColorFilter {
        var raw_children: [16]c.SkzRuntimeChild = @splat(.{});
        std.debug.assert(children.len <= raw_children.len);
        for (children, 0..) |ch, i| raw_children[i] = ch.toC();
        const p = c.skz_runtime_effect_make_color_filter_ex(
            self.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
            if (children.len > 0) &raw_children else null,
            children.len,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeBlender(self: RuntimeEffect, uniforms: ?[]const u8) ?Blender {
        const p = c.skz_runtime_effect_make_blender(
            self.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeBlenderWithChildren(self: RuntimeEffect, uniforms: ?[]const u8, children: []const RuntimeChild) ?Blender {
        var raw_children: [16]c.SkzRuntimeChild = @splat(.{});
        std.debug.assert(children.len <= raw_children.len);
        for (children, 0..) |ch, i| raw_children[i] = ch.toC();
        const p = c.skz_runtime_effect_make_blender_ex(
            self.ptr,
            if (uniforms) |u| (if (u.len > 0) u.ptr else null) else null,
            if (uniforms) |u| u.len else 0,
            if (children.len > 0) &raw_children else null,
            children.len,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn findUniform(self: RuntimeEffect, name: []const u8) ?RuntimeUniformInfo {
        const n = self.uniformCount();
        for (0..n) |i| {
            const u = self.getUniform(i) orelse continue;
            if (std.mem.eql(u8, u.name, name)) return u;
        }
        return null;
    }

    pub fn findChild(self: RuntimeEffect, name: []const u8) ?RuntimeChildInfo {
        const n = self.childCount();
        for (0..n) |i| {
            const ch = self.getChild(i) orelse continue;
            if (std.mem.eql(u8, ch.name, name)) return ch;
        }
        return null;
    }

    pub fn clone(self: RuntimeEffect) RuntimeEffect {
        c.skz_runtime_effect_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *RuntimeEffect) void {
        c.skz_runtime_effect_unref(self.ptr);
        self.* = undefined;
    }
};

/// Ergonomic pure-Zig SkSL uniform & child builder (mirrors `SkRuntimeShaderBuilder`).
pub const RuntimeShaderBuilder = struct {
    allocator: std.mem.Allocator,
    effect: RuntimeEffect,
    uniforms: []u8,
    children: []RuntimeChild,

    pub fn init(allocator: std.mem.Allocator, effect: RuntimeEffect) !RuntimeShaderBuilder {
        const u_size = effect.uniformSize();
        const uniforms: []u8 = if (u_size > 0) try allocator.alloc(u8, u_size) else &.{};
        errdefer if (u_size > 0) allocator.free(uniforms);
        @memset(uniforms, 0);

        const c_count = effect.childCount();
        const children: []RuntimeChild = if (c_count > 0) try allocator.alloc(RuntimeChild, c_count) else &.{};
        @memset(children, .none);

        return .{
            .allocator = allocator,
            .effect = effect.clone(),
            .uniforms = uniforms,
            .children = children,
        };
    }

    pub fn deinit(self: *RuntimeShaderBuilder) void {
        if (self.uniforms.len > 0) self.allocator.free(self.uniforms);
        if (self.children.len > 0) self.allocator.free(self.children);
        self.effect.deinit();
        self.* = undefined;
    }

    pub fn setUniformBytes(self: *RuntimeShaderBuilder, name: []const u8, bytes: []const u8) bool {
        const u = self.effect.findUniform(name) orelse return false;
        if (u.offset + bytes.len > self.uniforms.len) return false;
        @memcpy(self.uniforms[u.offset .. u.offset + bytes.len], bytes);
        return true;
    }

    pub fn setUniformF32(self: *RuntimeShaderBuilder, name: []const u8, val: f32) bool {
        return self.setUniformBytes(name, std.mem.asBytes(&val));
    }

    pub fn setUniformVec2(self: *RuntimeShaderBuilder, name: []const u8, x: f32, y: f32) bool {
        const v = [2]f32{ x, y };
        return self.setUniformBytes(name, std.mem.asBytes(&v));
    }

    pub fn setUniformVec3(self: *RuntimeShaderBuilder, name: []const u8, x: f32, y: f32, z: f32) bool {
        const v = [3]f32{ x, y, z };
        return self.setUniformBytes(name, std.mem.asBytes(&v));
    }

    pub fn setUniformVec4(self: *RuntimeShaderBuilder, name: []const u8, x: f32, y: f32, z: f32, w: f32) bool {
        const v = [4]f32{ x, y, z, w };
        return self.setUniformBytes(name, std.mem.asBytes(&v));
    }

    pub fn setUniformI32(self: *RuntimeShaderBuilder, name: []const u8, val: i32) bool {
        return self.setUniformBytes(name, std.mem.asBytes(&val));
    }

    pub fn setChild(self: *RuntimeShaderBuilder, name: []const u8, child: RuntimeChild) bool {
        const ch = self.effect.findChild(name) orelse return false;
        const idx: usize = @intCast(ch.index);
        if (idx >= self.children.len) return false;
        self.children[idx] = child;
        return true;
    }

    pub fn makeShader(self: RuntimeShaderBuilder, local_matrix: ?math.Matrix) ?Shader {
        return self.effect.makeShaderWithChildren(self.uniforms, self.children, local_matrix);
    }

    pub fn makeColorFilter(self: RuntimeShaderBuilder) ?ColorFilter {
        return self.effect.makeColorFilterWithChildren(self.uniforms, self.children);
    }

    pub fn makeBlender(self: RuntimeShaderBuilder) ?Blender {
        return self.effect.makeBlenderWithChildren(self.uniforms, self.children);
    }
};
