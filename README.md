# Claude Code + Ollama Local Setup

![Demo](assets/Img.png)

Run the Claude Code CLI locally against an [Ollama](https://ollama.com) model —
no Anthropic API key required.

> **Status (2026-06-22): chat-only on this hardware.** Investigation found that
> Claude Code's *agentic* (tool-using) loop does **not** work reliably with the
> locally available Ollama models: small models either emit tool calls as plain
> text (qwen2.5-coder, mistral) or return structured calls with malformed
> arguments (phi4-mini), and tool-calling is non-deterministic. Plain chat works
> but is slow (CPU-only here, ~8.5 tok/s).
>
> See **[ADR-0001](doc/adr/0001-claude-code-with-local-ollama-models.md)** for the
> decision, **[experiment 0001](doc/experiments/0001-ollama-claude-code-tool-calling.md)**
> for the findings, and **[REPRODUCE.md](doc/experiments/REPRODUCE.md)** to re-run
> the whole thing on another machine (e.g. one with an NVIDIA GPU).

## Requirements

- Windows (PowerShell), Ollama installed & running, Node.js + npm
- Claude Code CLI: `npm.cmd install -g @anthropic-ai/claude-code`

> **Setting up on a fresh machine?** Follow [`doc/SETUP.md`](doc/SETUP.md) — it
> walks through prerequisites, cloning, building models, and where everything
> lives.

## Quick start

```powershell
# 1. Pull models and build the 8k-context variants used here:
pwsh -File scripts/Setup-Models.ps1

# 2. Launch Claude Code wired to a local model:
.\claude-ollama-q25.cmd
```

The launcher uses Ollama's built-in integration (`ollama launch claude`), which
sets the base URL, a dummy API key, and bypasses Claude Code's model-name
validation for you. It also sets `API_TIMEOUT_MS` (so slow CPU inference doesn't
time out) and `OLLAMA_KEEP_ALIVE` (so idle models don't sit in RAM).

Override the model without editing the file:

```powershell
$env:CLAUDE_MODEL = "qwen25coder-7b-8k"
.\claude-ollama-q25.cmd
```

## Repository layout

```
claude-ollama-q25.cmd     Main launcher (fixed). Honors $env:CLAUDE_MODEL.
claude-ollama.cmd         Original minimal launcher (kept for reference).
modelfiles/               Modelfiles that add num_ctx 8192 to each base model.
scripts/                  PowerShell experiment harness (see below).
doc/adr/                  Architecture Decision Records (start at README.md).
doc/experiments/          Investigation log + REPRODUCE.md runbook.
assets/                   Screenshots used in this README.
CHANGELOG.md              What changed and why.
CLAUDE.md                 Guidance for Claude Code working in this repo.
```

## Experiment scripts

All in [`scripts/`](scripts), run from the repo root:

| Script | What it does |
|--------|--------------|
| `Check-Environment.ps1` | Reports versions, CPU, RAM, GPU, and Ollama CPU/GPU offload |
| `Setup-Models.ps1` | Pulls base models and builds the 8k variants from `modelfiles/` |
| `Measure-PromptEval.ps1` | Benchmarks prompt-eval tok/s (the "speed wall") and shows GPU vs CPU |
| `Test-ToolCalling.ps1` | The core test: does a model emit **structured** tool calls? PASS/PARTIAL/FAIL |

> **PowerShell gotcha:** `pwsh -File script.ps1 -Models a,b` does **not** split
> the array. For custom list args use
> `pwsh -Command "& './scripts/Test-ToolCalling.ps1' -Models a,b"`.

## Why it's slow / how to make it fast

Claude Code sends a ~10–15k-token system prompt + tool definitions on every
turn. Processing that is **prompt-eval bound**. On CPU-only hardware that's the
bottleneck; a CUDA/ROCm GPU is the real fix. Intel iGPUs (Iris Xe) are **not**
used by Ollama. See [REPRODUCE.md](doc/experiments/REPRODUCE.md) to measure the
GPU speedup.

## For real local agentic coding

Claude Code is tuned for Claude's exact tool-use format. For driving *local*
models agentically, prefer a harness built for them — Ollama's `ollama launch`
menu also offers `qwen-code` (tuned for Qwen), `opencode`, `cline`, and `droid`.
Keep Claude Code on the real Anthropic API when you need its agentic behaviour.

## Troubleshooting

- **"API error · Retrying…"** — usually the request timing out on slow CPU
  inference. The launcher sets `API_TIMEOUT_MS=600000`; also try a smaller model.
- **Claude Code tries to reach Anthropic** — use the launcher, not plain `claude`.
- **Model prints JSON instead of acting** — that's a failed/hallucinated tool
  call (the core finding). See ADR-0001.
- **Check what Ollama is doing** — `ollama ps` (watch the `PROCESSOR` column).
- **Free RAM** — `ollama stop <model>`; lower `OLLAMA_KEEP_ALIVE`.
