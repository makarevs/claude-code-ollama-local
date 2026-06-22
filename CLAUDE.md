# CLAUDE.md — guidance for Claude Code in this repo

## What this project is

A small toolkit and **investigation record** for running the Claude Code CLI
against a local [Ollama](https://ollama.com) server (no Anthropic API key). It is
Windows / PowerShell first.

## Key finding (read before re-investigating)

On the baseline hardware (CPU-only; see ADR-0001), **Claude Code's agentic
tool-using loop does not work reliably with the local models tested**:

- `qwen2.5-coder` (1.5b **and** 7b) and `mistral:7b` emit tool calls as **plain
  text** → Claude Code can't execute them.
- `phi4-mini` uses the real `tool_use` channel but **mangles the argument shape**,
  and behaves **non-deterministically** (sometimes refuses outright).
- Inference is **prompt-eval bound** (~8.5 tok/s on CPU); Claude Code's large
  system prompt is what makes it slow / time out.

Do not re-derive this from scratch. If revisiting, read
[`doc/adr/0001`](doc/adr/0001-claude-code-with-local-ollama-models.md) and
[`doc/experiments/0001`](doc/experiments/0001-ollama-claude-code-tool-calling.md)
first, then use the reproducible harness below.

## How to run / reproduce

- Launch Claude Code locally: `.\claude-ollama-q25.cmd` (honors
  `$env:CLAUDE_MODEL`).
- Reproduce the experiments (esp. on a GPU box):
  [`doc/experiments/REPRODUCE.md`](doc/experiments/REPRODUCE.md) drives the
  PowerShell scripts in [`scripts/`](scripts).
- Model variants are defined in [`modelfiles/`](modelfiles) and built by
  `scripts/Setup-Models.ps1`.

## Project management — hybrid model

The Kanban is **GitHub Issues + a Project board**, not in-repo folders. In-repo
docs hold only the durable "why." Where knowledge lives:

| Kind | Home |
|------|------|
| What to build / track / triage | **GitHub Issues + Project board** |
| Why a non-obvious decision was made | `doc/adr/` |
| Why something broke + the fix | `doc/KEY_BUGS.md` |
| What shipped | `CHANGELOG.md` |

- Anything that touches code becomes an **issue**; link commits/PRs with
  `Fixes #N` so they auto-close. Start work via `gh issue develop <N>`.
- Do **not** create a `doc/specs/` lane Kanban — the board is the board.
- Full workflow + `gh` commands: [`doc/github-hybrid-guide.md`](doc/github-hybrid-guide.md).
- See also [`doc/WORKING_WITH_CLAUDE.md`](doc/WORKING_WITH_CLAUDE.md).
- At the end of a significant session, when asked to "persist progress," update
  CLAUDE.md, CHANGELOG.md, the relevant KEY_BUGS/ADR entry, and the GitHub issue.

## Conventions

- **ADRs** live in `doc/adr/` (Nygard template). Write one for any architecturally
  significant or non-obvious decision; bug fixes/refactors go in `CHANGELOG.md`.
  Check existing ADRs before a contradicting change and supersede explicitly.
- **KEY_BUGS.md** records non-trivial bugs (symptom → root cause → fix); read it
  when a regression smells familiar.
- **CHANGELOG.md** uses Keep-a-Changelog-ish sections (Fixed/Added/Notes).
- **Model variant naming:** `<base>-<ctx>` registered in Ollama, e.g.
  `phi4-mini-8k`, `qwen25coder-7b-8k`. The `num_ctx` lives in the matching
  `modelfiles/*.Modelfile`.
- **Git tags** (if ever needed): this is a standalone repo, so bare `vX.Y.Z` is
  fine here (no monorepo prefix required).

## Gotchas

- **PowerShell array args:** `pwsh -File foo.ps1 -Models a,b` does NOT split the
  array — pass custom lists via `pwsh -Command "& './foo.ps1' -Models a,b"`.
  Running scripts with their default args (no `-Models`) works fine via `-File`.
- **RAM is tight on the baseline machine (32 GB).** Don't pin models with a long
  `OLLAMA_KEEP_ALIVE`; `ollama stop <model>` when done. Two stacked 4 GB runners
  push it into the page file.
- **Intel Iris Xe is not used by Ollama** — only CUDA (NVIDIA) / ROCm (AMD).
- Use the launcher, not bare `claude`, or model-name validation / base URL will
  be wrong.

## Files not to commit

`.claude/`, `.vscode/`, `/src/`, and the stray empty `/inference` file are
gitignored (local/machine-specific).
