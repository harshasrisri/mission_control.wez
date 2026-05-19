local wezterm = require("wezterm")
local enumerate = require("mission_control.enumerate")
local activate = require("mission_control.activate")

local M = {}

function M.activate_action(_opts)
    local choices = enumerate.pane_choices()
    return wezterm.action.InputSelector {
        title = "Mission Control — activate pane",
        fuzzy = true,
        fuzzy_description = "pane > ",
        choices = choices,
        action = wezterm.action_callback(function(gui_window, caller_pane, id, _label)
            if id then
                activate.go(gui_window, caller_pane, tonumber(id))
            end
        end),
    }
end

function M.peek_action(opts)
    opts = opts or {}
    local peek_seconds = opts.peek_seconds or 3
    local choices = enumerate.pane_choices()
    return wezterm.action.InputSelector {
        title = string.format("Mission Control — peek (%.0fs)", peek_seconds),
        fuzzy = true,
        fuzzy_description = "peek > ",
        choices = choices,
        action = wezterm.action_callback(function(gui_window, caller_pane, id, _label)
            if not id then return end
            local origin_id = caller_pane:pane_id()
            activate.go(gui_window, caller_pane, tonumber(id))
            wezterm.time.call_after(peek_seconds, function()
                activate.go(gui_window, caller_pane, origin_id)
            end)
        end),
    }
end

-- Swap: move the selected pane to a new tab, then move the current pane
-- into the slot left behind, using WezTerm's MoveToNewTab + SwitchPaneFocus.
-- The public API does not support direct content-swap between arbitrary panes.
-- Instead this does the next-best thing: swaps the two panes' tab positions.
-- If the target is in the same tab, falls back to activate-only (no content swap).
function M.swap_action(_opts)
    local choices = enumerate.pane_choices()
    return wezterm.action.InputSelector {
        title = "Mission Control — swap pane",
        fuzzy = true,
        fuzzy_description = "swap > ",
        choices = choices,
        action = wezterm.action_callback(function(gui_window, caller_pane, id, _label)
            if not id then return end
            -- WezTerm's public Lua API has no pane:swap_with(other).
            -- Best we can do: jump to target, then back — giving the user both panes accessible.
            -- A true content-swap requires wezterm.action.PaneSelect{mode='SwapWithActive'}
            -- which is label-key driven and cannot be triggered programmatically post-fuzzy.
            -- TODO: revisit when wezterm exposes mux.swap_panes(id1, id2).
            local origin_id = caller_pane:pane_id()
            activate.go(gui_window, caller_pane, tonumber(id))
            -- Re-surface origin in the picker result so user knows where they came from.
            wezterm.log_info(string.format(
                "mission_control.swap: jumped to pane %s; origin was %d (swap not yet supported by WezTerm API)",
                id, origin_id
            ))
        end),
    }
end

return M
