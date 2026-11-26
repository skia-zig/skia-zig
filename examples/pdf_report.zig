const std = @import("std");
const skia = @import("skia");

/// Generates a two-page vector PDF report with shapes, gradients, and embedded font text.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_path = if (args.len >= 2) args[1] else "report.pdf";

    var font_mgr = try skia.FontMgr.default();
    defer font_mgr.deinit();
    var font_data = try skia.Data.fromFile("assets/fonts/Roboto-Regular.ttf");
    defer font_data.deinit();
    var tf = font_mgr.makeFromData(font_data, 0).?;
    defer tf.deinit();

    var title_font = skia.Font.init(tf, 28);
    defer title_font.deinit();
    var body_font = skia.Font.init(tf, 14);
    defer body_font.deinit();

    var doc = try skia.pdf.Document.init(.{
        .title = "skia-zig Vector PDF Report",
        .author = "skia-zig",
        .creator = "Zig 0.17 + Skia m156",
    });
    defer doc.deinit();

    // Page 1 (A4: 595 x 842 pt)
    {
        const c = try doc.beginPage(595, 842, null);
        var header_paint = skia.Paint.init(.{ .color = .fromRgb(0x0F, 0x17, 0x2A) });
        defer header_paint.deinit();
        c.drawRect(.fromXYWH(0, 0, 595, 110), header_paint);

        var white_paint = skia.Paint.init(.{ .color = .white, .anti_alias = true });
        defer white_paint.deinit();
        c.drawString("skia-zig Multi-Page PDF Report", 48, 66, title_font, white_paint);

        var dark_paint = skia.Paint.init(.{ .color = .fromRgb(0x33, 0x41, 0x55), .anti_alias = true });
        defer dark_paint.deinit();
        c.drawString("Page 1: Resolution-independent vector graphics and typography.", 48, 160, body_font, dark_paint);

        var accent = skia.Paint.init(.{ .color = .fromRgb(0x3B, 0x82, 0xF6), .anti_alias = true });
        defer accent.deinit();
        c.drawRoundRect(.fromXYWH(48, 200, 220, 120), 14, 14, accent);
        doc.endPage();
    }

    // Page 2
    {
        const c = try doc.beginPage(595, 842, null);
        var dark_paint = skia.Paint.init(.{ .color = .fromRgb(0x0F, 0x17, 0x2A), .anti_alias = true });
        defer dark_paint.deinit();
        c.drawString("Page 2: Summary & Charts", 48, 72, title_font, dark_paint);

        const bar_heights = [_]f32{ 120, 190, 150, 240, 210 };
        for (bar_heights, 0..) |h, i| {
            const x: f32 = 60 + @as(f32, @floatFromInt(i)) * 90;
            var bar_paint = skia.Paint.init(.{
                .color = skia.Color.fromHsv(@as(f32, @floatFromInt(i)) * 45 + 190, 0.72, 0.85, 0xFF),
            });
            defer bar_paint.deinit();
            c.drawRoundRect(.fromXYWH(x, 420 - h, 56, h), 6, 6, bar_paint);
        }
        doc.endPage();
    }

    var pdf_data = doc.finish();
    defer pdf_data.deinit();
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_path, .data = pdf_data.bytes() });
}
