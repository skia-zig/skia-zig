# skia-zig

[English](README.md) | [简体中文](README.zh_CN.md)

Full-featured, high-performance, zero-external-Zig-dependency **Skia bindings for Zig 0.17+**.

## Features

- **Pure-Zig Zero-Overhead Math & Color**: `Point`, `IPoint`, `Point3`, `Size`, `ISize`, `Rect`, `IRect`, `RRect`, `Matrix`, `M44`, `RSXform`, `Color` (endian-independent `packed struct(u32)`), `Color4f`, and `ColorSpace` (sRGB, Linear sRGB, Display P3, Rec. 2020, custom RGB/ICC) — ABI-verified against Skia at compile time via C++ `static_assert` and Zig `comptime` checks.
- **Core 2D & PathOps**: `Graphics` global cache control, `Surface` (including `asyncRescaleAndReadPixels`), `Canvas` (borrowed view, no `deinit` required; `saveLayerRec`, `drawImageLattice`, `drawAtlas`, `drawPatch`, `drawImageNine`, `drawShadow`, `clipShader`, PDF link annotations), `OwnedCanvas`, `Paint` (structured initialization + zero-error hot-path setters), `Path` (`fromSvgString`/`toSvgString`, `fillWithPaint`) / `PathBuilder` / `PathIter` / `PathMeasure` / `ContourMeasure` / `PathOps`, `Region`, `Image`, `Bitmap`, `Pixmap` (including `scalePixels`), and `SamplingOptions`.
- **Effects, SkSL & HDR**: `Shader` (Linear / Radial / Two-Point Conical / Sweep gradients with CSS Color 4 OKLab/OKLCH/HSL/DisplayP3 interpolation, Perlin Fractal Noise / Turbulence, HDR `GainmapInfo` ISO 21496-1 & `Shader.makeGainmap`), full `ColorFilter`, `MaskFilter`, full `ImageFilter` suite (including 6× 3D Lighting & RuntimeShader), `PathEffect` (+ `filterPath`), `Blender`, programmable SkSL `RuntimeEffect` (`RuntimeShaderBuilder` + heterogeneous `RuntimeChild`), and custom programmable 2D `SkMesh` (`MeshSpec` / `MeshVertexBuffer` / `MeshIndexBuffer` / `Mesh` + `Canvas.drawMesh`).
- **Codecs & Recording**: PNG / JPEG / WebP encoding & decoding (including multi-frame Animated WebP encode/decode, EXIF orientation, scaled decode, and incremental decode; + GIF / BMP / ICO decoding), `Picture` / `PictureRecorder` (including full-fidelity `serializeWithImages` / `deserializeEx` via `SkSerialProcs`/`SkDeserialProcs`), `Image.makeColorSpace` / `reinterpretColorSpace`, `Surface.makeSurface`, and `Vertices`.
- **Text, Shaper & Rich Typography**: `FontMgr` (CoreText / FontConfig+FreeType / DirectWrite), `FontStyleSet`, `Typeface` (OpenType tables, variation axes & cloning, serialization, PostScript name, kerning), `Font`, `FontMetrics`, `TextBlob` & `TextBlobBuilder`, direct HarfBuzz+ICU `Shaper` (with OpenType feature ranges), plus `SkParagraph` rich text & editor APIs (shadows, OpenType features, `StrutStyle`, inline placeholders, `getRectsForRange`, `getLineMetrics`, `getLinePath`, `GlyphClusterInfo`, `visit`, and dynamic style updates).
- **Documents & Vector Graphics**: Multi-page vector `PDF Document` export (metadata, `DateTime`, `lang`, compression levels, PDF/UA `StructureElementNode` + `Outline`, `setNodeId`), shared `ResourceProvider` (File / DataURI / Caching / Memory), `SkSVGDOM` (with HarfBuzz+ICU text shaping, `intrinsicSize`, node lookup & `renderNode`), and `SkSVGCanvas` XML export.
- **Skottie**: Lottie JSON vector animation parsing (`ResourceProvider`, `MarkerObserver`, `BuilderFlags`), frame-accurate seeking with dirty-rect invalidation (`seekWithInvalidation`), and dynamic property/image overrides via `SlotManager`.
- **GPU Acceleration (Ganesh & Graphite)**:
  - **Ganesh (`skia.gpu`)**: `DirectContext` (`ContextOptions` with `SkExecutor` thread pool & `PersistentCache`, resource cache control, `BackendTexture`, `wrapBackendTexture`, `surfaceGetBackendTexture`, `surfaceResolveMsaa`, `borrowTextureAsImage`, `adoptTextureAsImage`, `uploadImage`, planar YUV `makeImageFromYuvaPixmaps`) with macOS Metal offscreen & swapchain (`wrapCAMetalLayer`, `wrapMTKView`, `presentMetalDrawable`), OpenGL (`makeGlAssembled` / `wrapGlFramebuffer` / `BackendTexture.makeGl`), and Vulkan (`makeVulkan` / `BackendTexture.makeVulkan`).
  - **Graphite (`skia.graphite`)**: Next-gen GPU backend with Metal & Vulkan `Context` (`SkExecutor` parallel pipeline compilation + `PersistentPipelineStorage` + `PipelineCachingCallback`), multi-threaded `Recorder` / `Recording` command recording, deferred canvas replay (`makeDeferredCanvas`), `BackendSemaphore` wait/signal sync, `TextureInfo` / `BackendTexture` (Metal & Vulkan) & `CAMetalLayer` wrapping, zero-copy `PromiseTextureFrom`, `surfaceAsImage` / `surfaceAsImageCopy`, GPU `makeImageWithFilter`, planar YUV420 upload & async readback, fine-grained `PrecompileContext` + `PaintOptions` (`PrecompileShader` / `PrecompileColorFilter` / `PrecompileImageFilter` / `PrecompileBlender`), and ergonomic sync readback / PNG encoding helpers.

## Quick Start

```zig
const skia = @import("skia");

pub fn render() !void {
    var surface = try skia.Surface.makeRasterN32Premul(800, 500);
    defer surface.deinit();

    const canvas = surface.canvas(); // borrowed view, no deinit needed
    canvas.clear(.white);

    var paint = skia.Paint.init(.{
        .color = .fromRgb(0x25, 0x63, 0xEB),
        .anti_alias = true,
    });
    defer paint.deinit();

    canvas.drawRoundRect(.fromXYWH(40, 40, 240, 140), 16, 16, paint);
}
```

### Build & Run

```bash
# 1. Fetch pinned Skia (chrome/m156) and build static libraries + C bridge via GN & Ninja
python3 scripts/skia.py build

# 2. Run unit and integration tests
zig build test

# 3. Build and run curated examples
zig build examples
zig build run-showcase -- showcase.png
zig build run-paragraph -- paragraph.png
zig build run-pdf_report -- report.pdf
zig build run-svg_render -- svg_render.png
zig build run-skottie_render -- skottie_frame.png
zig build run-gpu_metal -- gpu_metal.png
zig build run-gpu_graphite -- gpu_graphite.png

# 4. Run ReleaseFast benchmarks
zig build bench
```

Using prebuilt Skia archives (zero C++ build required):

```bash
python3 scripts/skia.py package --out dist/skia-prebuilt
zig build test -Dskia-lib-dir=dist/skia-prebuilt
```

### Tracking Upstream Skia

```bash
python3 scripts/skia.py check-updates
python3 scripts/skia.py upgrade --milestone chrome/m157
python3 scripts/skia.py build
```

## Documentation

- [Architecture Design (中文)](docs/ARCHITECTURE.md)
- [Upstream Skia Upgrade Guide (中文)](docs/UPGRADE.md)
- [Progress & Handoff Log (中文)](docs/PROGRESS.md)

## License

MIT License — Copyright (c) 2026 Dacheng Gao. See [LICENSE](LICENSE).
