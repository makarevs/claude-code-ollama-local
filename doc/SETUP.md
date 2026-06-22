# Setup — from scratch on a new machine

How to clone this repo and make it usable on a fresh machine. Windows /
PowerShell first; notes for other OSes where they differ.

> **TL;DR**
> ```powershell
> git clone https://github.com/makarevs/claude-code-ollama-local.git
> cd claude-code-ollama-local
> pwsh -File scripts/Check-Environment.ps1   # see what's installed / GPU
> pwsh -File scripts/Setup-Models.ps1        # pull + build model variants
> .\claude-ollama-q25.cmd                     # launch Claude Code on a local model
> ```

---

## 1. Install prerequisites

| Tool | Why | Install |
|------|-----|---------|
| **Ollama** | Serves the local model | https://ollama.com/download |
| **Node.js LTS** | Runs the Claude Code CLI | https://nodejs.org |
| **Claude Code** | The harness | `npm.cmd install -g @anthropic-ai/claude-code` |
| **Git** | Clone / version control | https://git-scm.com |
| **PowerShell 7** (`pwsh`) | Runs the `scripts/` | `winget install Microsoft.PowerShell` |
| **GitHub CLI** (`gh`) *(optional)* | Project-management workflow | `winget install --id GitHub.cli` |

Verify the core three:
```powershell
ollama --version
node --version
claude --version
```

> **GPU note:** Ollama accelerates only on **CUDA (NVIDIA)** or **ROCm (AMD)**.
> Intel iGPUs (Iris Xe) are CPU-only. If you have an NVIDIA GPU, confirm
> `nvidia-smi` works *before* expecting fast inference. See
> [ADR-0001](adr/0001-claude-code-with-local-ollama-models.md) for why this
> matters.

---

## 2. Clone

```powershell
git clone https://github.com/makarevs/claude-code-ollama-local.git
cd claude-code-ollama-local
```

(If the repo is private, `gh auth login` first or use an authenticated git
remote — see [the hybrid guide](github-hybrid-guide.md) §1.)

---

## 3. Check the environment

```powershell
pwsh -File scripts/Check-Environment.ps1
```
Reports versions, CPU/RAM, GPU, and — once a model is loaded — whether Ollama
offloads to GPU or CPU (the `PROCESSOR` column).

---

## 4. Pull and build the models

```powershell
pwsh -File scripts/Setup-Models.ps1
```
Pulls the base models and builds the `num_ctx 8192` variants
(`phi4-mini-8k`, `qwen25coder-1.5b-8k`, `qwen25coder-7b-8k`) from
[`modelfiles/`](../modelfiles). On a GPU box with spare VRAM, raise `num_ctx` in
the Modelfiles first.

---

## 5. Run Claude Code on a local model

```powershell
.\claude-ollama-q25.cmd
# or pick a model for this session without editing the file:
$env:CLAUDE_MODEL = "qwen25coder-7b-8k"; .\claude-ollama-q25.cmd
```
The launcher uses `ollama launch claude` (correct wiring + model-validation
bypass), sets `API_TIMEOUT_MS` so slow inference doesn't time out, and keeps
`OLLAMA_KEEP_ALIVE` modest so idle models free their RAM.

> **Expectations:** on CPU-only hardware this is slow (~8.5 tok/s) and is
> **chat-only** — the agentic tool loop does not work reliably with the local
> models tested. Full story in
> [ADR-0001](adr/0001-claude-code-with-local-ollama-models.md).

---

## 6. Where everything is

| Path | What |
|------|------|
| [`README.md`](../README.md) | Overview + quick start |
| [`CLAUDE.md`](../CLAUDE.md) | Guidance for Claude Code working here (read first) |
| [`doc/adr/`](adr/) | Architecture Decision Records (the "why") |
| [`doc/experiments/REPRODUCE.md`](experiments/REPRODUCE.md) | Re-run the investigation (esp. on a GPU) |
| [`doc/github-hybrid-guide.md`](github-hybrid-guide.md) | The PM workflow with `gh` |
| [`doc/KEY_BUGS.md`](KEY_BUGS.md) | Non-trivial bugs: symptom → root cause → fix |
| [`scripts/`](../scripts) | PowerShell experiment harness |
| [`modelfiles/`](../modelfiles) | Ollama `num_ctx` variant definitions |

---

## 7. Optional — set up project management

To use the GitHub Issues + Project board workflow (and make the repo private),
follow [`doc/github-hybrid-guide.md`](github-hybrid-guide.md): install/auth `gh`
(needs `repo` + `project` scopes), create labels, seed issues, create the board.
Rationale for this hybrid model:
[ADR-0002](adr/0002-project-management-hybrid-github-issues.md).

---

## 8. Optional — reproduce the experiments

To benchmark speed and tool-calling on this (or a GPU) machine, follow
[`doc/experiments/REPRODUCE.md`](experiments/REPRODUCE.md). It drives the
`scripts/` and has a CPU-baseline-vs-GPU results template to fill in.

---

## Non-Windows note

The launcher (`.cmd`) and `scripts/` (`.ps1`) are Windows-first. On Linux/macOS,
install `pwsh` to run the scripts, or use the raw `curl` equivalents documented
in [experiment 0001 §3–§5](experiments/0001-ollama-claude-code-tool-calling.md).
The Ollama endpoints and `ollama launch claude` work the same cross-platform.
