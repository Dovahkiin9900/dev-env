{ config, lib, pkgs, repo, oh-my-tmux, version, ... }:
let
  link = config.lib.file.mkOutOfStoreSymlink;
  files = builtins.fromJSON (builtins.readFile ../configs/links.json);
  versionDir = "${repo}/configs/ubuntu-${version}";
  resolve = relative:
    if builtins.pathExists "${versionDir}/${relative}"
    then "ubuntu-${version}/${relative}"
    else relative;
in {
  home.file = lib.mapAttrs (target: relative:
    let source = resolve relative;
    in assert lib.assertMsg (builtins.pathExists "${repo}/configs/${source}")
      "Missing source for ${target}: ${source}";
    { source = link "${repo}/configs/${source}"; }
  ) files // {
    ".config/tmux/tmux.conf".source = "${oh-my-tmux}/.tmux.conf";
    ".config/dev-env/oh-my-zsh".source = "${pkgs.oh-my-zsh}/share/oh-my-zsh";
  };
}
