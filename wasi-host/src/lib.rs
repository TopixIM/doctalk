use std::collections::HashMap;
use std::fs;
use std::net::SocketAddr;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::{SystemTime, UNIX_EPOCH};

use futures_util::{SinkExt, StreamExt};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpListener, TcpStream};
use tokio::sync::{Mutex, mpsc, watch};
use tokio_tungstenite::tungstenite::Message;
use wasmtime::component::{Component, Linker};
use wasmtime::{Config, Engine, Store, StoreLimits, StoreLimitsBuilder};

wasmtime::component::bindgen!({
  path: "../wit",
  world: "realtime",
});

pub const MAX_LINEAR_MEMORY_BYTES: usize = 8 * 1024 * 1024;

struct HostLimits {
    limits: StoreLimits,
}

pub struct RealtimeEngine {
    store: Store<HostLimits>,
    bindings: Realtime,
    storage_path: Option<PathBuf>,
}

impl RealtimeEngine {
    /// Instantiate the Doctalk WASI Component with an 8 MiB linear memory ceiling
    /// and hydrate initial state from `storage_path` if present.
    pub fn new(component_bytes: &[u8], storage_path: Option<PathBuf>) -> Result<Self, String> {
        let mut config = Config::new();
        config.wasm_component_model(true);
        let engine = Engine::new(&config).map_err(|e| format!("engine init failed: {e}"))?;
        let component = Component::from_binary(&engine, component_bytes)
            .map_err(|e| format!("component load failed: {e}"))?;
        let linker = Linker::new(&engine);

        let host_limits = HostLimits {
            limits: StoreLimitsBuilder::new()
                .memory_size(MAX_LINEAR_MEMORY_BYTES)
                .build(),
        };
        let mut store = Store::new(&engine, host_limits);
        store.limiter(|state| &mut state.limits);

        let bindings = Realtime::instantiate(&mut store, &component, &linker)
            .map_err(|e| format!("component instantiate failed: {e}"))?;

        let snapshot_text = match &storage_path {
            Some(path) if path.exists() => fs::read_to_string(path)
                .map_err(|e| format!("failed reading {}: {e}", path.display()))?,
            _ => String::new(),
        };

        bindings
            .call_init_state(&mut store, &snapshot_text)
            .map_err(|e| format!("init_state trap: {e}"))?
            .map_err(|err| format!("init_state error: {err:?}"))?;

        Ok(Self {
            store,
            bindings,
            storage_path,
        })
    }

    pub fn on_connect(&mut self, sid: u32, now_ms: u64) -> Result<StepResult, String> {
        self.bindings
            .call_on_connect(&mut self.store, sid, now_ms)
            .map_err(|e| format!("on_connect trap: {e}"))?
            .map_err(|err| format!("on_connect error: {err:?}"))
    }

    pub fn on_message(
        &mut self,
        sid: u32,
        payload: &str,
        op_id: &str,
        now_ms: u64,
    ) -> Result<StepResult, String> {
        let step = self
            .bindings
            .call_on_message(&mut self.store, sid, payload, op_id, now_ms)
            .map_err(|e| format!("on_message trap: {e}"))?
            .map_err(|err| format!("on_message error: {err:?}"))?;
        if step.dirty {
            self.persist_snapshot()?;
        }
        Ok(step)
    }

    pub fn on_disconnect(&mut self, sid: u32, now_ms: u64) -> Result<StepResult, String> {
        self.bindings
            .call_on_disconnect(&mut self.store, sid, now_ms)
            .map_err(|e| format!("on_disconnect trap: {e}"))?
            .map_err(|err| format!("on_disconnect error: {err:?}"))
    }

    pub fn export_snapshot(&mut self) -> Result<String, String> {
        self.bindings
            .call_export_snapshot(&mut self.store)
            .map_err(|e| format!("export_snapshot trap: {e}"))
    }

    fn persist_snapshot(&mut self) -> Result<(), String> {
        let Some(path) = self.storage_path.clone() else {
            return Ok(());
        };
        let content = self.export_snapshot()?;
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent).map_err(|e| format!("create storage dir failed: {e}"))?;
        }
        let tmp_path = path.with_extension("cirru.tmp");
        fs::write(&tmp_path, content.as_bytes())
            .map_err(|e| format!("write temp storage failed: {e}"))?;
        fs::rename(&tmp_path, &path).map_err(|e| format!("atomic rename storage failed: {e}"))?;
        Ok(())
    }
}

pub struct ServerHandle {
    addr: SocketAddr,
    shutdown_tx: watch::Sender<bool>,
    accept_task: Option<tokio::task::JoinHandle<()>>,
}

impl ServerHandle {
    pub fn addr(&self) -> SocketAddr {
        self.addr
    }

    pub fn ws_url(&self) -> String {
        format!("ws://{}/ws", self.addr)
    }

    pub fn health_url(&self) -> String {
        format!("http://{}/health", self.addr)
    }

    pub async fn shutdown(mut self) {
        let _ = self.shutdown_tx.send(true);
        if let Some(handle) = self.accept_task.take() {
            let _ = handle.await;
        }
    }
}

struct SharedHost {
    engine: Mutex<RealtimeEngine>,
    sessions: Mutex<HashMap<u32, mpsc::UnboundedSender<String>>>,
    next_sid: Mutex<u32>,
    next_op: Mutex<u64>,
}

impl SharedHost {
    async fn next_session_id(&self) -> u32 {
        let mut guard = self.next_sid.lock().await;
        let sid = *guard;
        *guard = guard.saturating_add(1);
        sid
    }

    async fn next_op_id(&self) -> String {
        let mut guard = self.next_op.lock().await;
        let id = *guard;
        *guard = guard.saturating_add(1);
        format!("op-{id}")
    }

    async fn register_session(&self, sid: u32, tx: mpsc::UnboundedSender<String>) {
        self.sessions.lock().await.insert(sid, tx);
    }

    async fn unregister_session(&self, sid: u32) {
        self.sessions.lock().await.remove(&sid);
    }

    async fn dispatch_frames(&self, frames: Vec<OutboundFrame>) {
        let sessions = self.sessions.lock().await;
        for frame in frames {
            if let Some(tx) = sessions.get(&frame.sid) {
                let _ = tx.send(frame.payload);
            }
        }
    }
}

fn unix_now_ms() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| u64::try_from(d.as_millis()).unwrap_or(u64::MAX))
        .unwrap_or(0)
}

/// Start the WebSocket + `/health` HTTP server backed by a single Doctalk WASI Component instance.
pub async fn start_server(
    bind_addr: SocketAddr,
    component_path: &Path,
    storage_path: Option<PathBuf>,
) -> Result<ServerHandle, String> {
    let bytes = fs::read(component_path)
        .map_err(|e| format!("failed reading component {}: {e}", component_path.display()))?;
    let engine = RealtimeEngine::new(&bytes, storage_path)?;
    let shared = Arc::new(SharedHost {
        engine: Mutex::new(engine),
        sessions: Mutex::new(HashMap::new()),
        next_sid: Mutex::new(1),
        next_op: Mutex::new(1),
    });

    let listener = TcpListener::bind(bind_addr)
        .await
        .map_err(|e| format!("bind {bind_addr} failed: {e}"))?;
    let addr = listener
        .local_addr()
        .map_err(|e| format!("local_addr failed: {e}"))?;
    let (shutdown_tx, mut shutdown_rx) = watch::channel(false);

    let accept_task = tokio::spawn(async move {
        loop {
            tokio::select! {
              changed = shutdown_rx.changed() => {
                if changed.is_err() || *shutdown_rx.borrow() {
                  break;
                }
              }
              accepted = listener.accept() => {
                match accepted {
                  Ok((stream, _peer)) => {
                    let host = Arc::clone(&shared);
                    let mut conn_shutdown = shutdown_rx.clone();
                    tokio::spawn(async move {
                      let _ = handle_connection(stream, host, &mut conn_shutdown).await;
                    });
                  }
                  Err(_) => break,
                }
              }
            }
        }
    });

    Ok(ServerHandle {
        addr,
        shutdown_tx,
        accept_task: Some(accept_task),
    })
}

async fn handle_connection(
    mut stream: TcpStream,
    host: Arc<SharedHost>,
    shutdown_rx: &mut watch::Receiver<bool>,
) -> Result<(), String> {
    let mut peek_buf = [0u8; 2048];
    let n = stream
        .peek(&mut peek_buf)
        .await
        .map_err(|e| format!("peek failed: {e}"))?;
    let head = String::from_utf8_lossy(&peek_buf[..n]);
    let lower = head.to_ascii_lowercase();
    let is_ws = lower.contains("upgrade: websocket");

    if !is_ws {
        let mut drain = vec![0u8; n];
        let _ = stream.read(&mut drain).await;
        if head.starts_with("GET /health ") || head.starts_with("GET /health?") {
            let resp = b"HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok";
            stream
                .write_all(resp)
                .await
                .map_err(|e| format!("health write failed: {e}"))?;
        } else {
            let resp = b"HTTP/1.1 404 Not Found\r\nContent-Length: 9\r\nConnection: close\r\n\r\nnot found";
            stream
                .write_all(resp)
                .await
                .map_err(|e| format!("404 write failed: {e}"))?;
        }
        let _ = stream.shutdown().await;
        return Ok(());
    }

    let ws_path_ok = head.starts_with("GET / ")
        || head.starts_with("GET /?")
        || head.starts_with("GET /ws ")
        || head.starts_with("GET /ws?");
    if !ws_path_ok {
        let mut drain = vec![0u8; n];
        let _ = stream.read(&mut drain).await;
        let resp =
            b"HTTP/1.1 404 Not Found\r\nContent-Length: 9\r\nConnection: close\r\n\r\nnot found";
        stream
            .write_all(resp)
            .await
            .map_err(|e| format!("404 write failed: {e}"))?;
        let _ = stream.shutdown().await;
        return Ok(());
    }

    let ws_stream = tokio_tungstenite::accept_async(stream)
        .await
        .map_err(|e| format!("ws handshake failed: {e}"))?;

    let (mut ws_write, mut ws_read) = ws_stream.split();
    let (out_tx, mut out_rx) = mpsc::unbounded_channel::<String>();
    let sid = host.next_session_id().await;
    host.register_session(sid, out_tx).await;

    let connect_frames = {
        let mut engine = host.engine.lock().await;
        engine.on_connect(sid, unix_now_ms())?.frames
    };
    host.dispatch_frames(connect_frames).await;

    loop {
        tokio::select! {
          _ = shutdown_rx.changed() => {
            if *shutdown_rx.borrow() {
              let _ = ws_write.send(Message::Close(None)).await;
              break;
            }
          }
          Some(payload) = out_rx.recv() => {
            if ws_write.send(Message::Text(payload)).await.is_err() {
              break;
            }
          }
          inbound = ws_read.next() => {
            match inbound {
              Some(Ok(Message::Text(text))) => {
                let op_id = host.next_op_id().await;
                let now_ms = unix_now_ms();
                let frames = {
                  let mut engine = host.engine.lock().await;
                  match engine.on_message(sid, &text, &op_id, now_ms) {
                    Ok(step) => step.frames,
                    Err(err) => {
                      eprintln!("[doctalk-wasi-host] sid={sid} rejected wire op: {err}");
                      Vec::new()
                    }
                  }
                };
                if !frames.is_empty() {
                  host.dispatch_frames(frames).await;
                }
              }
              Some(Ok(Message::Ping(data))) => {
                if ws_write.send(Message::Pong(data)).await.is_err() {
                  break;
                }
              }
              Some(Ok(Message::Close(_))) | None | Some(Err(_)) => break,
              _ => {}
            }
          }
        }
    }

    host.unregister_session(sid).await;
    let disconnect_frames = {
        let mut engine = host.engine.lock().await;
        engine
            .on_disconnect(sid, unix_now_ms())
            .map(|s| s.frames)
            .unwrap_or_default()
    };
    if !disconnect_frames.is_empty() {
        host.dispatch_frames(disconnect_frames).await;
    }
    Ok(())
}
