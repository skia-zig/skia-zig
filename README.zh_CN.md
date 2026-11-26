# skia-zig

[English](README.md) | [简体中文](README.zh_CN.md)

高性能、惯用风格、零外部 Zig 依赖的 **Skia Zig 0.17+ 绑定**。

## 核心能力

- **Core 2D 与 PathOps**：纯 Zig 数学与颜色类型（ABI 编译期校验）、`Surface`、`Canvas`、`Paint`、`Path` / `PathBuilder` / `PathOps`、`Image`、`Bitmap`、`Pixmap`、`Region`、`Picture`、`Vertices` 与可编程 `SkMesh`。
- **Effects、SkSL 与 HDR**：渐变（支持 OKLab/OKLCH）、`ColorFilter`、`MaskFilter`、`ImageFilter`、`PathEffect`、`Blender`、SkSL `RuntimeEffect` 与 HDR `Gainmap`。
- **文字与富文本排版**：`FontMgr`、`Typeface`、`Font`、`TextBlob`、HarfBuzz + ICU `Shaper` 及 `SkParagraph`。
- **文档、矢量与动效**：多页 `PDF`（支持 PDF/UA）、`SVG` DOM 与导出、`Skottie`（Lottie）及 PNG / JPEG / WebP（含动图）编解码。
- **GPU 双后端**：同时支持 **Ganesh**（`skia.gpu`：Metal / OpenGL / Vulkan）与新一代 **Graphite**（`skia.graphite`：Metal / Vulkan、多线程 `Recorder` / `Recording`、`PrecompileContext`）。

## 快速开始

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

## 构建与运行

```bash
# 拉取并构建锁定版本的 Skia（chrome/m156）与 C Bridge
python3 scripts/skia.py build

# 运行测试、示例与性能基准
zig build test
zig build examples
zig build run-showcase -- showcase.png
zig build run-gpu_graphite -- gpu_graphite.png
zig build bench
```

使用预编译包（无需本地编译 C++）：

```bash
python3 scripts/skia.py package --out dist/skia-prebuilt
zig build test -Dskia-lib-dir=dist/skia-prebuilt
```

## 文档

- [架构设计](docs/ARCHITECTURE.md) · [升级 Skia 指南](docs/UPGRADE.md) · [开发进度](docs/PROGRESS.md)

## 许可证

MIT — Copyright (c) 2026 Dacheng Gao，详见 [LICENSE](LICENSE)。
