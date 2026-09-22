import assert from "node:assert/strict";
import test from "node:test";

const baseUrl = process.env.HRSLM_GATEWAY_URL || "http://localhost:8080";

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

test("assistant returns intent and source", async () => {
  const response = await fetch(`${baseUrl}/api/v1/assistant/ask`, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ message: "How many annual leave days do I have?" }) });
  assert.equal(response.status, 200);
  const body = await response.json();
  const data = body.data || body;
  assert.equal(data.intent, "LEAVE");
  assert.ok(data.source);
});
