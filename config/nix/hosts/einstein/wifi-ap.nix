{ pkgs, ... }:
{
  # Bridge the Pi's WiFi radio into the existing LAN, so AP clients get
  # DHCP/routing from the existing router, not from the Pi. This is a
  # transparent sub-AP, not a separate subnet.
  #
  # wlan0 is intentionally NOT listed as a bridge member here: at boot it's
  # still in managed/station mode, and the kernel refuses to enslave a WiFi
  # interface to a bridge in that mode ("Device does not allow enslaving to
  # a bridge"). Instead, hostapd's own `bridge` setting (below) adds wlan0
  # to br0 itself, after switching it to AP mode.
  #
  # NOTE: verify interface names with `ip link` after first boot - the
  # on-board ethernet may show up as `eth0` or `end0` depending on the
  # kernel/driver in use; adjust below if it differs.
  networking.useDHCP = false;
  networking.bridges."br0".interfaces = [ "eth0" ];
  networking.interfaces."br0".useDHCP = true;
  networking.interfaces."eth0".useDHCP = false;
  networking.interfaces."wlan0".useDHCP = false;

  services.hostapd = {
    enable = true;
    radios."wlan0" = {
      band = "5g"; # 5GHz for throughput; channel 36 is UNII-1, non-DFS everywhere including Japan, so no radar-detection wait on startup.
      channel = 36;
      countryCode = "JP";
      settings.bridge = "br0";
      networks."wlan0" = {
        ssid = "hertz";
        authentication = {
          # Plain WPA2-PSK (not the SHA256 AKM variant): nearly every client
          # device supports this. "wpa2-sha256" uses a less common AKM suite
          # that many phones/laptops refuse to associate with at all.
          mode = "wpa2-sha1";
          # Must exist on the target machine BEFORE deploying, created
          # out-of-band (NOT via Nix) so the passphrase never lands in the
          # world-readable /nix/store. Example:
          #   sudo install -m600 /dev/stdin /etc/hostapd-wifi-psk <<< 'your-passphrase'
          wpaPasswordFile = "/etc/hostapd-wifi-psk";
        };
      };
    };
  };

  # The Pi 5's onboard Broadcom WiFi chip occasionally crashes its firmware
  # under hostapd (brcmf_fw_crashed in dmesg); the kernel re-enumerates it
  # over SDIO and it comes back fine at the hardware level, but
  # hostapd.service does NOT restart on its own: it's BindsTo=
  # sys-subsystem-net-devices-wlan0.device, so losing that device stops it
  # as a deliberate stop (Restart=always does not apply to those), and
  # nothing re-triggers a start when the device reappears. This rule tags
  # wlan0 so systemd starts hostapd whenever the interface (re-)appears,
  # covering firmware-crash recovery, not just normal boot.
  #
  # This must NOT live in services.udev.extraRules: that text goes at the
  # top of 99-local.rules, and NixOS's scripted networking appends its own
  #   KERNEL=="wlan0", ENV{SYSTEMD_WANTS}="network-addresses-wlan0.service"
  # to the same file, a plain `=` that runs later and wipes out our `+=`.
  # A separate file named to sort after 99-local.rules runs last instead.
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/99-zz-hostapd-wlan0.rules" ''
      ACTION=="add", SUBSYSTEM=="net", KERNEL=="wlan0", TAG+="systemd", ENV{SYSTEMD_WANTS}+="hostapd.service"
    '')
  ];
}
