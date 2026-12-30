---
title: Architecture
tags:
  - architecture
  - bash
  - alpha-tmux
---

# Architecture

← Back to [[Home]]

## Entrypoint & Startup

1. `alpha-tmux.tmux` is loaded by TPM (Tmux Plugin Manager):
   - Sets global tmux environment variables `TMUX_CONFIG` and `DOTFILES`.
   - Registers the `session-created` hook (`scripts/hooks/session-created.sh`).
   - Binds `prefix + c` to open a new tmux window named `Alpha-Tmux` running `scripts/io-loop.sh`.
2. `./run` is a symlink to `scripts/io-loop.sh` for direct execution.

## Directory Layout

```text
alpha-tmux/
├── alpha-tmux.tmux        # TPM entrypoint & keybindings
├── run                    # Symlink to scripts/io-loop.sh
├── config/
│   ├── catalog.yaml       # Installed & available plugin catalog
│   ├── icons.yaml         # Nerd Font glyph registry
│   ├── settings.yaml      # User profiles & active preferences
│   └── menus/             # YAML definitions for all TUI screens
├── plugins/               # Installed plugins (qotd, at-logo, etc.)
├── scripts/
│   ├── io-loop.sh         # Main event loop
│   ├── actions/           # Menu action scripts
│   ├── hooks/             # tmux hooks
│   ├── ui/                # Header, breadcrumbs, menu grid renderer
│   └── utils/             # Shared Bash helpers & popup utilities
└── themes/                # Built-in color themes
```

## Main Event Loop (`scripts/io-loop.sh`)

- Maintains a navigation stack (`NAV_STACK`) using `scripts/utils/Stack.sh`.
- Renders:
  1. `header` (`scripts/ui/headers.sh`)
  2. `breadcrumbs` (`scripts/ui/breadcrumbs.sh`) or current `PWD` on depth 1
  3. `menus` (`scripts/ui/menus.sh`) — multi-column grid
  4. Plugin unit slots (`mid-left`, `mid-right`, `pre-foot`) via `plugtools.sh`
- Captures keyboard input with `cap_key` (`scripts/utils/navigator.sh`) and supports optional clock tick refreshes (`scripts/utils/clock.sh`).
- Dispatches button actions:
  - If `comm` points to a `.yaml` file, pushes it onto `NAV_STACK`.
  - Otherwise executes `comm` via `eval`, then returns to the root menu unless `stay: 1` (or `stay: true`) is set.

## Core Utilities (`scripts/utils/`)

| Script | Purpose |
| --- | --- |
| `yqtools.sh` | Wrappers around `yq` v4 for reading/updating YAML |
| `profiler.sh` | Profile options (`get_option`, `set_option`, `step_option`) and per-profile state (`get_state`, `set_state`) |
| `colorizer.sh` | Loads theme colors and 24-bit ANSI escape sequences |
| `boxer.sh` | Box drawing and queued side-by-side unit rendering (`flush_boxes`) |
| `pop.sh` & `pop/` | Tmux popup helpers (`popped`, `pu_toast`, `pu_confirm`, `pu_input`, `pu_buttons`, `pu_auth`) |
| `plugtools.sh` | Plugin option getters/setters and unit slot scanning/rendering |
| `dispatch.sh` | Menu intent dispatch (`dispatch_comm`), predicate checks (`eval_if`), and label tokens (`expand_label`) |
| `icons.sh` | Resolves icon names from `config/icons.yaml` to Nerd Font glyphs |

## Related

- [[Menus & Navigation]]
- [[Plugin System]]
- [[Themes & UI]]
