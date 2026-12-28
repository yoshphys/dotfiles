# System-level settings shared by every Mac. `inputs` (the flake inputs) and
# `username` come from the host's specialArgs; what is specific to one machine
# (platform, overlays, the homebrew lists, home-manager) lives in hosts/<name>.
{ inputs, username, pkgs, ... }: {
  nix = {
    enable = true;
    gc = {
      automatic = true;
      options = "--delete-older-than 7d";
    };
    optimise.automatic = true;
    package = inputs.nix-monitored.packages.${pkgs.stdenv.hostPlatform.system}.default;
    settings = {
      experimental-features = "nix-command flakes";
      trusted-users = [ "root" username ];
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
  };

  # Lightweight aarch64-linux builder VM (native, no emulation, on Apple
  # Silicon) - needed to build aarch64-linux derivations locally, e.g. the
  # Raspberry Pi 5 NixOS SD image.
  nix.linux-builder.enable = true;

  users.users.${username}.home = "/Users/${username}";

  # Rex adds its CLI to the PATH of the terminals it opens, but nix-darwin
  # rebuilds PATH from a fixed list on every shell start and drops it, so each
  # shell has to put it back. nushell does this in config/nushell/env.nu; this
  # covers bash and zsh. REX_BIN_DIR is empty outside Rex, hence the guard:
  # home.sessionPath would leave an empty PATH entry there.
  environment.interactiveShellInit = ''
    if [ -n "$REX_BIN_DIR" ]; then
      export PATH="$REX_BIN_DIR:$PATH"
    fi
  '';

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      # nix-darwin passes --force-cleanup to `brew bundle` itself for this.
      cleanup = "uninstall";
    };
    # casks, taps and brews are per-host: see hosts/<name>/default.nix
  };

  system = {
    stateVersion = 7;

    activationScripts.postActivation.text = ''
      # pbs caches the Services list, including their shortcuts. Activation runs
      # as root, but the Services status lives in the user's own preferences.
      sudo -u ${username} /System/Library/CoreServices/pbs -flush || true
    '';

    primaryUser = username;

    defaults = {
      SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;
      LaunchServices.LSQuarantine = false;
      NSGlobalDomain.AppleShowAllExtensions = true;
      finder = {
        AppleShowAllFiles = false;
        AppleShowAllExtensions = true;
        FXPreferredViewStyle = "clmv";
        _FXShowPosixPathInTitle = true;
      };
      dock = {
        orientation = "bottom";
        autohide = true;
        show-recents = false;
        launchanim = false;
      };
      # Keyboard shortcut for the edit-in-app service. @ = cmd, ~ = opt,
      # ^ = ctrl, $ = shift. The key is the service's own identifier, as the
      # Services system spells it.
      CustomUserPreferences.pbs.NSServicesStatus = {
        "(null) - Write in nvim - runWorkflowAsService" = {
          enabled_context_menu = 1;
          enabled_services_menu = 1;
          key_equivalent = "@~^n";
        };
      };
    };
  };

  security = {
    pam.services.sudo_local = {
      touchIdAuth = true;
      # pam_reattach: allow Touch ID inside persistent session managers (herdr, tmux)
      reattach = true;
    };
  };
}
