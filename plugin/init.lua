-- mission_control.wez — fuzzy pane find-and-switch for WezTerm
-- Load via: wezterm.plugin.require("file:///path/to/mission_control.wez")
-- or (once published): wezterm.plugin.require("https://github.com/harshasrisri/mission_control.wez")

local wezterm = require("wezterm")

-- Build {id, label} choice list from every pane across all tabs, with aligned columns.
local function pane_choices(skip_pane_id)
    local rows = {}

    for win_idx, mux_win in ipairs(wezterm.mux.all_windows()) do
        for tab_idx, tab in ipairs(mux_win:tabs()) do
            for _, info in ipairs(tab:panes_with_info()) do
                local pane = info.pane
                local pane_id = pane:pane_id()
                if pane_id ~= skip_pane_id then
                    local proc = pane:get_foreground_process_name() or ""
                    proc = proc:match("([^/\\]+)$") or proc
                    local title = (pane:get_title() or ""):match("[ -~].*") or ""
                    local cwd_uri = pane:get_current_working_dir()
                    local cwd = cwd_uri and (cwd_uri.file_path or tostring(cwd_uri)) or ""
                    cwd = cwd:gsub("^" .. wezterm.home_dir, "~")
                    local marker = info.is_active and "*" or " "
                    table.insert(rows, {
                        id     = tostring(pane_id),
                        col1   = string.format("w%dt%d%s", win_idx, tab_idx, marker),
                        col2   = proc,
                        col3   = title,
                        col4   = cwd,
                    })
                end
            end
        end
    end

    -- compute column widths
    local w1, w2, w3 = 0, 0, 0
    for _, r in ipairs(rows) do
        w1 = math.max(w1, #r.col1)
        w2 = math.max(w2, #r.col2)
        w3 = math.max(w3, #r.col3)
    end

    local fmt = string.format("%%-%ds  %%-%ds  %%-%ds  %%s", w1, w2, w3)
    local choices = {}
    for _, r in ipairs(rows) do
        table.insert(choices, { id = r.id, label = string.format(fmt, r.col1, r.col2, r.col3, r.col4) })
    end
    return choices
end

-- Jump to a pane by id, switching workspace/tab/window as needed.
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

    -- The target pane may live in a different OS window than the caller's.
    -- Resolve its actual GUI window so the tab activation and focus below
    -- land on the right one instead of the caller's.
    local target_win_id = target_mux_win:window_id()
    local target_gui_window = gui_window
    for _, gw in ipairs(wezterm.gui.gui_windows()) do
        local mw = gw:mux_window()
        if mw and mw:window_id() == target_win_id then
            target_gui_window = gw
            break
        end
    end

    local target_tab_id = target_tab:tab_id()
    for idx, tab in ipairs(target_mux_win:tabs()) do
        if tab:tab_id() == target_tab_id then
            target_gui_window:perform_action(wezterm.action.ActivateTab(idx - 1), target_pane)
            break
        end
    end

    target_pane:activate()

    -- pane:activate() only activates within the mux; raise/focus the OS
    -- window too, in case it differs from the one the picker was opened in.
    target_gui_window:focus()
end

local M = {}

function M.apply_to_config(_config, _opts) end

-- Pane id to jump to on the next `toggle` call — the pane we were on
-- immediately before the most recent `activate` jump. Updated on every
-- activate/toggle so repeated toggles flip back and forth, like `cd -`.
local toggle_pane_id = nil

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
                        if id then
                            local origin_id = pane:pane_id()
                            go(win, pane, tonumber(id))
                            toggle_pane_id = origin_id
                        end
                    end),
                },
                caller_pane
            )
        end)
    end,

    toggle = function(_opts)
        return wezterm.action_callback(function(gui_window, caller_pane)
            if not toggle_pane_id then return end
            local origin_id = caller_pane:pane_id()
            go(gui_window, caller_pane, toggle_pane_id)
            toggle_pane_id = origin_id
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
