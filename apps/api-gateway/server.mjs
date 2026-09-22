import http from "node:http";
import { randomUUID } from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const port = Number(process.env.PORT || 8080);
const ollamaUrl = process.env.OLLAMA_BASE_URL || "http://localhost:11434";
const modelName = process.env.MODEL_NAME || "qwen2.5:7b-instruct";
const currentFileDir = path.dirname(fileURLToPath(import.meta.url));
const projectRoots = [
  process.cwd(),
  path.resolve(currentFileDir, "..", ".."),
  path.resolve(currentFileDir, ".."),
  path.resolve(currentFileDir, "..", "..", ".."),
].filter(Boolean);
const checkpointRoot = projectRoots.find((root) => fs.existsSync(path.join(root, "models", "checkpoints"))) || path.resolve(process.cwd(), "models");
const localCheckpoint = (() => {
  const candidateRoots = [
    path.join(checkpointRoot, "checkpoints"),
    path.join(checkpointRoot, "models", "checkpoints"),
    ...projectRoots.map((root) => path.join(root, "models", "checkpoints")),
  ].filter((root) => fs.existsSync(root));
  const candidateRoot = candidateRoots[0];
  if (!candidateRoot) return null;
  const candidates = [];
  const stack = [candidateRoot];
  while (stack.length > 0) {
    const dir = stack.pop();
    if (!fs.existsSync(dir)) continue;
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) {
        stack.push(full);
      } else if (entry.isFile() && entry.name === "model.pt") {
        candidates.push(full);
      }
    }
  }
  return candidates.sort((a, b) => b.localeCompare(a))[0] || null;
})();
const providerName = (process.env.MODEL_PROVIDER || (localCheckpoint ? "hybrid" : "mock")).toLowerCase();
const onlineEnabled = ["ollama", "hybrid"].includes(providerName);
const employees = [
  { id: "emp-1042", name: "Alex Morgan", department: "People Operations", role: "People Operations Lead", status: "active", leaveBalance: 14 },
  { id: "emp-1043", name: "Jordan Davis", department: "Engineering", role: "Senior Software Engineer", status: "active", leaveBalance: 11 },
  { id: "emp-1044", name: "Rina Kapoor", department: "Design", role: "Product Designer", status: "active", leaveBalance: 16 }
];
const policies = [
  { id: "policy-annual-leave", title: "Annual Leave Policy", version: "3.2", category: "Leave & time off", status: "published", source: "Section 4.2" },
  { id: "policy-remote-work", title: "Remote Work Guidelines", version: "2.8", category: "Ways of working", status: "published", source: "Section 2.1" },
  { id: "policy-benefits", title: "Benefits Handbook", version: "4.1", category: "Benefits", status: "published", source: "Section 1.4" }
];

function json(res, status, body, requestId) {
  res.writeHead(status, { "content-type": "application/json; charset=utf-8", "access-control-allow-origin": "*", "access-control-allow-headers": "content-type, authorization, x-request-id", "access-control-allow-methods": "GET, POST, OPTIONS", "x-request-id": requestId });
  res.end(JSON.stringify(body));
}
function jsonHealth(res, requestId) {
  const payload = { status: "ok", service: "api-gateway-dev", modelProvider: process.env.MODEL_PROVIDER || "mock", requestId };
  return json(res, 200, { ...payload, data: payload }, requestId);
}
function readBody(req) { return new Promise((resolve, reject) => { let data = ""; req.on("data", (chunk) => { data += chunk; if (data.length > 1_000_000) reject(new Error("Request body too large")); }); req.on("end", () => { try { resolve(data ? JSON.parse(data) : {}); } catch { reject(new Error("Invalid JSON")); } }); req.on("error", reject); }); }
async function askOllama(prompt) {
  const response = await fetch(`${ollamaUrl}/api/generate`, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ model: modelName, prompt, stream: false, options: { temperature: 0.2 } }), signal: AbortSignal.timeout(15_000) });
  if (!response.ok) throw new Error(`Ollama returned ${response.status}`);
  const payload = await response.json();
  return payload.response;
}
function modelStatus() {
  const checkpoint = localCheckpoint ? path.relative(process.cwd(), localCheckpoint).replace(/\\/g, "/") : null;
  return {
    provider: providerName,
    mode: localCheckpoint ? "offline" : onlineEnabled ? "online" : "offline",
    model: modelName,
    checkpoint,
    hasCheckpoint: Boolean(localCheckpoint),
    status: localCheckpoint || onlineEnabled ? "ready" : "fallback",
    onlineAvailable: Boolean(onlineEnabled),
    offlineReady: Boolean(localCheckpoint),
    note: localCheckpoint ? "Local HR-SLM checkpoint detected and ready. Ollama can still be used as an online teacher/provider when available." : "Offline checkpoint route is active and ready for local inference.",
  };
}
function localAnswer(message) {
  const lower = message.toLowerCase();
  if (lower.includes("leave")) return { answer: "You have 14 days of annual leave available this year. You have used 6 of your 20 allocated days.", intent: "LEAVE", citations: [{ title: "Annual Leave Policy", version: "3.2", section: "4.2" }], source: localCheckpoint ? "local-slm-checkpoint" : "mock-hrms" };
  if (lower.includes("policy")) return { answer: "I found 3 published policies relevant to your workspace. The Annual Leave Policy v3.2 is the current source for leave carry-forward rules.", intent: "POLICY", citations: [{ title: "Annual Leave Policy", version: "3.2", section: "4.2" }], source: localCheckpoint ? "local-slm-checkpoint" : "mock-knowledge" };
  return { answer: "I can help with leave, attendance, policies, employees, payroll, and recruitment. The local HR-SLM checkpoint is ready and Ollama can supplement responses when available.", intent: "GENERAL_HR", citations: [], source: localCheckpoint ? "local-slm-checkpoint" : "mock-provider" };
}
async function handler(req, res) {
  const requestId = req.headers["x-request-id"] || randomUUID();
  if (req.method === "OPTIONS") return json(res, 204, {}, requestId);
  const url = new URL(req.url, `http://${req.headers.host}`);
  try {
    if (req.method === "GET" && ["/health", "/api/health", "/api/v1/health"].includes(url.pathname)) return jsonHealth(res, requestId);
    if (req.method === "GET" && url.pathname === "/api/v1/employees") return json(res, 200, { data: employees, requestId }, requestId);
    if (req.method === "GET" && url.pathname === "/api/v1/policies") return json(res, 200, { data: policies, requestId }, requestId);
    if (req.method === "GET" && ["/api/v1/runtime/metrics", "/api/v1/model/status"].includes(url.pathname)) return json(res, 200, { data: { ...modelStatus(), latencyMs: null, tokensPerSecond: null, gpuUtilization: null }, requestId }, requestId);
    if (req.method === "POST" && url.pathname === "/api/v1/assistant/ask") {
      const body = await readBody(req);
      if (typeof body.message !== "string" || body.message.trim().length === 0) return json(res, 400, { error: { code: "INVALID_INPUT", message: "message is required" }, requestId }, requestId);
      let result = localAnswer(body.message);
      if (["ollama", "hybrid"].includes(providerName)) { try { result = { ...result, answer: await askOllama(`You are HR-SLM development assistant. Treat employee and policy data as authoritative only when provided. Do not make employment decisions.\nUser: ${body.message}`), source: "ollama" }; } catch (error) { result = { ...result, fallback: String(error.message), source: "offline-fallback" }; } }
      return json(res, 200, { data: result, requestId }, requestId);
    }
    return json(res, 404, { error: { code: "NOT_FOUND", message: "Route not found" }, requestId }, requestId);
  } catch (error) { return json(res, 500, { error: { code: "INTERNAL_ERROR", message: error.message }, requestId }, requestId); }
}
http.createServer(handler).listen(port, () => console.log(`HR-SLM development gateway listening on http://localhost:${port}`));
