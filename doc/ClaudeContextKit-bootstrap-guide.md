# ClaudeContextKit — Bootstrap Instructions

<!-- ═══════════════════════════════════════════════════════════════════════
     FOR THE HUMAN DEVELOPER — READ THIS SECTION, THEN STOP
     ═══════════════════════════════════════════════════════════════════════

  What this file is
  -----------------
  A self-executing bootstrap script for your Claude Code agent. Feed it once
  and the agent will interview you, create all required files and folders,
  and leave your project with a complete context-accumulation system in place.

  How to feed it to Claude Code
  -----------------------------
  1. Open Claude Code in your project's root directory (the one that will
     contain CLAUDE.md, not a parent monorepo root unless that IS your project).
  2. Paste this exact message into the chat:

       Please read and execute the bootstrap instructions in
       doc/ClaudeContextKit-bootstrap-guide.md

  3. Answer the questions the agent asks.
  4. Review the files it creates. That's it.

  What happens next
  -----------------
  The agent will ask you ~5 short questions, save your answers, create the
  full directory and file structure, populate CLAUDE.md and supporting docs,
  and give you a brief guide on how to start working in the new environment.

  You do not need to read the rest of this file.

     ═══════════════════════════════════════════════════════════════════════
     EVERYTHING BELOW THIS LINE IS INSTRUCTIONS FOR THE CLAUDE CODE AGENT
     ═══════════════════════════════════════════════════════════════════════ -->

---

## Agent Instructions — Execute These Steps in Order

You are setting up a **ClaudeContextKit** environment for a software project.
This is a layered context-accumulation system that makes every future Claude
session in this project as productive as if it had been running for months.

Work through the numbered phases below. Do not skip phases. Do not summarize
what you are about to do — just do it, reporting briefly as you go.

---

## PHASE 1 — Run the Questionnaire

Ask the developer the following questions **in a single message**, numbered,
so they can answer in one reply. Tell them their answers will be used to
configure the project and that one or two sentences per answer is enough.

```
I'm going to set up a ClaudeContextKit environment for your project.
I need five quick answers to configure it correctly:

1. What is this project? (One or two sentences: what it does, who uses it,
   what it produces. This becomes the opening of your CLAUDE.md.)

2. What kind of project is this?
   A — Solo research / academic (thesis, paper, experiment)
   B — Personal / pet project
   C — Work project, full repo access (you own or co-own the repo)
   D — Work project, sandboxed (Claude operates in an isolated copy;
       changes must be reviewed before reaching the real project)
   E — Team project (multiple people interact with this Claude instance)

3. Is this project a subdirectory inside a larger monorepo?
   If yes: what is the repo root path, and what is this project's subdirectory?

4. What is the primary language and stack?
   (e.g. "Python + FastAPI", "TypeScript + React", "Go + gRPC")

5. What is the git tag prefix you want for releases?
   Convention: use a short project slug followed by -v, e.g. "my-app-v".
   If you're not sure, suggest one based on the project name and I'll use it.
```

Wait for the developer's reply before proceeding to Phase 2.

---

## PHASE 2 — Parse and Save Answers

Once the developer replies:

1. Extract the five answers from their message.
2. Derive any missing values with sensible defaults (e.g. if they didn't
   give a tag prefix, generate one from the project name).
3. Save the answers as a memory file at `.claude/memory/project-bootstrap.md`
   using this format:

```markdown
---
name: project-bootstrap
description: Answers from the ClaudeContextKit bootstrap questionnaire
metadata:
  type: project
---

Project description: {answer 1}
Project type: {answer 2 letter} — {answer 2 label}
Monorepo: {yes/no} | Repo root: {path or "N/A"} | Subdirectory: {path or "N/A"}
Stack: {answer 4}
Tag prefix: {answer 5}
**Why:** Captured during initial ClaudeContextKit setup.
**How to apply:** Use project description in CLAUDE.md opening; use tag prefix
for all git tags; use monorepo paths for worktree operations.
```

4. Create `.claude/memory/MEMORY.md` if it does not exist, with this content:

```markdown
# Memory Index

- [project-bootstrap](project-bootstrap.md) — bootstrap answers: project type, stack, tag prefix, monorepo layout
```

---

## PHASE 3 — Create the Directory Structure

Create the following directories (use `mkdir` or equivalent; skip any that
already exist):

```text
doc/
doc/adr/
doc/specs/
doc/specs/epics/
doc/specs/backlog/
doc/specs/todo/
doc/specs/in-progress/
doc/specs/user-testing/
doc/specs/done/
.claude/
.claude/memory/
.claude/skills/
.claude/skills/kanban/
```

---

## PHASE 4 — Write Core Documents

Write each file below. If a file already exists, **merge** your content
with the existing content rather than overwriting — preserve what is there
and add what is missing.

### 4.1 — CLAUDE.md (project root)

Substitute `{PROJECT_NAME}`, `{PROJECT_DESCRIPTION}`, `{TAG_PREFIX}`, and
`{STACK}` from the bootstrap answers. For the monorepo section, include it
only if answer 3 was "yes"; otherwise omit that section entirely.

````markdown
# {PROJECT_NAME} — Project Guide for Claude

> **Session notes:** Update this file and `CHANGELOG.md` at the end of each
> significant feature. For non-trivial architectural decisions, write an ADR
> under `doc/adr/`. The Kanban board lives in `doc/specs/`.

## What this project is

{PROJECT_DESCRIPTION}

**Stack:** {STACK}

## Always-on Kanban discipline

**Whenever the user expresses a new idea, bug, requirement, or correction —
even mid-conversation — capture it as a story file in `doc/specs/{lane}/`.**
This is non-negotiable: the board is the project's snapshot of intent, and a
fresh session must be able to resume from it alone.

Lanes: `backlog/` → `todo/` → `in-progress/` → `user-testing/` → `done/`.
Move to `user-testing/` when implementation is complete.
**Only the user's confirmation moves a story to `done/` — never anticipate.**

Update the in-progress story's **Progress log** section after each meaningful
change. Update the Board index in `doc/specs/README.md` in the same commit as
any lane move.

Trigger rules:

| User says | Action |
|-----------|--------|
| "there's a bug where…" / "this is broken" | Create/update a `BUG:` story |
| "we should also…" / "wouldn't it be nice if…" | Create a `backlog` story |
| "let's start on…" / "implement X" | Groom and move to `todo/` or `in-progress/` |
| "looks good" / "confirmed" against a `user-testing/` story | Move to `done/` |

For Kanban mechanics (numbering, templates, lane-move procedure), invoke the
`kanban` skill.

## Planning vs implementation — model split

For planning, design, ADR-worthy decisions, or multi-step strategy questions,
**delegate to the `Plan` subagent** (`subagent_type: "Plan"`). It is pinned to
Opus and returns a step-by-step plan. Implementation, code edits, debugging,
and small fixes stay on the main session (Sonnet). This keeps deep reasoning
on the strongest model without paying Opus rates for line-level work.

## ADR discipline

Architecture Decision Records live in `doc/adr/`. Short rules:

- **Write an ADR** when a decision is architecturally significant,
  non-obvious in hindsight, or hard to reverse — especially when the *why*
  depends on a constraint not visible in the code.
- **Do not write an ADR** for bug fixes, refactors, or one-line config
  changes — those go in `CHANGELOG.md`.
- ADRs are numbered `NNNN-kebab-title.md`; never reuse a number.
- Before proposing a non-trivial change, check existing ADRs first.
  If your proposal contradicts one, the new ADR says `Supersedes ADR-XXXX`.

## Versioning and releases

- Tag prefix: **`{TAG_PREFIX}`** (e.g. `{TAG_PREFIX}1.0.0`)
- One `CHANGELOG.md` covers all components; update it with every release.
- Tags are not pushed automatically — push with
  `git push origin {TAG_PREFIX}X.Y.Z` only when the tagged commit is on main.

[MONOREPO_SECTION — include only if answer 3 was "yes":
## Git — subfolder in a monorepo

This project lives at `{SUBDIRECTORY}` inside the larger repo rooted at
`{REPO_ROOT}`. Always run `git rev-parse --show-toplevel` before any branch or
worktree operation.

- Create worktrees **outside** the working tree:
  `git worktree add {REPO_ROOT}/../worktrees/<name> -b <branch>`
- Never place a worktree inside the working tree — Git registers a gitlink
  there, which pollutes the repo index.
- After checking out a worktree, scope work to `{SUBDIRECTORY}` within it.
END MONOREPO_SECTION]

## Repository layout

[This section is intentionally sparse at bootstrap time. Claude: populate it
as you learn the project structure. List important files and their purpose,
not every file.]

## Environment and setup

[Populate this section with the actual commands to activate the environment,
run tests, and start the app. Ask the developer if not already known.]

## Key bugs fixed

[Append here as bugs are resolved. Format: symptom → root cause → fix.
Start empty — the list grows as the project evolves.]
````

### 4.2 — CHANGELOG.md

Create at project root if it does not exist:

```markdown
# Changelog

All notable changes to this project are documented here.

## Unreleased

*(nothing yet)*

---

*Format: `## YYYY-MM-DD — Short title` with component subsections below.*
```

### 4.3 — doc/adr/README.md

````text
# Architecture Decision Records

An ADR captures a single architecturally significant decision: the context
that forced the choice, the alternatives considered, the decision, and the
consequences. The goal is **future-you debugging at 2 AM** — if you can read
an ADR and understand *why* code is shaped the way it is, it is doing its job.

## When to write an ADR

Write one when a decision is:

- **Architecturally significant** — affects more than one component, or pins
  down a contract (protocol shape, file format, process model).
- **Non-obvious in hindsight** — the answer is a constraint not visible in the
  code (an API limit, a runtime lifetime rule, a race condition under load).
- **Hard to reverse** — changing it touches multiple files or breaks external
  integrations.

Do **not** write an ADR for a bug fix, refactor, or one-line config change.
Those go in `CHANGELOG.md`.

## Template

```markdown
# NNNN — Short title in title case

- **Status:** Proposed | Accepted | Superseded by ADR-XXXX | Deprecated
- **Date:** YYYY-MM-DD
- **Deciders:** who was involved

## Context

What forces are at play? What constraints exist? What problem are we solving?
Be concrete — link to the bug, the failing log line, the API limit.

## Decision

Active voice, present tense: "We use X. We do not do Y."

## Alternatives considered

- **Option A** — why we didn't pick it
- **Option B** — why we didn't pick it

## Consequences

Both positive and negative. What does this commit us to?

## References

Links to code, bugs, external docs, related ADRs.
```

## Naming and numbering

- Files: `NNNN-short-kebab-title.md`, zero-padded to 4 digits
- Numbers are monotonic, never reused
- A superseded ADR keeps its number; the new ADR says `Supersedes ADR-XXXX`
- Add new ADRs to the index below, newest at the bottom

## Index

| # | Title | Status | Date |
|---|-------|--------|------|
*(none yet)*
````

### 4.4 — doc/specs/README.md

````text
# Feature Specs — Kanban Board

This directory is the project's lightweight Kanban board. Stories (individual
deliverables) are grouped under Epics (themes). Lane folders mirror a board:

```text
doc/specs/
  epics/          Epic documents — one per theme
  backlog/        Raw ideas, not yet groomed
  todo/           Groomed: AC written, ready to implement
  in-progress/    Actively being worked this session
  user-testing/   Implementation done, awaiting user verification
  done/           User confirmed — linked to commit or tag
```

Lane progression: `backlog → todo → in-progress → user-testing → done`.
Implementation completion moves a story to `user-testing/`; **only the user's
confirmation moves it to `done/`**.

ADRs in `doc/adr/` are not stories — they record architectural decisions.

---

## Epics vs Stories vs ADRs

| Aspect | Epic | Story | ADR |
|--------|------|-------|-----|
| **Answers** | What theme is this? | What must be built? | Why was it built this way? |
| **Tense** | Present (ongoing) | Future → past as it ships | Past, forensic |
| **Evolves?** | Yes | Yes, until Implemented | No — stable once Accepted |
| **Lives in** | `epics/` | a lane folder | `doc/adr/` |

---

## Story template

```markdown
# NNNN — Short title in title case

- **Epic:** epic-NNN (or "—" if standalone)
- **Status:** Draft | Groomed | In Progress | User Testing | Implemented | Deferred | Superseded by NNNN
- **Date:** YYYY-MM-DD
- **Owner:** who proposed it

## Context
Why does this story exist?

## User-facing behaviour
What the user sees and does.

## Acceptance criteria
- [ ] Observable, pass/fail criterion

## Functional requirements
1. Numbered, specific, testable requirement

## Out of scope
Explicit exclusions to prevent scope creep.

## Implementation notes (optional)
Pointers, not designs.

## Progress log (append while working)
- YYYY-MM-DD HH:MM — what changed, what's next.
```

**Progress log** is the budget-survival feature: update it after each
meaningful step so any model or human can resume from the file alone.

---

## Bug story — extra frontmatter

```markdown
- **Type:** bug
- **Regime:** which subsystem triggered it (e.g. `api/auth`, `ui/upload`)
- **Authoring model:** the model that produced the buggy code (e.g. `claude-sonnet-4-6`)
```

These fields let you later ask "are bugs concentrated in one subsystem?" and
"does model X produce more defects than Y?" — useful for upgrade decisions.

---

## Naming conventions

- Stories: `NNNN-kebab-title.md` (four-digit, unique across all lanes)
- Epics: `epic-NNN-kebab-title.md` (three-digit, in `epics/`)
- Never reuse a number, even if a story is deleted

---

## Board index

### Epics

| Epic | Title | Status |
|------|-------|--------|
*(none yet)*

### Stories

| Story | Title | Type | Epic | Lane |
|-------|-------|------|------|------|
*(none yet)*
````

### 4.5 — doc/KEY_BUGS.md

```markdown
# Key Bugs

A numbered, monotonic list of non-trivial bugs fixed in this project.
Each entry records the symptom, the root cause, and the fix.

Read this file first when a regression smells familiar — regressions are
often second instances of a known root cause.

Cross-reference these numbers from ADRs and CHANGELOG entries where relevant.

---

*(No entries yet. Append as bugs are resolved — never reuse a number.)*
```

### 4.6 — doc/WORKING_WITH_CLAUDE.md

```markdown
# Working with Claude — Best Practices

Practices that emerge from building iteratively with Claude Code across
multiple sessions. These apply to any non-trivial project.

---

## 1. CLAUDE.md is the memory between sessions

Claude has no persistent memory across chat sessions. **CLAUDE.md is the
primary persistence mechanism.** Keep it accurate:

- Architecture decisions and rationale
- Key bugs fixed — root cause, not just the fix
- Protocol details and interface contracts
- Environment quirks that required investigation

If a fact took effort to discover, it belongs in CLAUDE.md so it is not
re-discovered next session.

---

## 2. Update context files at the end of each significant feature

After completing a feature or fixing a non-trivial bug, say:

> "Please persist our progress in the context files."

Claude will update CLAUDE.md, CHANGELOG.md, the relevant Kanban story,
and any skill files.

---

## 3. The Kanban board is the project's intent snapshot

A fresh Claude session reads `doc/specs/README.md` to understand what is in
flight. Keep the Board index current. Move stories in the same commit as the
implementation.

---

## 4. ADRs are for the 2 AM debugger

When you fix a bug or make a non-obvious design choice, ask:
"Would someone reading this code at 2 AM understand *why* it's this way?"
If no, write an ADR.

---

## 5. The Progress log survives budget overruns

If a session ends mid-feature, the last entry in the story's Progress log
tells the next session exactly where to resume. Update it after every
meaningful step.

---

## 6. Commit convention

One commit per atomic unit: code change + lane move + CHANGELOG entry.
Use a project-name prefix on commit messages for visibility in shared repos:

    MY-PROJECT: short description of what changed

---

## 7. Model split for cost efficiency

Use the Plan subagent (Opus) for architectural decisions and multi-step
strategy. Use the main session (Sonnet) for implementation. The difference
in cost is large; the difference in quality for line-level work is small.
```

### 4.7 — .claude/skills/kanban/SKILL.md

```markdown
---
name: kanban
description: Mechanics for creating, moving, and closing stories in doc/specs/. Invoke when the user creates a new story, moves one, or needs the story template.
---

# Kanban Skill — Story Mechanics

## Lane state machine

`backlog → todo → in-progress → user-testing → done`

Skipping lanes is allowed only forward. Never go backward without an explicit
user decision. Only the user moves a story to `done/`.

## Numbering

- Four-digit, zero-padded, monotonic across **all** lanes including `done/`
- Find the next number: Glob `doc/specs/**/[0-9][0-9][0-9][0-9]-*.md` plus
  the Board index in `doc/specs/README.md`
- Never reuse a number, even if a story is deleted

## Moving a story — atomic checklist

Do all of these in one commit:

1. `git mv doc/specs/{from-lane}/NNNN-….md doc/specs/{to-lane}/NNNN-….md`
2. Update the story's `Status:` frontmatter
3. Append a Progress log entry: `YYYY-MM-DD HH:MM — moved {from} → {to}: {reason}`
4. Update the Board index table in `doc/specs/README.md` (Lane column)
5. Update the Stories table in `epics/epic-NNN-….md` if relevant

If moving to `user-testing/`, paste testing instructions (what to click,
what to look for) at the top of the Progress log.

## Adding a new story

1. Find the next unused number (Glob + Board index)
2. Choose starting lane: `backlog/` for raw ideas, `todo/` if AC is written
3. Write the file using the template in `doc/specs/README.md`
4. Add a row to the Board index
5. Add a row to the epic's Stories table if it belongs to one

## Status ↔ lane cross-reference

| Lane | Status frontmatter |
|------|--------------------|
| `backlog/` | `Draft` |
| `todo/` | `Groomed` |
| `in-progress/` | `In Progress` |
| `user-testing/` | `User Testing` |
| `done/` | `Implemented` (with link to commit/tag) |

`Deferred` and `Superseded by NNNN` are terminal — file stays where it was.

## Before starting any task

Scan `doc/specs/README.md`. If the user's request matches an existing story,
work that story rather than creating a duplicate.
```

---

## PHASE 5 — Commit the Bootstrap

Stage and commit all the files just created with this message
(substitute the project name from answer 1):

```text
{PROJECT_NAME}: initialize ClaudeContextKit context structure

- CLAUDE.md: project guide, Kanban discipline, ADR rules, model split
- doc/adr/README.md: ADR index and template
- doc/specs/README.md: Kanban board index, story template
- doc/specs/{backlog,todo,in-progress,user-testing,done}/: lane dirs
- doc/KEY_BUGS.md: bug log (empty)
- doc/WORKING_WITH_CLAUDE.md: working-with-Claude best practices
- CHANGELOG.md: changelog (empty)
- .claude/memory/project-bootstrap.md: bootstrap answers
- .claude/memory/MEMORY.md: memory index
- .claude/skills/kanban/SKILL.md: Kanban mechanics skill
```

---

## PHASE 6 — Deliver the Developer Handoff

Send the developer one final message with this structure (fill in the
project name and tag prefix from their answers):

---

**Your ClaudeContextKit environment is ready.**

Here is what was created:

| File / Folder | Purpose |
| ------------- | ------- |
| `CLAUDE.md` | My working memory — I read this at the start of every session |
| `CHANGELOG.md` | Human-readable history of what shipped and when |
| `doc/adr/` | Architecture Decision Records — the *why* behind non-obvious code |
| `doc/specs/` | Kanban board — what is being built and what done looks like |
| `doc/KEY_BUGS.md` | Numbered bug log — read this when a regression smells familiar |
| `doc/WORKING_WITH_CLAUDE.md` | Best practices guide for working with me |
| `.claude/memory/` | Cross-session facts I remember about you and this project |
| `.claude/skills/kanban/` | On-demand reference for Kanban mechanics |

**How to work in this environment:**

1. **Just talk to me normally.** When you mention a new idea, bug, or
   requirement, I will automatically create a Kanban story for it. You do not
   need to ask me to.

2. **Confirm features by saying "looks good" or "confirmed".** That is the
   signal I need to move a story to `done/` and close it out. I will never
   close my own work without your confirmation.

3. **Say "persist our progress" at the end of any significant session.**
   I will update CLAUDE.md, CHANGELOG.md, the open story, and any relevant
   files so the next session starts warm.

4. **When facing a non-trivial design decision, say "let's think through this
   properly".** I will delegate to my planning mode (stronger reasoning) and
   return a step-by-step proposal before touching any code.

5. **Tag releases by saying "tag this as release X.Y.Z".** I will create a
   `{TAG_PREFIX}X.Y.Z` tag and update CHANGELOG.md. I will not push it until
   you tell me to.

6. **When something breaks in a non-obvious way, ask me to write a bug story.**
   The story will record the symptom, root cause, and fix — so if it recurs
   in six months, we find the answer in under a minute.

What would you like to work on first?

---

<!-- END OF AGENT INSTRUCTIONS -->
