$ErrorActionPreference = "Stop"

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ollamaExe = Join-Path $projectRoot "tools\ollama\ollama.exe"
$modelDir = Join-Path $projectRoot "models\ollama"
$runtimeDir = Join-Path $projectRoot "runtime\ollama"
$tempDir = Join-Path $projectRoot "runtime\tmp"
$ollamaUserRoot = Join-Path $runtimeDir "user"
$ollamaLocalAppData = Join-Path $runtimeDir "local-app-data"
$ollamaAppData = Join-Path $runtimeDir "app-data"
$stdoutLog = Join-Path $runtimeDir "server.stdout.log"
$stderrLog = Join-Path $runtimeDir "server.stderr.log"

foreach ($path in @($modelDir, $runtimeDir, $tempDir, $ollamaUserRoot, $ollamaLocalAppData, $ollamaAppData)) {
    New-Item -ItemType Directory -Force -Path $path | Out-Null
}

if (-not (Test-Path -LiteralPath $ollamaExe)) {
    throw "Ollama was not found at $ollamaExe"
}

$env:OLLAMA_MODELS = $modelDir
$env:OLLAMA_HOST = "127.0.0.1:11434"
$env:OLLAMA_CONTEXT_LENGTH = "4096"
$env:OLLAMA_MAX_LOADED_MODELS = "1"
$env:OLLAMA_NUM_PARALLEL = "1"
$env:OLLAMA_KEEP_ALIVE = "2m"
$env:OLLAMA_NO_CLOUD = "true"
$env:TEMP = $tempDir
$env:TMP = $tempDir
# Ollama also stores server configuration and keys in the process user profile.
# These overrides apply only to this child process and keep those files on E:.
$env:USERPROFILE = $ollamaUserRoot
$env:HOMEDRIVE = "E:"
$env:HOMEPATH = "\Clip SAAS\runtime\ollama\user"
$env:LOCALAPPDATA = $ollamaLocalAppData
$env:APPDATA = $ollamaAppData

$existing = Get-Process ollama -ErrorAction SilentlyContinue
if ($existing) {
    Write-Host "Ollama is already running."
    exit 0
}

$process = Start-Process -FilePath $ollamaExe `
    -ArgumentList "serve" `
    -WindowStyle Hidden `
    -RedirectStandardOutput $stdoutLog `
    -RedirectStandardError $stderrLog `
    -PassThru

for ($attempt = 0; $attempt -lt 30; $attempt++) {
    Start-Sleep -Milliseconds 500
    try {
        $response = Invoke-RestMethod -Uri "http://127.0.0.1:11434/api/version" -TimeoutSec 2
        Write-Host "Ollama $($response.version) is running (PID $($process.Id))."
        Write-Host "Models: $modelDir"
        exit 0
    }
    catch {
        if ($process.HasExited) {
            throw "Ollama exited during startup. Check $stderrLog"
        }
    }
}

throw "Ollama did not become ready. Check $stderrLog"
