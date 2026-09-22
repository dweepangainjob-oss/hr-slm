from __future__ import annotations

import re
from dataclasses import dataclass
from .providers import KnowledgeStore, SearchResult


@dataclass
class InMemoryKnowledgeStore(KnowledgeStore):
    """Deterministic development adapter; production adapters implement the same contract."""

    documents: dict[str, SearchResult]

    def __init__(self) -> None:
        self.documents = {}

    def add(self, document_id: str, text: str, metadata: dict[str, object] | None = None) -> None:
        self.documents[document_id] = SearchResult(document_id, text, metadata or {})

    def delete(self, document_id: str) -> None:
        self.documents.pop(document_id, None)

    def search(self, query: str, limit: int = 5, metadata: dict[str, object] | None = None) -> list[SearchResult]:
        terms = set(re.findall(r"[a-z0-9]+", query.lower()))
        results: list[SearchResult] = []
        for document in self.documents.values():
            if metadata and any(document.metadata.get(key) != value for key, value in metadata.items()):
                continue
            words = set(re.findall(r"[a-z0-9]+", document.text.lower()))
            score = len(terms & words) / max(len(terms), 1)
            if score > 0:
                results.append(SearchResult(document.document_id, document.text, document.metadata, score))
        return sorted(results, key=lambda item: item.score, reverse=True)[:limit]


class HybridRetriever:
    def __init__(self, store: KnowledgeStore) -> None:
        self.store = store

    def retrieve(self, query: str, limit: int = 5, metadata: dict[str, object] | None = None) -> list[SearchResult]:
        return self.store.search(query, limit=limit, metadata=metadata)
