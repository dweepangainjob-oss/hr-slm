# Stable Contracts

These contracts define the provider boundaries shared by the UI and services. Implementations may be mock, Ollama, PostgreSQL, Qdrant, native runtime, or Rust-backed without changing the intelligence layer.

Required provider boundaries:

- `ModelProvider`
- `KnowledgeProvider`
- `EmbeddingProvider`
- `RerankerProvider`
- `ToolProvider`
- `PolicyProvider`
- `EmployeeProvider`
- `RecruitmentProvider`
- `AuditProvider`
- `RuntimeProvider`
- `EventProvider`

The development gateway exposes these concepts through versioned HTTP endpoints while production services can use gRPC contracts from `proto/`.
