const std = @import("std");
const skia = @import("skia");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    var stdout_buf: [4096]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(io, &stdout_buf);
    const out = &stdout_writer.interface;

    // 1. Pure-Zig matrix math throughput
    {
        const iters: usize = 10_000_000;
        const m = skia.Matrix.translate(10, 20).preRotateDegrees(37.5).preScale(1.5, 0.75);
        var p = skia.Point.init(1.0, 2.0);
        const start = std.Io.Clock.awake.now(io);
        for (0..iters) |_| {
            p = m.mapPoint(p);
            std.mem.doNotOptimizeAway(&p);
        }
        const elapsed_ns = start.durationTo(std.Io.Clock.awake.now(io)).nanoseconds;
        const ns_per_op = @as(f64, @floatFromInt(elapsed_ns)) / @as(f64, @floatFromInt(iters));
        try out.print("Matrix.mapPoint (pure Zig): {d:.2} ns/op ({d} iters)\n", .{ ns_per_op, iters });
    }

    // 2. CPU 2D vector + gradient rendering throughput (512x512)
    {
        var surface = try skia.Surface.makeRasterN32Premul(512, 512);
        defer surface.deinit();
        const canvas = surface.canvas();

        const colors = [_]skia.Color4f{ .fromColor(.fromRgb(0x1D, 0x35, 0x57)), .fromColor(.fromRgb(0xE6, 0x39, 0x46)) };
        var shader = skia.Shader.makeLinearGradient(.init(0, 0), .init(512, 512), &colors, null, .clamp, null).?;
        defer shader.deinit();
        var paint = skia.Paint.init(.{ .shader = shader, .anti_alias = true });
        defer paint.deinit();

        const frames: usize = 200;
        const start = std.Io.Clock.awake.now(io);
        for (0..frames) |i| {
            canvas.clear(.white);
            const f: f32 = @floatFromInt(i % 64);
            for (0..50) |j| {
                const jf: f32 = @floatFromInt(j);
                canvas.drawRoundRect(.fromXYWH(16 + jf * 7, 16 + f, 80, 60), 10, 10, paint);
            }
        }
        const elapsed_ns = start.durationTo(std.Io.Clock.awake.now(io)).nanoseconds;
        const ms_per_frame = (@as(f64, @floatFromInt(elapsed_ns)) / 1e6) / @as(f64, @floatFromInt(frames));
        try out.print("CPU 512x512 (50 AA gradient rrects): {d:.3} ms/frame\n", .{ms_per_frame});
    }

    // 3. Metal GPU 512x512 rendering throughput (if available)
    if (skia.gpu.hasMetal()) {
        var ctx = try skia.gpu.DirectContext.makeMetalDefault();
        defer ctx.deinit();
        var surface = try ctx.makeRenderTarget(.makeRgba8888(512, 512, .premul), 4, .top_left, true);
        defer surface.deinit();
        const canvas = surface.canvas();

        const colors = [_]skia.Color4f{ .fromColor(.fromRgb(0x1D, 0x35, 0x57)), .fromColor(.fromRgb(0xE6, 0x39, 0x46)) };
        var shader = skia.Shader.makeLinearGradient(.init(0, 0), .init(512, 512), &colors, null, .clamp, null).?;
        defer shader.deinit();
        var paint = skia.Paint.init(.{ .shader = shader, .anti_alias = true });
        defer paint.deinit();

        const frames: usize = 200;
        const start = std.Io.Clock.awake.now(io);
        for (0..frames) |i| {
            canvas.clear(.white);
            const f: f32 = @floatFromInt(i % 64);
            for (0..50) |j| {
                const jf: f32 = @floatFromInt(j);
                canvas.drawRoundRect(.fromXYWH(16 + jf * 7, 16 + f, 80, 60), 10, 10, paint);
            }
            ctx.flushAndSubmit(true);
        }
        const elapsed_ns = start.durationTo(std.Io.Clock.awake.now(io)).nanoseconds;
        const ms_per_frame = (@as(f64, @floatFromInt(elapsed_ns)) / 1e6) / @as(f64, @floatFromInt(frames));
        try out.print("Metal GPU Ganesh 512x512 MSAA4x (50 gradient rrects): {d:.3} ms/frame\n", .{ms_per_frame});
    }

    // 4. Metal Graphite GPU 512x512 rendering throughput (if available)
    if (skia.graphite.hasMetal()) {
        var ctx = try skia.graphite.Context.makeMetalDefault(.{ .internal_multisample_count = 4 });
        defer ctx.deinit();
        var rec = try ctx.makeRecorder(.{});
        defer rec.deinit();
        var surface = try rec.makeRenderTarget(.makeRgba8888(512, 512, .premul), false, null, "bench");
        defer surface.deinit();
        const canvas = surface.canvas();

        const colors = [_]skia.Color4f{ .fromColor(.fromRgb(0x1D, 0x35, 0x57)), .fromColor(.fromRgb(0xE6, 0x39, 0x46)) };
        var shader = skia.Shader.makeLinearGradient(.init(0, 0), .init(512, 512), &colors, null, .clamp, null).?;
        defer shader.deinit();
        var paint = skia.Paint.init(.{ .shader = shader, .anti_alias = true });
        defer paint.deinit();

        // Warm up shader pipeline once before timing steady-state frames.
        canvas.clear(.white);
        canvas.drawRoundRect(.fromXYWH(16, 16, 80, 60), 10, 10, paint);
        if (rec.snap()) |r| {
            var warm = r;
            defer warm.deinit();
            _ = ctx.insertRecording(.{ .recording = warm });
            _ = ctx.submit(true);
        }

        const frames: usize = 200;
        const start = std.Io.Clock.awake.now(io);
        for (0..frames) |i| {
            canvas.clear(.white);
            const f: f32 = @floatFromInt(i % 64);
            for (0..50) |j| {
                const jf: f32 = @floatFromInt(j);
                canvas.drawRoundRect(.fromXYWH(16 + jf * 7, 16 + f, 80, 60), 10, 10, paint);
            }
            if (rec.snap()) |r| {
                var recording = r;
                defer recording.deinit();
                _ = ctx.insertRecording(.{ .recording = recording });
                _ = ctx.submit(true);
            }
        }
        const elapsed_ns = start.durationTo(std.Io.Clock.awake.now(io)).nanoseconds;
        const ms_per_frame = (@as(f64, @floatFromInt(elapsed_ns)) / 1e6) / @as(f64, @floatFromInt(frames));
        try out.print("Metal GPU Graphite 512x512 MSAA4x (50 gradient rrects): {d:.3} ms/frame\n", .{ms_per_frame});
    }

    try out.flush();
}
