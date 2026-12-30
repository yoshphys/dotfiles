# Dotfiles Structure

## Entry points
- `flake.nix` — Nix flake: `darwinConfigurations.debby` (nix-darwin + home-manager), `nixosConfigurations.einstein` (NixOS), `overlays.default` and `packages.aarch64-darwin.*` (the custom packages, `nix build .#<name>`)
- `Makefile` — deploy commands: `make debby` (this Mac), `make einstein` (built here, pushed over SSH), `make update`

## config/nix/
- `modules/home/base.nix` — base home-manager config
- `modules/home/programs/` — per-program home-manager modules (nvim, nushell, rex, hammerspoon, julia); each host picks the ones it imports
- `modules/darwin/default.nix` — system-level nix-darwin module shared by every Mac; takes `inputs` and `username` from the host's `specialArgs`
- `modules/darwin/edit-in-app.nix` — everything edit-in-app needs in one module (the package, the Service bundles copied into `~/Library/Services` through home-manager, the Service's keyboard shortcut and the `pbs -flush`); a host enables it by importing it
- `overlays.nix` — the nixpkgs overlay list (neovim nightly, fenix, `pkgs/`), shared by debby and the flake's `packages` output
- `pkgs/default.nix` — overlay of the custom Nix packages, one directory each (edit-in-app, editprompt, himalaya, kakehashi); a new package needs an entry here, and one in `flake.nix`'s `packages` to be buildable on its own
- `hosts/debby/` — this Mac (aarch64-darwin): `default.nix` (the `darwinSystem` call: platform, overlays, homebrew taps, home-manager imports), `packages.nix` (home-manager packages), `brewCasks.nix` (homebrew casks)
- `hosts/einstein/` — Raspberry Pi 5 (aarch64-linux NixOS, via nvmd/nixos-raspberrypi): Time Machine server + WiFi AP. `default.nix` (the `nixosSystemFull` call), `configuration.nix`, `configtxt.nix`, `sd-protection.nix`, `wifi-ap.nix`, `timemachine.nix`, `packages.nix`, `scripts/format-ssds.sh`; `README.md` is the how-to, `SETUP_LOG.md` the history

## config/nvim/
- `init.lua` — entry point
- `rc/vimrc` — common entry (vim/neovim), sources `rc/goda-pm.vim`
- `rc/goda-pm.vim` — goda-pm.vim plugin manager bootstrap (vimscript: shared by vim/neovim)
- `rc/goda-pm/main.go` — goda-pm.vim config (Go module): loads the TOML files below, sets up InlineVimrcs
- `rc/goda-term/main.go` — goda-term.vim config (Go module, the successor of ddt.vim; registered in `rc/goda.toml`)
- `rc/goda-cmp/main.go` — goda-cmp.vim config (Go module, the successor of ddc.vim; registered in `rc/goda.toml`). Sources/filters are compiled-in Go packages (goda-cmp-ext and others); the Go-only ones are still listed in `rc/goda.toml` as plugins, so that goda-pm puts them in `g:goda#workspace` and the binary is built from their updated sources instead of `rc/goda-cmp/go.mod`'s versions; LSP completion uses the `nvimlsp` bridge source (the LSP clients Neovim already attached, not a separate server)
- `rc/merge.toml`, `rc/lazy.toml`, `rc/goda.toml`, `rc/neovim.toml` — plugin definitions, by load strategy
- `rc/*.lua` (`lspconfig.lua`) / `rc/goda-term.vim` / `rc/goda-cmp.vim` / `rc/fern.vim` — per-plugin hook configs, referenced by `hooks_file` in the TOML files above
- `rc/fern.vim` — lambdalisue/vim-fern config (file explorer, the successor of ddu.vim's filer use case); `[Space]f` opens it as a floating window anchored to the current window
- `rc/lese/custom.lua` — lambdalisue/vim-lese's picker declarations (fuzzy finder, the successor of ddu.vim's `ddu-ui-ff` use case, now that ddu.vim has been removed entirely); a copy of lese's own bundled defaults plus "register", "snippet" (hrsh7th/vim-vsnip), "keymap" (current mode's `maplist()`, global + buffer-local), "tab", "diagnostic" (`vim.diagnostic.get()`, Neovim only) and "shellhistory", none of which lese ships a source for (and it excludes its own floating-window buffers from "buffer" via `exclude_ephemeral_buffers`). lese's own keymaps (`;h`/`;H`/`;r` (incl. visual-mode `;r`, seeded with the selection)/`;R`/`;b`/`;T`/`;d`/`;s`/`<F1>` (n/i/x only, not cnoremap — see `rc/lazy.toml`'s comment)) are inlined directly in `rc/lazy.toml`, not a separate hooks_file. ddu.vim's remaining pickers (line-filter, unanchored live-grep, sonictemplate, git status/log/stash) were never ported and are gone along with it
- vim-vsnip (snippet engine; denippet.vim is removed) is picked directly through lese's `;s`, or completed inline through goda-cmp's `vsnip` source (`github.com/yoshphys/goda-cmp-ext-vsnip`, registered in `rc/goda-cmp/main.go`). Snippets live in `g:vsnip_snippet_dir` (`snippets/vsnip/`, VSCode JSON format, one file per filetype) plus whatever a runtimepath plugin's `package.json#contributes.snippets` provides (friendly-snippets)
- `snippets/vsnip/*.json` — this repo's own vim-vsnip snippets, ported from `template/{filetype}/{snip,base}-*` (dead files now that vim-sonictemplate itself was removed along with ddu.vim, kept only as a historical reference): `typst.json` (`snip-draw`/`snip-science`/`base-jaslide`/`base-jadoc`), `tex.json` (`base-main`, using vsnip's built-in `$TM_FILENAME_BASE` variable for sonictemplate's `{{_name_}}`)
- `rc/options.rc.vim` — vim/neovim-common options and mappings (InlineVimrc, plain vimscript)
- `rc/neovim.rc.lua` — neovim-only options, keymaps and autocmds (InlineVimrc)
- `rc/unix.rc.vim` — Unix-only settings (InlineVimrc)
- `rc/ft.vim` — plugin-independent per-filetype settings (merge.toml's file-level `hooks_file`, parsed into `[ftplugin]` entries)

## config/rex/
- `init.lua` — Rex terminal config (deployed to `~/.config/rex` by `config/nix/modules/home/programs/rex.nix`); loads the modules, then plain `rex.bind` lines
- `editprompt.lua` — `cmd+e`, the editprompt prompt editor

## config/hammerspoon/
- `init.lua` — Hammerspoon as the default browser, only to route links: those opened from Rex open in terminal-browser in a Rex split, the rest go to Safari

## config/nushell/
- `config.nu`, `env.nu`
