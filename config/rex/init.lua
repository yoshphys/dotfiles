-- Rex configuration. A feature that needs logic of its own gets a file, loaded
-- from here; a mistake in one is reported against that file, such as
-- editprompt.lua:12. Plain bindings to actions the client already provides stay
-- below, where they are easier to read as a list than to hunt for in a module.
require("editprompt")

rex.bind("shift+cmd+f", "client.window.fullscreen.toggle")

-- Jumping by shell prompt.
rex.bind("shift+cmd+k", "client.prompt.previous")
rex.bind("shift+cmd+j", "client.prompt.next")
