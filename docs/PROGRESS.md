# skia-zig 工作进度与交接存档

更新时间：2026-11-26

## 当前状态：全 5 大方向 + 新一代 Graphite GPU 后端全部打通

- **Skia 锁定版本**：`chrome/m156`（`afb64bc7315b45b6600ebc085881150716845ee9`），由 [skia.lock.json](../skia.lock.json) 统一管理。
- **Zig 工具链**：`0.17.1`（`aarch64-macos`），零外部 Zig 包依赖（不依赖 `translate-c`）。
- **API 规模（实测）**：
  - C ABI 导出函数：**825** 个（`csrc/include/skia_c.h`）
  - 不透明句柄类型：**66** 个
  - Zig 公开函数：**865** 个（不含 `c.zig` / `skia.zig`）
  - Zig 公开类型/枚举：**201** 个（不含 `c.zig` / `skia.zig` 重导出）
- **原生构建产物**：`.skia/out/aarch64-macos-release/` 下 27 个静态库与 `manifest.json`（含 `libskia_zig_c.a`、`libskia.a`、`libpathops.a`、`libsvg.a`、`libskparagraph.a`、`libskshaper.a`、`libskunicode_*.a`、`libskottie.a`、`libsksg.a`、`libskresources.a`、`libharfbuzz.a`、`libicu.a`、`libpng.a`、`libjpeg*.a`、`libwebp*.a`、`libwuffs.a`、`libexpat.a`、`libzlib.a`、Metal Ganesh + Metal Graphite & Precompile）。

## 里程碑完成清单

| 阶段 | 内容 | 状态 |
|---|---|---|
| Phase 1 (M0–M6) | 清理旧生成器/元数据、重建纯手写 C ABI + Zig 0.17 模块架构，打通 Core 2D / Effects / Text / Paragraph / PDF / SVG / Skottie / Metal GPU 全 5 域与 6 个视觉示例 | 已完成 |
| Phase 2 (Slices 1–7) | 系统深度补全：Core 2D (`Graphics`/`ColorSpace`/`PathIter`/`ContourMeasure`/`OwnedCanvas`/`drawAtlas`/`drawPatch`/`drawShadow`)、Effects & SkSL (CSS Color 4 OKLab 渐变/完整 `ColorFilter`/`ImageFilter`/3D 光照/SkSL 反射)、Animated WebP 编解码与增量解码、Text/Shaper/Paragraph 编辑器 API、PDF/SVG HarfBuzz/Skottie `SlotManager`、Metal/GL Ganesh `BackendTexture` 与 Swapchain | 已完成 |
| Phase 3 (Slices A–E) | 实用 API 补齐：`Canvas.saveLayerRec` / `drawImageLattice`、`Path.fillWithPaint`、`PathEffect.filterPath`、异构 `RuntimeChild` 与纯 Zig `RuntimeShaderBuilder`、`Typeface` 轴参数/PostScriptName/Kerning/序列化、`Shaper` OpenType Feature 范围、`Paragraph.getLinePath`/`visit`/`GlyphCluster`、PDF/UA `StructureElementNode` + `Outline`、共享 `ResourceProvider`（File/DataURI/Caching/Memory）、Skottie `MarkerObserver` & `SlotManager.setImage`、GPU OpenGL 自定义 Loader（`makeGlAssembled`）/`BackendTexture.makeGl`/Vulkan `makeVulkan`/`surfaceGetBackendTexture`/`surfaceResolveMsaa`/YUV `makeImageFromYuvaPixmaps` 与 `Surface.asyncRescaleAndReadPixels`；同时修复 `ColorType` 与 Skia `m156` 枚举值对齐并加入 `static_assert` 防回归 | 已完成 |
| Phase 4 (Graphite) | 完整接入新一代 Skia **Graphite** GPU 后端（`skia_enable_graphite=true` + `skia_enable_precompile=true`，与 Ganesh 平滑并存）：实现 `src/graphite.zig`、`csrc/sk_graphite.cpp`、`csrc/sk_graphite_mtl.mm`，覆盖 `Context`（Metal / Vulkan）、多线程 `Recorder` / `Recording`、`InsertRecordingInfo`（含完成回调与 `makeDeferredCanvas` 延迟重放）、`TextureInfo` / `BackendTexture`、`CAMetalLayer` 接入、零拷贝 `surfaceAsImage` / `surfaceAsImageCopy`、GPU `makeImageWithFilter`、YUV420 上传与异步回读、`PrecompileContext` + `PipelineCachingCallback` 序列化管线预编译、同步回读与 PNG 导出便捷封装，以及多线程示例 `examples/gpu_graphite.zig` 与基准对比 | 已完成 |
| Phase 5 (高价值进阶补齐) | 补齐剩余高价值进阶能力：① **Graphite 进阶**：`SkExecutor` 线程池注入（并行管线编译）、`PersistentPipelineStorage` 回调与 `syncPipelineData`、`BackendSemaphore`（Metal/Vulkan）接入 `InsertRecordingInfo`、Vulkan `TextureInfo`/`BackendTexture`、`PromiseTextureFrom` 零拷贝外部纹理延迟绑定、完整细粒度 `PaintOptions` + `PrecompileShader`/`PrecompileColorFilter`/`PrecompileImageFilter`/`PrecompileBlender` 组合预编译；② **Ganesh 进阶**：`ContextOptions`（`SkExecutor` + `PersistentCache` 回调 + Shader 缓存策略）及 Vulkan `BackendTexture.makeVulkan`；③ **可编程自定义 2D 网格**：`MeshSpec` / `MeshVertexBuffer` / `MeshIndexBuffer` / `Mesh` + `Canvas.drawMesh`；④ **全保真序列化与色彩/HDR**：`Picture.serializeWithImages` / `deserializeEx`（`SkSerialProcs`/`SkDeserialProcs`）、`Surface.makeSurface`、`Image.makeColorSpace`/`reinterpretColorSpace`、HDR `GainmapInfo`（ISO 21496-1 序列化/解析）与 `Shader.makeGainmap` | 已完成 |

## 已验证结果（2026-11-27，aarch64-macos / Zig 0.17.1）

- `python3 scripts/skia.py build --profile release --bridge-only --skip-deps`：Skia Graphite + Precompile 全量静态库与 C++ Bridge 17 个编译单元 `-Wall -Wextra -Werror` 零警告通过。
- `zig build fmt-check`：通过。
- `zig build test --summary all`：**6/6 steps succeeded; 20/20 integration tests + pure-Zig math tests passed**（涵盖 Phase 1–4 全部 19 项测试 + Phase 5 全链路实测：Metal GPU `SkMesh` 顶点/片元自定义 SkSL 像素校验、`Picture.serializeWithImages`/`deserializeEx` 嵌入图回放、`Surface.makeSurface`、`Image.makeColorSpace`/`reinterpretColorSpace`、HDR `GainmapInfo` ISO 21496-1 往返与 `Shader.makeGainmap` 提亮校验、Ganesh `ContextOptions`、`Graphite` 线程池 `executor_threads` + `PersistentPipelineStorage` + 细粒度 `PaintOptions` 预编译 + `PromiseTextureFrom` 延迟绑定与释放回调校验）。
- `zig build examples`：全部 7 个精选示例构建通过。
- `zig build bench`（`ReleaseFast`，Apple Silicon）：
  - `Matrix.mapPoint`（纯 Zig）：`6.46 ns/op`（1,000 万次）
  - `CPU 512x512 (50 AA gradient rrects)`：`0.410 ms/frame`
  - `Metal GPU Ganesh 512x512 MSAA4x (50 gradient rrects, incl. sync_cpu)`：`2.566 ms/frame`
  - `Metal GPU Graphite 512x512 MSAA4x (50 gradient rrects, incl. sync_cpu)`：`2.283 ms/frame`
- 预编译包分发验证：`python3 scripts/skia.py package` + `zig build test -Dskia-lib-dir=...` 通过。

## 待后续跨平台实机验证项（本机为 macOS）

- Linux (`x86_64-linux`) 下 FontConfig + FreeType + OpenGL (`makeGlAssembled` / `wrapGlFramebuffer` / `BackendTexture.makeGl`) 与 Vulkan（Ganesh `makeVulkan` + Graphite `Context.makeVulkan`）实机测试（CI 配置见 `.github/workflows/ci.yml`）。
- Windows (`x86_64-windows`) DirectWrite + Vulkan 实机验证。
- macOS 窗口系统（`CAMetalLayer` / `MTKView`）宿主集成需在带窗口事件循环的 App 中实测（Ganesh 与 Graphite Metal 离屏 `RenderTarget`、`BackendTexture`、YUV 纹理上传与异步读回已在本机 Metal GPU 实测通过）。
