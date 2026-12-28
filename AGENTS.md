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

## App 版本号规则（按 GitHub Actions Run number）
- Android APK 版本号直接使用 Android APK 构建 workflow 在 GitHub Actions 页面显示的 Run number，不再另设独立序号，也不人工跳号。
- 例如该 workflow 显示 Run #77，则本次 APK 版本号使用 `12.28.77`（日期按实际构建日期，末尾数字与 Run number 完全一致）。
- 每次运行都以 GitHub Actions 实际显示的 Run number 为准；失败、取消或重跑均保留各自编号，不回收、不复用。下一次构建使用 GitHub 自动分配的新 Run number。
- APK 文件名、应用 build-name/build-number、关于页版本和发布记录必须一致，并能对应到具体 Actions Run URL。
- macOS / Windows 使用各自仓库和 workflow 的 Run number 追踪，不混用 Android APK 版本号。
