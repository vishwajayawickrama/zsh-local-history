# local-history.plugin.zsh
# zsh-local-history — directory-aware command history for Zsh
#
# Alt/Option + Up   → cycle backward through commands run in $PWD
# Alt/Option + Down → cycle forward (back toward most recent / original buffer)
#
# Standard ↑ / ↓ arrows are completely untouched and still browse global history.
#
# Project : https://github.com/YOUR_USERNAME/zsh-local-history
# License : MIT

# ─── Guard: load only once ────────────────────────────────────────────────────
(( ${+_LHIST_LOADED} )) && return 0
typeset -gi _LHIST_LOADED=1

# ─── Configuration ────────────────────────────────────────────────────────────
# All variables use `: ${VAR:=default}` so the user can override them in
# ~/.zshrc *before* the plugin loads via plugins=(...) or after sourcing.

# Directory where per-directory history files are stored.
: ${ZSH_LOCAL_HIST_DIR:="${HOME}/.local/share/zsh-local-history"}

# Keybinding for "go backward in directory history" (Alt/Option + Up).
# macOS Terminal.app (Option as Meta) and iTerm2 (Esc+ mode) both send this.
# Run `cat -v`, press your desired key, then override this variable in ~/.zshrc.
: ${ZSH_LOCAL_HIST_BACKWARD_KEY:="^[[1;3A"}

# Keybinding for "go forward in directory history" (Alt/Option + Down).
: ${ZSH_LOCAL_HIST_FORWARD_KEY:="^[[1;3B"}

# Hard cap on stored commands per directory. Oldest entries are pruned automatically.
: ${ZSH_LOCAL_HIST_MAX_ENTRIES:=1000}

# ─── Bootstrap ────────────────────────────────────────────────────────────────

[[ -d "${ZSH_LOCAL_HIST_DIR}" ]] || mkdir -p "${ZSH_LOCAL_HIST_DIR}"

# ─── Internal State ───────────────────────────────────────────────────────────

typeset -gi _LHIST_IDX=0             # 0 = not cycling; N = current position
typeset -ga _LHIST_MATCHES=()        # deduped, most-recent-first match list
typeset -g  _LHIST_PREFIX=""         # prefix that initiated the current cycle
typeset -g  _LHIST_ORIG_BUFFER=""    # saved buffer to restore on full forward-wind
typeset -g  _LHIST_LAST_PWD=""       # $PWD at cycle start; detects cd mid-cycle

# ─── Private Helpers ──────────────────────────────────────────────────────────

# Return the absolute path of the history file for a directory.
# The filename is the MD5 digest of the directory path, making it safe for
# directories containing spaces, unicode, or any special characters.
_lhist_file() {
    local dir="${1:-$PWD}"
    local hash
    if command -v md5sum &>/dev/null; then          # Linux / GNU coreutils
        hash=$(printf '%s' "${dir}" | md5sum | awk '{print $1}')
    elif command -v md5 &>/dev/null; then           # macOS / BSD
        hash=$(printf '%s' "${dir}" | md5)
    else
        # Fallback: sanitise path into a valid filename without hashing.
        hash=$(printf '%s' "${dir}" | tr -cs '[:alnum:]-' '_')
    fi
    printf '%s/%s' "${ZSH_LOCAL_HIST_DIR}" "${hash}"
}

# Read a history file in reverse order (newest first), deduplicating so that
# repeated commands surface only once (the most-recent occurrence wins).
# Uses only POSIX awk — works on Linux, macOS, and all BSDs.
_lhist_reverse_dedup() {
    awk '
        { lines[NR] = $0 }
        END {
            for (i = NR; i >= 1; i--)
                if (!seen[lines[i]]++) print lines[i]
        }
    ' "${1}"
}

# Append a command to a directory's history file, then prune if over the limit.
_lhist_append() {
    local dir="${1}" cmd="${2}"
    local file
    file=$(_lhist_file "${dir}")

    printf '%s\n' "${cmd}" >> "${file}" || return

    local count
    count=$(wc -l < "${file}" 2>/dev/null) || return
    if (( count > ZSH_LOCAL_HIST_MAX_ENTRIES )); then
        local tmp="${file}.tmp.$$"
        tail -n "${ZSH_LOCAL_HIST_MAX_ENTRIES}" "${file}" > "${tmp}" \
            && mv "${tmp}" "${file}"  \
            || rm -f "${tmp}"
    fi
}

# Populate _LHIST_MATCHES with deduplicated, most-recent-first entries for
# $PWD whose text starts with the given prefix (empty = match all).
_lhist_load_matches() {
    local prefix="${1}"
    local file
    file=$(_lhist_file "$PWD")
    _LHIST_MATCHES=()
    [[ -f "${file}" ]] || return

    local entry
    while IFS= read -r entry; do
        [[ -z "${entry}" ]] && continue
        if [[ -z "${prefix}" || "${entry}" == "${prefix}"* ]]; then
            _LHIST_MATCHES+=("${entry}")
        fi
    done < <(_lhist_reverse_dedup "${file}")
}

# Tear down any active cycling session without touching the ZLE buffer.
_lhist_reset() {
    _LHIST_IDX=0
    _LHIST_MATCHES=()
    _LHIST_PREFIX=""
    _LHIST_ORIG_BUFFER=""
    _LHIST_LAST_PWD=""
}

# ─── Shell Hooks ──────────────────────────────────────────────────────────────

# Called just before each interactive command executes.
# Records the command in the current directory's history file and resets
# any active cycling session (since the user has committed to a command).
_lhist_preexec() {
    local cmd="${1}"
    # Collapse embedded newlines (multi-line commands) into a single line.
    cmd="${cmd//$'\n'/ }"
    # Strip leading and trailing whitespace.
    cmd="${cmd#"${cmd%%[![:space:]]*}"}"
    cmd="${cmd%"${cmd##*[![:space:]]}"}"
    [[ -n "${cmd}" ]] && _lhist_append "$PWD" "${cmd}"
    _lhist_reset
}

# Reset the cycling session whenever the user changes directory.
_lhist_chpwd() {
    _lhist_reset
}

# ─── ZLE Widgets ─────────────────────────────────────────────────────────────

# Cycle backward (toward older) through the current directory's command history.
# If text is already on the command line, acts as a prefix search.
local-history-search-backward() {
    # If mid-cycle, verify the buffer and directory haven't changed out-of-band
    # (i.e. the user typed a character, deleted one, or ran `cd` via a hook).
    if (( _LHIST_IDX > 0 )); then
        if [[ "${BUFFER}" != "${_LHIST_MATCHES[${_LHIST_IDX}]}" ||
              "${PWD}"   != "${_LHIST_LAST_PWD}" ]]; then
            _lhist_reset
        fi
    fi

    if (( _LHIST_IDX == 0 )); then
        # ── Begin a new cycling session ───────────────────────────────────────
        _LHIST_ORIG_BUFFER="${BUFFER}"
        _LHIST_PREFIX="${BUFFER}"
        _LHIST_LAST_PWD="${PWD}"
        _lhist_load_matches "${_LHIST_PREFIX}"

        if (( ${#_LHIST_MATCHES[@]} == 0 )); then
            zle -M "local-history: no history for ${PWD}"
            return
        fi
        _LHIST_IDX=1
    else
        # ── Continue cycling backward ──────────────────────────────────────────
        if (( _LHIST_IDX < ${#_LHIST_MATCHES[@]} )); then
            (( _LHIST_IDX++ ))
        else
            zle -M "local-history: beginning of directory history"
            return
        fi
    fi

    BUFFER="${_LHIST_MATCHES[${_LHIST_IDX}]}"
    CURSOR=${#BUFFER}
}

# Cycle forward (toward more recent) through the current directory's history.
# Pressing forward past the most-recent entry restores the original buffer.
local-history-search-forward() {
    # Not cycling — nothing to do.
    (( _LHIST_IDX == 0 )) && return

    # Abort if the buffer or directory changed since we last set it.
    if [[ "${BUFFER}" != "${_LHIST_MATCHES[${_LHIST_IDX}]}" ||
          "${PWD}"   != "${_LHIST_LAST_PWD}" ]]; then
        _lhist_reset
        return
    fi

    (( _LHIST_IDX-- ))

    if (( _LHIST_IDX == 0 )); then
        # Fully wound forward — restore what the user originally had typed.
        BUFFER="${_LHIST_ORIG_BUFFER}"
        CURSOR=${#BUFFER}
        _LHIST_MATCHES=()
        _LHIST_PREFIX=""
    else
        BUFFER="${_LHIST_MATCHES[${_LHIST_IDX}]}"
        CURSOR=${#BUFFER}
    fi
}

# ─── Public Utility Command ───────────────────────────────────────────────────

# `local-history [path]`
# Print stored history for a directory (default: $PWD), most-recent first,
# with line numbers. Useful for auditing or grepping past commands.
local-history() {
    local target="${1:-$PWD}"
    local file
    file=$(_lhist_file "${target}")

    if [[ ! -f "${file}" ]]; then
        print "local-history: no history recorded for: ${target}" >&2
        return 1
    fi

    local total
    total=$(wc -l < "${file}")
    printf 'local-history: %d stored command(s) for %s\n\n' "${total}" "${target}"
    _lhist_reverse_dedup "${file}" | cat -n
}

# ─── Widget & Hook Registration ───────────────────────────────────────────────

zle -N local-history-search-backward
zle -N local-history-search-forward

autoload -Uz add-zsh-hook
add-zsh-hook preexec _lhist_preexec
add-zsh-hook chpwd   _lhist_chpwd

# ─── Keybindings ─────────────────────────────────────────────────────────────

bindkey "${ZSH_LOCAL_HIST_BACKWARD_KEY}" local-history-search-backward
bindkey "${ZSH_LOCAL_HIST_FORWARD_KEY}"  local-history-search-forward

# Bind secondary escape sequences only when the defaults are in use, to avoid
# clobbering custom user configuration. Some xterm-family terminals send
# ESC + plain-arrow (^[^[[A) instead of the ANSI modifier sequence (^[[1;3A).
if [[ "${ZSH_LOCAL_HIST_BACKWARD_KEY}" == "^[[1;3A" ]]; then
    bindkey '^[^[[A' local-history-search-backward
fi
if [[ "${ZSH_LOCAL_HIST_FORWARD_KEY}" == "^[[1;3B" ]]; then
    bindkey '^[^[[B' local-history-search-forward
fi
