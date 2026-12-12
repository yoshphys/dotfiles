{ pkgs, ... }:
with pkgs; [
  # terminal utility ###############################
  bat # richer cat
  eza # richer ls
  tree
  fd
  fzf
  ripgrep
  unar # richer unzip
  peco # richer `command | grep`
  tmux
  herdr
  edit-in-app # write into any macOS text field with Ghostty + nvim
  editprompt # write prompts for CLI agents in $EDITOR

  # mail/message ###################################
  himalaya # mail cli

  # system #########################################
  gdu # disk capacity analyzer
  bottom # richer top

  # network ########################################
  mosh
  mutagen

  # nix ############################################
  nix-tree

  # git ############################################
  gh # github cli
  ghq
  lazygit

  # programming ####################################
  cmake
  go
  uv # python package manager
  (pkgs.python3.withPackages (python-pkgs: [
      python-pkgs.root # for enabling cern ROOT
      python-pkgs.jupyter
  ]))
  nodejs_24
  (pkgs.symlinkJoin { # to unlink `dx` command which conflicts with dioxus-cli
    name = "deno-no-dx";
    paths = [ pkgs.deno ];
    postBuild = "rm $out/bin/dx";
  })
  (pkgs.fenix.combine [
    pkgs.fenix.stable.defaultToolchain
    pkgs.fenix.targets.wasm32-unknown-unknown.stable.rust-std
  ])
  rlwrap # for CLI tools

  # web app ########################################
  # dioxus-cli

  # productivity ###################################
  typst
  marp-cli
  pandoc
  pdf2svg
  yj # enable shell parsing yaml
  poppler-utils # for handling PDF
  touying # Export presentation slides in various formats for Touying
  # tanim-cli # Render typst files to video in command line

  # science/technology #############################
  root
  arduino-cli

  # audio/video ####################################
  ffmpeg

  # AI #############################################
  antigravity-cli # successor of gemini-cli; provides the `agy` command
  claude-code
  github-copilot-cli

  # editor #########################################
  vim-startuptime
  neovim # from neovim-overlay

  # LSP/formatter ##################################
  kakehashi
  zk-lsp
  tree-sitter
  tinymist
  ruff
  gopls # LSP for golang
  taplo # for TOML
  lua-language-server
  copilot-language-server

  # brewCasks ######################################
  # I decided not to use brewCasks of brew-nix. I use brewCasks in nix-darwin instead.
]
