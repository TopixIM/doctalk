# Doctalk WASI 实时服务端架构与验证说明

Doctalk 在保留 `:default`（浏览器客户端）与 `:server`（原生服务端）入口的同时，通过 `calcit wasi --world realtime` 直接从 `calcit.cirru` 编译 `calcit:realtime@0.1.0` 状态机 WASI Component，并由 `calcit-wss` 的 `wss.wasi/wss-serve-realtime-component!` 提供 WebSocket、HTTP `/health` 与 `doctalk.cirru` 原子持久化。项目仓库中不保留 Rust 宿主源码、WIT 定义或预编译 `.wasm` 产物。

## 架构分层

1. **生态共享模块**（`calcit 0.60.0`、`calcit.std 0.2.72`、`calcit-wss 0.3.0`、`cumulo-reel.calcit 0.3.19`、`recollect 0.3.22`）
   - `calcit.std.cirru-edn` 与 `calcit.std.pure`：提供 `EdnDoc` 解析、叶节点与字符串拼接（`cat`、`join-spaces`），以及 Pure MD5 / 配色计算。
   - `recollect.edn-diff`：提供 `TwigVal` 投影、增量 `diff-client-twig` 与 `format-patch-frame`。
   - `cumulo-reel.core` 与 `cumulo-reel.realtime`：提供 `TypedReelState` 以及通用会话/用户/路由/消息结构与视图编码（`UserRecord`、`SessionRecord`、`RouterState`、`MessageRecord`、`twig-*`、`project-members`、`find-user-by-name`）。
   - `wss.realtime` 与 `wss.wasi`：提供 `calcit:realtime@0.1.0` 共享边界类型（`OutboundFrame`、`StepResult`、`EngineError`）与 `wss-serve-realtime-component!` 原生 Wasmtime 宿主（依赖由 `caps` 自动构建）。
2. **`app.wasi-model` & `app.wasi-server`**（Doctalk 领域状态机与 WASI 导出入口）
   - 仅保留 Doctalk 专属数据结构（`DoctalkDb`、`WireOp`）、状态归约、`doctalk.cirru` 编解码与页面路由投影。
   - `app.wasi-server` 导出 `init-state`、`on-connect`、`on-message`、`on-disconnect`、`export-snapshot` 5 个状态函数。
3. **`app.wasi-host`**（纯 Calcit WASI 宿主启动入口）
   - 通过 `RealtimeHostConfig` 读取 `PORT`（或 `port`，默认 `15021`）、`HOST`（默认 `127.0.0.1`）、`DOCTALK_COMPONENT`（默认 `.calcit/wasi-out/program.wasm`）与 `DOCTALK_STORAGE`（默认 `doctalk.cirru`），调用 `wss.wasi/wss-serve-realtime-component!` 启动服务。

## 构建与验证命令

```bash
# 1. 安装依赖与自动构建原生模块（wss.wasi / calcit.std）
caps --strict --ci
yarn install --immutable
caps verify --toolchain

# 2. 编译 WASI Component 到 gitignored 目录（.calcit/wasi-out/program.wasm）
yarn build-wasi

# 3. 检查与测试
calcit calcit.cirru --entry wasi-server --check-only
calcit calcit.cirru --entry wasi-host --check-only
calcit calcit.cirru --entry wasi-server test --require-match
node scripts/check-wasi-realtime.mjs

# 4. 本地启动 WASI 实时服务端
yarn run-wasi-server
```

## 限制

- `calcit-wasm` 的 `format-cirru-edn` 对容器输出设有限制深度（`32`）与单次字节上限（64 KiB），且名义结构体序列化为 `%{} 'StructName` 而非普通 `{}` 映射，因此 `app.wasi-model` 通过 `calcit.std.cirru-edn` 生成并解析 `doctalk.cirru`。
- 运行 WASI 宿主需要 `caps` 在本地工具链完成 `calcit-wss 0.3.0` 原生动态库编译（需 Rust `>= 1.95.0`，推荐 `1.100.0`）。
