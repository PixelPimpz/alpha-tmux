---
title: Architectural Audit
tags:
  - architecture
  - audit
  - dry
  - unix
  - alpha-tmux
---

# Architectural & Ideological Audit

← Back to [[Home]] | Diagrams: [[System UML]]

An altitude view of `alpha-tmux` evaluated against **Unix ideals**, **DRY**, **Separation of Concerns**, and **Library Groupings**.

---

## 1. Unix Ideals

### What Works Well
- **Data-driven configuration**: Menus (`config/menus/*.yaml`), themes (`themes/`), icons (`config/icons.yaml`), and plugins (`plugin.yaml`) are plain YAML files—human-readable and inspectable with `yq`.
- **Structured `eval`-free menu dispatch**: Core menus use prefixed intents (`menu:`, `action:`, `util:`, `plugin:`, `tmux:`, `cmd:`, `sh:`), structured `if:` predicates (`cmd:`, `opt:`, `plug:`), and `{{opt:...}}` / `{{plug:...}}` label tokens—decoupling YAML from `io-loop.sh`'s internal Bash variables.
- **Single-purpose action scripts**: Actions in `scripts/actions/` (`rename_session.sh`, `reload-tmux.sh`, `syscontrol.sh`, `checkhealth.sh`) can be invoked independently from the CLI or from menu buttons.
- **Process composition**: Reuses standard Unix/CLI tools (`tmux`, `yq`, `git`, `fzf`, `rg`, `tput`) rather than reimplementing YAML parsers or fuzzy finders in Bash.

### Friction Points
- **Subprocess vs. sourced execution split**: Actions (`action:...`) and plugin `ui:` launchers (`plugin:...` in `dispatch.sh` and `plugman.sh`) run in subprocesses/subshells for isolation, while 25 Hz unit hooks (`draw`, `key:`, `on_exit:`) are `source`d in-process via `plugtools.sh` (`unit`, `unit_key`, `unit_stop`). Sourced plugins should prefix globals/functions (`_<PLUG>_` / `<plug>_`) to avoid namespace collisions.

---

## 2. DRY (Don't Repeat Yourself)

### What Works Well
- **`yqtools.sh`**: Centralizes `yq` v4 queries (`yq_get`, `yq_each`, `yq_fields`, `yq_find`, `yq_update`, `yq_add`, `yq_delete`).
- **`stepper.sh`**: Shared cyclic option stepper used by both `profiler.sh` (`step_option`) and `plugtools.sh` (`step_opt`).
- **`pop.sh` + `pop/pu_*.sh`**: Shared tmux popup primitives (`popped`, `popsizer`, `pu_toast`, `pu_confirm`, `pu_input`, `pu_buttons`, `pu_auth`).

### Duplication Found
- **ANSI stripping**: `boxer.sh` defines `_box_strip_ansi()` even though `formats.sh` (which `boxer.sh` already sources) defines `stripper()`.
- **Interactive picker boilerplate**: `load_session.sh`, `delete_session.sh`, `to_project.sh`, and `select-theme.sh` each implement their own `load_menu()` / `draw_menu()` / `cap_key` input loop instead of sharing a generic picker/grid abstraction (even though `render_grid.sh` exists in `scripts/utils/`).
- **`PLUGIN_ROOT` boilerplate**: Almost every script repeats `SCRIPT_PATH="$(readlink -f ...)"` and `PLUGIN_ROOT="$(cd ... && pwd)"` despite `pathfinder.sh` (`get_plug_root`).

---

## 3. Separation of Concerns

### What Works Well
- **Clean 3-tier split**: `scripts/ui/` (rendering), `scripts/actions/` (user workflows), `scripts/utils/` (reusable primitives).
- **Minimal core + Plugman addons**: Optional integrations (`alpha-obsidian`, `alpha-cliamp`, `alpha-tetris`) live in `plugins/` and opt into the main menu via `main_menu: "ON"` in `plugin.yaml` rather than hardcoding into `config/menus/main.yaml`.

### Boundary Leaks Found
- **Circular `source` between `pop.sh` and `pop/pu_*.sh`**: `pop.sh` sources all `pop/pu_*.sh` files at the bottom, while each `pop/pu_*.sh` sources `pop.sh` at the top. It works due to `_ALPHA_POP_SH` guards, but a clean one-way hierarchy (`pop_core.sh` ← `pu_*.sh` ← `pop.sh`) would be cleaner.

---

## 4. Library & Function Groupings

| Utility | Cohesion | Notes |
| --- | --- | --- |
| `yqtools.sh` | High | Pure YAML data access; `yq_button_props` / `yq_plug_opts` are slightly domain-specific |
| `Stack.sh` | High | Pure array-backed stack (`Stack_push`, `Stack_pop`, `Stack_peek`, `Stack_size`) |
| `clock.sh` | High | Clean pub/sub tick scheduler (`clock_sub`, `clock_unsub`, `clock_tick`) |
| `navigator.sh` | High | Key capture (`cap_key`) + grid navigation (`nav_nxt`, `grid_nav`) |
| `profiler.sh` | High | Profile options + per-profile state cache |
| `plugtools.sh` | Medium-High | Mixes plugin option accessors, unit slot rendering, and package install/sync/scaffold |
| `formats.sh` | Medium | Mixes ANSI/text helpers (`stripper`, `center`, `ac`, `cursor`), logging (`ok`, `warn`, `err`), and `get_flag` |
| `icons.sh` vs `nerds.sh` | Overlapping | Both handle Nerd Font glyphs (`get_icon` vs `nf`) |

---

## 5. Recommended Refactoring Backlog (Optional)

- [ ] Replace `_box_strip_ansi` in `boxer.sh` with `stripper` from `formats.sh`.
- [x] Replace hardcoded `ac_key` / `ac_draw` / `_ac_vis_stop` checks in `io-loop.sh` with generic `unit_key` / `unit_stop` hooks in `plugtools.sh` and subshell-isolate `ui:` launchers.
- [ ] Split `pop.sh` into `pop_base.sh` (`popsizer`, `popped`) sourced by `pop/pu_*.sh`, with `pop.sh` as the barrel import.
- [ ] Extract a shared interactive list-picker helper for `load_session.sh`, `delete_session.sh`, `to_project.sh`, and `select-theme.sh`.
- [ ] Consolidate `nerds.sh` and `icons.sh` if `nerds.sh` is only used by icon picking.
