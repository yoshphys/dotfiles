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
      };
      perSystem = { ... }: { };
    };
}
