const std = @import("std");
const skia = @import("skia");

/// Demonstrates Skia Graphite (Metal):
/// 1. Pipeline precompilation via `PrecompileContext`
/// 2. Multi-threaded parallel `Recorder` rendering onto separate GPU surfaces
/// 3. Composing both GPU surfaces on a main `Recorder`, submitting `Recording`s, and encoding PNG.
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const out_path = if (args.len >= 2) args[1] else "gpu_graphite.png";

    if (!skia.graphite.hasMetal()) {
        std.debug.print("Graphite Metal backend is not available on this platform.\n", .{});
        return;
    }

    var ctx = try skia.graphite.Context.makeMetalDefault(.{
        .internal_multisample_count = 4,
    });
    defer ctx.deinit();

    // 1. Precompile common simple-shape & text pipelines up front.
    {
        var pctx = try ctx.makePrecompileContext();
        defer pctx.deinit();
        const rp = [_]skia.graphite.RenderPassProperties{
            .{ .depth_stencil = .depth, .color_type = .rgba_8888, .requires_msaa = true },
        };
        const blends = [_]skia.BlendMode{.src_over};
        pctx.precompileDefaultPaints(skia.graphite.DrawTypeFlags.simple_shape, &rp, &blends, false);
    }

    // 2. Spawn two worker threads, each owning its own Graphite `Recorder`.
    const WorkerJob = struct {
        ctx: skia.graphite.Context,
        accent: skia.Color,
        surface: ?skia.Surface = null,
        recording: ?skia.graphite.Recording = null,

        fn run(job: *@This()) void {
            var rec = job.ctx.makeRecorder(.{}) catch return;
            defer rec.deinit();

            var surf = rec.makeRenderTarget(.makeRgba8888(256, 512, .premul), false, null, "worker_tile") catch return;
            const cv = surf.canvas();
            cv.clear(.fromRgb(0x0B, 0x11, 0x20));

            const grad_colors = [_]skia.Color4f{
                .fromColor(job.accent),
                .fromColor(.fromRgb(0x1E, 0x29, 0x3B)),
            };
            var sh = skia.Shader.makeLinearGradient(.init(0, 0), .init(256, 512), &grad_colors, null, .clamp, null).?;
            defer sh.deinit();

            var p = skia.Paint.init(.{ .shader = sh, .anti_alias = true });
            defer p.deinit();
            cv.drawRoundRect(.fromXYWH(24, 32, 208, 448), 28, 28, p);

            var ring = skia.Paint.init(.{
                .color = .white,
                .style = .stroke,
                .stroke_width = 12,
                .anti_alias = true,
            });
            defer ring.deinit();
            cv.drawCircle(128, 256, 72, ring);

            job.recording = rec.snap();
            job.surface = surf;
        }
    };

    var left_job = WorkerJob{ .ctx = ctx, .accent = .fromRgb(0x38, 0xBD, 0xF8) };
    var right_job = WorkerJob{ .ctx = ctx, .accent = .fromRgb(0xF4, 0x72, 0xB6) };

    const t1 = try std.Thread.spawn(.{}, WorkerJob.run, .{&left_job});
    const t2 = try std.Thread.spawn(.{}, WorkerJob.run, .{&right_job});
    t1.join();
    t2.join();

    defer if (left_job.surface) |*s| s.deinit();
    defer if (right_job.surface) |*s| s.deinit();
    defer if (left_job.recording) |*r| r.deinit();
    defer if (right_job.recording) |*r| r.deinit();

    // 3. Submit both worker recordings, then composite them onto a 512x512 final target.
    if (ctx.insertRecording(.{ .recording = left_job.recording.? }) != .success) return error.InsertFailed;
    if (ctx.insertRecording(.{ .recording = right_job.recording.? }) != .success) return error.InsertFailed;
    _ = ctx.submit(false);

    var main_rec = try ctx.makeRecorder(.{});
    defer main_rec.deinit();
    var final_surf = try main_rec.makeRenderTarget(.makeRgba8888(512, 512, .premul), false, null, "final_composite");
    defer final_surf.deinit();

    var left_img = skia.graphite.surfaceAsImage(left_job.surface.?).?;
    defer left_img.deinit();
    var right_img = skia.graphite.surfaceAsImage(right_job.surface.?).?;
    defer right_img.deinit();

    const final_cv = final_surf.canvas();
    final_cv.clear(.black);
    final_cv.drawImage(left_img, 0, 0, .linear, null);
    final_cv.drawImage(right_img, 256, 0, .linear, null);

    var final_rec = main_rec.snap().?;
    defer final_rec.deinit();
    if (ctx.insertRecording(.{ .recording = final_rec }) != .success) return error.InsertFailed;
    _ = ctx.submit(true);

    // 4. Read back and encode PNG.
    var png = try ctx.encodeSurfacePng(arena, final_surf, 6);
    defer png.deinit();
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = out_path, .data = png.bytes() });
}
