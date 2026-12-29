" hooks_file for yoshphys/goda-himalaya.vim, a himalaya CLI frontend built
" on goda.vim (local.Load picks up ~/ghq/github.com/yoshphys/goda-
" himalaya.vim, never fetched from GitHub). The plugin defines almost no
" keymaps, only functions (goda_himalaya#...()) -- the exceptions are <CR>
" and q in its pickers, which it binds overridably, and the finder's own
" cmdline-mode Esc/C-c; this file is where everything else gets bound, the
" same split rc/fern.vim uses for vim-fern's own actions.
" (gz/gZ used to go through lese -- see rc/lese/custom.lua's git history
" -- replaced by the plugin's own finder, goda_himalaya#finder#open(), which
" renders results the same way the rest of this plugin does and reaches
" into the full-text index from a single live search instead of two.
" Unlike this file's other bindings, the finder's own in-prompt keys
" (goda_himalaya#finder#move_next() and friends, see autoload/goda_himalaya/
" finder.vim's own file header in the plugin) are cnoremap'd rather than
" nnoremap'd, and scoped to the User GodaHimalaya:FinderEnter/Leave events
" fired around the prompt -- see the himalaya-finder-reclaim-mappings
" augroup below, the same pattern rc/lazy.toml's own
" lese-reclaim-mappings uses for lese.)

" hook_add {{{
" :Himalaya: the plugin's own entry point -- opens whichever mailbox or
" bundle goda_himalaya#config()'s own default_list names (see the
" goda_himalaya#config() call below), the same list view you would get by
" picking it from the account picker yourself.
command! Himalaya call goda_himalaya#open_default()

" This plugin's own "pick one line, see it close" buffers (the account picker,
" the move-target picker, and the action menu -- not the search window,
" a horizontal split rather than a side float, see s:search_envelope())
" all open into the exact same shared window, taking turns occupying
" it one at a time (opening a second kind while one is already open
" replaces it; pressing whatever key opens the one already showing
" again just closes it) -- that singleton/toggle POLICY is
" goda_himalaya#popup#open()'s own job now (autoload/goda_himalaya/popup.vim
" in goda-himalaya.vim; see its own doc comment), not this file's.
" This file's only remaining job for it is HOW that window actually
" gets created: floating on Neovim (anchored to whatever window was
" current when invoked, spanning its own full screen height regardless
" of that window's own -- see below -- same as [Space]f does for fern,
" see FernFloat() in rc/fern.vim, the model this follows) or a plain
" vertical split otherwise (for the same reason rc/vimrc still exists
" as a vim/neovim-common entry point: this file loads under either,
" even though nothing else in this plugin cares, so this is the one
" place that does).
function! s:open_himalaya_popup(kind, Render) abort
  call goda_himalaya#popup#open(a:kind, function('s:create_popup_window'), a:Render)
endfunction

" goda_himalaya#popup#open()'s own {OpenWindow}: creates (and enters) a
" fresh window for its shared singleton slot, anchored to {anchor} (the
" window that was current just before this call).
function! s:create_popup_window(anchor) abort
  if has('nvim')
    let buf = nvim_create_buf(v:false, v:true)
    " wipe, not nvim_create_buf()'s own default (hide) for a scratch
    " buffer: {Render}(anchor) (goda_himalaya#popup#open()'s own,
    " called right after this) always replaces this with a named
    " buffer via :edit/:buffer (see e.g. goda_himalaya#account_picker#render()),
    " and this one, no longer shown anywhere from that point on, would
    " otherwise simply stay loaded-but-hidden forever, leaking one more
    " of these every time this popup opens.
    call nvim_buf_set_option(buf, 'bufhidden', 'wipe')
    " relative: 'editor', not 'win': winheight(a:anchor) is only
    " anchor's own height, which another split (e.g. a goda-himalaya-search
    " window below it) can leave shorter than the screen -- sized that
    " way, the float would stop short of the bottom of the screen
    " instead of spanning it, which looks broken rather than like a
    " deliberately short window. win_screenpos() still anchors it
    " horizontally to whichever window was current, the same as before;
    " only the height stops being tied to that window's own.
    let [screenrow, screencol] = win_screenpos(a:anchor)
    " -2 beyond the strict "down to the cmdline" arithmetic: the
    " rounded border itself adds a row top and bottom, outside
    " {height} -- better a row short of the very bottom than however
    " nvim_open_win() reacts to a height that overflows the screen.
    let available = &lines - &cmdheight - screenrow + 1 - 2
    call nvim_open_win(buf, v:true, #{
          \   relative: 'editor',
          \   anchor: 'NE',
          \   row: screenrow - 1,
          \   col: screencol - 1 + winwidth(a:anchor),
          \   width: max([10, min([40, winwidth(a:anchor) - 10])]),
          \   height: max([5, available]),
          \   border: 'rounded',
          \   style: 'minimal',
          \ })
  else
    vertical topleft 30 new
    setlocal winfixwidth
  endif
endfunction

" The account picker is a *buffer-local* "gs" in list views
" (goda-himalaya-envelope/goda-himalaya-bundle) and the read buffer
" (goda-himalaya-read), not a global key (see
" s:init_envelope()/s:init_bundle()/s:init_read() below) -- there being no
" point reaching for an account picker from outside himalaya in the first
" place. Lists goda_himalaya#accounts_registry()' and
" goda_himalaya#bundle_registry()' own names together and starts
" the cursor on whichever default_list names.
function! s:open_account_picker() abort
  call s:open_himalaya_popup('account-picker', {anchor -> goda_himalaya#account_picker#render(anchor)})
endfunction
" }}}

" hook_source {{{
" goda_himalaya#account_picker#expand()/jump_to_child() let an account entry's own
" default_action act like opening a directory: expand it (show its own
" real mailboxes) and move the cursor onto one of them, without opening
" or closing anything yet -- selecting that child (another <CR>) is
" what actually opens it. Used below for every account entry; without
" it, selecting one would still just expand it (see autoload/goda_himalaya/
" account_picker.vim's own file header in goda-himalaya.vim), only without
" also landing the cursor on Inbox right away.
function! s:expand_and_move(mailbox) abort
  let mailbox = a:mailbox
  return {-> [goda_himalaya#account_picker#expand(), goda_himalaya#account_picker#jump_to_child(mailbox)]}
endfunction

" goda_himalaya#config()'s own "accounts", "bundles" and "default_list"
" (see :help goda-himalaya-lists and goda_himalaya#config()). "accounts"
" registers real himalaya accounts (by their own name, as
" goda_himalaya#accounts() itself names them) so the account picker can
" list and expand them into their own mailboxes; "bundles" defines
" bundles (goda_himalaya#bundle#open()), each binding one or more
" (account, mailbox, query) sources into one list -- {mailbox} is always
" written out explicitly below (never left to resolve to "that account's
" own inbox" on its own). {query}, himalaya v3's own query language
" verbatim (is:unread, is:flagged...; :help goda-himalaya-query), no
" pattern/regex of this plugin's own (see goda-himalaya.vim's
" autoload/goda_himalaya/bundle.vim file header). "default_list" is what
" the account picker starts the cursor on, and :Himalaya opens directly:
" #{account: 'osaka-ne', mailbox: 'Inbox'} names an account's mailbox,
" expanding "osaka-ne" in the account picker; #{bundle: 'unified'}
" instead opens the "unified" bundle.
"
" "accounts"/"bundles" are each a plain Vim List (not a
" Dictionary keyed by name -- a Dictionary's own key order is NOT
" insertion order in Vim, confirmed empirically, so it could never
" reliably reflect the order written below), each entry its own
" {name: ...} plus display_name/etc. -- see goda-himalaya.vim's
" goda_himalaya#account_spec()/goda_himalaya#bundle_spec() for looking
" one up by {name} afterward. The account picker shows bundles first, then accounts, each group in exactly this List's own
" order.
call goda_himalaya#config(#{
      \ default_list: #{bundle: 'unified'},
      \ max_concurrent_requests: 4,
      \ accounts: [
      \   #{name: 'osaka-ne', display_name: "🎓.osaka", default_action: s:expand_and_move('Inbox'), auto_index: v:true},
      \   #{name: 'gmail-private', display_name: "\ue7f0.private", default_action: s:expand_and_move('Inbox'), auto_index: v:true},
      \   #{name: 'gmail-work', display_name: "\ue7f0.work", default_action: s:expand_and_move('Inbox'), auto_index: v:true},
      \   #{name: 'gmail-phys', display_name: "\ue7f0.phys", default_action: s:expand_and_move('Inbox'), auto_index: v:true},
      \   #{name: 'yahoo_japan', display_name: "\uf19e.jp", default_action: s:expand_and_move('Inbox'), auto_index: v:true},
      \ ],
      \ bundles: [
      \   #{name: 'new', display_name: '🆕 New', sources: [
      \     #{account: 'osaka-ne', mailbox: 'Inbox', query: 'is:unread'},
      \     #{account: 'gmail-private', mailbox: 'Inbox', query: 'is:unread'},
      \     #{account: 'gmail-work', mailbox: 'Inbox', query: 'is:unread'},
      \     #{account: 'gmail-phys', mailbox: 'Inbox', query: 'is:unread'},
      \     #{account: 'yahoo_japan', mailbox: 'INBOX', query: 'is:unread'},
      \   ]},
      \   #{name: 'unified', display_name: 'All', sources: [
      \     #{account: 'osaka-ne', mailbox: 'Inbox'},
      \     #{account: 'gmail-private', mailbox: 'Inbox'},
      \     #{account: 'gmail-work', mailbox: 'Inbox'},
      \     #{account: 'gmail-phys', mailbox: 'Inbox'},
      \     #{account: 'yahoo_japan', mailbox: 'INBOX'},
      \   ]},
      \   #{name: 'flagged', display_name: '🏳️‍🌈 Flagged', sources: [
      \     #{account: 'osaka-ne', mailbox: 'Inbox', query: 'is:flagged'},
      \     #{account: 'gmail-private', mailbox: 'Inbox', query: 'is:flagged'},
      \     #{account: 'gmail-work', mailbox: 'Inbox', query: 'is:flagged'},
      \     #{account: 'gmail-phys', mailbox: 'Inbox', query: 'is:flagged'},
      \     #{account: 'yahoo_japan', mailbox: 'INBOX', query: 'is:flagged'},
      \   ]},
      \ ],
      \ preview_mark_seen: v:true,
      \ auto_fetch_interval: 15 * 60,
      \ reuse_connections: v:true,
      \ })


" The finder reads its query from Vim's own command line (input()), so
" its own navigation keys are cnoremap's, scoped to the prompt via the
" User GodaHimalaya:FinderEnter/Leave events it fires. A <Cmd> mapping, not
" an <expr> one: the actions it calls (e.g. toggling local/global
" search) change the list buffer's text, which an <expr> mapping isn't
" allowed to do (E565) while being evaluated -- a <Cmd> mapping has no
" such restriction.
"
" goda_cmp#enable_cmdline() (bound to normal-mode : and ? by
" rc/goda-cmp.vim) separately registers a permanent, always-on
" "CmdlineChanged *" autocmd that re-claims <C-n>/<C-p>/<C-g> on every
" keystroke in *any* command line, this one included -- the exact same
" conflict rc/lazy.toml's own lese-reclaim-mappings works around for
" lese's picker (see that comment for the full story). Turn goda-cmp
" off for the finder's prompt the same way, rather than fighting it
" key-by-key.
function! s:himalaya_finder_enter() abort
  call goda_cmp#disable()
  cnoremap <C-n>  <Cmd>call goda_himalaya#finder#move_next()<CR>
  cnoremap <Down> <Cmd>call goda_himalaya#finder#move_next()<CR>
  cnoremap <C-p>  <Cmd>call goda_himalaya#finder#move_prev()<CR>
  cnoremap <Up>   <Cmd>call goda_himalaya#finder#move_prev()<CR>
  cnoremap <C-d>  <Cmd>call goda_himalaya#finder#scroll_preview_down()<CR>
  cnoremap <C-u>  <Cmd>call goda_himalaya#finder#scroll_preview_up()<CR>
  cnoremap <C-g>  <Cmd>call goda_himalaya#finder#toggle_global()<CR>
endfunction

function! s:himalaya_finder_leave() abort
  silent! cunmap <C-n>
  silent! cunmap <Down>
  silent! cunmap <C-p>
  silent! cunmap <Up>
  silent! cunmap <C-d>
  silent! cunmap <C-u>
  silent! cunmap <C-g>
  call goda_cmp#enable()
endfunction

augroup himalaya-finder-reclaim-mappings
  autocmd! *
  autocmd User GodaHimalaya:FinderEnter call s:himalaya_finder_enter()
  autocmd User GodaHimalaya:FinderLeave call s:himalaya_finder_leave()
augroup END

" Opens the search query-builder form (see autoload/goda_himalaya/search.vim
" in goda-himalaya.vim) in a split below this envelope-list window,
" pushing results back into it.
"
" Opens the search form for THIS goda-himalaya-envelope buffer's own
" account/mailbox: into a fresh split below it normally, or, if this
" exact list buffer already has its own search window open, reusing
" and refocusing that one instead of stacking a second (one search
" window per list buffer, never shared with -- or stolen by -- opening
" a search from a different one; see autoload/goda_himalaya/search.vim's
" own file header and b:himalaya_search_winid).
function! s:search_envelope() abort
  let target = win_getid()
  let account = b:himalaya_account
  let mailbox = b:himalaya_mailbox
  let existing_winid = get(b:, 'himalaya_search_winid', 0)
  if win_id2win(existing_winid) !=# 0
    call win_gotoid(existing_winid)
  else
    botright 10 new
  endif
  call goda_himalaya#search#render(account, mailbox, target)
endfunction

" <C-d>/<C-u> in a goda-himalaya-envelope/goda-himalaya-bundle buffer: scrolls
" the preview pane (goda_himalaya#preview#scroll(), see "p" below) when one
" is open for this list, same as finder's own <C-d>/<C-u>; otherwise
" falls back to this window's own plain page down/up, so having no
" preview open never takes away the list's own normal scrolling.
function! s:scroll_or_preview(dir) abort
  if goda_himalaya#preview#active()
    call goda_himalaya#preview#scroll(a:dir)
  else
    execute 'normal! ' . (a:dir > 0 ? "\<C-d>" : "\<C-u>")
  endif
endfunction

" ga opens an action menu (autoload/goda_himalaya/action.vim): this file
" only decides where the window goes (s:open_himalaya_popup(), same as
" account-picker/move); WHAT it lists is entirely
" goda_himalaya#envelope#actions()'/goda_himalaya#bundle#actions()'/
" goda_himalaya#thread#actions()'/
" goda_himalaya#read#actions()'/goda_himalaya#draft#actions()' own job, same as
" the account picker never asking this file which accounts to show.
function! s:open_envelope_action_menu() abort
  call s:open_himalaya_popup('action', {anchor -> goda_himalaya#action#render(goda_himalaya#envelope#actions(), anchor)})
endfunction

function! s:open_bundle_action_menu() abort
  call s:open_himalaya_popup('action', {anchor -> goda_himalaya#action#render(goda_himalaya#bundle#actions(), anchor)})
endfunction

function! s:open_thread_action_menu() abort
  call s:open_himalaya_popup('action', {anchor -> goda_himalaya#action#render(goda_himalaya#thread#actions(), anchor)})
endfunction

function! s:open_compose_action_menu() abort
  call s:open_himalaya_popup('action', {anchor -> goda_himalaya#action#render(goda_himalaya#draft#actions(), anchor)})
endfunction

" A bundle spans several accounts, so composing from one asks which to send
" from, starting on the account of the message under the cursor -- read
" here, before the picker's window takes the cursor away.
function! s:compose_from_bundle() abort
  let account = get(goda_himalaya#bundle#current(), 'account', '')
  call s:open_himalaya_popup('sender', {anchor -> goda_himalaya#sender#render(account,
        \ {name -> goda_himalaya#draft#compose(name)}, anchor)})
endfunction

function! s:open_read_action_menu() abort
  call s:open_himalaya_popup('action', {anchor -> goda_himalaya#action#render(goda_himalaya#read#actions(), anchor)})
endfunction

function! s:init_envelope() abort
  nnoremap <buffer> <CR> <Cmd>call goda_himalaya#envelope#open_current()<CR>
  nnoremap <buffer> gc   <Cmd>call goda_himalaya#draft#compose(b:himalaya_account)<CR>
  " gr replies to all; a reply to the sender alone is the action menu's
  " "Reply".
  nnoremap <buffer> gr   <Cmd>call goda_himalaya#envelope#reply_all_current()<CR>
  nnoremap <buffer> gf   <Cmd>call goda_himalaya#envelope#forward_current()<CR>
  nnoremap <buffer> >>   <Cmd>call goda_himalaya#envelope#stage_current()<CR>
  nnoremap <buffer> <<   <Cmd>call goda_himalaya#envelope#unstage_current()<CR>
  " :<C-u>...<CR>, not <Cmd>, for the visual-mode pair:
  " stage_visual_range()/unstage_visual_range() read the '</'> marks
  " Vim sets on actually LEAVING Visual mode -- a <Cmd> mapping runs
  " without leaving it first (see :help :map-cmd), so those marks would
  " still be stale (whatever they were before THIS selection) by the
  " time it ran. <C-u> itself only clears the ':'<,'>' range Vim
  " auto-inserts ahead of the colon, which would otherwise call the
  " function once per line in the range instead of once, reading the
  " marks itself.
  xnoremap <buffer> >>   :<C-u>call goda_himalaya#envelope#stage_visual_range()<CR>
  xnoremap <buffer> <<   :<C-u>call goda_himalaya#envelope#unstage_visual_range()<CR>
  " gR keeps meaning "refresh" but is now only the cheap half: prepend
  " whatever arrived above the first row, leaving every loaded row alone.
  " <C-l> (Vim's own "redraw this" key) is the thorough half: re-fetch
  " everything loaded, which also picks up flags changed from another
  " client. NOT gr, which is reply_all_current() above.
  " See :help goda_himalaya#envelope#fetch_new_mail().
  nnoremap <buffer> gR    <Cmd>call goda_himalaya#envelope#fetch_new_mail()<CR>
  nnoremap <buffer> <C-l> <Cmd>call goda_himalaya#envelope#refresh_all()<CR>
  nnoremap <buffer> gS   <Cmd>call goda_himalaya#envelope#open_finder()<CR>
  " gh: the conversation the message under the cursor belongs to, as a
  " reply tree (goda-himalaya-thread, s:init_thread() below). The same
  " function from a bundle and from a read buffer.
  nnoremap <buffer> gh   <Cmd>call goda_himalaya#thread#open_current()<CR>
  nnoremap <buffer> g/   <Cmd>call <SID>search_envelope()<CR>
  nnoremap <buffer> gs   <Cmd>call <SID>open_account_picker()<CR>
  nnoremap <buffer> ]u   <Cmd>call goda_himalaya#envelope#jump_unread(1)<CR>
  nnoremap <buffer> [u   <Cmd>call goda_himalaya#envelope#jump_unread(-1)<CR>
  nnoremap <buffer> ]r   <Cmd>call goda_himalaya#envelope#jump_read(1)<CR>
  nnoremap <buffer> [r   <Cmd>call goda_himalaya#envelope#jump_read(-1)<CR>
  " p: toggles a preview pane for the envelope under the cursor,
  " updating live as it moves, WITHOUT marking anything seen (unlike
  " <CR> above) -- see autoload/goda_himalaya/preview.vim.
  nnoremap <buffer> p    <Cmd>call goda_himalaya#preview#toggle()<CR>
  nnoremap <buffer> <C-d> <Cmd>call <SID>scroll_or_preview(1)<CR>
  nnoremap <buffer> <C-u> <Cmd>call <SID>scroll_or_preview(-1)<CR>
  nnoremap <buffer> ga   <Cmd>call <SID>open_envelope_action_menu()<CR>
  " ga's own visual-mode equivalent: stages the range first (most
  " actions() entries prefer the staged set when non-empty), THEN
  " opens the menu -- must stage before opening it, not after, since
  " the anchor window by then is this popup's own, not the selection's.
  xnoremap <buffer> ga   :<C-u>call goda_himalaya#envelope#stage_visual_range()<Bar>call <SID>open_envelope_action_menu()<CR>
endfunction

function! s:init_bundle() abort
  nnoremap <buffer> <CR> <Cmd>call goda_himalaya#bundle#open_current()<CR>
  nnoremap <buffer> gc   <Cmd>call <SID>compose_from_bundle()<CR>
  nnoremap <buffer> gr   <Cmd>call goda_himalaya#bundle#reply_all_current()<CR>
  nnoremap <buffer> gf   <Cmd>call goda_himalaya#bundle#forward_current()<CR>
  " See s:init_envelope()'s own >>/<< comment for why the visual-mode
  " pair uses :<C-u>...<CR> rather than <Cmd>.
  nnoremap <buffer> >>   <Cmd>call goda_himalaya#bundle#stage_current()<CR>
  nnoremap <buffer> <<   <Cmd>call goda_himalaya#bundle#unstage_current()<CR>
  xnoremap <buffer> >>   :<C-u>call goda_himalaya#bundle#stage_visual_range()<CR>
  xnoremap <buffer> <<   :<C-u>call goda_himalaya#bundle#unstage_visual_range()<CR>
  " Same split as the envelope list: gR prepends what arrived above each
  " source's own boundary, <C-l> re-merges every page this view covers
  " across every source. Both are asynchronous here (a merged view can be
  " several pages deep per source), so neither blocks.
  nnoremap <buffer> gR    <Cmd>call goda_himalaya#bundle#fetch_new_mail()<CR>
  nnoremap <buffer> <C-l> <Cmd>call goda_himalaya#bundle#refresh_all()<CR>
  nnoremap <buffer> gS   <Cmd>call goda_himalaya#bundle#open_finder()<CR>
  nnoremap <buffer> gh   <Cmd>call goda_himalaya#thread#open_current()<CR>
  nnoremap <buffer> gs   <Cmd>call <SID>open_account_picker()<CR>
  nnoremap <buffer> ]u   <Cmd>call goda_himalaya#bundle#jump_unread(1)<CR>
  nnoremap <buffer> [u   <Cmd>call goda_himalaya#bundle#jump_unread(-1)<CR>
  nnoremap <buffer> ]r   <Cmd>call goda_himalaya#bundle#jump_read(1)<CR>
  nnoremap <buffer> [r   <Cmd>call goda_himalaya#bundle#jump_read(-1)<CR>
  " See s:init_envelope()'s own "p"/<C-d>/<C-u> comment.
  nnoremap <buffer> p    <Cmd>call goda_himalaya#preview#toggle()<CR>
  nnoremap <buffer> <C-d> <Cmd>call <SID>scroll_or_preview(1)<CR>
  nnoremap <buffer> <C-u> <Cmd>call <SID>scroll_or_preview(-1)<CR>
  nnoremap <buffer> ga   <Cmd>call <SID>open_bundle_action_menu()<CR>
  " See s:init_envelope()'s own ga comment.
  xnoremap <buffer> ga   :<C-u>call goda_himalaya#bundle#stage_visual_range()<Bar>call <SID>open_bundle_action_menu()<CR>
endfunction

" A thread: the rows are acted on with a bundle's keys, under
" goda_himalaya#thread#'s names. No gR/gc/g/: a thread is gathered whole
" when opened (<C-l> gathers it again), has no search form, and replying
" to all is gr; gS narrows it with the finder. q goes back to the list (or
" message) it was opened from.
function! s:init_thread() abort
  nnoremap <buffer> <CR> <Cmd>call goda_himalaya#thread#open_current_row()<CR>
  nnoremap <buffer> gS   <Cmd>call goda_himalaya#thread#open_finder()<CR>
  nnoremap <buffer> q    <Cmd>call goda_himalaya#thread#close()<CR>
  nnoremap <buffer> gr   <Cmd>call goda_himalaya#thread#reply_all_current()<CR>
  nnoremap <buffer> gf   <Cmd>call goda_himalaya#thread#forward_current()<CR>
  " See s:init_envelope()'s own >>/<< comment for why the visual-mode
  " pair uses :<C-u>...<CR> rather than <Cmd>.
  nnoremap <buffer> >>   <Cmd>call goda_himalaya#thread#stage_current()<CR>
  nnoremap <buffer> <<   <Cmd>call goda_himalaya#thread#unstage_current()<CR>
  xnoremap <buffer> >>   :<C-u>call goda_himalaya#thread#stage_visual_range()<CR>
  xnoremap <buffer> <<   :<C-u>call goda_himalaya#thread#unstage_visual_range()<CR>
  nnoremap <buffer> <C-l> <Cmd>call goda_himalaya#thread#refresh()<CR>
  " gp: up to the message the one under the cursor replies to.
  nnoremap <buffer> gp   <Cmd>call goda_himalaya#thread#jump_parent()<CR>
  nnoremap <buffer> gs   <Cmd>call <SID>open_account_picker()<CR>
  nnoremap <buffer> ]u   <Cmd>call goda_himalaya#thread#jump_unread(1)<CR>
  nnoremap <buffer> [u   <Cmd>call goda_himalaya#thread#jump_unread(-1)<CR>
  nnoremap <buffer> ]r   <Cmd>call goda_himalaya#thread#jump_read(1)<CR>
  nnoremap <buffer> [r   <Cmd>call goda_himalaya#thread#jump_read(-1)<CR>
  " See s:init_envelope()'s own "p"/<C-d>/<C-u> comment.
  nnoremap <buffer> p    <Cmd>call goda_himalaya#preview#toggle()<CR>
  nnoremap <buffer> <C-d> <Cmd>call <SID>scroll_or_preview(1)<CR>
  nnoremap <buffer> <C-u> <Cmd>call <SID>scroll_or_preview(-1)<CR>
  nnoremap <buffer> ga   <Cmd>call <SID>open_thread_action_menu()<CR>
  " See s:init_envelope()'s own ga comment.
  xnoremap <buffer> ga   :<C-u>call goda_himalaya#thread#stage_visual_range()<Bar>call <SID>open_thread_action_menu()<CR>
endfunction

function! s:init_read() abort
  " goda_himalaya#read#close(), not a bare :bwipeout: it also restores the
  " cursor in the list view this was opened from, onto whichever
  " message next()/prev() (]]/[[ below) last stepped to -- :bwipeout
  " alone would leave the list showing wherever the cursor happened to
  " be before reading started at all.
  nnoremap <buffer> q  <Cmd>call goda_himalaya#read#close()<CR>
  nnoremap <buffer> gb <Cmd>call goda_himalaya#read#open_in_browser()<CR>
  " The conversation this message belongs to (see s:init_envelope()'s gh).
  nnoremap <buffer> gh <Cmd>call goda_himalaya#thread#open_current()<CR>
  nnoremap <buffer> gr <Cmd>call goda_himalaya#read#reply_all()<CR>
  nnoremap <buffer> gf <Cmd>call goda_himalaya#read#forward()<CR>
  " Explicit set/clear, like the list views' own "Mark unseen" (which
  " lives in the action menu only, with no direct key of its own) -- see
  " goda_himalaya#read#flag()'s own doc comment. No "mark seen": opening
  " this buffer already does that.
  nnoremap <buffer> gx <Cmd>call goda_himalaya#read#flag(v:false, 'seen')<CR>
  " Stages/unstages this message in its own origin list (see
  " goda_himalaya#read#stage()'s own doc comment); always acts on this one
  " message directly, there being no staged-set-vs-cursor distinction
  " the way envelope/bundle's own >>/<< have.
  nnoremap <buffer> >> <Cmd>call goda_himalaya#read#stage()<CR>
  nnoremap <buffer> << <Cmd>call goda_himalaya#read#unstage()<CR>
  nnoremap <buffer> ]] <Cmd>call goda_himalaya#read#next()<CR>
  nnoremap <buffer> [[ <Cmd>call goda_himalaya#read#prev()<CR>
  nnoremap <buffer> gs <Cmd>call <SID>open_account_picker()<CR>
  nnoremap <buffer> ga <Cmd>call <SID>open_read_action_menu()<CR>
endfunction

function! s:init_compose() abort
  nnoremap <buffer> ga <Cmd>call <SID>open_compose_action_menu()<CR>
endfunction

function! s:init_search() abort
  nnoremap <buffer> <CR> <Cmd>call goda_himalaya#search#submit()<CR>
  " !: its bufname (goda-himalaya://search) is not a real path, so :w always
  " fails -- a bare :close would otherwise refuse with E37 for exactly
  " the edits this form exists to make.
  nnoremap <buffer> q     <Cmd>close!<CR>
endfunction

" The popup pickers. The plugin binds <CR> (select) and q itself, before it
" sets 'filetype', so the autocmd below runs afterwards and can override them;
" here it only adds what the plugin deliberately leaves out. Every picker
" filetype is named goda-himalaya-*-picker (since goda-himalaya.vim v0.3.0, when
" they were renamed from goda-himalaya-{switcher,move,flagcolor,action}), so one
" wildcard autocmd would cover the whole family -- see
" :help goda-himalaya-picker.
"
" NOTE: s:expand_and_move() above is installed as an account's
" {default_action}, which the plugin runs from account_picker#select() and
" from NOWHERE else -- so rebinding <CR> away from select() would silently turn
" it off. (default_list is unaffected either way: the cursor it lands on
" comes from render()'s own s:go_to_default(), and :Himalaya from
" goda_himalaya#open_default(); neither goes through select().)
augroup himalaya-keymaps
  autocmd! *
  " Only the account picker's tree is expandable, so this is not wildcarded
  " over goda-himalaya-*-picker.
  autocmd FileType goda-himalaya-account-picker
        \ nnoremap <buffer> o
        \   <Cmd>call goda_himalaya#account_picker#toggle_expand()<CR>
  autocmd FileType goda-himalaya-envelope call s:init_envelope()
  autocmd FileType goda-himalaya-bundle call s:init_bundle()
  autocmd FileType goda-himalaya-thread call s:init_thread()
  autocmd FileType goda-himalaya-read call s:init_read()
  autocmd FileType goda-himalaya-compose call s:init_compose()
  autocmd FileType goda-himalaya-search call s:init_search()
augroup END
" }}}
