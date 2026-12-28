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

## App 版本号规则（按 GitHub Actions Run number）
- Android APK 版本号直接使用 Android APK 构建 workflow 在 GitHub Actions 页面显示的 Run number，不再另设独立序号，也不人工跳号。
- 例如该 workflow 显示 Run #77，则本次 APK 版本号使用 `12.28.77`（日期按实际构建日期，末尾数字与 Run number 完全一致）。
- 每次运行都以 GitHub Actions 实际显示的 Run number 为准；失败、取消或重跑均保留各自编号，不回收、不复用。下一次构建使用 GitHub 自动分配的新 Run number。
- APK 文件名、应用 build-name/build-number、关于页版本和发布记录必须一致，并能对应到具体 Actions Run URL。
- macOS / Windows 使用各自仓库和 workflow 的 Run number 追踪，不混用 Android APK 版本号。


### 2026-12-28 — Android — 12.28.83
- Requirement: retain the current simplified node latency test; preserve the existing four country choices and add Japan home-broadband / Korea home-broadband as separate paid auto-select options.
- Source commit: `4fcd70daecd4fef47ad3452605bfb8752ff20e2a`.
- Change commits: node selector `88ff9d68f23bb844ab6eb99d27a1ccf7f7782140`; workflow/version validation `a83e55cafa7aba6b56ed86dce0c5ecc2d6b05867`.
- Files changed: `overlay/lib/views/shanhai/shanhai.dart`, `.github/workflows/shanhai-apk.yaml`.
- Workflow / Run ID / URL: [Run #83 / 52239766547](https://github.com/caper62985/shanhai-build/actions/runs/52239766547).
- Job status at entry: in progress; overlay application and version setup steps completed successfully.
- Prior failure: Run #80 built through APK generation but failed artifact verification because the ARM64 split APK versionCode was base build number +2000, while the verifier incorrectly expected the unadjusted base code.
- Version policy: app versionName is `12.28.<run_number>`; base build number is `20261228<run_number>`; ARM64 split verifier expects base +2000.
- Artifact / SHA-256 / device test: pending Run #83 completion; device test pending.
- Next action: verify Run #83 tests/build/artifact; then remove the About-page logo in the upstream AboutView overlay patch and rebuild if not already included.
