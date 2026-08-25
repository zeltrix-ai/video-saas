[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$productRoot = Join-Path $RepositoryRoot 'docs\product'
$manifestPath = Join-Path $productRoot 'feature-manifest.json'
$catalogPath = Join-Path $productRoot 'FEATURE_CATALOG.md'
$roadmapPath = Join-Path $productRoot 'IMPLEMENTATION_ROADMAP.md'
$errors = [System.Collections.Generic.List[string]]::new()

function Add-SpecError([string]$Message) {
    $errors.Add($Message)
}

if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
    throw "Missing feature manifest: $manifestPath"
}

$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$features = @($manifest.features)
$expectedIds = 1..59 | ForEach-Object { 'F{0:D2}' -f $_ }

if ($manifest.feature_count -ne 59) { Add-SpecError "Manifest feature_count is $($manifest.feature_count), expected 59." }
if ($features.Count -ne 59) { Add-SpecError "Manifest contains $($features.Count) feature rows, expected 59." }

$actualIds = @($features | ForEach-Object { [string]$_.id })
$actualSpecPaths = @($features | ForEach-Object { [string]$_.spec })
$duplicateIds = @($actualIds | Group-Object | Where-Object Count -gt 1 | ForEach-Object Name)
if ($duplicateIds.Count) { Add-SpecError "Duplicate manifest IDs: $($duplicateIds -join ', ')." }
$duplicateSpecPaths = @($actualSpecPaths | Group-Object | Where-Object Count -gt 1 | ForEach-Object Name)
if ($duplicateSpecPaths.Count) { Add-SpecError "Duplicate manifest spec paths: $($duplicateSpecPaths -join ', ')." }
$missingIds = @($expectedIds | Where-Object { $_ -notin $actualIds })
$unknownIds = @($actualIds | Where-Object { $_ -notin $expectedIds })
if ($missingIds.Count) { Add-SpecError "Missing manifest IDs: $($missingIds -join ', ')." }
if ($unknownIds.Count) { Add-SpecError "Unknown manifest IDs: $($unknownIds -join ', ')." }

$requiredHeadings = @(
    '## Purpose',
    '## User workflow',
    '## Functional rules',
    '## AI responsibilities',
    '## Deterministic responsibilities',
    '## Dependencies',
    '## Acceptance cases',
    '## Required tests',
    '## Non-goals'
)
$dependenciesById = @{}

foreach ($feature in $features) {
    $relativeSpec = ([string]$feature.spec).Replace('/', [IO.Path]::DirectorySeparatorChar)
    $specPath = Join-Path $productRoot $relativeSpec
    if (-not (Test-Path -LiteralPath $specPath -PathType Leaf)) {
        Add-SpecError "Missing spec for $($feature.id): $($feature.spec)."
        continue
    }
    $body = Get-Content -LiteralPath $specPath -Raw
    $expectedTitle = "# $($feature.id) — $($feature.title)"
    if ($body -notmatch ('(?m)^' + [regex]::Escape($expectedTitle) + '\s*$')) {
        Add-SpecError "Spec heading does not match manifest title for $($feature.id): $($feature.spec)."
    }
    if ($body -notmatch ('(?m)^- \*\*Domain:\*\* ' + [regex]::Escape([string]$feature.domain) + '\s*$')) {
        Add-SpecError "Spec domain does not match manifest for $($feature.id)."
    }
    if ($body -notmatch ('(?m)^- \*\*Baseline status \(2026-08-23\):\*\* ' + [regex]::Escape([string]$feature.baseline_status) + '\s*$')) {
        Add-SpecError "Spec baseline status does not match manifest for $($feature.id)."
    }
    foreach ($heading in $requiredHeadings) {
        if ($body -notmatch ('(?m)^' + [regex]::Escape($heading) + '\s*$')) {
            Add-SpecError "$($feature.id) is missing required heading '$heading'."
        }
    }
    $dependencySection = (($body -split '## Dependencies', 2)[1] -split '## Acceptance cases', 2)[0]
    $dependenciesById[[string]$feature.id] = @(
        [regex]::Matches($dependencySection, '(?m)^- (F\d{2})\b') |
            ForEach-Object { $_.Groups[1].Value } |
            Select-Object -Unique
    )
}

foreach ($entry in $dependenciesById.GetEnumerator()) {
    foreach ($dependency in @($entry.Value)) {
        if ($dependency -notin $expectedIds) {
            Add-SpecError "$($entry.Key) references unknown dependency $dependency."
        }
        if ($dependency -eq $entry.Key) {
            Add-SpecError "$($entry.Key) cannot depend on itself."
        }
    }
}

$remainingDependencies = [System.Collections.Generic.List[string]]::new()
@($expectedIds) | ForEach-Object { $remainingDependencies.Add($_) }
while ($remainingDependencies.Count -gt 0) {
    $ready = @(
        $remainingDependencies |
            Where-Object {
                $featureId = $_
                @($dependenciesById[$featureId] | Where-Object { $_ -in $remainingDependencies }).Count -eq 0
            }
    )
    if ($ready.Count -eq 0) {
        $cycleSummary = @(
            $remainingDependencies | ForEach-Object {
                $featureId = $_
                $blockedBy = @($dependenciesById[$featureId] | Where-Object { $_ -in $remainingDependencies }) -join ','
                "$featureId->$blockedBy"
            }
        ) -join '; '
        Add-SpecError "Feature dependency graph contains a cycle: $cycleSummary."
        break
    }
    foreach ($featureId in $ready) {
        $remainingDependencies.Remove($featureId) | Out-Null
    }
}

$featureFiles = @(Get-ChildItem -LiteralPath (Join-Path $productRoot 'features') -File -Filter 'F*.md')
if ($featureFiles.Count -ne 59) { Add-SpecError "Feature directory contains $($featureFiles.Count) specification files, expected 59." }

$catalog = Get-Content -LiteralPath $catalogPath -Raw
$catalogIds = @([regex]::Matches($catalog, '(?m)^\| (F\d{2}) \|') | ForEach-Object { $_.Groups[1].Value })
if ($catalogIds.Count -ne 59) { Add-SpecError "Catalog contains $($catalogIds.Count) feature rows, expected 59." }
foreach ($id in $expectedIds) {
    if (($catalogIds | Where-Object { $_ -eq $id }).Count -ne 1) { Add-SpecError "Catalog must contain $id exactly once." }
}
$allowedCurrentStatuses = 'missing|partial|implemented|evaluated|production-ready'
foreach ($feature in $features) {
    $catalogPattern = '(?m)^\| ' + [regex]::Escape([string]$feature.id) +
        ' \| \[' + [regex]::Escape([string]$feature.title) + '\]\(' +
        [regex]::Escape([string]$feature.spec) + '\) \| ' +
        [regex]::Escape([string]$feature.domain) + ' \| ' +
        [regex]::Escape([string]$feature.phase) + ' \| (' +
        $allowedCurrentStatuses + ') \|'
    if ($catalog -notmatch $catalogPattern) {
        Add-SpecError "Catalog metadata/link does not match manifest for $($feature.id)."
    }
}

$roadmap = Get-Content -LiteralPath $roadmapPath -Raw
$roadmapIds = @([regex]::Matches($roadmap, '(?m)^- (F\d{2})\s') | ForEach-Object { $_.Groups[1].Value })
if ($roadmapIds.Count -ne 59) { Add-SpecError "Roadmap contains $($roadmapIds.Count) feature entries, expected 59." }
foreach ($id in $expectedIds) {
    if (($roadmapIds | Where-Object { $_ -eq $id }).Count -ne 1) { Add-SpecError "Roadmap must contain $id exactly once." }
}
$currentPhase = $null
$roadmapPhaseById = @{}
foreach ($line in ($roadmap -split "`r?`n")) {
    if ($line -match '^## (Phase \d+)\s') { $currentPhase = $Matches[1]; continue }
    if ($line -match '^- (F\d{2})\s' -and $null -ne $currentPhase) { $roadmapPhaseById[$Matches[1]] = $currentPhase }
}
foreach ($feature in $features) {
    if ($roadmapPhaseById[[string]$feature.id] -ne [string]$feature.phase) {
        Add-SpecError "Roadmap phase does not match manifest for $($feature.id)."
    }
}

$allMarkdown = @(
    Get-Item -LiteralPath (Join-Path $RepositoryRoot 'AGENTS.md')
    Get-ChildItem -LiteralPath $productRoot -Recurse -File -Filter '*.md'
)
foreach ($file in $allMarkdown) {
    $body = Get-Content -LiteralPath $file.FullName -Raw
    $matches = [regex]::Matches($body, '\[[^\]]+\]\(([^)]+)\)')
    foreach ($match in $matches) {
        $target = $match.Groups[1].Value.Trim()
        if ($target -match '^(https?://|mailto:|#)') { continue }
        $targetWithoutFragment = ($target -split '#', 2)[0]
        if ([string]::IsNullOrWhiteSpace($targetWithoutFragment)) { continue }
        $resolved = Join-Path $file.DirectoryName ($targetWithoutFragment.Replace('/', [IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $resolved)) {
            Add-SpecError "Broken relative link in $($file.FullName): $target."
        }
    }

    $featureReferences = @([regex]::Matches($body, '\bF(\d{2})\b') | ForEach-Object { 'F' + $_.Groups[1].Value } | Select-Object -Unique)
    foreach ($reference in $featureReferences) {
        if ($reference -notin $expectedIds) { Add-SpecError "Unknown feature reference $reference in $($file.FullName)." }
    }
}

$excludedTitles = @(
    'Cross-Project Content Search',
    'Advanced Import Sources',
    'Rights, Safety and Asset Provenance',
    'Public API and Webhooks',
    'Privacy and Retention Controls'
)
foreach ($title in $excludedTitles) {
    if (@($features | Where-Object { $_.title -eq $title }).Count -gt 0) {
        Add-SpecError "Explicitly excluded feature remains in manifest: $title."
    }
}

if ($errors.Count -gt 0) {
    Write-Error ("Product specification validation failed:`n- " + ($errors -join "`n- "))
    exit 1
}

Write-Output "PASS: 59 unique manifest features (F01-F59)."
Write-Output "PASS: 59 specification files with all required sections."
Write-Output "PASS: spec titles/domains/baseline statuses and catalog identity/link/domain/phase/current-status vocabulary are valid."
Write-Output "PASS: 59 catalog rows and 59 roadmap entries, each exactly once."
Write-Output "PASS: feature dependency references are known, non-self-referential, and acyclic."
Write-Output "PASS: all local Markdown links resolve and all Fxx references are known."
Write-Output "PASS: explicitly excluded product features are absent from the manifest."
exit 0
