#!/usr/bin/env sh
set -eu

if command -v fvm >/dev/null 2>&1; then
  fvm dart analyze --no-fatal-warnings
else
  dart analyze --no-fatal-warnings
fi