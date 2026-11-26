# skia-zig 架构设计

## 1. 设计目标与边界

`skia-zig` 面向 Zig 0.17+ 提供完整、高性能、贴合 Zig 工程直觉的 Skia 绑定，服务于 2D 矢量渲染、文档/PDF 生成、图表可视化、富文本排版、SVG/Lottie 播放与 GPU 硬件加速场景。

### 核心取舍

| 维度 | 选定方案 | 放弃方案及原因 |
|---|---|---|
| C++ 隔离边界 | 手写分域薄 C ABI（`csrc/sk_*.cpp` + `csrc/include/skia_c.h`） | 20k 行 Python AST 代码生成器：偶然复杂度极高、难以表达所有权与 Zig 惯用接口 |
| Zig C 声明 | 手写精确 `src/c.zig` + C++/Zig 编译期双向布局断言 | 外部 `translate-c` 包：增加外部包依赖、类型精度弱、交叉编译风险高 |
| 纯值运算 | Zig 原生实现 `math/` 与 `color.zig`（ABI 布局同构） | 经 C FFI 调 Skia 几何方法：破坏内联/comptime 与热路径性能 |
| 原生构建 | 通过 `scripts/skia.py` 驱动上游 GN + Ninja 构建，产出自描述 `manifest.json`；`build.zig` 支持本地构建与 `-Dskia-lib-dir` 预编译双模式 | 用 `build.zig` 重写 Skia 全部 C++ 与 third_party 构建：维护上游升级成本不可接受 |
| 增量开发 | `csrc/` 软链挂入 `.skia/src/bindings/skia_zig`，单独产出 `libskia_zig_c.a` | 每次改 bridge 都重新归档 `complete_static_lib`：单次改 1 行代码需等待几十秒归档 |

---

## 2. 分层结构与依赖方向

```text
用户代码 / examples / tests
         │
         ▼
   src/skia.zig (skia 模块统一入口)
   ├── src/math/*, src/color.zig        (纯 Zig 零开销值类型，无 FFI 依赖)
   ├── src/{paint,path,canvas,image,codec,data,picture}.zig
   ├── src/effects/*                    (Shader, ColorFilter, MaskFilter, ImageFilter, PathEffect, Blender, RuntimeEffect)
   ├── src/text/*                       (FontMgr, Typeface, Font, TextBlob, Paragraph)
   ├── src/{pdf,svg,skottie,gpu}.zig    (可选/进阶模块，编译期特性开关清晰隔离)
         │
         ▼
     src/c.zig                          (精确 extern fn / extern struct / opaque 声明)
         │  C ABI 边界 (编译期 static_assert + comptime 校验)
         ▼
   csrc/sk_*.cpp                        (-std=c++20 -fno-exceptions -fno-rtti)
         │
         ▼
   Pinned Skia (chrome/m156, GN + Ninja)
```

---

## 3. 所有权与错误模型

| 类别 | 代表类型 | 内存表示 | 生命周期协议 | 错误策略 |
|---|---|---|---|---|
| **值类型 (Value)** | `Point`, `Rect`, `RRect`, `Matrix`, `M44`, `Color`, `Color4f`, `SamplingOptions`, `FontMetrics` | `extern struct` / 标量 | 栈值复制，无 `deinit` | 纯计算无错误；除零/不可逆等返回 `?T` |
| **独占对象 (Owned)** | `Paint`, `PathBuilder`, `PathMeasure`, `Bitmap`, `PictureRecorder`, `DynamicMemoryWStream`, `Region`, `ParagraphBuilder` | 非空 `*c.Skz*` | `init()` 创建，`deinit()` 销毁并置 `undefined` | 创建/分配失败返回 `error.OutOfMemory` / `error.SkiaFailure`；高频 setter/getter **零错误返回** |
| **引用计数 (Ref-Counted)** | `Surface`, `Image`, `Data`, `ColorSpace`, `Shader`, `*Filter`, `PathEffect`, `Blender`, `RuntimeEffect`, `Typeface`, `FontMgr`, `TextBlob`, `Picture`, `Vertices`, `SvgDom`, `SkottieAnimation`, `DirectContext` | 非空 `*c.Skz*` (底层 `sk_sp<T>`) | `ref()` / `clone()` 增引用，`deinit()` 调 `unref` | 工厂失败返回 `!T` 或 `?T`；常规只读查询无 `try` |
| **借用视图 (Borrowed)** | `Canvas` (来自 Surface / PictureRecorder / Document / SVG)、`Pixmap` (借用像素切片) | 非空 `*c.Skz*` 或值描述符 | 生命周期严格受宿主约束，**无需 `deinit`** | 绘图方法无 `try`，批量切片直传零拷贝 |

---

## 4. 模块与目录职责

- `skia.lock.json`：锁定上游 Skia 仓库地址、milestone 分支、commit SHA、ABI 版本与默认启用模块。
- `scripts/skia.py`：精简自包含构建与升级工具（`fetch` / `build` / `bridge` / `package` / `upgrade`），输出 `.skia/out/<profile>/manifest.json`。
- `csrc/`：所有手写 C ABI 实现与 `BUILD.gn`，按功能域单文件归属，严禁跨文件重复定义转换逻辑（统一收口在 `csrc/sk_internal.h`）。
- `src/`：惯用 Zig 0.17 实现，按功能域拆文件，单文件职责清晰。
- `tests/`：按风险组织的验证套件（ABI 布局验证、纯 Zig 数学正确性、Core 2D 与像素渲染、Effects/SkSL、Text/Paragraph、PDF/SVG/Skottie、Metal GPU、SafeAllocator 零泄漏、Benchmark）。
- `examples/`：精选可读性强、产出直观视觉文件（PNG/PDF/SVG）的典型示例。
