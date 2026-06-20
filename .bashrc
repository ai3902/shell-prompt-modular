# shellcheck shell=bash
# Entry point: wire the modular prompt into an interactive bash shell.

PROMPT_ROOT="${HOME}/.config/shell-prompt"
PROMPT_CONFIG="${PROMPT_ROOT}/config/prompt.yml"
export PROMPT_ROOT PROMPT_CONFIG

if [ -r "${PROMPT_ROOT}/prompt.sh" ]; then
  # shellcheck source=/dev/null
  . "${PROMPT_ROOT}/prompt.sh"
fi

HISTCONTROL=ignoreboth
HISTSIZE=5000
HISTFILESIZE=10000
export HISTCONTROL HISTSIZE HISTFILESIZE

alias gs='git status --short'
alias gd='git diff --stat'
