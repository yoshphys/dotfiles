{ inputs }:
let
  inherit (inputs) nix-darwin home-manager nix-monitored;

  system = "aarch64-darwin";
  username = "yosh";

  brewCasks = builtins.map (x: {name = x; greedy = true;}) (import ./brewCasks.nix);
  brewTaps = [
    "arto-app/tap"
    "kanaemi-app/tap"
  ];
  brewFormulas = [ 
  ];
in
nix-darwin.lib.darwinSystem {
  modules = [
    {
      nixpkgs.config.allowUnfree = true;
      nixpkgs.overlays = [
        inputs.neovim-overlay.overlays.default # Comment out this line if neovim-overlay gets problems.
        inputs.fenix.overlays.default
        (final: prev: {
          kakehashi = prev.callPackage ../../pkgs/kakehashi { };
          editprompt = prev.callPackage ../../pkgs/editprompt { };
          edit-in-app = prev.callPackage ../../pkgs/edit-in-app { };
          # 3.0.0 until nixpkgs ships it: see ../../pkgs/himalaya
          himalaya = prev.callPackage ../../pkgs/himalaya { };
        })
      ];
    }
    home-manager.darwinModules.home-manager
    (import ../../nix-darwin { inherit system username brewCasks brewTaps brewFormulas nix-monitored; })
    {
      home-manager.useGlobalPkgs = true;
      home-manager.backupFileExtension = "bk.nix";
      home-manager.users.${username} = { pkgs, ... }: {
        imports = [
          ../../home-manager/base.nix
          ../../home-manager/programs/nushell.nix
          ../../home-manager/programs/nvim.nix
          ../../home-manager/programs/rex.nix
          ../../home-manager/programs/hammerspoon.nix
          ../../home-manager/programs/edit-in-app.nix
          ../../home-manager/programs/julia.nix
        ];

        home.packages = (import ./packages.nix { inherit pkgs; }) ++ [
          # inputs.neovim-overlay.packages.${system}.default # Comment out this line if neovim-overlay does NOT get problems.
        ];
      };
    }
  ];
}
