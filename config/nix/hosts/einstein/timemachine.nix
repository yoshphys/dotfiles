{ ... }:
{
  # Each SSD behind the NVMe Base Duo is its own independent Time Machine
  # destination (one per Mac), not a RAID pair. Partition/format them once,
  # out-of-band, with scripts/format-ssds.sh before this module's fileSystems
  # entries will mount cleanly.
  # tma/tmb match the physical slot labels (A/B) on the NVMe Base Duo -
  # confirmed by physically pulling slot A and seeing which /dev/nvmeXn1
  # disappeared, NOT just assumed from device enumeration order.
  # "nofail" + a short device-timeout matters: without it, systemd treats
  # these as required for local-fs.target and drops the whole boot into
  # emergency mode whenever the label doesn't exist yet (e.g. before the
  # SSDs have been formatted) or a drive is unplugged/fails later.
  fileSystems."/mnt/tma" = {
    device = "/dev/disk/by-label/tma";
    fsType = "ext4";
    options = [ "noatime" "nofail" "x-systemd.device-timeout=10" ];
  };
  fileSystems."/mnt/tmb" = {
    device = "/dev/disk/by-label/tmb";
    fsType = "ext4";
    options = [ "noatime" "nofail" "x-systemd.device-timeout=10" ];
  };

  users.groups.tma = { };
  users.groups.tmb = { };
  users.users.tma = {
    isSystemUser = true;
    group = "tma";
    # Samba password is set manually after deploy with `smbpasswd -a tma`,
    # never stored in this repo or the Nix store.
  };
  users.users.tmb = {
    isSystemUser = true;
    group = "tmb";
  };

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
      tma = {
        path = "/mnt/tma";
        "valid users" = "tma";
        "force user" = "tma";
        public = "no";
        writeable = "yes";
        "fruit:aapl" = "yes";
        "fruit:time machine" = "yes";
        "vfs objects" = "catia fruit streams_xattr";
      };
      tmb = {
        path = "/mnt/tmb";
        "valid users" = "tmb";
        "force user" = "tmb";
        public = "no";
        writeable = "yes";
        "fruit:aapl" = "yes";
        "fruit:time machine" = "yes";
        "vfs objects" = "catia fruit streams_xattr";
      };
    };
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
          <txt-record>dk0=adVN=tma,adVF=0x82</txt-record>
          <txt-record>dk1=adVN=tmb,adVF=0x82</txt-record>
        </service>
      </service-group>
    '';
  };
}
