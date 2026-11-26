# Skia 上游定期升级维护指南

`skia-zig` 通过单一锁定文件 [skia.lock.json](../skia.lock.json) 和 [scripts/skia.py](../scripts/skia.py) 维护与上游 Skia（Chrome Milestone 稳定分支）的同步升级路径。

## 常规升级流程

1. **查询最新稳定分支**：
   ```bash
   python3 scripts/skia.py check-updates
   ```
2. **锁定新版本**（更新 `skia.lock.json` 中的 `milestone` 与 `commit`）：
   ```bash
   python3 scripts/skia.py upgrade --milestone chrome/m158
   ```
3. **拉取依赖并增量构建 Skia + C Bridge**：
   ```bash
   python3 scripts/skia.py build
   ```
4. **排查上游 C++ API 变更**：
   - 所有 Skia C++ 调用被严格隔离在 `csrc/sk_*.cpp` 与 `csrc/sk_internal.h`。
   - 若上游调整类签名、头文件位置或结构体布局，C++ 编译器与 `static_assert` 会在构建期立刻给出精确报错点，Zig 侧调用代码通常无需改动。
5. **运行全量验证**：
   ```bash
   zig build test
   zig build examples
   ```
6. **若涉及 C ABI 变更**：
   - 仅新增函数/枚举值：递增 `skia.lock.json` 与 `csrc/include/skia_c.h` 的 `abi.minor`。
   - 破坏性修改已有签名或结构体布局：递增 `abi.major` 并归零 `abi.minor`。
7. **更新文档**：在 [docs/PROGRESS.md](PROGRESS.md) 记录升级后的 milestone、commit 与破坏性变更说明。

## 推荐升级节奏

- **跟随 Chrome 稳定版节奏**（约每 1–2 个 Milestone，即每 4–8 周）检查一次 `check-updates`。
- 优先选择已进入 Stable 阶段的 `chrome/mNNN` 分支，跳过刚切出的 Canary/Dev 分支，兼顾新特性与稳定性。
