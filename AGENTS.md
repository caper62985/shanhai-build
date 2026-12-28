# SHANHAI Agent Operating Rules

Before making any change:
1. Read [HANDOFF.md](HANDOFF.md) and the target platform's HANDOFF.md.
2. Refresh GitHub main HEAD, recent commits, latest Actions runs/jobs/steps/artifacts. Chat history is not authoritative.
3. Identify the exact source of truth and inspect current file contents before editing.
4. Preserve all non-negotiable requirements in HANDOFF.md, especially 0415 paid rules behavior, free-tier behavior, Tailscale, and node identity/deduplication rules.
5. Never claim a feature works merely because it compiles.

For every change:
- State the user requirement it addresses.
- Keep the diff minimal and scoped.
- Do not overwrite a newer commit; re-fetch the file and SHA before update.
- Commit meaningful changes with descriptive messages.
- Record the full commit SHA and affected paths.

For every build:
- Record platform/version/workflow/Run ID/URL/commit.
- Inspect failed job logs and identify the first causal failure.
- Verify artifacts, architecture and checksums where available.
- Distinguish queued, running, compiled, artifact-verified, and device-tested states.
- Update [BUILD-LOG.md](BUILD-LOG.md) and relevant platform HANDOFF.md before handing off.

Parallel agents:
- Do not concurrently edit the same file.
- Treat GitHub commits and workflow artifacts as the durable shared state.
- If another agent has advanced main, rebase the plan on the latest state; do not force-push or erase work.
- Never put credentials, private keys, tokens, customer data or private subscription URLs in repository docs.
