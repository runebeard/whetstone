param([Parameter(Mandatory)][string]$SourceHtmlPath)
$ErrorActionPreference = 'Stop'
$html = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $SourceHtmlPath))
function Plain([string]$value) { [regex]::Replace([Net.WebUtility]::HtmlDecode([regex]::Replace($value, '<[^>]*>', ' ')), '\s+', ' ').Trim() }
$weights = [ordered]@{}
$weapons = [ordered]@{}
$category = ''
foreach ($row in [regex]::Matches($html, '<tr\b[^>]*>(.*?)</tr>', 'Singleline')) {
    $cells = @([regex]::Matches($row.Groups[1].Value, '<t[dh]\b[^>]*>(.*?)</t[dh]>', 'Singleline') | ForEach-Object { Plain $_.Groups[1].Value })
    if (!$cells.Length) { continue }
    if ($cells[0] -match '^(Simple|Martial) (Melee|Ranged) Weapons$') { $category = $Matches[1].ToLower() + $Matches[2] }
    foreach ($cell in $cells) {
        if ($cell -match '^(\d+(?:\.\d+)?) lb\.$') { $weights[$cells[0]] = [double]$Matches[1]; break }
    }
    if ($cells.Length -ge 6 -and $cells[1] -match '^(\d+d\d+) (\w+)$' -and $category) {
        $weapons[$cells[0]] = [ordered]@{ dice = $Matches[1]; type = $Matches[2].ToLower(); properties = $cells[2]; category = $category }
    }
}
foreach ($section in [regex]::Matches($html, '<h4\b[^>]*>(.*?)</h4>(.*?)(?=<h[234]\b|\z)', 'Singleline')) {
    $name = (Plain $section.Groups[1].Value) -replace '\s*\([^)]*GP\)\s*$', ''
    $body = Plain $section.Groups[2].Value
    if ($body -match 'Weight:\s*(\d+(?:\.\d+)?) lb\.') { $weights[$name] = [double]$Matches[1] }
    foreach ($variant in [regex]::Matches($section.Groups[2].Value, '<a\b[^>]*>([^<]+)</a>\s*\([^,]+,\s*(\d+(?:\.\d+)?) lb\.\)')) {
        $variantName = (Get-Culture).TextInfo.ToTitleCase((Plain $variant.Groups[1].Value))
        $weights[$variantName] = [double]$variant.Groups[2].Value
    }
}
if ($weights.Count -lt 50 -or $weapons.Count -lt 20) { throw 'Equipment source format changed.' }
$output = Join-Path $PSScriptRoot '../lib/content/origin_equipment_metadata.dart'
[IO.File]::WriteAllText($output, "// Factual equipment metadata; see recovery/ORIGINS-SOURCES.md.`nconst Map<String, double> originItemWeights = $($weights | ConvertTo-Json -Depth 4);`nconst Map<String, Map<String, String>> originWeaponMetadata = $($weapons | ConvertTo-Json -Depth 4);`n")
Write-Output "Generated $($weights.Count) weights and $($weapons.Count) weapons."
