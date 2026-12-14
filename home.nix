{ username, homeDir, ... }:
{
  imports = [ ./modules/packages.nix ./modules/files.nix ];
  home = {
    inherit username;
    homeDirectory = homeDir;
    stateVersion = "26.11";
  };
  programs.home-manager.enable = true;
  fonts.fontconfig.enable = true;
}
