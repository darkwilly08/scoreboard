#!/usr/bin/env python3
"""Read and bump versionCode in pubspec.yaml for scoreboard (anotador)."""

import argparse
import os
import re
from pathlib import Path

ROOT = Path(os.environ["DEPLOY_ROOT"]) if os.environ.get("DEPLOY_ROOT") else Path(os.path.abspath(__file__)).parents[4]
PUBSPEC = ROOT / "pubspec.yaml"


def read_version() -> tuple[str, int, str]:
    text = PUBSPEC.read_text(encoding="utf-8")
    m = re.search(r"^version:\s*([^\s+]+)\+(\d+)\s*$", text, re.MULTILINE)
    if not m:
        raise RuntimeError(f"Could not parse version in {PUBSPEC}")
    return m.group(1), int(m.group(2)), text


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true", help="Print next version without writing")
    parser.add_argument("--no-bump", action="store_true", help="Print current version without bumping")
    args = parser.parse_args()

    v_name, v_code, text = read_version()

    if args.no_bump:
        print(f"version={v_name}+{v_code}")
        return

    new_code = v_code + 1
    if not args.dry_run:
        new_text = re.sub(
            r"^(version:\s*[^\s+]+\+)\d+(\s*)$",
            rf"\g<1>{new_code}\g<2>",
            text,
            count=1,
            flags=re.MULTILINE,
        )
        PUBSPEC.write_text(new_text, encoding="utf-8")

    print(f"version={v_name}+{new_code} (was {v_code})")


if __name__ == "__main__":
    main()
