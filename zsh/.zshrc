#   _______| |__  _ __ ___ 
#  |_  / __| '_ \| '__/ __|
# _ / /\__ \ | | | | | (__ 
#(_)___|___/_| |_|_|  \___|


autoload -U colors && colors

# Over ssh from Ghostty, TERM=xterm-ghostty — fall back if this host lacks the terminfo.
if [[ -n $SSH_CONNECTION ]] && ! infocmp "$TERM" >/dev/null 2>&1; then export TERM=xterm-256color; fi

# Standard terminal line editing (the conventional default: backspace deletes
# freely, arrows recall history, ^A/^E/^U/^W work). zsh only has two keymaps —
# this "emacs" one is the normal default everywhere; the other is vi. Without
# this line zsh silently picks VI keys because $EDITOR contains "vi" (vim),
# which breaks backspace. Keep it before fzf so its ^R/^T bind to this keymap.
bindkey -e

# Environment (PATH, EDITOR, toolchain homes, …) lives in ~/.zprofile so it is
# inherited by non-interactive shells too. This file is interactive-only:
# aliases, functions, prompt, completion and plugins.

# Prompt is defined at the bottom of this file: a simple native zsh prompt
# (path + arrow). starship is intentionally NOT used — it forks a subprocess
# and scans git on every render, which felt slow.

# Basic Setup
alias   v="vim"
alias   vi="vim"
alias   ls="ls -p"
alias   la="ls -a -p"
alias   clr="clear"

# Utils
alias   weather="curl -s wttr.in/Austin+TX | head -n 7 | tail -n 5"
alias   clockf="date +%r"
alias   clock="tty-clock -c -C 4 -t"
alias   grip="grip --quiet -b"
alias   youtube-dl="yt-dlp"
if [[ $OSTYPE == darwin* ]]; then
    alias   battery="pmset -g batt"
    alias   wordc="pbpaste | wc -w"
    alias   scrot='screencapture ~/Desktop/$(date "+%m.%d-%H.%M.%S").png'
    alias   discord="open -a discord"
    alias   mt="open http://monkeytype.com"
    alias   removeDock="defaults write com.apple.dock autohide-delay -float 1000; killall Dock"
    alias   fmail="open https://mail.google.com/mail/u/0/#inbox; open https://mail.google.com/mail/u/1/#inbox; open https://calendar.google.com/calendar/u/0/r"
else
    # headless Linux: no pasteboard — OSC52 sends text to the *laptop's* clipboard
    # through ssh/tmux (Ghostty supports it; tmux needs set-clipboard on, set in .tmux.conf).
    pbcopy()  { local b; b=$(base64 | tr -d '\n'); printf '\033]52;c;%s\a' "$b"; }
    alias   open="xdg-open"
fi

function mkcd() {
    if [[ -z "$1" ]]; then
        echo "No directory name provided"
        return 1
    fi
    mkdir -p "$1" && cd "$1"
}

# Python stuff
alias pip="pip3"
alias py="python3"
alias python="python3"

# History
HISTSIZE=100000
SAVEHIST=100000
HISTFILE=~/.zsh_history
setopt SHARE_HISTORY          # live-share history across open shells
setopt HIST_IGNORE_ALL_DUPS   # drop older duplicate commands
setopt HIST_IGNORE_SPACE      # leading space = don't record (handy for secrets)
setopt HIST_REDUCE_BLANKS
setopt EXTENDED_HISTORY        # record timestamps

# Navigation
setopt AUTO_CD                 # type a dir name to cd into it
setopt AUTO_PUSHD              # cd maintains a dir stack (cd -2, etc.)
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_SILENT

# Autocomplete
autoload -Uz compinit
# Only run the slow security check once a day; use the cache otherwise.
# touch the dump after a full run — compinit only rewrites it when the function
# list changed, so without this the >24h branch would run every shell forever.
if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then compinit && touch ~/.zcompdump; else compinit -C; fi
zmodload zsh/complist
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'm:{[:lower:][:upper:]}={[:upper:][:lower:]} l:|=* r:|=*'
zstyle ':completion:*' list-suffixes
zstyle ':completion:*' expand prefix suffix
_comp_options+=(globdots)

# Plugins (zsh-syntax-highlighting is sourced at the bottom of this file)
[ -f ~/.zsh_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ] && \
    source ~/.zsh_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
# Try history first, then fall back to completion. The `completion` strategy is
# cwd-aware (it asks zsh's completion system), so a suggested file arg reflects
# the *current* dir instead of a stale path from wherever the command last ran.
ZSH_AUTOSUGGEST_STRATEGY=(history completion)

# FZF + ripgrep
if type rg > /dev/null; then
    export FZF_DEFAULT_COMMAND='rg --files --hidden --glob=!.git'
fi
# colophon-night fzf with a clean bordered, top-down layout
export FZF_DEFAULT_OPTS="
  --height 55% --layout=reverse --border=rounded --margin=0,1 --info=inline
  --prompt='  ' --pointer='▶' --marker='✓'
  --color=bg+:#2a2733,bg:#1e1c22,spinner:#8b87c8,hl:#6e6a85
  --color=fg:#e8e4f4,header:#6e6a85,info:#8b87c8,pointer:#9db8dc
  --color=marker:#7fb98a,fg+:#f5f4fa,prompt:#9db8dc,hl+:#9db8dc,border:#413f54"
# Previews: bat for Ctrl-T files, eza tree for Alt-C dirs
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:300 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always --icons=auto {}'"
# fzf keybindings + completion (Ctrl-R history, Ctrl-T files, Alt-C cd)
if (( $+commands[fzf] )); then
    if fzf --zsh > /dev/null 2>&1; then
        source <(fzf --zsh)
    elif [ -f ~/.fzf.zsh ]; then
        source ~/.fzf.zsh
    fi
fi

# Modern CLI tools (only override if installed, so this stays portable)
if (( $+commands[eza] )); then
    alias ls="eza --group-directories-first --icons=auto"
    alias la="eza -a --group-directories-first --icons=auto"
    alias ll="eza -lah --group-directories-first --git --icons=auto"
    alias lt="eza --tree --level=2 --group-directories-first --icons=auto"
    alias tree="eza --tree --icons=auto"
fi
if (( $+commands[bat] )); then
    alias cat="bat --paging=never --style=numbers"
    # For a clean, decoration-free copy: use `copy <file>` (whole file), or in
    # Ghostty hold ⌥ Option while drag-selecting for a rectangular (column) copy.
    copy() { bat --style=plain --color=never "$@" | pbcopy; }
    export BAT_THEME="ansi"                              # follows the terminal ANSI palette (colophon-night)
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"   # syntax-highlighted man pages
    export MANROFFOPT="-c"                               # fix formatting gaps in man output
fi
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# yazi file manager (colophon-night flavor in ~/.config/yazi). `y` opens it and cd's the
# shell to wherever you quit with q; plain `yazi` leaves the cwd unchanged.
if (( $+commands[yazi] )); then
    y() {
        local tmp cwd
        tmp="$(mktemp -t yazi-cwd.XXXXXX)"
        yazi "$@" --cwd-file="$tmp"
        IFS= read -r -d '' cwd < "$tmp"
        [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
        rm -f -- "$tmp"
    }
fi

# Work / machine-local aliases (server shortcuts, project cd's, …). Not tracked.
[ -f ~/.server_aliases ] && source ~/.server_aliases


# ─────────────────────────────────────────────────────────────────────────
#  PROMPT — native zsh, single line: path · arrow. No git, no subprocess
#  forks — instant. (starship intentionally not used; it felt slow.)
# ─────────────────────────────────────────────────────────────────────────
autoload -Uz add-zsh-hook
zmodload zsh/datetime 2>/dev/null

# colophon-night palette (also used by the greeting banner + `new` below)
typeset -g _N_DIR='%F{#9db8dc}'  _N_OK='%F{#7fb98a}'   _N_WARN='%F{#d9a85c}'
typeset -g _N_ERR='%F{#d97066}'  _N_MUT='%F{#413f54}'  _N_FROST='%F{#8b87c8}' _R='%f'

# Time the previous command so we can show its duration when it ran long.
_PROMPT_TIMER=0
_timer_preexec() { _PROMPT_TIMER=$EPOCHREALTIME }
add-zsh-hook preexec _timer_preexec

_set_prompt() {
    local last=$?

    # right side: how long the last command took (only shown when > 3s)
    RPROMPT=""
    if (( _PROMPT_TIMER )); then
        local e=$(( EPOCHREALTIME - _PROMPT_TIMER ))
        _PROMPT_TIMER=0
        if (( e >= 3 )); then
            local out
            if (( e >= 60 )); then printf -v out '%dm%02ds' $(( e/60 )) $(( e%60 ))
            else                   printf -v out '%.1fs' $e; fi
            RPROMPT="${_N_MUT}${out}${_R}"
        fi
    fi

    # single line:  path · arrow (green ok / red after a failure)
    # %2~ = trailing 2 dirs (e.g. dc/qa-tooling), but keeps ~ when at/near home.
    local arrow; (( last == 0 )) && arrow="${_N_OK}" || arrow="${_N_ERR}"
    PROMPT="%B${_N_DIR}%2~${_R}%b ${arrow}➜${_R} "
}
add-zsh-hook precmd _set_prompt


# ─────────────────────────────────────────────────────────────────────────
#  GREETING — instant colophon-night banner, shown once per new window (login shells
#  only, so tmux splits and subshells stay quiet). No forks, no latency.
# ─────────────────────────────────────────────────────────────────────────
if [[ -o interactive && -o login ]]; then
    print -P ""
    print -P "  ${_N_DIR}%B%n%b${_R} ${_N_MUT}at${_R} ${_N_FROST}%m${_R}  ${_N_MUT}·${_R}  ${_N_OK}%D{%A %d %B}${_R}  ${_N_MUT}·${_R}  ${_N_WARN}%D{%-I:%M %p}${_R}"
    print -P "${_N_MUT}${(pl:COLUMNS::─:)}${_R}"
    print -P ""
fi


# ─────────────────────────────────────────────────────────────────────────
#  new — spin up a project in one command, with a flourish.
#    new myapp          → empty project, git initialized, first commit
#    new myapp py|js|go|rs|c  → adds a starter file + language .gitignore
# ─────────────────────────────────────────────────────────────────────────
new() {
    emulate -L zsh
    local name="$1" kind="${2:-}"
    if [[ -z $name ]]; then
        print -P "${_N_ERR}usage:${_R} new <project-name> [py|js|go|rs|c]"
        return 1
    fi
    if [[ -e $name ]]; then
        print -P "${_N_ERR}✗${_R} '$name' already exists"
        return 1
    fi
    mkdir -p "$name" && cd "$name" || return 1
    git init -q
    print "# ${name}\n" > README.md
    case "$kind" in
        py) print "__pycache__/\n.venv/\n*.pyc\n.env\n.DS_Store" > .gitignore
            print "def main():\n    print(\"hello, ${name}\")\n\n\nif __name__ == \"__main__\":\n    main()" > main.py ;;
        js) print "node_modules/\ndist/\n.env\n.DS_Store" > .gitignore
            command -v npm >/dev/null && npm init -y >/dev/null 2>&1
            print "console.log(\"hello, ${name}\");" > index.js ;;
        go) print "/bin/\n*.exe\n.env\n.DS_Store" > .gitignore
            command -v go >/dev/null && go mod init "$name" >/dev/null 2>&1
            print "package main\n\nimport \"fmt\"\n\nfunc main() {\n\tfmt.Println(\"hello, ${name}\")\n}" > main.go ;;
        rs) command -v cargo >/dev/null && cargo init -q . 2>/dev/null
            [[ -f .gitignore ]] || print "/target\n.env\n.DS_Store" > .gitignore ;;
        c)  print "*.o\na.out\n/build/\n.env\n.DS_Store" > .gitignore
            print "#include <stdio.h>\n\nint main(void) {\n\tprintf(\"hello, ${name}\\\\n\");\n\treturn 0;\n}" > main.c ;;
        *)  print ".DS_Store\n*.log\n.env" > .gitignore ;;
    esac
    git add -A && git commit -qm "init: scaffold ${name}"
    print -P "${_N_OK}✓${_R} spun up ${_N_DIR}%B${name}%b${_R}${kind:+ ${_N_MUT}(${kind})${_R}} ${_N_MUT}— git initialized, first commit done${_R}"
    [[ -n $EDITOR ]] && command -v "${EDITOR%% *}" >/dev/null && "$EDITOR" .
}


# A few more veteran shortcuts
alias g="git"
alias gs="git status -sb"
alias gl="git lg"                 # pretty graph (see ~/.gitconfig alias)
alias lg="lazygit"                # colophon-night git TUI (config in ~/.config/lazygit)
alias ..="cd .."
alias ...="cd ../.."
alias path='print -l $path'       # one PATH entry per line
alias reload="exec zsh"           # reload the shell cleanly
if [[ $OSTYPE == darwin* ]]; then alias ports="lsof -iTCP -sTCP:LISTEN -nP"; else alias ports="ss -tlnp"; fi   # what's listening

# zsh-syntax-highlighting must be sourced last so it wraps all ZLE widgets
[ -f ~/.zsh_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] && \
    source ~/.zsh_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
