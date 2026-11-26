const std = @import("std");
const skia = @import("skia");

/// Parses a Lottie animation JSON with Skottie and renders a mid-animation frame to PNG.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_path = if (args.len >= 2) args[1] else "skottie_frame.png";

    const lottie_json =
        \\{
        \\  "v": "5.7.0", "fr": 60, "ip": 0, "op": 120, "w": 300, "h": 300,
        \\  "nm": "RotatingBadge", "ddd": 0, "assets": [],
        \\  "layers": [{
        \\    "ddd": 0, "ind": 1, "ty": 4, "nm": "badge", "sr": 1,
        \\    "ks": {
        \\      "o": {"a":0,"k":100},
        \\      "r": {"a":1,"k":[{"t":0,"s":[0]},{"t":120,"s":[360]}]},
        \\      "p": {"a":0,"k":[150,150,0]},
        \\      "a": {"a":0,"k":[0,0,0]},
        \\      "s": {"a":0,"k":[100,100,100]}
        \\    },
        \\    "ao": 0,
        \\    "shapes": [
        \\      { "ty": "rc", "d": 1, "s": {"a":0,"k":[140,140]}, "p": {"a":0,"k":[0,0]}, "r": {"a":0,"k":28}, "nm": "rounded_rect" },
        \\      { "ty": "fl", "c": {"a":0,"k":[0.93,0.28,0.60,1]}, "o": {"a":0,"k":100}, "r": 1, "nm": "fill" }
        \\    ],
        \\    "ip": 0, "op": 120, "st": 0
        \\  }]
        \\}
    ;

    var anim = try skia.skottie.Animation.fromBytes(lottie_json, null);
    defer anim.deinit();
    anim.seek(0.125); // 45-degree rotation

    var surface = try skia.Surface.makeRasterN32Premul(300, 300);
    defer surface.deinit();
    const canvas = surface.canvas();
    canvas.clear(.fromRgb(0x0F, 0x17, 0x2A));
    anim.render(canvas, .fromWH(300, 300), skia.skottie.RenderFlags.none);

    var snap = try surface.makeImageSnapshot();
    defer snap.deinit();
    var png = try snap.encodePng(null, 6);
    defer png.deinit();
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_path, .data = png.bytes() });
}
