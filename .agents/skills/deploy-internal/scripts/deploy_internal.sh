#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
export DEPLOY_ROOT="$ROOT"

if [[ -d "$HOME/.sdkman/candidates/java/17.0.21.0+9-zulu" ]]; then
  export JAVA_HOME="$HOME/.sdkman/candidates/java/17.0.21.0+9-zulu"
  export PATH="$JAVA_HOME/bin:$PATH"
fi

JSON_KEY="$ROOT/account-credentials/play-store-service-account.json"
KEY_PROPS="$ROOT/android/key.properties"
PACKAGE_NAME="com.darkwilly08.anotador"
AAB_PATH="$ROOT/build/app/outputs/bundle/release/app-release.aab"

TRACK="internal"
NO_BUMP=false
SKIP_BUILD=false
DRY_RUN=false
RELEASE_STATUS="completed"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-bump) NO_BUMP=true; shift ;;
    --skip-build) SKIP_BUILD=true; shift ;;
    --dry-run) DRY_RUN=true; shift ;;
    --draft) RELEASE_STATUS="draft"; shift ;;
    --track)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "ERROR: --track requires a track name" >&2
        exit 1
      fi
      TRACK="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ ! -f "$JSON_KEY" ]]; then
  echo "ERROR: Missing service account JSON key at $JSON_KEY" >&2
  exit 1
fi

if [[ ! -f "$KEY_PROPS" ]]; then
  echo "ERROR: Missing keystore properties at $KEY_PROPS" >&2
  exit 1
fi

echo "==> Step 1: Version management (no_bump=$NO_BUMP, dry_run=$DRY_RUN)"
BUMP_ARGS=()
if [[ "$NO_BUMP" == true ]]; then
  BUMP_ARGS+=(--no-bump)
elif [[ "$DRY_RUN" == true ]]; then
  BUMP_ARGS+=(--dry-run)
fi
python3 "$SCRIPT_DIR/bump_versions.py" "${BUMP_ARGS[@]}"

if [[ "$SKIP_BUILD" == false ]]; then
  echo "==> Step 2: Building Release AAB (fvm flutter build appbundle --release)"
  (cd "$ROOT" && fvm flutter build appbundle --release)
fi

[[ -f "$AAB_PATH" ]] || { echo "ERROR: Missing AAB at $AAB_PATH" >&2; exit 1; }

echo "==> Step 3: Uploading to Google Play track '$TRACK' ($AAB_PATH)"
SUPPLY_ARGS=(
  --json_key "$JSON_KEY"
  --package_name "$PACKAGE_NAME"
  --track "$TRACK"
  --release_status "$RELEASE_STATUS"
  --aab "$AAB_PATH"
  --skip_upload_apk true
  --skip_upload_metadata true
  --skip_upload_changelogs true
  --skip_upload_images true
  --skip_upload_screenshots true
)

if [[ "$DRY_RUN" == true ]]; then
  SUPPLY_ARGS+=(--validate_only true)
fi

fastlane supply "${SUPPLY_ARGS[@]}"

echo "==> Done! (track=$TRACK, release_status=$RELEASE_STATUS, validate_only=$DRY_RUN)"
