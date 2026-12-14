#!/usr/bin/env bash
# Test suite for the modular prompt: syntax, config parsing, segments.
set -u

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TOTAL=0
FAILED=0

pass() { TOTAL=$((TOTAL + 1)); printf 'ok   %s\n' "$1"; }
fail() { TOTAL=$((TOTAL + 1)); FAILED=$((FAILED + 1)); printf 'FAIL %s\n' "$1"; }

assert_eq() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    pass "$label"
  else
    fail "$label (expected [$expected] got [$actual])"
  fi
}

assert_contains() {
  local label="$1" needle="$2" haystack="$3"
  case "$haystack" in
    *"$needle"*) pass "$label" ;;
    *) fail "$label (missing [$needle])" ;;
  esac
}

syntax_checks() {
  local file rel
  while IFS= read -r file; do
    rel="${file#"$ROOT"/}"
    if bash -n "$file" 2>/dev/null; then
      pass "bash -n ${rel}"
    else
      fail "bash -n ${rel}"
    fi
  done < <(find "$ROOT" \( -name '*.sh' -o -name '.bashrc' \) -type f | sort)
}

config_checks() {
  local file="$ROOT/config/prompt.yml"
  if [ -r "$file" ]; then
    pass "config/prompt.yml readable"
  else
    fail "config/prompt.yml readable"
    return 0
  fi

  if awk '
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*$/ { next }
    /^[[:space:]]*[a-z_]+:/ { next }
    /^[[:space:]]*-[[:space:]]/ { next }
    { exit 1 }
  ' "$file"; then
    pass "config/prompt.yml line structure"
  else
    fail "config/prompt.yml line structure"
  fi

  if grep -q '^segments:' "$file"; then
    pass "segments block present"
  else
    fail "segments block present"
  fi

  if grep -q '^colors:' "$file"; then
    pass "colors block present"
  else
    fail "colors block present"
  fi
}

config_load_checks() {
  # shellcheck source=/dev/null
  . "$ROOT/prompt.sh"
  load_prompt_config "$ROOT/config/prompt.yml"

  assert_eq "separator loaded" " " "$PROMPT_SEPARATOR"
  assert_eq "prompt symbol loaded" "$" "$PROMPT_SYMBOL"
  assert_eq "segment count" "3" "${#PROMPT_SEGMENTS[@]}"
  assert_eq "first segment" "exit" "${PROMPT_SEGMENTS[0]}"
  assert_eq "second segment" "git" "${PROMPT_SEGMENTS[1]}"
  assert_eq "third segment" "cwd" "${PROMPT_SEGMENTS[2]}"
  assert_eq "exit_ok colour" "32" "${PROMPT_COLORS[exit_ok]}"
  assert_eq "git_dirty colour" "33" "${PROMPT_COLORS[git_dirty]}"
  assert_eq "cwd colour" "34" "${PROMPT_COLORS[cwd]}"
  assert_eq "stash toggle" "1" "$GIT_SHOW_STASH"
}

segment_checks() {
  # shellcheck source=/dev/null
  . "$ROOT/prompt.sh"

  local out
  out=$(prompt_segment_exit 0)
  assert_contains "exit segment ok" "ok" "$out"
  assert_contains "exit segment ok colour" "32" "$out"

  out=$(prompt_segment_exit 42)
  assert_contains "exit segment err" "err:42" "$out"
  assert_contains "exit segment err colour" "31" "$out"

  out=$(prompt_segment_cwd)
  assert_contains "cwd segment colour" "34" "$out"

  GIT_MAX_BRANCH=8
  assert_eq "trim long branch" "feature~" "$(_prompt_git_trim feature/long-name)"
  GIT_MAX_BRANCH=24
  assert_eq "keep short branch" "main" "$(_prompt_git_trim main)"
}

syntax_checks
config_checks
config_load_checks
segment_checks

printf '\n%d checks, %d failed\n' "$TOTAL" "$FAILED"
[ "$FAILED" -eq 0 ]
