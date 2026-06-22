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
- `modelfiles/` — one Modelfile per `num_ctx 8192` variant (phi4-mini-8k,
  qwen25coder-1.5b-8k, qwen25coder-7b-8k). Replaces the single root `Modelfile`.
- `scripts/` — PowerShell experiment harness: `Check-Environment.ps1`,
  `Setup-Models.ps1`, `Measure-PromptEval.ps1`, `Test-ToolCalling.ps1`.
- `doc/experiments/REPRODUCE.md` — runbook to re-run the whole investigation on
  another machine (e.g. with an NVIDIA GPU), with a CPU-vs-GPU results template.
- `CLAUDE.md` — guidance for Claude Code working in this repo.
- `doc/adr/0001-claude-code-with-local-ollama-models.md` — decision: Claude Code
  is **chat-only** with local Ollama models on this hardware; agentic local
  coding should use a tool-tuned harness. See also `doc/adr/README.md`.
- `doc/experiments/0001-ollama-claude-code-tool-calling.md` — detailed
  investigation log (connectivity, ~8.5 tok/s CPU speed wall, tool-calling
  failures across models, phi4-mini retry loop and non-determinism).

### Changed
- `claude-ollama-q25.cmd` now honors `$env:CLAUDE_MODEL` (override without editing
  the file) and points at the new `modelfiles/` for building variants.

### Added — onboarding
- `doc/SETUP.md` — from-scratch setup on a new machine (prerequisites, clone,
  build models, run, where everything lives). Linked from README.
- `doc/adr/0002-project-management-hybrid-github-issues.md` — records the PM
  options comparison (file-based vs GitHub vs Jira) and the hybrid decision.

### Added — project management (hybrid model)
- Adopted a **hybrid** PM model: GitHub Issues + Project board as the Kanban;
  in-repo docs (`doc/adr/`, `doc/KEY_BUGS.md`, `CHANGELOG.md`) hold the "why".
- `doc/github-hybrid-guide.md` — hands-on `gh` runbook (auth/scopes, make private,
  labels, issues, Project board, `Fixes #N`, and a GitHub Actions primer).
- `.github/ISSUE_TEMPLATE/` — `bug_report.yml` (with `regime` + `authoring-model`
  fields), `task.yml`, `config.yml`.
- Context layer adapted from ClaudeContextKit: `doc/KEY_BUGS.md`,
  `doc/WORKING_WITH_CLAUDE.md`; CLAUDE.md gains a PM section.
  (Did **not** adopt the kit's file-based `doc/specs/` Kanban — it would
  duplicate the GitHub board.)

### Notes
- **Key finding:** none of the locally available models drive Claude Code's
  agentic loop reliably. qwen2.5-coder (1.5b & 7b) and mistral:7b emit tool
  calls as plain text; phi4-mini uses the real `tool_use` channel but mangles
  the argument shape and is non-deterministic. Full rationale in ADR-0001.
