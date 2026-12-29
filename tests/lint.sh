#!/bin/sh
# Static checks: POSIX sh syntax, bash syntax for hooks, and ShellCheck warnings.
# Usage: lint.sh
set -eu

root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)

for f in "$root"/scripts/*.sh "$root"/scripts/adapters/*.sh "$root"/tests/*.sh; do
  [ -f "$f" ] || continue
  sh -n "$f"
done

for f in "$root"/hooks/*.sh; do
  [ -f "$f" ] || continue
  bash -n "$f"
done

if ! command -v shellcheck >/dev/null 2>&1; then
  echo "lint: shellcheck is required (brew install shellcheck)" >&2
  exit 1
fi

shellcheck -S warning \
  "$root"/scripts/*.sh \
  "$root"/scripts/adapters/*.sh \
  "$root"/tests/*.sh \
  "$root"/hooks/*.sh

echo "lint: ok"
