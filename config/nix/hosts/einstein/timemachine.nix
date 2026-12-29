{ lib, ... }:
let
  # Each SSD behind the NVMe Base Duo is its own independent Time Machine
  # destination (one per Mac), not a RAID pair. Partition/format them once,
  # out-of-band, with scripts/format-ssds.sh before this module's fileSystems
  # entries will mount cleanly.
  # tma/tmb match the physical slot labels (A/B) on the NVMe Base Duo -
  # confirmed by physically pulling slot A and seeing which /dev/nvmeXn1
  # disappeared, NOT just assumed from device enumeration order.
  #
  # Each name is at once the ext4 label, the mount point under /mnt, the
  # system user/group owning it and the Samba share.
  volumes = [
    "tma"
    "tmb"
  ];
  forVolumes = lib.genAttrs volumes;
in
{
  # "nofail" + a short device-timeout matters: without it, systemd treats
  # these as required for local-fs.target and drops the whole boot into
  # emergency mode whenever the label doesn't exist yet (e.g. before the
  # SSDs have been formatted) or a drive is unplugged/fails later.
  fileSystems = lib.listToAttrs (
    map (volume: {
      name = "/mnt/${volume}";
      value = {
        device = "/dev/disk/by-label/${volume}";
        fsType = "ext4";
        options = [
          "noatime"
          "nofail"
          "x-systemd.device-timeout=10"
        ];
      };
    }) volumes
  );

  users.groups = forVolumes (_: { });
  # Samba passwords are set manually after deploy with `smbpasswd -a <volume>`,
  # never stored in this repo or the Nix store.
  users.users = forVolumes (volume: {
    isSystemUser = true;
    group = volume;
  });

  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        workgroup = "WORKGROUP";
        "server string" = "einstein";
        "netbios name" = "einstein";
        security = "user";
        "map to guest" = "never";
        "server min protocol" = "SMB2";
        # Restrict to the home LAN (matches the Mac's current gateway subnet).
        "hosts allow" = "192.168.11.0/24 127.0.0.1";
        "hosts deny" = "0.0.0.0/0";
      };
    }
    // forVolumes (volume: {
      path = "/mnt/${volume}";
      "valid users" = volume;
      "force user" = volume;
      public = "no";
      writeable = "yes";
      "fruit:aapl" = "yes";
      "fruit:time machine" = "yes";
      "vfs objects" = "catia fruit streams_xattr";
    });
  };

  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };

  services.avahi = {
    enable = true;
    openFirewall = true;
    nssmdns4 = true;
    publish = {
      enable = true;
      userServices = true;
    };
    extraServiceFiles.timemachine = ''
      <?xml version="1.0" standalone='no'?>
      <!DOCTYPE service-group SYSTEM "avahi-service.dtd">
      <service-group>
        <name replace-wildcards="yes">%h</name>
        <service>
          <type>_smb._tcp</type>
          <port>445</port>
        </service>
        <service>
          <type>_device-info._tcp</type>
          <port>0</port>
          <txt-record>model=RackMac</txt-record>
        </service>
        <service>
          <type>_adisk._tcp</type>
          <port>9</port>
          <txt-record>sys=waMa=0,adVF=0x100</txt-record>
          ${lib.concatImapStringsSep "\n    " (
            i: volume: "<txt-record>dk${toString (i - 1)}=adVN=${volume},adVF=0x82</txt-record>"
          ) volumes}
        </service>
      </service-group>
    '';
  };
}
