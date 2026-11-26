# skia-zig

[English](README.md) | [简体中文](README.zh_CN.md)

全功能、高性能、零外部 Zig 依赖的 **Skia Bindings for Zig 0.17+**。

## 特性覆盖

- **纯 Zig 零开销数学与颜色**：`Point`、`IPoint`、`Point3`、`Size`、`ISize`、`Rect`、`IRect`、`RRect`、`Matrix`、`M44`、`RSXform`、`Color`（端序无关 `packed struct(u32)`）、`Color4f`、`ColorSpace`（sRGB / Linear sRGB / Display P3 / Rec. 2020 / 自定义 RGB 与 ICC），ABI 与 Skia 编译期双向 `static_assert` / `comptime` 校验。
- **Core 2D & PathOps**：`Graphics` 全局缓存管理、`Surface`（含 `asyncRescaleAndReadPixels` 异步缩放读回）、`Canvas`（零 `deinit` 借用视图；支持 `saveLayerRec`、`drawImageLattice`、`drawAtlas`、`drawPatch`、`drawImageNine`、`drawShadow`、`clipShader`、PDF 链接注解）、`OwnedCanvas`、`Paint`（结构化初始化 + 无冗余 `try` setter）、`Path`（含 SVG `d` 字符串互转与 `fillWithPaint` 描边转填充）/`PathBuilder`/`PathIter`/`PathMeasure`/`ContourMeasure`/`PathOps`、`Region`、`Image`、`Bitmap`、`Pixmap`（含 `scalePixels`）、`SamplingOptions`。
- **完整 Effects、SkSL 与 HDR**：`Shader`（Linear / Radial / Two-Point Conical / Sweep 渐变，支持 CSS Color 4 OKLab/OKLCH/HSL/DisplayP3 插值空间；Perlin 噪声；HDR `GainmapInfo` ISO 21496-1 与 `Shader.makeGainmap`）、完整 `ColorFilter`、`MaskFilter`、完整 `ImageFilter` 家族（含 6 种 3D 光照与 RuntimeShader）、`PathEffect`（+ `filterPath`）、`Blender`、支持反射/异构 `RuntimeChild`/`RuntimeShaderBuilder` 的 SkSL `RuntimeEffect`，以及可编程自定义 2D 网格 `SkMesh`（`MeshSpec` / `MeshVertexBuffer` / `MeshIndexBuffer` / `Mesh` + `Canvas.drawMesh`）。
- **编解码与录制**：PNG / JPEG / WebP 编解码（支持多帧 Animated WebP 编解码、EXIF 方向、缩放解码与增量解码；另支持 GIF / BMP / ICO 解码）、`Picture` / `PictureRecorder`（含基于 `SkSerialProcs`/`SkDeserialProcs` 的全保真 `serializeWithImages` / `deserializeEx`）、`Image.makeColorSpace` / `reinterpretColorSpace`、`Surface.makeSurface`、`Vertices`。
- **文字、Shaper 与富文本排版**：`FontMgr`（CoreText / FontConfig+FreeType / DirectWrite）、`FontStyleSet`、`Typeface`（OpenType 表读取、可变字体轴查询与克隆、序列化、PostScriptName、Kerning）、`Font`、`FontMetrics`、`TextBlob` / `TextBlobBuilder`、支持 OpenType Feature 的 HarfBuzz+ICU `Shaper`，以及 `SkParagraph` 富文本与编辑器 API（阴影、OpenType 特性、`StrutStyle`、内联占位符、`getRectsForRange`、`getLineMetrics`、`getLinePath`、`GlyphClusterInfo`、`visit` 与动态样式更新）。
- **文档与矢量**：多页矢量 `PDF Document` 导出（元数据、`DateTime`、`lang`、压缩级别、PDF/UA `StructureElementNode` 标签树与 `Outline` 目录、`setNodeId`）、共享 `ResourceProvider`（File / DataURI / Caching / Memory）、`SkSVGDOM`（内置 HarfBuzz+ICU 文字塑形、`intrinsicSize`、按 ID 查找与 `renderNode` 渲染）及 `SkSVGCanvas` XML 导出。
- **Skottie**：Lottie JSON 矢量动画解析（支持 `ResourceProvider`、`MarkerObserver`、`BuilderFlags`）、带脏区返回的逐帧定位（`seekWithInvalidation`）与 `SlotManager` 动态属性/图片插槽覆盖。
- **GPU 硬件加速（Ganesh & Graphite 双后端）**：
  - **Ganesh（`skia.gpu`）**：`DirectContext`（支持 `ContextOptions`：`SkExecutor` 线程池、`PersistentCache` 回调与缓存策略；资源缓存控制、`BackendTexture`、`wrapBackendTexture`、`surfaceGetBackendTexture`、`surfaceResolveMsaa`、`borrowTextureAsImage`、`adoptTextureAsImage`、`uploadImage`、多平面 YUV 视频帧 `makeImageFromYuvaPixmaps`），支持 macOS Metal 离屏与窗口 Swapchain（`wrapCAMetalLayer` / `wrapMTKView` / `presentMetalDrawable`）、OpenGL（`makeGlAssembled` / `wrapGlFramebuffer` / `BackendTexture.makeGl`）与 Vulkan（`makeVulkan` / `BackendTexture.makeVulkan`）。
  - **Graphite（`skia.graphite`）**：新一代 GPU 后端，支持 Metal / Vulkan `Context`（含 `SkExecutor` 并行管线编译、`PersistentPipelineStorage` 持久化与 `PipelineCachingCallback`）、多线程 `Recorder` / `Recording` 并行录制、`makeDeferredCanvas` 延迟重放、`BackendSemaphore` 同步、`TextureInfo` / `BackendTexture`（Metal & Vulkan）与 `CAMetalLayer` 包装、零拷贝 `PromiseTextureFrom`、`surfaceAsImage` / `surfaceAsImageCopy`、GPU `makeImageWithFilter`、YUV420 上传与异步回读、细粒度 `PrecompileContext` + `PaintOptions`（`PrecompileShader` / `PrecompileColorFilter` / `PrecompileImageFilter` / `PrecompileBlender`）组合预编译，以及开箱即用的同步读回与 PNG 编码封装。

## 快速开始

```zig
const skia = @import("skia");

pub fn render() !void {
    var surface = try skia.Surface.makeRasterN32Premul(800, 500);
    defer surface.deinit();

    const canvas = surface.canvas(); // 借用视图，无需 deinit
    canvas.clear(.white);

    var paint = skia.Paint.init(.{
        .color = .fromRgb(0x25, 0x63, 0xEB),
        .anti_alias = true,
    });
    defer paint.deinit();

    canvas.drawRoundRect(.fromXYWH(40, 40, 240, 140), 16, 16, paint);
}
```

### 构建与运行

```bash
# 1. 拉取锁定版本的 Skia（chrome/m156）并通过 GN + Ninja 构建全模块静态库
python3 scripts/skia.py build

# 2. 运行全部单元测试与集成测试
zig build test

# 3. 构建并运行精选示例
zig build examples
zig build run-showcase -- showcase.png
zig build run-paragraph -- paragraph.png
zig build run-pdf_report -- report.pdf
zig build run-svg_render -- svg_render.png
zig build run-skottie_render -- skottie_frame.png
zig build run-gpu_metal -- gpu_metal.png
zig build run-gpu_graphite -- gpu_graphite.png

# 4. 运行 ReleaseFast 性能基准
zig build bench
```

使用预编译产物（零 C++ 编译）：

```bash
python3 scripts/skia.py package --out dist/skia-prebuilt
zig build test -Dskia-lib-dir=dist/skia-prebuilt
```

### 跟进 Skia 上游版本

```bash
python3 scripts/skia.py check-updates
python3 scripts/skia.py upgrade --milestone chrome/m157
python3 scripts/skia.py build
```

## 文档

- [架构设计](docs/ARCHITECTURE.md)
- [Skia 上游定期升级指南](docs/UPGRADE.md)
- [工作进度与交接存档](docs/PROGRESS.md)

## 许可证

MIT License — Copyright (c) 2026 Dacheng Gao，详见 [LICENSE](LICENSE)。
