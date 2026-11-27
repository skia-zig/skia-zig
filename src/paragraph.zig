const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const canvas_mod = @import("canvas.zig");
const paint_mod = @import("paint.zig");
const text_mod = @import("text.zig");

pub const TextAlign = enum(c_int) {
    left = 0,
    right = 1,
    center = 2,
    justify = 3,
    start = 4,
    end = 5,
};

pub const TextDirection = enum(c_int) {
    rtl = 0,
    ltr = 1,
};

pub const TextBaseline = enum(c_int) {
    alphabetic = 0,
    ideographic = 1,
};

pub const TextHeightBehavior = enum(c_int) {
    all = 0,
    disable_first_ascent = 1,
    disable_last_descent = 2,
    disable_all = 3,
};

pub const RectHeightStyle = enum(c_int) {
    tight = 0,
    max = 1,
    include_line_spacing_middle = 2,
    include_line_spacing_top = 3,
    include_line_spacing_bottom = 4,
    strut = 5,
};

pub const RectWidthStyle = enum(c_int) {
    tight = 0,
    max = 1,
};

pub const PlaceholderAlignment = enum(c_int) {
    baseline = 0,
    above_baseline = 1,
    below_baseline = 2,
    top = 3,
    bottom = 4,
    middle = 5,
};

pub const TextShadow = struct {
    color: color_mod.Color = .black,
    offset: math.Point = math.Point.zero,
    blur_sigma: f64 = 0.0,

    pub fn toC(self: TextShadow) c.SkzTextShadow {
        return .{ .color = self.color.toU32(), .offset = self.offset, .blur_sigma = self.blur_sigma };
    }
};

pub const PlaceholderStyle = struct {
    width: f32,
    height: f32,
    alignment: PlaceholderAlignment = .baseline,
    baseline: TextBaseline = .alphabetic,
    baseline_offset: f32 = 0,

    pub fn toC(self: PlaceholderStyle) c.SkzPlaceholderStyle {
        return .{
            .width = self.width,
            .height = self.height,
            .alignment = @backingInt(self.alignment),
            .baseline = @backingInt(self.baseline),
            .baseline_offset = self.baseline_offset,
        };
    }
};

pub const StrutStyle = struct {
    families: []const [*:0]const u8 = &.{},
    font_style: text_mod.FontStyle = .normal,
    font_size: f32 = 14.0,
    height: f32 = 1.0,
    leading: f32 = -1.0,
    enabled: bool = true,
    force_height: bool = false,
    height_override: bool = false,
    half_leading: bool = false,

    pub fn toC(self: StrutStyle) c.SkzStrutStyle {
        return .{
            .families = if (self.families.len > 0) self.families.ptr else null,
            .family_count = self.families.len,
            .font_style = self.font_style.toC(),
            .font_size = self.font_size,
            .height = self.height,
            .leading = self.leading,
            .enabled = self.enabled,
            .force_height = self.force_height,
            .height_override = self.height_override,
            .half_leading = self.half_leading,
        };
    }
};

pub const TextBox = struct {
    rect: math.Rect,
    direction: TextDirection,
};

pub const GlyphClusterInfo = struct {
    bounds: math.Rect,
    text_range: TextRange,
    direction: TextDirection,
};

pub const VisitorRunInfo = struct {
    origin: math.Point,
    advance_x: f32,
    glyphs: []const u16,
    positions: []const math.Point,
    utf8_starts: []const u32,
    flags: u32,
};

pub const LineMetrics = c.SkzLineMetrics;

pub const TextDecoration = struct {
    pub const none: u32 = 0;
    pub const underline: u32 = 1 << 0;
    pub const overline: u32 = 1 << 1;
    pub const line_through: u32 = 1 << 2;
};

pub const TextDecorationStyle = enum(c_int) {
    solid = 0,
    double = 1,
    dotted = 2,
    dashed = 3,
    wavy = 4,
};

pub const Affinity = enum(c_int) {
    upstream = 0,
    downstream = 1,
};

pub const PositionWithAffinity = struct {
    position: i32,
    affinity: Affinity,
};

pub const TextRange = c.SkzTextRange;

/// Custom in-memory font provider for registering embedded Typefaces by alias.
pub const TypefaceFontProvider = struct {
    ptr: *c.SkzTypefaceFontProvider,

    pub fn init() TypefaceFontProvider {
        return .{ .ptr = c.skz_typeface_font_provider_new() };
    }

    pub fn registerTypeface(self: TypefaceFontProvider, tf: text_mod.Typeface, alias: ?[:0]const u8) void {
        c.skz_typeface_font_provider_register(self.ptr, tf.ptr, if (alias) |a| a.ptr else null);
    }

    pub fn clone(self: TypefaceFontProvider) TypefaceFontProvider {
        c.skz_typeface_font_provider_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *TypefaceFontProvider) void {
        c.skz_typeface_font_provider_unref(self.ptr);
        self.* = undefined;
    }
};

/// Font lookup collection used by `ParagraphBuilder` (`skia::textlayout::FontCollection`).
pub const FontCollection = struct {
    ptr: *c.SkzFontCollection,

    pub fn init() FontCollection {
        return .{ .ptr = c.skz_font_collection_new() };
    }

    pub fn setDefaultFontMgr(self: FontCollection, mgr: ?text_mod.FontMgr) void {
        c.skz_font_collection_set_default_font_mgr(self.ptr, if (mgr) |m| m.ptr else null);
    }

    pub fn setAssetFontMgr(self: FontCollection, provider: ?TypefaceFontProvider) void {
        c.skz_font_collection_set_asset_font_mgr(self.ptr, if (provider) |p| p.ptr else null);
    }

    pub fn setFontFallbackEnabled(self: FontCollection, enabled: bool) void {
        c.skz_font_collection_enable_font_fallback(self.ptr, enabled);
    }

    pub fn setParagraphCacheEnabled(self: FontCollection, enabled: bool) void {
        c.skz_font_collection_set_paragraph_cache_enabled(self.ptr, enabled);
    }

    pub fn clone(self: FontCollection) FontCollection {
        c.skz_font_collection_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *FontCollection) void {
        c.skz_font_collection_unref(self.ptr);
        self.* = undefined;
    }
};

pub const TextStyleOptions = struct {
    color: ?color_mod.Color = null,
    font_size: ?f32 = null,
    font_style: ?text_mod.FontStyle = null,
    font_families: ?[]const [*:0]const u8 = null,
    height: ?f32 = null,
    height_override: bool = false,
    letter_spacing: ?f32 = null,
    word_spacing: ?f32 = null,
    foreground_paint: ?paint_mod.Paint = null,
    background_paint: ?paint_mod.Paint = null,
};

pub const TextStyle = struct {
    ptr: *c.SkzTextStyle,

    pub fn init(opts: TextStyleOptions) TextStyle {
        const ts: TextStyle = .{ .ptr = c.skz_text_style_new() };
        if (opts.color) |col| ts.setColor(col);
        if (opts.font_size) |sz| ts.setFontSize(sz);
        if (opts.font_style) |fs| ts.setFontStyle(fs);
        if (opts.font_families) |fams| ts.setFontFamilies(fams);
        if (opts.height) |h| ts.setHeight(h, opts.height_override);
        if (opts.letter_spacing) |ls| ts.setLetterSpacing(ls);
        if (opts.word_spacing) |ws| ts.setWordSpacing(ws);
        if (opts.foreground_paint) |fp| ts.setForegroundPaint(fp);
        if (opts.background_paint) |bp| ts.setBackgroundPaint(bp);
        return ts;
    }

    pub fn deinit(self: *TextStyle) void {
        c.skz_text_style_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn setColor(self: TextStyle, col: color_mod.Color) void {
        c.skz_text_style_set_color(self.ptr, col.toU32());
    }

    pub fn setFontSize(self: TextStyle, size: f32) void {
        c.skz_text_style_set_font_size(self.ptr, size);
    }

    pub fn setFontStyle(self: TextStyle, style: text_mod.FontStyle) void {
        c.skz_text_style_set_font_style(self.ptr, style.toC());
    }

    pub fn setFontFamilies(self: TextStyle, families: []const [*:0]const u8) void {
        if (families.len == 0) return;
        c.skz_text_style_set_font_families(self.ptr, families.ptr, families.len);
    }

    pub fn setHeight(self: TextStyle, height: f32, override_height: bool) void {
        c.skz_text_style_set_height(self.ptr, height, override_height);
    }

    pub fn setHalfLeading(self: TextStyle, half_leading: bool) void {
        c.skz_text_style_set_half_leading(self.ptr, half_leading);
    }

    pub fn setBaselineShift(self: TextStyle, shift: f32) void {
        c.skz_text_style_set_baseline_shift(self.ptr, shift);
    }

    pub fn setLetterSpacing(self: TextStyle, spacing: f32) void {
        c.skz_text_style_set_letter_spacing(self.ptr, spacing);
    }

    pub fn setWordSpacing(self: TextStyle, spacing: f32) void {
        c.skz_text_style_set_word_spacing(self.ptr, spacing);
    }

    pub fn setLocale(self: TextStyle, locale: [:0]const u8) void {
        c.skz_text_style_set_locale(self.ptr, locale.ptr);
    }

    pub fn setTypeface(self: TextStyle, tf: ?text_mod.Typeface) void {
        c.skz_text_style_set_typeface(self.ptr, if (tf) |t| t.ptr else null);
    }

    pub fn setDecoration(self: TextStyle, mask: u32, col: color_mod.Color, style: TextDecorationStyle, thickness_mul: f32) void {
        c.skz_text_style_set_decoration(self.ptr, mask, col.toU32(), @backingInt(style), thickness_mul);
    }

    pub fn setForegroundPaint(self: TextStyle, paint: paint_mod.Paint) void {
        c.skz_text_style_set_foreground_paint(self.ptr, paint.ptr);
    }

    pub fn setBackgroundPaint(self: TextStyle, paint: paint_mod.Paint) void {
        c.skz_text_style_set_background_paint(self.ptr, paint.ptr);
    }

    pub fn addShadow(self: TextStyle, shadow: TextShadow) void {
        c.skz_text_style_add_shadow(self.ptr, shadow.toC());
    }

    pub fn resetShadows(self: TextStyle) void {
        c.skz_text_style_reset_shadows(self.ptr);
    }

    pub fn addFontFeature(self: TextStyle, name: [:0]const u8, value: i32) void {
        c.skz_text_style_add_font_feature(self.ptr, name.ptr, value);
    }

    pub fn resetFontFeatures(self: TextStyle) void {
        c.skz_text_style_reset_font_features(self.ptr);
    }
};

pub const ParagraphStyleOptions = struct {
    text_align: ?TextAlign = null,
    text_direction: ?TextDirection = null,
    max_lines: ?usize = null,
    ellipsis: ?[:0]const u8 = null,
    height: ?f32 = null,
    text_height_behavior: ?TextHeightBehavior = null,
    replace_tab_characters: ?bool = null,
    text_style: ?TextStyle = null,
    strut_style: ?StrutStyle = null,
};

pub const ParagraphStyle = struct {
    ptr: *c.SkzParagraphStyle,

    pub fn init(opts: ParagraphStyleOptions) ParagraphStyle {
        const ps: ParagraphStyle = .{ .ptr = c.skz_paragraph_style_new() };
        if (opts.text_align) |a| ps.setTextAlign(a);
        if (opts.text_direction) |d| ps.setTextDirection(d);
        if (opts.max_lines) |ml| ps.setMaxLines(ml);
        if (opts.ellipsis) |e| ps.setEllipsis(e);
        if (opts.height) |h| ps.setHeight(h);
        if (opts.text_height_behavior) |b| ps.setTextHeightBehavior(b);
        if (opts.replace_tab_characters) |r| ps.setReplaceTabCharacters(r);
        if (opts.text_style) |ts| ps.setTextStyle(ts);
        if (opts.strut_style) |ss| ps.setStrutStyle(ss);
        return ps;
    }

    pub fn deinit(self: *ParagraphStyle) void {
        c.skz_paragraph_style_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn setTextAlign(self: ParagraphStyle, text_align: TextAlign) void {
        c.skz_paragraph_style_set_text_align(self.ptr, @backingInt(text_align));
    }

    pub fn setTextDirection(self: ParagraphStyle, dir: TextDirection) void {
        c.skz_paragraph_style_set_text_direction(self.ptr, @backingInt(dir));
    }

    pub fn setMaxLines(self: ParagraphStyle, max_lines: usize) void {
        c.skz_paragraph_style_set_max_lines(self.ptr, max_lines);
    }

    pub fn setEllipsis(self: ParagraphStyle, ellipsis_utf8: [:0]const u8) void {
        c.skz_paragraph_style_set_ellipsis(self.ptr, ellipsis_utf8.ptr);
    }

    pub fn setHeight(self: ParagraphStyle, height: f32) void {
        c.skz_paragraph_style_set_height(self.ptr, height);
    }

    pub fn setTextHeightBehavior(self: ParagraphStyle, behavior: TextHeightBehavior) void {
        c.skz_paragraph_style_set_text_height_behavior(self.ptr, @backingInt(behavior));
    }

    pub fn setReplaceTabCharacters(self: ParagraphStyle, value: bool) void {
        c.skz_paragraph_style_set_replace_tab_characters(self.ptr, value);
    }

    pub fn setTextStyle(self: ParagraphStyle, ts: TextStyle) void {
        c.skz_paragraph_style_set_text_style(self.ptr, ts.ptr);
    }

    pub fn setStrutStyle(self: ParagraphStyle, strut: StrutStyle) void {
        const raw = strut.toC();
        c.skz_paragraph_style_set_strut_style(self.ptr, &raw);
    }
};

pub const ParagraphBuilder = struct {
    ptr: *c.SkzParagraphBuilder,

    pub fn init(style: ParagraphStyle, font_collection: FontCollection) error{ParagraphUnavailable}!ParagraphBuilder {
        const p = c.skz_paragraph_builder_new(style.ptr, font_collection.ptr) orelse
            return error.ParagraphUnavailable;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *ParagraphBuilder) void {
        c.skz_paragraph_builder_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn pushStyle(self: ParagraphBuilder, style: TextStyle) void {
        c.skz_paragraph_builder_push_style(self.ptr, style.ptr);
    }

    pub fn pop(self: ParagraphBuilder) void {
        c.skz_paragraph_builder_pop(self.ptr);
    }

    pub fn addText(self: ParagraphBuilder, utf8: []const u8) void {
        if (utf8.len == 0) return;
        c.skz_paragraph_builder_add_text(self.ptr, utf8.ptr, utf8.len);
    }

    pub fn addPlaceholder(self: ParagraphBuilder, placeholder: PlaceholderStyle) void {
        const raw = placeholder.toC();
        c.skz_paragraph_builder_add_placeholder(self.ptr, &raw);
    }

    pub fn reset(self: ParagraphBuilder) void {
        c.skz_paragraph_builder_reset(self.ptr);
    }

    pub fn build(self: ParagraphBuilder) error{BuildFailed}!Paragraph {
        const p = c.skz_paragraph_builder_build(self.ptr) orelse return error.BuildFailed;
        return .{ .ptr = p };
    }
};

pub const Paragraph = struct {
    ptr: *c.SkzParagraph,

    pub fn deinit(self: *Paragraph) void {
        c.skz_paragraph_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn layout(self: Paragraph, max_width: f32) void {
        c.skz_paragraph_layout(self.ptr, max_width);
    }

    pub fn paint(self: Paragraph, canvas: canvas_mod.Canvas, x: f32, y: f32) void {
        c.skz_paragraph_paint(self.ptr, canvas.ptr, x, y);
    }

    pub fn maxWidth(self: Paragraph) f32 {
        return c.skz_paragraph_get_max_width(self.ptr);
    }

    pub fn height(self: Paragraph) f32 {
        return c.skz_paragraph_get_height(self.ptr);
    }

    pub fn minIntrinsicWidth(self: Paragraph) f32 {
        return c.skz_paragraph_get_min_intrinsic_width(self.ptr);
    }

    pub fn maxIntrinsicWidth(self: Paragraph) f32 {
        return c.skz_paragraph_get_max_intrinsic_width(self.ptr);
    }

    pub fn alphabeticBaseline(self: Paragraph) f32 {
        return c.skz_paragraph_get_alphabetic_baseline(self.ptr);
    }

    pub fn ideographicBaseline(self: Paragraph) f32 {
        return c.skz_paragraph_get_ideographic_baseline(self.ptr);
    }

    pub fn longestLine(self: Paragraph) f32 {
        return c.skz_paragraph_get_longest_line(self.ptr);
    }

    pub fn didExceedMaxLines(self: Paragraph) bool {
        return c.skz_paragraph_did_exceed_max_lines(self.ptr);
    }

    pub fn lineCount(self: Paragraph) usize {
        return c.skz_paragraph_line_number(self.ptr);
    }

    pub fn unresolvedGlyphs(self: Paragraph) i32 {
        return c.skz_paragraph_unresolved_glyphs(self.ptr);
    }

    pub fn markDirty(self: Paragraph) void {
        c.skz_paragraph_mark_dirty(self.ptr);
    }

    pub fn updateTextAlign(self: Paragraph, text_align: TextAlign) void {
        c.skz_paragraph_update_text_align(self.ptr, @backingInt(text_align));
    }

    pub fn updateFontSize(self: Paragraph, from: usize, to: usize, font_size: f32) void {
        c.skz_paragraph_update_font_size(self.ptr, from, to, font_size);
    }

    pub fn updateForegroundPaint(self: Paragraph, from: usize, to: usize, p: paint_mod.Paint) void {
        c.skz_paragraph_update_foreground_paint(self.ptr, from, to, p.ptr);
    }

    pub fn updateBackgroundPaint(self: Paragraph, from: usize, to: usize, p: paint_mod.Paint) void {
        c.skz_paragraph_update_background_paint(self.ptr, from, to, p.ptr);
    }

    pub fn getGlyphPositionAtCoordinate(self: Paragraph, dx: f32, dy: f32) PositionWithAffinity {
        const r = c.skz_paragraph_get_glyph_position_at_coordinate(self.ptr, dx, dy);
        return .{ .position = r.position, .affinity = @fromBackingInt(r.affinity) };
    }

    pub fn getWordBoundary(self: Paragraph, offset: u32) TextRange {
        return c.skz_paragraph_get_word_boundary(self.ptr, offset);
    }

    /// Returns selection bounding boxes covering `[start, end)`. Caller owns the returned slice.
    pub fn getRectsForRange(
        self: Paragraph,
        allocator: std.mem.Allocator,
        start: u32,
        end: u32,
        height_style: RectHeightStyle,
        width_style: RectWidthStyle,
    ) ![]TextBox {
        const n = c.skz_paragraph_get_rects_for_range(self.ptr, start, end, @backingInt(height_style), @backingInt(width_style), null, 0);
        if (n == 0) return &.{};
        const raw = try allocator.alloc(c.SkzTextBox, n);
        defer allocator.free(raw);
        _ = c.skz_paragraph_get_rects_for_range(self.ptr, start, end, @backingInt(height_style), @backingInt(width_style), raw.ptr, n);
        const out = try allocator.alloc(TextBox, n);
        for (raw, 0..) |b, i| {
            out[i] = .{ .rect = b.rect, .direction = @fromBackingInt(b.direction) };
        }
        return out;
    }

    /// Returns layout bounding boxes for all inline placeholders. Caller owns the returned slice.
    pub fn getRectsForPlaceholders(self: Paragraph, allocator: std.mem.Allocator) ![]TextBox {
        const n = c.skz_paragraph_get_rects_for_placeholders(self.ptr, null, 0);
        if (n == 0) return &.{};
        const raw = try allocator.alloc(c.SkzTextBox, n);
        defer allocator.free(raw);
        _ = c.skz_paragraph_get_rects_for_placeholders(self.ptr, raw.ptr, n);
        const out = try allocator.alloc(TextBox, n);
        for (raw, 0..) |b, i| {
            out[i] = .{ .rect = b.rect, .direction = @fromBackingInt(b.direction) };
        }
        return out;
    }

    /// Returns per-line typographic metrics for all laid-out lines. Caller owns the returned slice.
    pub fn getLineMetrics(self: Paragraph, allocator: std.mem.Allocator) ![]LineMetrics {
        const n = c.skz_paragraph_get_line_metrics(self.ptr, null, 0);
        if (n == 0) return &.{};
        const out = try allocator.alloc(LineMetrics, n);
        _ = c.skz_paragraph_get_line_metrics(self.ptr, out.ptr, n);
        return out;
    }

    pub fn getLineMetricsAt(self: Paragraph, line_number: i32) ?LineMetrics {
        var lm: LineMetrics = .{};
        if (!c.skz_paragraph_get_line_metrics_at(self.ptr, line_number, &lm)) return null;
        return lm;
    }

    pub fn getLineNumberAt(self: Paragraph, utf8_index: usize) ?usize {
        const idx = c.skz_paragraph_get_line_number_at(self.ptr, utf8_index);
        if (idx < 0) return null;
        return @intCast(idx);
    }

    /// Converts all glyphs on `line_number` into a vector `Path`.
    pub fn getLinePath(self: Paragraph, line_number: i32) ?struct { path: @import("path.zig").Path, unconvertible_glyphs: i32 } {
        var missing: i32 = 0;
        const p = c.skz_paragraph_get_line_path(self.ptr, line_number, &missing) orelse return null;
        return .{ .path = .{ .ptr = p }, .unconvertible_glyphs = missing };
    }

    pub fn getActualTextRange(self: Paragraph, line_number: i32, include_spaces: bool) TextRange {
        return c.skz_paragraph_get_actual_text_range(self.ptr, line_number, include_spaces);
    }

    pub fn getGlyphClusterAt(self: Paragraph, utf8_index: usize) ?GlyphClusterInfo {
        var raw: c.SkzGlyphClusterInfo = .{};
        if (!c.skz_paragraph_get_glyph_cluster_at(self.ptr, utf8_index, &raw)) return null;
        return .{ .bounds = raw.bounds, .text_range = raw.text_range, .direction = @fromBackingInt(raw.direction) };
    }

    pub fn getClosestGlyphClusterAt(self: Paragraph, dx: f32, dy: f32) ?GlyphClusterInfo {
        var raw: c.SkzGlyphClusterInfo = .{};
        if (!c.skz_paragraph_get_closest_glyph_cluster_at(self.ptr, dx, dy, &raw)) return null;
        return .{ .bounds = raw.bounds, .text_range = raw.text_range, .direction = @fromBackingInt(raw.direction) };
    }

    /// Visits every shaped glyph run per line (`run == null` signals end of line).
    pub fn visit(self: Paragraph, context: anytype, comptime callback: fn (@TypeOf(context), i32, ?VisitorRunInfo) void) void {
        const Ctx = @TypeOf(context);
        var state = context;
        const Trampoline = struct {
            fn call(raw_ctx: ?*anyopaque, line_number: i32, raw_info: ?*const c.SkzParagraphVisitorInfo) callconv(.c) void {
                const ctx_ptr: *Ctx = @ptrCast(@alignCast(raw_ctx.?));
                if (raw_info) |info| {
                    const n: usize = @intCast(@max(0, info.count));
                    callback(ctx_ptr.*, line_number, .{
                        .origin = info.origin,
                        .advance_x = info.advance_x,
                        .glyphs = info.glyphs[0..n],
                        .positions = info.positions[0..n],
                        .utf8_starts = info.utf8_starts[0 .. n + 1],
                        .flags = info.flags,
                    });
                } else {
                    callback(ctx_ptr.*, line_number, null);
                }
            }
        };
        c.skz_paragraph_visit(self.ptr, @ptrCast(&state), Trampoline.call);
    }
};
