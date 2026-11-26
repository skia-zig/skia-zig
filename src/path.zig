const c = @import("c.zig");
const math = @import("math.zig");
const Data = @import("data.zig").Data;
const paint_mod = @import("paint.zig");

pub const PathFillType = enum(c_int) {
    winding = 0,
    even_odd = 1,
    inverse_winding = 2,
    inverse_even_odd = 3,
};

pub const PathDirection = enum(c_int) {
    cw = 0,
    ccw = 1,
};

pub const ArcSize = enum(c_int) {
    small = 0,
    large = 1,
};

pub const PathOp = enum(c_int) {
    difference = 0,
    intersect = 1,
    @"union" = 2,
    xor = 3,
    reverse_difference = 4,
};

pub const PathVerb = enum(c_int) {
    move = 0,
    line = 1,
    quad = 2,
    conic = 3,
    cubic = 4,
    close = 5,
};

pub const ContourMatrixFlags = struct {
    pub const position: u32 = 0x01;
    pub const tangent: u32 = 0x02;
    pub const pos_and_tan: u32 = 0x03;
};

/// Mutable builder for constructing `Path` objects (`SkPathBuilder`).
pub const PathBuilder = struct {
    ptr: *c.SkzPathBuilder,

    pub fn init() PathBuilder {
        return .{ .ptr = c.skz_path_builder_new() };
    }

    pub fn deinit(self: *PathBuilder) void {
        c.skz_path_builder_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn reset(self: PathBuilder) void {
        c.skz_path_builder_reset(self.ptr);
    }

    pub fn setFillType(self: PathBuilder, fill_type: PathFillType) void {
        c.skz_path_builder_set_fill_type(self.ptr, @backingInt(fill_type));
    }

    pub fn moveTo(self: PathBuilder, x: f32, y: f32) void {
        c.skz_path_builder_move_to(self.ptr, x, y);
    }

    pub fn rMoveTo(self: PathBuilder, dx: f32, dy: f32) void {
        c.skz_path_builder_rmove_to(self.ptr, dx, dy);
    }

    pub fn lineTo(self: PathBuilder, x: f32, y: f32) void {
        c.skz_path_builder_line_to(self.ptr, x, y);
    }

    pub fn rLineTo(self: PathBuilder, dx: f32, dy: f32) void {
        c.skz_path_builder_rline_to(self.ptr, dx, dy);
    }

    pub fn quadTo(self: PathBuilder, x1: f32, y1: f32, x2: f32, y2: f32) void {
        c.skz_path_builder_quad_to(self.ptr, x1, y1, x2, y2);
    }

    pub fn rQuadTo(self: PathBuilder, dx1: f32, dy1: f32, dx2: f32, dy2: f32) void {
        c.skz_path_builder_rquad_to(self.ptr, dx1, dy1, dx2, dy2);
    }

    pub fn conicTo(self: PathBuilder, x1: f32, y1: f32, x2: f32, y2: f32, w: f32) void {
        c.skz_path_builder_conic_to(self.ptr, x1, y1, x2, y2, w);
    }

    pub fn cubicTo(self: PathBuilder, x1: f32, y1: f32, x2: f32, y2: f32, x3: f32, y3: f32) void {
        c.skz_path_builder_cubic_to(self.ptr, x1, y1, x2, y2, x3, y3);
    }

    pub fn rCubicTo(self: PathBuilder, dx1: f32, dy1: f32, dx2: f32, dy2: f32, dx3: f32, dy3: f32) void {
        c.skz_path_builder_rcubic_to(self.ptr, dx1, dy1, dx2, dy2, dx3, dy3);
    }

    pub fn arcToOval(self: PathBuilder, oval: math.Rect, start_deg: f32, sweep_deg: f32, force_move_to: bool) void {
        c.skz_path_builder_arc_to_oval(self.ptr, oval, start_deg, sweep_deg, force_move_to);
    }

    pub fn arcToRotated(self: PathBuilder, rx: f32, ry: f32, x_axis_rotate: f32, large_arc: ArcSize, sweep: PathDirection, x: f32, y: f32) void {
        c.skz_path_builder_arc_to_rotated(self.ptr, rx, ry, x_axis_rotate, @backingInt(large_arc), @backingInt(sweep), x, y);
    }

    pub fn close(self: PathBuilder) void {
        c.skz_path_builder_close(self.ptr);
    }

    pub fn addRect(self: PathBuilder, rect: math.Rect, dir: PathDirection) void {
        c.skz_path_builder_add_rect(self.ptr, rect, @backingInt(dir));
    }

    pub fn addOval(self: PathBuilder, oval: math.Rect, dir: PathDirection) void {
        c.skz_path_builder_add_oval(self.ptr, oval, @backingInt(dir));
    }

    pub fn addCircle(self: PathBuilder, x: f32, y: f32, radius: f32, dir: PathDirection) void {
        c.skz_path_builder_add_circle(self.ptr, x, y, radius, @backingInt(dir));
    }

    pub fn addRRect(self: PathBuilder, rrect: math.RRect, dir: PathDirection) void {
        c.skz_path_builder_add_rrect(self.ptr, &rrect, @backingInt(dir));
    }

    pub fn addArc(self: PathBuilder, oval: math.Rect, start_deg: f32, sweep_deg: f32) void {
        c.skz_path_builder_add_arc(self.ptr, oval, start_deg, sweep_deg);
    }

    pub fn addPolygon(self: PathBuilder, pts: []const math.Point, is_closed: bool) void {
        if (pts.len == 0) return;
        c.skz_path_builder_add_polygon(self.ptr, pts.ptr, pts.len, is_closed);
    }

    pub fn addPath(self: PathBuilder, path: Path) void {
        c.skz_path_builder_add_path(self.ptr, path.ptr);
    }

    pub fn offset(self: PathBuilder, dx: f32, dy: f32) void {
        c.skz_path_builder_offset(self.ptr, dx, dy);
    }

    pub fn transform(self: PathBuilder, matrix: math.Matrix) void {
        c.skz_path_builder_transform(self.ptr, &matrix);
    }

    pub fn snapshot(self: PathBuilder) Path {
        return .{ .ptr = c.skz_path_builder_snapshot(self.ptr) };
    }

    pub fn detach(self: PathBuilder) Path {
        return .{ .ptr = c.skz_path_builder_detach(self.ptr) };
    }
};

/// Immutable vector path (`SkPath`).
pub const Path = struct {
    ptr: *c.SkzPath,

    pub fn empty() Path {
        return .{ .ptr = c.skz_path_new_empty() };
    }

    pub fn fromSvgString(svg_d: [:0]const u8) error{InvalidSvgPath}!Path {
        const p = c.skz_path_from_svg_string(svg_d.ptr) orelse return error.InvalidSvgPath;
        return .{ .ptr = p };
    }

    pub fn toSvgString(self: Path) Data {
        return .{ .ptr = c.skz_path_to_svg_string(self.ptr) };
    }

    pub fn clone(self: Path) Path {
        return .{ .ptr = c.skz_path_clone(self.ptr) };
    }

    pub fn deinit(self: *Path) void {
        c.skz_path_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn isEmpty(self: Path) bool {
        return c.skz_path_is_empty(self.ptr);
    }

    pub fn countPoints(self: Path) i32 {
        return c.skz_path_count_points(self.ptr);
    }

    pub fn countVerbs(self: Path) i32 {
        return c.skz_path_count_verbs(self.ptr);
    }

    pub fn getFillType(self: Path) PathFillType {
        return @fromBackingInt(c.skz_path_get_fill_type(self.ptr));
    }

    pub fn getBounds(self: Path) math.Rect {
        return c.skz_path_get_bounds(self.ptr);
    }

    pub fn computeTightBounds(self: Path) math.Rect {
        return c.skz_path_compute_tight_bounds(self.ptr);
    }

    pub fn contains(self: Path, x: f32, y: f32) bool {
        return c.skz_path_contains(self.ptr, x, y);
    }

    pub fn makeTransform(self: Path, matrix: math.Matrix) Path {
        return .{ .ptr = c.skz_path_make_transform(self.ptr, &matrix) };
    }

    pub fn makeOffset(self: Path, dx: f32, dy: f32) Path {
        return .{ .ptr = c.skz_path_make_offset(self.ptr, dx, dy) };
    }

    pub fn isConvex(self: Path) bool {
        return c.skz_path_is_convex(self.ptr);
    }

    pub fn isFinite(self: Path) bool {
        return c.skz_path_is_finite(self.ptr);
    }

    pub fn isRect(self: Path) ?math.Rect {
        var r: math.Rect = undefined;
        return if (c.skz_path_is_rect(self.ptr, &r)) r else null;
    }

    pub fn isOval(self: Path) ?math.Rect {
        var r: math.Rect = undefined;
        return if (c.skz_path_is_oval(self.ptr, &r)) r else null;
    }

    pub fn isRRect(self: Path) ?math.RRect {
        var rr: math.RRect = undefined;
        return if (c.skz_path_is_rrect(self.ptr, &rr)) rr else null;
    }

    pub fn isInterpolatable(self: Path, other: Path) bool {
        return c.skz_path_is_interpolatable(self.ptr, other.ptr);
    }

    pub fn interpolate(self: Path, ending: Path, weight: f32) ?Path {
        const p = c.skz_path_interpolate(self.ptr, ending.ptr, weight) orelse return null;
        return .{ .ptr = p };
    }

    pub fn serialize(self: Path) ?Data {
        const p = c.skz_path_serialize(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn deserialize(bytes: []const u8) ?Path {
        if (bytes.len == 0) return null;
        const p = c.skz_path_deserialize(bytes.ptr, bytes.len) orelse return null;
        return .{ .ptr = p };
    }

    pub fn iter(self: Path) PathIter {
        return .{ .ptr = c.skz_path_iter_new(self.ptr) };
    }

    /// Boolean PathOps (`SkPathOps::Op`).
    pub fn op(self: Path, other: Path, operation: PathOp) ?Path {
        const p = c.skz_path_op(self.ptr, other.ptr, @backingInt(operation)) orelse return null;
        return .{ .ptr = p };
    }

    pub fn simplify(self: Path) ?Path {
        const p = c.skz_path_simplify(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn asWinding(self: Path) ?Path {
        const p = c.skz_path_as_winding(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    /// Converts a stroked path (including paint stroke width/cap/join and PathEffect) into its filled outline `Path`.
    pub fn fillWithPaint(self: Path, paint: paint_mod.Paint, cull_rect: ?math.Rect, ctm: ?math.Matrix) struct { path: Path, is_fill: bool } {
        var is_fill: bool = false;
        const p = c.skz_path_fill_with_paint(
            self.ptr,
            paint.ptr,
            if (cull_rect) |*r| r else null,
            if (ctm) |*m| m else null,
            &is_fill,
        );
        return .{ .path = .{ .ptr = p }, .is_fill = is_fill };
    }
};

/// Multi-path boolean combiner (`SkOpBuilder`).
pub const OpBuilder = struct {
    ptr: *c.SkzOpBuilder,

    pub fn init() OpBuilder {
        return .{ .ptr = c.skz_op_builder_new() };
    }

    pub fn deinit(self: *OpBuilder) void {
        c.skz_op_builder_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn add(self: OpBuilder, path: Path, operation: PathOp) void {
        c.skz_op_builder_add(self.ptr, path.ptr, @backingInt(operation));
    }

    pub fn resolve(self: OpBuilder) ?Path {
        const p = c.skz_op_builder_resolve(self.ptr) orelse return null;
        return .{ .ptr = p };
    }
};

/// Contour length & tangent measurement (`SkPathMeasure`).
pub const PathMeasure = struct {
    ptr: *c.SkzPathMeasure,

    pub const PosTan = struct {
        position: math.Point,
        tangent: math.Vector,
    };

    pub fn init(path: Path, force_closed: bool, res_scale: f32) PathMeasure {
        return .{ .ptr = c.skz_path_measure_new(path.ptr, force_closed, res_scale) };
    }

    pub fn deinit(self: *PathMeasure) void {
        c.skz_path_measure_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn getLength(self: PathMeasure) f32 {
        return c.skz_path_measure_get_length(self.ptr);
    }

    pub fn getPosTan(self: PathMeasure, distance: f32) ?PosTan {
        var pos: math.Point = undefined;
        var tan: math.Vector = undefined;
        if (!c.skz_path_measure_get_pos_tan(self.ptr, distance, &pos, &tan)) return null;
        return .{ .position = pos, .tangent = tan };
    }

    pub fn getSegment(self: PathMeasure, start_d: f32, stop_d: f32, start_with_move_to: bool) ?Path {
        const p = c.skz_path_measure_get_segment(self.ptr, start_d, stop_d, start_with_move_to) orelse return null;
        return .{ .ptr = p };
    }

    pub fn isClosed(self: PathMeasure) bool {
        return c.skz_path_measure_is_closed(self.ptr);
    }

    pub fn nextContour(self: PathMeasure) bool {
        return c.skz_path_measure_next_contour(self.ptr);
    }
};

/// Forward verb/point iterator over a `Path` (`SkPathIter`).
pub const PathIter = struct {
    ptr: *c.SkzPathIter,

    pub const Segment = struct {
        verb: PathVerb,
        pts: [4]math.Point,
        point_count: u8,
        conic_weight: f32,

        pub fn points(self: *const Segment) []const math.Point {
            return self.pts[0..self.point_count];
        }
    };

    pub fn next(self: PathIter) ?Segment {
        var raw: c.SkzPathIterRec = .{};
        if (!c.skz_path_iter_next(self.ptr, &raw)) return null;
        return .{
            .verb = @fromBackingInt(raw.verb),
            .pts = raw.pts,
            .point_count = raw.point_count,
            .conic_weight = raw.conic_weight,
        };
    }

    pub fn deinit(self: *PathIter) void {
        c.skz_path_iter_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Multi-contour path measure iterator (`SkContourMeasureIter`).
pub const ContourMeasureIter = struct {
    ptr: *c.SkzContourMeasureIter,

    pub fn init(path: Path, force_closed: bool, res_scale: f32) ContourMeasureIter {
        return .{ .ptr = c.skz_contour_measure_iter_new(path.ptr, force_closed, res_scale) };
    }

    pub fn next(self: ContourMeasureIter) ?ContourMeasure {
        const p = c.skz_contour_measure_iter_next(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *ContourMeasureIter) void {
        c.skz_contour_measure_iter_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Single measured contour (`SkContourMeasure`).
pub const ContourMeasure = struct {
    ptr: *c.SkzContourMeasure,

    pub fn length(self: ContourMeasure) f32 {
        return c.skz_contour_measure_length(self.ptr);
    }

    pub fn isClosed(self: ContourMeasure) bool {
        return c.skz_contour_measure_is_closed(self.ptr);
    }

    pub fn getPosTan(self: ContourMeasure, distance: f32) ?PathMeasure.PosTan {
        var pos: math.Point = undefined;
        var tan: math.Vector = undefined;
        if (!c.skz_contour_measure_get_pos_tan(self.ptr, distance, &pos, &tan)) return null;
        return .{ .position = pos, .tangent = tan };
    }

    pub fn getMatrix(self: ContourMeasure, distance: f32, flags: u32) ?math.Matrix {
        var m: math.Matrix = undefined;
        if (!c.skz_contour_measure_get_matrix(self.ptr, distance, &m, flags)) return null;
        return m;
    }

    pub fn getSegment(self: ContourMeasure, start_d: f32, stop_d: f32, start_with_move_to: bool) ?Path {
        const p = c.skz_contour_measure_get_segment(self.ptr, start_d, stop_d, start_with_move_to) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: ContourMeasure) ContourMeasure {
        c.skz_contour_measure_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *ContourMeasure) void {
        c.skz_contour_measure_unref(self.ptr);
        self.* = undefined;
    }
};
