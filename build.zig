const std = @import("std");
const builtin = @import("builtin");

const BuildManifest = struct {
    skia_milestone: []const u8,
    skia_commit: []const u8,
    abi_major: u32,
    abi_minor: u32,
    target: []const u8,
    profile: []const u8,
    features: struct {
        codecs: bool = true,
        pdf: bool = true,
        svg: bool = true,
        paragraph: bool = true,
        skottie: bool = true,
        gpu: bool = true,
        graphite: bool = true,
    } = .{},
    archives: []const []const u8,
    frameworks: []const []const u8 = &.{},
    system_libraries: []const []const u8 = &.{},
};

fn defaultTargetDirName(b: *std.Build, target: std.Build.ResolvedTarget, profile: []const u8) []const u8 {
    const arch_str = switch (target.result.cpu.arch) {
        .aarch64 => "aarch64",
        .x86_64 => "x86_64",
        else => @tagName(target.result.cpu.arch),
    };
    const os_str = switch (target.result.os.tag) {
        .macos => "macos",
        .linux => "linux",
        .windows => "windows",
        else => @tagName(target.result.os.tag),
    };
    return b.fmt(".skia/out/{s}-{s}-{s}", .{ arch_str, os_str, profile });
}

fn loadManifest(b: *std.Build, dir_path: []const u8) ?BuildManifest {
    const manifest_path = std.fs.path.join(b.allocator, &.{ dir_path, "manifest.json" }) catch @panic("OOM");
    b.dependOnFileContents(.{ .cwd_relative = manifest_path });
    const contents = std.Io.Dir.cwd().readFileAlloc(
        b.graph.io,
        manifest_path,
        b.allocator,
        .limited(4 * 1024 * 1024),
    ) catch return null;
    return std.json.parseFromSliceLeaky(
        BuildManifest,
        b.allocator,
        contents,
        .{ .ignore_unknown_fields = true },
    ) catch |err| {
        std.debug.panic("Failed to parse {s}: {s}", .{ manifest_path, @errorName(err) });
    };
}

fn linkSkia(b: *std.Build, mod: *std.Build.Module, lib_dir: []const u8, manifest: BuildManifest) void {
    mod.link_libc = true;
    mod.link_libcpp = true;

    for (manifest.archives) |archive| {
        const full = std.fs.path.join(b.allocator, &.{ lib_dir, archive }) catch @panic("OOM");
        mod.addObjectFile(.{ .cwd_relative = full });
    }
    for (manifest.system_libraries) |lib| {
        mod.linkSystemLibrary(lib, .{ .use_pkg_config = .no });
    }
    for (manifest.frameworks) |fw| {
        mod.linkFramework(fw, .{});
    }
}

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const skia_profile = b.option(
        []const u8,
        "skia-profile",
        "Skia native build profile: release (default) or debug",
    ) orelse "release";

    const skia_lib_dir = b.option(
        []const u8,
        "skia-lib-dir",
        "Directory containing prebuilt or locally built Skia archives and manifest.json",
    ) orelse defaultTargetDirName(b, target, skia_profile);

    const manifest_opt = loadManifest(b, skia_lib_dir);

    const build_options = b.addOptions();
    if (manifest_opt) |m| {
        build_options.addOption(bool, "codecs", m.features.codecs);
        build_options.addOption(bool, "pdf", m.features.pdf);
        build_options.addOption(bool, "svg", m.features.svg);
        build_options.addOption(bool, "paragraph", m.features.paragraph);
        build_options.addOption(bool, "skottie", m.features.skottie);
        build_options.addOption(bool, "gpu", m.features.gpu);
        build_options.addOption(bool, "graphite", m.features.graphite);
    } else {
        build_options.addOption(bool, "codecs", true);
        build_options.addOption(bool, "pdf", true);
        build_options.addOption(bool, "svg", true);
        build_options.addOption(bool, "paragraph", true);
        build_options.addOption(bool, "skottie", true);
        build_options.addOption(bool, "gpu", true);
        build_options.addOption(bool, "graphite", true);
    }
    const options_mod = build_options.createModule();

    // Primary exportable module for downstream `zig fetch` / `build.zig.zon` consumers.
    const skia_mod = b.addModule("skia", .{
        .root_source_file = b.path("src/skia.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "build_options", .module = options_mod },
        },
    });
    if (manifest_opt) |m| {
        linkSkia(b, skia_mod, skia_lib_dir, m);
    }

    // Pure-Zig unit tests (math & color): always runnable even without Skia native libs.
    const math_tests = b.addTest(.{
        .name = "skia-math-tests",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tests/math_test.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "math", .module = b.createModule(.{
                    .root_source_file = b.path("src/math.zig"),
                    .target = target,
                    .optimize = optimize,
                }) },
            },
        }),
    });
    const run_math_tests = b.addRunArtifact(math_tests);
    const test_math_step = b.step("test-math", "Run pure-Zig math unit tests (no Skia link required)");
    test_math_step.dependOn(&run_math_tests.step);

    // Full Skia integration tests.
    const test_step = b.step("test", "Run all skia-zig tests");
    test_step.dependOn(&run_math_tests.step);

    if (manifest_opt != null) {
        const integration_tests = b.addTest(.{
            .name = "skia-tests",
            .root_module = b.createModule(.{
                .root_source_file = b.path("tests/all_tests.zig"),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "skia", .module = skia_mod },
                },
            }),
        });
        const run_integration_tests = b.addRunArtifact(integration_tests);
        test_step.dependOn(&run_integration_tests.step);

        // Curated examples
        const examples = [_]struct { name: []const u8, src: []const u8, desc: []const u8 }{
            .{ .name = "showcase", .src = "examples/showcase.zig", .desc = "Render 2D shapes, paths, shaders, filters, SkSL, and text to PNG" },
            .{ .name = "paragraph", .src = "examples/paragraph.zig", .desc = "Rich multi-line Paragraph layout to PNG" },
            .{ .name = "pdf_report", .src = "examples/pdf_report.zig", .desc = "Generate multi-page vector PDF report" },
            .{ .name = "svg_render", .src = "examples/svg_render.zig", .desc = "Parse and render SVG DOM + export SVG canvas" },
            .{ .name = "skottie_render", .src = "examples/skottie_render.zig", .desc = "Render Lottie animation frames with Skottie" },
            .{ .name = "gpu_metal", .src = "examples/gpu_metal.zig", .desc = "Offscreen GPU rendering via Metal Ganesh" },
            .{ .name = "gpu_graphite", .src = "examples/gpu_graphite.zig", .desc = "Multi-threaded GPU rendering via Metal Graphite" },
        };

        const examples_step = b.step("examples", "Build all curated examples");
        for (examples) |ex| {
            const exe = b.addExecutable(.{
                .name = b.fmt("example-{s}", .{ex.name}),
                .root_module = b.createModule(.{
                    .root_source_file = b.path(ex.src),
                    .target = target,
                    .optimize = optimize,
                    .imports = &.{
                        .{ .name = "skia", .module = skia_mod },
                    },
                }),
            });
            examples_step.dependOn(&exe.step);

            const run_exe = b.addRunArtifact(exe);
            run_exe.addPassthruArgs();
            const run_step = b.step(b.fmt("run-{s}", .{ex.name}), ex.desc);
            run_step.dependOn(&run_exe.step);
        }

        // Benchmark
        const bench_exe = b.addExecutable(.{
            .name = "skia-bench",
            .root_module = b.createModule(.{
                .root_source_file = b.path("tests/benchmark.zig"),
                .target = target,
                .optimize = .fast,
                .imports = &.{
                    .{ .name = "skia", .module = skia_mod },
                },
            }),
        });
        const run_bench = b.addRunArtifact(bench_exe);
        run_bench.addPassthruArgs();
        b.step("bench", "Run ReleaseFast rendering & math benchmarks").dependOn(&run_bench.step);
    } else {
        const missing = b.addFail(b.fmt(
            "Skia manifest not found in '{s}'. Run `python3 scripts/skia.py build` or pass `-Dskia-lib-dir=<dir>`.",
            .{skia_lib_dir},
        ));
        b.step("examples", "Build all curated examples").dependOn(&missing.step);
    }

    // Convenience step: invoke scripts/skia.py build
    const build_skia_cmd = b.addSystemCommand(&.{ "python3", "scripts/skia.py", "build", "--profile", skia_profile });
    b.step("build-skia", "Fetch and build Skia + C bridge via GN/Ninja").dependOn(&build_skia_cmd.step);

    const build_bridge_cmd = b.addSystemCommand(&.{ "python3", "scripts/skia.py", "build", "--profile", skia_profile, "--bridge-only", "--skip-deps" });
    b.step("build-bridge", "Incremental C++ bridge rebuild (fast)").dependOn(&build_bridge_cmd.step);

    const fmt_step = b.addFmt(.{
        .paths = b.pathList(&.{ "build.zig", "src", "tests", "examples" }),
        .check = true,
    });
    b.step("fmt-check", "Check Zig formatting").dependOn(&fmt_step.step);
}
