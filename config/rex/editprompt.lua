-- Spelled absolutely because rex.exec below runs in the Rex server's
-- environment, whose PATH holds only /usr/bin and friends. The nix profile
-- symlink is stable across rebuilds, unlike the store path it points at.
local EDITPROMPT = { os.getenv("HOME") .. "/.nix-profile/bin/editprompt" }

-- Height of the editor pane, in rows. Tune EDITOR_ROWS. new_split takes a
-- fraction, so it is derived from the target pane's current height; a fixed
-- fraction would make the editor grow with the window. PANE_CHROME_ROWS is what
-- a pane spends on its header and border, which hold no text.
--
-- This needs the app's "Autobalance Splits" setting off. With it on, Rex
-- equalises every pane the moment a block is created and the ratio asked for
-- below is discarded, which leaves the editor half the window.
local EDITOR_ROWS = 12
local PANE_CHROME_ROWS = 3

local function argv(...)
  local out = {}
  for _, list in ipairs({ ... }) do
    for _, item in ipairs(list) do
      out[#out + 1] = item
    end
  end
  return out
end

local function editor_ratio(block_id)
  local size = rex.block.call("com.superlogical.terminal", "size", { block_id = block_id })
  local rows = size and size.rows
  if not rows or rows <= 1 then
    return 0.8
  end
  -- Never let the editor take more than half, for a pane too short to spare the
  -- rows, and stay inside the fraction new_split accepts.
  return math.max(0.5, math.min(0.9, 1 - (EDITOR_ROWS + PANE_CHROME_ROWS) / rows))
end

-- Start the editor in the directory the target pane last reported. A shell that
-- uses OSC 7, such as nushell, reports it as a file:// URL.
local function pane_cwd(block_id)
  local result = rex.block.call("com.superlogical.terminal", "pwd", { block_id = block_id })
  local pwd = result and result.pwd
  if not pwd then
    return nil
  end
  return (pwd:gsub("^file://[^/]*", ""))
end

rex.bind("cmd+e", function(ctx)
  -- Focus an editor pane that is already open, or, when pressed from the editor
  -- pane, go back to the target pane.
  local resumed, err = rex.exec(argv(EDITPROMPT, {
    "resume", "--mux", "rex", "--target-pane", ctx.block_id,
  }))
  if not resumed then
    -- The command never ran at all, which is not the same as having no editor
    -- pane to go back to. Say so rather than opening a split that would fail
    -- the same way.
    rex.log("error", "editprompt could not be run: " .. tostring(err))
    return true
  end
  if resumed.ok then
    return true
  end

  rex.session.new_split{
    anchor_id = ctx.block_id,
    direction = "vertical",
    side = "after",
    ratio = editor_ratio(ctx.block_id),
    focus = true,
    layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      options = {
        -- Rex runs this through the login shell's environment but not its
        -- interactive configuration, and $EDITOR there is whatever nix-darwin
        -- exports, which is nano, so name the editor explicitly. Don't touch
        -- PATH here: the login shell's own is the one that finds nvim, while
        -- the Rex server's holds almost nothing.
        command = argv(EDITPROMPT, {
          "open", "--mux", "rex", "--target-pane", ctx.block_id,
          "--editor", "nvim", "--always-copy",
        }),
        cwd = pane_cwd(ctx.block_id),
      },
    },
  }
  return true
end)
