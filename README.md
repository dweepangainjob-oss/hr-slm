# HR-SLM: Secure Domain-Specific Small Language Model for Intelligent Human Resource Management

A production-grade AI-native HRMS platform with a custom domain-specific Small Language Model (SLM) at its core.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                        HR-SLM Platform                          │
├─────────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌──────────────┐  ┌────────────────────────┐  │
│  │   Frontend  │  │  API Gateway │  │  AI Orchestration      │  │
│  │  (Next.js)  │──│   (Rust)     │──│  Layer                 │  │
│  └─────────────┘  └──────────────┘  └───────────┬────────────┘  │
│                                                  │               │
│                    ┌─────────────────────────────┼───────────┐  │
│                    ▼                             ▼           ▼  │
│              ┌──────────┐                 ┌──────────┐ ┌──────┐ │
│              │  HR-SLM  │                 │   RAG    │ │Policy│ │
│              │ (Custom) │                 │ Engine   │ │Engine│ │
│              └────┬─────┘                 └────┬─────┘ └──┬───┘ │
│                   │                            │           │    │
│                   └────────────────────────────┼───────────┘    │
│                                                ▼                │
│                                         ┌──────────────┐        │
│                                         │ Tool Engine  │        │
│                                         └──────┬───────┘        │
│                                                │                │
│                                                ▼                │
│                                         ┌──────────────┐        │
│                                         │Security Eng. │        │
│                                         └──────┬───────┘        │
│                                                │                │
│                                                ▼                │
│                                         ┌──────────────┐        │
│                                         │  HRMS Core   │        │
│                                         └──────────────┘        │
└─────────────────────────────────────────────────────────────────┘
```

## Three Major Systems

### System 1 — Custom Small Language Model
- Modern decoder-only Transformer with RoPE, RMSNorm, GQA, SwiGLU
- Parameterized architecture supporting multiple model sizes
- Custom tokenizer with HR domain vocabulary
- 6-stage training pipeline (pretraining → instruction → tool-calling → policy → recruitment → safety)

### System 2 — HR Intelligence Engine
- **RAG**: Hybrid retrieval (semantic + keyword) with reranking and citations
- **Policy Engine**: Structured policy representation with rule extraction and graph relationships
- **Recruitment Intelligence**: JD analysis, resume parsing, evidence-based candidate matching
- **Tool Calling**: Secure tool registry with RBAC/ABAC authorization
- **Self-Correction**: Verification pipeline with policy grounding checks
- **Memory**: Modular short-term, long-term, and HR state memory

### System 3 — High-Performance AI Runtime
- **C++ Runtime**: Model loader, tensor abstraction, KV cache, batching, sampling
- **CUDA Kernels**: Matrix multiplication, attention, normalization, quantized ops
- **Rust Services**: API gateway, auth, tool execution, orchestration
- **MLIR/LLVM**: Model compiler pipeline with optimization passes
- **Optional Mojo**: Performance-critical kernels

## Quick Start

### Prerequisites
- Docker & Docker Compose
- Node.js 20+
- Rust 1.75+
- Python 3.11+ (for ML components)
- CUDA 12+ (for GPU acceleration)

### Development Mode (Ollama + Mock Services)
```bash
make setup
make dev
```

### AI Development Mode (Real RAG + Custom SLM Checkpoint)
```bash
make ai-dev
```

### Production Mode (Native Runtime + Kubernetes)
```bash
make prod
```

## Project Structure

```
hr-slm/
├── apps/
│   ├── web/              # Next.js HRMS frontend
│   ├── api-gateway/      # Rust API gateway
│   └── admin/            # Admin dashboard
├── services/
│   ├── ai-orchestrator/  # Intent, context, memory, routing
│   ├── hr-service/       # Employee, leave, attendance, payroll
│   ├── recruitment-service/
│   ├── policy-service/   # Policy parsing, graph, rules
│   ├── knowledge-service/# RAG ingestion, retrieval
│   ├── audit-service/    # Audit logging
│   └── runtime-service/  # Model runtime management
├── models/
│   ├── tokenizer/        # HR domain tokenizer
│   ├── architecture/     # Transformer architecture
│   ├── training/         # Training pipeline
│   ├── finetuning/       # Fine-tuning stages
│   ├── evaluation/       # Automated evaluation
│   └── checkpoints/      # Model checkpoints
├── inference/
│   ├── cpp-runtime/      # C++ inference engine
│   ├── cuda/             # CUDA kernels
│   ├── c-runtime/        # C low-level primitives
│   └── model-format/     # Versioned model format
├── compiler/
│   ├── mlir/             # MLIR dialect and passes
│   ├── llvm/             # LLVM integration
│   └── passes/           # Optimization passes
├── rag/
│   ├── ingestion/        # Document parsing, chunking
│   ├── embeddings/       # Embedding providers
│   ├── retrieval/        # Hybrid retrieval
│   ├── reranking/        # Cross-encoder reranking
│   └── adapters/         # Vector store adapters
├── policy/
│   ├── parser/           # Policy DSL parser
│   ├── graph/            # Policy graph
│   ├── rules/            # Rule engine
│   └── evaluator/        # Policy evaluation
├── recruitment/
│   ├── jd-analysis/      # Job description intelligence
│   ├── resume-parser/    # Resume extraction
│   ├── matching/         # Candidate-job matching
│   └── pipeline/         # Recruitment workflow
├── security/
│   ├── auth/             # Authentication (OAuth2/OIDC)
│   ├── authorization/    # RBAC/ABAC
│   ├── pii/              # PII detection
│   ├── sandbox/          # WASM sandbox
│   └── audit/            # Security audit
├── proto/                # gRPC/Protobuf contracts
├── database/
│   ├── migrations/       # SQL migrations
│   └── seeds/            # Synthetic seed data
├── infrastructure/
│   ├── docker/           # Dockerfiles
│   ├── kubernetes/       # K8s manifests
│   ├── helm/             # Helm charts
│   ├── prometheus/       # Prometheus rules
│   └── grafana/          # Grafana dashboards
├── tests/                # Integration tests
├── scripts/              # Utility scripts
├── docs/                 # Documentation
└── examples/             # Example configurations
```

## Configuration

All environment-specific configuration via `.env`:

```env
# Model
MODEL_PROVIDER=ollama
MODEL_NAME=hr-slm:latest
INFERENCE_BACKEND=native

# Database
DATABASE_URL=postgresql://user:pass@localhost:5432/hrslm
REDIS_URL=redis://localhost:6379

# Vector Store
VECTOR_BACKEND=qdrant
VECTOR_URL=http://localhost:6333

# Event Bus
EVENT_BUS=kafka
KAFKA_BROKERS=localhost:9092

# AI
EMBEDDING_MODEL=all-MiniLM-L6-v2
RERANKER_MODEL=cross-encoder/ms-marco-MiniLM-L-6-v2

# Security
JWT_SECRET=your-secret
ENCRYPTION_KEY=your-key
```

## Documentation

- [Architecture](docs/architecture.md)
- [Setup](docs/setup.md)
- [Development](docs/development.md)
- [Model Training](docs/model-training.md)
- [Dataset Pipeline](docs/dataset.md)
- [RAG Engine](docs/rag.md)
- [Policy Engine](docs/policy-engine.md)
- [Recruitment Intelligence](docs/recruitment.md)
- [Tool Calling](docs/tool-calling.md)
- [Security](docs/security.md)
- [Inference Runtime](docs/inference-runtime.md)
- [CUDA Kernels](docs/cuda.md)
- [MLIR Compiler](docs/mlir.md)
- [LLVM Integration](docs/llvm.md)
- [Deployment](docs/deployment.md)
- [Observability](docs/observability.md)
- [Testing](docs/testing.md)

## License

Apache 2.0 - See [LICENSE](LICENSE)