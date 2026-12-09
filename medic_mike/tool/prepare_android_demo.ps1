$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent $projectRoot
$assetDirectory = Join-Path $projectRoot 'assets'
$demoSource = Join-Path $workspaceRoot 'cdss\demo.csv'
$percentileSource = Join-Path $workspaceRoot 'percentile.csv'

foreach ($source in @($demoSource, $percentileSource)) {
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Required demo input was not found: $source"
    }
}

New-Item -ItemType Directory -Path $assetDirectory -Force | Out-Null
Copy-Item -LiteralPath $demoSource -Destination (Join-Path $assetDirectory 'android_demo.csv') -Force
Copy-Item -LiteralPath $percentileSource -Destination (Join-Path $assetDirectory 'android_percentile.csv') -Force
Write-Output 'Android demo CSV assets are up to date.'
