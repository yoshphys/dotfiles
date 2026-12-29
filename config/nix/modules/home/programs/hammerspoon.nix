{ ... }: {
  # Hammerspoon (homebrew cask) routes links opened from Rex to terminal-browser.
  home.file.".hammerspoon/init.lua".source = ../../../../hammerspoon/init.lua;
}
