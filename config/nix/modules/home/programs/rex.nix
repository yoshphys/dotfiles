{ pkgs, ... }: {
  # Rex reads ~/.config/rex/init.lua and requires its modules from the same
  # directory. Editing a module needs only `rex config reload` after a switch.
  xdg.configFile."rex" = {
    source = ../../../../rex;
    recursive = true;
  };

  # $BROWSER inside Rex (config/nushell/env.nu). A single command, because
  # Python's webbrowser runs a $BROWSER containing spaces as one executable name
  # and silently falls back to the system browser.
  home.packages = [
    (pkgs.writeShellScriptBin "rex-browser" ''
      exec /opt/homebrew/bin/terminal-browser open "$1" --split right
    '')
  ];
}
