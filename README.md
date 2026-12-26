# 山海 SHANHAI — Android build

This repository contains the Shanhai Android app overlay, release patches, and GitHub Actions workflow.

The build checks out the pinned upstream FlClash source at `3bd22c49e67c1ae805a6278d102bd317435ad844` (including its pinned Concord submodule), applies the Shanhai changes, and builds an ARM64 Android APK.

## Build

Open **Actions → shanhai-apk → Run workflow**. The APK and SHA-256 build status are uploaded as workflow artifacts.

## Android feature policy

The Android build retains the upstream Tailscale implementation and packages its native dependency. Features are not removed solely to reduce APK size.

## License

This project is distributed under GNU GPL-3.0. See [LICENSE](LICENSE). The upstream project and its license notices are retained by the build process.
