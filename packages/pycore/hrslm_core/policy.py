from __future__ import annotations

from dataclasses import dataclass
from datetime import date
from typing import Any


@dataclass(frozen=True)
class LeavePolicy:
    name: str
    maximum_carry_forward: int
    eligible_employment_statuses: frozenset[str]
    effective_from: date
    version: str


class DeterministicPolicyEngine:
    def __init__(self, policies: list[LeavePolicy]) -> None:
        self.policies = policies

    def current_leave_policy(self, on_date: date | None = None) -> LeavePolicy:
        target = on_date or date.today()
        candidates = [policy for policy in self.policies if policy.effective_from <= target]
        if not candidates:
            raise ValueError("No effective leave policy exists")
        return max(candidates, key=lambda policy: policy.effective_from)

    def evaluate_carry_forward(self, balance: int, employment_status: str, on_date: date | None = None) -> dict[str, Any]:
        policy = self.current_leave_policy(on_date)
        eligible = employment_status in policy.eligible_employment_statuses
        carried = min(max(balance, 0), policy.maximum_carry_forward) if eligible else 0
        return {"eligible": eligible, "balance": balance, "carry_forward_days": carried, "maximum_days": policy.maximum_carry_forward, "policy_version": policy.version}
