#!/usr/bin/env bash
# Modular prompt loader: reads config/prompt.yml, loads segment functions, and
# installs a PROMPT_COMMAND hook that rebuilds PS1 before each command line.
# shellcheck shell=bash

PROMPT_ROOT="${PROMPT_ROOT:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)}"
PROMPT_CONFIG="${PROMPT_CONFIG:-${PROMPT_ROOT}/config/prompt.yml}"

# shellcheck source=segments/exit.sh
. "${PROMPT_ROOT}/segments/exit.sh"
# shellcheck source=segments/git.sh
. "${PROMPT_ROOT}/segments/git.sh"

declare -A PROMPT_COLORS=()
declare -a PROMPT_SEGMENTS=()
PROMPT_SEPARATOR=" "
PROMPT_SYMBOL="$"
GIT_MAX_BRANCH=24
GIT_SHOW_STASH=1

# Read one top-level scalar value from the YAML config.
_yaml_scalar() {
  local key="$1" file="$2"
  [ -r "$file" ] || return 1
  awk -v key="$key" '
    $0 ~ "^[[:space:]]*" key ":" {
      line = $0
      sub("^[[:space:]]*" key "[[:space:]]*", "", line)
      gsub(/^"|"$/, "", line)
      print line
      exit
    }' "$file"
}

# Read a top-level YAML sequence, printing one item per line.
_yaml_list() {
  local section="$1" file="$2"
  [ -r "$file" ] || return 1
  awk -v section="$section" '
    $0 ~ "^" section ":" { inside = 1; next }
    inside && /^[^[:space:]-]/ { inside = 0 }
    inside && /^[[:space:]]*-[[:space:]]/ {
      line = $0
      sub(/^[[:space:]]*-[[:space:]]*/, "", line)
      print line
    }' "$file"
}

# Read a nested YAML map, printing key=value pairs with quotes stripped.
_yaml_map() {
  local section="$1" file="$2"
  [ -r "$file" ] || return 1
  awk -v section="$section" '
    $0 ~ "^" section ":" { inside = 1; next }
    inside && /^[^[:space:]]/ { inside = 0 }
    inside && /^[[:space:]]+[a-z_]+:/ {
      line = $0
      sub(/^[[:space:]]+/, "", line)
      key = substr(line, 1, index(line, ":") - 1)
      val = substr(line, index(line, ":") + 1)
      sub(/^[[:space:]]*/, "", val)
      gsub(/^"|"$/, "", val)
      print key "=" val
    }' "$file"
}

# Populate the colour map, segment order, and scalar settings.
load_prompt_config() {
  local file="${1:-$PROMPT_CONFIG}"
  local line key value
  PROMPT_COLORS=()
  PROMPT_SEGMENTS=()

  while IFS= read -r line; do
    [ -n "$line" ] || continue
    key="${line%%=*}"
    value="${line#*=}"
    PROMPT_COLORS["$key"]="$value"
  done < <(_yaml_map colors "$file")

  while IFS= read -r line; do
    [ -n "$line" ] && PROMPT_SEGMENTS+=("$line")
  done < <(_yaml_list segments "$file")

  value=$(_yaml_scalar separator "$file")
  [ -n "$value" ] && PROMPT_SEPARATOR="$value"
  value=$(_yaml_scalar prompt "$file")
  [ -n "$value" ] && PROMPT_SYMBOL="$value"
  value=$(_yaml_scalar max_branch_len "$file")
  [ -n "$value" ] && GIT_MAX_BRANCH="$value"
  value=$(_yaml_scalar show_stash "$file")
  [ -n "$value" ] && GIT_SHOW_STASH="$value"
  return 0
}

# Working-directory segment, coloured from the cwd key.
prompt_segment_cwd() {
  printf '\001\033[%sm\002\\w\001\033[0m\002' "${PROMPT_COLORS[cwd]:-34}"
}

# PROMPT_COMMAND hook: capture the status, run each segment, then build PS1.
_prompt_build() {
  local status=$?
  local name piece
  local out=""

  for name in "${PROMPT_SEGMENTS[@]}"; do
    if declare -F "prompt_segment_${name}" >/dev/null; then
      piece=$("prompt_segment_${name}" "$status")
      [ -n "$piece" ] && out+="${piece}${PROMPT_SEPARATOR}"
    fi
  done

  out+="$(prompt_segment_cwd)"
  PS1="${out}${PROMPT_SYMBOL} "
  return "$status"
}

load_prompt_config
PROMPT_COMMAND=_prompt_build
