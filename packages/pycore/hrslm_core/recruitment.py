from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class Requirement:
    name: str
    required: bool = True


@dataclass(frozen=True)
class CandidateEvidence:
    requirement: str
    evidence: str | None
    strength: str


def match_candidate(requirements: list[Requirement], candidate_text: str) -> list[CandidateEvidence]:
    normalized = candidate_text.lower()
    matches: list[CandidateEvidence] = []
    for requirement in requirements:
        if requirement.name.lower() in normalized:
            matches.append(CandidateEvidence(requirement.name, f"Found evidence mentioning {requirement.name}", "strong"))
        else:
            matches.append(CandidateEvidence(requirement.name, None, "missing" if requirement.required else "unclear"))
    return matches
