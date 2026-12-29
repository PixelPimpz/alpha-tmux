---
title: Plugin System
tags:
  - plugins
  - plugman
  - alpha-tmux
---

# Plugin System

← Back to [[Home]]

`alpha-tmux` includes a dual-pane plugin manager (**aTmux Plugman**, `scripts/actions/plugman.sh`) backed by `config/catalog.yaml` and `scripts/utils/plugtools.sh`.

## Plugin Structure

Plugins live in `plugins/<name>/` and require:

1. **`plugin.yaml`**
   ```yaml
   name: "my-plugin"
   title: "My Plugin"
   icon: "plug"
   enabled: "ON"
   unit: "pre-foot"     # mid-left | mid-right | pre-foot
   only_main: 1         # 1 = render only on main menu
   start: "init.sh"
   draw: "my_plugin_draw"
   ```
2. **`init.sh`**
   ```bash
   #!/usr/bin/env bash
   [[ -n "$_ALPHA_MY_PLUGIN_SH" ]] && return 0
   _ALPHA_MY_PLUGIN_SH=1

   my_plugin_draw() {
     center "${ACCENTC}$(get_icon "plug")  ${TEXTC}Hello from My Plugin!${RESET}"
   }
   ```

## Installed & Cataloged Plugins

- **qotd** (`plugins/qotd/`) — Daily Dharma & New Age wisdom rendered in `pre-foot`
- **at-logo** (`plugins/at-logo/`) — Braille alpha placeholder when `mid-right` is empty
- **alpha-tetris** (`plugins/alpha-tetris/`) — Pure-Bash Tetris in a vertical tmux popup
- **alpha-cliamp** (`plugins/alpha-cliamp/`) — Cliamp music player mini-unit & popup

## Plugin Options

`plugtools.sh` provides helpers used in menus and plugins:
- `get_opt <plugin> <prop> [fallback]`
- `set_opt <plugin> <prop> <val>`
- `step_opt <plugin> <prop> <val1> <val2> ...`

## Related

- [[Architecture]]
- [[Menus & Navigation]]
