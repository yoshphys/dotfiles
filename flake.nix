{
  description = "Yosh's Nix Configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-monitored = {
      url = "github:ners/nix-monitored";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Community NixOS Raspberry Pi 5 support (einstein host). Kept on its own
    # pinned nixpkgs internally rather than `follows`-ing the top-level
    # `nixpkgs` input, since it needs specific kernel/firmware versions for
    # RPi5 hardware support.
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/main";
    flake-parts.url = "github:hercules-ci/flake-parts";
    neovim-overlay.url = "github:nix-community/neovim-nightly-overlay";
    fenix = {
      # for rust
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Use the community binary cache for einstein (nixos-raspberrypi), so the
  # Pi mostly downloads pre-built packages/kernel instead of compiling them
  # locally on deploy.
  nixConfig = {
    extra-substituters = [ "https://nixos-raspberrypi.cachix.org" ];
    extra-trusted-public-keys = [
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
    ];
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      # Only the systems `perSystem` has something to offer for; the hosts
      # below each declare their own platform.
      systems = [ "aarch64-darwin" ];
      flake = {
        overlays.default = import ./config/nix/pkgs;
        darwinConfigurations = {
          debby = import ./config/nix/hosts/debby { inherit inputs; };
        };
        nixosConfigurations = {
          einstein = import ./config/nix/hosts/einstein { inherit inputs; };
        };
      };
      # The custom packages, exactly as debby gets them: `nix build .#himalaya`.
      perSystem =
        { system, ... }:
        let
          pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = import ./config/nix/overlays.nix { inherit inputs; };
          };
        in
        {
          # `nix fmt`
          formatter = pkgs.nixfmt-tree;
          packages = {
            inherit (pkgs)
              edit-in-app
              editprompt
              himalaya
              kakehashi
              ;
          };
        };
    };
}
