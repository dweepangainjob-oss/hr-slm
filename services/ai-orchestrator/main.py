"""Small development orchestrator exposing stable intelligence boundaries.

The service deliberately keeps authoritative facts in provider implementations and
never executes model-generated tools without registry authorization.
"""
from __future__ import annotations

import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "packages" / "pycore"))
from hrslm_core.providers import Principal
from hrslm_core.policy import DeterministicPolicyEngine, LeavePolicy
from hrslm_core.retrieval import HybridRetriever, InMemoryKnowledgeStore
from hrslm_core.tools import SecureToolRegistry, ToolSpec
from datetime import date

store = InMemoryKnowledgeStore()
store.add("annual-leave-v3.2", "Annual leave carry forward is capped at 15 days for active employees.", {"category": "policy", "version": "3.2"})
policy_engine = DeterministicPolicyEngine([LeavePolicy("annual_leave", 15, frozenset({"active"}), date(2026, 1, 1), "3.2")])
tools = SecureToolRegistry()
tools.register(ToolSpec("leave.get_balance", frozenset({"employee", "manager", "hr", "admin"}), False, lambda args: {"employee_id": args.get("employee_id", "emp-1042"), "available_days": 14}))

class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, body: dict[str, object]) -> None:
        encoded = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def do_GET(self) -> None:  # noqa: N802
        if self.path == "/health":
            self._send(200, {"status": "ok", "service": "ai-orchestrator", "provider": os.getenv("MODEL_PROVIDER", "mock")})
            return
        if self.path.startswith("/v1/knowledge/search"):
            results = store.search("annual leave carry forward")
            self._send(200, {"data": [result.__dict__ for result in results]})
            return
        self._send(404, {"error": "not_found"})

    def do_POST(self) -> None:  # noqa: N802
        if self.path != "/v1/policy/carry-forward":
            self._send(404, {"error": "not_found"})
            return
        length = int(self.headers.get("content-length", "0"))
        body = json.loads(self.rfile.read(length) or b"{}")
        result = policy_engine.evaluate_carry_forward(int(body.get("balance", 0)), str(body.get("employment_status", "active")))
        self._send(200, {"data": result})

    def log_message(self, format: str, *args: object) -> None:
        return


def main() -> None:
    port = int(os.getenv("PORT", "8081"))
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()


if __name__ == "__main__":
    main()
