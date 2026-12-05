import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';

function getFreePort() {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.unref();
    server.on('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      server.close(() => resolve(addr.port));
    });
  });
}

async function waitForOutput(streamRef, pattern, child, timeoutMs = 15000) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    if (pattern.test(streamRef.text)) return;
    if (child.exitCode !== null) {
      throw new Error(`Host exited early (${child.exitCode}):\n${streamRef.text}`);
    }
    await new Promise((r) => setTimeout(r, 50));
  }
  throw new Error(`Timed out waiting for ${pattern}:\n${streamRef.text}`);
}

const calcitBin = process.env.CALCIT_BIN || 'calcit';
const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'doctalk-wasi-e2e-'));
const wasiDir = path.join(tmpDir, 'wasi-out');
const componentPath = path.join(wasiDir, 'program.wasm');
const storagePath = path.join(tmpDir, 'doctalk.cirru');

let hostChild = null;
const logs = { text: '' };

try {
  execFileSync(
    calcitBin,
    ['calcit.cirru', 'wasi', '--world', 'realtime', '--entry', 'wasi-server', '--emit-path', wasiDir],
    { stdio: 'inherit' },
  );
  assert.ok(fs.existsSync(componentPath), 'expected WASI component output');

  const port = await getFreePort();
  hostChild = spawn(calcitBin, ['calcit.cirru', '--entry', 'wasi-host'], {
    env: {
      ...process.env,
      HOST: '127.0.0.1',
      PORT: String(port),
      DOCTALK_COMPONENT: componentPath,
      DOCTALK_STORAGE: storagePath,
    },
    stdio: ['ignore', 'pipe', 'pipe'],
  });

  hostChild.stdout.on('data', (d) => {
    logs.text += d.toString();
  });
  hostChild.stderr.on('data', (d) => {
    logs.text += d.toString();
  });

  await waitForOutput(logs, /Doctalk WASI host listening/, hostChild);

  const healthRes = await fetch(`http://127.0.0.1:${port}/health`);
  assert.equal(healthRes.status, 200);
  const healthText = await healthRes.text();
  assert.equal(healthText.trim(), 'ok');

  const wsUrl = `ws://127.0.0.1:${port}/ws`;
  const receivedFrames = [];

  await new Promise((resolve, reject) => {
    const ws = new WebSocket(wsUrl);
    const timer = setTimeout(() => {
      ws.close();
      reject(new Error(`WebSocket E2E timed out; received=${JSON.stringify(receivedFrames)}\n${logs.text}`));
    }, 10000);

    let step = 0;
    ws.addEventListener('error', (err) => {
      clearTimeout(timer);
      reject(new Error(`WebSocket error: ${err?.message || err}`));
    });
    ws.addEventListener('message', (event) => {
      const text = typeof event.data === 'string' ? event.data : String(event.data);
      receivedFrames.push(text);
      if (step === 0) {
        step = 1;
        assert.ok(text.includes(':patch'), `expected initial :patch frame, got: ${text}`);
        ws.send(':: :user/sign-up ([] |wasi-user |secret123)');
      } else if (step === 1) {
        step = 2;
        assert.ok(text.includes('wasi-user'), `expected user sync patch, got: ${text}`);
        ws.send(':: :router/change ({} (:name :profile))');
      } else if (step === 2) {
        assert.ok(text.includes(':profile'), `expected profile router patch, got: ${text}`);
        clearTimeout(timer);
        ws.close();
        resolve();
      }
    });
  });

  await waitForOutput(logs, /Doctalk snapshot saved:/, hostChild, 5000);
  assert.ok(fs.existsSync(storagePath), 'expected persisted snapshot file');
  const saved = fs.readFileSync(storagePath, 'utf8');
  assert.ok(saved.includes('wasi-user'), 'snapshot missing signed-up user');

  console.log(`Doctalk WASI E2E passed on port ${port} (${receivedFrames.length} frames)`);
} finally {
  if (hostChild && hostChild.exitCode === null) {
    hostChild.kill('SIGTERM');
    await new Promise((r) => setTimeout(r, 200));
    if (hostChild.exitCode === null) hostChild.kill('SIGKILL');
  }
  fs.rmSync(tmpDir, { recursive: true, force: true });
}
