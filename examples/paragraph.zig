const std = @import("std");
const skia = @import("skia");

/// Demonstrates rich multi-line Paragraph layout with mixed styles, word wrapping, and decoration.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_path = if (args.len >= 2) args[1] else "paragraph.png";

    var font_mgr = try skia.FontMgr.default();
    defer font_mgr.deinit();
    var font_data = try skia.Data.fromFile("assets/fonts/Roboto-Regular.ttf");
    defer font_data.deinit();
    var tf = font_mgr.makeFromData(font_data, 0).?;
    defer tf.deinit();

    var provider = skia.paragraph.TypefaceFontProvider.init();
    defer provider.deinit();
    provider.registerTypeface(tf, "Roboto");

    var fc = skia.paragraph.FontCollection.init();
    defer fc.deinit();
    fc.setAssetFontMgr(provider);
    fc.setDefaultFontMgr(font_mgr);

    const families = [_][*:0]const u8{"Roboto"};
    var base_ts = skia.paragraph.TextStyle.init(.{
        .color = .fromRgb(0x1E, 0x29, 0x3B),
        .font_size = 22,
        .font_families = &families,
        .height = 1.45,
        .height_override = true,
    });
    defer base_ts.deinit();

    var accent_ts = skia.paragraph.TextStyle.init(.{
        .color = .fromRgb(0x25, 0x63, 0xEB),
        .font_size = 24,
        .font_families = &families,
    });
    defer accent_ts.deinit();
    accent_ts.setDecoration(skia.paragraph.TextDecoration.underline, .fromRgb(0x25, 0x63, 0xEB), .solid, 1.5);

    var ps = skia.paragraph.ParagraphStyle.init(.{
        .text_align = .left,
        .text_style = base_ts,
    });
    defer ps.deinit();

    var pb = try skia.paragraph.ParagraphBuilder.init(ps, fc);
    defer pb.deinit();
    pb.pushStyle(base_ts);
    pb.addText("skia-zig integrates ");
    pb.pushStyle(accent_ts);
    pb.addText("SkParagraph + HarfBuzz + ICU");
    pb.pop();
    pb.addText(" directly in Zig 0.17 for automatic multi-line layout, mixed spans, and rich typography.");
    pb.pop();

    var para = try pb.build();
    defer para.deinit();
    para.layout(520);

    var surface = try skia.Surface.makeRasterN32Premul(600, 260);
    defer surface.deinit();
    const canvas = surface.canvas();
    canvas.clear(.fromRgb(0xF8, 0xFA, 0xFC));
    para.paint(canvas, 40, 40);

    var snap = try surface.makeImageSnapshot();
    defer snap.deinit();
    var png = try snap.encodePng(null, 6);
    defer png.deinit();
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_path, .data = png.bytes() });
}
