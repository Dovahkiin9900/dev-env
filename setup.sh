#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: ./setup.sh [--plan | --check | --build | --switch] [--backup]' \
    'Default: install system dependencies, initialize Rime and activate the user environment.' \
    '--plan    Show the selected profile and dependencies without changing anything.' \
    '--check   Evaluate all profiles with Nix, without building or activating.' \
    '--build   Build this profile without installing system dependencies or activating.' \
    '--switch  Activate this profile only. Requires Nix and an existing Rime installation.' \
    '--backup  Let Home Manager back up conflicting files before activation.'
}

mode=install
backup=false
for arg in "$@"; do
  case "$arg" in
    --plan|--check|--build|--switch)
      if [[ $mode != install ]]; then usage >&2; exit 2; fi
      mode=${arg#--} ;;
    --backup) backup=true ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
export DEV_ENV_ROOT="$(pwd -P)"
source /etc/os-release
case "$ID:$VERSION_ID:$(uname -m)" in
  ubuntu:22.04:x86_64|ubuntu:26.04:x86_64|ubuntu:26.10:x86_64) ;;
  *) printf 'Unsupported platform: %s %s %s\n' "$ID" "$VERSION_ID" "$(uname -m)" >&2; exit 1 ;;
esac
profile="ubuntu-$VERSION_ID"
packages=(ca-certificates curl git unzip build-essential openssh-client zsh fcitx5 fcitx5-rime librime-plugin-lua)
if [[ $(systemd-detect-virt --vm 2>/dev/null || true) == vmware ]]; then
  packages+=(open-vm-tools-desktop)
fi
printf 'Profile: %s\nRepository: %s\n' "$profile" "$DEV_ENV_ROOT"
if [[ $mode == plan || $mode == install ]]; then
  printf 'APT: %s\n' "${packages[*]}"
fi
if [[ $mode == plan ]]; then
  printf 'Nix packages: modules/packages.nix\nManaged paths: configs/links.json\n'
  exit 0
fi
if (( EUID == 0 )); then printf 'Run as your normal user, not root.\n' >&2; exit 1; fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
if [[ $mode == install ]]; then
  missing=()
  for package in "${packages[@]}"; do
    if [[ $(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null || true) != installed ]]; then
      missing+=("$package")
    fi
  done
  if (( ${#missing[@]} )); then
    sudo apt-get update
    sudo apt-get install --no-remove "${missing[@]}"
  fi
fi

export PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH"
if ! command -v nix >/dev/null; then
  if [[ $mode != install || -d /nix ]]; then
    printf 'Nix unavailable. Check your installation and reopen the terminal.\n' >&2
    exit 1
  fi
  printf 'Install Nix using the official multi-user installer? [y/N] '
  read -r choice
  [[ $choice == [yY] ]] || exit 1
  curl -fsSL --proto '=https' --proto-redir '=https' https://nixos.org/nix/install -o "$tmp/install-nix"
  sh "$tmp/install-nix" --daemon
  if ! command -v nix >/dev/null; then
    printf 'Open a new terminal and run setup again to load Nix.\n' >&2
    exit 1
  fi
fi

mkdir -p "$tmp/source/configs"
cp -R flake.nix flake.lock home.nix modules "$tmp/source/"
cp configs/links.json "$tmp/source/configs/"
flake="path:$tmp/source#homeConfigurations"
nix_cmd=(nix --extra-experimental-features 'nix-command flakes')
if [[ $mode == check ]]; then
  "${nix_cmd[@]}" eval --impure --no-update-lock-file --json "$flake" \
    --apply 'profiles: builtins.mapAttrs (name: profile: profile.activationPackage.drvPath) profiles'
  exit 0
fi
"${nix_cmd[@]}" build --impure --no-update-lock-file --out-link "$tmp/result" \
  "$flake.\"$profile\".activationPackage"
if [[ $mode == build ]]; then readlink -f "$tmp/result"; exit 0; fi

rime="$HOME/.local/share/fcitx5/rime"
if [[ ! -f $rime/rime_ice.schema.yaml ]]; then
  if [[ $mode == switch || -e $rime || -L $rime ]]; then
    printf 'Expected Rime Ice in %s. Refusing to replace an existing installation.\n' "$rime" >&2
    exit 1
  fi
  git init -q "$tmp/rime"
  git -C "$tmp/rime" fetch --depth=1 https://github.com/iDvel/rime-ice.git 88bf44d41b4f33ed2578b896e9d9606b572f7592
  git -C "$tmp/rime" checkout -q --detach FETCH_HEAD
  test -f "$tmp/rime/rime_ice.schema.yaml"
  mkdir -p "${rime%/*}"
  mv -Tn "$tmp/rime" "$rime"
  test ! -d "$tmp/rime"
fi

unset HOME_MANAGER_BACKUP_EXT HOME_MANAGER_BACKUP_COMMAND HOME_MANAGER_BACKUP_OVERWRITE
tmux_main="$HOME/.config/tmux/tmux.conf"
tmux_upstream="$HOME/.local/share/tmux/oh-my-tmux/.tmux.conf"
saved_link=''
if [[ $backup == true ]]; then
  export HOME_MANAGER_BACKUP_EXT="dev-env-$(date +%Y%m%d-%H%M%S)"
  printf 'Backup suffix: .%s\n' "$HOME_MANAGER_BACKUP_EXT"
  if [[ -L $tmux_main && $tmux_main -ef $tmux_upstream ]]; then
    saved_link="$tmux_main.$HOME_MANAGER_BACKUP_EXT"
    [[ ! -e $saved_link && ! -L $saved_link ]] || exit 1
    mv -T "$tmux_main" "$saved_link"
  fi
fi
if ! "$tmp/result/activate"; then
  if [[ -n $saved_link && ! -e $tmux_main && ! -L $tmux_main ]]; then
    mv -T "$saved_link" "$tmux_main"
  fi
  exit 1
fi
if [[ ! -e $HOME/.zshrc && ! -L $HOME/.zshrc ]]; then
  cp -n configs/zsh/zshrc "$HOME/.zshrc"
elif ! grep -Fq '.config/dev-env/shell.zsh' "$HOME/.zshrc"; then
  printf 'Existing .zshrc preserved. See README.md for manual shell integration.\n'
fi
printf 'Activated. Restart Zsh and redeploy Rime in Fcitx5.\n'
