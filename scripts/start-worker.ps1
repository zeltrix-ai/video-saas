$ErrorActionPreference = 'Stop'
$python = 'E:\Clip SAAS\worker\.venv\Scripts\python.exe'
$worker = 'E:\Clip SAAS\worker\takeclipps_worker.py'

if (-not (Test-Path -LiteralPath $python)) {
    throw "Python 3.11 was not found at $python"
}

Set-Location -LiteralPath 'E:\Clip SAAS'
& $python $worker
