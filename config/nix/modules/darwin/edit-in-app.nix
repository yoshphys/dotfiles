# edit-in-app: write into any macOS text field with Ghostty + nvim, through a
# Service ("Write in nvim"). Everything it needs lives here: the package, the
# Service bundles in ~/Library/Services, and the Service's keyboard shortcut.
# A host enables it by importing this module.
{ username, ... }: {
  home-manager.users.${username} = { pkgs, lib, ... }: {
    home.packages = [ pkgs.edit-in-app ];

    # macOS only looks for services in ~/Library/Services, and it is not XDG-aware.
    #
    # The bundles have to be real files rather than links into the store. With
    # home.file's symlinks a sandboxed app (Mail, Safari) lists the service but
    # invoking it does nothing at all -- no error anywhere -- and copying the same
    # bundle in as regular files makes it work. So copy them, after home-manager is
    # done linking, and flush the cache pbs keeps of the Services list.
    home.activation.editInAppServices = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      run mkdir -p "$HOME/Library/Services"
      for bundle in ${../../../services}/*.workflow; do
        target="$HOME/Library/Services/$(basename "$bundle")"
        run rm -rf "$target"
        run cp -RL "$bundle" "$target"
        run chmod -R u+rwX "$target"
      done
      run /System/Library/CoreServices/pbs -flush
    '';
  };

  system = {
    # Keyboard shortcut for the service. @ = cmd, ~ = opt, ^ = ctrl, $ = shift.
    # The key is the service's own identifier, as the Services system spells it.
    defaults.CustomUserPreferences.pbs.NSServicesStatus = {
      "(null) - Write in nvim - runWorkflowAsService" = {
        enabled_context_menu = 1;
        enabled_services_menu = 1;
        key_equivalent = "@~^n";
      };
    };

    # Flush once more after the shortcut above is written.
    activationScripts.postActivation.text = ''
      # pbs caches the Services list, including their shortcuts. Activation runs
      # as root, but the Services status lives in the user's own preferences.
      sudo -u ${username} /System/Library/CoreServices/pbs -flush || true
    '';
  };
}
