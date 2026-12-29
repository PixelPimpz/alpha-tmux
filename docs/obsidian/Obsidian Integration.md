---
title: Obsidian Integration
tags:
  - obsidian
  - plugins
  - workflow
  - alpha-tmux
---

# Obsidian Integration

← Back to [[Home]]

Obsidian support is packaged as an optional **aTmux Plugman** plugin (`plugins/alpha-obsidian/`) so the `alpha-tmux` core remains minimal and modular.

## Accessing via `aTmux Plugman`

1. Open `alpha-tmux` (`prefix + c` or `./run`).
2. Select **aTmux Plugman...** from the Main Menu.
3. Select **Alpha Obsidian** in the right pane to launch `obsidian_ui`.

You can also invoke it directly from the shell:

```bash
./plugins/alpha-obsidian/init.sh [open|home|browse|search|new|daily|status]
```

## Available Actions

| Action | Behavior |
| --- | --- |
| `open` | Opens `docs/obsidian` in the Obsidian desktop app via `obsidian://open?path=...` |
| `home` | Opens [[Home]] (`Home.md`) in `$EDITOR` (default `nvim`) |
| `browse` | Fuzzy-finds any `.md` note in the vault (`fzf`) and opens it in `$EDITOR` |
| `search` | Searches note contents with `rg` + `fzf` and opens the matching line in `$EDITOR` |
| `new` | Prompts for a title via `pu_input`, creates a note with YAML frontmatter, and opens it |
| `daily` | Opens or creates `Daily/YYYY-MM-DD.md` with a daily note template |
| `status` | Shows vault path, total note count, and the most recently modified note |

## Configuration

The vault path defaults to `docs/obsidian` and is configured in `plugins/alpha-obsidian/plugin.yaml`:

```yaml
vault: "docs/obsidian"
```

## Related

- [[Home]]
- [[Plugin System]]
- [[Themes & UI]]
