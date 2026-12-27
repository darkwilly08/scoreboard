---
name: deploy-internal
description: >-
  Deploy new internal testing builds of Anotador (Scoreboard) to Google Play
  Console's internal track using Fastlane. Use when the user asks to deploy,
  publish, release, or upload a new internal version.
---

# Deploy Internal

Automates version bumping, release `.aab` build, and upload to Google Play Console's `internal` track for `com.darkwilly08.anotador`.

## Credentials & Signing

* Service account JSON: `account-credentials/play-store-service-account.json`
* Upload keystore & properties: `android/key.properties` (referencing your `.jks` / keystore file)

## Steps

1. Run a dry-run validation first to verify the build and Play Store API validation without publishing:
   ```bash
   ./.agents/skills/deploy-internal/scripts/deploy_internal.sh --dry-run
   ```
2. Run the full internal deploy (bumps `versionCode` in `pubspec.yaml`, builds the AAB, and uploads to `internal`):
   ```bash
   ./.agents/skills/deploy-internal/scripts/deploy_internal.sh
   ```

### Optional Flags

* `--no-bump`: Keep current `versionCode`.
* `--skip-build`: Skip Flutter build and upload existing `.aab` file.
* `--dry-run`: Do not modify `pubspec.yaml` and pass `--validate_only true` to `fastlane supply`.
* `--draft`: Upload with `release_status=draft` instead of `completed`.
* `--track <track>`: Override target track (defaults to `internal`).

## Verification

* Confirm `bump_versions.py` printed the expected new `versionCode`.
* Confirm AAB exists at `build/app/outputs/bundle/release/app-release.aab`.
* Confirm `fastlane supply` exits with code `0` and reports the upload to track `internal`.
