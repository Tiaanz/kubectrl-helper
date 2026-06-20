#!/usr/bin/env bash
# kube-history.sh — fuzzy dropdown picker for your kubectl command history.
#
# Works in zsh and bash. Standalone: no external services required.
# Optional but recommended: fzf (https://github.com/junegunn/fzf) for the
# nice fuzzy dropdown. Without fzf it falls back to a numbered menu.
#
# Install:
#   1. Copy this file anywhere, e.g.  ~/.kube-history.sh
#   2. Add to your ~/.zshrc or ~/.bashrc:   source ~/.kube-history.sh
#   3. Open a new shell (or `source` the rc).
#
# Use:
#   - Press  Ctrl-G       -> dropdown of past kubectl commands; pick one and it
#                            lands on your prompt, editable, ready to run.
#   - Or run  kh          -> same thing, picked command placed on next prompt.
#   - Or run  kh get pods -> pre-filter the list with a query.
#
# Customize (set before sourcing, or export in your rc):
#   KH_PATTERN  Regex of commands to collect.  Default: '^[[:space:]]*(kubectl|k|helm|kubectx|kubens)[[:space:]]'
#   KH_KEY      Key binding.                    Default: '^G' (Ctrl-G)
#   KH_LIMIT    Max history entries to scan.    Default: 5000

: "${KH_PATTERN:=^[[:space:]]*(kubectl|k|helm|kubectx|kubens)[[:space:]]}"
: "${KH_KEY:=^G}"
: "${KH_LIMIT:=5000}"
# File of your hand-picked "favorite" commands, always shown (independent of history).
: "${KH_FAVORITES:=$HOME/.kube-favorites}"

# Emit your saved favorites (one command per line; blank lines and #comments skipped).
_kh_favorites() {
  [ -f "$KH_FAVORITES" ] || return 0
  grep -vE '^[[:space:]]*(#|$)' "$KH_FAVORITES"
}

# Emit the deduped, most-recent-first list of matching history commands.
_kh_history() {
  local raw
  if [ -n "$ZSH_VERSION" ]; then
    # -r reverse (newest first), -l list, -n no numbers
    raw=$(fc -rl -n 1 2>/dev/null)
  else
    # bash: strip leading "  123  " history index
    raw=$(HISTTIMEFORMAT='' history 2>/dev/null | sed 's/^[[:space:]]*[0-9]*[[:space:]]*//' | tail -r 2>/dev/null \
          || HISTTIMEFORMAT='' history | sed 's/^[[:space:]]*[0-9]*[[:space:]]*//' | tac)
  fi
  printf '%s\n' "$raw" \
    | grep -E "$KH_PATTERN" \
    | head -n "$KH_LIMIT"
}

# Favorites first (pinned with ★), then history; whole thing deduped.
_kh_list() {
  {
    _kh_favorites | sed 's/^/★ /'
    _kh_history
  } | awk '{ key=$0; sub(/^★ /, "", key); if (!seen[key]++) print }'
}

# Save a command to your favorites file.  Usage: kh-add 'kubectl get pods -A'
# With no argument, saves the most recent command from history.
kh-add() {
  local cmd="$*"
  if [ -z "$cmd" ]; then
    cmd=$(_kh_history | head -n 1)
  fi
  # Trim leading/trailing whitespace (zsh's `fc -ln` prefixes lines with a tab).
  cmd=$(printf '%s' "$cmd" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
  if [ -z "$cmd" ]; then
    printf 'kh-add: nothing to save\n' >&2
    return 1
  fi
  # Skip if it's already saved.
  if [ -f "$KH_FAVORITES" ] && grep -qxF "$cmd" "$KH_FAVORITES"; then
    printf 'Already a favorite: %s\n' "$cmd" >&2
    return 0
  fi
  # Make sure the file ends with a newline so we never glue onto the last line.
  if [ -f "$KH_FAVORITES" ] && [ -n "$(tail -c1 "$KH_FAVORITES")" ]; then
    printf '\n' >> "$KH_FAVORITES"
  fi
  printf '%s\n' "$cmd" >> "$KH_FAVORITES"
  printf 'Saved to %s:\n  %s\n' "$KH_FAVORITES" "$cmd" >&2
}

# Show the picker, echo the chosen command to stdout. $1 = optional initial query.
_kh_pick() {
  local query="$1" list choice
  list=$(_kh_list)
  [ -z "$list" ] && return 1

  if command -v fzf >/dev/null 2>&1; then
    choice=$(printf '%s\n' "$list" | fzf \
      --height=40% --reverse --border \
      --prompt='kubectl history> ' \
      --query="$query" \
      --no-sort \
      --tiebreak=index)
  else
    # Fallback: numbered menu (newest 30).
    printf '%s\n' "$list" | head -n 30 | nl -w2 -s'  ' >&2
    printf 'Pick a number (or blank to cancel): ' >&2
    local n
    read -r n
    [ -z "$n" ] && return 1
    choice=$(printf '%s\n' "$list" | sed -n "${n}p")
  fi

  [ -z "$choice" ] && return 1
  choice=${choice#★ }   # strip the favorites marker if present
  printf '%s' "$choice"
}

# --- zsh integration ----------------------------------------------------------
if [ -n "$ZSH_VERSION" ]; then
  kh() {
    local picked
    picked=$(_kh_pick "$*") || return
    print -z -- "$picked"   # place on the command line, editable
  }

  _kh_widget() {
    local picked
    picked=$(_kh_pick "$LBUFFER") || { zle reset-prompt; return; }
    LBUFFER="$picked"
    zle reset-prompt
  }
  zle -N _kh_widget
  bindkey "$KH_KEY" _kh_widget

# --- bash integration ---------------------------------------------------------
else
  kh() {
    local picked
    picked=$(_kh_pick "$*") || return
    # Put it on the readline buffer if interactive, else just print it.
    if [ -n "$PS1" ]; then
      READLINE_LINE="$picked"
      READLINE_POINT=${#READLINE_LINE}
    else
      printf '%s\n' "$picked"
    fi
  }

  _kh_bash_widget() {
    local picked
    picked=$(_kh_pick "$READLINE_LINE") || return
    READLINE_LINE="$picked"
    READLINE_POINT=${#READLINE_LINE}
  }
  # Bind the key (translate ^G -> \C-g style for bind).
  _kh_bind_key=$(printf '%s' "$KH_KEY" | sed 's/\^\(.\)/\\C-\L\1/')
  bind -x "\"${_kh_bind_key}\": _kh_bash_widget" 2>/dev/null
  unset _kh_bind_key
fi
