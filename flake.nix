{
  description = "Ubuntu development environment";

  inputs = {
    home-manager.url = "tarball+https://codeload.github.com/nix-community/home-manager/tar.gz/3be7d9ff828ecc71ea5f1228ccaa235e59c510a0";
    nixpkgs.follows = "home-manager/nixpkgs";
    oh-my-tmux = {
      url = "tarball+https://codeload.github.com/gpakosz/.tmux/tar.gz/58a3dcc0d718ec0fa1c0d5a2fddd640a1ad7a5b7";
      flake = false;
    };
  };

  outputs = { home-manager, nixpkgs, oh-my-tmux, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      env = name:
        let value = builtins.getEnv name;
        in if value == "" then throw "Missing ${name}: run ./setup.sh" else value;
      mkHome = version: home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = {
          inherit version oh-my-tmux;
          repo = env "DEV_ENV_ROOT";
          username = env "USER";
          homeDir = env "HOME";
        };
        modules = [ ./home.nix ];
      };
    in {
      homeConfigurations = builtins.listToAttrs (map (version: {
        name = "ubuntu-${version}";
        value = mkHome version;
      }) [ "22.04" "26.04" "26.10" ]);
    };
}
