# Changelog

All notable changes to this project are documented here.

## [Unreleased] — 2026-06-22

### Fixed
- `claude-ollama-q25.cmd`: rewrote the broken launcher. Removed the hand-rolled
  `ANTHROPIC_*` env vars (missing `/v1`, wrong auth variable) and the invalid
  `claude /logout`; now uses `ollama launch claude --model <name>`, which wires
  the base URL, dummy key, and model-validation bypass correctly.
- Added `API_TIMEOUT_MS=600000` so Claude Code waits for slow CPU inference
  instead of failing with "API error · Retrying…".
- Lowered `OLLAMA_KEEP_ALIVE` from 30m to 5m to avoid pinning idle models in RAM
  on a memory-constrained (32 GB) machine.

### Added
- `Modelfile` — derives a `num_ctx 8192` variant of the base model so Claude
  Code's large prompt fits the context window.
- `doc/adr/0001-claude-code-with-local-ollama-models.md` — decision: Claude Code
  is **chat-only** with local Ollama models on this hardware; agentic local
  coding should use a tool-tuned harness. See also `doc/adr/README.md`.
- `doc/experiments/0001-ollama-claude-code-tool-calling.md` — detailed
  investigation log (connectivity, ~8.5 tok/s CPU speed wall, tool-calling
  failures across models, phi4-mini retry loop).

### Notes
- **Key finding:** none of the locally available models drive Claude Code's
  agentic loop reliably. qwen2.5-coder (1.5b & 7b) and mistral:7b emit tool
  calls as plain text; phi4-mini uses the real `tool_use` channel but mangles
  the argument shape. Full rationale in ADR-0001.
