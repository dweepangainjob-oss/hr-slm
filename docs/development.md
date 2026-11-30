# Development Mode

The verified local development path currently uses:

- Next.js UI at `http://localhost:3001`
- Node development gateway at `http://localhost:8080`
- Python AI orchestrator at `http://localhost:8081`
- Mock HR, policy, audit, and runtime providers behind versioned endpoints
- PostgreSQL/Redis/Qdrant/Ollama through Docker Compose when Docker is available

Start without Docker:

```powershell
cd apps/web
npm install
Start-Process powershell -ArgumentList '-NoExit', '-Command', 'cd ..\\api-gateway; npm run dev'
npm run dev
```

Start the complete local development stack:

```powershell
.\\scripts\\ollama-setup.ps1
 docker compose up --build
```

Ollama is a provider for local inference, synthetic data, fallback responses, and evaluation. It is not a training framework. Custom HR-SLM training belongs in `models/training` and requires a compatible PyTorch installation and suitable data/GPU resources.

## Project checks

The web lint command uses the ESLint CLI supported by Next.js 16. The gateway integration test starts and stops its own local development server; set `HRSLM_GATEWAY_URL` only when testing an already-running gateway.

```powershell
cd apps/web
npm ci
npm run lint
npm run typecheck
npm run build

cd ..\..
node --test tests/test_gateway.mjs
$env:PYTHONPATH = "packages/pycore"
python -m pytest tests/test_core.py -q
cargo test --manifest-path apps/api-gateway/Cargo.toml --locked
```

`make web-test` runs the web type-check and production build. Model-status coverage runs against the locally started gateway and does not require Docker or a checkpoint artifact.

Native runtime checks are opt-in:

```powershell
cmake -S inference/cpp-runtime -B inference/cpp-runtime/build
cmake --build inference/cpp-runtime/build --config Release
ctest --test-dir inference/cpp-runtime/build -C Release --output-on-failure
```

CUDA and MLIR/LLVM builds require their platform toolchains and are not silently substituted with CPU results.

## Kubernetes validation

With Docker Desktop running and Kind installed:

```powershell
$kind = Get-Command kind
kind create cluster --name hrslm
kind load docker-image hr-slm-api-gateway:latest hr-slm-web:production --name hrslm
kubectl apply -f infrastructure/kubernetes/namespace.yaml -f infrastructure/kubernetes/config.yaml -f infrastructure/kubernetes/application.yaml -f infrastructure/kubernetes/network-policy.yaml
kubectl rollout status deployment/hrslm-gateway -n hrslm
kubectl rollout status deployment/hrslm-web -n hrslm
```

The local validation images use `imagePullPolicy: Never`; production must replace those image names with immutable registry digests and provision secrets through a secret manager.

The development gateway uses mock providers intentionally. It does not claim PostgreSQL-backed authorization, production identity, or model benchmarks. Those are production implementation boundaries and must be completed before deployment.
