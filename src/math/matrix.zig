const std = @import("std");
const math = std.math;
const pt = @import("point.zig");
const rc = @import("rect.zig");

const Scalar = pt.Scalar;
const Point = pt.Point;
const Vector = pt.Vector;
const Point3 = pt.Point3;
const Rect = rc.Rect;

pub const ScaleToFit = enum(c_int) {
    fill = 0,
    start = 1,
    center = 2,
    end = 3,
};

/// 3x3 row-major transformation matrix, ABI-compatible with `SkMatrix::get9` / `set9`:
/// `[scaleX, skewX, transX, skewY, scaleY, transY, persp0, persp1, persp2]`.
pub const Matrix = extern struct {
    mat: [9]Scalar = .{
        1, 0, 0,
        0, 1, 0,
        0, 0, 1,
    },

    pub const scale_x = 0;
    pub const skew_x = 1;
    pub const trans_x = 2;
    pub const skew_y = 3;
    pub const scale_y = 4;
    pub const trans_y = 5;
    pub const persp_0 = 6;
    pub const persp_1 = 7;
    pub const persp_2 = 8;

    pub const identity: Matrix = .{};

    pub inline fn makeAll(
        sx: Scalar,
        kx: Scalar,
        tx: Scalar,
        ky: Scalar,
        sy: Scalar,
        ty: Scalar,
        p0: Scalar,
        p1: Scalar,
        p2: Scalar,
    ) Matrix {
        return .{ .mat = .{ sx, kx, tx, ky, sy, ty, p0, p1, p2 } };
    }

    pub inline fn translate(dx: Scalar, dy: Scalar) Matrix {
        return makeAll(1, 0, dx, 0, 1, dy, 0, 0, 1);
    }

    pub inline fn scale(sx: Scalar, sy: Scalar) Matrix {
        return makeAll(sx, 0, 0, 0, sy, 0, 0, 0, 1);
    }

    pub inline fn scaleAt(sx: Scalar, sy: Scalar, px: Scalar, py: Scalar) Matrix {
        return makeAll(sx, 0, px - sx * px, 0, sy, py - sy * py, 0, 0, 1);
    }

    pub fn rotateDegrees(degrees: Scalar) Matrix {
        const rad = pt.degreesToRadians(degrees);
        var s = @sin(rad);
        var c = @cos(rad);
        if (@abs(s) <= pt.scalar_sin_cos_nearly_zero) s = 0;
        if (@abs(c) <= pt.scalar_sin_cos_nearly_zero) c = 0;
        return makeAll(c, -s, 0, s, c, 0, 0, 0, 1);
    }

    pub fn rotateDegreesAt(degrees: Scalar, px: Scalar, py: Scalar) Matrix {
        const rad = pt.degreesToRadians(degrees);
        var s = @sin(rad);
        var c = @cos(rad);
        if (@abs(s) <= pt.scalar_sin_cos_nearly_zero) s = 0;
        if (@abs(c) <= pt.scalar_sin_cos_nearly_zero) c = 0;
        const one_minus_c = 1.0 - c;
        return makeAll(
            c,
            -s,
            s * py + one_minus_c * px,
            s,
            c,
            -s * px + one_minus_c * py,
            0,
            0,
            1,
        );
    }

    pub inline fn skew(kx: Scalar, ky: Scalar) Matrix {
        return makeAll(1, kx, 0, ky, 1, 0, 0, 0, 1);
    }

    pub fn setRectToRect(src: Rect, dst: Rect, stf: ScaleToFit) ?Matrix {
        if (src.isEmpty()) return null;
        if (dst.isEmpty()) return scale(0, 0);
        var sx = dst.width() / src.width();
        var sy = dst.height() / src.height();
        var x_larger = false;
        if (stf != .fill) {
            if (sx > sy) {
                x_larger = true;
                sx = sy;
            } else {
                sy = sx;
            }
        }
        var tx = dst.left - src.left * sx;
        var ty = dst.top - src.top * sy;
        if (stf == .center or stf == .end) {
            var diff: Scalar = if (x_larger)
                dst.width() - src.width() * sy
            else
                dst.height() - src.height() * sy;
            if (stf == .center) diff *= 0.5;
            if (x_larger) tx += diff else ty += diff;
        }
        return makeAll(sx, 0, tx, 0, sy, ty, 0, 0, 1);
    }

    /// Matrix multiplication `a * b` (matches `SkMatrix::Concat(a, b)`).
    pub fn concat(a: Matrix, b: Matrix) Matrix {
        var r: Matrix = undefined;
        inline for (0..3) |row| {
            inline for (0..3) |col| {
                r.mat[row * 3 + col] =
                    a.mat[row * 3 + 0] * b.mat[0 * 3 + col] +
                    a.mat[row * 3 + 1] * b.mat[1 * 3 + col] +
                    a.mat[row * 3 + 2] * b.mat[2 * 3 + col];
            }
        }
        return r;
    }

    pub inline fn preConcat(self: Matrix, other: Matrix) Matrix {
        return concat(self, other);
    }

    pub inline fn postConcat(self: Matrix, other: Matrix) Matrix {
        return concat(other, self);
    }

    pub inline fn preTranslate(self: Matrix, dx: Scalar, dy: Scalar) Matrix {
        return concat(self, translate(dx, dy));
    }

    pub inline fn postTranslate(self: Matrix, dx: Scalar, dy: Scalar) Matrix {
        return concat(translate(dx, dy), self);
    }

    pub inline fn preScale(self: Matrix, sx: Scalar, sy: Scalar) Matrix {
        return concat(self, scale(sx, sy));
    }

    pub inline fn postScale(self: Matrix, sx: Scalar, sy: Scalar) Matrix {
        return concat(scale(sx, sy), self);
    }

    pub inline fn preRotateDegrees(self: Matrix, degrees: Scalar) Matrix {
        return concat(self, rotateDegrees(degrees));
    }

    pub inline fn postRotateDegrees(self: Matrix, degrees: Scalar) Matrix {
        return concat(rotateDegrees(degrees), self);
    }

    pub inline fn isIdentity(self: Matrix) bool {
        return self.eql(identity);
    }

    pub inline fn hasPerspective(self: Matrix) bool {
        return self.mat[persp_0] != 0 or self.mat[persp_1] != 0 or self.mat[persp_2] != 1;
    }

    pub inline fn isTranslate(self: Matrix) bool {
        return !self.hasPerspective() and
            self.mat[scale_x] == 1 and self.mat[scale_y] == 1 and
            self.mat[skew_x] == 0 and self.mat[skew_y] == 0;
    }

    pub inline fn isScaleTranslate(self: Matrix) bool {
        return !self.hasPerspective() and self.mat[skew_x] == 0 and self.mat[skew_y] == 0;
    }

    pub fn invert(self: Matrix) ?Matrix {
        const m = self.mat;
        const c00: f64 = @as(f64, m[4]) * @as(f64, m[8]) - @as(f64, m[5]) * @as(f64, m[7]);
        const c01: f64 = @as(f64, m[2]) * @as(f64, m[7]) - @as(f64, m[1]) * @as(f64, m[8]);
        const c02: f64 = @as(f64, m[1]) * @as(f64, m[5]) - @as(f64, m[2]) * @as(f64, m[4]);

        const det: f64 = @as(f64, m[0]) * c00 + @as(f64, m[3]) * c01 + @as(f64, m[6]) * c02;
        if (@abs(det) <= 1e-12 or !math.isFinite(det)) return null;
        const inv_det = 1.0 / det;

        const c10: f64 = @as(f64, m[5]) * @as(f64, m[6]) - @as(f64, m[3]) * @as(f64, m[8]);
        const c11: f64 = @as(f64, m[0]) * @as(f64, m[8]) - @as(f64, m[2]) * @as(f64, m[6]);
        const c12: f64 = @as(f64, m[2]) * @as(f64, m[3]) - @as(f64, m[0]) * @as(f64, m[5]);

        const c20: f64 = @as(f64, m[3]) * @as(f64, m[7]) - @as(f64, m[4]) * @as(f64, m[6]);
        const c21: f64 = @as(f64, m[1]) * @as(f64, m[6]) - @as(f64, m[0]) * @as(f64, m[7]);
        const c22: f64 = @as(f64, m[0]) * @as(f64, m[4]) - @as(f64, m[1]) * @as(f64, m[3]);

        return makeAll(
            @floatCast(c00 * inv_det),
            @floatCast(c01 * inv_det),
            @floatCast(c02 * inv_det),
            @floatCast(c10 * inv_det),
            @floatCast(c11 * inv_det),
            @floatCast(c12 * inv_det),
            @floatCast(c20 * inv_det),
            @floatCast(c21 * inv_det),
            @floatCast(c22 * inv_det),
        );
    }

    pub fn mapPoint(self: Matrix, p: Point) Point {
        const m = self.mat;
        const x = m[0] * p.x + m[1] * p.y + m[2];
        const y = m[3] * p.x + m[4] * p.y + m[5];
        if (!self.hasPerspective()) return .{ .x = x, .y = y };
        const w = m[6] * p.x + m[7] * p.y + m[8];
        if (w == 0) return .{ .x = 0, .y = 0 };
        const inv_w = 1.0 / w;
        return .{ .x = x * inv_w, .y = y * inv_w };
    }

    pub fn mapPoints(self: Matrix, dst: []Point, src: []const Point) void {
        std.debug.assert(dst.len == src.len);
        for (dst, src) |*d, s| {
            d.* = self.mapPoint(s);
        }
    }

    pub fn mapVector(self: Matrix, v: Vector) Vector {
        const m = self.mat;
        return .{
            .x = m[0] * v.x + m[1] * v.y,
            .y = m[3] * v.x + m[4] * v.y,
        };
    }

    pub fn mapRect(self: Matrix, r: Rect) Rect {
        var quad = r.toQuad();
        for (&quad) |*q| q.* = self.mapPoint(q.*);
        return Rect.fromBounds(&quad);
    }

    pub fn mapRadius(self: Matrix, radius: Scalar) Scalar {
        const v1 = self.mapVector(.{ .x = radius, .y = 0 });
        const v2 = self.mapVector(.{ .x = 0, .y = radius });
        return @sqrt(v1.length() * v2.length());
    }

    pub fn eql(self: Matrix, other: Matrix) bool {
        for (self.mat, other.mat) |a, b| {
            if (a != b) return false;
        }
        return true;
    }
};

/// 4x4 column-major matrix, ABI-compatible with `SkM44` (`getColMajor`/`ColMajor`).
pub const M44 = extern struct {
    col: [16]Scalar = .{
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 1,
    },

    pub const identity: M44 = .{};

    pub fn translate(x: Scalar, y: Scalar, z: Scalar) M44 {
        var m = identity;
        m.col[12] = x;
        m.col[13] = y;
        m.col[14] = z;
        return m;
    }

    pub fn scale(x: Scalar, y: Scalar, z: Scalar) M44 {
        var m = identity;
        m.col[0] = x;
        m.col[5] = y;
        m.col[10] = z;
        return m;
    }

    pub fn rotate(axis: Point3, radians: Scalar) M44 {
        const len = axis.length();
        if (len <= pt.scalar_nearly_zero) return identity;
        const x = axis.x / len;
        const y = axis.y / len;
        const z = axis.z / len;
        const c = @cos(radians);
        const s = @sin(radians);
        const t = 1.0 - c;
        return .{ .col = .{
            t * x * x + c,     t * x * y + s * z, t * x * z - s * y, 0,
            t * x * y - s * z, t * y * y + c,     t * y * z + s * x, 0,
            t * x * z + s * y, t * y * z - s * x, t * z * z + c,     0,
            0,                 0,                 0,                 1,
        } };
    }

    pub fn perspective(near: Scalar, far: Scalar, angle_radians: Scalar) M44 {
        const denom_inv = 1.0 / (far - near);
        const half_angle = angle_radians * 0.5;
        const cot = @cos(half_angle) / @sin(half_angle);
        return .{ .col = .{
            cot, 0,   0,                            0,
            0,   cot, 0,                            0,
            0,   0,   (far + near) * denom_inv,     -1,
            0,   0,   2.0 * far * near * denom_inv, 0,
        } };
    }

    pub fn concat(a: M44, b: M44) M44 {
        var r: M44 = undefined;
        inline for (0..4) |c| {
            inline for (0..4) |row| {
                r.col[c * 4 + row] =
                    a.col[0 * 4 + row] * b.col[c * 4 + 0] +
                    a.col[1 * 4 + row] * b.col[c * 4 + 1] +
                    a.col[2 * 4 + row] * b.col[c * 4 + 2] +
                    a.col[3 * 4 + row] * b.col[c * 4 + 3];
            }
        }
        return r;
    }

    pub fn fromMatrix(m: Matrix) M44 {
        return .{ .col = .{
            m.mat[0], m.mat[3], 0, m.mat[6],
            m.mat[1], m.mat[4], 0, m.mat[7],
            0,        0,        1, 0,
            m.mat[2], m.mat[5], 0, m.mat[8],
        } };
    }

    pub fn toMatrix(self: M44) Matrix {
        return Matrix.makeAll(
            self.col[0],
            self.col[4],
            self.col[12],
            self.col[1],
            self.col[5],
            self.col[13],
            self.col[3],
            self.col[7],
            self.col[15],
        );
    }

    pub fn eql(self: M44, other: M44) bool {
        for (self.col, other.col) |a, b| {
            if (a != b) return false;
        }
        return true;
    }
};
