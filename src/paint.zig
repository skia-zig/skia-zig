const c = @import("c.zig");
const color_mod = @import("color.zig");
const effects = @import("effects.zig");
const path_mod = @import("path.zig");

const Color = color_mod.Color;
const Color4f = color_mod.Color4f;
const ColorSpace = color_mod.ColorSpace;
const BlendMode = color_mod.BlendMode;

pub const PaintStyle = enum(c_int) {
    fill = 0,
    stroke = 1,
    stroke_and_fill = 2,
};

pub const StrokeCap = enum(c_int) {
    butt = 0,
    round = 1,
    square = 2,
};

pub const StrokeJoin = enum(c_int) {
    miter = 0,
    round = 1,
    bevel = 2,
};

pub const PaintOptions = struct {
    color: ?Color = null,
    color4f: ?Color4f = null,
    anti_alias: ?bool = null,
    dither: ?bool = null,
    style: ?PaintStyle = null,
    stroke_width: ?f32 = null,
    stroke_miter: ?f32 = null,
    stroke_cap: ?StrokeCap = null,
    stroke_join: ?StrokeJoin = null,
    blend_mode: ?BlendMode = null,
    shader: ?effects.Shader = null,
    color_filter: ?effects.ColorFilter = null,
    mask_filter: ?effects.MaskFilter = null,
    image_filter: ?effects.ImageFilter = null,
    path_effect: ?effects.PathEffect = null,
    blender: ?effects.Blender = null,
};

/// Owned styling object (`SkPaint`). Zero-error hot-path setters & ergonomic `init(opts)`.
pub const Paint = struct {
    ptr: *c.SkzPaint,

    pub fn init(opts: PaintOptions) Paint {
        const p: Paint = .{ .ptr = c.skz_paint_new() };
        if (opts.color) |col| p.setColor(col);
        if (opts.color4f) |col4| p.setColor4f(col4, null);
        if (opts.anti_alias) |aa| p.setAntiAlias(aa);
        if (opts.dither) |d| p.setDither(d);
        if (opts.style) |s| p.setStyle(s);
        if (opts.stroke_width) |w| p.setStrokeWidth(w);
        if (opts.stroke_miter) |m| p.setStrokeMiter(m);
        if (opts.stroke_cap) |cap| p.setStrokeCap(cap);
        if (opts.stroke_join) |join| p.setStrokeJoin(join);
        if (opts.blend_mode) |bm| p.setBlendMode(bm);
        if (opts.shader) |sh| p.setShader(sh);
        if (opts.color_filter) |cf| p.setColorFilter(cf);
        if (opts.mask_filter) |mf| p.setMaskFilter(mf);
        if (opts.image_filter) |imf| p.setImageFilter(imf);
        if (opts.path_effect) |pe| p.setPathEffect(pe);
        if (opts.blender) |bl| p.setBlender(bl);
        return p;
    }

    pub fn clone(self: Paint) Paint {
        return .{ .ptr = c.skz_paint_clone(self.ptr) };
    }

    pub fn deinit(self: *Paint) void {
        c.skz_paint_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn reset(self: Paint) void {
        c.skz_paint_reset(self.ptr);
    }

    pub fn isAntiAlias(self: Paint) bool {
        return c.skz_paint_is_anti_alias(self.ptr);
    }
    pub fn setAntiAlias(self: Paint, aa: bool) void {
        c.skz_paint_set_anti_alias(self.ptr, aa);
    }

    pub fn isDither(self: Paint) bool {
        return c.skz_paint_is_dither(self.ptr);
    }
    pub fn setDither(self: Paint, dither: bool) void {
        c.skz_paint_set_dither(self.ptr, dither);
    }

    pub fn getStyle(self: Paint) PaintStyle {
        return @fromBackingInt(c.skz_paint_get_style(self.ptr));
    }
    pub fn setStyle(self: Paint, style: PaintStyle) void {
        c.skz_paint_set_style(self.ptr, @backingInt(style));
    }

    pub fn getColor(self: Paint) Color {
        return Color.fromU32(c.skz_paint_get_color(self.ptr));
    }
    pub fn setColor(self: Paint, col: Color) void {
        c.skz_paint_set_color(self.ptr, col.toU32());
    }

    pub fn getColor4f(self: Paint) Color4f {
        return c.skz_paint_get_color4f(self.ptr);
    }
    pub fn setColor4f(self: Paint, col: Color4f, cs: ?ColorSpace) void {
        c.skz_paint_set_color4f(self.ptr, col, if (cs) |v| v.ptr else null);
    }

    pub fn getAlphaF(self: Paint) f32 {
        return c.skz_paint_get_alphaf(self.ptr);
    }
    pub fn setAlphaF(self: Paint, alpha: f32) void {
        c.skz_paint_set_alphaf(self.ptr, alpha);
    }

    pub fn getStrokeWidth(self: Paint) f32 {
        return c.skz_paint_get_stroke_width(self.ptr);
    }
    pub fn setStrokeWidth(self: Paint, width: f32) void {
        c.skz_paint_set_stroke_width(self.ptr, width);
    }

    pub fn getStrokeMiter(self: Paint) f32 {
        return c.skz_paint_get_stroke_miter(self.ptr);
    }
    pub fn setStrokeMiter(self: Paint, miter: f32) void {
        c.skz_paint_set_stroke_miter(self.ptr, miter);
    }

    pub fn getStrokeCap(self: Paint) StrokeCap {
        return @fromBackingInt(c.skz_paint_get_stroke_cap(self.ptr));
    }
    pub fn setStrokeCap(self: Paint, cap: StrokeCap) void {
        c.skz_paint_set_stroke_cap(self.ptr, @backingInt(cap));
    }

    pub fn getStrokeJoin(self: Paint) StrokeJoin {
        return @fromBackingInt(c.skz_paint_get_stroke_join(self.ptr));
    }
    pub fn setStrokeJoin(self: Paint, join: StrokeJoin) void {
        c.skz_paint_set_stroke_join(self.ptr, @backingInt(join));
    }

    pub fn getBlendMode(self: Paint) BlendMode {
        return @fromBackingInt(c.skz_paint_get_blend_mode(self.ptr));
    }
    pub fn setBlendMode(self: Paint, mode: BlendMode) void {
        c.skz_paint_set_blend_mode(self.ptr, @backingInt(mode));
    }

    /// Paint retains its own reference to the shader; caller still owns their handle.
    pub fn setShader(self: Paint, shader: ?effects.Shader) void {
        c.skz_paint_set_shader(self.ptr, if (shader) |s| s.ptr else null);
    }

    pub fn setColorFilter(self: Paint, filter: ?effects.ColorFilter) void {
        c.skz_paint_set_color_filter(self.ptr, if (filter) |f| f.ptr else null);
    }

    pub fn setMaskFilter(self: Paint, filter: ?effects.MaskFilter) void {
        c.skz_paint_set_mask_filter(self.ptr, if (filter) |f| f.ptr else null);
    }

    pub fn setImageFilter(self: Paint, filter: ?effects.ImageFilter) void {
        c.skz_paint_set_image_filter(self.ptr, if (filter) |f| f.ptr else null);
    }

    pub fn setPathEffect(self: Paint, effect: ?effects.PathEffect) void {
        c.skz_paint_set_path_effect(self.ptr, if (effect) |e| e.ptr else null);
    }

    pub fn setBlender(self: Paint, blender: ?effects.Blender) void {
        c.skz_paint_set_blender(self.ptr, if (blender) |b| b.ptr else null);
    }

    pub fn getFillPath(self: Paint, src: path_mod.Path) ?path_mod.Path {
        const p = c.skz_paint_get_fill_path(self.ptr, src.ptr) orelse return null;
        return .{ .ptr = p };
    }
};
