const std = @import("std");
const skia = @import("skia");

/// Showcases Core 2D shapes, PathOps, Gradients, DropShadow ImageFilter, SkSL RuntimeEffect, and Text.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_path = if (args.len >= 2) args[1] else "showcase.png";

    var surface = try skia.Surface.makeRasterN32Premul(800, 500);
    defer surface.deinit();
    const canvas = surface.canvas();

    // 1. Background gradient
    const bg_colors = [_]skia.Color4f{
        .fromColor(.fromRgb(0x0F, 0x17, 0x2A)),
        .fromColor(.fromRgb(0x1E, 0x29, 0x3B)),
    };
    var bg_shader = skia.Shader.makeLinearGradient(.init(0, 0), .init(800, 500), &bg_colors, null, .clamp, null).?;
    defer bg_shader.deinit();
    var bg_paint = skia.Paint.init(.{ .shader = bg_shader });
    defer bg_paint.deinit();
    canvas.drawPaint(bg_paint);

    // 2. Card with drop shadow
    var shadow = skia.ImageFilter.makeDropShadow(0, 12, 18, 18, .fromArgb(0x90, 0, 0, 0), null, null).?;
    defer shadow.deinit();
    var card_paint = skia.Paint.init(.{
        .color = .fromRgb(0x1E, 0x29, 0x3B),
        .anti_alias = true,
        .image_filter = shadow,
    });
    defer card_paint.deinit();
    canvas.drawRoundRect(.fromXYWH(40, 40, 720, 420), 24, 24, card_paint);

    // 3. SkSL procedural shader circle
    const sksl =
        \\uniform float2 uCenter;
        \\uniform float uRadius;
        \\half4 main(float2 p) {
        \\    float d = length(p - uCenter) / uRadius;
        \\    float ring = 0.5 + 0.5 * sin(d * 18.0);
        \\    return half4(mix(float3(0.22, 0.74, 0.97), float3(0.95, 0.38, 0.65), ring), 1.0);
        \\}
    ;
    var compiled = skia.RuntimeEffect.makeForShader(sksl);
    defer compiled.deinit();
    const effect = switch (compiled) {
        .ok => |e| e,
        .err => return error.SkslFailed,
    };
    const uniforms = extern struct { cx: f32, cy: f32, r: f32 }{ .cx = 200, .cy = 260, .r = 110 };
    var sksl_shader = effect.makeShader(std.mem.asBytes(&uniforms), &.{}, null).?;
    defer sksl_shader.deinit();
    var sksl_paint = skia.Paint.init(.{ .shader = sksl_shader, .anti_alias = true });
    defer sksl_paint.deinit();
    canvas.drawCircle(200, 260, 110, sksl_paint);

    // 4. PathOps boolean difference (crescent)
    var b1 = skia.PathBuilder.init();
    defer b1.deinit();
    b1.addCircle(540, 260, 95, .cw);
    var p1 = b1.detach();
    defer p1.deinit();

    var b2 = skia.PathBuilder.init();
    defer b2.deinit();
    b2.addCircle(580, 235, 80, .cw);
    var p2 = b2.detach();
    defer p2.deinit();

    var crescent = p1.op(p2, .difference).?;
    defer crescent.deinit();

    const moon_colors = [_]skia.Color4f{
        .fromColor(.fromRgb(0xFB, 0xBF, 0x24)),
        .fromColor(.fromRgb(0xF9, 0x73, 0x16)),
    };
    var moon_shader = skia.Shader.makeLinearGradient(.init(445, 165), .init(635, 355), &moon_colors, null, .clamp, null).?;
    defer moon_shader.deinit();
    var moon_paint = skia.Paint.init(.{ .shader = moon_shader, .anti_alias = true });
    defer moon_paint.deinit();
    canvas.drawPath(crescent, moon_paint);

    // 5. Title text using embedded Roboto
    var font_mgr = try skia.FontMgr.default();
    defer font_mgr.deinit();
    var font_data = try skia.Data.fromFile("assets/fonts/Roboto-Regular.ttf");
    defer font_data.deinit();
    var tf = font_mgr.makeFromData(font_data, 0).?;
    defer tf.deinit();

    var font = skia.Font.init(tf, 34);
    defer font.deinit();
    font.setSubpixel(true);
    var text_paint = skia.Paint.init(.{ .color = .white, .anti_alias = true });
    defer text_paint.deinit();
    canvas.drawString("skia-zig · Zig 0.17 + Skia m156", 80, 108, font, text_paint);

    var snapshot = try surface.makeImageSnapshot();
    defer snapshot.deinit();
    var png = try snapshot.encodePng(null, 6);
    defer png.deinit();

    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_path, .data = png.bytes() });
}
