# skia-zig

[English](README.md) | [简体中文](README.zh_CN.md)

[![Zig 0.17+](https://img.shields.io/badge/Zig-0.17%2B-f7a41d?logo=zig&logoColor=white)](https://ziglang.org/)
[![Skia chrome/m156](https://img.shields.io/badge/Skia-chrome%2Fm156-2563eb)](skia.lock.json)
[![License: MIT](https://img.shields.io/badge/License-MIT-10b981.svg)](LICENSE)

**Idiomatic, high-performance Skia bindings for Zig 0.17+** — full-featured 2D graphics, rich typography, vector documents, and modern GPU rendering with **zero external Zig dependencies**.

Build UI frameworks, charts, PDF/SVG generators, Lottie renderers, and hardware-accelerated graphics engines straight from native Zig — **no `translate-c`, no code-gen bureaucracy, no GC**.

<p align="center">
  <img src="docs/assets/showcase.png" alt="skia-zig rendered examples: Core 2D & SkSL, multi-threaded Metal Graphite GPU, SkParagraph typography, SVG DOM, and Skottie animation" width="100%" />
  <br />
  <sub>Rendered directly by <code>examples/showcase.zig</code>, <code>examples/gpu_graphite.zig</code>, <code>examples/paragraph.zig</code>, <code>examples/svg_render.zig</code>, and <code>examples/skottie_render.zig</code>.</sub>
</p>

---

## Why skia-zig?

- **Hand-crafted thin C ABI, zero external Zig deps**: Domain-split C++20 bridge (`csrc/`) paired with exact Zig `extern` bindings (`src/c.zig`) and compile-time two-way layout assertions (`static_assert` in C++ + `comptime` checks in Zig) — no Python AST generators and no `translate-c`.
- **Zero-FFI pure-Zig math & color**: `Point`, `Rect`, `RRect`, `Matrix`, `M44`, `Color`, and `Color4f` are ABI-identical pure Zig value types that inline directly on the hot path and work at `comptime`.
- **Clear ownership, zero hot-path `try` noise**: Four explicit ownership models — stack values, owned handles (`init`/`deinit`), ref-counted handles (`ref`/`clone`/`deinit`), and borrowed views (`Canvas`/`Pixmap`). Regular setters and draw calls return `void` or values directly.
- **Full Skia stack + dual GPU backends**: Covers Core 2D, PathOps, SkSL, HDR Gainmap, HarfBuzz/ICU `SkParagraph`, PDF/UA, SVG DOM, Skottie, and both **Ganesh** (`skia.gpu`: Metal, OpenGL, Vulkan) and next-gen **Graphite** (`skia.graphite`: Metal, Vulkan, multi-threaded `Recorder`, `PrecompileContext`).
- **Pinned upstream & prebuilt distribution**: Single-source pinning in [skia.lock.json](skia.lock.json) (`chrome/m156`), fast incremental bridge rebuilds (`zig build build-bridge`), and self-describing `manifest.json` prebuilt bundles (`-Dskia-lib-dir=...`) so downstream projects can skip building Skia C++ completely.

> **Scope note:** `skia-zig` provides direct, low-level bindings to Skia's rendering, text, document, and GPU engines. If you need a high-level declarative engine for auto-paginated reports and invoices, see [pagine](https://github.com/pagine-pdf/pagine) (powered by `skia-zig`).

---

## Try It in 30 Seconds

### Prerequisites

- **Zig 0.17+** (`minimum_zig_version = "0.17.0"`)
- **Pure-Zig math & color tests (`zig build test-math`)** require **zero external dependencies**.
- **Building Skia from source**: Python 3, Ninja, Clang (and on Linux: `libfontconfig1-dev`, `libfreetype-dev`, `libgl1-mesa-dev`). Alternatively, pass `-Dskia-lib-dir=<dir>` to link a prebuilt archive bundle and skip C++ compilation entirely.

### Run Locally

```bash
# 1. Verify the pure-Zig math & color core (no Skia link required)
zig build test-math

# 2. Fetch & build pinned Skia (chrome/m156) + C bridge
python3 scripts/skia.py build

# 3. Run the full test suite and render curated examples
zig build test
zig build run-showcase -- /tmp/showcase.png
zig build run-gpu_graphite -- /tmp/gpu_graphite.png
```

Package or consume a prebuilt bundle (skip C++ build in downstream projects or CI):

```bash
python3 scripts/skia.py package --out dist/skia-prebuilt
zig build test -Dskia-lib-dir=dist/skia-prebuilt
```

---

## Quick Start

### 1. Add `skia-zig` to your project

`build.zig.zon`:

```zig
.{
    .name = .my_app,
    .version = "0.1.0",
    .minimum_zig_version = "0.17.0",
    .dependencies = .{
        .skia = .{
            .path = "../skia-zig", // or fetch a pinned release URL via `zig fetch`
        },
    },
    .paths = .{ "build.zig", "build.zig.zon", "src" },
}
```

`build.zig`:

```zig
const skia_dep = b.dependency("skia", .{
    .target = target,
    .optimize = optimize,
    // Point to your prebuilt or locally built Skia archive directory (with manifest.json):
    // .@"skia-lib-dir" = "/path/to/skia-prebuilt",
});
exe.root_module.addImport("skia", skia_dep.module("skia"));
```

### 2. Render shapes & export a PNG

```zig
const std = @import("std");
const skia = @import("skia");

pub fn main(init: std.process.Init) !void {
    var surface = try skia.Surface.makeRasterN32Premul(800, 500);
    defer surface.deinit();

    const canvas = surface.canvas();
    canvas.clear(.fromRgb(0x0F, 0x17, 0x2A));

    const colors = [_]skia.Color4f{
        .fromColor(.fromRgb(0x38, 0xBD, 0xF8)),
        .fromColor(.fromRgb(0x25, 0x63, 0xEB)),
    };
    var shader = skia.Shader.makeLinearGradient(.init(40, 40), .init(360, 220), &colors, null, .clamp, null).?;
    defer shader.deinit();

    var paint = skia.Paint.init(.{
        .shader = shader,
        .anti_alias = true,
    });
    defer paint.deinit();

    canvas.drawRoundRect(.fromXYWH(40, 40, 320, 180), 20, 20, paint);

    var snapshot = try surface.makeImageSnapshot();
    defer snapshot.deinit();
    var png = try snapshot.encodePng(null, 6);
    defer png.deinit();

    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = "hello.png", .data = png.bytes() });
}
```

### 3. SkSL `RuntimeEffect` & Multi-threaded Graphite GPU

```zig
// Compile & run a custom SkSL procedural shader
var compiled = skia.RuntimeEffect.makeForShader(
    \\uniform float2 uCenter;
    \\half4 main(float2 p) {
    \\    float ring = 0.5 + 0.5 * sin(length(p - uCenter) * 0.16);
    \\    return half4(mix(float3(0.22, 0.74, 0.97), float3(0.95, 0.38, 0.65), ring), 1.0);
    \\}
);
defer compiled.deinit();
const effect = switch (compiled) { .ok => |e| e, .err => return error.SkslFailed };
const uniforms = extern struct { cx: f32, cy: f32 }{ .cx = 200, .cy = 200 };
var sksl_shader = effect.makeShader(std.mem.asBytes(&uniforms), &.{}, null).?;
defer sksl_shader.deinit();

// Record GPU commands on a Graphite Recorder (safe to run per worker thread) and submit
var ctx = try skia.graphite.Context.makeMetalDefault(.{ .internal_multisample_count = 4 });
defer ctx.deinit();
var rec = try ctx.makeRecorder(.{});
defer rec.deinit();
var gpu_surf = try rec.makeRenderTarget(.makeRgba8888(512, 512, .premul), false, null, "frame");
defer gpu_surf.deinit();
gpu_surf.canvas().clear(.fromRgb(0x0B, 0x11, 0x20));
var recording = rec.snap().?;
defer recording.deinit();
_ = ctx.insertRecording(.{ .recording = recording });
_ = ctx.submit(true);
```

---

## Feature Overview

| Area | Capabilities |
| --- | --- |
| **Core 2D & PathOps** | Pure-Zig ABI-verified math (`Point`, `Rect`, `RRect`, `Matrix`, `M44`, `Color`, `Color4f`), `Surface`, `Canvas` (`saveLayerRec`, `drawAtlas`, `drawPatch`, `drawImageLattice`, `drawShadow`), `Paint`, `Path` / `PathBuilder` / `PathOps` / `PathIter` / `ContourMeasure`, `Region`, `Picture` (with embedded-image serialization), `Vertices`, programmable `SkMesh` (`MeshSpec` + `Canvas.drawMesh`) |
| **Effects, SkSL & HDR** | Gradients (Linear, Radial, Two-Point Conical, Sweep; CSS Color 4 OKLab / OKLCH), `ColorFilter`, `MaskFilter`, `ImageFilter` (Blur, DropShadow, Lighting, Morphology, Compose), `PathEffect`, `Blender`, SkSL `RuntimeEffect` (with reflection & `RuntimeShaderBuilder`), `ColorSpace`, HDR `Gainmap` (ISO 21496-1 `GainmapInfo` + `Shader.makeGainmap`) |
| **Text & Rich Typography** | `FontMgr`, `Typeface` (variable axes, PostScript name, kerning, serialization), `Font`, `TextBlob`, HarfBuzz + ICU `Shaper` (OpenType feature ranges), full `SkParagraph` (`FontCollection`, `ParagraphBuilder`, multi-line layout, CJK / RTL / BiDi, hit-testing, `getLinePath`, `visit`, `GlyphCluster`) |
| **Documents, Vector & Animation** | Multi-page vector `PDF` (PDF/A, PDF/UA `StructureElementNode`, Outline bookmarks), `SVG` DOM (`SvgDom`) & vector export (`SvgCanvas`), `Skottie` Lottie animation (`SlotManager`, `MarkerObserver`), shared `ResourceProvider` (File / DataURI / Caching / Memory) |
| **GPU Backends** | **Ganesh** (`skia.gpu`: Metal, OpenGL w/ custom loader, Vulkan, `BackendTexture`, MSAA resolve, YUV420 upload, async readback, `ContextOptions` + `PersistentCache`) & **Graphite** (`skia.graphite`: Metal, Vulkan, multi-threaded `Recorder` / `Recording`, `PrecompileContext` + fine-grained `PaintOptions`, `PersistentPipelineStorage`, `PromiseTextureFrom`, `BackendSemaphore`, `CAMetalLayer`) |
| **Codecs & Pixels** | `Image`, `Bitmap`, `Pixmap`, PNG / JPEG / WebP (including Animated WebP encoding/decoding and incremental decoding), `Image.makeColorSpace` / `reinterpretColorSpace`, `Surface.asyncRescaleAndReadPixels` |

### Platform & Backend Status

| Target | CPU / Text / Docs | GPU Backends | Verification |
| --- | --- | --- | --- |
| `aarch64-macos` | Full suite | Metal Ganesh & Metal Graphite (+ Precompile) | Verified locally & in CI (`macos-15`) |
| `x86_64-linux` | Full suite (FontConfig + FreeType) | OpenGL (`makeGlAssembled`) & Vulkan (Ganesh / Graphite) | Build & CPU suite in CI (`ubuntu-24.04`); hardware GPU tests pending |
| `x86_64-windows` | DirectWrite path prepared | Vulkan path prepared | Hardware verification pending |

---

## Architecture, Ownership & Performance

Built for predictable native performance and zero memory leaks (verified with Zig 0.17 `std.heap.SafeAllocator` and `-Wall -Wextra -Werror` C++20 bridge with `-fno-exceptions -fno-rtti`):

| Ownership Class | Examples | Lifecycle |
| --- | --- | --- |
| **Value** | `Point`, `Rect`, `RRect`, `Matrix`, `M44`, `Color`, `Color4f`, `FontMetrics` | Stack-copied `extern struct`; no `deinit` |
| **Owned** | `Paint`, `PathBuilder`, `Bitmap`, `Region`, `PictureRecorder`, `ParagraphBuilder` | Non-null handle; call `deinit()` once |
| **Ref-Counted** | `Surface`, `Image`, `Data`, `Shader`, `*Filter`, `Typeface`, `Paragraph`, `SvgDom`, `Context` | Backed by `sk_sp<T>`; `ref()` / `clone()` + `deinit()` (`unref`) |
| **Borrowed View** | `Canvas`, `Pixmap` | Lifetime tied to host (`Surface`, `Document`, etc.); no `deinit` |

- **API footprint**: 825 C ABI functions · 66 opaque handle types · 865 public Zig functions · 201 public Zig types/enums.
- **Benchmark reference** (`zig build bench`, ReleaseFast on Apple Silicon):
  - Pure-Zig `Matrix.mapPoint` (10M ops): **6.46 ns/op**
  - CPU Raster 512×512 (50 AA gradient rounded rects): **0.410 ms/frame**
  - Metal GPU Ganesh 512×512 MSAA4x (incl. `sync_cpu`): **2.566 ms/frame**
  - Metal GPU Graphite 512×512 MSAA4x (incl. `sync_cpu`): **2.283 ms/frame**

---

## Development Commands & Examples

```bash
zig build test-math                              # Pure-Zig math & color unit tests (no Skia needed)
zig build test                                   # Full unit + Skia integration & SafeAllocator leak tests
zig build examples                               # Build all 7 curated examples
zig build run-showcase -- /tmp/showcase.png      # Core 2D, PathOps, DropShadow, SkSL, text
zig build run-paragraph -- /tmp/paragraph.png    # Multi-line SkParagraph + HarfBuzz + ICU
zig build run-pdf_report -- /tmp/report.pdf      # Multi-page vector PDF report
zig build run-svg_render -- /tmp/svg.png         # SVG export + SkSVGDOM rasterization
zig build run-skottie_render -- /tmp/lottie.png  # Skottie (Lottie) frame rendering
zig build run-gpu_metal -- /tmp/metal.png        # Offscreen Metal Ganesh GPU rendering
zig build run-gpu_graphite -- /tmp/graphite.png  # Multi-threaded Metal Graphite + Precompile
zig build bench                                  # ReleaseFast math, CPU, Ganesh & Graphite benchmarks
zig build build-skia                             # Fetch & build Skia + C bridge via GN/Ninja
zig build build-bridge                           # Fast incremental rebuild of C++ bridge only
zig build fmt-check                              # Check Zig formatting
```

---

## Documentation & FAQ

| Resource | Best for |
| --- | --- |
| [Architecture & Design (中文)](docs/ARCHITECTURE.md) | Layered architecture, C ABI boundary, ownership & error model |
| [Upgrading Skia (中文)](docs/UPGRADE.md) | Checking upstream milestones, bumping `skia.lock.json`, ABI versioning |
| [Progress & Milestones (中文)](docs/PROGRESS.md) | Completed phases, verified test & benchmark logs, platform checklist |
| [examples/](examples/) | 7 concise, runnable end-to-end programs across 2D, text, PDF, SVG, Skottie, and GPU |

**Common Questions**

- **`Skia manifest not found` during `zig build`?** Run `python3 scripts/skia.py build` to build Skia locally into `.skia/out/<arch>-<os>-release`, or pass `-Dskia-lib-dir=/path/to/skia-prebuilt` pointing to a directory containing the static archives and `manifest.json`. To test pure-Zig math without Skia, run `zig build test-math`.
- **Iterating on `csrc/` feels slow?** Run `zig build build-bridge` (or `python3 scripts/skia.py build --bridge-only --skip-deps`) to incrementally recompile only `libskia_zig_c.a` in seconds without touching Skia's core archives.
- **How do I avoid compiling Skia in every downstream repo or CI job?** Run `python3 scripts/skia.py package --out dist/skia-prebuilt` once, archive/cache that directory, and pass `.@"skia-lib-dir"` in `build.zig` or `-Dskia-lib-dir=...` on the CLI.
- **How do I update to a newer Skia milestone?** Run `python3 scripts/skia.py check-updates` followed by `python3 scripts/skia.py upgrade --milestone chrome/mNNN` and `python3 scripts/skia.py build`; see [docs/UPGRADE.md](docs/UPGRADE.md).

---

## License

MIT — Copyright (c) 2026 Dacheng Gao. See [LICENSE](LICENSE).
