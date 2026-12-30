---
title: alpha-tmux Knowledge Base
tags:
  - moc
  - alpha-tmux
---

# alpha-tmux Knowledge Base

> A modular, keyboard-driven TUI command center and launcher for **tmux**, written in pure Bash and driven by YAML.

## Maps of Content

- [[Architecture]] — Entrypoint, main event loop (`scripts/io-loop.sh`), and core utilities
- [[System UML]] — Component, dependency, sequence, and schema UML diagrams
- [[Architectural Audit]] — Evaluation against Unix ideals, DRY, separation of concerns, and library groupings
- [[Menus & Navigation]] — YAML-driven multi-column menus, button states, and keybindings
- [[Plugin System]] — `aTmux Plugman`, `plugin.yaml` spec, unit slots, and `config/catalog.yaml`
- [[Session Blueprints]] — 100% Blueprint-compatible session save/load format and project switcher
- [[Themes & UI]] — Theme engine, 24-bit ANSI `highlights.yaml` cache, and Nerd Font `icons.yaml`
- [[Obsidian Integration]] — Launching, browsing, searching, and creating vault notes from `alpha-tmux`

---

## Quick Reference

| Action | Key / Command |
| --- | --- |
| Launch in tmux | `prefix + c` (or `./run`) |
| Navigate grid | `↑` `↓` `←` `→` / `h` `j` `k` `l` / `Tab` |
| Activate button | `Enter` / `Space` / `1`–`9` (and `10+` multi-digit) |
| Go back | `Esc` |
| Quit to shell | `q` |

## Requirements

- **tmux** & **Bash 4.3+** (uses namerefs `local -n` and associative arrays)
- **yq** (v4+) for YAML parsing and updates
- **ascii-image-converter** for the braille header banner
- **git** & a **Nerd Font**
- *Optional*: `pv`, `fzf`, `nvim`, `rg`, `obsidian`
