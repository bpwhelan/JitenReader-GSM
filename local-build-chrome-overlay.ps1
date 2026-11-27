param([string]$GsmRoot = (Join-Path $PSScriptRoot '..\GameSentenceMiner'))

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BuildPath = Join-Path $RepoRoot "jiten.reader"
$OverlayRoot = (Resolve-Path -LiteralPath (Join-Path $GsmRoot 'GSM_Overlay')).Path
$DestinationPath = Join-Path $OverlayRoot 'jiten.reader'
if (-not (Test-Path -LiteralPath (Join-Path $DestinationPath 'manifest.json') -PathType Leaf)) {
    throw "Expected an existing GSM extension in $DestinationPath"
}
if ((Get-Item -LiteralPath $DestinationPath).Attributes -band [IO.FileAttributes]::ReparsePoint) {
    throw "Unexpected linked extension destination: $DestinationPath"
}
$ManifestDisplayName = "Jiten Reader for GSM Overlay"
$ExpectedExtensionKey = "RDnU8X9qESWlTcGD55Vsdlfna93HJo1g"
$BridgeScriptPath = "js/gsm-settings-bridge.js"

$ResolvedOverlayRoot = [System.IO.Path]::GetFullPath($OverlayRoot)
$ResolvedDestinationPath = [System.IO.Path]::GetFullPath($DestinationPath)
$OverlayRootWithSeparator = $ResolvedOverlayRoot.TrimEnd([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
if (-not $ResolvedDestinationPath.StartsWith($OverlayRootWithSeparator, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Destination path '$ResolvedDestinationPath' is not inside overlay root '$ResolvedOverlayRoot'."
}

Write-Host "Building Chromium package..."
Push-Location $RepoRoot
try {
    npm run build -- chrome
    if ($LASTEXITCODE -ne 0) { throw "Jiten Reader build failed with exit code $LASTEXITCODE" }
} finally {
    Pop-Location
}

$BuildManifestPath = Join-Path $BuildPath "manifest.json"
if (-not (Test-Path -LiteralPath $BuildManifestPath)) {
    throw "Expected build manifest was not found: $BuildManifestPath"
}

$BuildBridgePath = Join-Path $BuildPath $BridgeScriptPath
if (-not (Test-Path -LiteralPath $BuildBridgePath)) {
    throw "Expected GSM settings bridge was not found: $BuildBridgePath"
}

Write-Host "Updating destination: $DestinationPath"
New-Item -ItemType Directory -Path $DestinationPath -Force | Out-Null
Get-ChildItem -LiteralPath $DestinationPath -Force | Remove-Item -Recurse -Force
Copy-Item -Path (Join-Path $BuildPath "*") -Destination $DestinationPath -Recurse -Force

$ManifestPath = Join-Path $DestinationPath "manifest.json"
if (-not (Test-Path -LiteralPath $ManifestPath)) {
    throw "Copied build does not contain manifest.json at $ManifestPath"
}

Write-Host "Applying GSM manifest metadata..."
$ManifestJson = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
$ManifestJson.name = $ManifestDisplayName
$ManifestJson | Add-Member -NotePropertyName "key" -NotePropertyValue $ExpectedExtensionKey -Force

$ContentScript = @($ManifestJson.content_scripts) | Select-Object -First 1
if (-not $ContentScript) {
    throw "Copied build manifest has no content_scripts entry."
}

$ScriptPaths = @($ContentScript.js)
if ($ScriptPaths -notcontains $BridgeScriptPath) {
    $ContentScript.js = @($ScriptPaths + $BridgeScriptPath)
}

$ManifestJson | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $ManifestPath -Encoding UTF8

Write-Host "Done. Chromium build files were copied to $DestinationPath"
