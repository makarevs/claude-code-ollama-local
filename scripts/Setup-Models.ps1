<#
.SYNOPSIS
    Pulls the base models used in the experiment and builds their 8k-context
    variants from the Modelfiles in ../modelfiles.

.DESCRIPTION
    Idempotent: re-running just re-pulls (no-op if up to date) and re-creates the
    variants. Safe to run on a fresh machine to reproduce the exact model set.

.PARAMETER BaseModels
    Base models to pull from the Ollama registry.

.EXAMPLE
    pwsh -File scripts/Setup-Models.ps1
#>
[CmdletBinding()]
param(
    [string[]]$BaseModels = @(
        "phi4-mini:latest",
        "qwen2.5-coder:1.5b",
        "qwen2.5-coder:7b-instruct-q4_K_M",
        "mistral:7b-instruct"
    )
)

$ErrorActionPreference = "Stop"
$modelfileDir = Join-Path $PSScriptRoot "..\modelfiles" | Resolve-Path

Write-Host "==================== Pulling base models ====================" -ForegroundColor Cyan
foreach ($m in $BaseModels) {
    Write-Host "-> ollama pull $m" -ForegroundColor Green
    & ollama pull $m
}

Write-Host "`n==================== Building 8k-context variants ====================" -ForegroundColor Cyan
# Map each Modelfile to the variant (model) name Ollama should register.
$variants = @{
    "phi4-mini-8k.Modelfile"             = "phi4-mini-8k"
    "qwen2.5-coder-1.5b-8k.Modelfile"    = "qwen25coder-1.5b-8k"
    "qwen2.5-coder-7b-8k.Modelfile"      = "qwen25coder-7b-8k"
}
foreach ($file in $variants.Keys) {
    $path = Join-Path $modelfileDir $file
    $name = $variants[$file]
    if (Test-Path $path) {
        Write-Host "-> ollama create $name -f $file" -ForegroundColor Green
        & ollama create $name -f $path
    } else {
        Write-Host "SKIP (missing): $path" -ForegroundColor Yellow
    }
}

Write-Host "`n==================== Installed models ====================" -ForegroundColor Cyan
& ollama list
