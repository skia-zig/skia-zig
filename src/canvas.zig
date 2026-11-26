const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const paint_mod = @import("paint.zig");
const path_mod = @import("path.zig");
const image_mod = @import("image.zig");
const effects = @import("effects.zig");
const picture_mod = @import("picture.zig");
const text_mod = @import("text.zig");

pub const ClipOp = enum(c_int) {
    difference = 0,
    intersect = 1,
};

pub const PointMode = enum(c_int) {
    points = 0,
    lines = 1,
    polygon = 2,
};

pub const RegionOp = enum(c_int) {
    difference = 0,
    intersect = 1,
    @"union" = 2,
    xor = 3,
    reverse_difference = 4,
    replace = 5,
};

pub const SaveLayerFlags = struct {
    pub const none: u32 = 0;
    pub const preserve_lcd_text: u32 = 1 << 1;
    pub const init_with_previous: u32 = 1 << 2;
    pub const f16_color_type: u32 = 1 << 4;
};

pub const LatticeRectType = enum(u8) {
    default = 0,
    transparent = 1,
    fixed_color = 2,
};

pub const Lattice = struct {
    x_divs: []const i32,
    y_divs: []const i32,
    rect_types: ?[]const LatticeRectType = null,
    bounds: ?math.IRect = null,
    colors: ?[]const color_mod.Color = null,
};

pub const RescaleGamma = enum(c_int) {
    src = 0,
    linear = 1,
};

pub const RescaleMode = enum(c_int) {
    nearest = 0,
    linear = 1,
    repeated_linear = 2,
    repeated_cubic = 3,
};

pub const AsyncReadPlanes = struct {
    plane_count: usize,
    data: [4]?[*]const u8,
    row_bytes: [4]usize,
};

pub const SurfaceProps = struct {
    flags: u32 = 0,
    pixel_geometry: color_mod.PixelGeometry = .unknown,

    pub fn toC(self: SurfaceProps) c.SkzSurfaceProps {
        return .{ .flags = self.flags, .pixel_geometry = @backingInt(self.pixel_geometry) };
    }
};

/// Integer pixel region (`SkRegion`).
pub const Region = struct {
    ptr: *c.SkzRegion,

    pub fn init() Region {
        return .{ .ptr = c.skz_region_new() };
    }

    pub fn deinit(self: *Region) void {
        c.skz_region_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn isEmpty(self: Region) bool {
        return c.skz_region_is_empty(self.ptr);
    }

    pub fn isRect(self: Region) bool {
        return c.skz_region_is_rect(self.ptr);
    }

    pub fn isComplex(self: Region) bool {
        return c.skz_region_is_complex(self.ptr);
    }

    pub fn getBounds(self: Region) math.IRect {
        return c.skz_region_get_bounds(self.ptr);
    }

    pub fn setEmpty(self: Region) bool {
        return c.skz_region_set_empty(self.ptr);
    }

    pub fn setRect(self: Region, rect: math.IRect) bool {
        return c.skz_region_set_rect(self.ptr, rect);
    }

    pub fn setPath(self: Region, path: path_mod.Path, clip: Region) bool {
        return c.skz_region_set_path(self.ptr, path.ptr, clip.ptr);
    }

    pub fn contains(self: Region, x: i32, y: i32) bool {
        return c.skz_region_contains_point(self.ptr, x, y);
    }

    pub fn opRect(self: Region, rect: math.IRect, op: RegionOp) bool {
        return c.skz_region_op_rect(self.ptr, rect, @backingInt(op));
    }

    pub fn opRegion(self: Region, other: Region, op: RegionOp) bool {
        return c.skz_region_op_region(self.ptr, other.ptr, @backingInt(op));
    }

    pub fn getBoundaryPath(self: Region) path_mod.Path {
        return .{ .ptr = c.skz_region_get_boundary_path(self.ptr) };
    }
};

pub const ShadowFlags = struct {
    pub const none: u32 = 0x00;
    pub const transparent_occluder: u32 = 0x01;
    pub const geometric_only: u32 = 0x02;
    pub const directional_light: u32 = 0x04;
    pub const concave_blur_only: u32 = 0x08;
};

/// Standalone owned `SkCanvas` backed by a `Bitmap` (requires `deinit()`).
pub const OwnedCanvas = struct {
    ptr: *c.SkzOwnedCanvas,

    pub fn fromBitmap(bm: image_mod.Bitmap) OwnedCanvas {
        return .{ .ptr = c.skz_canvas_new_from_bitmap(bm.ptr) };
    }

    pub fn canvas(self: OwnedCanvas) Canvas {
        return .{ .ptr = c.skz_owned_canvas_as_canvas(self.ptr) };
    }

    pub fn deinit(self: *OwnedCanvas) void {
        c.skz_owned_canvas_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Borrowed drawing surface view (`SkCanvas`). Owned by its parent `Surface`,
/// `PictureRecorder`, `Document`, or `SvgCanvas` — does NOT require `deinit()`.
pub const Canvas = struct {
    ptr: *c.SkzCanvas,

    pub fn save(self: Canvas) i32 {
        return c.skz_canvas_save(self.ptr);
    }

    pub fn saveLayer(self: Canvas, bounds: ?math.Rect, paint: ?paint_mod.Paint) i32 {
        return c.skz_canvas_save_layer(
            self.ptr,
            if (bounds) |*b| b else null,
            if (paint) |p| p.ptr else null,
        );
    }

    pub fn saveLayerAlpha(self: Canvas, bounds: ?math.Rect, alpha: u8) i32 {
        return c.skz_canvas_save_layer_alpha(self.ptr, if (bounds) |*b| b else null, alpha);
    }

    pub fn saveLayerBackdrop(self: Canvas, bounds: ?math.Rect, paint: ?paint_mod.Paint, backdrop: ?effects.ImageFilter) i32 {
        return c.skz_canvas_save_layer_backdrop(
            self.ptr,
            if (bounds) |*b| b else null,
            if (paint) |p| p.ptr else null,
            if (backdrop) |bf| bf.ptr else null,
        );
    }

    pub fn saveLayerRec(self: Canvas, bounds: ?math.Rect, paint: ?paint_mod.Paint, backdrop: ?effects.ImageFilter, flags: u32) i32 {
        return c.skz_canvas_save_layer_rec(
            self.ptr,
            if (bounds) |*b| b else null,
            if (paint) |p| p.ptr else null,
            if (backdrop) |bf| bf.ptr else null,
            flags,
        );
    }

    pub fn restore(self: Canvas) void {
        c.skz_canvas_restore(self.ptr);
    }

    pub fn restoreToCount(self: Canvas, count: i32) void {
        c.skz_canvas_restore_to_count(self.ptr, count);
    }

    pub fn getSaveCount(self: Canvas) i32 {
        return c.skz_canvas_get_save_count(self.ptr);
    }

    pub fn translate(self: Canvas, dx: f32, dy: f32) void {
        c.skz_canvas_translate(self.ptr, dx, dy);
    }

    pub fn scale(self: Canvas, sx: f32, sy: f32) void {
        c.skz_canvas_scale(self.ptr, sx, sy);
    }

    pub fn rotate(self: Canvas, degrees: f32) void {
        c.skz_canvas_rotate(self.ptr, degrees);
    }

    pub fn rotateAt(self: Canvas, degrees: f32, px: f32, py: f32) void {
        c.skz_canvas_rotate_at(self.ptr, degrees, px, py);
    }

    /// Draws a custom programmable `Mesh` (`SkMesh`) blended with `paint` via `blender`.
    /// Note: Skia executes custom `SkMesh` shaders on GPU backends (Ganesh & Graphite); CPU raster canvases are a no-op.
    pub fn drawMesh(self: Canvas, mesh: picture_mod.Mesh, blender: ?effects.Blender, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_mesh(
            self.ptr,
            mesh.ptr,
            if (blender) |b| b.ptr else null,
            paint.ptr,
        );
    }

    pub fn skew(self: Canvas, sx: f32, sy: f32) void {
        c.skz_canvas_skew(self.ptr, sx, sy);
    }

    pub fn concat(self: Canvas, matrix: math.Matrix) void {
        c.skz_canvas_concat(self.ptr, &matrix);
    }

    pub fn concatM44(self: Canvas, m44: math.M44) void {
        c.skz_canvas_concat_m44(self.ptr, &m44);
    }

    pub fn setMatrix(self: Canvas, matrix: math.Matrix) void {
        c.skz_canvas_set_matrix(self.ptr, &matrix);
    }

    pub fn resetMatrix(self: Canvas) void {
        c.skz_canvas_reset_matrix(self.ptr);
    }

    pub fn getTotalMatrix(self: Canvas) math.Matrix {
        return c.skz_canvas_get_total_matrix(self.ptr);
    }

    pub fn clipRect(self: Canvas, rect: math.Rect, op: ClipOp, anti_alias: bool) void {
        c.skz_canvas_clip_rect(self.ptr, rect, @backingInt(op), anti_alias);
    }

    pub fn clipRRect(self: Canvas, rrect: math.RRect, op: ClipOp, anti_alias: bool) void {
        c.skz_canvas_clip_rrect(self.ptr, &rrect, @backingInt(op), anti_alias);
    }

    pub fn clipPath(self: Canvas, path: path_mod.Path, op: ClipOp, anti_alias: bool) void {
        c.skz_canvas_clip_path(self.ptr, path.ptr, @backingInt(op), anti_alias);
    }

    pub fn clipRegion(self: Canvas, region: Region, op: ClipOp) void {
        c.skz_canvas_clip_region(self.ptr, region.ptr, @backingInt(op));
    }

    pub fn getLocalClipBounds(self: Canvas) math.Rect {
        return c.skz_canvas_get_local_clip_bounds(self.ptr);
    }

    pub fn getDeviceClipBounds(self: Canvas) math.IRect {
        return c.skz_canvas_get_device_clip_bounds(self.ptr);
    }

    pub fn isClipEmpty(self: Canvas) bool {
        return c.skz_canvas_is_clip_empty(self.ptr);
    }

    pub fn isClipRect(self: Canvas) bool {
        return c.skz_canvas_is_clip_rect(self.ptr);
    }

    pub fn quickRejectRect(self: Canvas, rect: math.Rect) bool {
        return c.skz_canvas_quick_reject_rect(self.ptr, rect);
    }

    pub fn quickRejectPath(self: Canvas, path: path_mod.Path) bool {
        return c.skz_canvas_quick_reject_path(self.ptr, path.ptr);
    }

    pub fn clear(self: Canvas, col: color_mod.Color) void {
        c.skz_canvas_clear(self.ptr, col.toU32());
    }

    pub fn clearColor4f(self: Canvas, col: color_mod.Color4f) void {
        c.skz_canvas_clear_color4f(self.ptr, col);
    }

    pub fn drawColor(self: Canvas, col: color_mod.Color, mode: color_mod.BlendMode) void {
        c.skz_canvas_draw_color(self.ptr, col.toU32(), @backingInt(mode));
    }

    pub fn drawPaint(self: Canvas, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_paint(self.ptr, paint.ptr);
    }

    pub fn drawPoint(self: Canvas, x: f32, y: f32, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_point(self.ptr, x, y, paint.ptr);
    }

    pub fn drawPoints(self: Canvas, mode: PointMode, pts: []const math.Point, paint: paint_mod.Paint) void {
        if (pts.len == 0) return;
        c.skz_canvas_draw_points(self.ptr, @backingInt(mode), pts.len, pts.ptr, paint.ptr);
    }

    pub fn drawLine(self: Canvas, x0: f32, y0: f32, x1: f32, y1: f32, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_line(self.ptr, x0, y0, x1, y1, paint.ptr);
    }

    pub fn drawRect(self: Canvas, rect: math.Rect, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_rect(self.ptr, rect, paint.ptr);
    }

    pub fn drawIRect(self: Canvas, rect: math.IRect, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_irect(self.ptr, rect, paint.ptr);
    }

    pub fn drawRegion(self: Canvas, region: Region, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_region(self.ptr, region.ptr, paint.ptr);
    }

    pub fn drawOval(self: Canvas, oval: math.Rect, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_oval(self.ptr, oval, paint.ptr);
    }

    pub fn drawRRect(self: Canvas, rrect: math.RRect, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_rrect(self.ptr, &rrect, paint.ptr);
    }

    pub fn drawDRRect(self: Canvas, outer: math.RRect, inner: math.RRect, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_drrect(self.ptr, &outer, &inner, paint.ptr);
    }

    pub fn drawCircle(self: Canvas, cx: f32, cy: f32, radius: f32, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_circle(self.ptr, cx, cy, radius, paint.ptr);
    }

    pub fn drawArc(self: Canvas, oval: math.Rect, start_deg: f32, sweep_deg: f32, use_center: bool, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_arc(self.ptr, oval, start_deg, sweep_deg, use_center, paint.ptr);
    }

    pub fn drawRoundRect(self: Canvas, rect: math.Rect, rx: f32, ry: f32, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_round_rect(self.ptr, rect, rx, ry, paint.ptr);
    }

    pub fn drawPath(self: Canvas, path: path_mod.Path, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_path(self.ptr, path.ptr, paint.ptr);
    }

    pub fn drawImage(self: Canvas, img: image_mod.Image, left: f32, top: f32, sampling: image_mod.SamplingOptions, paint: ?paint_mod.Paint) void {
        const s = sampling.toC();
        c.skz_canvas_draw_image(self.ptr, img.ptr, left, top, &s, if (paint) |p| p.ptr else null);
    }

    pub fn drawImageRect(
        self: Canvas,
        img: image_mod.Image,
        src: ?math.Rect,
        dst: math.Rect,
        sampling: image_mod.SamplingOptions,
        paint: ?paint_mod.Paint,
        constraint: image_mod.SrcRectConstraint,
    ) void {
        const s = sampling.toC();
        c.skz_canvas_draw_image_rect(
            self.ptr,
            img.ptr,
            if (src) |*r| r else null,
            dst,
            &s,
            if (paint) |p| p.ptr else null,
            @backingInt(constraint),
        );
    }

    pub fn drawString(self: Canvas, utf8: []const u8, x: f32, y: f32, font: text_mod.Font, paint: paint_mod.Paint) void {
        if (utf8.len == 0) return;
        c.skz_canvas_draw_simple_text(self.ptr, utf8.ptr, utf8.len, @backingInt(text_mod.TextEncoding.utf8), x, y, font.ptr, paint.ptr);
    }

    pub fn drawGlyphs(self: Canvas, glyphs: []const u16, positions: []const math.Point, origin: math.Point, font: text_mod.Font, paint: paint_mod.Paint) void {
        std.debug.assert(glyphs.len == positions.len);
        if (glyphs.len == 0) return;
        c.skz_canvas_draw_glyphs(self.ptr, glyphs.len, glyphs.ptr, positions.ptr, origin, font.ptr, paint.ptr);
    }

    pub fn drawTextBlob(self: Canvas, blob: text_mod.TextBlob, x: f32, y: f32, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_text_blob(self.ptr, blob.ptr, x, y, paint.ptr);
    }

    pub fn drawPicture(self: Canvas, pic: picture_mod.Picture, matrix: ?math.Matrix, paint: ?paint_mod.Paint) void {
        c.skz_canvas_draw_picture(
            self.ptr,
            pic.ptr,
            if (matrix) |*m| m else null,
            if (paint) |p| p.ptr else null,
        );
    }

    pub fn drawVertices(self: Canvas, vertices: picture_mod.Vertices, mode: color_mod.BlendMode, paint: paint_mod.Paint) void {
        c.skz_canvas_draw_vertices(self.ptr, vertices.ptr, @backingInt(mode), paint.ptr);
    }

    pub fn getBaseLayerSize(self: Canvas) math.ISize {
        return c.skz_canvas_get_base_layer_size(self.ptr);
    }

    pub fn clipShader(self: Canvas, shader: effects.Shader, op: ClipOp) void {
        c.skz_canvas_clip_shader(self.ptr, shader.ptr, @backingInt(op));
    }

    pub fn drawImageNine(self: Canvas, img: image_mod.Image, center: math.IRect, dst: math.Rect, filter: color_mod.FilterMode, paint: ?paint_mod.Paint) void {
        c.skz_canvas_draw_image_nine(self.ptr, img.ptr, center, dst, @backingInt(filter), if (paint) |p| p.ptr else null);
    }

    pub fn drawImageLattice(self: Canvas, img: image_mod.Image, lattice: Lattice, dst: math.Rect, filter: color_mod.FilterMode, paint: ?paint_mod.Paint) void {
        const raw_bounds: ?math.IRect = lattice.bounds;
        const raw: c.SkzLattice = .{
            .x_divs = lattice.x_divs.ptr,
            .y_divs = lattice.y_divs.ptr,
            .rect_types = if (lattice.rect_types) |rt| @ptrCast(rt.ptr) else null,
            .x_count = @intCast(lattice.x_divs.len),
            .y_count = @intCast(lattice.y_divs.len),
            .bounds = if (raw_bounds) |*b| b else null,
            .colors = if (lattice.colors) |cols| @ptrCast(cols.ptr) else null,
        };
        c.skz_canvas_draw_image_lattice(self.ptr, img.ptr, &raw, dst, @backingInt(filter), if (paint) |p| p.ptr else null);
    }

    pub fn drawAtlas(
        self: Canvas,
        atlas: image_mod.Image,
        xforms: []const math.RSXform,
        tex: []const math.Rect,
        colors: ?[]const color_mod.Color,
        mode: color_mod.BlendMode,
        sampling: image_mod.SamplingOptions,
        cull_rect: ?math.Rect,
        paint: ?paint_mod.Paint,
    ) void {
        std.debug.assert(xforms.len == tex.len);
        if (colors) |cols| std.debug.assert(cols.len == xforms.len);
        if (xforms.len == 0) return;
        const s = sampling.toC();
        const raw_colors: ?[*]const u32 = if (colors) |cols| @ptrCast(cols.ptr) else null;
        c.skz_canvas_draw_atlas(
            self.ptr,
            atlas.ptr,
            xforms.ptr,
            tex.ptr,
            raw_colors,
            xforms.len,
            @backingInt(mode),
            &s,
            if (cull_rect) |*r| r else null,
            if (paint) |p| p.ptr else null,
        );
    }

    pub fn drawPatch(
        self: Canvas,
        cubics: [12]math.Point,
        colors: ?[4]color_mod.Color,
        tex_coords: ?[4]math.Point,
        mode: color_mod.BlendMode,
        paint: paint_mod.Paint,
    ) void {
        var raw_colors: [4]u32 = undefined;
        const col_ptr: ?*const [4]u32 = if (colors) |cols| blk: {
            for (cols, 0..) |col, i| raw_colors[i] = col.toU32();
            break :blk &raw_colors;
        } else null;
        c.skz_canvas_draw_patch(self.ptr, &cubics, col_ptr, if (tex_coords) |*t| t else null, @backingInt(mode), paint.ptr);
    }

    pub fn annotateUrl(self: Canvas, rect: math.Rect, url: []const u8) void {
        c.skz_canvas_annotate_url(self.ptr, rect, url.ptr, url.len);
    }

    pub fn annotateNamedDestination(self: Canvas, pt: math.Point, name: []const u8) void {
        c.skz_canvas_annotate_named_destination(self.ptr, pt, name.ptr, name.len);
    }

    pub fn annotateLinkToDestination(self: Canvas, rect: math.Rect, name: []const u8) void {
        c.skz_canvas_annotate_link_to_destination(self.ptr, rect, name.ptr, name.len);
    }

    pub fn drawShadow(
        self: Canvas,
        path: path_mod.Path,
        z_plane_params: math.Point3,
        light_pos: math.Point3,
        light_radius: f32,
        ambient_color: color_mod.Color,
        spot_color: color_mod.Color,
        flags: u32,
    ) void {
        c.skz_canvas_draw_shadow(self.ptr, path.ptr, z_plane_params, light_pos, light_radius, ambient_color.toU32(), spot_color.toU32(), flags);
    }

    pub fn computeTonalShadowColors(ambient: color_mod.Color, spot: color_mod.Color) struct { ambient: color_mod.Color, spot: color_mod.Color } {
        var out_a: u32 = 0;
        var out_s: u32 = 0;
        c.skz_shadow_compute_tonal_colors(ambient.toU32(), spot.toU32(), &out_a, &out_s);
        return .{ .ambient = color_mod.Color.fromU32(out_a), .spot = color_mod.Color.fromU32(out_s) };
    }
};

/// Reference-counted rendering surface (`SkSurface`), CPU raster or GPU-backed.
pub const Surface = struct {
    ptr: *c.SkzSurface,

    pub fn makeRaster(info: image_mod.ImageInfo, row_bytes: usize, props: ?SurfaceProps) error{SurfaceCreationFailed}!Surface {
        const raw_info = info.toC();
        const raw_props = if (props) |p| p.toC() else null;
        const p = c.skz_surface_make_raster(&raw_info, row_bytes, if (raw_props) |*rp| rp else null) orelse
            return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    pub fn makeRasterDirect(info: image_mod.ImageInfo, pixels: []u8, row_bytes: usize, props: ?SurfaceProps) error{SurfaceCreationFailed}!Surface {
        std.debug.assert(pixels.len >= info.computeByteSize(row_bytes));
        const raw_info = info.toC();
        const raw_props = if (props) |p| p.toC() else null;
        const p = c.skz_surface_make_raster_direct(&raw_info, pixels.ptr, row_bytes, if (raw_props) |*rp| rp else null) orelse
            return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    pub fn makeRasterN32Premul(w: i32, h: i32) error{SurfaceCreationFailed}!Surface {
        const p = c.skz_surface_make_raster_n32_premul(w, h) orelse
            return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    pub fn width(self: Surface) i32 {
        return c.skz_surface_width(self.ptr);
    }

    pub fn height(self: Surface) i32 {
        return c.skz_surface_height(self.ptr);
    }

    /// Returns a borrowed `Canvas` bound to this surface's lifetime. No `deinit` needed.
    pub fn canvas(self: Surface) Canvas {
        return .{ .ptr = c.skz_surface_get_canvas(self.ptr) };
    }

    pub fn makeImageSnapshot(self: Surface) error{SnapshotFailed}!image_mod.Image {
        const p = c.skz_surface_make_image_snapshot(self.ptr) orelse return error.SnapshotFailed;
        return .{ .ptr = p };
    }

    pub fn makeImageSnapshotBounds(self: Surface, bounds: math.IRect) error{SnapshotFailed}!image_mod.Image {
        const p = c.skz_surface_make_image_snapshot_bounds(self.ptr, bounds) orelse return error.SnapshotFailed;
        return .{ .ptr = p };
    }

    pub fn readPixels(self: Surface, dst_info: image_mod.ImageInfo, dst: []u8, dst_row_bytes: usize, src_x: i32, src_y: i32) bool {
        std.debug.assert(dst.len >= dst_info.computeByteSize(dst_row_bytes));
        const raw_info = dst_info.toC();
        return c.skz_surface_read_pixels(self.ptr, &raw_info, dst.ptr, dst_row_bytes, src_x, src_y);
    }

    pub fn writePixels(self: Surface, src_info: image_mod.ImageInfo, src: []const u8, src_row_bytes: usize, dst_x: i32, dst_y: i32) void {
        std.debug.assert(src.len >= src_info.computeByteSize(src_row_bytes));
        const raw_info = src_info.toC();
        c.skz_surface_write_pixels(self.ptr, &raw_info, src.ptr, src_row_bytes, dst_x, dst_y);
    }

    /// Asynchronously (or synchronously on CPU) rescales `src_rect` and invokes `callback` with the readback plane(s).
    /// `context` must be a pointer whose pointee stays alive until the callback fires (after `DirectContext.submit(true)` on GPU).
    pub fn asyncRescaleAndReadPixels(
        self: Surface,
        dst_info: image_mod.ImageInfo,
        src_rect: math.IRect,
        gamma: RescaleGamma,
        mode: RescaleMode,
        context: anytype,
        comptime callback: fn (@TypeOf(context), ?AsyncReadPlanes) void,
    ) void {
        const CtxPtr = @TypeOf(context);
        comptime std.debug.assert(@typeInfo(CtxPtr) == .pointer);
        const Trampoline = struct {
            fn call(raw_ctx: ?*anyopaque, count: i32, ptrs: ?[*]const ?*const anyopaque, rows: ?[*]const usize) callconv(.c) void {
                const ctx_ptr: CtxPtr = @ptrCast(@alignCast(raw_ctx.?));
                if (count <= 0 or ptrs == null or rows == null) {
                    callback(ctx_ptr, null);
                    return;
                }
                var out: AsyncReadPlanes = .{
                    .plane_count = @intCast(@min(count, 4)),
                    .data = @splat(null),
                    .row_bytes = @splat(0),
                };
                for (0..out.plane_count) |i| {
                    out.data[i] = if (ptrs.?[i]) |p| @ptrCast(p) else null;
                    out.row_bytes[i] = rows.?[i];
                }
                callback(ctx_ptr, out);
            }
        };
        const raw_info = dst_info.toC();
        c.skz_surface_async_rescale_and_read_pixels(
            self.ptr,
            &raw_info,
            src_rect,
            @backingInt(gamma),
            @backingInt(mode),
            @ptrCast(context),
            Trampoline.call,
        );
    }

    /// Creates a new `Surface` compatible with this surface's backend (CPU, Ganesh, or Graphite).
    pub fn makeSurface(self: Surface, info: image_mod.ImageInfo) error{SkiaFailure}!Surface {
        const raw = info.toC();
        const p = c.skz_surface_make_surface(self.ptr, &raw) orelse return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn clone(self: Surface) Surface {
        c.skz_surface_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Surface) void {
        c.skz_surface_unref(self.ptr);
        self.* = undefined;
    }
};
