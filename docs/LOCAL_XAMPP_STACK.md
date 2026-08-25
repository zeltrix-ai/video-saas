# takeclipps local XAMPP stack

## What is connected

```text
Browser (mobile or desktop)
  -> XAMPP Apache + PHP 8.2
  -> MariaDB 10.4 durable processing_jobs queue
  -> Python 3.11 worker
     -> Faster-Whisper transcription
     -> sampled visual evidence + local Qwen3-VL through Ollama
     -> grounded validation + rule-based ClipRank baseline
     -> deterministic FFmpeg 720x1280 preview render
  -> MariaDB candidate/output records
  -> PHP job polling and authorized media streaming
```

Everything specific to takeclipps is under `E:\Clip SAAS`. XAMPP remains under `E:\Xamppp`. The only bridge is the junction `E:\Xamppp\htdocs\takeclipps`, which points to `E:\Clip SAAS\web\public`; the website is not duplicated into XAMPP.

## Start it

Double-click `E:\Clip SAAS\START_TAKECLIPPS.cmd`. It checks or starts Apache, MariaDB, Ollama, and the Python worker, then waits for the database-backed health check.

- Computer: `http://127.0.0.1/takeclipps/`
- Phone: use the Wi-Fi IPv4 address printed by the launcher and keep the phone on the same network.

If XAMPP was reinstalled or the MariaDB data folder was reset, run this once in PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "E:\Clip SAAS\scripts\setup-xampp.ps1"
```

## Local components

- Apache/PHP: `E:\Xamppp`
- MariaDB database: `clip_saas`
- Dedicated database user: read from `.env.local`; the web app and worker do not use MariaDB root.
- Python environment: `E:\Clip SAAS\worker\.venv`
- Whisper model cache: `E:\Clip SAAS\models\whisper`
- Ollama model storage: `E:\Clip SAAS\models\ollama`
- FFmpeg and ffprobe: `E:\Clip SAAS\tools\ffmpeg\bin`
- Uploaded source files: `E:\Clip SAAS\data\uploads`
- Rendered previews: `E:\Clip SAAS\data\outputs`
- Logs: `E:\Clip SAAS\runtime`

## Current MVP boundary

The live path uploads a file, transcribes it, supplies sampled frames plus grounded transcript windows to Qwen, validates timestamps/evidence, ranks candidates with the transparent rule baseline, and creates vertical preview files. It does not yet burn dynamic captions, detect scenes/audio events, perform face tracking, apply beat-synced transitions, or run a learned ClipRank model. Those remain separate measured pipeline stages; they should not be represented as already complete.
