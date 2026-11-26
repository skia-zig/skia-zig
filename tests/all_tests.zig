const std = @import("std");
const skia = @import("skia");

test "ABI version and feature flags" {
    const ver = skia.abiVersion();
    try std.testing.expectEqual(@as(u32, 1), ver.major);

    const flags = skia.featureFlags();
    try std.testing.expect(flags.codecs);
    try std.testing.expect(flags.pdf);
    try std.testing.expect(flags.svg);
    try std.testing.expect(flags.paragraph);
    try std.testing.expect(flags.skottie);
}

test "Color packed struct ARGB layout and HSV conversion" {
    const col = skia.Color.fromArgb(0x80, 0x12, 0x34, 0x56);
    try std.testing.expectEqual(@as(u32, 0x80123456), col.toU32());
    try std.testing.expectEqual(@as(u8, 0x80), col.a);
    try std.testing.expectEqual(@as(u8, 0x12), col.r);
    try std.testing.expectEqual(@as(u8, 0x34), col.g);
    try std.testing.expectEqual(@as(u8, 0x56), col.b);

    const red_hsv = skia.Color.fromHsv(0, 1, 1, 0xFF);
    try std.testing.expect(red_hsv.eql(.red));
    try std.testing.expect(skia.Color4f.red.toColor().eql(.red));
}

test "Data, MemoryStream, and DynamicMemoryWStream roundtrip" {
    var ws = skia.DynamicMemoryWStream.init();
    defer ws.deinit();
    try std.testing.expect(ws.write("hello "));
    try std.testing.expect(ws.write("skia-zig"));
    try std.testing.expectEqual(@as(usize, 14), ws.bytesWritten());

    var data = ws.detachAsData();
    defer data.deinit();
    try std.testing.expectEqualStrings("hello skia-zig", data.bytes());

    var ms = try skia.MemoryStream.fromData(data);
    defer ms.deinit();
    var buf: [14]u8 = undefined;
    try std.testing.expectEqual(@as(usize, 14), ms.read(&buf));
    try std.testing.expectEqualStrings("hello skia-zig", &buf);
}

test "Core 2D raster rendering, Path, PathOps, PathMeasure, Region" {
    var surface = try skia.Surface.makeRasterN32Premul(128, 128);
    defer surface.deinit();
    const canvas = surface.canvas();
    canvas.clear(.white);

    // PathBuilder + PathOps union
    var b1 = skia.PathBuilder.init();
    defer b1.deinit();
    b1.addRect(.fromXYWH(10, 10, 50, 50), .cw);
    var p1 = b1.detach();
    defer p1.deinit();

    var b2 = skia.PathBuilder.init();
    defer b2.deinit();
    b2.addRect(.fromXYWH(40, 40, 50, 50), .cw);
    var p2 = b2.detach();
    defer p2.deinit();

    var merged = p1.op(p2, .@"union").?;
    defer merged.deinit();
    try std.testing.expect(merged.contains(20, 20));
    try std.testing.expect(merged.contains(80, 80));
    try std.testing.expect(!merged.contains(5, 5));

    // PathMeasure
    var pm = skia.PathMeasure.init(p1, false, 1.0);
    defer pm.deinit();
    try std.testing.expectApproxEqAbs(@as(f32, 200.0), pm.getLength(), 0.5);
    const pt = pm.getPosTan(25.0).?;
    try std.testing.expectApproxEqAbs(@as(f32, 35.0), pt.position.x, 0.5);

    // SVG path string roundtrip
    var svg_path = try skia.Path.fromSvgString("M 0 0 L 20 0 L 20 20 Z");
    defer svg_path.deinit();
    var svg_str = svg_path.toSvgString();
    defer svg_str.deinit();
    try std.testing.expect(svg_str.bytes().len > 0);

    // Region
    var reg = skia.Region.init();
    defer reg.deinit();
    _ = reg.setRect(.fromXYWH(0, 0, 64, 64));
    _ = reg.opRect(.fromXYWH(32, 32, 64, 64), .@"union");
    try std.testing.expect(reg.contains(10, 10));
    try std.testing.expect(reg.contains(80, 80));
    try std.testing.expect(!reg.contains(100, 100));

    // Draw merged path in red
    var paint = skia.Paint.init(.{ .color = .red, .anti_alias = false });
    defer paint.deinit();
    canvas.drawPath(merged, paint);

    // Verify rendered pixel at (20, 20) is red and (5, 5) is white
    var pixels: [128 * 128 * 4]u8 = undefined;
    const read_info = skia.ImageInfo.makeRgba8888(128, 128, .premul);
    try std.testing.expect(surface.readPixels(read_info, &pixels, 128 * 4, 0, 0));

    const idx_red = (20 * 128 + 20) * 4;
    try std.testing.expectEqualSlices(u8, &.{ 255, 0, 0, 255 }, pixels[idx_red .. idx_red + 4]);
    const idx_white = (5 * 128 + 5) * 4;
    try std.testing.expectEqualSlices(u8, &.{ 255, 255, 255, 255 }, pixels[idx_white .. idx_white + 4]);
}

test "Codecs roundtrip: PNG, JPEG, WebP encode & decode" {
    var surface = try skia.Surface.makeRasterN32Premul(64, 64);
    defer surface.deinit();
    const canvas = surface.canvas();
    canvas.clear(.fromRgb(40, 120, 220));

    var img = try surface.makeImageSnapshot();
    defer img.deinit();

    // PNG
    var png = try img.encodePng(null, 6);
    defer png.deinit();
    try std.testing.expect(std.mem.startsWith(u8, png.bytes(), "\x89PNG\r\n\x1a\n"));

    var png_codec = try skia.Codec.fromData(png);
    defer png_codec.deinit();
    try std.testing.expectEqual(skia.EncodedImageFormat.png, png_codec.getEncodedFormat());
    const pinfo = png_codec.getInfo();
    try std.testing.expectEqual(@as(i32, 64), pinfo.width);
    try std.testing.expectEqual(@as(i32, 64), pinfo.height);

    // Decode via Image.fromEncoded
    var decoded = try skia.Image.fromEncoded(png);
    defer decoded.deinit();
    try std.testing.expectEqual(@as(i32, 64), decoded.width());

    // JPEG
    var jpg = try img.encodeJpeg(null, 85);
    defer jpg.deinit();
    try std.testing.expect(jpg.bytes().len > 100);
    try std.testing.expectEqual(@as(u8, 0xFF), jpg.bytes()[0]);
    try std.testing.expectEqual(@as(u8, 0xD8), jpg.bytes()[1]);

    // WebP
    var webp = try img.encodeWebp(null, 90.0, true);
    defer webp.deinit();
    try std.testing.expect(std.mem.startsWith(u8, webp.bytes(), "RIFF"));
}

test "Effects, Gradients, SkSL RuntimeEffect, Picture, Vertices" {
    var surface = try skia.Surface.makeRasterN32Premul(128, 128);
    defer surface.deinit();
    const canvas = surface.canvas();
    canvas.clear(.black);

    // Linear gradient
    const grad_colors = [_]skia.Color4f{ .red, .blue };
    var grad = skia.Shader.makeLinearGradient(
        .init(0, 0),
        .init(128, 0),
        &grad_colors,
        null,
        .clamp,
        null,
    ).?;
    defer grad.deinit();

    // SkSL RuntimeEffect
    const sksl =
        \\uniform float4 uColor;
        \\half4 main(float2 coord) {
        \\    return half4(uColor);
        \\}
    ;
    var compiled = skia.RuntimeEffect.makeForShader(sksl);
    defer compiled.deinit();
    const effect = switch (compiled) {
        .ok => |e| e,
        .err => |err_data| {
            std.debug.print("SkSL error: {s}\n", .{err_data.bytes()});
            return error.SkslCompileFailed;
        },
    };
    const uniform_color = [_]f32{ 0.0, 1.0, 0.0, 1.0 };
    var sksl_shader = effect.makeShader(std.mem.sliceAsBytes(&uniform_color), &.{}, null).?;
    defer sksl_shader.deinit();

    // Record into Picture & replay
    var rec = skia.PictureRecorder.init();
    defer rec.deinit();
    const rec_canvas = rec.beginRecording(.fromWH(128, 128));
    var p = skia.Paint.init(.{ .shader = sksl_shader });
    defer p.deinit();
    rec_canvas.drawRect(.fromXYWH(16, 16, 64, 64), p);
    var pic = try rec.finishRecording();
    defer pic.deinit();

    canvas.drawPicture(pic, null, null);

    // Vertices
    const verts_pos = [_]skia.Point{ .init(90, 10), .init(120, 10), .init(105, 50) };
    const verts_col = [_]skia.Color{ .red, .green, .blue };
    var verts = try skia.Vertices.makeCopy(.triangles, &verts_pos, null, &verts_col, null);
    defer verts.deinit();
    var vp = skia.Paint.init(.{});
    defer vp.deinit();
    canvas.drawVertices(verts, .modulate, vp);

    var px: [4]u8 = undefined;
    try std.testing.expect(surface.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 32, 32));
    try std.testing.expectEqualSlices(u8, &.{ 0, 255, 0, 255 }, &px);
}

test "Text, Font, TextBlob, and SkParagraph multi-line layout" {
    var font_mgr = try skia.FontMgr.default();
    defer font_mgr.deinit();

    var font_data = try skia.Data.fromFile("assets/fonts/Roboto-Regular.ttf");
    defer font_data.deinit();

    var typeface = font_mgr.makeFromData(font_data, 0).?;
    defer typeface.deinit();
    try std.testing.expect(typeface.countGlyphs() > 100);

    var font = skia.Font.init(typeface, 24.0);
    defer font.deinit();
    const adv = font.measureText("Hello Skia", null, null);
    try std.testing.expect(adv > 50.0);

    var blob = skia.TextBlob.makeFromString("Hello Skia", font).?;
    defer blob.deinit();

    // Paragraph rich text layout
    var provider = skia.paragraph.TypefaceFontProvider.init();
    defer provider.deinit();
    provider.registerTypeface(typeface, "Roboto");

    var fc = skia.paragraph.FontCollection.init();
    defer fc.deinit();
    fc.setAssetFontMgr(provider);
    fc.setDefaultFontMgr(font_mgr);

    const families = [_][*:0]const u8{"Roboto"};
    var ts = skia.paragraph.TextStyle.init(.{
        .color = .black,
        .font_size = 20.0,
        .font_families = &families,
    });
    defer ts.deinit();

    var ps = skia.paragraph.ParagraphStyle.init(.{
        .text_align = .left,
        .text_style = ts,
    });
    defer ps.deinit();

    var pb = try skia.paragraph.ParagraphBuilder.init(ps, fc);
    defer pb.deinit();
    pb.pushStyle(ts);
    pb.addText("Skia Paragraph engine handles automatic multi-line word wrapping cleanly in Zig 0.17!");
    pb.pop();

    var para = try pb.build();
    defer para.deinit();
    para.layout(200.0);
    try std.testing.expect(para.lineCount() >= 2);
    try std.testing.expect(para.height() > 30.0);

    var surface = try skia.Surface.makeRasterN32Premul(240, 160);
    defer surface.deinit();
    const canvas = surface.canvas();
    canvas.clear(.white);
    para.paint(canvas, 10, 10);
}

test "PDF multi-page export, SVG DOM/Canvas, and Skottie animation" {
    // 1. PDF
    var doc = try skia.pdf.Document.init(.{
        .title = "skia-zig Test PDF",
        .author = "skia-zig",
    });
    defer doc.deinit();
    {
        const page1 = try doc.beginPage(595, 842, null);
        var paint = skia.Paint.init(.{ .color = .blue });
        defer paint.deinit();
        page1.drawCircle(200, 200, 80, paint);
        doc.endPage();
    }
    var pdf_data = doc.finish();
    defer pdf_data.deinit();
    try std.testing.expect(std.mem.startsWith(u8, pdf_data.bytes(), "%PDF-"));

    // 2. SVG Canvas -> XML -> SVG DOM -> Raster
    var svg_c = try skia.svg.SvgCanvas.init(.fromWH(100, 100), skia.svg.CanvasFlags.none);
    defer svg_c.deinit();
    {
        const c_svg = svg_c.canvas();
        var paint = skia.Paint.init(.{ .color = .fromRgb(0x2A, 0x9D, 0x8F) });
        defer paint.deinit();
        c_svg.drawCircle(50, 50, 40, paint);
    }
    var svg_xml = svg_c.finish();
    defer svg_xml.deinit();
    try std.testing.expect(std.mem.indexOf(u8, svg_xml.bytes(), "<svg") != null);

    var dom = try skia.svg.SvgDom.fromBytes(svg_xml.bytes(), null);
    defer dom.deinit();
    dom.setContainerSize(100, 100);

    var surf = try skia.Surface.makeRasterN32Premul(100, 100);
    defer surf.deinit();
    surf.canvas().clear(.white);
    dom.render(surf.canvas());

    var px: [4]u8 = undefined;
    try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 50, 50));
    try std.testing.expectEqual(@as(u8, 0x2A), px[0]);
    try std.testing.expectEqual(@as(u8, 0x9D), px[1]);
    try std.testing.expectEqual(@as(u8, 0x8F), px[2]);

    // 3. Skottie minimal valid Lottie JSON (red animated rectangle)
    const lottie_json =
        \\{
        \\  "v": "5.7.0", "fr": 30, "ip": 0, "op": 60, "w": 100, "h": 100,
        \\  "nm": "test", "ddd": 0, "assets": [],
        \\  "layers": [{
        \\    "ddd": 0, "ind": 1, "ty": 4, "nm": "box", "sr": 1,
        \\    "ks": { "o": {"a":0,"k":100}, "r": {"a":0,"k":0}, "p": {"a":0,"k":[50,50,0]}, "a": {"a":0,"k":[0,0,0]}, "s": {"a":0,"k":[100,100,100]} },
        \\    "ao": 0,
        \\    "shapes": [
        \\      { "ty": "rc", "d": 1, "s": {"a":0,"k":[60,60]}, "p": {"a":0,"k":[0,0]}, "r": {"a":0,"k":0}, "nm": "rect" },
        \\      { "ty": "fl", "c": {"a":0,"k":[1,0,0,1]}, "o": {"a":0,"k":100}, "r": 1, "nm": "fill" }
        \\    ],
        \\    "ip": 0, "op": 60, "st": 0
        \\  }]
        \\}
    ;
    var anim = try skia.skottie.Animation.fromBytes(lottie_json, null);
    defer anim.deinit();
    try std.testing.expectApproxEqAbs(@as(f64, 2.0), anim.duration(), 0.01);
    try std.testing.expectApproxEqAbs(@as(f64, 30.0), anim.fps(), 0.01);
    anim.seek(0.5);
    surf.canvas().clear(.white);
    anim.render(surf.canvas(), .fromWH(100, 100), skia.skottie.RenderFlags.none);

    try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 50, 50));
    try std.testing.expectEqualSlices(u8, &.{ 255, 0, 0, 255 }, &px);
}

test "Metal GPU offscreen rendering and readback" {
    if (!skia.gpu.hasMetal()) return error.SkipZigTest;

    var ctx = try skia.gpu.DirectContext.makeMetalDefault();
    defer ctx.deinit();

    var gpu_surf = try ctx.makeRenderTarget(.makeRgba8888(128, 128, .premul), 4, .top_left, true);
    defer gpu_surf.deinit();

    const canvas = gpu_surf.canvas();
    canvas.clear(.fromRgb(20, 20, 30));

    var paint = skia.Paint.init(.{ .color = .fromRgb(0xF4, 0xA2, 0x61), .anti_alias = true });
    defer paint.deinit();
    canvas.drawCircle(64, 64, 40, paint);

    ctx.flushAndSubmit(true);

    var px: [4]u8 = undefined;
    try std.testing.expect(gpu_surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 64, 64));
    try std.testing.expectEqual(@as(u8, 0xF4), px[0]);
    try std.testing.expectEqual(@as(u8, 0xA2), px[1]);
    try std.testing.expectEqual(@as(u8, 0x61), px[2]);
}

test "Slice 1: ColorSpace P3/Rec2020, Graphics, PathIter, ContourMeasure, OwnedCanvas, Atlas, Shadow, ImageFilter/Scale" {
    // Graphics cache
    skia.Graphics.init();
    try std.testing.expect(skia.Graphics.getResourceCacheTotalByteLimit() > 0);

    // ColorSpace DisplayP3 & Rec2020
    var p3 = skia.ColorSpace.makeDisplayP3();
    defer p3.deinit();
    try std.testing.expect(!p3.isSrgb());
    try std.testing.expect(p3.gammaCloseToSrgb());
    var p3_lin = p3.makeLinearGamma();
    defer p3_lin.deinit();
    try std.testing.expect(p3_lin.gammaIsLinear());
    var rec2020 = skia.ColorSpace.makeRec2020();
    defer rec2020.deinit();
    try std.testing.expect(!p3.eql(rec2020));

    // PathIter, ContourMeasureIter, serialize/deserialize, interpolate, shape queries
    var pb = skia.PathBuilder.init();
    defer pb.deinit();
    pb.addRect(.fromXYWH(10, 20, 40, 30), .cw);
    var rect_path = pb.detach();
    defer rect_path.deinit();
    try std.testing.expect(rect_path.isConvex());
    try std.testing.expect(rect_path.isFinite());
    try std.testing.expect(rect_path.isRect() != null);

    var it = rect_path.iter();
    defer it.deinit();
    var verb_count: usize = 0;
    while (it.next()) |_| verb_count += 1;
    try std.testing.expect(verb_count >= 5);

    var cm_iter = skia.ContourMeasureIter.init(rect_path, false, 1.0);
    defer cm_iter.deinit();
    var cm = cm_iter.next().?;
    defer cm.deinit();
    try std.testing.expectApproxEqAbs(@as(f32, 140.0), cm.length(), 0.5);
    try std.testing.expect(cm.isClosed());

    var serialized = rect_path.serialize().?;
    defer serialized.deinit();
    var restored = skia.Path.deserialize(serialized.bytes()).?;
    defer restored.deinit();
    try std.testing.expect(restored.getBounds().eql(rect_path.getBounds()));

    // OwnedCanvas backed by Bitmap + ShadowUtils + drawImageNine + drawAtlas + Pixmap.scalePixels
    var bm = try skia.Bitmap.allocPixels(.makeRgba8888(64, 64, .premul));
    defer bm.deinit();
    bm.eraseColor(.white);
    {
        var oc = skia.OwnedCanvas.fromBitmap(bm);
        defer oc.deinit();
        const c = oc.canvas();
        try std.testing.expectEqual(@as(i32, 64), c.getBaseLayerSize().width);
        c.drawShadow(rect_path, .init(0, 0, 8), .init(32, 0, 120), 20, .fromArgb(0x40, 0, 0, 0), .fromArgb(0x60, 0, 0, 0), skia.ShadowFlags.none);
        var p = skia.Paint.init(.{ .color = .fromRgb(0x3B, 0x82, 0xF6) });
        defer p.deinit();
        c.drawRect(.fromXYWH(8, 8, 48, 48), p);
    }
    var bm_img = bm.asImage().?;
    defer bm_img.deinit();
    var sub = bm_img.makeSubset(.fromXYWH(8, 8, 32, 32)).?;
    defer sub.deinit();
    try std.testing.expectEqual(@as(i32, 32), sub.width());

    var blur = skia.ImageFilter.makeBlur(2.0, 2.0, .clamp, null, null).?;
    defer blur.deinit();
    var filtered = bm_img.makeWithFilter(blur, .fromWH(64, 64), .fromWH(64, 64)).?;
    defer filtered.image.deinit();
    try std.testing.expect(filtered.image.width() > 0);

    // Pixmap.scalePixels
    var scaled_buf: [32 * 32 * 4]u8 = undefined;
    const pm = skia.Pixmap.init(.makeRgba8888(64, 64, .premul), bm.pixels().?, bm.rowBytes());
    try std.testing.expect(pm.scalePixels(.makeRgba8888(32, 32, .premul), &scaled_buf, 32 * 4, .linear));

    // Canvas drawImageNine & drawAtlas
    var dst_surf = try skia.Surface.makeRasterN32Premul(128, 128);
    defer dst_surf.deinit();
    dst_surf.canvas().clear(.black);
    dst_surf.canvas().drawImageNine(bm_img, .fromLTRB(16, 16, 48, 48), .fromWH(128, 128), .linear, null);
    const xforms = [_]skia.RSXform{skia.RSXform.init(1, 0, 10, 10)};
    const tex = [_]skia.Rect{.fromWH(32, 32)};
    dst_surf.canvas().drawAtlas(bm_img, &xforms, &tex, null, .src_over, .linear, null, null);
}

test "Slice 2: OKLab Gradients, Advanced Image/Color/Path Filters, and SkSL Reflection + Blender" {
    var surf = try skia.Surface.makeRasterN32Premul(64, 64);
    defer surf.deinit();

    // CSS Color 4 OKLab gradient
    const cols = [_]skia.Color4f{ .red, .blue };
    var oklab_grad = skia.Shader.makeLinearGradientEx(
        .init(0, 0),
        .init(64, 0),
        &cols,
        null,
        .clamp,
        null,
        .{ .color_space = .oklab, .in_premul = true },
        null,
    ).?;
    defer oklab_grad.deinit();

    // Table ColorFilter + Lighting ColorFilter
    var inv_table: [256]u8 = undefined;
    for (&inv_table, 0..) |*slot, i| slot.* = @intCast(255 - i);
    var table_cf = skia.ColorFilter.makeTable(inv_table).?;
    defer table_cf.deinit();
    var light_cf = skia.ColorFilter.makeLighting(.fromRgb(200, 200, 200), .fromRgb(20, 20, 20)).?;
    defer light_cf.deinit();

    // MatrixConvolution + DistantLitDiffuse ImageFilters
    const kernel = [_]f32{ 0, -1, 0, -1, 5, -1, 0, -1, 0 };
    var conv = skia.ImageFilter.makeMatrixConvolution(.init(3, 3), &kernel, 1.0, 0.0, .init(1, 1), .clamp, false, null, null).?;
    defer conv.deinit();
    var lit = skia.ImageFilter.makeDistantLitDiffuse(.init(0, 0, 1), .white, 2.0, 0.8, null, null).?;
    defer lit.deinit();

    // SkSL reflection & Blender + RuntimeShader ImageFilter
    const sksl_filter =
        \\uniform shader content;
        \\uniform float uScale;
        \\half4 main(float2 coord) {
        \\    return content.eval(coord) * half(uScale);
        \\}
    ;
    var compiled = skia.RuntimeEffect.makeForShader(sksl_filter);
    defer compiled.deinit();
    const eff = switch (compiled) {
        .ok => |e| e,
        .err => return error.SkslCompileFailed,
    };
    try std.testing.expectEqual(@as(usize, 1), eff.uniformCount());
    try std.testing.expectEqualStrings("uScale", eff.getUniform(0).?.name);
    try std.testing.expectEqual(@as(usize, 1), eff.childCount());
    try std.testing.expectEqualStrings("content", eff.getChild(0).?.name);

    const scale_val: f32 = 0.5;
    var rt_if = skia.ImageFilter.makeRuntimeShader(eff, std.mem.asBytes(&scale_val), "content", 0.0, null).?;
    defer rt_if.deinit();

    const sksl_blend =
        \\half4 main(half4 src, half4 dst) { return mix(dst, src, 0.5); }
    ;
    var cb = skia.RuntimeEffect.makeForBlender(sksl_blend);
    defer cb.deinit();
    const b_eff = switch (cb) {
        .ok => |e| e,
        .err => return error.SkslCompileFailed,
    };
    var custom_blender = b_eff.makeBlender(null).?;
    defer custom_blender.deinit();

    var p = skia.Paint.init(.{
        .shader = oklab_grad,
        .image_filter = rt_if,
        .blender = custom_blender,
    });
    defer p.deinit();
    surf.canvas().clear(.black);
    surf.canvas().drawRect(.fromWH(64, 64), p);
}

test "Slice 3: Animated WebP multi-frame encode & decode, origin, scaled dimensions" {
    const info = skia.ImageInfo.makeRgba8888(16, 16, .premul);
    var frame0: [16 * 16 * 4]u8 = undefined;
    var frame1: [16 * 16 * 4]u8 = undefined;
    for (0..256) |i| {
        frame0[i * 4 + 0] = 255;
        frame0[i * 4 + 1] = 0;
        frame0[i * 4 + 2] = 0;
        frame0[i * 4 + 3] = 255;
        frame1[i * 4 + 0] = 0;
        frame1[i * 4 + 1] = 0;
        frame1[i * 4 + 2] = 255;
        frame1[i * 4 + 3] = 255;
    }

    const enc_frames = [_]skia.codec.EncoderFrame{
        .{ .pixmap = skia.Pixmap.init(info, &frame0, 16 * 4), .duration_ms = 100 },
        .{ .pixmap = skia.Pixmap.init(info, &frame1, 16 * 4), .duration_ms = 150 },
    };
    var anim_webp = try skia.codec.encodeAnimatedWebp(std.testing.allocator, &enc_frames, 100.0, true);
    defer anim_webp.deinit();

    var dec = try skia.Codec.fromData(anim_webp);
    defer dec.deinit();
    try std.testing.expectEqual(skia.EncodedImageFormat.webp, dec.getEncodedFormat());
    try std.testing.expectEqual(skia.color.EncodedOrigin.top_left, dec.getOrigin());
    try std.testing.expectEqual(@as(i32, 2), dec.getFrameCount());
    try std.testing.expectEqual(@as(i32, 100), dec.getFrameInfo(0).?.duration_ms);
    try std.testing.expectEqual(@as(i32, 150), dec.getFrameInfo(1).?.duration_ms);

    const scaled = dec.getScaledDimensions(0.5);
    try std.testing.expect(scaled.width > 0 and scaled.width <= 16);

    var out_buf: [16 * 16 * 4]u8 = undefined;
    try std.testing.expectEqual(skia.CodecResult.success, dec.getPixelsForFrame(info, &out_buf, 16 * 4, 0, skia.codec.no_frame));
    try std.testing.expectEqualSlices(u8, &.{ 255, 0, 0, 255 }, out_buf[0..4]);
    try std.testing.expectEqual(skia.CodecResult.success, dec.getPixelsForFrame(info, &out_buf, 16 * 4, 1, skia.codec.no_frame));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 255, 255 }, out_buf[0..4]);
}

test "Slice 4: FontStyleSet, Typeface tables, TextBlobBuilder, Shaper, Paragraph editor APIs" {
    var fm = try skia.FontMgr.default();
    defer fm.deinit();

    const fam_count = fm.countFamilies();
    try std.testing.expect(fam_count > 0);
    var fam0 = fm.getFamilyName(0);
    defer fam0.deinit();
    try std.testing.expect(fam0.len() > 0);

    if (fm.createStyleSet(0)) |set_val| {
        var style_set = set_val;
        defer style_set.deinit();
        try std.testing.expect(style_set.count() > 0);
        const info = style_set.getStyle(0);
        var style_name = info.name;
        defer style_name.deinit();
    }

    var tf = fm.makeFromFile("assets/fonts/Roboto-Regular.ttf", 0).?;
    defer tf.deinit();
    try std.testing.expect(!tf.isBold());
    try std.testing.expect(!tf.isItalic());
    const table_count = tf.countTables();
    try std.testing.expect(table_count > 0);
    var tags: [32]u32 = undefined;
    const read_n = tf.readTableTags(tags[0..@min(@as(usize, @intCast(table_count)), tags.len)]);
    try std.testing.expect(read_n > 0);
    var head_tbl = tf.copyTableData(skia.VariationCoordinate.fourcc("head")).?;
    defer head_tbl.deinit();
    try std.testing.expect(head_tbl.len() >= 54);

    // Font glyph/pos/bounds + TextBlobBuilder
    var font = skia.Font.init(tf, 24.0);
    defer font.deinit();
    try std.testing.expect(font.getSpacing() > 0);
    const g_a = font.unicharToGlyph('A');
    try std.testing.expect(g_a != 0);
    const glyphs = [_]u16{ g_a, font.unicharToGlyph('B') };
    var g_bounds: [2]skia.Rect = undefined;
    var g_pos: [2]skia.Point = undefined;
    font.getBounds(&glyphs, &g_bounds, null);
    font.getPos(&glyphs, &g_pos, .{ .x = 10, .y = 20 });
    try std.testing.expect(g_bounds[0].width() > 0);
    try std.testing.expect(g_pos[1].x > g_pos[0].x);

    var tbb = skia.TextBlobBuilder.init();
    defer tbb.deinit();
    const run = tbb.allocRunPos(font, 2, null);
    run.glyphs[0] = glyphs[0];
    run.glyphs[1] = glyphs[1];
    run.points[0] = g_pos[0];
    run.points[1] = g_pos[1];
    var built_blob = tbb.make().?;
    defer built_blob.deinit();
    try std.testing.expect(built_blob.bounds().width() > 0);

    // Direct HarfBuzz + ICU Shaper
    var shaped = skia.Shaper.shapeToTextBlob("Hello Zig SkShaper!", font, fm, true, 500.0).?;
    defer shaped.blob.deinit();
    try std.testing.expect(shaped.end_point.y > 0);
    try std.testing.expect(shaped.blob.bounds().width() > 0);

    // Paragraph shadows, font features, strut, placeholder, rectsForRange, lineMetrics, dynamic updates
    var provider = skia.paragraph.TypefaceFontProvider.init();
    defer provider.deinit();
    provider.registerTypeface(tf, "Roboto");

    var fc = skia.paragraph.FontCollection.init();
    defer fc.deinit();
    fc.setAssetFontMgr(provider);
    fc.setDefaultFontMgr(fm);

    const families = [_][*:0]const u8{"Roboto"};
    var ts = skia.paragraph.TextStyle.init(.{
        .color = .black,
        .font_size = 18.0,
        .font_families = &families,
    });
    defer ts.deinit();
    ts.addShadow(.{ .color = .fromArgb(128, 0, 0, 0), .offset = .{ .x = 2, .y = 2 }, .blur_sigma = 1.5 });
    ts.addFontFeature("liga", 1);

    var ps = skia.paragraph.ParagraphStyle.init(.{
        .text_align = .left,
        .text_style = ts,
        .strut_style = .{ .families = &families, .font_size = 18.0, .height = 1.2, .enabled = true },
    });
    defer ps.deinit();

    var pb = try skia.paragraph.ParagraphBuilder.init(ps, fc);
    defer pb.deinit();
    pb.pushStyle(ts);
    pb.addText("Inline ");
    pb.addPlaceholder(.{ .width = 24, .height = 24, .alignment = .middle });
    pb.addText(" icon inside a multi-line paragraph for editor hit-testing and selection boxes.");
    pb.pop();

    var para = try pb.build();
    defer para.deinit();
    para.layout(220.0);
    try std.testing.expect(para.lineCount() >= 2);
    try std.testing.expectEqual(@as(i32, 0), para.unresolvedGlyphs());
    try std.testing.expect(para.alphabeticBaseline() > 0);
    try std.testing.expectEqual(@as(?usize, 0), para.getLineNumberAt(0));

    const sel_boxes = try para.getRectsForRange(std.testing.allocator, 0, 20, .max, .tight);
    defer std.testing.allocator.free(sel_boxes);
    try std.testing.expect(sel_boxes.len >= 1);
    try std.testing.expect(sel_boxes[0].rect.width() > 0);

    const ph_boxes = try para.getRectsForPlaceholders(std.testing.allocator);
    defer std.testing.allocator.free(ph_boxes);
    try std.testing.expectEqual(@as(usize, 1), ph_boxes.len);
    try std.testing.expectApproxEqAbs(@as(f32, 24.0), ph_boxes[0].rect.width(), 0.5);

    const metrics = try para.getLineMetrics(std.testing.allocator);
    defer std.testing.allocator.free(metrics);
    try std.testing.expectEqual(para.lineCount(), metrics.len);
    try std.testing.expect(metrics[0].width > 0);
    try std.testing.expect(para.getLineMetricsAt(0) != null);

    // Dynamic paint/size/align updates
    para.updateTextAlign(.center);
    para.updateFontSize(0, 6, 22.0);
    var red_paint = skia.Paint.init(.{ .color = .red });
    defer red_paint.deinit();
    para.updateForegroundPaint(0, 6, red_paint);
}

test "Slice 5: PDF DateTime/lang/NodeId, SVG HarfBuzz/node-id, Skottie SlotManager & invalidation" {
    // 1. PDF DateTime, lang, compression, SetNodeId
    var doc = try skia.pdf.Document.init(.{
        .title = "Slice 5 PDF",
        .lang = "en-US",
        .creation = .{ .year = 2026, .month = 11, .day = 26, .hour = 12, .minute = 0, .second = 0 },
        .compression_level = .average,
    });
    defer doc.deinit();
    {
        const page = try doc.beginPage(400, 300, null);
        skia.pdf.setNodeId(page, 1);
        var p = skia.Paint.init(.{ .color = .fromRgb(0x11, 0x22, 0x33) });
        defer p.deinit();
        page.drawRect(.fromXYWH(20, 20, 100, 60), p);
        doc.endPage();
    }
    var pdf_bytes = doc.finish();
    defer pdf_bytes.deinit();
    try std.testing.expect(std.mem.startsWith(u8, pdf_bytes.bytes(), "%PDF-"));
    try std.testing.expect(std.mem.indexOf(u8, pdf_bytes.bytes(), "20261126") != null);

    // 2. SVG intrinsicSize, hasNodeById, renderNode
    const svg_xml =
        \\<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80" viewBox="0 0 80 80">
        \\  <rect id="bg" x="0" y="0" width="80" height="80" fill="#ff0000"/>
        \\  <rect id="badge" x="10" y="10" width="60" height="60" fill="#00ff00"/>
        \\</svg>
    ;
    var dom = try skia.svg.SvgDom.fromBytes(svg_xml, null);
    defer dom.deinit();
    const intr = dom.intrinsicSize(.{ .width = 80, .height = 80 }, 96.0);
    try std.testing.expectApproxEqAbs(@as(f32, 80.0), intr.width, 0.1);
    try std.testing.expect(dom.hasNodeById("badge"));
    try std.testing.expect(!dom.hasNodeById("nonexistent"));

    var surf = try skia.Surface.makeRasterN32Premul(80, 80);
    defer surf.deinit();
    surf.canvas().clear(.black);
    dom.renderNode(surf.canvas(), "badge");
    var px: [4]u8 = undefined;
    // Pixel (2, 2) stays black (bg was skipped); pixel (40, 40) is green (#00ff00)
    try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 2, 2));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 255 }, &px);
    try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 40, 40));
    try std.testing.expectEqualSlices(u8, &.{ 0, 255, 0, 255 }, &px);

    // 3. Skottie SlotManager dynamic color override + seekWithInvalidation
    const slotted_lottie =
        \\{
        \\  "v": "5.7.0", "fr": 30, "ip": 0, "op": 60, "w": 80, "h": 80,
        \\  "nm": "slotted", "ddd": 0, "assets": [],
        \\  "slots": {
        \\    "fill_color": { "p": { "a": 0, "k": [1, 0, 0, 1] } }
        \\  },
        \\  "layers": [{
        \\    "ddd": 0, "ind": 1, "ty": 4, "nm": "box", "sr": 1,
        \\    "ks": { "o": {"a":0,"k":100}, "r": {"a":0,"k":0}, "p": {"a":0,"k":[40,40,0]}, "a": {"a":0,"k":[0,0,0]}, "s": {"a":0,"k":[100,100,100]} },
        \\    "ao": 0,
        \\    "shapes": [
        \\      { "ty": "rc", "d": 1, "s": {"a":0,"k":[60,60]}, "p": {"a":0,"k":[0,0]}, "r": {"a":0,"k":0}, "nm": "rect" },
        \\      { "ty": "fl", "c": {"a":0,"k":[1,0,0,1],"sid":"fill_color"}, "o": {"a":0,"k":100}, "r": 1, "nm": "fill" }
        \\    ],
        \\    "ip": 0, "op": 60, "st": 0
        \\  }]
        \\}
    ;
    var loaded = try skia.skottie.Animation.fromBytesWithSlots(slotted_lottie, null);
    defer loaded.animation.deinit();
    var slots = loaded.slots.?;
    defer slots.deinit();

    const orig_col = slots.getColor("fill_color").?;
    try std.testing.expectEqual(@as(u8, 255), orig_col.r);
    try std.testing.expect(slots.setColor("fill_color", .fromRgb(0, 0, 255)));
    const new_col = slots.getColor("fill_color").?;
    try std.testing.expectEqual(@as(u8, 255), new_col.b);

    const dirty = loaded.animation.seekWithInvalidation(0.5);
    _ = dirty;
    surf.canvas().clear(.white);
    loaded.animation.render(surf.canvas(), .fromWH(80, 80), skia.skottie.RenderFlags.none);
    try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 40, 40));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 255, 255 }, &px);
}

test "Slice 6: GPU BackendTexture, WrapBackendTexture, BorrowTextureAsImage, uploadImage, resource cache" {
    if (!skia.gpu.hasMetal()) return;
    var ctx = try skia.gpu.DirectContext.makeMetalDefault();
    defer ctx.deinit();

    try std.testing.expect(ctx.maxTextureSize() >= 2048);
    try std.testing.expect(ctx.maxRenderTargetSize() >= 2048);
    try std.testing.expect(ctx.maxSurfaceSampleCount(.rgba_8888) >= 1);

    const orig_limit = ctx.getResourceCacheLimit();
    ctx.setResourceCacheLimit(32 * 1024 * 1024);
    try std.testing.expectEqual(@as(usize, 32 * 1024 * 1024), ctx.getResourceCacheLimit());
    ctx.setResourceCacheLimit(orig_limit);

    // 1. Explicit BackendTexture -> WrapBackendTexture -> draw -> flush -> BorrowTextureAsImage -> draw to second GPU surface -> readback
    var tex = try ctx.createBackendTexture(32, 32, .rgba_8888, false, true);
    defer ctx.deleteBackendTexture(&tex);
    try std.testing.expect(tex.isValid());
    try std.testing.expectEqual(@as(i32, 32), tex.width());
    try std.testing.expectEqual(@as(i32, 32), tex.height());

    {
        var wrapped_surf = try ctx.wrapBackendTexture(tex, .top_left, 0, .rgba_8888, null, null);
        defer wrapped_surf.deinit();
        wrapped_surf.canvas().clear(.fromRgb(0x33, 0xCC, 0x66));
        ctx.flushSurface(wrapped_surf);
        _ = ctx.submit(true);
    }

    var borrowed_img = ctx.borrowTextureAsImage(tex, .top_left, .rgba_8888, .premul, null).?;
    defer borrowed_img.deinit();
    try std.testing.expect(borrowed_img.isTextureBacked());

    var dst_surf = try ctx.makeRenderTarget(.makeRgba8888(32, 32, .premul), 0, .top_left, true);
    defer dst_surf.deinit();
    dst_surf.canvas().clear(.black);
    dst_surf.canvas().drawImage(borrowed_img, 0, 0, skia.SamplingOptions.nearest, null);
    ctx.flushAndSubmit(true);

    var px: [4]u8 = undefined;
    try std.testing.expect(dst_surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 16, 16));
    try std.testing.expectEqualSlices(u8, &.{ 0x33, 0xCC, 0x66, 255 }, &px);

    // 2. Upload raster image to GPU texture
    var raster_surf = try skia.Surface.makeRasterN32Premul(16, 16);
    defer raster_surf.deinit();
    raster_surf.canvas().clear(.fromRgb(0xEE, 0x55, 0x22));
    var raster_img = try raster_surf.makeImageSnapshot();
    defer raster_img.deinit();
    var gpu_img = ctx.uploadImage(raster_img, false, true).?;
    defer gpu_img.deinit();
    try std.testing.expect(gpu_img.isTextureBacked());

    const usage = ctx.getResourceCacheUsage();
    try std.testing.expect(usage.count >= 0);
    ctx.purgeUnlockedResources(true);
    ctx.performDeferredCleanup(0, true);
    ctx.freeGpuResources();
}

test "Slice 7: Zig 0.17 SafeAllocator zero-leak lifecycle check" {
    var safe: std.heap.SafeAllocator = .init(std.heap.page_allocator, .{});
    defer std.debug.assert(safe.deinit() == 0);
    const alloc = safe.allocator();

    // Exercise heap-allocating Zig APIs: animated WebP encode + Paragraph selection boxes & line metrics
    const info = skia.ImageInfo.makeRgba8888(8, 8, .premul);
    var pixels: [8 * 8 * 4]u8 = @splat(255);
    const frames = [_]skia.codec.EncoderFrame{
        .{ .pixmap = skia.Pixmap.init(info, &pixels, 8 * 4), .duration_ms = 50 },
    };
    var webp = try skia.codec.encodeAnimatedWebp(alloc, &frames, 90.0, true);
    webp.deinit();

    var fm = try skia.FontMgr.default();
    defer fm.deinit();
    var tf = fm.makeFromFile("assets/fonts/Roboto-Regular.ttf", 0).?;
    defer tf.deinit();
    var provider = skia.paragraph.TypefaceFontProvider.init();
    defer provider.deinit();
    provider.registerTypeface(tf, "Roboto");
    var fc = skia.paragraph.FontCollection.init();
    defer fc.deinit();
    fc.setAssetFontMgr(provider);
    const families = [_][*:0]const u8{"Roboto"};
    var ts = skia.paragraph.TextStyle.init(.{ .font_size = 16, .font_families = &families });
    defer ts.deinit();
    var ps = skia.paragraph.ParagraphStyle.init(.{ .text_style = ts });
    defer ps.deinit();
    var pb = try skia.paragraph.ParagraphBuilder.init(ps, fc);
    defer pb.deinit();
    pb.pushStyle(ts);
    pb.addText("SafeAllocator zero-leak check across Zig and C++ boundaries.");
    pb.addPlaceholder(.{ .width = 12, .height = 12 });
    pb.pop();
    var para = try pb.build();
    defer para.deinit();
    para.layout(180);

    const boxes = try para.getRectsForRange(alloc, 0, 10, .tight, .tight);
    alloc.free(boxes);
    const ph = try para.getRectsForPlaceholders(alloc);
    alloc.free(ph);
    const lm = try para.getLineMetrics(alloc);
    alloc.free(lm);
}

test "Slice A & B: SaveLayerRec, Lattice, FillPathWithPaint, RuntimeShaderBuilder, Typeface/Paragraph Visitor" {
    // 1. Path.fillWithPaint + PathEffect.filterPath
    var pb = skia.PathBuilder.init();
    defer pb.deinit();
    pb.moveTo(10, 50);
    pb.lineTo(90, 50);
    var line_path = pb.detach();
    defer line_path.deinit();

    var stroke_paint = skia.Paint.init(.{ .style = .stroke, .stroke_width = 10.0, .stroke_cap = .round });
    defer stroke_paint.deinit();
    var filled = line_path.fillWithPaint(stroke_paint, null, null);
    defer filled.path.deinit();
    try std.testing.expect(filled.is_fill);
    try std.testing.expect(filled.path.getBounds().height() >= 9.5);

    var dash = skia.PathEffect.makeDash(&.{ 10, 5 }, 0).?;
    defer dash.deinit();
    var dashed_path = dash.filterPath(line_path, stroke_paint, null, null).?;
    defer dashed_path.deinit();
    try std.testing.expect(dashed_path.countVerbs() > line_path.countVerbs());

    // 2. Canvas.saveLayerRec + drawImageLattice
    var surf = try skia.Surface.makeRasterN32Premul(64, 64);
    defer surf.deinit();
    const canvas = surf.canvas();
    canvas.clear(.fromRgb(20, 40, 60));

    var blur = skia.ImageFilter.makeBlur(2.0, 2.0, .clamp, null, null).?;
    defer blur.deinit();
    _ = canvas.saveLayerRec(.fromWH(64, 64), null, blur, skia.SaveLayerFlags.preserve_lcd_text);
    canvas.restore();

    var tile_img = try surf.makeImageSnapshot();
    defer tile_img.deinit();
    const divs = [_]i32{ 16, 48 };
    canvas.drawImageLattice(tile_img, .{ .x_divs = &divs, .y_divs = &divs }, .fromWH(64, 64), .linear, null);

    // 3. RuntimeShaderBuilder with named uniform + heterogeneous ColorFilter child
    const sksl =
        \\uniform half gain;
        \\uniform colorFilter tint;
        \\half4 main(float2 p) {
        \\    return tint.eval(half4(gain, 0.0, 0.0, 1.0));
        \\}
    ;
    var compiled = skia.RuntimeEffect.makeForShader(sksl);
    defer compiled.deinit();
    const eff = switch (compiled) {
        .ok => |e| e,
        .err => return error.SkslCompileFailed,
    };
    var builder = try skia.RuntimeShaderBuilder.init(std.testing.allocator, eff);
    defer builder.deinit();
    try std.testing.expect(builder.setUniformF32("gain", 1.0));
    var cf = skia.ColorFilter.makeBlend(.fromRgb(0, 255, 0), .plus).?;
    defer cf.deinit();
    try std.testing.expect(builder.setChild("tint", .{ .color_filter = cf }));
    var rt_shader = builder.makeShader(null).?;
    defer rt_shader.deinit();

    var p = skia.Paint.init(.{ .shader = rt_shader });
    defer p.deinit();
    canvas.drawRect(.fromWH(64, 64), p);
    var px: [4]u8 = undefined;
    try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 32, 32));
    // Red(255) + Green(255) -> Yellow(255, 255, 0, 255)
    try std.testing.expectEqualSlices(u8, &.{ 255, 255, 0, 255 }, &px);

    // 4. Typeface PostScriptName / serialize / deserialize + Shaper with features + Paragraph getLinePath & visit
    var fm = try skia.FontMgr.default();
    defer fm.deinit();
    var tf = fm.makeFromFile("assets/fonts/Roboto-Regular.ttf", 0).?;
    defer tf.deinit();
    if (tf.postScriptName()) |ps_val| {
        var ps_name = ps_val;
        defer ps_name.deinit();
        try std.testing.expect(ps_name.len() > 0);
    }
    var tf_ser = tf.serialize(.do_include_data).?;
    defer tf_ser.deinit();
    try std.testing.expect(tf_ser.len() > 100);
    var tf_deser = skia.Typeface.deserialize(tf_ser.bytes(), fm).?;
    defer tf_deser.deinit();
    try std.testing.expectEqual(tf.countGlyphs(), tf_deser.countGlyphs());

    var font = skia.Font.init(tf, 20.0);
    defer font.deinit();
    const feats = [_]skia.ShaperFeature{
        .{ .tag = skia.VariationCoordinate.fourcc("liga"), .value = 1, .start = 0, .end = 5 },
    };
    var shaped = skia.Shaper.shapeToTextBlobWithFeatures("Hello", font, fm, true, 300.0, &feats).?;
    defer shaped.blob.deinit();
    try std.testing.expect(shaped.blob.bounds().width() > 0);

    var provider = skia.paragraph.TypefaceFontProvider.init();
    defer provider.deinit();
    provider.registerTypeface(tf, "Roboto");
    var fc = skia.paragraph.FontCollection.init();
    defer fc.deinit();
    fc.setAssetFontMgr(provider);
    const families = [_][*:0]const u8{"Roboto"};
    var ts = skia.paragraph.TextStyle.init(.{ .font_size = 20, .font_families = &families });
    defer ts.deinit();
    var pstyle = skia.paragraph.ParagraphStyle.init(.{ .text_style = ts });
    defer pstyle.deinit();
    var pbuilder = try skia.paragraph.ParagraphBuilder.init(pstyle, fc);
    defer pbuilder.deinit();
    pbuilder.pushStyle(ts);
    pbuilder.addText("Vector path and visitor");
    pbuilder.pop();
    var para = try pbuilder.build();
    defer para.deinit();
    para.layout(400);

    var line_p = para.getLinePath(0).?;
    defer line_p.path.deinit();
    // 3 spaces in "Vector path and visitor" have no outline contours
    try std.testing.expectEqual(@as(i32, 3), line_p.unconvertible_glyphs);
    try std.testing.expect(!line_p.path.isEmpty());
    try std.testing.expect(para.getGlyphClusterAt(0) != null);
    try std.testing.expect(para.getClosestGlyphClusterAt(10, 10) != null);
    try std.testing.expect(para.getActualTextRange(0, false).end > 0);

    const Counter = struct {
        runs: usize = 0,
        glyphs: usize = 0,
        line_ends: usize = 0,
    };
    var counter: Counter = .{};
    para.visit(&counter, struct {
        fn onVisit(c_ptr: *Counter, _: i32, run: ?skia.paragraph.VisitorRunInfo) void {
            if (run) |r| {
                c_ptr.runs += 1;
                c_ptr.glyphs += r.glyphs.len;
            } else {
                c_ptr.line_ends += 1;
            }
        }
    }.onVisit);
    try std.testing.expect(counter.runs >= 1);
    try std.testing.expect(counter.glyphs >= 10);
    try std.testing.expect(counter.line_ends >= 1);
}

test "Slice C & D: PDF StructureTree, ResourceProvider, Skottie Markers/ImageSlot, GPU YUV & AsyncReadPixels" {
    // 1. PDF Structure Tree + Outline
    var root = try skia.pdf.StructureElementNode.init("Document", 1);
    defer root.deinit();
    root.setLang("en-US");
    var heading = try skia.pdf.StructureElementNode.init("H1", 2);
    heading.setAlt("Main Heading");
    heading.appendAttrText("Layout", "Placement", "Block");
    root.appendChild(&heading);

    var doc = try skia.pdf.Document.init(.{
        .title = "Tagged PDF/UA",
        .structure_tree_root = root,
        .outline = .structure_element_headers,
    });
    defer doc.deinit();
    {
        const page = try doc.beginPage(400, 300, null);
        skia.pdf.setNodeId(page, 2);
        var p = skia.Paint.init(.{ .color = .black });
        defer p.deinit();
        page.drawRect(.fromXYWH(20, 20, 120, 30), p);
        doc.endPage();
    }
    var tagged_pdf = doc.finish();
    defer tagged_pdf.deinit();
    try std.testing.expect(std.mem.indexOf(u8, tagged_pdf.bytes(), "/StructTreeRoot") != null);

    // 2. ResourceProvider (Memory + DataURI proxy + Caching proxy) + SVG & Skottie Markers
    var mem_rp = skia.ResourceProvider.makeMemory().?;
    defer mem_rp.deinit();
    var dummy = try skia.Data.fromBytes("hello");
    defer dummy.deinit();
    mem_rp.addMemoryAsset("sample.txt", dummy);

    var uri_rp = skia.ResourceProvider.makeDataUriProxy(mem_rp, false, null).?;
    defer uri_rp.deinit();
    var cache_rp = skia.ResourceProvider.makeCachingProxy(uri_rp).?;
    defer cache_rp.deinit();

    const simple_svg =
        \\<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32">
        \\  <rect x="0" y="0" width="32" height="32" fill="#123456"/>
        \\</svg>
    ;
    var svg_dom = try skia.svg.SvgDom.fromBytesWithResources(simple_svg, null, cache_rp);
    defer svg_dom.deinit();

    const marked_lottie =
        \\{
        \\  "v": "5.7.0", "fr": 30, "ip": 0, "op": 60, "w": 64, "h": 64,
        \\  "nm": "marked", "ddd": 0, "assets": [],
        \\  "markers": [{ "cm": "intro", "tm": 0, "dr": 30 }],
        \\  "layers": []
        \\}
    ;
    var marker_seen: bool = false;
    var loaded = try skia.skottie.Animation.fromBytesWithOptions(
        marked_lottie,
        .{ .resource_provider = cache_rp },
        &marker_seen,
        struct {
            fn onMarker(flag: *bool, name: []const u8, _: f32, _: f32) void {
                if (std.mem.eql(u8, name, "intro")) flag.* = true;
            }
        }.onMarker,
    );
    defer loaded.animation.deinit();
    if (loaded.slots) |*s| s.deinit();
    try std.testing.expect(marker_seen);

    // 3. Surface.asyncRescaleAndReadPixels (CPU path)
    var cpu_surf = try skia.Surface.makeRasterN32Premul(32, 32);
    defer cpu_surf.deinit();
    cpu_surf.canvas().clear(.fromRgb(0x44, 0x88, 0xCC));
    var cpu_px: [4]u8 = @splat(0);
    cpu_surf.asyncRescaleAndReadPixels(
        .makeRgba8888(8, 8, .premul),
        .fromXYWH(0, 0, 32, 32),
        .src,
        .linear,
        &cpu_px,
        struct {
            fn onRead(out_px: *[4]u8, planes: ?skia.AsyncReadPlanes) void {
                if (planes) |pl| {
                    if (pl.plane_count == 1 and pl.data[0] != null) {
                        @memcpy(out_px, pl.data[0].?[0..4]);
                    }
                }
            }
        }.onRead,
    );
    try std.testing.expectEqualSlices(u8, &.{ 0x44, 0x88, 0xCC, 255 }, &cpu_px);

    // 4. GPU Metal: YUV I420 video frame -> TextureFromYUVAPixmaps -> draw -> Surface.getBackendTexture + asyncRescaleAndReadPixels
    if (skia.gpu.hasMetal()) {
        var ctx = try skia.gpu.DirectContext.makeMetalDefault();
        defer ctx.deinit();

        // Neutral gray/white I420 frame: Y=235, U=128, V=128 (JPEG full range -> bright gray ~235)
        var y_plane: [16 * 16]u8 = @splat(200);
        var u_plane: [8 * 8]u8 = @splat(128);
        var v_plane: [8 * 8]u8 = @splat(128);
        const yuv_planes = [_]skia.Pixmap{
            skia.Pixmap.init(.{ .width = 16, .height = 16, .color_type = .gray_8, .alpha_type = .@"opaque" }, &y_plane, 16),
            skia.Pixmap.init(.{ .width = 8, .height = 8, .color_type = .gray_8, .alpha_type = .@"opaque" }, &u_plane, 8),
            skia.Pixmap.init(.{ .width = 8, .height = 8, .color_type = .gray_8, .alpha_type = .@"opaque" }, &v_plane, 8),
        };
        var yuv_img = ctx.makeImageFromYuvaPixmaps(
            .{
                .width = 16,
                .height = 16,
                .plane_config = .y_u_v,
                .subsampling = .s420,
                .yuv_color_space = .jpeg_full,
            },
            &yuv_planes,
            false,
            false,
            null,
        ).?;
        defer yuv_img.deinit();
        try std.testing.expect(yuv_img.isTextureBacked());

        var gpu_surf = try ctx.makeRenderTarget(.makeRgba8888(16, 16, .premul), 0, .top_left, true);
        defer gpu_surf.deinit();
        gpu_surf.canvas().clear(.black);
        gpu_surf.canvas().drawImage(yuv_img, 0, 0, skia.SamplingOptions.nearest, null);
        ctx.flushAndSubmit(true);

        if (skia.gpu.surfaceGetBackendTexture(gpu_surf, .flush_read)) |bt_val| {
            var bt = bt_val;
            defer bt.deinit();
            try std.testing.expect(bt.isValid());
            try std.testing.expectEqual(@as(i32, 16), bt.width());
        }

        var gpu_px: [4]u8 = @splat(0);
        gpu_surf.asyncRescaleAndReadPixels(
            .makeRgba8888(4, 4, .premul),
            .fromXYWH(0, 0, 16, 16),
            .src,
            .nearest,
            &gpu_px,
            struct {
                fn onRead(out_px: *[4]u8, planes: ?skia.AsyncReadPlanes) void {
                    if (planes) |pl| {
                        if (pl.plane_count == 1 and pl.data[0] != null) {
                            @memcpy(out_px, pl.data[0].?[0..4]);
                        }
                    }
                }
            }.onRead,
        );
        _ = ctx.submit(true);
        // Y=200, U=128, V=128 in JPEG full range -> R=G=B ~= 200
        try std.testing.expect(gpu_px[0] >= 195 and gpu_px[0] <= 205);
        try std.testing.expect(gpu_px[1] >= 195 and gpu_px[1] <= 205);
        try std.testing.expect(gpu_px[2] >= 195 and gpu_px[2] <= 205);
        try std.testing.expectEqual(@as(u8, 255), gpu_px[3]);
    }
}

test "Graphite Metal: Context, Recorder, Recording, multi-threaded recording, deferred canvas, YUV, Precompile" {
    const flags = skia.featureFlags();
    try std.testing.expect(flags.graphite == skia.graphite.isAvailable());
    if (!skia.graphite.hasMetal()) return;

    // 1. Context with PipelineCachingCallback to capture serialized pipeline keys
    const PipelineCapture = struct {
        events: usize = 0,
        captured_key: ?skia.Data = null,

        fn onPipeline(
            raw_ctx: ?*anyopaque,
            _: c_int,
            _: [*]const u8,
            _: usize,
            _: u32,
            _: bool,
            raw_data: ?*skia.c.SkzData,
        ) callconv(.c) void {
            const self: *@This() = @ptrCast(@alignCast(raw_ctx));
            self.events += 1;
            if (self.captured_key == null and raw_data != null) {
                const borrowed = skia.Data{ .ptr = raw_data.? };
                self.captured_key = borrowed.clone();
            }
        }
    };
    var cap = PipelineCapture{};
    defer if (cap.captured_key) |*k| k.deinit();

    var ctx = try skia.graphite.Context.makeMetalDefault(.{
        .internal_multisample_count = 4,
        .pipeline_callback_ctx = &cap,
        .pipeline_callback = PipelineCapture.onPipeline,
    });
    defer ctx.deinit();
    try std.testing.expectEqual(skia.graphite.BackendApi.metal, ctx.backend());
    try std.testing.expect(!ctx.isDeviceLost());
    try std.testing.expect(ctx.maxTextureSize() >= 4096);

    // 2. Basic Recorder -> RenderTarget -> snap -> insertRecording (with finished callback) -> submit -> readSurfacePixels + PNG
    var rec = try ctx.makeRecorder(.{});
    defer rec.deinit();
    try std.testing.expect(rec.maxTextureSize() >= 4096);

    var surf = try rec.makeRenderTarget(.makeRgba8888(64, 64, .premul), false, null, "test_rt");
    defer surf.deinit();
    const cv = surf.canvas();
    cv.clear(.fromRgb(0x10, 0x20, 0x30));
    var red_paint = skia.Paint.init(.{ .color = .fromRgb(0xEE, 0x33, 0x44), .anti_alias = true });
    defer red_paint.deinit();
    cv.drawRect(.fromXYWH(16, 16, 32, 32), red_paint);

    var finished_ok: bool = false;
    {
        var recording = rec.snap().?;
        defer recording.deinit();
        const status = ctx.insertRecording(.{
            .recording = recording,
            .finished_ctx = &finished_ok,
            .finished_proc = struct {
                fn onDone(raw: ?*anyopaque, ok: bool) callconv(.c) void {
                    const ptr: *bool = @ptrCast(@alignCast(raw));
                    ptr.* = ok;
                }
            }.onDone,
        });
        try std.testing.expectEqual(skia.graphite.InsertStatus.success, status);
        try std.testing.expect(ctx.submit(true));
    }
    try std.testing.expect(finished_ok);

    var px_buf: [64 * 64 * 4]u8 = @splat(0);
    try std.testing.expect(ctx.readSurfacePixels(surf, .makeRgba8888(64, 64, .premul), &px_buf, 64 * 4, 0, 0));
    // Background pixel (2, 2)
    const bg_off = (2 * 64 + 2) * 4;
    try std.testing.expectEqualSlices(u8, &.{ 0x10, 0x20, 0x30, 255 }, px_buf[bg_off .. bg_off + 4]);
    // Center red rect pixel (32, 32)
    const fg_off = (32 * 64 + 32) * 4;
    try std.testing.expectEqualSlices(u8, &.{ 0xEE, 0x33, 0x44, 255 }, px_buf[fg_off .. fg_off + 4]);

    var png = try ctx.encodeSurfacePng(std.testing.allocator, surf, 6);
    defer png.deinit();
    try std.testing.expectEqualSlices(u8, "\x89PNG\r\n\x1a\n", png.bytes()[0..8]);

    // 3. Zero-copy Surface.asImage + Surface.asImageCopy + GPU ImageFilter
    var shared_img = skia.graphite.surfaceAsImage(surf).?;
    defer shared_img.deinit();
    try std.testing.expect(shared_img.isTextureBacked());
    var copied_img = skia.graphite.surfaceAsImageCopy(surf, .fromXYWH(16, 16, 32, 32), false).?;
    defer copied_img.deinit();
    try std.testing.expectEqual(@as(i32, 32), copied_img.width());
    var blur = skia.ImageFilter.makeBlur(2.0, 2.0, .clamp, null, null).?;
    defer blur.deinit();
    var filtered = rec.makeImageWithFilter(shared_img, blur, .fromXYWH(0, 0, 64, 64), .fromXYWH(0, 0, 64, 64)).?;
    defer filtered.image.deinit();
    if (rec.snap()) |r| {
        var recording = r;
        defer recording.deinit();
        try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = recording }));
        _ = ctx.submit(true);
    }

    // 4. Multi-threaded parallel Recorder test (2 threads recording concurrently)
    const ParallelWorker = struct {
        ctx: skia.graphite.Context,
        fill: skia.Color,
        surface: ?skia.Surface = null,
        recording: ?skia.graphite.Recording = null,

        fn run(self: *@This()) void {
            var wrec = self.ctx.makeRecorder(.{}) catch return;
            defer wrec.deinit();
            var wsurf = wrec.makeRenderTarget(.makeRgba8888(32, 32, .premul), false, null, "mt_worker") catch return;
            wsurf.canvas().clear(self.fill);
            self.recording = wrec.snap();
            self.surface = wsurf;
        }
    };
    var w1 = ParallelWorker{ .ctx = ctx, .fill = .fromRgb(0x11, 0xAA, 0x22) };
    var w2 = ParallelWorker{ .ctx = ctx, .fill = .fromRgb(0x33, 0x44, 0xDD) };
    const th1 = try std.Thread.spawn(.{}, ParallelWorker.run, .{&w1});
    const th2 = try std.Thread.spawn(.{}, ParallelWorker.run, .{&w2});
    th1.join();
    th2.join();
    defer if (w1.surface) |*s| s.deinit();
    defer if (w2.surface) |*s| s.deinit();
    defer if (w1.recording) |*r| r.deinit();
    defer if (w2.recording) |*r| r.deinit();

    try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = w1.recording.? }));
    try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = w2.recording.? }));
    try std.testing.expect(ctx.submit(true));

    var px1: [4]u8 = @splat(0);
    var px2: [4]u8 = @splat(0);
    try std.testing.expect(ctx.readSurfacePixels(w1.surface.?, .makeRgba8888(1, 1, .premul), &px1, 4, 10, 10));
    try std.testing.expect(ctx.readSurfacePixels(w2.surface.?, .makeRgba8888(1, 1, .premul), &px2, 4, 10, 10));
    try std.testing.expectEqualSlices(u8, &.{ 0x11, 0xAA, 0x22, 255 }, &px1);
    try std.testing.expectEqualSlices(u8, &.{ 0x33, 0x44, 0xDD, 255 }, &px2);

    // 5. TextureInfo + BackendTexture create/update/wrap + DeferredCanvas replay
    var mtl_ti = try skia.graphite.TextureInfo.makeMetal(
        1,
        false,
        skia.graphite.MetalPixelFormat.rgba8_unorm,
        skia.graphite.MetalTextureUsage.default_renderable,
        skia.graphite.MetalStorageMode.private,
        false,
    );
    defer mtl_ti.deinit();
    try std.testing.expect(mtl_ti.isValid());
    try std.testing.expectEqual(@as(u8, 1), mtl_ti.sampleCount());
    try std.testing.expect(!mtl_ti.isMipmapped());
    if (mtl_ti.toString()) |desc_val| {
        var desc = desc_val;
        defer desc.deinit();
        try std.testing.expect(desc.len() > 0);
    }

    var bt = try rec.createBackendTexture(32, 32, mtl_ti);
    defer ctx.deleteBackendTexture(&bt);
    try std.testing.expect(bt.isValid());
    try std.testing.expectEqual(@as(i32, 32), bt.width());
    try std.testing.expect(bt.getMetalTexture() != null);

    var upload_pixels: [32 * 32 * 4]u8 = undefined;
    for (0..32 * 32) |i| {
        upload_pixels[i * 4 + 0] = 0x22;
        upload_pixels[i * 4 + 1] = 0x66;
        upload_pixels[i * 4 + 2] = 0x99;
        upload_pixels[i * 4 + 3] = 0xFF;
    }
    try std.testing.expect(rec.updateBackendTexture(bt, skia.Pixmap.init(.makeRgba8888(32, 32, .premul), &upload_pixels, 32 * 4)));
    var wrapped_surf = try rec.wrapBackendTexture(bt, null, null, "wrapped_bt");
    defer wrapped_surf.deinit();
    if (rec.snap()) |r| {
        var recording = r;
        defer recording.deinit();
        try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = recording }));
        _ = ctx.submit(true);
    }

    // Deferred canvas replayed onto wrapped_surf with translation
    var def_rec = try ctx.makeRecorder(.{});
    defer def_rec.deinit();
    var bt_info = bt.getTextureInfo().?;
    defer bt_info.deinit();
    const def_cv = def_rec.makeDeferredCanvas(.makeRgba8888(32, 32, .premul), bt_info).?;
    var yellow_paint = skia.Paint.init(.{ .color = .fromRgb(0xFF, 0xDD, 0x00) });
    defer yellow_paint.deinit();
    def_cv.drawRect(.fromXYWH(0, 0, 12, 12), yellow_paint);
    {
        var def_recording = def_rec.snap().?;
        defer def_recording.deinit();
        const st = ctx.insertRecording(.{
            .recording = def_recording,
            .target_surface = wrapped_surf,
            .target_translation = .{ .x = 8, .y = 8 },
            .target_clip = .fromXYWH(0, 0, 32, 32),
        });
        try std.testing.expectEqual(skia.graphite.InsertStatus.success, st);
        _ = ctx.submit(true);
    }
    var def_px: [4]u8 = @splat(0);
    try std.testing.expect(ctx.readSurfacePixels(wrapped_surf, .makeRgba8888(1, 1, .premul), &def_px, 4, 10, 10));
    try std.testing.expectEqualSlices(u8, &.{ 0xFF, 0xDD, 0x00, 255 }, &def_px);

    // 6. YUV I420 upload + draw + async YUV420 readback
    var y_plane: [16 * 16]u8 = @splat(180);
    var u_plane: [8 * 8]u8 = @splat(128);
    var v_plane: [8 * 8]u8 = @splat(128);
    const yuv_planes = [_]skia.Pixmap{
        skia.Pixmap.init(.{ .width = 16, .height = 16, .color_type = .gray_8, .alpha_type = .@"opaque" }, &y_plane, 16),
        skia.Pixmap.init(.{ .width = 8, .height = 8, .color_type = .gray_8, .alpha_type = .@"opaque" }, &u_plane, 8),
        skia.Pixmap.init(.{ .width = 8, .height = 8, .color_type = .gray_8, .alpha_type = .@"opaque" }, &v_plane, 8),
    };
    var yuv_img = rec.textureFromYuvaPixmaps(
        .{
            .width = 16,
            .height = 16,
            .plane_config = .y_u_v,
            .subsampling = .s420,
            .yuv_color_space = .jpeg_full,
        },
        &yuv_planes,
        false,
        false,
        null,
        "yuv_i420",
    ).?;
    defer yuv_img.deinit();
    var yuv_surf = try rec.makeRenderTarget(.makeRgba8888(16, 16, .premul), false, null, "yuv_out");
    defer yuv_surf.deinit();
    yuv_surf.canvas().drawImage(yuv_img, 0, 0, .nearest, null);
    {
        var r = rec.snap().?;
        defer r.deinit();
        try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = r }));
        _ = ctx.submit(true);
    }
    var yuv_rgb: [4]u8 = @splat(0);
    try std.testing.expect(ctx.readSurfacePixels(yuv_surf, .makeRgba8888(1, 1, .premul), &yuv_rgb, 4, 8, 8));
    try std.testing.expect(yuv_rgb[0] >= 175 and yuv_rgb[0] <= 185);
    try std.testing.expect(yuv_rgb[1] >= 175 and yuv_rgb[1] <= 185);
    try std.testing.expect(yuv_rgb[2] >= 175 and yuv_rgb[2] <= 185);

    var yuv_read_planes: usize = 0;
    ctx.asyncRescaleAndReadPixelsYuv420(
        yuv_surf,
        .jpeg_full,
        null,
        .fromXYWH(0, 0, 16, 16),
        .{ .width = 8, .height = 8 },
        .src,
        .nearest,
        &yuv_read_planes,
        struct {
            fn onYuv(out_planes: *usize, planes: ?skia.AsyncReadPlanes) void {
                if (planes) |pl| out_planes.* = pl.plane_count;
            }
        }.onYuv,
    );
    _ = ctx.submit(true);
    try std.testing.expectEqual(@as(usize, 3), yuv_read_planes);

    // 7. PrecompileContext + serialized pipeline key round-trip
    var pctx = try ctx.makePrecompileContext();
    defer pctx.deinit();
    const rps = [_]skia.graphite.RenderPassProperties{
        .{ .depth_stencil = .depth, .color_type = .rgba_8888, .requires_msaa = false },
    };
    const bms = [_]skia.BlendMode{.src_over};
    pctx.precompileDefaultPaints(skia.graphite.DrawTypeFlags.simple_shape, &rps, &bms, false);

    try std.testing.expect(cap.events > 0);
    if (cap.captured_key) |key| {
        if (pctx.getPipelineLabel(key)) |info_val| {
            var lbl = info_val.label;
            defer lbl.deinit();
            try std.testing.expect(lbl.len() > 0);
        }
        try std.testing.expect(pctx.precompileKey(key));
    }
    pctx.purgePipelinesNotUsedInMs(60_000);

    // 8. Budget / resource management
    ctx.setMaxBudgetedBytes(128 * 1024 * 1024);
    try std.testing.expectEqual(@as(usize, 128 * 1024 * 1024), ctx.maxBudgetedBytes());
    rec.performDeferredCleanup(1000);
    ctx.performDeferredCleanup(1000);
    ctx.freeGpuResources();
}

test "Phase 5: SkMesh, Picture Procs, Surface.makeSurface, Image ColorSpace, HDR Gainmap, Ganesh Options, Graphite Advanced" {
    // 1. Programmable Custom 2D Mesh (`SkMeshSpecification` + `SkMesh` + `Canvas.drawMesh`)
    {
        const Vertex = extern struct {
            pos: [2]f32,
            color: [4]f32,
        };
        const attrs = [_]skia.MeshAttribute{
            .{ .type = .float2, .offset = @offsetOf(Vertex, "pos"), .name = "pos" },
            .{ .type = .float4, .offset = @offsetOf(Vertex, "color"), .name = "color" },
        };
        const varyings = [_]skia.MeshVarying{
            .{ .type = .float4, .name = "vcolor" },
        };
        const vs =
            \\Varyings main(const Attributes a) {
            \\    Varyings v;
            \\    v.position = a.pos;
            \\    v.vcolor = a.color;
            \\    return v;
            \\}
        ;
        const fs =
            \\float2 main(const Varyings v, out float4 color) {
            \\    color = v.vcolor;
            \\    return v.position;
            \\}
        ;
        var spec = switch (skia.MeshSpec.make(&attrs, @sizeOf(Vertex), &varyings, vs, fs, null, .premul)) {
            .ok => |s| s,
            .err => |e| {
                if (e) |ed| {
                    var err_d = ed;
                    defer err_d.deinit();
                    std.debug.print("MeshSpec error: {s}\n", .{err_d.bytes()});
                }
                return error.MeshSpecFailed;
            },
        };
        defer spec.deinit();
        try std.testing.expectEqual(@as(usize, @sizeOf(Vertex)), spec.stride());
        try std.testing.expectEqual(@as(usize, 0), spec.uniformSize());

        const verts = [_]Vertex{
            .{ .pos = .{ 0, 0 }, .color = .{ 0.0, 1.0, 0.25, 1.0 } },
            .{ .pos = .{ 32, 0 }, .color = .{ 0.0, 1.0, 0.25, 1.0 } },
            .{ .pos = .{ 32, 32 }, .color = .{ 0.0, 1.0, 0.25, 1.0 } },
            .{ .pos = .{ 0, 32 }, .color = .{ 0.0, 1.0, 0.25, 1.0 } },
        };
        const indices = [_]u16{ 0, 1, 2, 0, 2, 3 };
        var vb = try skia.MeshVertexBuffer.init(std.mem.sliceAsBytes(&verts));
        defer vb.deinit();
        var ib = try skia.MeshIndexBuffer.init(&indices);
        defer ib.deinit();
        try std.testing.expectEqual(@as(usize, @sizeOf(@TypeOf(verts))), vb.size());
        try std.testing.expectEqual(@as(usize, @sizeOf(@TypeOf(indices))), ib.size());

        var mesh = switch (skia.Mesh.makeIndexed(spec, .triangles, vb, verts.len, 0, ib, indices.len, 0, null, &.{}, .fromXYWH(0, 0, 32, 32))) {
            .ok => |m| m,
            .err => |e| {
                if (e) |ed| {
                    var err_d = ed;
                    defer err_d.deinit();
                }
                return error.MeshMakeFailed;
            },
        };
        defer mesh.deinit();
        try std.testing.expect(mesh.isValid());

        var p = skia.Paint.init(.{ .color = .white });
        defer p.deinit();
        var bl = skia.Blender.makeMode(.dst);
        defer bl.deinit();

        // Skia renders SkMesh on GPU backends (Ganesh & Graphite); verify pixel output on Metal Ganesh.
        if (skia.gpu.hasMetal()) {
            var gctx = try skia.gpu.DirectContext.makeMetalDefault();
            defer gctx.deinit();
            var surf = try gctx.makeRenderTarget(.makeRgba8888(32, 32, .premul), 0, .top_left, true);
            defer surf.deinit();
            surf.canvas().clear(.black);
            surf.canvas().drawMesh(mesh, bl, p);
            gctx.flushAndSubmit(true);

            var px: [4]u8 = @splat(0);
            try std.testing.expect(surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 16, 16));
            try std.testing.expectEqual(@as(u8, 0), px[0]);
            try std.testing.expectEqual(@as(u8, 255), px[1]);
            try std.testing.expect(px[2] >= 60 and px[2] <= 68);
            try std.testing.expectEqual(@as(u8, 255), px[3]);
        }
    }

    // 2. Picture full-fidelity serialization with embedded Image (SkSerialProcs / SkDeserialProcs) + Surface.makeSurface
    {
        var base_surf = try skia.Surface.makeRasterN32Premul(16, 16);
        defer base_surf.deinit();
        base_surf.canvas().clear(.fromRgb(0x33, 0xCC, 0x66));
        var emb_img = try base_surf.makeImageSnapshot();
        defer emb_img.deinit();

        var pr = skia.PictureRecorder.init();
        defer pr.deinit();
        const rcv = pr.beginRecording(.fromXYWH(0, 0, 16, 16));
        rcv.drawImage(emb_img, 0, 0, .nearest, null);
        var pic = try pr.finishRecording();
        defer pic.deinit();

        var blob = pic.serializeWithImages(true).?;
        defer blob.deinit();
        var pic2 = skia.Picture.deserializeEx(blob.bytes(), true, true).?;
        defer pic2.deinit();

        var child_surf = try base_surf.makeSurface(.makeRgba8888(16, 16, .premul));
        defer child_surf.deinit();
        child_surf.canvas().clear(.black);
        child_surf.canvas().drawPicture(pic2, null, null);

        var px: [4]u8 = @splat(0);
        try std.testing.expect(child_surf.readPixels(.makeRgba8888(1, 1, .premul), &px, 4, 8, 8));
        try std.testing.expectEqualSlices(u8, &.{ 0x33, 0xCC, 0x66, 255 }, &px);
    }

    // 3. Image.makeColorSpace / reinterpretColorSpace + HDR GainmapInfo (ISO 21496-1) & GainmapShader
    {
        var srgb_cs = skia.ColorSpace.makeSrgb();
        defer srgb_cs.deinit();
        var srgb_surf = try skia.Surface.makeRaster(.{
            .width = 8,
            .height = 8,
            .color_type = .rgba_8888,
            .alpha_type = .premul,
            .color_space = srgb_cs,
        }, 0, null);
        defer srgb_surf.deinit();
        srgb_surf.canvas().clear(.fromRgb(128, 128, 128));
        var base_img = try srgb_surf.makeImageSnapshot();
        defer base_img.deinit();

        var p3 = skia.ColorSpace.makeDisplayP3();
        defer p3.deinit();
        var conv_img = base_img.makeColorSpace(null, p3, false).?;
        defer conv_img.deinit();
        var reinterp_img = base_img.reinterpretColorSpace(p3).?;
        defer reinterp_img.deinit();

        const ginfo = skia.GainmapInfo{
            .gainmap_ratio_min = .{ .r = 1.0, .g = 1.0, .b = 1.0, .a = 1.0 },
            .gainmap_ratio_max = .{ .r = 4.0, .g = 4.0, .b = 4.0, .a = 1.0 },
            .display_ratio_sdr = 1.0,
            .display_ratio_hdr = 4.0,
        };
        try std.testing.expect(ginfo.isUltraHdrV1Compatible());
        var gm_bytes = ginfo.serialize().?;
        defer gm_bytes.deinit();
        var parsed = skia.GainmapInfo.parse(gm_bytes.bytes()).?;
        defer if (parsed.gainmap_math_color_space) |*cs| cs.deinit();
        try std.testing.expectApproxEqAbs(@as(f32, 4.0), parsed.display_ratio_hdr, 0.05);
        try std.testing.expectApproxEqAbs(@as(f32, 4.0), parsed.gainmap_ratio_max.r, 0.05);

        var gm_surf = try skia.Surface.makeRasterN32Premul(8, 8);
        defer gm_surf.deinit();
        gm_surf.canvas().clear(.white);
        var gm_img = try gm_surf.makeImageSnapshot();
        defer gm_img.deinit();

        var gm_shader = skia.Shader.makeGainmap(
            base_img,
            .fromXYWH(0, 0, 8, 8),
            .linear,
            gm_img,
            .fromXYWH(0, 0, 8, 8),
            .linear,
            ginfo,
            .fromXYWH(0, 0, 8, 8),
            2.0,
            null,
        ).?;
        defer gm_shader.deinit();

        var hdr_out = try skia.Surface.makeRasterN32Premul(8, 8);
        defer hdr_out.deinit();
        var gm_paint = skia.Paint.init(.{ .shader = gm_shader });
        defer gm_paint.deinit();
        hdr_out.canvas().drawPaint(gm_paint);
        var hdr_px: [4]u8 = @splat(0);
        try std.testing.expect(hdr_out.readPixels(.makeRgba8888(1, 1, .premul), &hdr_px, 4, 4, 4));
        // Boosted above SDR gray 128 when dst_hdr_ratio = 2.0 and gainmap = 1.0
        try std.testing.expect(hdr_px[0] > 140);
    }

    // 4. Ganesh ContextOptions (SkExecutor thread pool + PersistentCache callback)
    if (skia.gpu.hasMetal()) {
        const CacheState = struct {
            loads: usize = 0,
            stores: usize = 0,
            fn onLoad(raw: ?*anyopaque, _: [*]const u8, _: usize) callconv(.c) ?*skia.c.SkzData {
                const s: *@This() = @ptrCast(@alignCast(raw));
                s.loads += 1;
                return null;
            }
            fn onStore(raw: ?*anyopaque, _: [*]const u8, _: usize, _: [*]const u8, _: usize) callconv(.c) void {
                const s: *@This() = @ptrCast(@alignCast(raw));
                s.stores += 1;
            }
        };
        var cstate = CacheState{};
        var ctx = try skia.gpu.DirectContext.makeMetalDefaultEx(.{
            .executor_threads = 2,
            .cache_ctx = &cstate,
            .cache_load = CacheState.onLoad,
            .cache_store = CacheState.onStore,
        });
        defer ctx.deinit();
        var s = try ctx.makeRenderTarget(.makeRgba8888(16, 16, .premul), 0, .top_left, true);
        defer s.deinit();
        s.canvas().clear(.fromRgb(0x44, 0x55, 0x66));
        ctx.flushAndSubmit(true);
    }

    // 5. Graphite Advanced: SkExecutor + PersistentPipelineStorage + Fine-grained Precompile + PromiseTextureFrom
    if (skia.graphite.hasMetal()) {
        const StorageState = struct {
            loaded: bool = false,
            stored_bytes: usize = 0,
            fn onLoad(raw: ?*anyopaque) callconv(.c) ?*skia.c.SkzData {
                const s: *@This() = @ptrCast(@alignCast(raw));
                s.loaded = true;
                return null;
            }
            fn onStore(raw: ?*anyopaque, _: [*]const u8, len: usize) callconv(.c) void {
                const s: *@This() = @ptrCast(@alignCast(raw));
                s.stored_bytes = len;
            }
        };
        var storage = StorageState{};

        var ctx = try skia.graphite.Context.makeMetalDefault(.{
            .internal_multisample_count = 4,
            .executor_threads = 2,
            .persistent_storage_ctx = &storage,
            .persistent_storage_load = StorageState.onLoad,
            .persistent_storage_store = StorageState.onStore,
        });
        defer ctx.deinit();
        // Note: PersistentPipelineStorage load/store is actively invoked by Vulkan (VkPipelineCache);
        // on Metal it is wired cleanly and syncPipelineData() is a safe no-op.

        // Fine-grained PaintOptions precompile (LinearGradient + ColorFilter Matrix + Blur ImageFilter + Arithmetic Blender)
        {
            var pctx = try ctx.makePrecompileContext();
            defer pctx.deinit();
            var opts = try skia.graphite.PaintOptions.init();
            defer opts.deinit();

            var sh_grad = skia.graphite.PrecompileShader.linearGradient(skia.graphite.GradientPrecompileFlags.small).?;
            defer sh_grad.deinit();
            var cf_mat = skia.graphite.PrecompileColorFilter.matrix(true).?;
            defer cf_mat.deinit();
            var if_blur = skia.graphite.PrecompileImageFilter.blur(null).?;
            defer if_blur.deinit();
            var bl_mode = skia.graphite.PrecompileBlender.mode(.src_over).?;
            defer bl_mode.deinit();

            opts.setShaders(&.{sh_grad});
            opts.setColorFilters(&.{cf_mat});
            opts.setImageFilters(&.{if_blur});
            opts.setBlenders(&.{bl_mode});
            opts.setDither(false);
            opts.setPaintColorIsOpaque(true);

            const rps = [_]skia.graphite.RenderPassProperties{
                .{ .depth_stencil = .depth, .color_type = .rgba_8888, .requires_msaa = false },
            };
            pctx.precompile(opts, skia.graphite.DrawTypeFlags.simple_shape, &rps);
        }

        // PromiseTextureFrom zero-copy delayed fulfillment test
        var rec = try ctx.makeRecorder(.{});
        defer rec.deinit();
        var mtl_ti = try skia.graphite.TextureInfo.makeMetal(
            1,
            false,
            skia.graphite.MetalPixelFormat.rgba8_unorm,
            skia.graphite.MetalTextureUsage.default_renderable,
            skia.graphite.MetalStorageMode.private,
            false,
        );
        defer mtl_ti.deinit();

        var backing_bt = try rec.createBackendTexture(16, 16, mtl_ti);
        defer ctx.deleteBackendTexture(&backing_bt);
        var promise_px: [16 * 16 * 4]u8 = undefined;
        for (0..16 * 16) |i| {
            promise_px[i * 4 + 0] = 0xAA;
            promise_px[i * 4 + 1] = 0x22;
            promise_px[i * 4 + 2] = 0xEE;
            promise_px[i * 4 + 3] = 0xFF;
        }
        try std.testing.expect(rec.updateBackendTexture(
            backing_bt,
            skia.Pixmap.init(.makeRgba8888(16, 16, .premul), &promise_px, 16 * 4),
        ));
        if (rec.snap()) |r| {
            var up = r;
            defer up.deinit();
            try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = up }));
            _ = ctx.submit(true);
        }

        const PromiseState = struct {
            mtl_tex: *anyopaque,
            fulfilled: bool = false,
            tex_released: bool = false,
            img_released: bool = false,

            fn fulfill(raw: ?*anyopaque, out_rel_ctx: *?*anyopaque) callconv(.c) ?*skia.c.SkzGraphiteBackendTexture {
                const st: *@This() = @ptrCast(@alignCast(raw));
                st.fulfilled = true;
                out_rel_ctx.* = raw;
                const bt = skia.graphite.BackendTexture.makeMetal(16, 16, st.mtl_tex) catch return null;
                return bt.ptr;
            }
            fn onImgRelease(raw: ?*anyopaque) callconv(.c) void {
                const st: *@This() = @ptrCast(@alignCast(raw));
                st.img_released = true;
            }
            fn onTexRelease(raw: ?*anyopaque) callconv(.c) void {
                const st: *@This() = @ptrCast(@alignCast(raw));
                st.tex_released = true;
            }
        };
        var pstate = PromiseState{ .mtl_tex = backing_bt.getMetalTexture().? };
        var bt_ti = backing_bt.getTextureInfo().?;
        defer bt_ti.deinit();

        var dst_surf = try rec.makeRenderTarget(.makeRgba8888(16, 16, .premul), false, null, "promise_dst");
        defer dst_surf.deinit();
        {
            var pimg = rec.promiseTextureFrom(
                16,
                16,
                bt_ti,
                .rgba_8888,
                .premul,
                null,
                .top_left,
                false,
                PromiseState.fulfill,
                PromiseState.onImgRelease,
                PromiseState.onTexRelease,
                &pstate,
                "test_promise",
            ).?;
            defer pimg.deinit();
            dst_surf.canvas().clear(.black);
            dst_surf.canvas().drawImage(pimg, 0, 0, .nearest, null);
        }
        {
            var r = rec.snap().?;
            defer r.deinit();
            try std.testing.expectEqual(skia.graphite.InsertStatus.success, ctx.insertRecording(.{ .recording = r }));
            try std.testing.expect(ctx.submit(true));
        }
        try std.testing.expect(pstate.fulfilled);
        try std.testing.expect(pstate.tex_released);
        try std.testing.expect(pstate.img_released);

        var out_px: [4]u8 = @splat(0);
        try std.testing.expect(ctx.readSurfacePixels(dst_surf, .makeRgba8888(1, 1, .premul), &out_px, 4, 8, 8));
        try std.testing.expectEqualSlices(u8, &.{ 0xAA, 0x22, 0xEE, 255 }, &out_px);

        // Sync pipeline data to PersistentPipelineStorage
        ctx.syncPipelineData(std.math.maxInt(usize));
    }
}
