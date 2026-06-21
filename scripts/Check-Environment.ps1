<#
.SYNOPSIS
    Reports the host environment relevant to running Claude Code against Ollama:
    versions, CPU, RAM, GPU, and whether Ollama can see a CUDA/ROCm GPU.

.DESCRIPTION
    Run this FIRST on any new machine (e.g. the NVIDIA-GPU laptop) and paste the
    output into the "Environment of record" table in
    doc/experiments/REPRODUCE.md so results are comparable across machines.

.EXAMPLE
    pwsh -File scripts/Check-Environment.ps1
#>
[CmdletBinding()]
param(
    [string]$BaseUrl = "http://localhost:11434"
)

function Get-CmdVersion([string]$Exe, [string[]]$VersionArgs) {
    try { (& $Exe @VersionArgs 2>&1 | Out-String).Trim() } catch { "NOT FOUND on PATH" }
}

Write-Host "==================== Tooling ====================" -ForegroundColor Cyan
Write-Host ("Claude Code : {0}" -f (Get-CmdVersion "claude"  @("--version")))
Write-Host ("Ollama      : {0}" -f (Get-CmdVersion "ollama"  @("--version")))
Write-Host ("Node.js     : {0}" -f (Get-CmdVersion "node"    @("--version")))

Write-Host "`n==================== OS / CPU / RAM ====================" -ForegroundColor Cyan
$os  = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$cs  = Get-CimInstance Win32_ComputerSystem
Write-Host ("OS          : {0} (build {1})" -f $os.Caption, $os.Version)
Write-Host ("CPU         : {0}" -f $cpu.Name.Trim())
Write-Host ("Cores/Thr   : {0}C / {1}T  (base {2} MHz)" -f $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors, $cpu.MaxClockSpeed)
Write-Host ("RAM total   : {0:N1} GB" -f ($cs.TotalPhysicalMemory / 1GB))
Write-Host ("RAM free    : {0:N1} GB" -f ($os.FreePhysicalMemory / 1MB))

Write-Host "`n==================== GPU (Windows view) ====================" -ForegroundColor Cyan
Get-CimInstance Win32_VideoController | ForEach-Object {
    $vram = if ($_.AdapterRAM) { "{0:N1} GB" -f ($_.AdapterRAM / 1GB) } else { "n/a" }
    Write-Host ("GPU         : {0}  (VRAM {1}, driver {2})" -f $_.Name, $vram, $_.DriverVersion)
}

Write-Host "`n==================== NVIDIA (nvidia-smi) ====================" -ForegroundColor Cyan
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    & nvidia-smi --query-gpu=name,memory.total,driver_version,cuda_version --format=csv,noheader
} else {
    Write-Host "nvidia-smi NOT FOUND -> no usable NVIDIA GPU for Ollama (CPU-only)." -ForegroundColor Yellow
}

Write-Host "`n==================== Ollama GPU offload ====================" -ForegroundColor Cyan
Write-Host "The 'PROCESSOR' column below is the truth source: 100% GPU = accelerated,"
Write-Host "100% CPU = no offload. (A model must be loaded for a row to appear -"
Write-Host " run Measure-PromptEval.ps1 first, then re-run this, or just read it after.)"
try {
    & ollama ps
} catch {
    Write-Host "Could not run 'ollama ps' - is the Ollama server running? ($BaseUrl)" -ForegroundColor Yellow
}
