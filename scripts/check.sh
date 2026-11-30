#!/usr/bin/env bash
# Runs the project checks in parallel and reports every failure at once.
#   scripts/check.sh [--hook] [--verbose] [all|lint|test]
# With --hook: exits 2 on failure, which makes Claude Code feed stderr back to the agent.
# With --verbose (or VERBOSE=1, e.g. `make check VERBOSE=1`): also prints output of passed checks.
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

# Sync once up front: parallel `uv run` calls would otherwise race to sync the same venv.
uv sync --quiet || exit 1

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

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
  $hook && exit 2
  exit 1
fi
echo "All checks passed ($group)"
