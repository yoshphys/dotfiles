{ ... }:
{
  # Keep frequently-churning state off the SD card and in RAM instead, to
  # reduce write wear. The two SSDs (mounted by modules/timemachine.nix) and
  # the SD-card boot/nix-store partitions are the only persistent writes
  # that should remain.

  # journald: RAM-backed ring buffer only, nothing persisted to the SD card.
  services.journald.extraConfig = ''
    Storage=volatile
    RuntimeMaxUse=64M
  '';

  # /tmp on tmpfs instead of the SD card.
  boot.tmp.useTmpfs = true;
  boot.tmp.cleanOnBoot = true;

  # Swap to compressed RAM instead of a swap file on the SD card.
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };
  swapDevices = [ ];

  # Coredumps aren't useful on this appliance and would otherwise be written
  # to /var/lib/systemd/coredump on the SD card.
  systemd.coredump.enable = false;

  # Reduce metadata writes from access-time updates on the root filesystem.
  fileSystems."/".options = [ "noatime" ];

  # Keep the nix store tidy without needing manual intervention; this is an
  # infrequent, not continuous, write.
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
}
