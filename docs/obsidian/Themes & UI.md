---
title: Themes & UI
tags:
  - themes
  - ui
  - icons
  - alpha-tmux
---

# Themes & UI

← Back to [[Home]]

## Theme Engine

Built-in themes live in `themes/` and can be switched live via `scripts/actions/select-theme.sh`:
- `catppuccin-mocha`
- `dracula`
- `gruvbox`
- `nord`
- `rose-pine`
- `tokyo-night` (`tokyo-night-alpha-tmux` is the default in `config/settings.yaml`)

Active theme colors are cached in `${XDG_CACHE_HOME:-$HOME/.cache}/alpha-tmux/highlights.yaml` and loaded by `scripts/utils/colorizer.sh`.

## Icons (`config/icons.yaml`)

`scripts/utils/icons.sh` resolves icon names (e.g. `new_session`, `floppy`, `git`, `neovim`, `pencil`, `infile`) to hex codepoints in `config/icons.yaml` and prints the Nerd Font glyph.

## Profile Settings (`config/settings.yaml`)

User profiles in `config/settings.yaml` store:
- `theme`: Active theme name
- `mode`: Project switcher mode (`window` or `session`)
- `projects`: Root projects directory (`/home/lucifer/Projects/`)
- `defaultd`: Default project name
- `startup`: Startup behavior (`none`, `last`, `default`, `menu`)
- `obsidian_vault`: *(Optional)* Custom path to Obsidian vault (defaults to `$PLUGIN_ROOT/docs/obsidian`)

## Related

- [[Architecture]]
- [[Obsidian Integration]]
