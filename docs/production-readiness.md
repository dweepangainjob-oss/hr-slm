# Production Readiness Boundary

This repository now has a runnable development foundation and a CUDA-validated training path, but it is not a production deployment.

Completed in the current development path:

- Ollama `qwen2.5:7b-instruct` teacher model installed and structured-generation tested.
- CUDA-enabled HR-SLM forward pass and training checkpoint validated.
- PostgreSQL schema and employee repository boundary added.
- OIDC discovery/JWKS verifier added; it fails closed without signature validation.
- Restricted Kubernetes manifests added with non-root containers, probes, secrets, and default-deny networking.
- Rust gateway release compilation/tests pass.
- C++ runtime builds with MSVC and its model-format CTest suite passes 2/2.
- A local Kind cluster validates the gateway and web deployments at 2/2 ready replicas each.
- CUDA 13.4 `nvcc` compilation passes for the GTX 1650 `sm_75` target.
- MLIR 22 verification passes through WSL because Windows Application Control blocks the host `mlir-opt` executable.
- LLVM 22 assembly and lowering pass through WSL.
- Next.js dependency audit is clean and all 27 routes build.

Before production, complete and independently validate:

- Rust gateway replacement with OIDC/JWT, RBAC/ABAC, rate limiting, secure headers, and audit persistence.
- PostgreSQL repositories for all authoritative HR entities beyond the initial employee/leave boundary.
- Provider adapters for the selected knowledge, event, object, and model backends.
- PyTorch training/evaluation jobs with versioned datasets and measured reports.
- Native runtime benchmark coverage, GPU execution tests, and full MLIR-to-native lowering remain separate performance validation stages; compiler smoke validation is complete.
- MLIR/LLVM compiler passes that are implemented and tested, not only declared.
- Kubernetes secrets, network policies, backups, TLS, observability, and disaster recovery. Local Kind rollout is validated; production still requires registry digests, external secret management, TLS, backups, and disaster recovery.
- Security, integration, and end-to-end tests across the complete request lifecycle.

Never report benchmark values from the UI until the runtime has emitted actual measurements.
