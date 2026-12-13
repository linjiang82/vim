alias v=nvim
alias lg=lazygit
eval "$(fnm env --use-on-cd --shell zsh)"

# Set up fzf shortcuts (Ctrl-R, Ctrl-T, Alt-C).
# Tab completion is handled exclusively by fzf-tab below.
source "$(brew --prefix fzf)/shell/key-bindings.zsh"

### Added by Zinit's installer
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
    print -P "%F{33} %F{220}Installing %F{33}ZDHARMA-CONTINUUM%F{220} Initiative Plugin Manager (%F{33}zdharma-continuum/zinit%F{220})…%f"
    command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
    command git clone https://github.com/zdharma-continuum/zinit "$HOME/.local/share/zinit/zinit.git" && \
        print -P "%F{33} %F{34}Installation successful.%f%b" || \
        print -P "%F{160} The clone has failed.%f%b"
fi

source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
autoload -Uz _zinit
(( ${+_comps} )) && _comps[zinit]=_zinit

# Load a few important annexes, without Turbo
# (this is currently required for annexes)
zinit light-mode for \
    zdharma-continuum/zinit-annex-as-monitor \
    zdharma-continuum/zinit-annex-bin-gem-node \
    zdharma-continuum/zinit-annex-patch-dl \
    zdharma-continuum/zinit-annex-rust

### End of Zinit's installer chunk

# ==============================================================================
# 1. ZINIT PLUGIN MANAGER INITIALIZATION
# ==============================================================================
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
    print -P "%F{33}▓▒░ Installing Flexible Zsh User-Interface (Zinit)...%f"
    command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
    command git clone https://github.com "$HOME/.local/share/zinit/zinit.git"
fi

# ==============================================================================
# 2. ESSENTIAL MODERN PLUGINS (Loaded via Zinit)
# ==============================================================================
# Additional completion definitions for modern CLI tools
zinit light zsh-users/zsh-completions

# Initialize Zsh completion before plugins that replace completion widgets
autoload -Uz compinit && compinit

# Let Zsh offer case-insensitive candidates (for example, doc -> Documents)
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# Interactive fuzzy tab completion menu
zinit light Aloxaf/fzf-tab

# Inline history-based autosuggestions (press Right Arrow to accept)
zinit light zsh-users/zsh-autosuggestions

# Cherry-pick the optimized Git library from Oh My Zsh without the framework bloat
zinit snippet OMZL::git.zsh
zinit snippet OMZP::git

# ==============================================================================
# 3. HISTORY AND PERFORMANCE CONFIGURATION
# ==============================================================================
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000

# History optimizations
setopt appendhistory           # Append to history file instead of overwriting
setopt sharehistory            # Share history across active terminal tabs
setopt hist_ignore_all_dups    # Remove older duplicate entries from history
setopt hist_ignore_space       # Don't record lines starting with a space

# ==============================================================================
# 4. EXTERNAL TOOLS INITIALIZATION (Rust & Modern Go-to Tools)
# ==============================================================================
eval "$(starship init zsh)"
eval "$(zoxide init zsh --cmd cd)"  # cd = smart jump, cdi = fzf picker

# ==============================================================================
# 5. MODERN ALIASES (Replacing legacy UNIX utilities)
# ==============================================================================
alias ls="eza --icons --git --color=always --group-directories-first"
alias ll="eza -lah --icons --git"
alias cat="bat --style=plain"
alias reload="source ~/.zshrc"

# Syntax highlighting must load after plugins that create or wrap ZLE widgets
zinit light zsh-users/zsh-syntax-highlighting
export PATH=$PATH:$HOME/.maestro/bin
export PATH="$HOME/.local/bin:$PATH"

export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
export PATH="$HOME/develop/flutter/bin:$PATH"

# cd fallback: if zoxide knows no match, search the disk for folders whose name
# contains the words (case-insensitive). One hit -> jump; several -> fzf picker.
function cd() {
  if (( $# > 0 )) && [[ "$1" != -* && "$1" != */* && ! -d "$1" ]] && ! zoxide query -- "$@" &>/dev/null; then
    local dir
    dir=$(fd --type d --ignore-case --max-depth 7 \
            --exclude Library --exclude node_modules --exclude .git --exclude Pods --exclude build \
            -- "${(j:.*:)@}" ~ 2>/dev/null |
          fzf --select-1 --exit-0 --height 40% --reverse --prompt 'cd> ')
    [[ -n $dir ]] && { __zoxide_z "$dir"; return; }
    echo "cd: no folder matching '$*'" >&2; return 1
  fi
  __zoxide_z "$@"
}
