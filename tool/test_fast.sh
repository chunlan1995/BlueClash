#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
pubspec="$repo_root/pubspec.yaml"

restore_pubspec() {
  perl -0pi -e 's/(setup:\n\s+build_assets:) false/$1 true/' "$pubspec"
}
trap restore_pubspec EXIT INT TERM

perl -0pi -e 's/(setup:\n\s+build_assets:) true/$1 false/' "$pubspec"
cd "$repo_root"
dart run tool/test.dart "$@"
