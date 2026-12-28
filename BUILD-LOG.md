# SHANHAI Build Log

Append a new entry for each meaningful build attempt. Do not erase failed attempts; they explain history and prevent repeated mistakes. The latest live status must always be refreshed from GitHub Actions before reporting.

## 2026-12-28 — Initial handoff snapshot

### Android — 2026.12.28.37
- Repository: https://github.com/caper62985/shanhai-build
- Commit: `fbd48ee71dae77a587011f2e34334375f5799193`
- Actions: https://github.com/caper62985/shanhai-build/actions/runs/52227988410
- Run: 71
- Snapshot status: in_progress (must refresh before relying on it)
- Change: paid rules access check now reuses the account-plan check.
- Device test: pending; the no-response issue for Rules/Presets is not yet confirmed fixed.

### macOS — Universal 2 / minimum macOS 13
- Repository: https://github.com/caper62985/shanhai-mac
- Failed Run 3: https://github.com/caper62985/shanhai-mac/actions/runs/52228844918
- Root cause: Flutter 3.50.3 rejects the unsupported `--no-codesign` option.
- Fix commit: `ba3167b942595bc3ba425765828ba90f877d2949` (removed the unsupported option).
- Follow-up run: status must be refreshed from Actions.
- Artifact/device test: pending.

### Windows — x64
- Repository: https://github.com/caper62985/shanhai-win
- Known Run 2: https://github.com/caper62985/shanhai-win/actions/runs/52228896676
- Snapshot status: not confirmed in this entry; refresh Actions.
- Artifact/device test: pending.

---

## New entry template

### YYYY-MM-DD — PLATFORM — VERSION
- Requirement:
- Source commit:
- Change commit:
- Files changed:
- Workflow / Run ID / URL:
- Job and step status:
- Failure cause and fix (if any):
- Artifact name / URL:
- Size:
- SHA-256:
- Architecture / package verification:
- Device test result:
- Next action:

## App 版本号规则（正式构建强制执行）
- Android 正式 App 版本号按对应正式 APK workflow 的运行次数递增，格式为 `MM.DD.RUN`。
- 例如 2026-12-28 的第 74 次正式 APK workflow 运行，版本号为 `12.28.74`。
- 只计算正式 App 构建 workflow 的 run number；HANDOFF/README/BUILD-LOG 等文档提交触发的 Actions 运行、桌面端 workflow 运行、测试 workflow、取消的非正式任务均不占用 Android App 版本号。
- 如某次正式 App 构建失败，该正式构建 run number 仍然消耗，不回收、不复用；下一次正式构建使用下一个 run number，确保版本唯一且可追溯。
- 开始正式构建前，先查询正式 APK workflow 的最新 run number，并按当日日期生成版本号；不得拿仓库总提交数、跨平台 Actions 次数或其他 workflow 的 run number 代替。
- 同一正式构建的 APK 文件名、应用 build-name/build-number、关于页版本和发布记录必须一致。若桌面端版本另有约定，单独记录，不擅自套用 Android 版本号。
