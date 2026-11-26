const std = @import("std");
const math = @import("math");

test "Point and IPoint operations" {
    const p1 = math.Point.init(3, 4);
    try std.testing.expectApproxEqAbs(@as(f32, 5.0), p1.length(), 1e-6);
    try std.testing.expectApproxEqAbs(@as(f32, 25.0), p1.lengthSq(), 1e-6);

    const n = p1.normalize().?;
    try std.testing.expectApproxEqAbs(@as(f32, 0.6), n.x, 1e-6);
    try std.testing.expectApproxEqAbs(@as(f32, 0.8), n.y, 1e-6);
    try std.testing.expect(math.Point.zero.normalize() == null);

    const p2 = math.Point.init(1, 2);
    try std.testing.expect(p1.add(p2).eql(math.Point.init(4, 6)));
    try std.testing.expect(p1.sub(p2).eql(math.Point.init(2, 2)));
    try std.testing.expectEqual(@as(f32, 11.0), p1.dot(p2));
    try std.testing.expectEqual(@as(f32, 2.0), p1.cross(p2));

    const ip = math.IPoint.init(10, -4);
    try std.testing.expect(ip.neg().eql(math.IPoint.init(-10, 4)));
    try std.testing.expect(ip.toPoint().eql(math.Point.init(10, -4)));
}

test "Rect, IRect, and RRect operations" {
    const r = math.Rect.fromXYWH(10, 20, 100, 50);
    try std.testing.expectEqual(@as(f32, 100), r.width());
    try std.testing.expectEqual(@as(f32, 50), r.height());
    try std.testing.expect(r.center().eql(math.Point.init(60, 45)));
    try std.testing.expect(r.contains(10, 20));
    try std.testing.expect(!r.contains(110, 70));

    const inter = r.intersect(math.Rect.fromXYWH(50, 30, 100, 100)).?;
    try std.testing.expect(inter.eql(math.Rect.fromLTRB(50, 30, 110, 70)));
    try std.testing.expect(r.intersect(math.Rect.fromXYWH(500, 500, 10, 10)) == null);

    const rr = math.RRect.fromRectXY(r, 12, 12);
    try std.testing.expect(rr.isSimple());
    try std.testing.expect(!rr.isRect());
    const inset_rr = rr.inset(4, 4);
    try std.testing.expect(inset_rr.getRadii(.upper_left).eql(math.Vector.init(8, 8)));

    // ABI layout expectations
    comptime {
        std.debug.assert(@sizeOf(math.Point) == 8);
        std.debug.assert(@sizeOf(math.IPoint) == 8);
        std.debug.assert(@sizeOf(math.Point3) == 12);
        std.debug.assert(@sizeOf(math.Size) == 8);
        std.debug.assert(@sizeOf(math.ISize) == 8);
        std.debug.assert(@sizeOf(math.Rect) == 16);
        std.debug.assert(@sizeOf(math.IRect) == 16);
        std.debug.assert(@sizeOf(math.RRect) == 48);
        std.debug.assert(@sizeOf(math.Matrix) == 36);
        std.debug.assert(@sizeOf(math.M44) == 64);
        std.debug.assert(@sizeOf(math.RSXform) == 16);
    }
}

test "Matrix and M44 transforms and inverse" {
    const t = math.Matrix.translate(10, 20);
    const s = math.Matrix.scale(2, 3);
    const combined = math.Matrix.concat(t, s);
    const mapped = combined.mapPoint(math.Point.init(5, 4));
    try std.testing.expect(mapped.nearlyEql(math.Point.init(20, 32), 1e-5));

    const inv = combined.invert().?;
    const roundtrip = inv.mapPoint(mapped);
    try std.testing.expect(roundtrip.nearlyEql(math.Point.init(5, 4), 1e-5));

    const rot90 = math.Matrix.rotateDegrees(90);
    const rp = rot90.mapPoint(math.Point.init(1, 0));
    try std.testing.expect(rp.nearlyEql(math.Point.init(0, 1), 1e-5));

    const m44 = math.M44.fromMatrix(combined);
    try std.testing.expect(m44.toMatrix().eql(combined));
}
