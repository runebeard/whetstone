param([Parameter(Mandatory)][string]$SourceHtmlPath)
$ErrorActionPreference = 'Stop'
$html = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $SourceHtmlPath))
function Plain([string]$value) {
    [regex]::Replace([Net.WebUtility]::HtmlDecode([regex]::Replace($value, '<[^>]*>', ' ')), '\s+', ' ').Trim()
}
$result = [ordered]@{}
$pattern = '<h3[^>]*id="([^"]+)"[^>]*>(.*?)</h3>(.*?)(?=<h[23]\b|\z)'
foreach ($match in [regex]::Matches($html, $pattern, 'Singleline')) {
    $body = $match.Groups[3].Value
    if ($body -notmatch 'class="spell-components"') { continue }
    $name = Plain $match.Groups[2].Value
    $heading = Plain ([regex]::Match($body, '<em>(.*?)</em>', 'Singleline').Groups[1].Value)
    $level = if ($heading -match 'Cantrip') { 0 } elseif ($heading -match 'Level (\d+)') { [int]$Matches[1] } else { continue }
    if ($level -gt 3) { continue }
    $classes = [regex]::Match($heading, '\(([^)]+)\)').Groups[1].Value.Split(',').Trim()
    $entry = [ordered]@{ level = $level; classes = @($classes) }
    foreach ($field in @(@('Casting Time', 'castingTime'), @('Range', 'range'), @('Components', 'components'), @('Duration', 'duration'))) {
        $value = [regex]::Match($body, '<strong>' + $field[0] + ':</strong>(.*?)</p>', 'Singleline')
        if (!$value.Success) { throw "Missing $($field[0]) for $name" }
        $entry[$field[1]] = Plain $value.Groups[1].Value
    }
    $result[$name] = $entry
}
# The captured web headings disagree with the original Beta 5 bundled SRD for
# these entries. Preserve the recovered spell level, class list and duration.
$corrections = @{
    'Mind Spike' = @{ level = 2; duration = 'Concentration, up to 1 hour' }
    "Tasha$([char]0x2019)s Hideous Laughter" = @{ level = 1; classes = @('Bard', 'Warlock', 'Wizard'); duration = 'Concentration, up to 1 minute' }
    'Phantasmal Force' = @{ classes = @('Bard', 'Sorcerer', 'Wizard'); duration = 'Concentration, up to 1 minute' }
    'Shining Smite' = @{ duration = 'Concentration, up to 1 minute' }
}
foreach ($name in $corrections.Keys) {
    if (!$result.Contains($name)) { continue }
    foreach ($field in $corrections[$name].Keys) {
        $result[$name][$field] = $corrections[$name][$field]
    }
}
if ($result.Count -lt 50) { throw "Only $($result.Count) spells found; source format may have changed." }
$json = $result | ConvertTo-Json -Depth 5
$output = Join-Path $PSScriptRoot '../lib/content/origin_spell_metadata.dart'
[IO.File]::WriteAllText($output, "// Factual spell metadata from the 2024 Basic Rules. See recovery/ORIGINS-SOURCES.md.`n// Regenerate with scripts/Generate-OriginSpellMetadata.ps1.`nconst Map<String, Map<String, Object?>> originSpellMetadata = $json;`n")
Write-Output "Generated metadata for $($result.Count) spells."
