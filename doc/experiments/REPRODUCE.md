# Reproduction runbook — Claude Code + Ollama tool-calling & speed

This is a step-by-step guide to **re-run the entire investigation on another
machine** — in particular one with a real **NVIDIA GPU** — and compare results
against the CPU-only baseline. It pairs with:

- [ADR-0001](../adr/0001-claude-code-with-local-ollama-models.md) — the decision
- [Experiment 0001](0001-ollama-claude-code-tool-calling.md) — the original findings

The two questions to answer on new hardware:

1. **Speed** — does a GPU lift prompt-eval from ~8.5 tok/s (CPU baseline) to
   something usable, so Claude Code's large prompt doesn't time out?
2. **Tool-calling** — does *any* local model emit **structured** tool calls that
   Claude Code can execute? (GPU does **not** change this — it's a model trait —
   but a GPU lets you test bigger/better models that might.)

---

## 0. Prerequisites

```powershell
# Install (once):
#   - Ollama for Windows           https://ollama.com/download
#   - Node.js LTS                  https://nodejs.org
npm.cmd install -g @anthropic-ai/claude-code

# Confirm the NVIDIA stack is visible (this is what was MISSING on the baseline):
nvidia-smi          # should list your GPU, VRAM, and CUDA version
```

> All scripts below are PowerShell and live in [`scripts/`](../../scripts).
> Run them from the repo root.

---

## 1. Record the environment

```powershell
pwsh -File scripts/Check-Environment.ps1
```

Paste the output into the table in §6. The decisive line is the GPU section:
`nvidia-smi` found + Ollama's `PROCESSOR` column showing `100% GPU` means
acceleration is live.

---

## 2. Pull models and build the 8k-context variants

```powershell
pwsh -File scripts/Setup-Models.ps1
```

This pulls `phi4-mini`, `qwen2.5-coder:1.5b`, `qwen2.5-coder:7b-instruct-q4_K_M`,
`mistral:7b-instruct` and creates `phi4-mini-8k`, `qwen25coder-1.5b-8k`,
`qwen25coder-7b-8k` from [`modelfiles/`](../../modelfiles). On a GPU box with
plenty of VRAM, edit the Modelfiles to raise `num_ctx` (e.g. 16384/32768) so
Claude Code's prompt fits comfortably.

---

## 3. Measure speed (the GPU payoff)

```powershell
# Mirror the baseline (4k-token prompt on the 7B):
pwsh -File scripts/Measure-PromptEval.ps1 -Model qwen25coder-7b-8k

# Also try the size Claude Code actually sends:
pwsh -File scripts/Measure-PromptEval.ps1 -Model qwen25coder-7b-8k -ApproxPromptTokens 12000
```

Read the **Prompt eval tok/s** line and the **PROCESSOR** column. Compare to the
baseline in §6.

---

## 4. Test tool-calling (the real blocker)

```powershell
# Default model set (note: with -File, array args do NOT split on commas):
pwsh -File scripts/Test-ToolCalling.ps1

# To pass a custom model list, use -Command so the array parses correctly:
pwsh -NoProfile -Command "& './scripts/Test-ToolCalling.ps1' -Models phi4-mini-8k,qwen25coder-7b-8k -OutFile tool-results.json"
```

Verdicts: **PASS** = structured tool call with correct flat args (what Claude
Code needs) · **PARTIAL** = structured but malformed args · **FAIL** = tool call
as plain text · **ERR** = not installed / request failed.

> **Run it 3+ times.** Small-model tool-calling is **non-deterministic** — on the
> baseline, phi4-mini gave a structured (malformed) call in one run and refused
> outright ("I can't call external tools") in another. A model is only viable if
> it is **consistently PASS**.

---

## 5. Full end-to-end Claude Code test

Only worth doing for a model that is consistently PASS in §4.

```powershell
# From the repo root. acceptEdits avoids interactive permission prompts.
$env:API_TIMEOUT_MS = "600000"
ollama launch claude --model phi4-mini-8k -- --permission-mode acceptEdits -p "Read the file README.md in the current directory and tell me its very first line."
```

Success = Claude Code actually invokes the Read tool and reports the first line.
Failure mode seen on baseline = an infinite tool-retry loop (model returns a
malformed tool call, the tool errors, Claude Code retries) burning 100% CPU/GPU
with no result. If you see that, kill it:

```powershell
Get-CimInstance Win32_Process -Filter "Name='claude.exe'" |
  Where-Object { $_.CommandLine -match 'phi4-mini-8k' -and $_.CommandLine -match '-p ' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
ollama stop phi4-mini-8k
```

---

## 6. Results — fill in the GPU column

### Environment

| Field | CPU baseline (2026-06-22) | Your GPU machine |
|-------|---------------------------|------------------|
| Claude Code | 2.1.185 | |
| Ollama | 0.30.10 | |
| OS | Windows 11 Enterprise 10.0.26200 | |
| CPU | i7-1185G7, 4C/8T, throttles ~2.0 GHz | |
| RAM | 31.5 GB | |
| GPU | Intel Iris Xe (no CUDA/ROCm) — **CPU-only** | |
| Ollama PROCESSOR | 100% CPU | |

### Speed (Measure-PromptEval.ps1)

| Model | Prompt tokens | CPU baseline prompt-eval | Your GPU prompt-eval |
|-------|---------------|--------------------------|----------------------|
| qwen25coder-7b-8k | ~4000 | **~8.5 tok/s** (470 s) | |
| qwen25coder-7b-8k | ~12000 | not run (would be ~25-30 min) | |
| phi4-mini-8k | ~4000 | not formally benched | |

### Tool-calling (Test-ToolCalling.ps1, endpoint A = /v1/messages)

| Model | CPU baseline verdict | Your GPU verdict (run 3×) |
|-------|----------------------|----------------------------|
| phi4-mini-8k | PARTIAL / FAIL (non-deterministic) | |
| qwen25coder-1.5b-8k | FAIL (JSON as text) | |
| qwen25coder-7b-8k | FAIL (JSON as text) | |
| mistral:7b-instruct | FAIL (JSON as text) | |

### Verdict

> _Did any model reach consistently-PASS, and did Claude Code complete the
> end-to-end Read task? Note it here and, if the conclusion differs from
> ADR-0001, write a follow-up ADR that supersedes it._

---

## Cross-platform note (raw curl)

If you're not on Windows, the same probes as raw `curl` are in
[Experiment 0001 §3–§5](0001-ollama-claude-code-tool-calling.md). The PowerShell
scripts just automate and classify those calls.
