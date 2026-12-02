#!/usr/bin/env bash
# Runs the project checks in parallel and reports every failure at once.
#   scripts/check.sh [--hook] [--verbose] [all|lint|test]
# With --hook (the Stop hook of Claude Code and Codex): exits 2 on failure, which makes the agent
# get stderr back, and keeps stdout empty because Codex rejects plain text there. Skips when the working tree has no changes or already passed in this state,
# and stops blocking after three failures in a row so an unfixable check can't loop forever.
# With --verbose (or VERBOSE=1, e.g. `just check --verbose`): also prints output of passed checks.
set -uo pipefail

hook=false
verbose=${VERBOSE:-}
group=all
for arg in "$@"; do
  case $arg in
    --hook) hook=true ;;
    --verbose) verbose=1 ;;
    all | lint | test) group=$arg ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 1
      ;;
  esac
done

cd "$(dirname "$0")/.." || exit 1

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

if $hook; then
  exec 1>&2
  git_dir=$(git rev-parse --absolute-git-dir 2>/dev/null) || exit 0
  # Hash the whole working tree (untracked files included) through a scratch index,
  # leaving the real index alone.
  cp "$git_dir/index" "$out/index" 2>/dev/null
  tree=$(GIT_INDEX_FILE="$out/index" git add -A 2>/dev/null && GIT_INDEX_FILE="$out/index" git write-tree) || exit 0
  passed_file=$git_dir/check-hook-passed
  failures_file=$git_dir/check-hook-failures
  if [ "$tree" = "$(git rev-parse -q --verify 'HEAD^{tree}')" ] || [ "$tree" = "$(cat "$passed_file" 2>/dev/null)" ]; then
    exit 0
  fi
fi

# Sync once up front: parallel `uv run` calls would otherwise race to sync the same venv.
uv sync --quiet || exit 1

names=()
pids=()
start() {
  local name=$1
  shift
  "$@" >"$out/${#names[@]}" 2>&1 &
  pids+=($!)
  names+=("$name")
}

if [ "$group" != test ]; then
  start 'ruff format' uv run --no-sync ruff format --check .
  start 'ruff check' uv run --no-sync ruff check .
  start 'mypy' uv run --no-sync mypy src tests scripts
  # shellcheck disable=SC2046
  start 'class member order' uv run --no-sync python scripts/validate_class_member_order.py \
    $(git ls-files --cached --others --exclude-standard '*.py')
fi
if [ "$group" != lint ]; then
  start 'pytest' uv run --no-sync pytest -q
fi

failed=()
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then
    echo "ok    ${names[$i]}"
    if [ -n "$verbose" ]; then
      cat "$out/$i"
      echo
    fi
  else
    failed+=("${names[$i]}")
    echo "FAIL  ${names[$i]}" >&2
    cat "$out/$i" >&2
    echo >&2
  fi
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "Checks failed: ${failed[*]}" >&2
  if $hook; then
    failures=$(($(cat "$failures_file" 2>/dev/null || echo 0) + 1))
    echo "$failures" >"$failures_file"
    if [ "$failures" -ge 3 ]; then
      rm -f "$failures_file"
      echo 'Checks failed three times in a row; not blocking any more. Report the failures to the user.' >&2
      exit 0
    fi
    exit 2
  fi
  exit 1
fi
if $hook; then
  echo "$tree" >"$passed_file"
  rm -f "$failures_file"
fi
echo "All checks passed ($group)"
