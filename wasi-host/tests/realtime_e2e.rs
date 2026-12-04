use std::net::SocketAddr;
use std::path::PathBuf;
use std::time::Duration;

use doctalk_wasi_host::{EngineError, RealtimeEngine, start_server};
use futures_util::{SinkExt, StreamExt};
use tempfile::tempdir;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;
use tokio_tungstenite::connect_async;
use tokio_tungstenite::tungstenite::Message;

fn component_path() -> PathBuf {
    let manifest_dir = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    let path = manifest_dir
        .parent()
        .expect("wasi-host has parent repo root")
        .join(".calcit/wasi-out/doctalk-realtime.component.wasm");
    assert!(
        path.exists(),
        "missing compiled WASI component at {} (run `calcit calcit.cirru --entry wasi-server wasm --boundary component --emit-path .calcit/wasi-out` + wasm-tools embed/new first)",
        path.display()
    );
    path
}

async fn recv_text(
    read: &mut (impl StreamExt<Item = Result<Message, tokio_tungstenite::tungstenite::Error>> + Unpin),
) -> String {
    let msg = tokio::time::timeout(Duration::from_secs(5), read.next())
        .await
        .expect("timed out waiting for WebSocket frame")
        .expect("WebSocket closed unexpectedly")
        .expect("WebSocket read error");
    match msg {
        Message::Text(text) => text,
        other => panic!("expected text frame, got {other:?}"),
    }
}

async fn recv_until(
    read: &mut (impl StreamExt<Item = Result<Message, tokio_tungstenite::tungstenite::Error>> + Unpin),
    needle: &str,
) -> String {
    let mut seen = Vec::new();
    for _ in 0..16 {
        let text = recv_text(read).await;
        if text.contains(needle) {
            return text;
        }
        seen.push(text);
    }
    panic!("did not receive frame containing {needle:?}; seen: {seen:?}");
}

#[test]
fn component_engine_surfaces_non_alphabetical_errors_and_handles_stress_under_8mib() {
    let bytes = std::fs::read(component_path()).expect("read component wasm");
    let err_wire = RealtimeEngine::new(&bytes, None)
        .and_then(|mut eng| eng.on_message(1, ":: :bad (", "op-s", 99))
        .expect_err("malformed wire should return error");
    assert!(err_wire.contains("InvalidWire"), "got {err_wire}");

    let mut clean_engine = RealtimeEngine::new(&bytes, None).expect("re-init clean");
    let err_unknown = clean_engine
        .on_message(1, ":: :bogus/unknown-event nil", "op-u", 101)
        .expect_err("unknown op should fail");
    assert!(err_unknown.contains("UnknownOp"), "got {err_unknown}");

    let _ = clean_engine.on_connect(1, 200).expect("connect sid 1");
    let step_signup = clean_engine
        .on_message(1, ":: :user/sign-up $ [] |stress |pass123", "u-stress", 201)
        .expect("sign-up");
    assert!(step_signup.dirty);
    assert_eq!(step_signup.reel_length, 1);

    for i in 0..60u64 {
        let route = if i % 2 == 0 { ":home" } else { ":profile" };
        let route_step = clean_engine
            .on_message(
                1,
                &format!(":: :router/change $ {{}} (:name {route})"),
                &format!("r-{i}"),
                300 + i,
            )
            .expect("router change under 8 MiB");
        assert!(!route_step.dirty);
    }

    let snap = clean_engine.export_snapshot().expect("export snapshot");
    assert!(snap.contains("|stress"));

    let _bad = EngineError::InvalidSnapshot("bad".into());
}

#[tokio::test]
async fn live_websocket_health_multi_client_broadcast_and_storage_recovery() {
    let tmp = tempdir().expect("tempdir");
    let storage_path = tmp.path().join("doctalk.cirru");
    let comp = component_path();
    let bind: SocketAddr = ([127, 0, 0, 1], 0).into();

    let server1 = start_server(bind, &comp, Some(storage_path.clone()))
        .await
        .expect("start server 1");

    let mut http_stream = TcpStream::connect(server1.addr())
        .await
        .expect("connect /health");
    http_stream
        .write_all(b"GET /health HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n")
        .await
        .expect("write GET /health");
    let mut http_resp = String::new();
    http_stream
        .read_to_string(&mut http_resp)
        .await
        .expect("read /health");
    assert!(
        http_resp.starts_with("HTTP/1.1 200 OK"),
        "unexpected /health response: {http_resp}"
    );
    assert!(
        http_resp.ends_with("\r\n\r\nok"),
        "unexpected /health body: {http_resp}"
    );

    let ws_root_url = format!("ws://{}/", server1.addr());
    let (ws_a, _) = connect_async(&ws_root_url).await.expect("connect client A");
    let (mut write_a, mut read_a) = ws_a.split();
    let init_a = recv_text(&mut read_a).await;
    assert!(
        init_a.contains(":logged-in? false"),
        "expected guest view for A: {init_a}"
    );

    let (ws_b, _) = connect_async(&server1.ws_url())
        .await
        .expect("connect client B");
    let (mut write_b, mut read_b) = ws_b.split();
    let init_b = recv_text(&mut read_b).await;
    assert!(
        init_b.contains(":logged-in? false"),
        "expected guest view for B: {init_b}"
    );

    write_a
        .send(Message::Text(
            ":: :user/sign-up $ [] |alice |secret123".into(),
        ))
        .await
        .expect("send sign-up");
    let patch_signup = recv_until(&mut read_a, "|alice").await;
    assert!(
        patch_signup.contains(":logged-in? true")
            || patch_signup.contains("(:: :update :logged-in? (:: :replace true))"),
        "expected logged-in patch: {patch_signup}"
    );

    write_b
        .send(Message::Text(
            ":: :user/log-in $ [] |alice |secret123".into(),
        ))
        .await
        .expect("send login from B");
    let patch_login_b = recv_until(&mut read_b, ":update :logged-in? (:: :replace true)").await;
    assert!(
        patch_login_b.contains("|alice"),
        "B should see alice profile: {patch_login_b}"
    );

    write_a
        .send(Message::Text(
            ":: :router/change $ {} (:name :profile)".into(),
        ))
        .await
        .expect("send profile router change from A");
    let patch_profile_a = recv_until(&mut read_a, ":profile").await;
    assert!(
        patch_profile_a.contains("|alice"),
        "profile view should list active member alice: {patch_profile_a}"
    );

    assert!(storage_path.exists(), "doctalk.cirru must be persisted");
    let disk_edn = std::fs::read_to_string(&storage_path).expect("read doctalk.cirru");
    assert!(disk_edn.contains("|alice"));

    drop(write_a);
    drop(read_a);
    drop(write_b);
    drop(read_b);
    server1.shutdown().await;

    let server2 = start_server(bind, &comp, Some(storage_path))
        .await
        .expect("start server 2 from snapshot");
    let (ws_c, _) = connect_async(&server2.ws_url())
        .await
        .expect("connect client C");
    let (mut write_c, mut read_c) = ws_c.split();
    let _init_c = recv_text(&mut read_c).await;

    write_c
        .send(Message::Text(
            ":: :user/log-in $ [] |alice |secret123".into(),
        ))
        .await
        .expect("login client C");
    let recovered_patch = recv_until(&mut read_c, "|alice").await;
    assert!(
        recovered_patch.contains(":logged-in? true")
            || recovered_patch.contains("(:: :update :logged-in? (:: :replace true))"),
        "C failed login after restart: {recovered_patch}"
    );

    drop(write_c);
    drop(read_c);
    server2.shutdown().await;
}
