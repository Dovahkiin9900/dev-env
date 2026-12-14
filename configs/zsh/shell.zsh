typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/.nix-profile/bin" $path)

if (( $+commands[pnpm] )) || [[ -x $HOME/.local/share/pnpm/bin/pnpm ]]; then
  export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
  path+=("$PNPM_HOME/bin" "$PNPM_HOME")
fi

if [[ -r $HOME/.config/dev-env/oh-my-zsh/oh-my-zsh.sh ]]; then
  export ZSH="$HOME/.config/dev-env/oh-my-zsh"
  ZSH_CUSTOM="$HOME/.config/dev-env/custom"
elif [[ -r $HOME/.oh-my-zsh/oh-my-zsh.sh ]]; then
  export ZSH="$HOME/.oh-my-zsh"
fi

if [[ -n ${ZSH:-} && -r $ZSH/oh-my-zsh.sh ]]; then
  ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-zsh"
  ZSH_COMPDUMP="$ZSH_CACHE_DIR/zcompdump-$ZSH_VERSION"
  mkdir -p "$ZSH_CACHE_DIR"
  zstyle ':omz:update' mode disabled
  ZSH_THEME=robbyrussell
  plugins=(git)
  source "$ZSH/oh-my-zsh.sh"
fi

if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

if [[ -r $HOME/.zshrc.local ]]; then
  source "$HOME/.zshrc.local"
fi
