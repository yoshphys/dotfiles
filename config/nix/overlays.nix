# The nixpkgs overlays shared by every consumer of this flake's package set
# (hosts/debby and the flake's own `packages` output), so both see the very
# same derivations.
{ inputs }: [
  # Nightly `neovim`. Comment this line out if the overlay gets problems:
  # `neovim` then falls back to the one in nixpkgs.
  inputs.neovim-overlay.overlays.default
  inputs.fenix.overlays.default # for rust
  (import ./pkgs)
]
