# skia-zig 开发与协作指南

本项目旨在打造 **全功能、高性能、高 DX** 的 Skia Zig 绑定（定位对标 SkiaSharp / rust-skia，面向文档排版、图表可视化、UI 框架与高性能图形应用）。

## 架构铁律

1. **零生成官僚体系**：不引入 Python AST 代码生成器、元数据批次 JSON 或外部 `translate-c` 依赖；采用**手写精简 C ABI (`csrc/`) + 精确 Zig `extern` (`src/c.zig`) + 惯用 Zig 模块 (`src/`)**。
2. **ABI 布局双向锁死**：所有跨边界值类型（`Point`、`Rect`、`Matrix`、`Color4f` 等）必须在 `csrc/sk_internal.h` 中用 `static_assert` 校验 `sizeof`/`offsetof`，并在 Zig 测试中以 `comptime` 校验对应结构大小与偏移。
3. **纯值计算留在 Zig**：几何/矩阵/颜色/标量运算在 Zig 侧原生实现（零 FFI 开销、支持 `comptime`），语义与 Skia 上游保持一致。
4. **所有权清晰、热路径无多余 `try`**：
   - 值类型：栈值，无 `deinit`；
   - 独占句柄（`Paint`、`PathBuilder`、`Bitmap` 等）：非空指针，`init`/`deinit`，常规 setter/getter 返回 `void` 或值；
   - 引用计数句柄（`Surface`、`Image`、`Shader`、`Typeface`、`SvgDom`、`Paragraph` 等）：统一 `ref()`/`clone()` + `deinit()` (`unref`)；
   - 借用视图（`Canvas`、`Pixmap`）：生命周期随宿主，无需 `deinit`。
5. **Zig 版本**：面向 **Zig 0.17.x** 惯用写法（`@backingInt`/`@fromBackingInt`、`@splat`、`std.heap.SafeAllocator`、`run.addPassthruArgs()`、`builtin.target.os.tag`）。

## 工程规范

- 保持高效、高质量实现为主，仅在必要时编写高价值测试（ABI 布局、像素/文档真实产物验证、生命周期与零内存泄漏、性能基准），避免琐碎验收。
- 不强制 TDD；按风险驱动选择实现顺序与最小充分验证。
- 所有中间文档使用简洁、准确、专业的中文编写，保留必要英文术语（如 Skia、SVG、PDF、Metal、SkSL、Ganesh）。
- 始终在 [docs/PROGRESS.md](docs/PROGRESS.md) 保存工作进度与交接存档，并及时清理临时产物。
- 提供高质量的精选示例演示核心与进阶用法，不机械搬运上游 docs 示例。
- **永不启用 git worktree**。
