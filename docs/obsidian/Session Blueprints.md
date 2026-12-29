---
title: Session Blueprints
tags:
  - sessions
  - blueprints
  - tmux
  - alpha-tmux
---

# Session Blueprints

← Back to [[Home]]

`alpha-tmux` manages tmux sessions using **Blueprint-compatible** YAML save files stored in `$BLUEPRINTS_D` (`~/.config/alpha-tmux/blueprints/*.yaml`).

## Blueprint Schema

```yaml
name: "my-session"
created: "2026-10-15T00:20:00"
root: "/home/user/Projects/my-project"
windows:
  - name: "editor"
    layout: "..."
    panes:
      - path: "/home/user/Projects/my-project"
        command: "nvim"
```

## Session & Project Actions

| Script | Purpose |
| --- | --- |
| `scripts/actions/load_session.sh` | Load a saved session blueprint |
| `scripts/actions/save_session.sh` | Save current session (`--as` to name it) |
| `scripts/actions/rename_session.sh` | Rename an existing session |
| `scripts/actions/delete_session.sh` | Delete a saved blueprint |
| `scripts/actions/to_project.sh` | Jump to a directory in `projects` (`window` or `session` mode) |
| `scripts/hooks/session-created.sh` | tmux `session-created` hook |

## Related

- [[Architecture]]
- [[Menus & Navigation]]
