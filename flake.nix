{
  description = "Yosh's Nix Configurarion";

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
    # brew-nix = {
    #   url = "github:BatteredBunny/brew-nix";
    #   inputs.brew-api.follows = "brew-api";
    # };
    # brew-api = {
    #   url = "github:BatteredBunny/brew-api";
    #   flake = false;
    # };
    nix-monitored.url = "github:ners/nix-monitored";
    # Community NixOS Raspberry Pi 5 support (einstein host). Kept on its own
    # pinned nixpkgs internally rather than `follows`-ing the top-level
    # `nixpkgs` input, since it needs specific kernel/firmware versions for
    # RPi5 hardware support.
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/main";
    himalaya-tui.url = "github:pimalaya/himalaya-tui"; # keeps its own pinned nixpkgs; `follows` broke onig_sys's pkg-config lookup
    flake-parts.url = "github:hercules-ci/flake-parts";
    neovim-overlay.url = "github:nix-community/neovim-nightly-overlay";
    fenix = { # for rust
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # hf-nix = {
    #   url = "github:huggingface/hf-nix";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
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

  outputs = {
    flake-parts,
    ...
  } @ inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-darwin" ];
      flake = {
        darwinConfigurations = {
          debby = import ./config/nix/hosts/debby { inherit inputs; };
        };
        nixosConfigurations = {
          einstein = import ./config/nix/hosts/einstein { inherit inputs; };
        };
      };
      perSystem = { ... }: { };
    };
}
