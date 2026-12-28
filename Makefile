CORES := $(shell sysctl -n hw.ncpu 2>/dev/null || nproc)

.PHONY: debby
# debby: this Mac, built and activated locally.
debby:
	sudo darwin-rebuild switch --flake .#debby --cores $(CORES)

.PHONY: einstein
# einstein: Raspberry Pi 5 (NixOS Time Machine server + WiFi AP). Run from
# debby: built here via the aarch64-linux linux-builder VM, then pushed over
# SSH and activated with remote sudo, since `yosh` has no local password set
# on the Pi (SSH-key-only access). nixos-rebuild is taken from this flake's
# locked nixpkgs (--inputs-from), not from whatever the registry points at.
einstein:
	nix run --inputs-from . nixpkgs#nixos-rebuild -- switch \
		--flake .#einstein \
		--target-host yosh@einstein.local \
		--sudo \
		--cores $(CORES)

.PHONY: update
update:
	nix flake update
