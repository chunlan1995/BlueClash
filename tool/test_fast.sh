#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
pubspec="$repo_root/pubspec.yaml"

restore_pubspec() {
  perl -0pi -e 's/(setup:\n\s+build_assets:) false/$1 true/' "$pubspec"
  if [ "${NO_RUST:-0}" = "1" ]; then
    perl -0pi -e 's/(rust_api:\n\s+build_assets:) false/$1 true/' "$pubspec"
  fi
}
trap restore_pubspec EXIT INT TERM

perl -0pi -e 's/(setup:\n\s+build_assets:) true/$1 false/' "$pubspec"
if [ "${NO_RUST:-0}" = "1" ]; then
  perl -0pi -e 's/(rust_api:\n\s+build_assets:) true/$1 false/' "$pubspec"
fi
cd "$repo_root"
dart run tool/test.dart "$@"
