{ inputs }:
let
  username = "yosh";
in
inputs.nix-darwin.lib.darwinSystem {
  specialArgs = { inherit inputs username; };
  modules = [
    inputs.home-manager.darwinModules.home-manager
    ../../nix-darwin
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
        casks = map (name: { inherit name; greedy = true; }) (import ./brewCasks.nix);
      };

      home-manager = {
        useGlobalPkgs = true;
        backupFileExtension = "bk.nix";
        users.${username} = { pkgs, ... }: {
          imports = [
            ../../home-manager/base.nix
            ../../home-manager/programs/nushell.nix
            ../../home-manager/programs/nvim.nix
            ../../home-manager/programs/rex.nix
            ../../home-manager/programs/hammerspoon.nix
            ../../home-manager/programs/edit-in-app.nix
            ../../home-manager/programs/julia.nix
          ];

          home.packages = import ./packages.nix { inherit pkgs; };
        };
      };
    }
  ];
}
