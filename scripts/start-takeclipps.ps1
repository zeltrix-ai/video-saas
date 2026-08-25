$ErrorActionPreference = 'Stop'

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$xamppRoot = 'E:\Xamppp'
$runtimeDir = Join-Path $projectRoot 'runtime'
New-Item -ItemType Directory -Force -Path $runtimeDir | Out-Null

try { Invoke-WebRequest -Uri 'http://127.0.0.1/' -UseBasicParsing -TimeoutSec 2 | Out-Null } catch {
    Start-Process -FilePath (Join-Path $xamppRoot 'apache\bin\httpd.exe') -ArgumentList '-d', 'E:/Xamppp/apache' -WorkingDirectory (Join-Path $xamppRoot 'apache\bin') -WindowStyle Hidden
}

$mysqlAdmin = Join-Path $xamppRoot 'mysql\bin\mysqladmin.exe'
& $mysqlAdmin --host=127.0.0.1 --user=root ping 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Start-Process -FilePath (Join-Path $xamppRoot 'mysql\bin\mysqld.exe') -ArgumentList '--defaults-file=E:\Xamppp\mysql\bin\my.ini', '--standalone' -WorkingDirectory (Join-Path $xamppRoot 'mysql\bin') -WindowStyle Hidden
}

try { Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/version' -TimeoutSec 2 | Out-Null } catch {
    & (Join-Path $PSScriptRoot 'start-ollama.ps1')
}

$workerPython = Join-Path $projectRoot 'worker\.venv\Scripts\python.exe'
$workerScript = Join-Path $projectRoot 'worker\takeclipps_worker.py'
$workerRunning = Get-Process -Name python -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $workerPython }
if (-not $workerRunning) {
    Start-Process -FilePath $workerPython -ArgumentList "`"$workerScript`"" -WorkingDirectory $projectRoot -WindowStyle Hidden -RedirectStandardOutput (Join-Path $runtimeDir 'worker.out.log') -RedirectStandardError (Join-Path $runtimeDir 'worker.err.log')
}

for ($attempt = 0; $attempt -lt 30; $attempt++) {
    Start-Sleep -Milliseconds 500
    try {
        $health = Invoke-RestMethod -Uri 'http://127.0.0.1/takeclipps/api/health.php' -TimeoutSec 2
        if ($health.status -eq 'ok') { break }
    } catch {}
}
if ($health.status -ne 'ok') { throw 'takeclipps did not become healthy. Check XAMPP and runtime logs.' }

$lanAddress = $null
$ipText = ipconfig | Out-String
if ($ipText -match 'IPv4 Address[^:]*:\s*(192\.168\.\d+\.\d+)') { $lanAddress = $matches[1] }

Write-Host 'takeclipps is running.' -ForegroundColor Green
Write-Host 'Computer: http://127.0.0.1/takeclipps/'
if ($lanAddress) { Write-Host "Phone on the same Wi-Fi: http://$lanAddress/takeclipps/" }
Write-Host 'Keep this window open only if one of the startup programs prints logs here.'
