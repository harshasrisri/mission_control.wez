# mission_control.wez

A fuzzy pane finder and switcher for [WezTerm](https://wezfurlong.org/wezterm/).

WezTerm's built-in `ShowLauncher` fuzzes over tabs, and `PaneSelect` picks panes by label key — but neither lets you fuzzy-search across **all panes in all tabs** by process name, title, or working directory. This plugin fills that gap.

```
┌─ Mission Control — activate pane ────────────────────────────────────┐
│ pane >                                                               │
├──────────────────────────────────────────────────────────────────────│
│ t1*   nvim    api-server           ~/projects/api/                   │
│ t1    zsh     zsh: api             ~/projects/api/                   │
│ t2*   cargo   my-cli               ~/projects/my-cli/                │
│ t2    zsh     zsh: my-cli          ~/projects/my-cli/                │
│ t3*   python  data-pipeline        ~/projects/etl/                   │
│ t3    htop    htop                 ~/projects/etl/                   │
│ t4*   zsh     zsh: ~               ~/                                │
└──────────────────────────────────────────────────────────────────────┘
```

## Features

- **Activate** — fuzzy-search every pane across all windows and tabs; jump to the one you pick, raising its window if needed
- **Toggle** — jump back to wherever you were before your last activate jump, like `cd -`; toggling again flips back
- **Peek** — jump to a pane for a few seconds, then auto-return to where you were
- Picker entries are column-aligned: `window+tab  process  title  cwd`

## Installation

```lua
-- wezterm.lua
local mc = wezterm.plugin.require("https://github.com/harshasrisri/mission_control.wez")
```

## Keybindings

The plugin exposes actions you bind yourself — no default keys are imposed:

```lua
mc.action.activate{}                    -- fuzzy picker; jump to selected pane
mc.action.toggle{}                      -- jump back to the pane you were on before the last activate/toggle
mc.action.peek{ peek_seconds = 3 }      -- jump to selected pane, auto-return after N seconds
```

### Example: nested leader key table

```lua
config.key_tables = {
    mission_control = {
        { key = 'f', mods = 'NONE', action = mc.action.toggle{} },
        { key = 's', mods = 'NONE', action = mc.action.activate{} },
        { key = 'p', mods = 'NONE', action = mc.action.peek{ peek_seconds = 3 } },
        { key = 'Escape', mods = 'NONE', action = 'PopKeyTable' },
    },
}

-- enter the table from your leader:
{ key = 'f', mods = 'NONE', action = wezterm.action.ActivateKeyTable {
    name = 'mission_control', one_shot = true, timeout_milliseconds = 1000,
}},
```

With a backtick leader this gives:

| Chord | Action |
|-------|--------|
| `` `ff `` | Toggle back to the pane you were on before |
| `` `fs `` | Fuzzy search all panes |
| `` `fp `` | Peek at a pane and auto-return |

## Requirements

- WezTerm nightly or recent stable (needs `InputSelector`, `wezterm.mux.all_windows`, `wezterm.time.call_after`)
- No external dependencies — fuzzy filtering is WezTerm-native

## License

MIT
