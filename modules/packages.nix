{ pkgs, ... }:
{
  home.packages = with pkgs; [
    git lazygit ripgrep fd
    tmux neovim tree-sitter
    zsh zoxide starship
    nodejs pnpm
    ghostty nerd-fonts.gohufont
    xclip wl-clipboard
  ];
}
