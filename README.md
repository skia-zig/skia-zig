# skia-zig

[English](README.md) | [简体中文](README.zh_CN.md)

Idiomatic, high-performance **Skia bindings for Zig 0.17+** with zero external Zig dependencies.

## Highlights

- **Core 2D & PathOps**: Pure-Zig math & color types (ABI-verified), `Surface`, `Canvas`, `Paint`, `Path` / `PathBuilder` / `PathOps`, `Image`, `Bitmap`, `Pixmap`, `Region`, `Picture`, `Vertices`, and programmable `SkMesh`.
- **Effects, SkSL & HDR**: Gradients (incl. OKLab/OKLCH), `ColorFilter`, `MaskFilter`, `ImageFilter`, `PathEffect`, `Blender`, SkSL `RuntimeEffect`, and HDR `Gainmap`.
- **Text & Rich Layout**: `FontMgr`, `Typeface`, `Font`, `TextBlob`, HarfBuzz + ICU `Shaper`, and `SkParagraph`.
- **Documents & Animation**: Multi-page `PDF` (incl. PDF/UA), `SVG` DOM & export, `Skottie` (Lottie), and PNG / JPEG / WebP (incl. Animated WebP) codecs.
- **GPU Backends**: Both **Ganesh** (`skia.gpu`: Metal, OpenGL, Vulkan) and next-gen **Graphite** (`skia.graphite`: Metal, Vulkan, multi-threaded `Recorder` / `Recording`, `PrecompileContext`).

## Quick Start

```zig
const skia = @import("skia");

pub fn render() !void {
    var surface = try skia.Surface.makeRasterN32Premul(800, 500);
    defer surface.deinit();

    const canvas = surface.canvas();
    canvas.clear(.white);

    var paint = skia.Paint.init(.{
        .color = .fromRgb(0x25, 0x63, 0xEB),
        .anti_alias = true,
    });
    defer paint.deinit();

    canvas.drawRoundRect(.fromXYWH(40, 40, 240, 140), 16, 16, paint);
}
```

## Build & Run

```bash
# Build pinned Skia (chrome/m156) + C bridge
python3 scripts/skia.py build

# Run tests, examples, and benchmarks
zig build test
zig build examples
zig build run-showcase -- showcase.png
zig build run-gpu_graphite -- gpu_graphite.png
zig build bench
```

Prebuilt distribution (skip C++ build):

```bash
python3 scripts/skia.py package --out dist/skia-prebuilt
zig build test -Dskia-lib-dir=dist/skia-prebuilt
```

## Docs

- [Architecture](docs/ARCHITECTURE.md) · [Upgrading Skia](docs/UPGRADE.md) · [Progress](docs/PROGRESS.md)

## License

MIT — Copyright (c) 2026 Dacheng Gao. See [LICENSE](LICENSE).
