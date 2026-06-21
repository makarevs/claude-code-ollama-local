# 1. Running Claude Code against local Ollama models

- **Status:** Accepted
- **Date:** 2026-06-22
- **Deciders:** makarevs

## Context

The goal was to run the Claude Code CLI harness entirely locally, with Ollama
serving the model and no Anthropic API key. Ollama exposes both an
OpenAI-compatible (`/v1/chat/completions`) and an Anthropic-compatible
(`/v1/messages`) endpoint, and `ollama launch claude` wires Claude Code to the
latter automatically (base URL, dummy API key, model-name validation bypass).

Two hard constraints shaped the outcome, neither visible in the code:

1. **Hardware.** The machine is an Intel Core i7-1185G7 (4 cores / 8 threads,
   3.00 GHz base that throttles to ~2.0 GHz under sustained load), 32 GB RAM
   (already 73–87% used by the normal desktop + corporate security agents), and
   an **Intel Iris Xe iGPU**. Ollama on Windows only accelerates on CUDA
   (NVIDIA) or ROCm (AMD), so inference is **CPU-only**. Measured prompt-eval
   throughput is **~8.5 tokens/sec** (4,019-token prompt → first token at 470 s
   on the 7B model).

2. **Tool-calling fidelity.** Claude Code is an *agentic* harness: it depends
   on the model returning **structured tool calls** (`stop_reason: "tool_use"`
   with a `tool_use` content block whose `input` matches the tool's JSON
   schema). Local models tested do not do this reliably (see
   [experiment log 0001](../experiments/0001-ollama-claude-code-tool-calling.md)):

   | Model | Tool-call behaviour |
   |-------|---------------------|
   | qwen2.5-coder:1.5b | Emits tool call as **plain-text JSON** in the message body — not executable |
   | qwen2.5-coder:7b   | Same failure as 1.5b — **size does not help** |
   | mistral:7b-instruct| Same — plain-text JSON |
   | phi4-mini (3.8B)   | Uses the **real** `tool_use` channel, but **mangles arguments** (`{"type":...,"function_params":{...}}` instead of the flat schema) → Claude Code retries forever. Also **non-deterministic** — sometimes refuses to call tools at all. |

   The symptom the user saw — Claude Code printing a JSON blob like
   `{"name":"calculate","arguments":{...}}` and stopping — is the model
   *hallucinating tool-call-shaped text* that the harness cannot execute. The
   `calculate` tool does not even exist in Claude Code; the model was mimicking
   the format from the system prompt.

The original blocker ("API error · Retrying…") was a **request timeout**:
Claude Code's ~12k-token system prompt + tool definitions took longer to
process on CPU than the default request timeout allowed.

## Decision

1. **Do not use Claude Code as the agentic harness for local Ollama models on
   this hardware.** The agent loop cannot complete tool-using tasks reliably.
2. For **chat-only** local use of Claude Code (no tools fired), use a small
   model and raise the request timeout. The launcher
   [`claude-ollama-q25.cmd`](../../claude-ollama-q25.cmd) sets
   `API_TIMEOUT_MS=600000` and `OLLAMA_KEEP_ALIVE=5m`, and defaults to a small
   `num_ctx 8192` variant built from [`modelfiles/`](../../modelfiles).
3. For **agentic local coding**, prefer a harness tuned for local models'
   tool-calling quirks — e.g. `ollama launch qwen-code` (tuned for Qwen),
   `opencode`, `cline`, or `droid` — rather than Claude Code.
4. Keep Claude Code on the real Anthropic API when agentic behaviour is needed.

## Alternatives considered

- **Bigger Ollama model (e.g. qwen2.5-coder 14B/32B).** Rejected: qwen2.5-coder
  fails structured tool-calling at *every* size tested, and the 32 GB / CPU-only
  machine cannot host a larger model alongside normal apps anyway.
- **Raise the timeout and accept slowness.** Works for chat, but does not fix
  tool-calling; with phi4-mini it produced an ~18-minute CPU-burning retry loop
  on a trivial "read a file" task.
- **Manually set `ANTHROPIC_*` env vars instead of `ollama launch`.** Rejected:
  `ollama launch claude` already sets base URL, key, and the model-validation
  bypass correctly; the hand-rolled script had bugs (missing `/v1`, wrong auth
  variable, invalid `claude /logout`).
- **Force GPU offload.** Not possible: Intel Iris Xe is unsupported by Ollama.

## Consequences

- **Positive:** Local chat-only Claude Code works and is documented; the launcher
  is corrected; expectations are realistic; future investigation has a baseline.
- **Negative:** No local agentic coding via Claude Code on this machine.
- **Reproduction:** [`doc/experiments/REPRODUCE.md`](../experiments/REPRODUCE.md)
  drives the PowerShell harness in [`scripts/`](../../scripts) to re-run this on
  other hardware (notably a CUDA GPU). If results there differ, write a follow-up
  ADR that supersedes this one.
- **Follow-ups / open questions** (for further investigation):
  - Does a tool-tuned harness (`qwen-code`/`opencode`) complete the same tasks
    locally? 
  - Can phi4-mini's argument shape be corrected via a custom Modelfile template
    or system prompt so Claude Code accepts its tool calls?
  - Would a different small model (e.g. Llama 3.x, Granite) emit clean tool
    calls through Ollama's Anthropic-compat endpoint?

## Environment of record

| Component | Version / spec |
|-----------|----------------|
| Claude Code | 2.1.185 |
| Ollama | 0.30.10 |
| OS | Windows 11 Enterprise 10.0.26200 |
| CPU | Intel Core i7-1185G7, 4C/8T, base 3.00 GHz (throttles to ~2.0 GHz) |
| RAM | 32 GB (31.5 usable), 2× SODIMM @ 3200 MT/s |
| GPU | Intel Iris Xe (iGPU) — not used by Ollama (no CUDA/ROCm) |
