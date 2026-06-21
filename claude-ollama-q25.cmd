@echo off
setlocal

:: Local model served by Ollama. Build the variants first with
::   pwsh -File scripts/Setup-Models.ps1   (definitions live in modelfiles/).
:: Override per-session without editing this file:  set CLAUDE_MODEL=...
::
:: Hardware baseline: i7-1185G7 (4 cores, throttles to ~2GHz), 32GB RAM, Intel
:: Iris Xe (no CUDA/ROCm) -> CPU-only, slow inference, RAM is tight. So we use a
:: small model, give Claude Code a long request timeout, and DON'T pin the model
:: in RAM. phi4-mini is the only local model tested that even attempts structured
:: tool calls; qwen2.5-coder (any size) writes them as plain text. For chat-only
:: use, qwen25coder-1.5b-8k is fine. See doc/adr/0001 for the full picture.
if "%CLAUDE_MODEL%"=="" set CLAUDE_MODEL=phi4-mini-8k

:: Let Claude Code wait for the slow first response instead of erroring out.
:: 600000 ms = 10 minutes per request.
set API_TIMEOUT_MS=600000

:: Unload the model 5 min after idle. Keep modest on a 32GB machine so a
:: lingering model doesn't sit on ~4GB of RAM between sessions.
set OLLAMA_KEEP_ALIVE=5m

ollama launch claude --model %CLAUDE_MODEL% -- %*
