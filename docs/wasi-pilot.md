# Doctalk Wasmtime WASI 试点架构与验证说明

本试点在保留既有 `:default`（浏览器客户端）与 `:server`（原生服务端）入口不变的前提下，将 `doctalk` 的核心实时状态引擎编译为独立的 WASM Component（[wit/doctalk-realtime.wit](../wit/doctalk-realtime.wit)），并由轻量 Rust Wasmtime 宿主（[wasi-host/](../wasi-host/)）提供 RFC 6455 WebSocket、HTTP `/health` 与 `doctalk.cirru` 原子持久化。

## 架构分层

1. **生态复用的纯 Static Core 能力**（由已发布版本提供：`calcit 0.59.1`、`calcit.std 0.2.71`、`cumulo-reel.calcit 0.3.18`、`recollect 0.3.21`）
   - **`calcit.std.cirru-edn`**（`AstNode`、`EdnDoc`、`parse-cirru-edn-doc`、`fmt-str` 等）：纯 Static Core 扁平索引竞技场 Cirru EDN 解析与叶节点格式化，统一解析单行 `ws-edn` 与多行 `doctalk.cirru` 快照。
   - **`calcit.std.pure`**（`md5`、`hex-color-from-seed`）：提供纯 Static Core RFC 1321 MD5 与 53-bit 安全的确定性配色函数，兼容 Native / JS / WASM。
   - **`cumulo-reel.core`**（`TypedReelState`、`init-typed-reel`、`reel-reducer-pure`）：无副作用与反射边界的纯闭合类型状态历史驱动。
   - **`recollect.edn-diff`**（`TwigKey`、`TwigEntry`、`TwigVal`、`TwigChange`、`diff-twig-val`、`format-patch-frame`）：纯闭合类型结构差异与 `:: :patch $ [] ...` 增量报文生成，兼容客户端 `recollect.schema/decode-changes` 与 `recollect.patch/try-patch-twig`。
2. **`app.wasi-model`**（闭合领域模型与 `TwigVal` 投影）
   - 领域记录闭合为 `defstruct` / `defenum`（`RouterState`、`UserRecord`、`SessionRecord`、`DoctalkDb`、`WireOp`）。
   - 直接复用 `calcit.std.cirru-edn`、`calcit.std.pure` 与 `recollect.edn-diff`，按 `doctalk.cirru` 持久化 `:users` 与 `:pages` 映射，并按 `app.twig.container/twig-container` 契约将 `:home` `:pages` 与 `:profile` 在线成员投影到 `:router :data`。
3. **`app.wasi-server`**（WIT Component 导出边界）
   - 状态存储在 `cumulo-reel.core/TypedReelState`，通过闭合 `SyncAcc` 对 `*client-caches` 进行纯 `&map:fold-kv` 折叠，并支持 `:reel/reset` / `:reel/merge` 与全部 `WireOp`。
   - 导出 `init-state`、`on-connect`、`on-message`、`on-disconnect`、`export-snapshot`（以显式非字母序结构体/枚举 `OutboundFrame`、`StepResult`、`EngineError` 跨边界传输）。
4. **`wasi-host/`**（Wasmtime 宿主）
   - 基于 `wasmtime = "=48.0.7"` 与 `StoreLimitsBuilder`（线性内存上限 8 MiB）实例化组件，单线程串行驱动组件状态机。
   - 在同一监听端口提供 `GET /health`（返回 `200 OK` / `ok`）与 `/`、`/ws` WebSocket 升级，按 `dirty` 标志原子写入 `doctalk.cirru`。

## 构建、打包与验证命令

```bash
# 1. Calcit 类型检查与单元测试
yarn check-client
yarn check-server
calcit calcit.cirru --entry server test --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-model --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-server --require-match

# 2. 编译为 WASM Component 并打包 WIT
calcit calcit.cirru --entry wasi-server wasm --boundary component --emit-path .calcit/wasi-out
wasm-tools component embed wit/ --world realtime .calcit/wasi-out/program.wasm -o .calcit/wasi-out/embedded.wasm
wasm-tools component new .calcit/wasi-out/embedded.wasm -o .calcit/wasi-out/doctalk-realtime.component.wasm
wasm-tools validate --features all .calcit/wasi-out/doctalk-realtime.component.wasm

# 3. 运行 Rust Wasmtime 宿主测试（含实时多客户端 WebSocket 广播与重启持久化恢复）
cd wasi-host
cargo fmt --check
cargo clippy --all-targets -- -D warnings
cargo test

# 4. 本地前后端联调启动示例
# 终端 A（WASI 后端，默认监听 127.0.0.1:15021）
cd wasi-host && PORT=15021 DOCTALK_COMPONENT=../.calcit/wasi-out/doctalk-realtime.component.wasm DOCTALK_STORAGE=../doctalk.cirru cargo run
# 终端 B（Calcit JS 前端开发模式）
calcit calcit.cirru js && vite --host 127.0.0.1 --port 4173
# 然后打开 http://127.0.0.1:4173/?port=15021
```

## 限制

- `calcit-wasm` 的 `format-cirru-edn` 对容器输出设有限制深度（`32`）与单次字节上限（64 KiB），且名义结构体序列化为 `%{} 'StructName` 而非普通 `{}` 映射，因此 `app.wasi-model` 通过纯 Static Core 拼接生成普通 `{}` Cirru EDN `doctalk.cirru` 磁盘持久化格式，并通过 `calcit.std.cirru-edn` 解析任意规模快照。
