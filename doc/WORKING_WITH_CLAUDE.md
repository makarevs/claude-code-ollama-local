# Working with Claude — practices for this repo

How to get the most out of Claude Code here. Tailored to this project's
**hybrid** project-management model: GitHub Issues + Project board are the
Kanban; in-repo docs hold the durable "why."

---

## 1. CLAUDE.md is the memory between sessions

Claude has no memory across sessions — [`CLAUDE.md`](../CLAUDE.md) is the primary
persistence mechanism. Keep it accurate: architecture decisions, key bugs
(root cause, not just the fix), interface contracts, environment quirks. If a
fact took effort to discover, it belongs there so it isn't re-discovered.

## 2. Where each kind of knowledge lives

| Kind | Home |
|------|------|
| What to build / track / triage | **GitHub Issues + Project board** |
| Why a non-obvious decision was made | `doc/adr/` (ADRs) |
| Why something broke + the fix | `doc/KEY_BUGS.md` |
| What shipped, when | `CHANGELOG.md` |
| How to reproduce experiments | `doc/experiments/REPRODUCE.md` |
| How to drive the GitHub workflow | `doc/github-hybrid-guide.md` |

The Kanban is **not** in the repo (no `doc/specs/` lanes) — it's on GitHub.
See the guide for why and how.

## 3. Persist progress at the end of a significant session

Say: **"persist our progress."** Claude updates CLAUDE.md, CHANGELOG.md, the
relevant KEY_BUGS/ADR entry, and comments on / closes the relevant GitHub issue.

## 4. ADRs are for the 2 AM debugger

When a design choice is non-obvious or hard to reverse, ask: "would someone
reading this at 2 AM understand *why*?" If not, write an ADR. Bug fixes,
refactors, and one-liners go in CHANGELOG.md instead.

## 5. Issues link to code — use it

Reference issues from commits/PRs with `Fixes #N` so they auto-close on merge.
Start work from an issue with `gh issue develop N` to get a linked branch.

## 6. Model split for cost

For planning, design, or ADR-worthy decisions, delegate to the **Plan** subagent
(Opus). Keep implementation, edits, and small fixes on the main session. Deep
reasoning on the strongest model; line-level work on the cheaper one.

## 7. Commit convention

One commit per atomic unit: code change + doc update + `Fixes #N`. Example:

    Fix launcher base URL; update KEY_BUGS

    Fixes #4
