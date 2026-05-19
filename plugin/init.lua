-- mission_control.wez — fuzzy pane find-and-switch for WezTerm
-- Load via: wezterm.plugin.require("file:///path/to/mission_control.wez")
-- or (once published): wezterm.plugin.require("https://github.com/harshasrisri/mission_control.wez")

local modes = require("mission_control.modes")

local M = {}

-- Optional: call from your wezterm.lua to let the plugin register default keys.
-- Not required — you can also use M.action.* directly in your own key tables.
function M.apply_to_config(_config, _opts)
    -- intentionally empty; keybindings are user's responsibility
end

M.action = {
    -- Returns a wezterm.action that opens a fuzzy picker over all panes.
    -- On selection, jumps to the chosen pane (switching workspace/tab as needed).
    activate = function(opts) return modes.activate_action(opts) end,

    -- Returns a wezterm.action that opens a fuzzy picker, jumps to the chosen pane,
    -- then auto-returns to the origin after opts.peek_seconds (default: 3).
    peek = function(opts) return modes.peek_action(opts) end,

    -- Returns a wezterm.action that opens a fuzzy picker and jumps to the chosen pane.
    -- NOTE: true content-swap is not yet supported by WezTerm's public Lua API;
    -- this mode behaves like activate until wezterm.mux exposes swap_panes().
    swap = function(opts) return modes.swap_action(opts) end,
}

return M
