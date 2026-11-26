const std = @import("std");
const math = std.math;

pub const Scalar = f32;

pub const scalar_one: Scalar = 1.0;
pub const scalar_half: Scalar = 0.5;
pub const scalar_sqrt2: Scalar = 1.41421356;
pub const scalar_pi: Scalar = 3.14159265;
pub const scalar_tan_pi_over_8: Scalar = 0.414213562;
pub const scalar_root2_over_2: Scalar = 0.707106781;
pub const scalar_nearly_zero: Scalar = 1.0 / @as(Scalar, 1 << 12);
pub const scalar_sin_cos_nearly_zero: Scalar = 1.0 / @as(Scalar, 1 << 16);

pub inline fn scalarIsFinite(x: Scalar) bool {
    return math.isFinite(x);
}

pub inline fn scalarNearlyZero(x: Scalar, tolerance: Scalar) bool {
    return @abs(x) <= tolerance;
}

pub inline fn scalarNearlyEqual(a: Scalar, b: Scalar, tolerance: Scalar) bool {
    return @abs(a - b) <= tolerance;
}

pub inline fn scalarInterp(a: Scalar, b: Scalar, t: Scalar) Scalar {
    return a + (b - a) * t;
}

pub inline fn degreesToRadians(deg: Scalar) Scalar {
    return deg * (scalar_pi / 180.0);
}

pub inline fn radiansToDegrees(rad: Scalar) Scalar {
    return rad * (180.0 / scalar_pi);
}

/// 2D integer point, ABI-compatible with `SkIPoint`.
pub const IPoint = extern struct {
    x: i32 = 0,
    y: i32 = 0,

    pub const zero: IPoint = .{ .x = 0, .y = 0 };

    pub inline fn init(x: i32, y: i32) IPoint {
        return .{ .x = x, .y = y };
    }

    pub inline fn isZero(self: IPoint) bool {
        return (self.x | self.y) == 0;
    }

    pub inline fn add(self: IPoint, other: IPoint) IPoint {
        return .{ .x = self.x +| other.x, .y = self.y +| other.y };
    }

    pub inline fn sub(self: IPoint, other: IPoint) IPoint {
        return .{ .x = self.x -| other.x, .y = self.y -| other.y };
    }

    pub inline fn neg(self: IPoint) IPoint {
        return .{ .x = -self.x, .y = -self.y };
    }

    pub inline fn eql(self: IPoint, other: IPoint) bool {
        return self.x == other.x and self.y == other.y;
    }

    pub inline fn toPoint(self: IPoint) Point {
        return .{ .x = @floatFromInt(self.x), .y = @floatFromInt(self.y) };
    }
};

pub const IVector = IPoint;

/// 2D floating-point coordinate or vector, ABI-compatible with `SkPoint` / `SkVector`.
pub const Point = extern struct {
    x: Scalar = 0,
    y: Scalar = 0,

    pub const zero: Point = .{ .x = 0, .y = 0 };

    pub inline fn init(x: Scalar, y: Scalar) Point {
        return .{ .x = x, .y = y };
    }

    pub inline fn isZero(self: Point) bool {
        return self.x == 0 and self.y == 0;
    }

    pub inline fn isFinite(self: Point) bool {
        return math.isFinite(self.x) and math.isFinite(self.y);
    }

    pub inline fn add(self: Point, other: Point) Point {
        return .{ .x = self.x + other.x, .y = self.y + other.y };
    }

    pub inline fn sub(self: Point, other: Point) Point {
        return .{ .x = self.x - other.x, .y = self.y - other.y };
    }

    pub inline fn neg(self: Point) Point {
        return .{ .x = -self.x, .y = -self.y };
    }

    pub inline fn scale(self: Point, factor: Scalar) Point {
        return .{ .x = self.x * factor, .y = self.y * factor };
    }

    pub inline fn lengthSq(self: Point) Scalar {
        return self.x * self.x + self.y * self.y;
    }

    pub inline fn length(self: Point) Scalar {
        return math.hypot(self.x, self.y);
    }

    pub inline fn distance(self: Point, other: Point) Scalar {
        return self.sub(other).length();
    }

    pub inline fn dot(self: Point, other: Point) Scalar {
        return self.x * other.x + self.y * other.y;
    }

    pub inline fn cross(self: Point, other: Point) Scalar {
        return self.x * other.y - self.y * other.x;
    }

    pub fn normalize(self: Point) ?Point {
        const len = self.length();
        if (len <= scalar_nearly_zero or !math.isFinite(len)) return null;
        return .{ .x = self.x / len, .y = self.y / len };
    }

    pub inline fn lerp(self: Point, other: Point, t: Scalar) Point {
        return .{
            .x = scalarInterp(self.x, other.x, t),
            .y = scalarInterp(self.y, other.y, t),
        };
    }

    pub inline fn eql(self: Point, other: Point) bool {
        return self.x == other.x and self.y == other.y;
    }

    pub inline fn nearlyEql(self: Point, other: Point, tolerance: Scalar) bool {
        return scalarNearlyEqual(self.x, other.x, tolerance) and
            scalarNearlyEqual(self.y, other.y, tolerance);
    }

    pub inline fn toIPoint(self: Point) IPoint {
        return .{ .x = @intFromFloat(@round(self.x)), .y = @intFromFloat(@round(self.y)) };
    }
};

pub const Vector = Point;

/// 3D floating-point coordinate or vector, ABI-compatible with `SkPoint3`.
pub const Point3 = extern struct {
    x: Scalar = 0,
    y: Scalar = 0,
    z: Scalar = 0,

    pub const zero: Point3 = .{ .x = 0, .y = 0, .z = 0 };

    pub inline fn init(x: Scalar, y: Scalar, z: Scalar) Point3 {
        return .{ .x = x, .y = y, .z = z };
    }

    pub inline fn add(self: Point3, other: Point3) Point3 {
        return .{ .x = self.x + other.x, .y = self.y + other.y, .z = self.z + other.z };
    }

    pub inline fn sub(self: Point3, other: Point3) Point3 {
        return .{ .x = self.x - other.x, .y = self.y - other.y, .z = self.z - other.z };
    }

    pub inline fn scale(self: Point3, factor: Scalar) Point3 {
        return .{ .x = self.x * factor, .y = self.y * factor, .z = self.z * factor };
    }

    pub inline fn length(self: Point3) Scalar {
        return @sqrt(self.x * self.x + self.y * self.y + self.z * self.z);
    }

    pub inline fn dot(self: Point3, other: Point3) Scalar {
        return self.x * other.x + self.y * other.y + self.z * other.z;
    }

    pub inline fn cross(self: Point3, other: Point3) Point3 {
        return .{
            .x = self.y * other.z - self.z * other.y,
            .y = self.z * other.x - self.x * other.z,
            .z = self.x * other.y - self.y * other.x,
        };
    }

    pub inline fn isFinite(self: Point3) bool {
        return math.isFinite(self.x) and math.isFinite(self.y) and math.isFinite(self.z);
    }

    pub inline fn eql(self: Point3, other: Point3) bool {
        return self.x == other.x and self.y == other.y and self.z == other.z;
    }
};

pub const Vector3 = Point3;

/// Integer 2D size, ABI-compatible with `SkISize`.
pub const ISize = extern struct {
    width: i32 = 0,
    height: i32 = 0,

    pub const empty: ISize = .{ .width = 0, .height = 0 };

    pub inline fn init(width: i32, height: i32) ISize {
        return .{ .width = width, .height = height };
    }

    pub inline fn isZero(self: ISize) bool {
        return self.width == 0 and self.height == 0;
    }

    pub inline fn isEmpty(self: ISize) bool {
        return self.width <= 0 or self.height <= 0;
    }

    pub inline fn eql(self: ISize, other: ISize) bool {
        return self.width == other.width and self.height == other.height;
    }

    pub inline fn toSize(self: ISize) Size {
        return .{ .width = @floatFromInt(self.width), .height = @floatFromInt(self.height) };
    }
};

/// Floating-point 2D size, ABI-compatible with `SkSize`.
pub const Size = extern struct {
    width: Scalar = 0,
    height: Scalar = 0,

    pub const empty: Size = .{ .width = 0, .height = 0 };

    pub inline fn init(width: Scalar, height: Scalar) Size {
        return .{ .width = width, .height = height };
    }

    pub inline fn isZero(self: Size) bool {
        return self.width == 0 and self.height == 0;
    }

    pub inline fn isEmpty(self: Size) bool {
        return self.width <= 0 or self.height <= 0;
    }

    pub inline fn isFinite(self: Size) bool {
        return math.isFinite(self.width) and math.isFinite(self.height);
    }

    pub inline fn eql(self: Size, other: Size) bool {
        return self.width == other.width and self.height == other.height;
    }

    pub inline fn toRound(self: Size) ISize {
        return .{
            .width = @intFromFloat(@round(self.width)),
            .height = @intFromFloat(@round(self.height)),
        };
    }

    pub inline fn toCeil(self: Size) ISize {
        return .{
            .width = @intFromFloat(@ceil(self.width)),
            .height = @intFromFloat(@ceil(self.height)),
        };
    }

    pub inline fn toFloor(self: Size) ISize {
        return .{
            .width = @intFromFloat(@floor(self.width)),
            .height = @intFromFloat(@floor(self.height)),
        };
    }
};

/// Compressed rotation + uniform scale + translation transform, ABI-compatible with `SkRSXform`.
pub const RSXform = extern struct {
    scos: Scalar = 1,
    ssin: Scalar = 0,
    tx: Scalar = 0,
    ty: Scalar = 0,

    pub inline fn init(scos: Scalar, ssin: Scalar, tx: Scalar, ty: Scalar) RSXform {
        return .{ .scos = scos, .ssin = ssin, .tx = tx, .ty = ty };
    }

    pub fn fromRadians(scale_val: Scalar, radians: Scalar, tx: Scalar, ty: Scalar, ax: Scalar, ay: Scalar) RSXform {
        const s = @sin(radians) * scale_val;
        const c = @cos(radians) * scale_val;
        return .{
            .scos = c,
            .ssin = s,
            .tx = tx + -c * ax + s * ay,
            .ty = ty + -s * ax - c * ay,
        };
    }

    pub inline fn rectStaysRect(self: RSXform) bool {
        return self.scos == 0 or self.ssin == 0;
    }
};
