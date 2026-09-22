# Compiler Boundary

The compiler consumes the versioned HR-SLM graph and lowers supported operations through MLIR to LLVM/CUDA targets.

Current status:

- Model format and runtime ABI are defined under `inference/cpp-runtime`.
- MLIR and LLVM are optional build dependencies and are not installed in this environment.
- No compiler optimization is reported as implemented until an MLIR toolchain builds and tests the pass.
- The first supported kernel boundary is tensor scaling in `inference/cuda/kernels.cu`; it is hardware-dependent and must be benchmarked before use.
