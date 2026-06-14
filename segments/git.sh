#!/usr/bin/env bash
# Git segment: branch name, dirtiness marker, and stash count.
# shellcheck shell=bash

# Resolve the current branch name, or a short SHA when HEAD is detached.
_prompt_git_branch() {
  local branch
  branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git rev-parse --short HEAD 2>/dev/null) || return 1
  fi
  printf '%s' "$branch"
}

# Trim a branch name to GIT_MAX_BRANCH characters with a trailing tilde.
_prompt_git_trim() {
  local branch="$1"
  local max="${GIT_MAX_BRANCH:-24}"
  case "$max" in
    ''|*[!0-9]*) max=24 ;;
  esac
  if [ "${#branch}" -gt "$max" ]; then
    branch="${branch:0:max-1}~"
  fi
  printf '%s' "$branch"
}

# Count modified, staged, and untracked paths.
_prompt_git_dirty() {
  local count
  count=$(git status --porcelain --ignore-submodules 2>/dev/null | wc -l)
  count="${count//[[:space:]]/}"
  printf '%s' "${count:-0}"
}

# Count stash entries through the reflog of refs/stash.
_prompt_git_stash() {
  local count
  count=$(git rev-list --walk-reflogs --count refs/stash 2>/dev/null)
  printf '%s' "${count:-0}"
}

# Render the git segment; silently skipped outside a repository.
prompt_segment_git() {
  local branch dirty stash out
  branch=$(_prompt_git_branch) || return 0
  branch=$(_prompt_git_trim "$branch")
  dirty=$(_prompt_git_dirty)
  dirty="${dirty:-0}"

  if [ "$dirty" -gt 0 ]; then
    out=$(printf '\001\033[%sm\002%s*\001\033[0m\002' \
      "${PROMPT_COLORS[git_dirty]:-33}" "$branch")
  else
    out=$(printf '\001\033[%sm\002%s\001\033[0m\002' \
      "${PROMPT_COLORS[git_clean]:-36}" "$branch")
  fi

  if [ "${GIT_SHOW_STASH:-1}" = "1" ]; then
    stash=$(_prompt_git_stash)
    case "$stash" in
      ''|*[!0-9]*) stash=0 ;;
    esac
    if [ "$stash" -gt 0 ]; then
      out+="(stash:${stash})"
    fi
  fi

  printf '%s' "$out"
}
