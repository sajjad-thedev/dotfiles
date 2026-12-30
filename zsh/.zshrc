# ------------------------------------------------------------------------------
# Environment Bootstrap & Paths
# ------------------------------------------------------------------------------

# Keep Omarchy's shared environment bootstrap in sync with ~/.bashrc.
if [[ -r /usr/share/omarchy/default/bash/env-bootstrap ]]; then
  source /usr/share/omarchy/default/bash/env-bootstrap
fi

typeset -U path fpath
path=("$HOME/.local/bin" $path)
export PATH
export EDITOR=nvim
export VISUAL=nvim

# ------------------------------------------------------------------------------
# Shell Options
# ------------------------------------------------------------------------------

setopt AUTO_CD INTERACTIVE_COMMENTS EXTENDED_GLOB NO_BEEP

# ------------------------------------------------------------------------------
# History
# ------------------------------------------------------------------------------

HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_EXPIRE_DUPS_FIRST

# ------------------------------------------------------------------------------
# FZF Configuration
# ------------------------------------------------------------------------------

export FZF_CTRL_T_COMMAND='fd --type f --hidden --follow --exclude .git'
export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:500 {}' --preview-window=right,60%,border-left"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --icons {}' --preview-window=right,60%,border-left"

# ------------------------------------------------------------------------------
# Vi Mode & Keybindings (zsh-vi-mode)
# Must be defined before plugins are loaded so zsh-vi-mode picks them up.
# ------------------------------------------------------------------------------

ZVM_CURSOR_STYLE_ENABLED=true
ZVM_VI_INSERT_ESCAPE_BINDKEY=^[

function zvm_after_init() {
  if [[ -o zle && -t 0 ]]; then
    source <(fzf --zsh)
  fi
  bindkey -M viins '^F' autosuggest-accept
  bindkey -M viins '^?' backward-delete-char
  bindkey -M viins '^H' backward-kill-word
  bindkey -M viins '\e[127;5u' backward-kill-word
  bindkey -M viins $'\e[A' history-substring-search-up
  bindkey -M viins $'\eOA' history-substring-search-up
  bindkey -M viins $'\e[B' history-substring-search-down
  bindkey -M viins $'\eOB' history-substring-search-down
  bindkey -s '^K' 'tmux-sessionizer\n'
}

# ------------------------------------------------------------------------------
# Plugin Manager (Antidote)
# ------------------------------------------------------------------------------

source "$HOME/.antidote/antidote.zsh" || return 1

typeset plugins_txt="$HOME/.zsh_plugins.txt"
typeset plugins_static="$HOME/.zsh_plugins.zsh"
if [[ ! -s "$plugins_static" || "$plugins_txt" -nt "$plugins_static" ]]; then
  typeset plugins_static_tmp="${plugins_static}.tmp.$$"
  if ! antidote bundle < "$plugins_txt" > "$plugins_static_tmp"; then
    command rm -f -- "$plugins_static_tmp"
    return 1
  fi
  command mv -f -- "$plugins_static_tmp" "$plugins_static" || return 1
fi

# ------------------------------------------------------------------------------
# Completions
# ------------------------------------------------------------------------------

# Make zsh-completions visible to compinit before fzf-tab is loaded.
typeset completion_dir="${XDG_CACHE_HOME:-$HOME/.cache}/antidote/github.com/zsh-users/zsh-completions"
if [[ ! -d "$completion_dir/src" ]]; then
  completion_dir=$(antidote path zsh-users/zsh-completions) || return 1
fi
if [[ ! -d "$completion_dir/src" ]]; then
  print -u2 "zsh-completions source directory not found: $completion_dir/src"
  return 1
fi
fpath=("$completion_dir/src" $fpath)

# Rebuild .zcompdump at most once every 24 hours.
zmodload zsh/datetime zsh/stat
autoload -Uz compinit
typeset -a zcompdump_stat
if [[ -f "$HOME/.zcompdump" ]] &&
    zstat -A zcompdump_stat +mtime -- "$HOME/.zcompdump" &&
    (( EPOCHSECONDS - zcompdump_stat[1] < 86400 )); then
  compinit -C -d "$HOME/.zcompdump" || return 1
else
  compinit -d "$HOME/.zcompdump" || return 1
  command touch -- "$HOME/.zcompdump"
fi

# ------------------------------------------------------------------------------
# Load Plugins & Prompt
# Must run after Vi mode hooks, fpath updates, and compinit.
# ------------------------------------------------------------------------------

# Render Pure on a single line instead of a separate preprompt line.
typeset -g prompt_newline=' '

source "$plugins_static" || return 1

# Pure prints a blank line before every prompt; turn that print into a no-op.
if (( $+functions[prompt_pure_preprompt_render] )); then
  functions[prompt_pure_preprompt_render]=${functions[prompt_pure_preprompt_render]/$'\n\t\tprint\n'/$'\n\t\t:\n'}
fi

# ------------------------------------------------------------------------------
# Aliases
# ------------------------------------------------------------------------------

# File listing (eza)
alias ls='eza --icons --git'
alias ll='ls -lah'
alias la='eza --all --icons --git'
alias lt='eza --tree --level=2 --icons --git'

# Tools & shortcuts
alias cat='bat --paging=never'
alias lg='lazygit'
alias v='nvim'
alias c='clear'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'

# Git
alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gp='git push'

# ------------------------------------------------------------------------------
# Functions
# ------------------------------------------------------------------------------

function tmux() {
  local exit_code
  if (( $# == 0 )) && [[ -z ${TMUX:-} ]]; then
    # Plain `tmux` prompts for a session name, defaulting to the current folder.
    local default_name="${PWD:t}"
    default_name="${default_name//[.:]/_}"
    local session_name
    read -r "session_name?Session name [${default_name}]: " || session_name=
    [[ -n $session_name ]] || session_name=$default_name
    [[ -n $session_name ]] || session_name=default
    session_name="${session_name//[.:]/_}"
    command tmux new-session -A -s "$session_name" -c "$PWD"
  else
    command tmux "$@"
  fi
  exit_code=$?
  # Reset scroll region and clear leftover artifacts if exiting tmux cleanly
  printf '\e[r\e[?1049l\e[2J\e[H'
  return $exit_code
}

mkcd() {
  if (( $# != 1 )); then
    print -u2 'usage: mkcd <dir>'
    return 2
  fi
  command mkdir -p -- "$1" && builtin cd -- "$1"
}

extract() {
  if (( $# != 1 )) || [[ ! -f "$1" ]]; then
    print -u2 'usage: extract <archive>'
    return 2
  fi

  case "$1" in
    *.tar|*.tar.*|*.tgz|*.tbz|*.tbz2|*.txz)
      command tar -xf "$1"
      ;;
    *.zip)
      command unzip "$1"
      ;;
    *.7z)
      if (( $+commands[7z] )); then
        command 7z x "$1"
      elif (( $+commands[7zz] )); then
        command 7zz x "$1"
      elif (( $+commands[bsdtar] )); then
        command bsdtar -xf "$1"
      else
        print -u2 'extract: install 7z, 7zz, or bsdtar to extract .7z archives'
        return 127
      fi
      ;;
    *.rar)
      if (( $+commands[unrar] )); then
        command unrar x "$1"
      elif (( $+commands[7z] )); then
        command 7z x "$1"
      elif (( $+commands[7zz] )); then
        command 7zz x "$1"
      elif (( $+commands[bsdtar] )); then
        command bsdtar -xf "$1"
      else
        print -u2 'extract: install unrar, 7z, 7zz, or bsdtar to extract .rar archives'
        return 127
      fi
      ;;
    *.gz)
      command gzip -dk -- "$1"
      ;;
    *)
      print -u2 "extract: unsupported archive type: $1"
      return 2
      ;;
  esac
}

fkill() {
  local pid
  pid=$(command ps -eo pid=,comm=,args= | command fzf --prompt='kill> ' | command awk '{print $1}') || return $?
  [[ -n "$pid" ]] || return 1
  command kill -TERM -- "$pid"
}

ff() {
  local file
  file=$(command fd --type f --hidden --follow --exclude .git . "${1:-.}" |
    command fzf --prompt='file> ' --preview 'bat --color=always --style=numbers --line-range=:500 {}' \
      --preview-window=right,60%,border-left) || return $?
  [[ -n "$file" ]] && command nvim -- "$file"
}

gclone() {
  if (( $# != 1 )); then
    print -u2 'usage: gclone <repo>'
    return 2
  fi
  local repo="${1%/}"
  local dir="${repo##*/}"
  dir="${dir%.git}"
  [[ -n "$dir" ]] || return 2
  command git clone -- "$1" || return $?
  builtin cd -- "$dir"
}

# ------------------------------------------------------------------------------
# Shell Integrations (Zoxide)
# ------------------------------------------------------------------------------

eval "$(zoxide init zsh)"
