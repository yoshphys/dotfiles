# Dotfiles Structure

## Entry points
- `flake.nix` — Nix flake (home-manager + nix-darwin)
- `Makefile` — deploy/build commands

## config/nix/
- `home-manager/base.nix` — base home-manager config
- `home-manager/programs/` — per-program home-manager modules (nvim, nushell, rex, hammerspoon, edit-in-app, julia)
- `hosts/debby/` — host-specific config (Mac: default.nix, packages.nix, brewCasks.nix)
- `nix-darwin/default.nix` — system-level nix-darwin config
- `pkgs/` — custom Nix packages (edit-in-app, editprompt, kakehashi, tanim-cli, zk-lsp)

## config/nvim/
- `init.lua` — entry point
- `rc/vimrc` — common entry (vim/neovim), sources `rc/goda-pm.vim`
- `rc/goda-pm.vim` — goda-pm.vim plugin manager bootstrap (vimscript: shared by vim/neovim)
- `rc/goda-pm/main.go` — goda-pm.vim config (Go module): loads the TOML files below, sets up InlineVimrcs
- `rc/goda-term/main.go` — goda-term.vim config (Go module, the successor of ddt.vim; registered in `rc/goda.toml`)
- `rc/goda-cmp/main.go` — goda-cmp.vim config (Go module, the successor of ddc.vim; registered in `rc/goda.toml`). Sources/filters are compiled-in Go packages (goda-cmp-ext and others), not separate plugins; LSP completion uses the `nvimlsp` bridge source (the LSP clients Neovim already attached, not a separate server)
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
- `init.lua` — Rex terminal config (deployed to `~/.config/rex` by `home-manager/programs/rex.nix`); loads the modules, then plain `rex.bind` lines
- `editprompt.lua` — `cmd+e`, the editprompt prompt editor

## config/hammerspoon/
- `init.lua` — Hammerspoon as the default browser, only to route links: those opened from Rex open in terminal-browser in a Rex split, the rest go to Safari

## config/nushell/
- `config.nu`, `env.nu`
