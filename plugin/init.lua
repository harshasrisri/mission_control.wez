-- mission_control.wez — fuzzy pane find-and-switch for WezTerm
-- Load via: wezterm.plugin.require("file:///path/to/mission_control.wez")
-- or (once published): wezterm.plugin.require("https://github.com/harshasrisri/mission_control.wez")

local wezterm = require("wezterm")

-- Build {id, label} choice list from every pane across all workspaces.
local function pane_choices(skip_pane_id)
    local choices = {}
    for _, mux_win in ipairs(wezterm.mux.all_windows()) do
        local workspace = mux_win:get_workspace()
        for tab_idx, tab in ipairs(mux_win:tabs()) do
            for _, info in ipairs(tab:panes_with_info()) do
                local pane = info.pane
                local pane_id = pane:pane_id()
                if pane_id ~= skip_pane_id then
                    local proc = pane:get_foreground_process_name() or ""
                    proc = proc:match("([^/\\]+)$") or proc
                    local title = pane:get_title() or ""
                    local cwd_uri = pane:get_current_working_dir()
                    local cwd = cwd_uri and (cwd_uri.file_path or tostring(cwd_uri)) or ""
                    cwd = cwd:gsub("^" .. wezterm.home_dir, "~")
                    local marker = info.is_active and "*" or " "
                    local label = string.format(
                        "[%s%s] t%d · %s · %s · %s",
                        workspace, marker, tab_idx, proc, title, cwd
                    )
                    table.insert(choices, { id = tostring(pane_id), label = label })
                end
            end
        end
    end
    return choices
end

-- Jump to a pane by id, switching workspace/tab as needed.
local function go(gui_window, caller_pane, target_pane_id)
    local target_pane = wezterm.mux.get_pane(target_pane_id)
    if not target_pane then return end
    local target_tab = target_pane:tab()
    if not target_tab then return end
    local target_mux_win = target_tab:window()
    if not target_mux_win then return end

    local target_ws = target_mux_win:get_workspace()
    if target_ws ~= wezterm.mux.get_active_workspace() then
        wezterm.mux.set_active_workspace(target_ws)
    end

    local target_tab_id = target_tab:tab_id()
    for idx, tab in ipairs(target_mux_win:tabs()) do
        if tab:tab_id() == target_tab_id then
            gui_window:perform_action(wezterm.action.ActivateTab(idx - 1), caller_pane)
            break
        end
    end

    target_pane:activate()
end

local M = {}

function M.apply_to_config(_config, _opts) end

M.action = {
    activate = function(_opts)
        return wezterm.action_callback(function(gui_window, caller_pane)
            local choices = pane_choices()
            gui_window:perform_action(
                wezterm.action.InputSelector {
                    title = "Mission Control — activate pane",
                    fuzzy = true,
                    fuzzy_description = "pane > ",
                    choices = choices,
                    action = wezterm.action_callback(function(win, pane, id, _label)
                        if id then go(win, pane, tonumber(id)) end
                    end),
                },
                caller_pane
            )
        end)
    end,

    peek = function(opts)
        opts = opts or {}
        local peek_seconds = opts.peek_seconds or 3
        return wezterm.action_callback(function(gui_window, caller_pane)
            local choices = pane_choices()
            local origin_id = caller_pane:pane_id()
            gui_window:perform_action(
                wezterm.action.InputSelector {
                    title = string.format("Mission Control — peek (%.0fs)", peek_seconds),
                    fuzzy = true,
                    fuzzy_description = "peek > ",
                    choices = choices,
                    action = wezterm.action_callback(function(win, pane, id, _label)
                        if not id then return end
                        go(win, pane, tonumber(id))
                        wezterm.time.call_after(peek_seconds, function()
                            go(win, pane, origin_id)
                        end)
                    end),
                },
                caller_pane
            )
        end)
    end,

}

return M
