{ inputs }:
let
  username = "yosh";
in
inputs.nix-darwin.lib.darwinSystem {
  specialArgs = { inherit inputs username; };
  modules = [
    inputs.home-manager.darwinModules.home-manager
    ../../modules/darwin
    ../../modules/darwin/edit-in-app.nix
    {
      nixpkgs = {
        hostPlatform = "aarch64-darwin";
        config.allowUnfree = true;
        overlays = import ../../overlays.nix { inherit inputs; };
      };

      homebrew = {
        taps = [
          "arto-app/tap"
          "kanaemi-app/tap"
        ];
        casks = map (name: {
          inherit name;
          greedy = true;
        }) (import ./brewCasks.nix);
      };

      home-manager = {
        useGlobalPkgs = true;
        backupFileExtension = "bk.nix";
        users.${username} = { pkgs, ... }: {
          imports = [
            ../../modules/home/base.nix
            ../../modules/home/programs/nushell.nix
            ../../modules/home/programs/nvim.nix
            ../../modules/home/programs/rex.nix
            ../../modules/home/programs/hammerspoon.nix
            ../../modules/home/programs/julia.nix
          ];

          home.packages = import ./packages.nix { inherit pkgs; };
        };
      };
    }
  ];
}
