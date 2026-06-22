# 2. Project management: hybrid GitHub Issues + in-repo docs

- **Status:** Accepted
- **Date:** 2026-06-22
- **Deciders:** makarevs

## Context

The project needed a ticketing / Kanban approach. The developer is solo, works
across several repos under `C:\git`, and is **local-first** by habit (ADRs,
CHANGELOG, file-based specs/backlog folders in other projects). The immediate
trigger was wanting a "proper place" to log experiments and follow-ups (see the
open questions in [ADR-0001](0001-claude-code-with-local-ollama-models.md)).

Three approaches were on the table:

1. **File-based Kanban in subfolders** — markdown stories moved between lane
   folders (`backlog/ todo/ in-progress/ user-testing/ done/`). This is what
   [`doc/ClaudeContextKit-bootstrap-guide.md`](../ClaudeContextKit-bootstrap-guide.md)
   provisions under `doc/specs/`.
2. **GitHub Issues + Projects (v2)** — Issues as cards, a Project board for
   status/fields/views, automation via built-in workflows or GitHub Actions.
3. **Jira** — full ALM tooling.

Key trade-offs:

| Capability | File-based (subfolders) | GitHub Issues + Projects | Jira |
|------------|-------------------------|--------------------------|------|
| In-repo / version-controlled | ✅ | ❌ (separate store) | ❌ |
| Offline / agent-native (Claude reads/writes directly) | ✅ | ⚠️ needs network | ❌ |
| Board UI / notifications | ❌ | ✅ | ✅ |
| Auto-link to commits/PRs (`Fixes #N`) | ❌ | ✅ native | ⚠️ plugin |
| Cross-repo rollup | ❌ | ✅ (user-level board) | ✅ |
| Heavy reporting / custom workflows / JQL | ❌ | ⚠️ basic | ✅ |
| Setup & maintenance overhead | low | low | high |

The board/Kanban layer in GitHub is **Projects**, not Issues alone — a common
point of confusion when comparing to Jira.

## Decision

Use a **hybrid**:

- **GitHub Issues + a Project board are the Kanban** — anything that will touch
  code or docs becomes an issue, linked to its commit/PR via `Fixes #N`.
- **In-repo docs are the durable "why"** — `doc/adr/` (decisions),
  `doc/KEY_BUGS.md` (root causes), `CHANGELOG.md` (history),
  `doc/experiments/` (investigations).
- Adopt **ClaudeContextKit's context layer** (CLAUDE.md discipline, KEY_BUGS,
  WORKING_WITH_CLAUDE) but **not** its file-based `doc/specs/` Kanban, which
  would duplicate the GitHub board.

Mechanics live in [`doc/github-hybrid-guide.md`](../github-hybrid-guide.md).

## Alternatives considered

- **Pure file-based subfolder Kanban (ClaudeContextKit `doc/specs/`).** Rejected
  as the *primary* board: no board UI, no code-linking, no cross-repo view, and
  manual lane moves. Its strengths (in-repo, offline) are real but are better
  served by keeping the *why* in-repo while the *board* lives on GitHub. Its
  context-layer files were adopted.
- **Pure GitHub (issues hold everything, including rationale).** Rejected:
  issues are not in the git tree, not diffable, and lost if the repo leaves
  GitHub — the rationale must survive in-repo.
- **Jira.** Rejected: all cost, no payoff at solo scale; its real advantages
  (JQL, advanced workflows, portfolio, service desk) don't apply, and it has no
  native code-linking.

## Consequences

- **Positive:** issues link directly to commits/PRs; one user-level board can
  span all the developer's repos; the `gh` CLI makes it scriptable and
  agent-drivable; the durable "why" stays version-controlled in-repo.
- **Negative:** the Kanban itself is **not** version-controlled or offline, and
  depends on GitHub being reachable. On a **private** repo, GitHub Actions
  minutes are a metered allowance, so automation must stay lean.
- **Operational:** requires `gh` installed and authenticated with `repo` +
  `project` scopes. New-machine onboarding is covered in
  [`doc/SETUP.md`](../SETUP.md); the workflow itself in the hybrid guide.
- **Reversible-ish:** issues can be exported via the GitHub API if the project
  ever moves off GitHub; the in-repo "why" is already portable.
