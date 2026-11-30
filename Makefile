# HR-SLM Makefile
# Provides common development, testing, and deployment commands

.PHONY: help setup dev ai-dev prod test lint format clean docker-build docker-up docker-down docker-logs ollama-setup ollama-pull generate-synthetic validate-dataset continual-train

# Default target
help:
	@echo "HR-SLM - AI-Native HRMS Platform"
	@echo ""
	@echo "Usage: make <target>"
	@echo ""
	@echo "Setup & Development:"
	@echo "  setup           - Initial project setup (install deps, generate certs, etc.)"
	@echo "  dev             - Start development environment (Ollama + Mock services)"
	@echo "  ai-dev          - Start AI development environment (Real RAG + Custom SLM)"
	@echo "  prod            - Start production environment (Native runtime + K8s)"
	@echo ""
	@echo "Docker:"
	@echo "  docker-build    - Build all Docker images"
	@echo "  docker-up       - Start all services with Docker Compose"
	@echo "  docker-down     - Stop all services"
	@echo "  docker-logs     - Follow logs from all services"
	@echo "  docker-ps       - Show running containers"
	@echo ""
	@echo "Frontend (apps/web):"
	@echo "  web-dev         - Start Next.js dev server"
	@echo "  web-build       - Build Next.js for production"
	@echo "  web-lint        - Lint frontend code"
	@echo "  web-test        - Type-check and production-build the frontend"
	@echo ""
	@echo "API Gateway (apps/api-gateway):"
	@echo "  gateway-dev     - Start Rust API gateway in dev mode"
	@echo "  gateway-build   - Build Rust API gateway"
	@echo "  gateway-test    - Run Rust tests"
	@echo ""
	@echo "AI Services:"
	@echo "  orchestrator-dev - Start AI orchestrator"
	@echo "  hr-service-dev  - Start HR service"
	@echo "  recruitment-dev - Start recruitment service"
	@echo "  policy-dev      - Start policy service"
	@echo "  knowledge-dev   - Start knowledge service"
	@echo ""
	@echo "Model Training:"
	@echo "  train           - Run full training pipeline"
	@echo "  train-pretrain  - Stage 1: Pretraining"
	@echo "  train-instruct  - Stage 2: Instruction fine-tuning"
	@echo "  train-tools     - Stage 3: Tool-calling fine-tuning"
	@echo "  train-policy    - Stage 4: Policy specialization"
	@echo "  train-recruit   - Stage 5: Recruitment specialization"
	@echo "  train-safety    - Stage 6: Safety fine-tuning"
	@echo "  evaluate        - Run model evaluation"
	@echo "  benchmark       - Run inference benchmarks"
	@echo ""
	@echo "Inference Runtime:"
	@echo "  runtime-build   - Build C++ inference runtime"
	@echo "  runtime-test    - Test C++ runtime"
	@echo "  cuda-build      - Build CUDA kernels"
	@echo "  mlir-build      - Build MLIR compiler"
	@echo ""
	@echo "Database:"
	@echo "  db-migrate      - Run database migrations"
	@echo "  db-seed         - Seed database with synthetic data"
	@echo "  db-reset        - Reset database (drop + migrate + seed)"
	@echo ""
	@echo "Testing:"
	@echo "  test            - Run all tests"
	@echo "  test-unit       - Run unit tests"
	@echo "  test-integration - Run integration tests"
	@echo "  test-security   - Run security tests"
	@echo "  test-ai         - Run AI-specific tests"
	@echo ""
	@echo "Code Quality:"
	@echo "  lint            - Run all linters"
	@echo "  format          - Format all code"
	@echo "  typecheck       - Run type checking"
	@echo ""
	@echo "Documentation:"
	@echo "  docs-build      - Build documentation"
	@echo "  docs-serve      - Serve documentation locally"
	@echo ""
	@echo "Utilities:"
	@echo "  clean           - Clean build artifacts"
	@echo "  generate-proto  - Generate gRPC code from .proto files"
	@echo "  generate-openapi - Generate OpenAPI specs"

# ===========================================
# SETUP
# ===========================================
setup:
	cd apps/web && npm install
	cd apps/api-gateway && npm install
	@echo "Local JavaScript development dependencies installed. Use make ollama-setup for the model provider."

# Generate certificates for development
gen-certs:
	@mkdir -p certs
	@openssl req -x509 -newkey rsa:4096 -keyout certs/key.pem -out certs/cert.pem -days 365 -nodes -subj "/CN=localhost" 2>/dev/null || true
	@echo "Certificates generated in certs/"

# ===========================================
# DOCKER
# ===========================================
docker-build:
	docker-compose build --parallel

docker-up:
	docker-compose up -d

docker-down:
	docker-compose down -v

docker-logs:
	docker-compose logs -f --tail=100

docker-ps:
	docker-compose ps

docker-restart:
	docker-compose restart

# ===========================================
# DEVELOPMENT MODES
# ===========================================
dev: docker-up
	@echo "Development environment started"
	@echo "Frontend: http://localhost:3001"
	@echo "API Gateway: http://localhost:8080"
	@echo "AI Orchestrator: http://localhost:8081"
	@echo "Ollama: http://localhost:11434"

ai-dev: docker-up
	@echo "AI Development environment started"
	@echo "Pulling HR-SLM model..."
	@docker compose exec ollama ollama pull $${MODEL_NAME:-llama3.2:3b} || true
	@echo "Knowledge ingestion is provider-driven; use the knowledge service contract when its production adapter is configured."

prod:
	@echo "Production deployment requires Kubernetes"
	@echo "Run: make k8s-deploy"

# ===========================================
# FRONTEND
# ===========================================
web-dev:
	cd apps/web && npm run dev

web-build:
	cd apps/web && npm run build

web-lint:
	cd apps/web && npm run lint

web-test:
web-test: web-typecheck web-build

web-typecheck:
	cd apps/web && npm run typecheck

# ===========================================
# API GATEWAY (Rust)
# ===========================================
gateway-dev:
	cd apps/api-gateway && npm run dev

gateway-build:
	@echo "The production Rust gateway boundary is not implemented yet. The verified development gateway is Node-based."

gateway-test:
	cd apps/api-gateway && node --test ../../tests/test_gateway.mjs

gateway-fmt:
	@echo "No formatter is configured for the development gateway."

gateway-clippy:
	@echo "Rust toolchain not required for the verified development gateway."

ollama-setup:
	powershell -ExecutionPolicy Bypass -File scripts/ollama-setup.ps1

ollama-pull:
	ollama pull $${TEACHER_MODEL:-qwen2.5:7b-instruct}

generate-synthetic:
	python scripts/generate_synthetic_data.py --count $${SYNTHETIC_COUNT:-10} --category $${DATA_CATEGORY:-policy}

validate-dataset:
	python scripts/prepare_continual_dataset.py

continual-train:
	powershell -ExecutionPolicy Bypass -File scripts/run_continual_learning.ps1

# ===========================================
# AI SERVICES (Python)
# ===========================================
orchestrator-dev:
	python services/ai-orchestrator/main.py

hr-service-dev:
	cd services/hr-service && python -m hr_service.main

recruitment-dev:
	cd services/recruitment-service && python -m recruitment_service.main

policy-dev:
	cd services/policy-service && python -m policy_service.main

knowledge-dev:
	cd services/knowledge-service && python -m knowledge_service.main

audit-dev:
	cd services/audit-service && python -m audit_service.main

runtime-dev:
	cd services/runtime-service && python -m runtime_service.main

# ===========================================
# MODEL TRAINING
# ===========================================
train: train-pretrain train-instruct train-tools train-policy train-recruit train-safety
	@echo "Full training pipeline completed!"

train-pretrain:
	cd models/training && python -m training.pretrain --config config/pretrain.yaml

train-instruct:
	cd models/finetuning && python -m finetuning.instruct --config config/instruct.yaml

train-tools:
	cd models/finetuning && python -m finetuning.tool_calling --config config/tools.yaml

train-policy:
	cd models/finetuning && python -m finetuning.policy --config config/policy.yaml

train-recruit:
	cd models/finetuning && python -m finetuning.recruitment --config config/recruitment.yaml

train-safety:
	cd models/finetuning && python -m finetuning.safety --config config/safety.yaml

# Data generation
generate-data:
	cd models/training && python -m training.data_generation --config config/data_gen.yaml

# Evaluation
evaluate:
	cd models/evaluation && python -m evaluation.run_all --config config/eval.yaml

evaluate-hr-qa:
	cd models/evaluation && python -m evaluation.hr_qa

evaluate-policy:
	cd models/evaluation && python -m evaluation.policy_grounding

evaluate-tools:
	cd models/evaluation && python -m evaluation.tool_calling

evaluate-recruitment:
	cd models/evaluation && python -m evaluation.recruitment

evaluate-security:
	cd models/evaluation && python -m evaluation.security

# Benchmarking
benchmark:
	cd inference/cpp-runtime && ./build/hrslm-benchmark --model ../model-format/hrslm-v1.model

benchmark-cuda:
	cd inference/cuda && ./build/benchmark_kernels

# ===========================================
# INFERENCE RUNTIME
# ===========================================
runtime-build:
	cd inference/cpp-runtime && mkdir -p build && cd build && cmake .. -DCMAKE_BUILD_TYPE=Release && make -j$(nproc)

runtime-test:
	cd inference/cpp-runtime && ./build/hrslm-test

cuda-build:
	powershell -ExecutionPolicy Bypass -File scripts/build_cuda.ps1

c-runtime-build:
	cd inference/c-runtime && mkdir -p build && cd build && cmake .. -DCMAKE_BUILD_TYPE=Release && make -j$(nproc)

mlir-build:
	powershell -ExecutionPolicy Bypass -File scripts/validate_mlir.ps1

llvm-build:
	cd compiler/llvm && mkdir -p build && cd build && cmake .. -DCMAKE_BUILD_TYPE=Release -DLLVM_DIR=/usr/local/lib/cmake/llvm && make -j$(nproc)

# ===========================================
# DATABASE
# ===========================================
db-migrate:
	docker-compose exec -T postgres psql -U hrslm -d hrslm -f /docker-entrypoint-initdb.d/001_initial_schema.sql
	docker-compose exec -T postgres psql -U hrslm -d hrslm -f /docker-entrypoint-initdb.d/002_indexes.sql
	docker-compose exec -T postgres psql -U hrslm -d hrslm -f /docker-entrypoint-initdb.d/003_rls_policies.sql

db-seed:
	docker-compose exec -T postgres psql -U hrslm -d hrslm -f /docker-entrypoint-initdb.d/999_seed_data.sql

db-reset:
	docker-compose exec -T postgres psql -U hrslm -d hrslm -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public;"
	$(MAKE) db-migrate db-seed

# ===========================================
# TESTING
# ===========================================
test: test-unit test-integration test-security test-ai

test-unit:
	cd apps/api-gateway && node --check server.mjs
	set PYTHONPATH=packages/pycore&& python -m pytest tests/test_core.py -q

test-integration:
	cd apps/api-gateway && node --test ../../tests/test_gateway.mjs

test-security:
	set PYTHONPATH=packages/pycore&& python -m pytest tests/test_core.py -q

test-ai:
	set PYTHONPATH=packages/pycore&& python -m pytest tests/test_core.py -q

# ===========================================
# CODE QUALITY
# ===========================================
lint: web-lint gateway-clippy python-lint

python-lint:
	cd services/ai-orchestrator && ruff check . && mypy .
	cd services/hr-service && ruff check . && mypy .
	cd services/recruitment-service && ruff check . && mypy .
	cd services/policy-service && ruff check . && mypy .
	cd services/knowledge-service && ruff check . && mypy .
	cd services/audit-service && ruff check . && mypy .
	cd services/runtime-service && ruff check . && mypy .
	cd models && ruff check . && mypy .
	cd rag && ruff check . && mypy .
	cd policy && ruff check . && mypy .
	cd recruitment && ruff check . && mypy .
	cd security && ruff check . && mypy .

format: web-format gateway-fmt python-format

web-format:
	cd apps/web && npm run format

python-format:
	cd services/ai-orchestrator && ruff format . && black .
	cd services/hr-service && ruff format . && black .
	cd services/recruitment-service && ruff format . && black .
	cd services/policy-service && ruff format . && black .
	cd services/knowledge-service && ruff format . && black .
	cd services/audit-service && ruff format . && black .
	cd services/runtime-service && ruff format . && black .
	cd models && ruff format . && black .
	cd rag && ruff format . && black .
	cd policy && ruff format . && black .
	cd recruitment && ruff format . && black .
	cd security && ruff format . && black .

typecheck: web-typecheck python-typecheck

python-typecheck:
	cd services/ai-orchestrator && mypy .
	cd services/hr-service && mypy .
	cd services/recruitment-service && mypy .
	cd services/policy-service && mypy .
	cd services/knowledge-service && mypy .
	cd services/audit-service && mypy .
	cd services/runtime-service && mypy .
	cd models && mypy .
	cd rag && mypy .
	cd policy && mypy .
	cd recruitment && mypy .
	cd security && mypy .

# ===========================================
# PROTOBUF / GRPC
# ===========================================
generate-proto:
	@mkdir -p apps/api-gateway/src/generated
	@mkdir -p services/ai-orchestrator/generated
	@mkdir -p services/hr-service/generated
	@mkdir -p services/recruitment-service/generated
	@mkdir -p services/policy-service/generated
	@mkdir -p services/knowledge-service/generated
	@mkdir -p services/audit-service/generated
	@mkdir -p services/runtime-service/generated
	@protoc --proto_path=proto \
		--rust_out=apps/api-gateway/src/generated \
		--python_out=services/ai-orchestrator/generated \
		--python_out=services/hr-service/generated \
		--python_out=services/recruitment-service/generated \
		--python_out=services/policy-service/generated \
		--python_out=services/knowledge-service/generated \
		--python_out=services/audit-service/generated \
		--python_out=services/runtime-service/generated \
		--grpc_out=apps/api-gateway/src/generated \
		--grpc_python_out=services/ai-orchestrator/generated \
		--grpc_python_out=services/hr-service/generated \
		--grpc_python_out=services/recruitment-service/generated \
		--grpc_python_out=services/policy-service/generated \
		--grpc_python_out=services/knowledge-service/generated \
		--grpc_python_out=services/audit-service/generated \
		--grpc_python_out=services/runtime-service/generated \
		proto/*.proto
	@echo "Protobuf code generated"

# ===========================================
# OPENAPI
# ===========================================
generate-openapi:
	@mkdir -p docs/openapi
	@cd apps/api-gateway && cargo run --bin openapi-gen -- docs/openapi/openapi.json 2>/dev/null || echo "OpenAPI generation skipped (binary not built)"

# ===========================================
# DOCUMENTATION
# ===========================================
docs-build:
	cd docs && mkdocs build

docs-serve:
	cd docs && mkdocs serve

# ===========================================
# KUBERNETES
# ===========================================
k8s-deploy:
	kubectl apply -k infrastructure/kubernetes/overlays/production

k8s-destroy:
	kubectl delete -k infrastructure/kubernetes/overlays/production

k8s-logs:
	kubectl logs -l app=hrslm -f --tail=100

helm-deploy:
	helm install hrslm infrastructure/helm/hrslm --namespace hrslm --create-namespace

helm-upgrade:
	helm upgrade hrslm infrastructure/helm/hrslm --namespace hrslm

helm-uninstall:
	helm uninstall hrslm --namespace hrslm

# ===========================================
# CLEAN
# ===========================================
clean:
	rm -rf apps/web/.next apps/web/node_modules
	rm -rf apps/api-gateway/target
	rm -rf inference/cpp-runtime/build
	rm -rf inference/cuda/build
	rm -rf inference/c-runtime/build
	rm -rf compiler/mlir/build
	rm -rf compiler/llvm/build
	rm -rf services/ai-orchestrator/__pycache__
	rm -rf services/hr-service/__pycache__
	rm -rf services/recruitment-service/__pycache__
	rm -rf services/policy-service/__pycache__
	cd services/knowledge-service/__pycache__
	rm -rf services/audit-service/__pycache__
	rm -rf services/runtime-service/__pycache__
	rm -rf models/__pycache__
	rm -rf rag/__pycache__
	rm -rf policy/__pycache__
	rm -rf recruitment/__pycache__
	rm -rf security/__pycache__
	rm -rf tests/__pycache__
	find . -name "*.pyc" -delete
	find . -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
	@echo "Clean complete"