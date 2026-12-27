---
name: verify-and-publish
description: >-
  End-to-end verification, evidence validation, Play Store internal publishing,
  PR creation, and Linear ticket update when finishing a task in Scoreboard.
---

# Verify and Publish

Complete quality gate and release workflow for finishing a Scoreboard task. Do **not** publish or update the Linear ticket until all relevant checks, emulator runs, logs, and visual evidence pass.

## 1. Static & Automated Tests

```sh
sh scripts/linter.sh
fvm flutter test
```

## 2. Emulator & Runtime Verification (Evidence Gate)

Verify on an Android emulator using `~/Library/Android/sdk`:

### 2.1 Ensure Emulator Is Running

```sh
ADB=~/Library/Android/sdk/platform-tools/adb
EMULATOR=~/Library/Android/sdk/emulator/emulator
"$ADB" devices -l
```

If no emulator is listed in `adb devices`, start one (`"$EMULATOR" -list-avds`) in the background and wait for boot:
```sh
"$EMULATOR" -avd <AVD_NAME> -no-snapshot-load >/tmp/emulator-<AVD_NAME>.log 2>&1 &
"$ADB" -s <serial> wait-for-device
```

### 2.2 Install & Exercise

```sh
fvm flutter build apk --debug
"$ADB" -s <serial> install -r build/app/outputs/flutter-apk/app-debug.apk
```

### 2.3 Validate Logs & Capture Evidence

1. Clear logcat before reproducing the flow:
   ```sh
   "$ADB" -s <serial> logcat -c
   ```
2. Launch the app (`com.darkwilly08.anotador`) and exercise the changed behavior.
3. Capture and inspect logs for crashes or unhandled exceptions:
   ```sh
   "$ADB" -s <serial> logcat -d | grep -iE "FATAL EXCEPTION|AndroidRuntime|flutter|ERROR" | tail -n 80
   ```
4. Capture visual evidence and inspect it to confirm layout/behavior:
   ```sh
   "$ADB" -s <serial> exec-out screencap -p > /tmp/verify-scoreboard.png
   ```

**Stop here if any test fails, a crash/error appears in logs, or the visual/runtime evidence does not match the acceptance criteria.**

## 3. Publish to Google Play `internal` Track

Use [deploy-internal](../deploy-internal/SKILL.md):

```sh
./.agents/skills/deploy-internal/scripts/deploy_internal.sh
```

## 4. Open Pull Request

1. Ensure all changes are committed on the feature branch (never push directly to `main`).
2. Push the branch (`git push -u origin "$BRANCH"`).
3. Check if an open PR already exists, otherwise create one:
   ```sh
   gh pr view "$BRANCH" --json url --jq .url 2>/dev/null || \
   gh pr create --title "<DAR-XX>: <short summary>" --body "Linear: <DAR-XX>" --base main
   ```

## 5. Update Linear Ticket

Use `herdr-linear` to transition the ticket to **In Review** (`a1ea385e-af84-424d-98be-9b4632fee4eb` in team `DAR`):

```sh
HERDR_LINEAR=$(ls -1d ~/.local/share/herdr-linear/app/*/herdr-linear | sort -V | tail -n 1)
"$HERDR_LINEAR" app '{"op":"find","key":"DAR-XX"}'
"$HERDR_LINEAR" app '{"op":"set-state","issue":"<issue-uuid>","state":"a1ea385e-af84-424d-98be-9b4632fee4eb"}'
```

If `set-state` fails, remind the user to update the ticket status in `herdr-app` (`⌘L` → `c`).

## 6. Final Report

Provide a concise summary containing only observed results:
- Tests & static checks passed
- Emulator / logcat / screenshot evidence verified
- Published Play Store `internal` `versionCode`
- Open Pull Request URL
- Linear ticket status update result
