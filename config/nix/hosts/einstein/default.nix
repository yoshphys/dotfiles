{ inputs }:
let
  inherit (inputs) nixos-raspberrypi;
in
nixos-raspberrypi.lib.nixosSystemFull {
  modules = [
    nixos-raspberrypi.nixosModules.raspberry-pi-5.base
    nixos-raspberrypi.nixosModules.raspberry-pi-5.display-vc4
    nixos-raspberrypi.nixosModules.raspberry-pi-5.wireless
    # Provides fileSystems."/", "/boot/firmware" and the
    # config.system.build.sdImage output, so we can flash our own
    # fully-configured image directly (no separate installer step).
    nixos-raspberrypi.nixosModules.sd-image

    ./configtxt.nix
    ./configuration.nix
    ./sd-protection.nix
    ./wifi-ap.nix
    ./timemachine.nix

    # Generational bootloader: recommended for new installs, enables
    # normal `nixos-rebuild switch` rollback behaviour on the Pi 5.
    { boot.loader.raspberry-pi.bootloader = "kernel"; }
  ];
}
