# HR-SLM Training

Ollama is a model-serving and data-generation provider; it does not train this Transformer. The actual training entry point belongs here and uses PyTorch when installed.

Planned stages are configuration-driven: domain pretraining, instruction tuning, tool calling, policy specialization, recruitment specialization, and safety tuning.

GPU training requirements are intentionally explicit: install a compatible PyTorch CUDA build, provide versioned datasets, and run measurements before reporting metrics.
