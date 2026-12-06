#!/usr/bin/env bash
# Runs entrypoint.sh against sample events with a fake gh on PATH.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0

export PATH="$root/tests/bin:$PATH"
export GITHUB_REPOSITORY="owner/repo"
# shellcheck disable=SC2016
export INPUT_COMMANDS='/link [test](https://example.com/test.md)
/help Try `/link`'

# run <event> <expected exit code>
run() {
  export GITHUB_EVENT_PATH="$root/tests/events/$1.json"
  export GH_LOG="$work/gh.log" GITHUB_OUTPUT="$work/output"
  : >"$GH_LOG"
  : >"$GITHUB_OUTPUT"
  (cd "$work" && bash "$root/entrypoint.sh" >"$work/stdout" 2>&1)
  local code=$?
  if [[ "$code" != "$2" ]]; then
    fail "$1: exit code $code, expected $2"
  fi
}

fail() { echo "FAIL: $1"; failures=$((failures + 1)); }
expect_log() { grep -qxF -- "$2" "$GH_LOG" || fail "$1: gh log missing '$2'"; }
reject_log() { ! grep -qxF -- "$2" "$GH_LOG" || fail "$1: gh log has '$2'"; }
expect_out() { grep -qF -- "$2" "$work/stdout" || fail "$1: output missing '$2'"; }

run allowed 0
expect_log allowed "content=eyes"
expect_log allowed "repos/owner/repo/issues/7/comments"
expect_log allowed "body=[test](https://example.com/test.md)"
expect_log allowed "content=+1"
grep -qxF "command=/link" "$GITHUB_OUTPUT" || fail "allowed: command output not set"

run disallowed 1
expect_log disallowed "content=-1"
reject_log disallowed "repos/owner/repo/issues/7/comments"
expect_out disallowed "::error::someone (NONE) is not allowed"

run unknown 1
expect_log unknown "content=-1"
reject_log unknown "repos/owner/repo/issues/7/comments"
expect_out unknown "::error::Unknown command: /deploy"

run injection 0
[[ ! -e "$work/pwned" ]] || fail "injection: command in comment body was executed"
expect_log injection "body=[test](https://example.com/test.md)"

run injection-command 1
[[ ! -e "$work/pwned" ]] || fail "injection-command: command name was executed"

run not-command 0
[[ ! -s "$GH_LOG" ]] || fail "not-command: gh was called"

run bot 0
[[ ! -s "$GH_LOG" ]] || fail "bot: gh was called"

if ((failures > 0)); then
  echo "$failures check(s) failed"
  exit 1
fi
echo "All tests passed"
