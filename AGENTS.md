# AGENTS.md

Operational guide for agents working in this repository (`scoreboard` / `anotador`).

## Toolchain and FVM

- **Always** run Flutter and Dart through `fvm` (`fvm flutter ...`, `fvm dart ...`). Do not use global system `flutter` or `dart`.
- The project's Flutter version is configured for FVM (`.fvm/fvm_config.json`, or via `fvm use <version>` if migrated to `.fvmrc`).
- Main commands:
  - Install dependencies: `fvm flutter pub get`
  - Regenerate translations (`.arb`): `sh scripts/l10n_generate.sh`
  - Linter / static analysis: `sh scripts/linter.sh`
  - Automated tests: `fvm flutter test`

## Emulator Verification

- For any UI, navigation, state, or database change, running `flutter test` and `dart analyze` is **not enough**.
- You must build and run the app on a running emulator before considering the task done:
  1. List available devices/emulators: `fvm flutter devices` (or launch one with `fvm flutter emulators --launch <emulator_id>`).
  2. Run the app on the phone emulator: `fvm flutter run -d <device_id>`.
  3. Verify that the app compiles, installs, starts without console/logcat errors, and test the modified flows.

## Design and UI

- When designing or modifying the UI, consult the `flutter-design-director`, `flutter-ui-ux-m3`, and `flutter-motion-delight` skills.
