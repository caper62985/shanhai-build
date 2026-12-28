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
