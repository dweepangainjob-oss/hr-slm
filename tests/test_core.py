from datetime import date
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[1] / "packages" / "pycore"))

from hrslm_core.policy import DeterministicPolicyEngine, LeavePolicy
from hrslm_core.providers import Principal
from hrslm_core.recruitment import Requirement, match_candidate
from hrslm_core.retrieval import HybridRetriever, InMemoryKnowledgeStore
from hrslm_core.security import AuthConfig, hash_password, issue_dev_token, verify_password
from hrslm_core.tools import SecureToolRegistry, ToolSpec


def test_retrieval_returns_matching_policy():
    store = InMemoryKnowledgeStore()
    store.add("leave", "Annual leave carry forward is capped at 15 days", {"category": "policy"})
    assert HybridRetriever(store).retrieve("carry forward leave")[0].document_id == "leave"


def test_policy_is_deterministic_and_versioned():
    engine = DeterministicPolicyEngine([LeavePolicy("annual", 15, frozenset({"active"}), date(2026, 1, 1), "3.2")])
    result = engine.evaluate_carry_forward(18, "active", date(2026, 9, 22))
    assert result["carry_forward_days"] == 15
    assert result["policy_version"] == "3.2"


def test_recruitment_reports_missing_evidence():
    result = match_candidate([Requirement("Python"), Requirement("Kubernetes")], "Python and AWS experience")
    assert result[0].strength == "strong"
    assert result[1].strength == "missing"


def test_sensitive_tool_requires_confirmation_and_role():
    registry = SecureToolRegistry()
    registry.register(ToolSpec("leave.create", frozenset({"employee"}), True, lambda _: {"created": True}))
    employee = Principal("emp-1", frozenset({"employee"}))
    assert registry.execute("leave.create", {}, employee)["status"] == "confirmation_required"
    assert registry.execute("leave.create", {}, employee, confirmed=True)["status"] == "executed"


def test_password_hash_and_token_are_non_plaintext():
    salt = b"development-salt-123"
    password_hash = hash_password("correct horse battery staple", salt)
    assert password_hash != "correct horse battery staple"
    assert verify_password("correct horse battery staple", salt, password_hash)
    token = issue_dev_token("emp-1", ["employee"], AuthConfig("development-secret"))
    assert token.count(".") == 2
