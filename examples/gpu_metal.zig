const std = @import("std");
const skia = @import("skia");

/// Performs hardware-accelerated offscreen GPU rendering via Skia Metal Ganesh and encodes to PNG.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_path = if (args.len >= 2) args[1] else "gpu_metal.png";

    var ctx = try skia.gpu.DirectContext.makeMetalDefault();
    defer ctx.deinit();

    var surface = try ctx.makeRenderTarget(.makeRgba8888(512, 512, .premul), 4, .top_left, true);
    defer surface.deinit();
    const canvas = surface.canvas();

    canvas.clear(.fromRgb(0x09, 0x0D, 0x16));

    const colors = [_]skia.Color4f{
        .fromColor(.fromRgb(0x38, 0xBD, 0xF8)),
        .fromColor(.fromRgb(0x81, 0x8C, 0xF8)),
        .fromColor(.fromRgb(0xEC, 0x48, 0x99)),
    };
    var sweep = skia.Shader.makeSweepGradient(.init(256, 256), 0, 360, &colors, null, .clamp, null).?;
    defer sweep.deinit();

    var ring_paint = skia.Paint.init(.{
        .shader = sweep,
        .style = .stroke,
        .stroke_width = 36,
        .anti_alias = true,
    });
    defer ring_paint.deinit();
    canvas.drawCircle(256, 256, 160, ring_paint);

    ctx.flushAndSubmit(true);

    var snap = try surface.makeImageSnapshot();
    defer snap.deinit();
    var png = try snap.encodePng(ctx, 6);
    defer png.deinit();
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_path, .data = png.bytes() });
}
