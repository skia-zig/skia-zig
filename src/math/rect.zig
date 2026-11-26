const std = @import("std");
const math = std.math;
const pt = @import("point.zig");

const Scalar = pt.Scalar;
const Point = pt.Point;
const Vector = pt.Vector;
const IPoint = pt.IPoint;
const Size = pt.Size;
const ISize = pt.ISize;

/// Integer axis-aligned rectangle, ABI-compatible with `SkIRect`.
pub const IRect = extern struct {
    left: i32 = 0,
    top: i32 = 0,
    right: i32 = 0,
    bottom: i32 = 0,

    pub const empty: IRect = .{ .left = 0, .top = 0, .right = 0, .bottom = 0 };

    pub inline fn fromLTRB(left: i32, top: i32, right: i32, bottom: i32) IRect {
        return .{ .left = left, .top = top, .right = right, .bottom = bottom };
    }

    pub inline fn fromXYWH(x: i32, y: i32, w: i32, h: i32) IRect {
        return .{ .left = x, .top = y, .right = x +| w, .bottom = y +| h };
    }

    pub inline fn fromWH(w: i32, h: i32) IRect {
        return .{ .left = 0, .top = 0, .right = w, .bottom = h };
    }

    pub inline fn fromSize(s: ISize) IRect {
        return fromWH(s.width, s.height);
    }

    pub inline fn width(self: IRect) i32 {
        return self.right -| self.left;
    }

    pub inline fn height(self: IRect) i32 {
        return self.bottom -| self.top;
    }

    pub inline fn size(self: IRect) ISize {
        return .{ .width = self.width(), .height = self.height() };
    }

    pub inline fn isEmpty(self: IRect) bool {
        return self.left >= self.right or self.top >= self.bottom;
    }

    pub inline fn contains(self: IRect, x: i32, y: i32) bool {
        return x >= self.left and x < self.right and y >= self.top and y < self.bottom;
    }

    pub inline fn containsRect(self: IRect, other: IRect) bool {
        return !other.isEmpty() and !self.isEmpty() and
            self.left <= other.left and self.top <= other.top and
            self.right >= other.right and self.bottom >= other.bottom;
    }

    pub fn intersect(self: IRect, other: IRect) ?IRect {
        const r: IRect = .{
            .left = @max(self.left, other.left),
            .top = @max(self.top, other.top),
            .right = @min(self.right, other.right),
            .bottom = @min(self.bottom, other.bottom),
        };
        return if (r.isEmpty()) null else r;
    }

    pub fn join(self: IRect, other: IRect) IRect {
        if (other.isEmpty()) return self;
        if (self.isEmpty()) return other;
        return .{
            .left = @min(self.left, other.left),
            .top = @min(self.top, other.top),
            .right = @max(self.right, other.right),
            .bottom = @max(self.bottom, other.bottom),
        };
    }

    pub inline fn offset(self: IRect, dx: i32, dy: i32) IRect {
        return .{
            .left = self.left +| dx,
            .top = self.top +| dy,
            .right = self.right +| dx,
            .bottom = self.bottom +| dy,
        };
    }

    pub inline fn inset(self: IRect, dx: i32, dy: i32) IRect {
        return .{
            .left = self.left +| dx,
            .top = self.top +| dy,
            .right = self.right -| dx,
            .bottom = self.bottom -| dy,
        };
    }

    pub inline fn outset(self: IRect, dx: i32, dy: i32) IRect {
        return self.inset(-dx, -dy);
    }

    pub inline fn eql(self: IRect, other: IRect) bool {
        return self.left == other.left and self.top == other.top and
            self.right == other.right and self.bottom == other.bottom;
    }

    pub inline fn toRect(self: IRect) Rect {
        return .{
            .left = @floatFromInt(self.left),
            .top = @floatFromInt(self.top),
            .right = @floatFromInt(self.right),
            .bottom = @floatFromInt(self.bottom),
        };
    }
};

/// Floating-point axis-aligned rectangle, ABI-compatible with `SkRect`.
pub const Rect = extern struct {
    left: Scalar = 0,
    top: Scalar = 0,
    right: Scalar = 0,
    bottom: Scalar = 0,

    pub const empty: Rect = .{ .left = 0, .top = 0, .right = 0, .bottom = 0 };

    pub inline fn fromLTRB(left: Scalar, top: Scalar, right: Scalar, bottom: Scalar) Rect {
        return .{ .left = left, .top = top, .right = right, .bottom = bottom };
    }

    pub inline fn fromXYWH(x: Scalar, y: Scalar, w: Scalar, h: Scalar) Rect {
        return .{ .left = x, .top = y, .right = x + w, .bottom = y + h };
    }

    pub inline fn fromWH(w: Scalar, h: Scalar) Rect {
        return .{ .left = 0, .top = 0, .right = w, .bottom = h };
    }

    pub inline fn fromSize(s: Size) Rect {
        return fromWH(s.width, s.height);
    }

    pub fn fromBounds(points: []const Point) Rect {
        if (points.len == 0) return empty;
        var min_x = points[0].x;
        var min_y = points[0].y;
        var max_x = points[0].x;
        var max_y = points[0].y;
        if (!points[0].isFinite()) return empty;
        for (points[1..]) |p| {
            if (!p.isFinite()) return empty;
            min_x = @min(min_x, p.x);
            min_y = @min(min_y, p.y);
            max_x = @max(max_x, p.x);
            max_y = @max(max_y, p.y);
        }
        return .{ .left = min_x, .top = min_y, .right = max_x, .bottom = max_y };
    }

    pub inline fn width(self: Rect) Scalar {
        return self.right - self.left;
    }

    pub inline fn height(self: Rect) Scalar {
        return self.bottom - self.top;
    }

    pub inline fn size(self: Rect) Size {
        return .{ .width = self.width(), .height = self.height() };
    }

    pub inline fn centerX(self: Rect) Scalar {
        return self.left * 0.5 + self.right * 0.5;
    }

    pub inline fn centerY(self: Rect) Scalar {
        return self.top * 0.5 + self.bottom * 0.5;
    }

    pub inline fn center(self: Rect) Point {
        return .{ .x = self.centerX(), .y = self.centerY() };
    }

    pub inline fn isEmpty(self: Rect) bool {
        return !(self.left < self.right and self.top < self.bottom);
    }

    pub inline fn isSorted(self: Rect) bool {
        return self.left <= self.right and self.top <= self.bottom;
    }

    pub inline fn isFinite(self: Rect) bool {
        return math.isFinite(self.left) and math.isFinite(self.top) and
            math.isFinite(self.right) and math.isFinite(self.bottom);
    }

    pub inline fn contains(self: Rect, x: Scalar, y: Scalar) bool {
        return x >= self.left and x < self.right and y >= self.top and y < self.bottom;
    }

    pub inline fn containsRect(self: Rect, other: Rect) bool {
        return !other.isEmpty() and !self.isEmpty() and
            self.left <= other.left and self.top <= other.top and
            self.right >= other.right and self.bottom >= other.bottom;
    }

    pub inline fn intersects(self: Rect, other: Rect) bool {
        return self.left < other.right and other.left < self.right and
            self.top < other.bottom and other.top < self.bottom;
    }

    pub fn intersect(self: Rect, other: Rect) ?Rect {
        const r: Rect = .{
            .left = @max(self.left, other.left),
            .top = @max(self.top, other.top),
            .right = @min(self.right, other.right),
            .bottom = @min(self.bottom, other.bottom),
        };
        return if (r.isEmpty()) null else r;
    }

    pub fn join(self: Rect, other: Rect) Rect {
        if (other.isEmpty()) return self;
        if (self.isEmpty()) return other;
        return .{
            .left = @min(self.left, other.left),
            .top = @min(self.top, other.top),
            .right = @max(self.right, other.right),
            .bottom = @max(self.bottom, other.bottom),
        };
    }

    pub inline fn offset(self: Rect, dx: Scalar, dy: Scalar) Rect {
        return .{
            .left = self.left + dx,
            .top = self.top + dy,
            .right = self.right + dx,
            .bottom = self.bottom + dy,
        };
    }

    pub inline fn inset(self: Rect, dx: Scalar, dy: Scalar) Rect {
        return .{
            .left = self.left + dx,
            .top = self.top + dy,
            .right = self.right - dx,
            .bottom = self.bottom - dy,
        };
    }

    pub inline fn outset(self: Rect, dx: Scalar, dy: Scalar) Rect {
        return self.inset(-dx, -dy);
    }

    pub inline fn makeSorted(self: Rect) Rect {
        return .{
            .left = @min(self.left, self.right),
            .top = @min(self.top, self.bottom),
            .right = @max(self.left, self.right),
            .bottom = @max(self.top, self.bottom),
        };
    }

    pub inline fn round(self: Rect) IRect {
        return .{
            .left = @intFromFloat(@round(self.left)),
            .top = @intFromFloat(@round(self.top)),
            .right = @intFromFloat(@round(self.right)),
            .bottom = @intFromFloat(@round(self.bottom)),
        };
    }

    pub inline fn roundOut(self: Rect) IRect {
        return .{
            .left = @intFromFloat(@floor(self.left)),
            .top = @intFromFloat(@floor(self.top)),
            .right = @intFromFloat(@ceil(self.right)),
            .bottom = @intFromFloat(@ceil(self.bottom)),
        };
    }

    pub inline fn roundIn(self: Rect) IRect {
        return .{
            .left = @intFromFloat(@ceil(self.left)),
            .top = @intFromFloat(@ceil(self.top)),
            .right = @intFromFloat(@floor(self.right)),
            .bottom = @intFromFloat(@floor(self.bottom)),
        };
    }

    pub inline fn toQuad(self: Rect) [4]Point {
        return .{
            .{ .x = self.left, .y = self.top },
            .{ .x = self.right, .y = self.top },
            .{ .x = self.right, .y = self.bottom },
            .{ .x = self.left, .y = self.bottom },
        };
    }

    pub inline fn eql(self: Rect, other: Rect) bool {
        return self.left == other.left and self.top == other.top and
            self.right == other.right and self.bottom == other.bottom;
    }

    pub inline fn nearlyEql(self: Rect, other: Rect, tol: Scalar) bool {
        return pt.scalarNearlyEqual(self.left, other.left, tol) and
            pt.scalarNearlyEqual(self.top, other.top, tol) and
            pt.scalarNearlyEqual(self.right, other.right, tol) and
            pt.scalarNearlyEqual(self.bottom, other.bottom, tol);
    }
};

/// Rounded rectangle descriptor (zero heap allocation, ABI-bridged to `SkRRect`).
/// Corner order matches Skia: 0=upper_left, 1=upper_right, 2=lower_right, 3=lower_left.
pub const RRect = extern struct {
    rect: Rect = Rect.empty,
    radii: [4]Vector = @splat(Vector.zero),

    pub const Corner = enum(u2) {
        upper_left = 0,
        upper_right = 1,
        lower_right = 2,
        lower_left = 3,
    };

    pub const empty: RRect = .{};

    pub fn fromRect(rect: Rect) RRect {
        return .{ .rect = rect, .radii = @splat(Vector.zero) };
    }

    pub fn fromOval(oval: Rect) RRect {
        const rx = oval.width() * 0.5;
        const ry = oval.height() * 0.5;
        return fromRectXY(oval, rx, ry);
    }

    pub fn fromRectXY(rect: Rect, rx: Scalar, ry: Scalar) RRect {
        if (rect.isEmpty()) return empty;
        const clamped_x = @max(@as(Scalar, 0), @min(rx, rect.width() * 0.5));
        const clamped_y = @max(@as(Scalar, 0), @min(ry, rect.height() * 0.5));
        return .{
            .rect = rect,
            .radii = @splat(Vector.init(clamped_x, clamped_y)),
        };
    }

    pub fn fromRectRadii(rect: Rect, radii: [4]Vector) RRect {
        if (rect.isEmpty()) return empty;
        return .{ .rect = rect, .radii = radii };
    }

    pub fn fromNinePatch(rect: Rect, left_rad: Scalar, top_rad: Scalar, right_rad: Scalar, bottom_rad: Scalar) RRect {
        return fromRectRadii(rect, .{
            Vector.init(left_rad, top_rad),
            Vector.init(right_rad, top_rad),
            Vector.init(right_rad, bottom_rad),
            Vector.init(left_rad, bottom_rad),
        });
    }

    pub inline fn width(self: RRect) Scalar {
        return self.rect.width();
    }

    pub inline fn height(self: RRect) Scalar {
        return self.rect.height();
    }

    pub inline fn isEmpty(self: RRect) bool {
        return self.rect.isEmpty();
    }

    pub inline fn getRadii(self: RRect, corner: Corner) Vector {
        return self.radii[@backingInt(corner)];
    }

    pub fn isRect(self: RRect) bool {
        if (self.isEmpty()) return false;
        for (self.radii) |r| {
            if (r.x > 0 and r.y > 0) return false;
        }
        return true;
    }

    pub fn isSimple(self: RRect) bool {
        if (self.isEmpty()) return false;
        const first = self.radii[0];
        if (first.x <= 0 or first.y <= 0) return false;
        for (self.radii[1..]) |r| {
            if (!r.eql(first)) return false;
        }
        return true;
    }

    pub fn offset(self: RRect, dx: Scalar, dy: Scalar) RRect {
        return .{ .rect = self.rect.offset(dx, dy), .radii = self.radii };
    }

    pub fn inset(self: RRect, dx: Scalar, dy: Scalar) RRect {
        const r = self.rect.inset(dx, dy);
        if (r.isEmpty()) return empty;
        var out_radii = self.radii;
        for (&out_radii) |*rad| {
            if (rad.x > 0) rad.x = @max(@as(Scalar, 0), rad.x - dx);
            if (rad.y > 0) rad.y = @max(@as(Scalar, 0), rad.y - dy);
        }
        return .{ .rect = r, .radii = out_radii };
    }

    pub fn outset(self: RRect, dx: Scalar, dy: Scalar) RRect {
        return self.inset(-dx, -dy);
    }

    pub fn eql(self: RRect, other: RRect) bool {
        if (!self.rect.eql(other.rect)) return false;
        for (self.radii, other.radii) |a, b| {
            if (!a.eql(b)) return false;
        }
        return true;
    }
};
