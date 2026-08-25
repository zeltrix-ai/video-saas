$ErrorActionPreference = "Stop"

$processes = Get-Process ollama -ErrorAction SilentlyContinue
if (-not $processes) {
    Write-Host "Ollama is not running."
    exit 0
}

$processes | Stop-Process
Write-Host "Stopped Ollama."
