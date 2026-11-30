import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import { spawn } from "node:child_process";
import { createServer } from "node:net";
import { setTimeout as delay } from "node:timers/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const externalUrl = process.env.HRSLM_GATEWAY_URL;
const gatewayDirectory = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "apps", "api-gateway");
let baseUrl = externalUrl;
let gatewayProcess;
let gatewayStartError;

async function availablePort() {
  const server = createServer();
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(0, "127.0.0.1", resolve);
  });
  const address = server.address();
  if (!address || typeof address === "string") {
    throw new Error("Could not determine an available gateway test port");
  }
  await new Promise((resolve, reject) => {
    server.close((error) => (error ? reject(error) : resolve()));
  });
  return address.port;
}

before(async () => {
  if (externalUrl) return;

  const port = await availablePort();
  baseUrl = `http://127.0.0.1:${port}`;
  gatewayProcess = spawn(process.execPath, ["server.mjs"], {
    cwd: gatewayDirectory,
    env: { ...process.env, PORT: String(port), MODEL_PROVIDER: "mock" },
    stdio: "ignore",
  });
  gatewayProcess.once("error", (error) => {
    gatewayStartError = error;
  });

  let lastError;
  const deadline = Date.now() + 5000;
  while (Date.now() < deadline) {
    if (gatewayStartError) {
      throw new Error(`Could not start gateway: ${gatewayStartError.message}`);
    }
    if (gatewayProcess.exitCode !== null) {
      throw new Error(`Gateway exited before becoming healthy (exit ${gatewayProcess.exitCode})`);
    }
    try {
      const response = await fetch(`${baseUrl}/health`, { signal: AbortSignal.timeout(500) });
      if (response.ok) return;
    } catch (error) {
      lastError = error;
    }
    await delay(100);
  }
  gatewayProcess.kill();
  throw new Error(`Gateway did not become healthy within 5 seconds: ${lastError}`);
});

after(async () => {
  if (!gatewayProcess || gatewayProcess.exitCode !== null || gatewayStartError) return;
  const exited = new Promise((resolve) => gatewayProcess.once("exit", resolve));
  gatewayProcess.kill();
  await exited;
});

test("gateway health is available", async () => {
  const response = await fetch(`${baseUrl}/health`);
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.status, "ok");
});

test("gateway compatibility health route is available", async () => {
  const response = await fetch(`${baseUrl}/api/v1/health`);
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.status || body.data?.status, "ok");
});

test("gateway reports local model readiness", async () => {
  const response = await fetch(`${baseUrl}/api/v1/model/status`);
  assert.equal(response.status, 200);
  const body = await response.json();
  const data = body.data || body;
  assert.equal(data.provider, "mock");
  assert.equal(data.mode, "offline");
  assert.equal(typeof data.offlineReady, "boolean");
  assert.equal(data.offlineReady, Boolean(data.checkpoint));
  assert.equal(data.onlineAvailable, false);
});

test("assistant returns intent and source", async () => {
  const response = await fetch(`${baseUrl}/api/v1/assistant/ask`, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ message: "How many annual leave days do I have?" }) });
  assert.equal(response.status, 200);
  const body = await response.json();
  const data = body.data || body;
  assert.equal(data.intent, "LEAVE");
  assert.ok(data.source);
});
