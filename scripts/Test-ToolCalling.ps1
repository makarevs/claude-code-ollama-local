<#
.SYNOPSIS
    The core experiment: does a model emit STRUCTURED tool calls (what Claude
    Code's agent loop requires), or only tool-call-shaped text (which it can't
    execute)?

.DESCRIPTION
    For each model, sends the same single-tool request two ways:
      A) /v1/messages   - Anthropic-compat endpoint (what Claude Code uses)
      B) /api/chat      - Ollama's native endpoint (sanity cross-check)
    and classifies the result:

      PASS    - structured tool call with correct flat args  e.g. input={"city":"Paris"}
      PARTIAL - structured tool call but malformed args       (phi4-mini behaviour)
      FAIL    - tool call returned as plain text only          (qwen/mistral behaviour)
      ERR     - model not installed / request failed

    A model needs PASS on endpoint A to have any chance of driving Claude Code.

.PARAMETER Models
    Models (or 8k variants) to probe.

.PARAMETER OutFile
    Optional path to write the raw results as JSON for the record.

.EXAMPLE
    pwsh -File scripts/Test-ToolCalling.ps1
    pwsh -File scripts/Test-ToolCalling.ps1 -Models phi4-mini-8k,qwen25coder-7b-8k -OutFile results.json
#>
[CmdletBinding()]
param(
    [string[]]$Models = @(
        "phi4-mini-8k",
        "qwen25coder-1.5b-8k",
        "qwen25coder-7b-8k",
        "mistral:7b-instruct"
    ),
    [string]$BaseUrl = "http://localhost:11434",
    [int]$TimeoutSec = 600,
    [string]$OutFile
)

$prompt = "Use the get_weather tool to check the weather in Paris."

function Invoke-AnthropicToolProbe([string]$Model) {
    $body = @{
        model      = $Model
        max_tokens = 256
        tools      = @(@{
            name         = "get_weather"
            description  = "Get the current weather for a city"
            input_schema = @{ type = "object"; properties = @{ city = @{ type = "string" } }; required = @("city") }
        })
        messages   = @(@{ role = "user"; content = $prompt })
    } | ConvertTo-Json -Depth 12
    $r = Invoke-RestMethod -Uri "$BaseUrl/v1/messages" -Method Post -ContentType "application/json" -Body $body -TimeoutSec $TimeoutSec
    $toolUse = $r.content | Where-Object { $_.type -eq "tool_use" } | Select-Object -First 1
    if ($r.stop_reason -eq "tool_use" -and $toolUse) {
        if ($toolUse.input.city) {
            return @{ Verdict = "PASS";    Detail = "input={`"city`":`"$($toolUse.input.city)`"}" }
        }
        return @{ Verdict = "PARTIAL"; Detail = "tool_use, bad args: " + ($toolUse.input | ConvertTo-Json -Compress -Depth 6) }
    }
    $txt = ($r.content | Where-Object { $_.type -eq "text" } | Select-Object -First 1).text
    return @{ Verdict = "FAIL"; Detail = "text only: " + (Limit-Text $txt 70) }
}

function Invoke-NativeToolProbe([string]$Model) {
    $body = @{
        model    = $Model
        stream   = $false
        tools    = @(@{ type = "function"; function = @{
            name        = "get_weather"
            description = "Get the current weather for a city"
            parameters  = @{ type = "object"; properties = @{ city = @{ type = "string" } }; required = @("city") }
        } })
        messages = @(@{ role = "user"; content = $prompt })
    } | ConvertTo-Json -Depth 12
    $r = Invoke-RestMethod -Uri "$BaseUrl/api/chat" -Method Post -ContentType "application/json" -Body $body -TimeoutSec $TimeoutSec
    $tc = $r.message.tool_calls | Select-Object -First 1
    if ($tc) {
        if ($tc.function.arguments.city) {
            return @{ Verdict = "PASS";    Detail = "args={`"city`":`"$($tc.function.arguments.city)`"}" }
        }
        return @{ Verdict = "PARTIAL"; Detail = "tool_calls, bad args: " + ($tc.function.arguments | ConvertTo-Json -Compress -Depth 6) }
    }
    return @{ Verdict = "FAIL"; Detail = "text only: " + (Limit-Text $r.message.content 70) }
}

function Limit-Text($s, [int]$n) {
    if (-not $s) { return "<empty>" }
    $s = ($s -replace '\s+', ' ').Trim()
    if ($s.Length -le $n) { return $s }
    return $s.Substring(0, $n) + "..."
}

$results = @()
foreach ($m in $Models) {
    Write-Host "`n### $m" -ForegroundColor Cyan
    foreach ($probe in @(
        @{ Name = "A /v1/messages (Anthropic)"; Fn = { Invoke-AnthropicToolProbe $m } },
        @{ Name = "B /api/chat   (native)";     Fn = { Invoke-NativeToolProbe   $m } }
    )) {
        try {
            $o = & $probe.Fn
        } catch {
            $o = @{ Verdict = "ERR"; Detail = $_.Exception.Message }
        }
        $color = switch ($o.Verdict) { "PASS" { "Green" } "PARTIAL" { "Yellow" } default { "Red" } }
        Write-Host ("  {0,-28} {1,-8} {2}" -f $probe.Name, $o.Verdict, $o.Detail) -ForegroundColor $color
        $results += [pscustomobject]@{ Model = $m; Endpoint = $probe.Name; Verdict = $o.Verdict; Detail = $o.Detail }
    }
}

Write-Host "`n==================== SUMMARY ====================" -ForegroundColor Cyan
$results | Format-Table -AutoSize

if ($OutFile) {
    $results | ConvertTo-Json -Depth 6 | Set-Content -Path $OutFile -Encoding UTF8
    Write-Host "Wrote raw results to $OutFile" -ForegroundColor Green
}
