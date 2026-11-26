const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const Data = @import("data.zig").Data;
const paint_mod = @import("paint.zig");
const path_mod = @import("path.zig");

pub const TextEncoding = enum(c_int) {
    utf8 = 0,
    utf16 = 1,
    utf32 = 2,
    glyph_id = 3,
};

pub const FontSlant = enum(c_int) {
    upright = 0,
    italic = 1,
    oblique = 2,
};

pub const FontWeight = struct {
    pub const invisible: i32 = 0;
    pub const thin: i32 = 100;
    pub const extra_light: i32 = 200;
    pub const light: i32 = 300;
    pub const normal: i32 = 400;
    pub const medium: i32 = 500;
    pub const semi_bold: i32 = 600;
    pub const bold: i32 = 700;
    pub const extra_bold: i32 = 800;
    pub const black: i32 = 900;
    pub const extra_black: i32 = 1000;
};

pub const FontWidth = struct {
    pub const ultra_condensed: i32 = 1;
    pub const extra_condensed: i32 = 2;
    pub const condensed: i32 = 3;
    pub const semi_condensed: i32 = 4;
    pub const normal: i32 = 5;
    pub const semi_expanded: i32 = 6;
    pub const expanded: i32 = 7;
    pub const extra_expanded: i32 = 8;
    pub const ultra_expanded: i32 = 9;
};

pub const FontStyle = struct {
    weight: i32 = FontWeight.normal,
    width: i32 = FontWidth.normal,
    slant: FontSlant = .upright,

    pub const normal: FontStyle = .{};
    pub const bold: FontStyle = .{ .weight = FontWeight.bold };
    pub const italic: FontStyle = .{ .slant = .italic };
    pub const bold_italic: FontStyle = .{ .weight = FontWeight.bold, .slant = .italic };

    pub fn toC(self: FontStyle) c.SkzFontStyle {
        return .{ .weight = self.weight, .width = self.width, .slant = @backingInt(self.slant) };
    }

    pub fn fromC(raw: c.SkzFontStyle) FontStyle {
        return .{ .weight = raw.weight, .width = raw.width, .slant = @fromBackingInt(raw.slant) };
    }
};

pub const FontEdging = enum(c_int) {
    alias = 0,
    anti_alias = 1,
    subpixel_anti_alias = 2,
};

pub const FontHinting = enum(c_int) {
    none = 0,
    slight = 1,
    normal = 2,
    full = 3,
};

pub const FontMetrics = c.SkzFontMetrics;
pub const VariationAxis = c.SkzVariationAxis;
pub const ShaperFeature = c.SkzShaperFeature;

pub const TypefaceSerializeBehavior = enum(c_int) {
    do_include_data = 0,
    dont_include_data = 1,
    include_data_if_local = 2,
};

pub const VariationCoordinate = struct {
    axis: u32,
    value: f32,

    /// Four-byte OpenType axis tag helper (e.g. `fourcc("wght")`).
    pub fn fourcc(tag: *const [4]u8) u32 {
        return (@as(u32, tag[0]) << 24) | (@as(u32, tag[1]) << 16) | (@as(u32, tag[2]) << 8) | @as(u32, tag[3]);
    }

    pub const wght: u32 = fourcc("wght");
    pub const wdth: u32 = fourcc("wdth");
    pub const slnt: u32 = fourcc("slnt");
    pub const ital: u32 = fourcc("ital");
    pub const opsz: u32 = fourcc("opsz");

    pub fn toC(self: VariationCoordinate) c.SkzVariationCoordinate {
        return .{ .axis = self.axis, .value = self.value };
    }
};

/// Reference-counted set of styles within a font family (`SkFontStyleSet`).
pub const FontStyleSet = struct {
    ptr: *c.SkzFontStyleSet,

    pub fn count(self: FontStyleSet) i32 {
        return c.skz_font_style_set_count(self.ptr);
    }

    pub fn getStyle(self: FontStyleSet, index: i32) struct { style: FontStyle, name: Data } {
        var raw_style: c.SkzFontStyle = .{};
        var raw_name: ?*c.SkzData = null;
        c.skz_font_style_set_get_style(self.ptr, index, &raw_style, &raw_name);
        return .{
            .style = FontStyle.fromC(raw_style),
            .name = .{ .ptr = raw_name orelse c.skz_data_new_empty() },
        };
    }

    pub fn createTypeface(self: FontStyleSet, index: i32) ?Typeface {
        const p = c.skz_font_style_set_create_typeface(self.ptr, index) orelse return null;
        return .{ .ptr = p };
    }

    pub fn matchStyle(self: FontStyleSet, pattern: FontStyle) ?Typeface {
        const p = c.skz_font_style_set_match_style(self.ptr, pattern.toC()) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: FontStyleSet) FontStyleSet {
        c.skz_font_style_set_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *FontStyleSet) void {
        c.skz_font_style_set_unref(self.ptr);
        self.* = undefined;
    }
};

/// Platform font manager (`SkFontMgr`): CoreText on macOS, FontConfig/FreeType on Linux, DirectWrite on Windows.
pub const FontMgr = struct {
    ptr: *c.SkzFontMgr,

    pub fn default() error{NoFontManager}!FontMgr {
        const p = c.skz_font_mgr_new_default() orelse return error.NoFontManager;
        return .{ .ptr = p };
    }

    pub fn countFamilies(self: FontMgr) i32 {
        return c.skz_font_mgr_count_families(self.ptr);
    }

    pub fn getFamilyName(self: FontMgr, index: i32) Data {
        return .{ .ptr = c.skz_font_mgr_get_family_name(self.ptr, index) };
    }

    pub fn createStyleSet(self: FontMgr, index: i32) ?FontStyleSet {
        const p = c.skz_font_mgr_create_style_set(self.ptr, index) orelse return null;
        return .{ .ptr = p };
    }

    pub fn matchFamily(self: FontMgr, family_name: ?[:0]const u8) ?FontStyleSet {
        const p = c.skz_font_mgr_match_family(self.ptr, if (family_name) |f| f.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn matchFamilyStyle(self: FontMgr, family_name: ?[:0]const u8, style: FontStyle) ?Typeface {
        const p = c.skz_font_mgr_match_family_style(
            self.ptr,
            if (family_name) |f| f.ptr else null,
            style.toC(),
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn matchFamilyStyleCharacter(
        self: FontMgr,
        family_name: ?[:0]const u8,
        style: FontStyle,
        bcp47: []const [*:0]const u8,
        character: i32,
    ) ?Typeface {
        const p = c.skz_font_mgr_match_family_style_character(
            self.ptr,
            if (family_name) |f| f.ptr else null,
            style.toC(),
            if (bcp47.len > 0) bcp47.ptr else null,
            @intCast(bcp47.len),
            character,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeFromData(self: FontMgr, data: Data, ttc_index: i32) ?Typeface {
        const p = c.skz_font_mgr_make_from_data(self.ptr, data.ptr, ttc_index) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeFromFile(self: FontMgr, path: [:0]const u8, ttc_index: i32) ?Typeface {
        const p = c.skz_font_mgr_make_from_file(self.ptr, path.ptr, ttc_index) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: FontMgr) FontMgr {
        c.skz_font_mgr_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *FontMgr) void {
        c.skz_font_mgr_unref(self.ptr);
        self.* = undefined;
    }
};

/// Reference-counted font face (`SkTypeface`).
pub const Typeface = struct {
    ptr: *c.SkzTypeface,

    pub fn fontStyle(self: Typeface) FontStyle {
        return FontStyle.fromC(c.skz_typeface_get_font_style(self.ptr));
    }

    pub fn isBold(self: Typeface) bool {
        return c.skz_typeface_is_bold(self.ptr);
    }

    pub fn isItalic(self: Typeface) bool {
        return c.skz_typeface_is_italic(self.ptr);
    }

    pub fn isFixedPitch(self: Typeface) bool {
        return c.skz_typeface_is_fixed_pitch(self.ptr);
    }

    pub fn countGlyphs(self: Typeface) i32 {
        return c.skz_typeface_count_glyphs(self.ptr);
    }

    pub fn unitsPerEm(self: Typeface) i32 {
        return c.skz_typeface_get_units_per_em(self.ptr);
    }

    pub fn familyName(self: Typeface) Data {
        return .{ .ptr = c.skz_typeface_get_family_name(self.ptr) };
    }

    pub fn uniqueId(self: Typeface) u32 {
        return c.skz_typeface_unique_id(self.ptr);
    }

    pub fn makeCloneWithVariations(self: Typeface, coords: []const c.SkzVariationCoordinate) ?Typeface {
        if (coords.len == 0) return self.clone();
        const p = c.skz_typeface_make_clone_variations(self.ptr, coords.ptr, coords.len) orelse return null;
        return .{ .ptr = p };
    }

    pub fn getVariationDesignParameters(self: Typeface, out_axes: ?[]VariationAxis) i32 {
        return c.skz_typeface_get_variation_design_parameters(
            self.ptr,
            if (out_axes) |a| a.ptr else null,
            if (out_axes) |a| a.len else 0,
        );
    }

    pub fn postScriptName(self: Typeface) ?Data {
        const p = c.skz_typeface_get_postscript_name(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn getKerningPairAdjustments(self: Typeface, glyphs: []const u16, out_adjustments: ?[]i32) bool {
        if (glyphs.len == 0) return c.skz_typeface_get_kerning_pair_adjustments(self.ptr, @ptrCast(&[_]u16{}), 0, null, 0);
        return c.skz_typeface_get_kerning_pair_adjustments(
            self.ptr,
            glyphs.ptr,
            glyphs.len,
            if (out_adjustments) |a| a.ptr else null,
            if (out_adjustments) |a| a.len else 0,
        );
    }

    pub fn serialize(self: Typeface, behavior: TypefaceSerializeBehavior) ?Data {
        const p = c.skz_typeface_serialize(self.ptr, @backingInt(behavior)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn deserialize(bytes: []const u8, last_resort_mgr: ?FontMgr) ?Typeface {
        if (bytes.len == 0) return null;
        const p = c.skz_typeface_deserialize(bytes.ptr, bytes.len, if (last_resort_mgr) |m| m.ptr else null) orelse return null;
        return .{ .ptr = p };
    }

    pub fn countTables(self: Typeface) i32 {
        return c.skz_typeface_count_tables(self.ptr);
    }

    pub fn readTableTags(self: Typeface, out_tags: ?[]u32) i32 {
        return c.skz_typeface_read_table_tags(
            self.ptr,
            if (out_tags) |t| t.ptr else null,
            if (out_tags) |t| t.len else 0,
        );
    }

    pub fn copyTableData(self: Typeface, tag: u32) ?Data {
        const p = c.skz_typeface_copy_table_data(self.ptr, tag) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: Typeface) Typeface {
        c.skz_typeface_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Typeface) void {
        c.skz_typeface_unref(self.ptr);
        self.* = undefined;
    }
};

/// Sized, configured font instance (`SkFont`).
pub const Font = struct {
    ptr: *c.SkzFont,

    pub fn init(typeface: ?Typeface, size: f32) Font {
        return .{ .ptr = c.skz_font_new(if (typeface) |tf| tf.ptr else null, size, 1.0, 0.0) };
    }

    pub fn initFull(typeface: ?Typeface, size: f32, scale_x: f32, skew_x: f32) Font {
        return .{ .ptr = c.skz_font_new(if (typeface) |tf| tf.ptr else null, size, scale_x, skew_x) };
    }

    pub fn clone(self: Font) Font {
        return .{ .ptr = c.skz_font_clone(self.ptr) };
    }

    pub fn deinit(self: *Font) void {
        c.skz_font_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn getSize(self: Font) f32 {
        return c.skz_font_get_size(self.ptr);
    }

    pub fn setSize(self: Font, size: f32) void {
        c.skz_font_set_size(self.ptr, size);
    }

    pub fn setEdging(self: Font, edging: FontEdging) void {
        c.skz_font_set_edging(self.ptr, @backingInt(edging));
    }

    pub fn setHinting(self: Font, hinting: FontHinting) void {
        c.skz_font_set_hinting(self.ptr, @backingInt(hinting));
    }

    pub fn setSubpixel(self: Font, subpixel: bool) void {
        c.skz_font_set_subpixel(self.ptr, subpixel);
    }

    pub fn setEmbolden(self: Font, embolden: bool) void {
        c.skz_font_set_embolden(self.ptr, embolden);
    }

    pub fn getMetrics(self: Font) struct { spacing: f32, metrics: FontMetrics } {
        var m: FontMetrics = .{};
        const spacing = c.skz_font_get_metrics(self.ptr, &m);
        return .{ .spacing = spacing, .metrics = m };
    }

    pub fn getSpacing(self: Font) f32 {
        return c.skz_font_get_spacing(self.ptr);
    }

    pub fn unicharToGlyph(self: Font, unichar: u21) u16 {
        return c.skz_font_unichar_to_glyph(self.ptr, @intCast(unichar));
    }

    pub fn unicharsToGlyphs(self: Font, unichars: []const i32, out_glyphs: []u16) void {
        std.debug.assert(out_glyphs.len >= unichars.len);
        if (unichars.len == 0) return;
        c.skz_font_unichars_to_glyphs(self.ptr, unichars.ptr, unichars.len, out_glyphs.ptr);
    }

    pub fn textToGlyphs(self: Font, utf8: []const u8, out_glyphs: ?[]u16) usize {
        return self.textToGlyphsEncoded(utf8, .utf8, out_glyphs);
    }

    pub fn textToGlyphsEncoded(self: Font, bytes: []const u8, encoding: TextEncoding, out_glyphs: ?[]u16) usize {
        if (bytes.len == 0) return 0;
        return c.skz_font_text_to_glyphs(
            self.ptr,
            bytes.ptr,
            bytes.len,
            @backingInt(encoding),
            if (out_glyphs) |g| g.ptr else null,
            if (out_glyphs) |g| g.len else 0,
        );
    }

    pub fn measureText(self: Font, utf8: []const u8, bounds: ?*math.Rect, paint: ?paint_mod.Paint) f32 {
        return self.measureTextEncoded(utf8, .utf8, bounds, paint);
    }

    pub fn measureTextEncoded(self: Font, bytes: []const u8, encoding: TextEncoding, bounds: ?*math.Rect, paint: ?paint_mod.Paint) f32 {
        if (bytes.len == 0) return 0;
        return c.skz_font_measure_text(
            self.ptr,
            bytes.ptr,
            bytes.len,
            @backingInt(encoding),
            bounds,
            if (paint) |p| p.ptr else null,
        );
    }

    pub fn getWidths(self: Font, glyphs: []const u16, widths: []f32) void {
        std.debug.assert(widths.len >= glyphs.len);
        if (glyphs.len == 0) return;
        c.skz_font_get_widths(self.ptr, glyphs.ptr, glyphs.len, widths.ptr);
    }

    pub fn getBounds(self: Font, glyphs: []const u16, out_bounds: []math.Rect, paint: ?paint_mod.Paint) void {
        std.debug.assert(out_bounds.len >= glyphs.len);
        if (glyphs.len == 0) return;
        c.skz_font_get_bounds(self.ptr, glyphs.ptr, glyphs.len, out_bounds.ptr, if (paint) |p| p.ptr else null);
    }

    pub fn getPos(self: Font, glyphs: []const u16, out_pos: []math.Point, origin: math.Point) void {
        std.debug.assert(out_pos.len >= glyphs.len);
        if (glyphs.len == 0) return;
        c.skz_font_get_pos(self.ptr, glyphs.ptr, glyphs.len, out_pos.ptr, origin);
    }

    pub fn getXPos(self: Font, glyphs: []const u16, out_xpos: []f32, origin: f32) void {
        std.debug.assert(out_xpos.len >= glyphs.len);
        if (glyphs.len == 0) return;
        c.skz_font_get_xpos(self.ptr, glyphs.ptr, glyphs.len, out_xpos.ptr, origin);
    }

    pub fn getGlyphPath(self: Font, glyph: u16) ?path_mod.Path {
        const p = c.skz_font_get_path(self.ptr, glyph) orelse return null;
        return .{ .ptr = p };
    }
};

/// Immutable positioned glyph run (`SkTextBlob`).
pub const TextBlob = struct {
    ptr: *c.SkzTextBlob,

    pub fn makeFromString(utf8: []const u8, font: Font) ?TextBlob {
        return makeFromText(utf8, font, .utf8);
    }

    pub fn makeFromText(bytes: []const u8, font: Font, encoding: TextEncoding) ?TextBlob {
        if (bytes.len == 0) return null;
        const p = c.skz_text_blob_make_from_text(bytes.ptr, bytes.len, font.ptr, @backingInt(encoding)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeFromPosText(utf8: []const u8, positions: []const math.Point, font: Font) ?TextBlob {
        if (utf8.len == 0 or positions.len == 0) return null;
        const p = c.skz_text_blob_make_from_pos_text(utf8.ptr, utf8.len, positions.ptr, positions.len, font.ptr, @backingInt(TextEncoding.utf8)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn bounds(self: TextBlob) math.Rect {
        return c.skz_text_blob_bounds(self.ptr);
    }

    pub fn uniqueId(self: TextBlob) u32 {
        return c.skz_text_blob_unique_id(self.ptr);
    }

    pub fn clone(self: TextBlob) TextBlob {
        c.skz_text_blob_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *TextBlob) void {
        c.skz_text_blob_unref(self.ptr);
        self.* = undefined;
    }
};

/// Multi-run glyph builder producing an immutable `TextBlob` (`SkTextBlobBuilder`).
pub const TextBlobBuilder = struct {
    ptr: *c.SkzTextBlobBuilder,

    pub fn init() TextBlobBuilder {
        return .{ .ptr = c.skz_text_blob_builder_new() };
    }

    pub fn deinit(self: *TextBlobBuilder) void {
        c.skz_text_blob_builder_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn allocRun(self: TextBlobBuilder, font: Font, count: usize, x: f32, y: f32, bounds: ?math.Rect) []u16 {
        const rb = c.skz_text_blob_builder_alloc_run(self.ptr, font.ptr, @intCast(count), x, y, if (bounds) |*b| b else null);
        return rb.glyphs[0..count];
    }

    pub fn allocRunPosH(self: TextBlobBuilder, font: Font, count: usize, y: f32, bounds: ?math.Rect) struct { glyphs: []u16, xpos: []f32 } {
        const rb = c.skz_text_blob_builder_alloc_run_pos_h(self.ptr, font.ptr, @intCast(count), y, if (bounds) |*b| b else null);
        return .{ .glyphs = rb.glyphs[0..count], .xpos = rb.pos.?[0..count] };
    }

    pub fn allocRunPos(self: TextBlobBuilder, font: Font, count: usize, bounds: ?math.Rect) struct { glyphs: []u16, points: []math.Point } {
        const rb = c.skz_text_blob_builder_alloc_run_pos(self.ptr, font.ptr, @intCast(count), if (bounds) |*b| b else null);
        const pts: [*]math.Point = @ptrCast(rb.pos.?);
        return .{ .glyphs = rb.glyphs[0..count], .points = pts[0..count] };
    }

    pub fn allocRunRSXform(self: TextBlobBuilder, font: Font, count: usize) struct { glyphs: []u16, xforms: []math.RSXform } {
        const rb = c.skz_text_blob_builder_alloc_run_rsxform(self.ptr, font.ptr, @intCast(count));
        const xfs: [*]math.RSXform = @ptrCast(rb.pos.?);
        return .{ .glyphs = rb.glyphs[0..count], .xforms = xfs[0..count] };
    }

    pub fn make(self: TextBlobBuilder) ?TextBlob {
        const p = c.skz_text_blob_builder_make(self.ptr) orelse return null;
        return .{ .ptr = p };
    }
};

/// Direct HarfBuzz + ICU text shaping helper (`SkShaper`).
pub const Shaper = struct {
    pub const ShapedBlob = struct {
        blob: TextBlob,
        end_point: math.Point,
    };

    /// Shapes UTF-8 text into a positioned `TextBlob` with full BiDi, script detection, and HarfBuzz ligatures/kerning.
    pub fn shapeToTextBlob(
        utf8: []const u8,
        font: Font,
        font_mgr: ?FontMgr,
        left_to_right: bool,
        max_width: f32,
    ) ?ShapedBlob {
        return shapeToTextBlobWithFeatures(utf8, font, font_mgr, left_to_right, max_width, &.{});
    }

    /// Shapes UTF-8 text with explicit OpenType `ShaperFeature` ranges (e.g. `liga`, `smcp`, `tnum`).
    pub fn shapeToTextBlobWithFeatures(
        utf8: []const u8,
        font: Font,
        font_mgr: ?FontMgr,
        left_to_right: bool,
        max_width: f32,
        features: []const ShaperFeature,
    ) ?ShapedBlob {
        if (utf8.len == 0) return null;
        var end_pt: math.Point = math.Point.zero;
        const p = c.skz_shaper_shape_to_text_blob_with_features(
            utf8.ptr,
            utf8.len,
            font.ptr,
            if (font_mgr) |m| m.ptr else null,
            left_to_right,
            max_width,
            if (features.len > 0) features.ptr else null,
            features.len,
            &end_pt,
        ) orelse return null;
        return .{ .blob = .{ .ptr = p }, .end_point = end_pt };
    }
};
