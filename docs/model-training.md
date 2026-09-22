# HR-SLM Model Training

## Model choice

The initial teacher model is `qwen2.5:7b-instruct` served by Ollama.

Why:

- strong instruction following for HR workflows
- reliable structured JSON/tool-call generation
- suitable for synthetic data generation and baseline evaluation
- replaceable through `MODEL_NAME` and `MODEL_PROVIDER`

The teacher is not the HR-SLM. Ollama does not train the custom model. The student is the configurable PyTorch decoder-only Transformer in `models/architecture/hr_slm.py`.

## Setup

```powershell
$env:Path = "$env:LOCALAPPDATA\Programs\Ollama;$env:Path"
ollama pull qwen2.5:7b-instruct
python scripts/generate_synthetic_data.py --count 10 --category policy
python scripts/prepare_continual_dataset.py
```

Generated data is quarantined. Review it for correctness, privacy, policy grounding, and unsafe tool behavior. Copy only approved records to `models/datasets/approved/continual.jsonl`.

## Continual learning

Continual learning is a controlled supervised fine-tuning cycle, not autonomous self-modification:

```powershell
.\scripts\run_continual_learning.ps1
```

The script requires at least 128 approved samples, writes a timestamped checkpoint, and does not replace the active model automatically. Run evaluation and promote manually after regression checks.

The current training entry point performs a small smoke training run. A production training run still requires a real tokenizer, packed text batches, checkpoint resume, validation metrics, mixed precision, distributed training configuration, and a GPU-compatible PyTorch installation.

## Roles

- Ollama teacher: generation, baseline inference, synthetic examples, evaluation
- HR-SLM student: PyTorch training and domain specialization
- Native runtime: production inference after model-format conversion and measured validation
