-- Hammerspoon is the default web browser only to route links: a link opened
-- from Rex shows up in terminal-browser, in a Rex pane beside the focused one;
-- any other link goes on to a regular browser.

hs.autoLaunch(true)

local SELF = "org.hammerspoon.Hammerspoon"
local REX_APP = "com.superlogical.rex"
local FALLBACK_BROWSER = "com.apple.Safari"

-- Spelled absolutely: Hammerspoon's PATH has neither. The rex CLI under
-- Application Support is the one the auto-updating Rex server keeps current.
local REX = os.getenv("HOME")
  .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
local TERMINAL_BROWSER = "/opt/homebrew/bin/terminal-browser"

local function fallback(url)
  hs.urlevent.openURLWithBundle(url, FALLBACK_BROWSER)
end

-- A link clicked in a Rex pane comes from the Rex app itself. A URL opened by
-- a program running in Rex, such as `open URL` in a shell, comes from a
-- process that is no app at all, so count it as Rex's while Rex is in front.
local function from_rex(pid)
  local app = pid and hs.application.applicationForPID(pid)
  if app then
    return app:bundleID() == REX_APP
  end
  local front = hs.application.frontmostApplication()
  return front ~= nil and front:bundleID() == REX_APP
end

local function open_in_rex(url)
  -- rex split runs the command through the login shell's environment, which
  -- terminal-browser needs. If Rex cannot take it, the link still opens.
  local task = hs.task.new(REX, function(code, _, err)
    if code ~= 0 then
      hs.printf("terminal-browser split failed (%d): %s", code, err)
      fallback(url)
    end
  end, { "split", "--split", "right", "--", TERMINAL_BROWSER, "open", url })
  if not (task and task:start()) then
    fallback(url)
  end
end

hs.urlevent.httpCallback = function(_, _, _, url, pid)
  if from_rex(pid) then
    open_in_rex(url)
  else
    fallback(url)
  end
end

-- Claiming http also claims https. macOS asks for confirmation, so only ask
-- when another browser is the default.
if hs.urlevent.getDefaultHandler("http") ~= SELF then
  hs.urlevent.setDefaultHandler("http")
end
