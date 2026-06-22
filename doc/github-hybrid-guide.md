# GitHub hybrid project-management guide

A hands-on runbook for driving this repo's **hybrid** model with the GitHub CLI
(`gh`). You run the commands — this teaches the workflow rather than hiding it.

**The model:**
- **GitHub Issues + a Project board** = the Kanban (what to build, status, priority).
- **In-repo docs** = the durable "why": `doc/adr/` (decisions), `doc/KEY_BUGS.md`
  (root causes), `CHANGELOG.md` (history), `doc/experiments/` (investigations).
- The two are glued by `Fixes #N`: a commit/PR closes its issue on merge.

> All commands are PowerShell-friendly. `REPO` shorthand below = `makarevs/claude-code-ollama-local`.

---

## 1. One-time setup

### 1.1 Install gh
```powershell
winget install --id GitHub.cli       # or your approved channel
# open a NEW terminal so gh is on PATH, then:
gh --version
```

### 1.2 Authenticate (this is the step only you can do)
```powershell
gh auth login
#   ? GitHub.com
#   ? HTTPS
#   ? Authenticate Git with your GitHub credentials -> Yes
#   ? Login with a web browser   (paste the one-time code)
```
You already have git creds via `manager-core`; `gh auth login` adds the **API**
token gh needs (separate from git push/pull).

**Scopes matter.** Issues need the default `repo` scope. **Project boards need
the `project` scope**, which the default login does *not* include — add it:
```powershell
gh auth refresh -s project,read:project
gh auth status        # confirm 'project' appears in Token scopes
```

### 1.3 Make the repo private
```powershell
gh repo edit makarevs/claude-code-ollama-local --visibility private --accept-visibility-change-consequences
gh repo view makarevs/claude-code-ollama-local --json visibility   # verify
```
> The `--accept-...` flag is required because going private can break forks,
> stars, and public links — gh refuses silently without it.

---

## 2. Labels (issue *type* and *priority*)

The Project board owns **Status** (To do / In progress / Done) — don't make
labels for that. Labels cover what the board's columns don't:

```powershell
# Types (the issue templates auto-apply type:bug / type:task)
gh label create "type:bug"           -c "#d73a4a" -d "Something is broken"
gh label create "type:task"          -c "#0e8a16" -d "Feature / chore / docs"
gh label create "type:investigation" -c "#5319e7" -d "Open question to research"
# Priority
gh label create "priority:high"      -c "#b60205"
gh label create "priority:med"       -c "#fbca04"
gh label create "priority:low"       -c "#c2e0c6"
# Area
gh label create "area:launcher" -c "#1d76db"
gh label create "area:scripts"  -c "#1d76db"
gh label create "area:models"   -c "#1d76db"
gh label create "area:docs"     -c "#1d76db"

gh label list
```
(Re-running `gh label create` on an existing label errors harmlessly — or use
`gh label edit`.)

---

## 3. Issue templates

Already committed under [`.github/ISSUE_TEMPLATE/`](../.github/ISSUE_TEMPLATE):
`bug_report.yml` (with `regime` + `authoring-model` fields — borrowed from
ClaudeContextKit, so you can later ask "are bugs concentrated in one subsystem,
or one authoring model?") and `task.yml`. They appear automatically when you
click **New issue** in the web UI. From the CLI you bypass them and pass fields
directly (next section).

---

## 4. Create the starter backlog

These are the real open items from our work. Run as-is to seed the board:

```powershell
gh issue create -R makarevs/claude-code-ollama-local `
  --title "Reproduce the investigation on an NVIDIA-GPU machine" `
  --label "type:investigation,priority:high,area:scripts" `
  --body "Follow doc/experiments/REPRODUCE.md on a CUDA box. Fill in the GPU column of the results tables (speed + tool-calling). If a model reaches consistently-PASS and Claude Code completes the end-to-end Read task, write a follow-up ADR that supersedes ADR-0001."

gh issue create -R makarevs/claude-code-ollama-local `
  --title "Test qwen-code / opencode as a local-model agentic harness" `
  --label "type:investigation,priority:med" `
  --body "ADR-0001 open question: does 'ollama launch qwen-code' (or opencode/cline/droid) complete the same 'read a file' task locally where Claude Code loops? Compare tool-calling reliability."

gh issue create -R makarevs/claude-code-ollama-local `
  --title "Try to fix phi4-mini argument shape via Modelfile template" `
  --label "type:investigation,area:models" `
  --body "phi4-mini returns tool_use but nests args under function_params. Can a custom Modelfile TEMPLATE or system prompt coax a flat input shape Claude Code accepts? See experiment 0001 sec 5c."

gh issue create -R makarevs/claude-code-ollama-local `
  --title "Survey other small models for structured tool calls" `
  --label "type:investigation,area:models" `
  --body "Run scripts/Test-ToolCalling.ps1 against Llama 3.x, IBM Granite, Hermes via Ollama's /v1/messages. Looking for any model that is consistently PASS."

gh issue create -R makarevs/claude-code-ollama-local `
  --title "Remove leftover test model variants" `
  --label "type:task,priority:low,area:models" `
  --body "ollama rm the experiment artifacts once no longer needed: qwen25coder-8k (superseded), and any variants not kept. Keep phi4-mini-8k / qwen25coder-1.5b-8k / qwen25coder-7b-8k if still investigating."

gh issue list -R makarevs/claude-code-ollama-local
```

---

## 5. The Project board (the actual Kanban)

```powershell
# Create a user-level board (spans all your repos, not just this one):
gh project create --owner "@me" --title "Local LLM lab"

# List your projects to get its NUMBER:
gh project list --owner "@me"
```

A new Project already has a **Status** field (To do / In progress / Done) and a
board view. Add issues to it:

```powershell
# Add a single issue by URL:
gh project item-add <NUMBER> --owner "@me" --url https://github.com/makarevs/claude-code-ollama-local/issues/1

# Add ALL open issues in this repo at once:
gh issue list -R makarevs/claude-code-ollama-local --json url -q ".[].url" |
  ForEach-Object { gh project item-add <NUMBER> --owner "@me" --url $_ }
```

Add custom fields to mirror Jira (Priority, story points, sprint):
```powershell
gh project field-create <NUMBER> --owner "@me" --name "Priority" `
  --data-type SINGLE_SELECT --single-select-options "High,Med,Low"
gh project field-create <NUMBER> --owner "@me" --name "Estimate" --data-type NUMBER
# Sprints = an ITERATION field (create in the web UI; CLI support is limited):
#   Project settings -> + New field -> Iteration
```
Then in the web board: drag cards between Status columns, group by Priority, or
switch to **Table** view for a backlog and **Roadmap** view for a timeline.
Setting Status here is the equivalent of moving a card across a Kanban lane.

---

## 6. Linking issues to code (GitHub's edge over Jira)

```powershell
# Start work on issue 3 with a branch auto-linked to it:
gh issue develop 3 --checkout

# ...commit with a closing keyword so merge auto-closes the issue:
git commit -m "Add phi4-mini template override `n`nFixes #3"
```
Closing keywords: `Fixes #N`, `Closes #N`, `Resolves #N`. On a Project, the
built-in workflow can auto-move the card to **Done** when the issue closes
(Project -> ... -> Workflows -> "Item closed").

---

## 7. Automation with GitHub Actions  (yes — what I mentioned)

**What Actions are:** YAML workflows in `.github/workflows/` that run on events
(push, PR, issue opened, schedule). They're GitHub's answer to Jira automation
rules *and* CI. For a private repo you get a monthly free-minutes allowance
(then it's paid), so keep workflows lean — but issue/Project automation barely
uses any.

**Built-in Project workflows (no YAML, do these first):** in the Project ->
`...` -> **Workflows**, enable: *Item added to project -> set Status = To do*;
*Item closed -> set Status = Done*. That covers 80% of what you'd want.

**Custom example — auto-add new issues to your board.** Save as
`.github/workflows/add-to-project.yml` (replace the URL), and add a repo secret
`ADD_TO_PROJECT_PAT` (a fine-grained PAT with Projects: read&write):

```yaml
name: Add issues to project
on:
  issues:
    types: [opened]
jobs:
  add:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/add-to-project@v1.0.2
        with:
          project-url: https://github.com/users/makarevs/projects/<NUMBER>
          github-token: ${{ secrets.ADD_TO_PROJECT_PAT }}
```
> Not committed here on purpose — it references a project number and a secret
> that don't exist yet. Enable it once your board exists. A PAT is needed
> because the default `GITHUB_TOKEN` can't write to user-level Projects.

Other natural fits for this repo (optional, later):
- **Lint PowerShell** on PR (`PSScriptAnalyzer`) so the `scripts/` stay clean.
- **Validate Modelfiles** parse, on PR.

---

## 8. Daily cheat-sheet

```powershell
gh issue list                       # my board, fast
gh issue create                     # interactive (uses the templates in web; CLI prompts)
gh issue develop <N> --checkout     # branch linked to an issue
git commit -m "... `n`nFixes #<N>"  # auto-close on merge
gh issue close <N> -c "done: <note>"
gh project item-list <NUMBER> --owner "@me"
```

Rule of thumb: **anything that will touch code becomes an issue** (so it links to
the commit); **anything that explains *why* goes in-repo** (ADR / KEY_BUGS /
CHANGELOG). Don't keep a second Kanban in folders — the board is the board.
