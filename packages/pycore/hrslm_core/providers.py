from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any, Protocol


@dataclass(frozen=True)
class Citation:
    source_id: str
    title: str
    section: str
    score: float


@dataclass(frozen=True)
class SearchResult:
    document_id: str
    text: str
    metadata: dict[str, Any] = field(default_factory=dict)
    score: float = 0.0


class ModelProvider(Protocol):
    name: str

    def generate(self, prompt: str, *, context: list[str] | None = None) -> str: ...


class KnowledgeStore(Protocol):
    def add(self, document_id: str, text: str, metadata: dict[str, Any] | None = None) -> None: ...
    def search(self, query: str, limit: int = 5, metadata: dict[str, Any] | None = None) -> list[SearchResult]: ...
    def delete(self, document_id: str) -> None: ...


class PolicyProvider(Protocol):
    def evaluate(self, policy_name: str, facts: dict[str, Any]) -> dict[str, Any]: ...


class ToolProvider(Protocol):
    def execute(self, name: str, arguments: dict[str, Any], principal: "Principal") -> dict[str, Any]: ...


@dataclass(frozen=True)
class Principal:
    subject: str
    roles: frozenset[str]
    attributes: dict[str, str] = field(default_factory=dict)
