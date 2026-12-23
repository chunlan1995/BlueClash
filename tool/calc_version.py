#!/usr/bin/env python3
"""Calculate next BlueClash semantic version (minimum v3.0.0) and Android build code."""

from __future__ import annotations

import argparse
import os
import pathlib
import re
import subprocess
import sys

SEMVER_TAG_RE = re.compile(r'^v(\d+)\.(\d+)\.(\d+)$')
MIN_NEXT_VERSION = (3, 0, 0)


def parse_semver_tags(lines: list[str]) -> list[tuple[int, int, int]]:
    versions: list[tuple[int, int, int]] = []
    for raw in lines:
        tag = raw.strip()
        if not tag:
            continue
        if 'refs/tags/' in tag:
            tag = tag.split('refs/tags/', 1)[-1].strip()
        if tag.endswith('^{}'):
            continue
        match = SEMVER_TAG_RE.match(tag)
        if match:
            versions.append((int(match.group(1)), int(match.group(2)), int(match.group(3))))
    return versions


def compute_next_version(
    tags: list[str],
    min_version: tuple[int, int, int] = MIN_NEXT_VERSION,
) -> tuple[int, int, int]:
    parsed = parse_semver_tags(tags)
    if not parsed:
        return min_version
    highest = max(parsed)
    candidate = (highest[0], highest[1], highest[2] + 1)
    return candidate if candidate >= min_version else min_version


def compute_build_code(version: tuple[int, int, int], run_number: int) -> int:
    major, minor, patch = version
    run = max(run_number, 0)
    if major >= 3:
        if major > 13 or minor >= 100 or patch >= 1000:
            raise ValueError(f'Version out of build-code range: {version}')
        return 2030300000 + (major - 3) * 10000000 + minor * 100000 + patch * 100 + (run % 100)
    return 2030000000 + major * 100000 + minor * 1000 + patch * 10 + (run % 10)


def collect_git_tags(repo_root: pathlib.Path, include_remote: bool) -> list[str]:
    lines: list[str] = []
    local = subprocess.run(
        ['git', 'tag', '-l'],
        cwd=repo_root,
        text=True,
        capture_output=True,
        timeout=15,
        check=True,
    )
    lines.extend(local.stdout.splitlines())
    if include_remote:
        remote = subprocess.run(
            ['git', 'ls-remote', '--tags', 'origin'],
            cwd=repo_root,
            text=True,
            capture_output=True,
            timeout=15,
            check=True,
        )
        lines.extend(remote.stdout.splitlines())
    return lines


def apply_version_to_pubspec(pubspec_path: pathlib.Path, ver: str, code: int) -> None:
    text = pubspec_path.read_text(encoding='utf-8')
    updated, count = re.subn(
        r'^version:\s*\S+',
        f'version: {ver}+{code}',
        text,
        count=1,
        flags=re.MULTILINE,
    )
    if count != 1:
        raise RuntimeError(f'Expected 1 version line in {pubspec_path}, found {count}')
    pubspec_path.write_text(updated, encoding='utf-8')


def main() -> int:
    parser = argparse.ArgumentParser(description='Calculate or apply BlueClash version.')
    parser.add_argument('--local-only', action='store_true', help='Skip git ls-remote')
    parser.add_argument('--apply', action='store_true', help='Write version to pubspec.yaml')
    parser.add_argument('--ver', default='', help='Explicit version string (with --apply)')
    parser.add_argument('--code', type=int, default=0, help='Explicit build code (with --apply)')
    args = parser.parse_args()

    repo_root = pathlib.Path(__file__).resolve().parent.parent
    if args.apply and args.ver and args.code > 0:
        ver_str = args.ver.strip()
        code = args.code
    else:
        tags = collect_git_tags(repo_root, include_remote=not args.local_only)
        next_ver = compute_next_version(tags)
        ver_str = f'{next_ver[0]}.{next_ver[1]}.{next_ver[2]}'
        run_number = int(os.environ.get('GITHUB_RUN_NUMBER', '1'))
        code = compute_build_code(next_ver, run_number)

    if args.apply:
        apply_version_to_pubspec(repo_root / 'pubspec.yaml', ver_str, code)
        bridge_path = repo_root / 'lib' / 'custom' / 'blueclash_bridge.dart'
        if bridge_path.exists():
            from datetime import datetime, timezone, timedelta
            build_date = datetime.now(timezone(timedelta(hours=8))).strftime('%Y-%m-%d')
            b_text = bridge_path.read_text(encoding='utf-8')
            b_next, b_cnt = re.subn(
                r"static const String appVersion = '[^']+';",
                f"static const String appVersion = '{ver_str}';",
                b_text,
                count=1,
            )
            b_next, d_cnt = re.subn(
                r"static const String appBuildDate = '[^']+';",
                f"static const String appBuildDate = '{build_date}';",
                b_next,
                count=1,
            )
            if b_cnt == 1 or d_cnt == 1:
                bridge_path.write_text(b_next, encoding='utf-8')
        print(f'Applied version: {ver_str}+{code}')
        return 0

    github_output = os.environ.get('GITHUB_OUTPUT', '').strip()
    if github_output:
        with open(github_output, 'a', encoding='utf-8') as out:
            out.write(f'ver={ver_str}\ncode={code}\n')
    print(f'Next version: v{ver_str} (+{code})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
