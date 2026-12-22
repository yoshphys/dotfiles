{ ... }: {
  # Rex reads ~/.config/rex/init.lua and requires its modules from the same
  # directory. Editing a module needs only `rex config reload` after a switch.
  xdg.configFile."rex" = {
    source = ../../../rex;
    recursive = true;
  };
}
