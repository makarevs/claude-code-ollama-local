# Architecture Decision Records

This log records architecturally significant decisions for the
`claude-code-ollama-local` project, using
[Michael Nygard's lightweight template](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions)
(Status / Context / Decision / Alternatives / Consequences).

Files are numbered `NNNN-kebab-title.md`. Numbers are never reused. When a
decision supersedes an earlier one, the new ADR's status says
`Supersedes ADR-XXXX` and the old one flips to `Superseded by ADR-YYYY`.

| ADR | Title | Status |
|-----|-------|--------|
| [0001](0001-claude-code-with-local-ollama-models.md) | Running Claude Code against local Ollama models | Accepted |
| [0002](0002-project-management-hybrid-github-issues.md) | Project management: hybrid GitHub Issues + in-repo docs | Accepted |

## Related

- Detailed investigation log: [`doc/experiments/0001-ollama-claude-code-tool-calling.md`](../experiments/0001-ollama-claude-code-tool-calling.md)
- Reproduction runbook (GPU machines): [`doc/experiments/REPRODUCE.md`](../experiments/REPRODUCE.md)
- Changelog: [`CHANGELOG.md`](../../CHANGELOG.md)
