{ pkgs, ... }:
{
  networking.hostName = "einstein";

  time.timeZone = "Asia/Tokyo";
  i18n.defaultLocale = "en_US.UTF-8";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  # Lets `yosh` push pre-built (unsigned) closures from the Mac via
  # `nixos-rebuild switch --target-host`, without this the target's
  # nix-daemon refuses them ("lacks a signature by a trusted key").
  nix.settings.trusted-users = [ "yosh" ];

  # SSH-key-only access. No local password is set for `yosh`, so sudo must
  # not require one; the Pi is only reachable via SSH key from the LAN.
  users.users.yosh = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOIZUpfgbEtRCmIKeTqSPT7K/6H+SW+SKVDB9ZPkOyLG nakada.yosh@gmail.com"
    ];
    # For local console recovery if the network/bridge ever breaks again
    # (as it did once already) and SSH becomes unreachable. The hash lives
    # outside the nix store (world-readable) at /etc/yosh-password-hash,
    # created out-of-band, never committed to this repo.
    hashedPasswordFile = "/etc/yosh-password-hash";
  };
  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  environment.systemPackages = import ./packages.nix { inherit pkgs; };

  networking.firewall.enable = true;

  system.stateVersion = "26.05";
}
