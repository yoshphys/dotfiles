{ ... }:
{
  # Enable the PCIe x1 port used by the Pimoroni NVMe Base Duo.
  # The Duo is itself a PCIe Gen2 packet switch (ASM1182e) in front of the
  # two M.2 slots, so there's no benefit to forcing Gen3 on the Pi's side -
  # Gen2 is more stable over the FFC cable and is all the Duo uses anyway.
  hardware.raspberry-pi.config.all.base-dt-params = {
    pciex1 = {
      enable = true;
      value = "on";
    };
    pciex1_gen = {
      enable = true;
      value = "2";
    };
  };
}
