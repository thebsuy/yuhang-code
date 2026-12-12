[CmdletBinding()]
param(
    [string]$GodotExecutable
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

if (-not $GodotExecutable) {
    $workspaceRoot = Split-Path -Parent $projectRoot
    $GodotExecutable = Join-Path $workspaceRoot 'godot\Godot_v4.8-stable_win64_console.exe'
}

if (-not (Test-Path -LiteralPath $GodotExecutable -PathType Leaf)) {
    throw "Godot console executable was not found at '$GodotExecutable'. Pass -GodotExecutable with its path."
}

$godotPath = (Resolve-Path -LiteralPath $GodotExecutable).ProviderPath
$checks = @(
    @{ Name = 'Import'; Arguments = @('--import') }
    @{ Name = 'Content validation'; Arguments = @('--script', 'res://tools/validate_content.gd') }
    @{ Name = 'Main scene startup'; Arguments = @('--quit-after', '4') }
)

foreach ($check in $checks) {
    Write-Output $check.Name
    $arguments = $check.Arguments
    $lines = & $godotPath --headless --path $projectRoot @arguments 2>&1
    $exitCode = $LASTEXITCODE
    $errors = $lines | Where-Object { "$_" -match '^\s*(ERROR|SCRIPT ERROR|Parse Error|SHADER ERROR):' }

    if ($exitCode -ne 0 -or $errors) {
        $lines | ForEach-Object { Write-Output "$_" }
        throw "$($check.Name) failed (Godot exit $exitCode)."
    }

    if ($check.Name -eq 'Content validation') {
        $lines | ForEach-Object { Write-Output "$_" }
    }
}

Write-Output 'Project checks passed.'
