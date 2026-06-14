#!/usr/bin/env bash
# Exit segment: renders the status of the command that just finished.
# shellcheck shell=bash

# Format the exit status as "ok" or "err:N" using the configured colours.
prompt_segment_exit() {
  local status="${1:-0}"
  case "$status" in
    ''|*[!0-9]*) status=1 ;;
  esac

  if [ "$status" -eq 0 ]; then
    printf '\001\033[%sm\002%s\001\033[0m\002' \
      "${PROMPT_COLORS[exit_ok]:-32}" "ok"
  else
    printf '\001\033[%sm\002%s\001\033[0m\002' \
      "${PROMPT_COLORS[exit_fail]:-31}" "err:${status}"
  fi
}
