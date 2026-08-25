$ErrorActionPreference = 'Stop'

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$xamppRoot = 'E:\Xamppp'
$htdocsLink = Join-Path $xamppRoot 'htdocs\takeclipps'
$webRoot = Join-Path $projectRoot 'web\public'
$mysql = Join-Path $xamppRoot 'mysql\bin\mysql.exe'
$mysqlAdmin = Join-Path $xamppRoot 'mysql\bin\mysqladmin.exe'
$mysqld = Join-Path $xamppRoot 'mysql\bin\mysqld.exe'
$myIni = Join-Path $xamppRoot 'mysql\bin\my.ini'
$envFile = Join-Path $projectRoot '.env.local'

foreach ($required in @($webRoot, $mysql, $mysqlAdmin, $mysqld, $myIni, $envFile)) {
    if (-not (Test-Path -LiteralPath $required)) { throw "Required file was not found: $required" }
}

$settings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
    if ($line -match '^\s*([^#=]+?)\s*=\s*(.*)\s*$') { $settings[$matches[1]] = $matches[2] }
}

if (Test-Path -LiteralPath $htdocsLink) {
    $item = Get-Item -LiteralPath $htdocsLink
    if ($item.LinkType -ne 'Junction' -or $item.Target -notcontains $webRoot) {
        throw "$htdocsLink already exists and is not the takeclipps project junction. It was not changed."
    }
} else {
    New-Item -ItemType Junction -Path $htdocsLink -Target $webRoot | Out-Null
}

& $mysqlAdmin --host=127.0.0.1 --user=root ping 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Start-Process -FilePath $mysqld -ArgumentList "--defaults-file=$myIni", '--standalone' -WorkingDirectory (Split-Path $mysqld) -WindowStyle Hidden
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        Start-Sleep -Milliseconds 500
        & $mysqlAdmin --host=127.0.0.1 --user=root ping 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) { break }
    }
}
if ($LASTEXITCODE -ne 0) { throw 'XAMPP MariaDB did not start.' }

$databaseExists = & $mysql --host=127.0.0.1 --user=root --batch --skip-column-names -e "SELECT SCHEMA_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME='clip_saas'"
if (-not $databaseExists) {
    & $mysql --host=127.0.0.1 --user=root --execute="source $($projectRoot.Replace('\','/'))/database/schema.sql"
    if ($LASTEXITCODE -ne 0) { throw 'Schema import failed.' }
    & $mysql --host=127.0.0.1 --user=root --execute="source $($projectRoot.Replace('\','/'))/database/seed.sql"
    if ($LASTEXITCODE -ne 0) { throw 'Lookup seed import failed.' }
    & $mysql --host=127.0.0.1 --user=root --execute="source $($projectRoot.Replace('\','/'))/database/demo-seed.sql"
    if ($LASTEXITCODE -ne 0) { throw 'Local workspace seed import failed.' }
}

$dbUserValue = if ($settings.ContainsKey('CLIP_DB_USER')) { $settings['CLIP_DB_USER'] } else { 'takeclipps_app' }
$dbPasswordValue = if ($settings.ContainsKey('CLIP_DB_PASSWORD')) { $settings['CLIP_DB_PASSWORD'] } else { '' }
$dbUser = $dbUserValue.Replace("'", "''")
$dbPassword = $dbPasswordValue.Replace("'", "''")
& $mysql --host=127.0.0.1 --user=root --execute="CREATE USER IF NOT EXISTS '$dbUser'@'127.0.0.1' IDENTIFIED BY '$dbPassword'; ALTER USER '$dbUser'@'127.0.0.1' IDENTIFIED BY '$dbPassword'; GRANT SELECT,INSERT,UPDATE,DELETE ON clip_saas.* TO '$dbUser'@'127.0.0.1'; FLUSH PRIVILEGES;"
if ($LASTEXITCODE -ne 0) { throw 'The takeclipps database user could not be configured.' }

Write-Host 'XAMPP and MariaDB are connected to takeclipps.' -ForegroundColor Green
Write-Host 'Local URL: http://127.0.0.1/takeclipps/'
