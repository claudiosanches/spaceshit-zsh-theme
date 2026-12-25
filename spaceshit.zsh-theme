# Spaceshit theme.
#
# @version 2.0.0
#
# A small, fast Oh My Zsh theme inspired by Spaceship. Spaceship is great, but
# it checks many runtimes and tools that this setup does not need on every
# prompt render. It keeps Spaceship's familiar colors, but only the useful
# pieces:
#
# - compact path display rooted at the current Git repository
# - Git branch and status, all from a single `git status`
# - command duration timer
#
# Everything is prepared once, before the prompt is drawn, and outside a Git
# repository no command runs at all.
#
# Requires a Powerline-compatible font for the branch and prompt symbols.

zmodload zsh/datetime

# Configuration defaults
: "${SPACESHIT_TIMER_THRESHOLD:=0}"
: "${SPACESHIT_TIMER_PRECISION:=1}"
: "${SPACESHIT_TIMER_FORMAT:=%d}"

# Colors
SPACESHIT_PATH_COLOR="${SPACESHIT_PATH_COLOR:-%{$fg_bold[cyan]%}}"
SPACESHIT_TEXT_COLOR="${SPACESHIT_TEXT_COLOR:-%{$fg_bold[white]%}}"
SPACESHIT_GIT_BRANCH_COLOR="${SPACESHIT_GIT_BRANCH_COLOR:-%{$fg_bold[magenta]%}}"
SPACESHIT_GIT_STATUS_COLOR="${SPACESHIT_GIT_STATUS_COLOR:-%{$fg_bold[red]%}}"
SPACESHIT_TIMER_COLOR="${SPACESHIT_TIMER_COLOR:-%{$fg_bold[yellow]%}}"
SPACESHIT_SUCCESS_COLOR="${SPACESHIT_SUCCESS_COLOR:-%{$fg_bold[green]%}}"
SPACESHIT_ERROR_COLOR="${SPACESHIT_ERROR_COLOR:-%{$fg_bold[red]%}}"
SPACESHIT_RESET_COLOR="${SPACESHIT_RESET_COLOR:-%{$reset_color%}}"

# What the prompt shows, prepared before each one
SPACESHIT_PATH=""
SPACESHIT_GIT=""

# What the current repository hides, from its Git settings
typeset -gA SPACESHIT_HIDDEN
SPACESHIT_HIDDEN_ROOT=""

# Timer state
SPACESHIT_LAST_DURATION=""

# Set the text of the timer
_spaceshit_format_duration() {
    local elapsed="${1:-0}"
    local -i total=$(( elapsed )) days hours mins
    local secs duration
    local format="${SPACESHIT_TIMER_FORMAT:-%d}"

    (( elapsed < 1 )) && return

    days=$(( total / 86400 ))
    hours=$(( total % 86400 / 3600 ))
    mins=$(( total % 3600 / 60 ))
    printf -v secs "%.${SPACESHIT_TIMER_PRECISION:-1}f" "$(( elapsed - total + total % 60 ))"

    # Once a larger unit is shown, keep every smaller one.
    (( days )) && duration+="${days}d "
    (( days || hours )) && duration+="${hours}h "
    (( days || hours || mins )) && duration+="${mins}m "
    duration+="${secs}s"

    SPACESHIT_LAST_DURATION=" ${SPACESHIT_TEXT_COLOR}took${SPACESHIT_RESET_COLOR} ${SPACESHIT_TIMER_COLOR}${format//\%d/${duration}}${SPACESHIT_RESET_COLOR}"
}

_spaceshit_preexec() {
    SPACESHIT_CMD_START_TIME="$EPOCHREALTIME"
    # It can change what is hidden
    [[ "$1" == *git*config* ]] && SPACESHIT_HIDDEN_ROOT=""
}

_spaceshit_timer() {
    SPACESHIT_LAST_DURATION=""

    [[ -z "$SPACESHIT_CMD_START_TIME" ]] && return

    local elapsed=$(( EPOCHREALTIME - SPACESHIT_CMD_START_TIME ))
    local threshold="${SPACESHIT_TIMER_THRESHOLD:-0}"
    local last_cmd="${history[$((HISTCMD - 1))]%% *}"

    unset SPACESHIT_CMD_START_TIME

    { (( elapsed < threshold )) || [[ "$last_cmd" == clear ]] } && return

    _spaceshit_format_duration "$elapsed"
}

# Run Git without the locks that could disturb other Git commands
_spaceshit_git() {
    GIT_OPTIONAL_LOCKS=0 command git "$@" 2>/dev/null
}

# Set $REPLY to the folder of the repository, without running Git
_spaceshit_git_root() {
    REPLY="${PWD:P}"
    until [[ -e "$REPLY/.git" ]]; do
        if [[ "$REPLY" == / ]]; then
            REPLY=""
            return 1
        fi
        REPLY="${REPLY:h}"
    done
}

# Read what Oh My Zsh lets each repository hide, only when entering it
_spaceshit_git_hidden() {
    local key value

    [[ "$1" == "$SPACESHIT_HIDDEN_ROOT" ]] && return
    SPACESHIT_HIDDEN_ROOT="$1"
    SPACESHIT_HIDDEN=()
    while read -r key value; do
        SPACESHIT_HIDDEN[${key#*.hide-}]="$value"
    done <<< "$(_spaceshit_git config --get-regexp '^oh-my-zsh\.hide-(info|status)$')"
}

# Set $REPLY to the symbols for the output of `git status --porcelain=v2`,
# where each file is a line such as "1 .M ..." or "? ..."
_spaceshit_git_symbols() {
    local text="$1" nl=$'\n'
    local ahead="${${text#*${nl}\# branch.ab +}%% *}"
    local behind="${${text#*${nl}\# branch.ab +<-> -}%%${nl}*}"

    REPLY=""
    if [[ "$text" == *"${nl}# branch.ab "* ]]; then
        (( behind )) && REPLY+="${SPACESHIT_GIT_SYMBOL_BEHIND:-⇣}"
        (( ahead )) && REPLY+="${SPACESHIT_GIT_SYMBOL_AHEAD:-⇡}"
    fi
    [[ "$text" == *"${nl}u "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_UNMERGED:-=}"
    [[ "$text" == *"${nl}# stash "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_STASHED:-\$}"
    [[ "$text" == *"${nl}"[12]" "(D?|?D)" "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_DELETED:-x}"
    [[ "$text" == *"${nl}"[12]" "(R?|?R)" "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_RENAMED:-»}"
    [[ "$text" == *"${nl}"[12]" "([MT]?|?[MT])" "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_MODIFIED:-!}"
    [[ "$text" == *"${nl}"[12]" "(A[.D]|.A)" "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_ADDED:-+}"
    [[ "$text" == *"${nl}? "* ]] && REPLY+="${SPACESHIT_GIT_SYMBOL_UNTRACKED:-?}"
}

# Set the path, rooted at the Git repository, with its branch and status
_spaceshit_location() {
    local root text branch REPLY nl=$'\n'

    SPACESHIT_PATH="%~"
    SPACESHIT_GIT=""

    if _spaceshit_git_root; then
        root="$REPLY"
    elif [[ -z "$GIT_DIR" && ! ( -f HEAD && -d objects ) ]]; then
        return
    fi

    _spaceshit_git_hidden "${root:-$PWD}"

    if [[ "${SPACESHIT_HIDDEN[status]}" != 1 ]] &&
        text="$(_spaceshit_git status --porcelain=v2 --branch --show-stash)"; then
        [[ -n "$GIT_DIR" || -z "$root" ]] && root="$(_spaceshit_git rev-parse --show-toplevel)"
        branch="${${text#*\# branch.head }%%${nl}*}"
        _spaceshit_git_symbols "$text"
    else
        # The status is hidden, or there are no files to look at, such as
        # inside .git and in a bare repository
        root="$(_spaceshit_git rev-parse --show-toplevel)"
        branch="$(_spaceshit_git symbolic-ref --short HEAD)" || branch="(detached)"
        REPLY=""
    fi

    if [[ -n "$root" ]]; then
        SPACESHIT_PATH="${root:t}${${PWD:P}#${root%/}}"
        SPACESHIT_PATH="${SPACESHIT_PATH//\%/%%}"
    fi

    if [[ "${SPACESHIT_HIDDEN[info]}" == 1 ]]; then
        branch=""
    elif [[ "$branch" == "(detached)" ]]; then
        # The tag, or the commit when it has none
        branch="$(_spaceshit_git describe --tags --exact-match HEAD)" ||
            branch="$(_spaceshit_git rev-parse --short HEAD)" || return
    fi

    # \uE0A0 is the Powerline branch icon
    [[ -n "$branch" ]] && SPACESHIT_GIT=" ${SPACESHIT_TEXT_COLOR}on${SPACESHIT_RESET_COLOR} ${SPACESHIT_GIT_BRANCH_COLOR}"$'\uE0A0'" ${branch//\%/%%}${SPACESHIT_RESET_COLOR}"
    if [[ -n "$REPLY" ]]; then
        SPACESHIT_GIT+=" ${SPACESHIT_GIT_STATUS_COLOR}[${REPLY//\%/%%}]${SPACESHIT_RESET_COLOR}"
    fi
}

_spaceshit_precmd() {
    _spaceshit_timer
    _spaceshit_location
}

# Prompt definition
PROMPT='${SPACESHIT_PATH_COLOR}${SPACESHIT_PATH}${SPACESHIT_RESET_COLOR}${SPACESHIT_GIT}${SPACESHIT_LAST_DURATION}'
PROMPT+=$'\n'
PROMPT+="%(?:${SPACESHIT_SUCCESS_COLOR}➜:${SPACESHIT_ERROR_COLOR}➜)${SPACESHIT_RESET_COLOR} "

# Hooks
autoload -U add-zsh-hook
add-zsh-hook preexec _spaceshit_preexec
add-zsh-hook precmd _spaceshit_precmd
