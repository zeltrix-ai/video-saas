# Free Local AI Setup

This project uses a portable Ollama installation. Its binaries, models, logs,
and temporary files are kept under `E:\Clip SAAS`.

## Locations

- Ollama binary: `E:\Clip SAAS\tools\ollama\ollama.exe`
- Model storage: `E:\Clip SAAS\models\ollama`
- Runtime logs: `E:\Clip SAAS\runtime\ollama`
- Ollama configuration/profile: `E:\Clip SAAS\runtime\ollama\user`
- Temporary files: `E:\Clip SAAS\runtime\tmp`

## Start and stop

From PowerShell in the project folder:

```powershell
.\scripts\start-ollama.ps1
.\scripts\stop-ollama.ps1
```

The local API listens only on `http://127.0.0.1:11434`.
Ollama cloud execution is disabled by the launcher, so inference stays local.

## Health test

After starting Ollama, run:

```powershell
.\scripts\test-qwen.ps1
```

The expected result is `Qwen health test passed: LOCAL_QWEN_OK`.

## Model

The initial model is `qwen3-vl:2b-instruct`, selected for the laptop's 4 GB
NVIDIA GPU and limited system RAM. Long videos should be preprocessed into a
small set of frames and transcript segments before model inference.

## Validated on this laptop

- Ollama version: 0.32.15
- Model size on disk: 1.76 GB
- GPU: NVIDIA GeForce RTX 3050 Laptop GPU (4 GB VRAM)
- Controlled text response: passed
- Project-image title recognition: passed
- Cold text-model load and first response: about 63 seconds
- Warm project-image analysis: about 22 seconds
