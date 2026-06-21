<#
.SYNOPSIS
    Measures prompt-eval and generation throughput (tokens/sec) for a model, and
    reports whether Ollama offloaded it to GPU or CPU.

.DESCRIPTION
    This is the "speed wall" benchmark. On the CPU-only baseline machine the 7B
    model managed ~8.5 tok/s prompt-eval; on a CUDA GPU it should be 10-50x+.
    The PROCESSOR line tells you whether the GPU is actually being used.

    Prompt-eval rate is the number that matters for Claude Code: its ~10-15k
    token system prompt must be processed before the first token appears.

.PARAMETER Model
    Model (or 8k variant) to benchmark.

.PARAMETER ApproxPromptTokens
    Rough size of the synthetic prompt. Default 4000 to mirror the baseline run.

.EXAMPLE
    pwsh -File scripts/Measure-PromptEval.ps1 -Model qwen25coder-7b-8k
    pwsh -File scripts/Measure-PromptEval.ps1 -Model phi4-mini-8k -ApproxPromptTokens 8000
#>
[CmdletBinding()]
param(
    [string]$Model = "qwen2.5-coder:7b-instruct-q4_K_M",
    [int]$ApproxPromptTokens = 4000,
    [string]$BaseUrl = "http://localhost:11434",
    [int]$TimeoutSec = 900
)

# ~0.75 words per token; build a deterministic filler prompt of the target size.
$wordsNeeded = [int]($ApproxPromptTokens * 0.75)
$sb = [System.Text.StringBuilder]::new()
for ($i = 0; $i -lt $wordsNeeded; $i++) { [void]$sb.Append("context word number $i. ") }
$prompt = $sb.ToString() + "`nReply with only the word: ready"

$body = @{
    model   = $Model
    prompt  = $prompt
    stream  = $false
    options = @{ num_predict = 8 }
} | ConvertTo-Json -Depth 6

Write-Host "Benchmarking '$Model' with ~$ApproxPromptTokens-token prompt..." -ForegroundColor Cyan
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$r  = Invoke-RestMethod -Uri "$BaseUrl/api/generate" -Method Post -ContentType "application/json" -Body $body -TimeoutSec $TimeoutSec
$sw.Stop()

# Ollama returns durations in NANOSECONDS.
$promptTps = if ($r.prompt_eval_duration) { $r.prompt_eval_count / ($r.prompt_eval_duration / 1e9) } else { 0 }
$genTps    = if ($r.eval_duration)        { $r.eval_count        / ($r.eval_duration        / 1e9) } else { 0 }

Write-Host "`n==================== RESULT ====================" -ForegroundColor Cyan
Write-Host ("Model           : {0}" -f $Model)
Write-Host ("Prompt tokens   : {0}" -f $r.prompt_eval_count)
Write-Host ("Gen tokens      : {0}" -f $r.eval_count)
Write-Host ("Prompt eval     : {0:N1} tok/s   <-- the number that gates Claude Code's first response" -f $promptTps)
Write-Host ("Generation      : {0:N1} tok/s" -f $genTps)
Write-Host ("Load time       : {0:N1} s" -f ($r.load_duration / 1e9))
Write-Host ("Wall clock      : {0:N1} s" -f $sw.Elapsed.TotalSeconds)

Write-Host "`n==================== PROCESSOR (GPU vs CPU) ====================" -ForegroundColor Cyan
Write-Host "Look at the PROCESSOR column: '100% GPU' = accelerated, '100% CPU' = not." -ForegroundColor Yellow
& ollama ps
