Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$manifestPath = Join-Path $repoRoot 'recovery/beta5-reference/captured-fixture-checksums.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -AsHashtable
if ($manifest['schemaVersion'] -ne 1 -or $manifest['files'] -isnot [array] -or $manifest['files'].Count -eq 0) {
    throw 'Unsupported or empty recovery evidence checksum manifest.'
}
$seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($entry in $manifest['files']) {
    $relative = [string]$entry['path']
    if ($relative -notmatch '^recovery/beta5-reference/original-[a-z0-9.-]+\.json$' -or -not $seen.Add($relative)) {
        throw 'Invalid or duplicate captured evidence path.'
    }
    $expectedHash = [string]$entry['sha256']
    if ($expectedHash -notmatch '^[0-9a-f]{64}$' -or $entry['bytes'] -isnot [long] -and $entry['bytes'] -isnot [int]) {
        throw "Invalid recorded checksum or length for $relative."
    }
    $target = Join-Path $repoRoot $relative
    $file = Get-Item -LiteralPath $target
    $actualHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    if ($file.Length -ne $entry['bytes'] -or $actualHash -ne $expectedHash) {
        throw "Captured original evidence changed: $relative. Preserve the original bytes and review the source before updating its checksum."
    }
}
$capturedFiles = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'recovery/beta5-reference') -Filter 'original-*.json' -File)
if ($capturedFiles.Count -ne $seen.Count -or @($capturedFiles | Where-Object {
    -not $seen.Contains('recovery/beta5-reference/' + $_.Name)
}).Count -gt 0) {
    throw 'The evidence checksum manifest does not cover every captured original JSON fixture.'
}
Write-Output "Verified $($manifest['files'].Count) captured original JSON fixtures."
