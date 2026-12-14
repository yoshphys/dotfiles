#!/usr/bin/env bash
# One-time, manual setup for the two SSDs behind the Pimoroni NVMe Base Duo.
# NOT run automatically by NixOS/Nix - run this by hand, once, on the Pi
# itself, after confirming device identity, BEFORE the timemachine.nix
# fileSystems entries ("tma"/"tmb" labels) will mount anything.
#
# This is destructive. Review `lsblk` output yourself before running.
set -euo pipefail

echo "== Current block devices =="
lsblk -o NAME,SIZE,MODEL,SERIAL,LABEL

echo
echo "Identify which /dev/nvmeXn1 is which physical drive (e.g. via SERIAL"
echo "above, matched against what you noted when inserting each SSD into"
echo "the NVMe Base Duo) before continuing."
echo
read -rp "Device for slot A SSD (e.g. /dev/nvme0n1), label 'tma': " DEV1
read -rp "Device for slot B SSD (e.g. /dev/nvme1n1), label 'tmb': " DEV2

for dev in "$DEV1" "$DEV2"; do
  if [[ ! -b "$dev" ]]; then
    echo "error: $dev is not a block device" >&2
    exit 1
  fi
done

echo
echo "About to WIPE and format:"
echo "  $DEV1 -> label tma"
echo "  $DEV2 -> label tmb"
read -rp "Type 'yes' to continue: " CONFIRM
[[ "$CONFIRM" == "yes" ]] || exit 1

for pair in "$DEV1:tma" "$DEV2:tmb"; do
  dev="${pair%%:*}"
  label="${pair##*:}"
  parted -s "$dev" mklabel gpt mkpart primary ext4 0% 100%
  partdev="${dev}p1"
  mkfs.ext4 -L "$label" "$partdev"

  # mkfs leaves the new filesystem's root directory owned by root:root
  # 0755, which Samba's "force user = $label" can't write into (Time
  # Machine fails with "does not allow reading, writing and appending").
  # Fix ownership once here, on the filesystem itself, so it survives.
  mkdir -p "/mnt/$label"
  mount "$partdev" "/mnt/$label"
  chown "$label:$label" "/mnt/$label"
  chmod 700 "/mnt/$label"
  umount "/mnt/$label"
done

echo "Done. Reboot or run 'systemctl restart mnt-tma.mount mnt-tmb.mount' to mount /mnt/tma and /mnt/tmb."
