---
name: tickets
description: >-
  Look up, inspect, and implement Linear tickets for Anotador (Scoreboard)
  (team DAR) using herdr-linear. Use when working on a Linear issue dispatched
  from herdr-linear (⌘L → s), or when asked to find, list, or work on a
  Scoreboard ticket (e.g. DAR-123).
---

# Tickets: Scoreboard Linear Workflow

Workflow for finding, reading, and implementing Linear issues for **Scoreboard / Anotador** in Antigravity.

> **Dispatching a new space (Default):** When the user asks to start or work on a ticket from chat (e.g., after `/tickets`), **always dispatch it to a new `herdr-app` space** using the *Dispatching a New Space from Chat* workflow below—**unless** either:
> 1. This session was already dispatched into the ticket's worktree/branch (e.g. via `⌘L` → `s` in `herdr-app` or `space.new`), or
> 2. The user explicitly says not to create a new space (e.g., *"no hace falta otro space"*, *"hacelo acá"*).

## Linear CLI (`herdr-linear`)

`herdr-linear` is already authenticated via OAuth in the macOS Keychain. Find the installed binary with:

```sh
HERDR_LINEAR=$(ls -1d ~/.local/share/herdr-linear/app/*/herdr-linear | sort -V | tail -n 1)
```

- **Workspace:** `darkwilly08` | **Team:** `DAR`

### Common Queries

- **List my assigned issues:**
  ```sh
  "$HERDR_LINEAR" app '{"op":"list","tab":"mine"}'
  ```
- **Find an issue by identifier (e.g. `DAR-12`):**
  ```sh
  "$HERDR_LINEAR" app '{"op":"find","key":"DAR-12"}'
  ```
- **Search issues by text:**
  ```sh
  "$HERDR_LINEAR" app '{"op":"search","query":"<keywords>"}'
  ```
- **Get full issue details (description, branch, state, labels) using its `id`:**
  ```sh
  "$HERDR_LINEAR" app '{"op":"detail","issue":"<issue-uuid>"}'
  ```

## 1. Gather Issue Context

1. Check the current branch (`git branch --show-current`) and any identifier/URL in the user prompt.
2. Use `find` + `detail` via `"$HERDR_LINEAR" app` to read the full issue title, description, and acceptance criteria.
3. If the user didn't specify a ticket, list your assigned issues (`tab: "mine"`) or search and ask which one to work on.

## 2. Plan & Scope

- Inspect the relevant parts of `lib/` and `test/` before editing.
- Follow all repository guidelines in [AGENTS.md](../../../AGENTS.md):
  - Always run Flutter/Dart through `fvm` (`fvm flutter ...`, `fvm dart ...`), never global binaries.
  - If `.arb` translation files change, regenerate with `sh scripts/l10n_generate.sh`.
- For non-trivial changes, outline a brief implementation plan and confirm any ambiguous requirements with the user.

## 3. Implement

- Keep changes scoped to the ticket.
- Follow existing architecture, state management, and naming conventions.
- Do not modify unrelated files or existing comments/docstrings outside your scope.

## 4. Verify & Publish

Once implementation is complete, follow the [verify-and-publish](../verify-and-publish/SKILL.md) skill end-to-end:
- Run `sh scripts/linter.sh` and `fvm flutter test`.
- Validate runtime behavior on the Android emulator, inspect `logcat`, and capture visual evidence.
- Upload the internal build via [deploy-internal](../deploy-internal/SKILL.md) (if requested/applicable), open the GitHub PR with `gh pr create`, and move the Linear ticket to **In Review**.

## 5. Wrap Up

- Summarize the changes made (with file links), exact verification results/evidence, Play Store `versionCode` published (if applicable), PR URL, and Linear ticket status update.
- If `herdr-linear` could not update the status automatically, remind the user they can update it in `herdr-app` via `⌘L` → `c`.

## Dispatching a New Space from Chat

Whenever starting a ticket from chat (and not already inside a dispatched worktree/space for that ticket, unless the user explicitly opts out):
1. Run `check-start` (`{"op":"check-start","issue":"<id>"}`) and `start` (`{"op":"start","issue":"<id>","branch":"...","teamKey":"DAR"}`).
2. Create a git worktree from up-to-date `origin/main` and symlink gitignored credentials:
   ```sh
   WT="/Users/darkwilly08/Developer/personal/scoreboard-<DAR-XX>"
   git -C /Users/darkwilly08/Developer/personal/scoreboard fetch origin
   git -C /Users/darkwilly08/Developer/personal/scoreboard worktree add -B "<branch>" "$WT" origin/main
   ln -s /Users/darkwilly08/Developer/personal/scoreboard/account-credentials "$WT/account-credentials"
   ln -s /Users/darkwilly08/Developer/personal/scoreboard/android/key.properties "$WT/android/key.properties"
   ```
3. Launch the space with `"-i"` at the end of `--argv` and `--task "/goal /tickets <DAR-XX>"`:
   - Default (standard tickets):
     ```sh
     herdr-app do space.new --name "<DAR-XX>" --folder "$WT" --argv '["agy","--dangerously-skip-permissions","--model","gemini-4-hydrogen-medium","-i"]' --task "/goal /tickets <DAR-XX>" --focus false
     ```
   - Complex tickets (`gemini-4-hydrogen-high`):
     ```sh
     herdr-app do space.new --name "<DAR-XX>" --folder "$WT" --argv '["agy","--dangerously-skip-permissions","--model","gemini-4-hydrogen-high","-i"]' --task "/goal /tickets <DAR-XX>" --focus false
     ```
