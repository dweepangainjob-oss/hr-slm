import assert from "node:assert/strict";
import test from "node:test";

const baseUrl = process.env.HRSLM_GATEWAY_URL || "http://localhost:8085";

test("gateway exposes the real checkpoint-backed model status", async () => {
  const response = await fetch(`${baseUrl}/api/v1/model/status`);
  assert.equal(response.status, 200);
  const body = await response.json();
  const data = body.data || body;
  assert.equal(data.provider, "hybrid");
  assert.equal(data.mode, "offline");
  assert.equal(data.offlineReady, true);
  assert.ok(data.checkpoint, "checkpoint path should be discovered");
  assert.equal(data.hasCheckpoint, true);
});
