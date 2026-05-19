local wezterm = require("wezterm")

local M = {}

-- Jump to a pane by id, switching workspace/tab as needed.
-- gui_window: the caller's window object (from action_callback).
-- caller_pane: the caller's pane object (from action_callback).
-- target_pane_id: integer pane id.
function M.go(gui_window, caller_pane, target_pane_id)
    local target_pane = wezterm.mux.get_pane(target_pane_id)
    if not target_pane then return end

    local target_tab = target_pane:tab()
    if not target_tab then return end

    local target_mux_win = target_tab:window()
    if not target_mux_win then return end

    local target_ws = target_mux_win:get_workspace()
    local current_ws = wezterm.mux.get_active_workspace()

    if target_ws ~= current_ws then
        wezterm.mux.set_active_workspace(target_ws)
    end

    -- ActivateTab needs the index within the window
    local target_tab_id = target_tab:tab_id()
    for idx, tab in ipairs(target_mux_win:tabs()) do
        if tab:tab_id() == target_tab_id then
            gui_window:perform_action(wezterm.action.ActivateTab(idx - 1), caller_pane)
            break
        end
    end

    target_pane:activate()
end

return M
