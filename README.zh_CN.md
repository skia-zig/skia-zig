# skia-zig

[English](README.md) | [简体中文](README.zh_CN.md)

[![Zig 0.17+](https://img.shields.io/badge/Zig-0.17%2B-f7a41d?logo=zig&logoColor=white)](https://ziglang.org/)
[![Skia chrome/m156](https://img.shields.io/badge/Skia-chrome%2Fm156-2563eb)](skia.lock.json)
[![License: MIT](https://img.shields.io/badge/License-MIT-10b981.svg)](LICENSE)

面向 **Zig 0.17+** 的全功能、高性能、惯用风格 **Skia 绑定**，零外部 Zig 包依赖。

直接用原生 Zig 构建 UI 框架、图表可视化、PDF / SVG 文档生成、Lottie 动效与 GPU 硬件加速渲染引擎——**不依赖 `translate-c`、无代码生成器官僚体系、零 GC 开销**。

<p align="center">
  <img src="docs/assets/showcase.png" alt="skia-zig 示例渲染效果：Core 2D 与 SkSL、多线程 Metal Graphite GPU、SkParagraph 富文本排版、SVG DOM 与 Skottie 动画" width="100%" />
  <br />
  <sub>以上画面直接由 <code>examples/showcase.zig</code>、<code>examples/gpu_graphite.zig</code>、<code>examples/paragraph.zig</code>、<code>examples/svg_render.zig</code> 与 <code>examples/skottie_render.zig</code> 实时渲染输出。</sub>
</p>

---

## 为什么选择 skia-zig？

- **手写薄 C ABI，零外部 Zig 依赖**：按功能域拆分的 C++20 桥接层（`csrc/`）配合手写精确 Zig `extern` 声明（`src/c.zig`），通过 C++ `static_assert` 与 Zig `comptime` 双向锁死跨边界结构体布局——彻底告别 Python AST 生成器与 `translate-c`。
- **纯 Zig 零 FFI 数学与色彩计算**：`Point`、`Rect`、`RRect`、`Matrix`、`M44`、`Color`、`Color4f` 为与 Skia ABI 完全同构的纯 Zig 值类型，热路径直接内联且支持 `comptime`。
- **所有权清晰，热路径无满屏 `try`**：严格区分值类型、独占句柄（`init`/`deinit`）、引用计数句柄（`ref`/`clone`/`deinit`）与借用视图（`Canvas`/`Pixmap`）；高频 setter 与绘图调用直接返回 `void` 或值。
- **全栈能力 + Ganesh / Graphite 双 GPU 后端**：覆盖 Core 2D、PathOps、SkSL、HDR Gainmap、HarfBuzz/ICU `SkParagraph`、PDF/UA、SVG DOM、Skottie，并同时打通 **Ganesh**（`skia.gpu`：Metal / OpenGL / Vulkan）与新一代 **Graphite**（`skia.graphite`：Metal / Vulkan、多线程 `Recorder`、`PrecompileContext`）。
- **锁定上游版本 + 预编译静态库分发**：由 [skia.lock.json](skia.lock.json) 单点锁定 Skia `chrome/m156`，支持秒级增量重编 C++ Bridge（`zig build build-bridge`）及自描述 `manifest.json` 预编译分发（`-Dskia-lib-dir=...`），下游项目可直接跳过 C++ 编译。

> **定位边界**：`skia-zig` 专注于直接、低开销地暴露 Skia 底层图形、排版、文档与 GPU 引擎能力。若需要面向商业发票、研报的高级声明式自动分页文档引擎，可查看基于 `skia-zig` 构建的 [pagine](https://github.com/pagine-pdf/pagine)。

---

## 30 秒本地体验

### 环境前置

- **Zig 0.17+**（`minimum_zig_version = "0.17.0"`）
- **纯 Zig 数学与颜色单元测试（`zig build test-math`）**：**零外部依赖**，拉下代码即可直接运行。
- **从源码构建 Skia**：需安装 Python 3、Ninja、Clang（Linux 还需 `libfontconfig1-dev`、`libfreetype-dev`、`libgl1-mesa-dev`）。若已有预编译静态库包，通过 `-Dskia-lib-dir=<dir>` 指定即可完全跳过 C++ 编译。

### 立即运行

```bash
# 1. 运行纯 Zig 数学与颜色核心测试（无需链接 Skia）
zig build test-math

# 2. 拉取并构建锁定版本的 Skia（chrome/m156）与 C Bridge
python3 scripts/skia.py build

# 3. 运行全量集成测试并渲染精选示例
zig build test
zig build run-showcase -- /tmp/showcase.png
zig build run-gpu_graphite -- /tmp/gpu_graphite.png
```

打包或直接复用预编译静态库（适合下游项目与 CI）：

```bash
python3 scripts/skia.py package --out dist/skia-prebuilt
zig build test -Dskia-lib-dir=dist/skia-prebuilt
```

---

## 快速开始

### 1. 在项目中引入 `skia-zig`

`build.zig.zon`：

```zig
.{
    .name = .my_app,
    .version = "0.1.0",
    .minimum_zig_version = "0.17.0",
    .dependencies = .{
        .skia = .{
            .path = "../skia-zig", // 或通过 `zig fetch` 引入远程发布版本
        },
    },
    .paths = .{ "build.zig", "build.zig.zon", "src" },
}
```

`build.zig`：

```zig
const skia_dep = b.dependency("skia", .{
    .target = target,
    .optimize = optimize,
    // 指向包含 Skia 静态库与 manifest.json 的目录（预编译包或本地构建产物）：
    // .@"skia-lib-dir" = "/path/to/skia-prebuilt",
});
exe.root_module.addImport("skia", skia_dep.module("skia"));
```

### 2. 绘制图形并导出 PNG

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

### 3. SkSL `RuntimeEffect` 与多线程 Graphite GPU

```zig
// 编译并运行自定义 SkSL 程序化着色器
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

// 在 Graphite Recorder 上录制 GPU 绘制指令（支持多线程独立 Recorder）并提交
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

## 核心能力一览

| 维度 | 支持能力 |
| --- | --- |
| **Core 2D 与 PathOps** | 纯 Zig ABI 校验数学与色彩类型（`Point`、`Rect`、`RRect`、`Matrix`、`M44`、`Color`、`Color4f`）、`Surface`、`Canvas`（`saveLayerRec` / `drawAtlas` / `drawPatch` / `drawImageLattice` / `drawShadow`）、`Paint`、`Path` / `PathBuilder` / `PathOps` / `PathIter` / `ContourMeasure`、`Region`、`Picture`（含嵌入图全保真序列化）、`Vertices`、可编程 `SkMesh`（`MeshSpec` + `Canvas.drawMesh`） |
| **Effects、SkSL 与 HDR** | 渐变（线性 / 径向 / 双点圆锥 / 扫描，支持 CSS Color 4 OKLab / OKLCH）、`ColorFilter`、`MaskFilter`、`ImageFilter`（模糊 / 阴影 / 3D 光照 / 形态学 / 组合）、`PathEffect`、`Blender`、SkSL `RuntimeEffect`（含反射与纯 Zig `RuntimeShaderBuilder`）、`ColorSpace`、HDR `Gainmap`（ISO 21496-1 `GainmapInfo` + `Shader.makeGainmap`） |
| **文字与富文本排版** | `FontMgr`、`Typeface`（可变字体轴、PostScript 名称、字距调整、序列化）、`Font`、`TextBlob`、HarfBuzz + ICU `Shaper`（OpenType 特性范围）、完整 `SkParagraph`（`FontCollection`、`ParagraphBuilder`、多行自动换行、CJK / RTL / BiDi、命中测试、`getLinePath`、`visit`、`GlyphCluster`） |
| **文档、矢量与动效** | 多页矢量 `PDF`（PDF/A、PDF/UA `StructureElementNode` 无障碍标签、书签大纲）、`SVG` DOM（`SvgDom`）与矢量导出（`SvgCanvas`）、`Skottie` Lottie 动效（`SlotManager`、`MarkerObserver`）、统一 `ResourceProvider`（File / DataURI / Caching / Memory） |
| **GPU 双后端** | **Ganesh**（`skia.gpu`：Metal / OpenGL 自定义 Loader / Vulkan、`BackendTexture`、MSAA resolve、YUV420 上传、异步回读、`ContextOptions` + `PersistentCache`）与 **Graphite**（`skia.graphite`：Metal / Vulkan、多线程 `Recorder` / `Recording`、`PrecompileContext` + 细粒度 `PaintOptions`、`PersistentPipelineStorage`、`PromiseTextureFrom`、`BackendSemaphore`、`CAMetalLayer`） |
| **编解码与零拷贝像素** | `Image`、`Bitmap`、`Pixmap`、PNG / JPEG / WebP（含 Animated WebP 动图编解码与增量解码）、`Image.makeColorSpace` / `reinterpretColorSpace`、`Surface.asyncRescaleAndReadPixels` |

### 平台与后端支持状态

| 目标平台 | CPU / 文字 / 文档 | GPU 后端 | 验证状态 |
| --- | --- | --- | --- |
| `aarch64-macos` | 全量支持 | Metal Ganesh & Metal Graphite（含预编译） | 本机与 CI（`macos-15`）实测通过 |
| `x86_64-linux` | 全量支持（FontConfig + FreeType） | OpenGL（`makeGlAssembled`）与 Vulkan（Ganesh / Graphite） | CI（`ubuntu-24.04`）构建与 CPU 套件接入；硬件 GPU 待实机验证 |
| `x86_64-windows` | DirectWrite 路径已就绪 | Vulkan 路径已就绪 | 待实机验证 |

---

## 架构、所有权模型与性能实测

面向可预测的原生低延迟与零内存泄漏设计（C++20 桥接层 `-Wall -Wextra -Werror -fno-exceptions -fno-rtti` 零警告通过，全量测试经 Zig 0.17 `std.heap.SafeAllocator` 验证零泄漏）：

| 所有权类别 | 代表类型 | 生命周期协议 |
| --- | --- | --- |
| **值类型 (Value)** | `Point`、`Rect`、`RRect`、`Matrix`、`M44`、`Color`、`Color4f`、`FontMetrics` | 栈值复制 `extern struct`，无需 `deinit` |
| **独占对象 (Owned)** | `Paint`、`PathBuilder`、`Bitmap`、`Region`、`PictureRecorder`、`ParagraphBuilder` | 非空句柄，用完调用 `deinit()` |
| **引用计数 (Ref-Counted)** | `Surface`、`Image`、`Data`、`Shader`、`*Filter`、`Typeface`、`Paragraph`、`SvgDom`、`Context` | 底层 `sk_sp<T>`；`ref()` / `clone()` 增引用，`deinit()` 释放 |
| **借用视图 (Borrowed)** | `Canvas`、`Pixmap` | 生命周期随宿主（如 `Surface`、`Document`），无需 `deinit` |

- **API 规模**：825 个 C ABI 导出函数 · 66 个不透明句柄类型 · 865 个 Zig 公开函数 · 201 个 Zig 公开类型/枚举。
- **实测基准参考**（Apple Silicon，执行 `zig build bench`，`ReleaseFast`）：
  - 纯 Zig `Matrix.mapPoint`（1,000 万次）：**6.46 ns/op**
  - CPU 软光栅 512×512（50 个抗锯齿渐变圆角矩形）：**0.410 ms/frame**
  - Metal GPU Ganesh 512×512 MSAA4x（含 `sync_cpu`）：**2.566 ms/frame**
  - Metal GPU Graphite 512×512 MSAA4x（含 `sync_cpu`）：**2.283 ms/frame**

---

## 常用开发命令与示例

```bash
zig build test-math                              # 纯 Zig 数学与颜色单元测试（无需链接 Skia）
zig build test                                   # 全量单元测试 + Skia 集成与 SafeAllocator 零泄漏测试
zig build examples                               # 构建全部 7 个精选示例
zig build run-showcase -- /tmp/showcase.png      # Core 2D、PathOps、阴影、SkSL 与文字渲染
zig build run-paragraph -- /tmp/paragraph.png    # 多行 SkParagraph + HarfBuzz + ICU 排版
zig build run-pdf_report -- /tmp/report.pdf      # 多页矢量 PDF 报表生成
zig build run-svg_render -- /tmp/svg.png         # SVG 矢量导出与 SkSVGDOM 光栅化
zig build run-skottie_render -- /tmp/lottie.png  # Skottie（Lottie）动效帧渲染
zig build run-gpu_metal -- /tmp/metal.png        # Metal Ganesh 离屏 GPU 渲染
zig build run-gpu_graphite -- /tmp/graphite.png  # 多线程 Metal Graphite GPU 与管线预编译
zig build bench                                  # ReleaseFast 数学 / CPU / Ganesh / Graphite 基准测试
zig build build-skia                             # 通过 GN/Ninja 拉取并构建 Skia 与 C Bridge
zig build build-bridge                           # 仅增量重编 C++ Bridge（秒级反馈）
zig build fmt-check                              # Zig 代码格式检查
```

---

## 文档与常见问题

| 资源 | 适用对象与内容 |
| --- | --- |
| [架构与设计文档](docs/ARCHITECTURE.md) | 分层结构、C ABI 边界、所有权与错误模型、目录职责 |
| [升级 Skia 指南](docs/UPGRADE.md) | 查询上游新分支、更新 `skia.lock.json` 与 ABI 版本规范 |
| [开发进度与交接存档](docs/PROGRESS.md) | 各阶段里程碑、实测验证记录与跨平台待验项 |
| [examples/](examples/) | 覆盖 2D、排版、PDF、SVG、Skottie 与双 GPU 后端的 7 个可运行示例 |

**常见问题**

- **构建时报 `Skia manifest not found`？** 先执行 `python3 scripts/skia.py build` 生成 `.skia/out/<arch>-<os>-release`，或通过 `-Dskia-lib-dir=/path/to/skia-prebuilt` 指向包含静态库与 `manifest.json` 的预编译目录；若只想验证纯 Zig 数学模块，可直接运行 `zig build test-math`。
- **只修改了 `csrc/`，不想等待整套 Skia 重建？** 运行 `zig build build-bridge`（等价于 `python3 scripts/skia.py build --bridge-only --skip-deps`），仅增量重编 `libskia_zig_c.a`，数秒完成。
- **如何在多个下游仓库或 CI 中免编译复用 Skia？** 执行一次 `python3 scripts/skia.py package --out dist/skia-prebuilt` 打包静态库与 `manifest.json`，下游在 `build.zig` 传入 `.@"skia-lib-dir"` 或命令行传入 `-Dskia-lib-dir=...` 即可。
- **如何跟进更新的 Skia Milestone？** 运行 `python3 scripts/skia.py check-updates` 查看上游稳定分支，再用 `python3 scripts/skia.py upgrade --milestone chrome/mNNN` 更新锁定文件并重编，详见 [docs/UPGRADE.md](docs/UPGRADE.md)。

---

## 许可证

MIT — Copyright (c) 2026 Dacheng Gao，详见 [LICENSE](LICENSE)。
