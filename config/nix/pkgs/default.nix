# Overlay: the packages nixpkgs does not carry, or carries too old.
# Also exposed as the flake's `overlays.default` and, per package, as
# `nix build .#<name>`.
final: _prev: {
  edit-in-app = final.callPackage ./edit-in-app { };
  editprompt = final.callPackage ./editprompt { };
  # 3.0.0 until nixpkgs ships it: see ./himalaya
  himalaya = final.callPackage ./himalaya { };
  kakehashi = final.callPackage ./kakehashi { };
}
