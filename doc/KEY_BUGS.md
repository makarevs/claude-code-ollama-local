# Key Bugs

A numbered, monotonic list of non-trivial bugs fixed in this project. Each entry
records the **symptom**, the **root cause**, and the **fix**.

Read this first when a regression smells familiar — regressions are often second
instances of a known root cause. Cross-reference these numbers from ADRs,
CHANGELOG entries, and GitHub issues (`KEY_BUGS #N`) where relevant.

> This is the durable "why it broke" log. Transient/triage lives in GitHub
> Issues; only the distilled root-cause survives here once fixed.

---

## 0001 — "API error · Retrying…" on every Claude Code turn

- **Symptom:** Claude Code connected but every request failed with
  `API error · Retrying in 0s` / `Request timed out`.
- **Root cause:** Two compounding issues. (1) The original launcher set
  `ANTHROPIC_BASE_URL` without `/v1`, wiped `ANTHROPIC_API_KEY`, and called the
  invalid `claude /logout`. (2) Even after fixing the wiring, Claude Code's
  ~10–15k-token system prompt took longer to process on CPU-only inference
  (~8.5 tok/s) than the default request timeout allowed.
- **Fix:** Use `ollama launch claude` (correct wiring) + `API_TIMEOUT_MS=600000`
  in `claude-ollama-q25.cmd`. See [ADR-0001](adr/0001-claude-code-with-local-ollama-models.md)
  and [experiment 0001](experiments/0001-ollama-claude-code-tool-calling.md).

---

*Append new entries below — never reuse a number.*
