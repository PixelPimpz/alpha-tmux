---
title: Menus & Navigation
tags:
  - menus
  - ui
  - yaml
  - alpha-tmux
---

# Menus & Navigation

← Back to [[Home]]

Menus are defined as YAML files in `config/menus/` and rendered by `scripts/ui/menus.sh`.

## Menu YAML Schema

```yaml
title: "Menu Title"
columns:
  - title: "Column Header"
    buttons:
      - name: "Button Label"
        icon: "gear"
        comm: "action:my_action.sh"    # menu: | action: | util: | plugin: | tmux: | cmd: | sh:
        if: "cmd:some_tool"           # cmd:<bin> | opt:<k>==<v> | plug:<p>.<k>==<v>
        alt: "dimmed"                 # dimmed | toast | install | hidden
        msg: "Unavailable message"    # used when alt == toast
        alt_comm: "..."               # used when alt == install
        stay: 1                       # stay on current menu after action
```

Dynamic labels can use `{{opt:key|fallback}}` or `{{plug:plugin.prop|fallback}}` tokens.

## Available Environment Variables in `comm`

Exported by `scripts/io-loop.sh`:
- `$PLUGIN_ROOT` — Root directory of `alpha-tmux`
- `$ACTIONS` — `$PLUGIN_ROOT/scripts/actions`
- `$UTILS` — `$PLUGIN_ROOT/scripts/utils`
- `$MENUS` — `$PLUGIN_ROOT/config/menus`

## Built-in Menus

| File | Purpose |
| --- | --- |
| `config/menus/main.yaml` | Root menu (Workspace, Controls, Lifecycle) |
| `config/menus/session.yaml` | Session Management, Control, Look & Feel |
| `config/menus/tmux_control.yaml` | TPM updates & tmux config reload |
| `config/menus/git_control.yaml` | Sync current project, all projects, or dotfiles |
| `config/menus/syscontrol.yaml` | Logout, reboot, UEFI/BIOS, poweroff |
| `config/menus/preferences.yaml` | Plugin Manager & Plugin Settings |
| `config/menus/plugman.yaml` | `aTmux Plugman` menu |

## Related

- [[Architecture]]
- [[Obsidian Integration]]
