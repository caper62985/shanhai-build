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

## App 版本号规则（正式构建强制执行）
- Android 正式 App 版本号按对应正式 APK workflow 的运行次数递增，格式为 `MM.DD.RUN`。
- 例如 2026-12-28 的第 74 次正式 APK workflow 运行，版本号为 `12.28.74`。
- 只计算正式 App 构建 workflow 的 run number；HANDOFF/README/BUILD-LOG 等文档提交触发的 Actions 运行、桌面端 workflow 运行、测试 workflow、取消的非正式任务均不占用 Android App 版本号。
- 如某次正式 App 构建失败，该正式构建 run number 仍然消耗，不回收、不复用；下一次正式构建使用下一个 run number，确保版本唯一且可追溯。
- 开始正式构建前，先查询正式 APK workflow 的最新 run number，并按当日日期生成版本号；不得拿仓库总提交数、跨平台 Actions 次数或其他 workflow 的 run number 代替。
- 同一正式构建的 APK 文件名、应用 build-name/build-number、关于页版本和发布记录必须一致。若桌面端版本另有约定，单独记录，不擅自套用 Android 版本号。
