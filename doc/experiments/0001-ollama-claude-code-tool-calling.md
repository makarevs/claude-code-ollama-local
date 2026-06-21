# Experiment 0001 — Claude Code + local Ollama: connectivity, speed, and tool-calling

- **Date:** 2026-06-22
- **Author:** makarevs (with Claude Code)
- **Goal:** Make the Claude Code CLI run fully locally against Ollama (no
  Anthropic API key), and determine whether it can perform real agentic
  (tool-using) work.
- **Outcome:** Connectivity and chat work; **agentic tool use does not** with any
  locally available model. See [ADR-0001](../adr/0001-claude-code-with-local-ollama-models.md).
- **Reproduce / extend (e.g. on a GPU machine):** [REPRODUCE.md](REPRODUCE.md),
  which drives the PowerShell harness in [`scripts/`](../../scripts).

---

## 1. Environment

| Component | Version / spec |
|-----------|----------------|
| Claude Code | 2.1.185 |
| Ollama | 0.30.10 |
| OS | Windows 11 Enterprise 10.0.26200 |
| CPU | Intel Core i7-1185G7, 4C/8T, base 3.00 GHz, throttled to ~2.0 GHz under load |
| RAM | 32 GB (31.5 usable), 2× SODIMM @ 3200 MT/s, both slots full |
| GPU | Intel Iris Xe (iGPU) — **not** usable by Ollama (CUDA/ROCm only) |
| Models | `qwen2.5-coder:7b-instruct-q4_K_M`, `qwen2.5-coder:1.5b`, `mistral:7b-instruct`, `phi4-mini:latest` (3.8B), plus `num_ctx 8192` derivatives |

Endpoints exercised:
- Ollama native chat: `POST /api/chat`, `POST /api/generate`
- OpenAI-compat: `POST /v1/chat/completions`
- Anthropic-compat (what Claude Code uses via `ollama launch claude`): `POST /v1/messages`

---

## 2. Starting point and the original failure

The hand-written launcher set `ANTHROPIC_BASE_URL=http://localhost:11434`
(missing `/v1`), wiped `ANTHROPIC_API_KEY`, used the wrong auth variable, and
called `claude /logout` (invalid). Symptom in the TUI:

```
✻ API error · Retrying in 0s · attempt 1/10
```

Replacing the body with `ollama launch claude --model <name>` fixed the wiring
(it sets base URL, a dummy key, and bypasses Claude Code's model-name
validation). The error then changed to a **timeout**, not a connection failure.

---

## 3. Connectivity probes — Ollama itself is healthy

All of these returned correct responses quickly for small prompts:

- `GET /api/tags` — model present, capabilities include `tools`.
- `POST /v1/chat/completions` (OpenAI-compat) — normal completion.
- `POST /v1/messages` (Anthropic-compat) — normal `message` with
  `stop_reason: end_turn`.
- `POST /v1/messages` **with `stream:true`** — proper SSE event stream
  (`message_start` → `content_block_delta` … ).
- `POST /v1/messages` **with a `tools` array** — returned a response (but see
  §5 for the catch).

**Conclusion:** Ollama and its Anthropic-compat shim work. The problem is not
the transport.

---

## 4. The speed wall (CPU-only)

`ollama ps` consistently showed `100% CPU` (no GPU offload — Iris Xe is
unsupported). Measured on `qwen2.5-coder:7b` (8k ctx):

| Metric | Value |
|--------|-------|
| Prompt size | 4,019 input tokens |
| Time to first/only token | **470 s (~8 min)** |
| Effective prompt-eval rate | **~8.5 tokens/sec** |

Claude Code's initial system prompt + tool definitions is ~10–15k tokens, so the
first turn would take ~20–30 min — well past the default request timeout. This
is the root of the original "API error / Request timed out".

**Mitigations applied** in [`claude-ollama-q25.cmd`](../../claude-ollama-q25.cmd):
- `API_TIMEOUT_MS=600000` (10 min) so Claude Code waits instead of erroring.
- Small model + `num_ctx 8192` variant (see [`modelfiles/`](../../modelfiles)).
- `OLLAMA_KEEP_ALIVE=5m` (was 30m — see §7, RAM).

A headless chat-only run then succeeded:
```
claude --model qwen25coder-1.5b-8k -p "Reply with exactly one word: ready"
→ EXIT=0, ELAPSED=280s (~4.7 min)
```
…but the reply was a hallucinated tool call (next section), not "ready".

---

## 5. Tool-calling — the real blocker

Claude Code needs **structured** tool calls: `stop_reason:"tool_use"` + a
`tool_use` content block whose `input` matches the tool schema. Probe used the
same `get_weather(city)` tool with prompt *"Use the get_weather tool to check
the weather in Paris."*

### 5a. qwen2.5-coder:1.5b
- `/v1/messages`: `stop_reason:"end_turn"`, content `type:"text"` — **no tool_use**.
- `/api/chat` (native): tool call landed in `content` as a **string**, not in a
  structured `tool_calls` array.
- → Model writes tool-call JSON as prose; both endpoints correctly treat it as text.

### 5b. Cross-model comparison (`/api/chat`, native)

| Model | Result |
|-------|--------|
| qwen2.5-coder:7b | `"content":"{\n  \"..."` — tool call as **text**. Size does not help. |
| mistral:7b-instruct | `"content":" [{\"..."` — tool call as **text**. |
| **phi4-mini:latest** | `"tool_calls":[{...,"function":{"name":"get_weather",...}}]` — **structured!** |

### 5c. phi4-mini on the Anthropic endpoint (what Claude Code uses)
```
"stop_reason":"tool_use"            ✓ recognized by Claude Code
"type":"tool_use", "name":"get_weather"   ✓
"input":{"type":"get_weather","function_params":{"city":"Paris"}}   ✗ wrong shape
```
Expected `input:{"city":"Paris"}`. phi4-mini nests the real args under
`function_params` and adds a spurious `type`.

### 5d. phi4-mini is non-deterministic

A later scripted re-run (`scripts/Test-ToolCalling.ps1`) showed phi4-mini
**refusing outright** — `"I'm sorry, but I can't directly call external
tools..."` (verdict FAIL) — where the earlier raw-curl run produced a
structured-but-malformed call (verdict PARTIAL). So phi4-mini oscillates between
PARTIAL and FAIL across runs and **never reaches a reliable PASS**. Any
reproduction must run the probe several times, not once.

**Conclusion:** The failure is the **model**, not the shim. qwen2.5-coder (any
size) and mistral don't emit structured calls at all; phi4-mini does only
sometimes, and with a malformed `input` when it does.

---

## 6. End-to-end agentic test (phi4-mini) — the retry loop

```
claude --model phi4-mini-8k --permission-mode acceptEdits \
  -p "Read the file README.md in the current directory and tell me its very first line."
```

Observed: never completed. The `llama-server` runner accumulated **8,738
CPU-seconds (~18 min wall across cores)** with no result, then was killed.
Mechanism (predicted and confirmed):

> phi4-mini returns a valid `tool_use` with malformed `input` → Claude Code runs
> the tool → schema validation fails → error fed back to the model → phi4-mini
> retries → another ~2–3 min CPU inference → repeat indefinitely.

In the interactive TUI the equivalent symptom was Claude Code printing a JSON
blob (e.g. an invented `calculate` tool) and stopping — hallucinated
tool-call-shaped **text**, never executed.

---

## 7. Resource observations

- **CPU:** pinned ~85–94%, clock throttled to ~2.0 GHz (below 3.0 GHz base).
- **Memory:** during inference the usage graph is a **flat plateau** while CPU is
  spiky — model weights + KV cache are allocated **once at load**, and
  generation is pure compute over resident memory (no ongoing allocation). A
  climbing line during generation would indicate a leak; flat is correct.
- **RAM pressure:** `OLLAMA_KEEP_ALIVE=30m` (initial setting) pinned idle models
  in RAM; two stacked runners (qwen 7b + phi4-mini) used ~8 GB and pushed the
  machine to 87%. Lowered to `5m` and stopped idle models → back to ~73%.
  `Committed 38.0/44.5 GB` showed the page file in use (commit > 31.5 GB RAM).

---

## 8. Cleanup performed

- `ollama stop` for all test models; killed a runaway `llama-server` (PID 26732)
  and the looping headless `claude -p` test process.
- Artifacts created during the experiment (candidates for `ollama rm` if not
  kept): `qwen25coder-8k`, `qwen25coder-1.5b-8k`, `phi4-mini-8k`.

---

## 9. Open questions / next investigation

1. Does `ollama launch qwen-code` (or `opencode`/`cline`/`droid`) complete the
   same "read a file" task locally where Claude Code loops?
2. Can a custom Modelfile **template** or system-prompt tweak make phi4-mini emit
   a flat `input` shape that Claude Code accepts?
3. Do other small models (Llama 3.x, IBM Granite, Hermes) emit clean structured
   tool calls through Ollama's `/v1/messages`?
4. Is there a Claude Code setting to disable/trim the tool set, shrinking the
   system prompt enough to make CPU latency tolerable for light tool use?
