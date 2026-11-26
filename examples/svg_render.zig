const std = @import("std");
const skia = @import("skia");

/// Generates SVG XML via SkSVGCanvas, parses it back with SkSVGDOM, and rasterizes to PNG.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_png = if (args.len >= 2) args[1] else "svg_render.png";

    // 1. Export vector drawing to SVG XML
    var svg_canvas = try skia.svg.SvgCanvas.init(.fromWH(320, 240), skia.svg.CanvasFlags.none);
    defer svg_canvas.deinit();
    {
        const c = svg_canvas.canvas();
        var bg = skia.Paint.init(.{ .color = .fromRgb(0xF1, 0xF5, 0xF9) });
        defer bg.deinit();
        c.drawRect(.fromWH(320, 240), bg);

        var circle = skia.Paint.init(.{ .color = .fromRgb(0x10, 0xB9, 0x81), .anti_alias = true });
        defer circle.deinit();
        c.drawCircle(110, 120, 70, circle);

        var box = skia.Paint.init(.{ .color = .fromArgb(0xC0, 0x63, 0x66, 0xF1), .anti_alias = true });
        defer box.deinit();
        c.drawRoundRect(.fromXYWH(130, 60, 140, 120), 20, 20, box);
    }
    var svg_data = svg_canvas.finish();
    defer svg_data.deinit();

    // 2. Parse SVG XML with SkSVGDOM and render to PNG
    var dom = try skia.svg.SvgDom.fromBytes(svg_data.bytes(), null);
    defer dom.deinit();
    dom.setContainerSize(320, 240);

    var surface = try skia.Surface.makeRasterN32Premul(320, 240);
    defer surface.deinit();
    surface.canvas().clear(.white);
    dom.render(surface.canvas());

    var snap = try surface.makeImageSnapshot();
    defer snap.deinit();
    var png = try snap.encodePng(null, 6);
    defer png.deinit();
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_png, .data = png.bytes() });
}
