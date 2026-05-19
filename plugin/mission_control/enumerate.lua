local wezterm = require("wezterm")

local M = {}

-- Returns a list of {id=pane_id_str, label=...} for InputSelector.
-- opts.skip_pane_id: pane_id to omit from results (for swap mode).
function M.pane_choices(opts)
    opts = opts or {}
    local choices = {}

    for _, mux_win in ipairs(wezterm.mux.all_windows()) do
        local workspace = mux_win:get_workspace()
        for tab_idx, tab in ipairs(mux_win:tabs()) do
            for _, pane_info in ipairs(tab:panes_with_info()) do
                local pane = pane_info.pane
                local pane_id = pane:pane_id()

                if pane_id ~= opts.skip_pane_id then
                    local proc = pane:get_foreground_process_name() or ""
                    proc = proc:match("([^/\\]+)$") or proc  -- basename
                    local title = pane:get_title() or ""
                    local cwd_uri = pane:get_current_working_dir()
                    local cwd = cwd_uri and (cwd_uri.file_path or tostring(cwd_uri)) or ""
                    cwd = cwd:gsub("^" .. wezterm.home_dir, "~")

                    local active_marker = pane_info.is_active and "*" or " "
                    local label = string.format(
                        "[%s%s] t%d · %s · %s · %s",
                        workspace, active_marker, tab_idx, proc, title, cwd
                    )
                    table.insert(choices, { id = tostring(pane_id), label = label })
                end
            end
        end
    end

    return choices
end

return M
