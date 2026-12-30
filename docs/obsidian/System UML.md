---
title: System UML
tags:
  - uml
  - architecture
  - diagrams
  - alpha-tmux
---

# System UML

← Back to [[Home]] | See also: [[Architectural Audit]]

## 1. High-Level Component Architecture

```mermaid
flowchart TD
    TMUX["tmux (prefix + c / session-created hook)"] --> ENTRY["alpha-tmux.tmux"]
    ENTRY --> HOOK["scripts/hooks/session-created.sh"]
    ENTRY --> LOOP["scripts/io-loop.sh (run)"]

    subgraph UI["UI Layer (scripts/ui/)"]
        HDR["headers.sh"]
        BC["breadcrumbs.sh"]
        MENU["menus.sh"]
    end

    subgraph ACT["Actions Layer (scripts/actions/)"]
        SESS["load/save/rename/delete_session.sh"]
        PROJ["to_project.sh"]
        GIT["push.sh / pushall.sh"]
        THEME["select-theme.sh"]
        PLUG["plugman.sh"]
        SYS["syscontrol.sh / checkhealth.sh / tpm-update.sh"]
    end

    subgraph PLUGINS["Plugins (plugins/)"]
        QOTD["qotd (pre-foot)"]
        LOGO["at-logo (mid-right)"]
        CLIAMP["alpha-cliamp (mid-left + ui)"]
        OBS["alpha-obsidian (main_menu + ui)"]
        TETRIS["alpha-tetris (ui)"]
    end

    subgraph CFG["Config & Cache"]
        MENUCFG["config/menus/*.yaml"]
        SETCFG["config/settings.yaml"]
        CATCFG["config/catalog.yaml"]
        ICOCFG["config/icons.yaml"]
        CACHE["~/.cache/alpha-tmux/highlights.yaml"]
    end

    LOOP --> UI
    LOOP --> ACT
    LOOP --> PLUGINS
    MENU --> MENUCFG
    MENU --> PLUGINS
    PLUG --> CATCFG
    ACT --> CFG
    UI --> CFG
```

## 2. Utility Library Dependency Graph (`scripts/utils/`)

```mermaid
flowchart LR
    ERRORS["errors.sh"]
    STEPPER["stepper.sh"]
    STACK["Stack.sh"]
    CLOCK["clock.sh"]
    NAV["navigator.sh"]

    PATH["pathfinder.sh"] --> ERRORS
    YQ["yqtools.sh"] --> ERRORS
    ICONS["icons.sh"] --> YQ
    NERDS["nerds.sh"] --> YQ

    PROF["profiler.sh"] --> YQ
    PROF --> PATH
    PROF --> STEPPER

    COLOR["colorizer.sh"] --> PROF
    COLOR --> YQ

    FMT["formats.sh"]
    BOX["boxer.sh"] --> FMT
    BOX --> COLOR
    GRID["render_grid.sh"] --> BOX

    GIT["gitools.sh"] --> YQ
    GIT --> ERRORS
    GIT --> FMT

    LS["list_sessions.sh"] --> COLOR
    LS --> YQ
    LS --> ICONS
    LS --> PROF

    POPBASE["pop/pop_base.sh"] --> COLOR
    POPBASE --> NAV
    POPBASE --> FMT
    PU["pop/pu_*.sh"] --> POPBASE
    POP["pop.sh"] --> POPBASE
    POP --> PU

    PKG["pkgman.sh"] --> FMT
    PKG --> PROF
    PKG --> POP
    PKG --> COLOR

    PTOOLS["plugtools.sh"] --> YQ
    PTOOLS --> STEPPER
    PTOOLS --> PKG

    DISP["dispatch.sh"] --> STACK
    DISP --> YQ
    DISP --> PROF
    DISP --> PTOOLS
```

## 3. Main Event Loop & Render Sequence

```mermaid
sequenceDiagram
    participant User
    participant EventLoop as io-loop.sh
    participant Menus as ui/menus.sh
    participant Plugs as utils/plugtools.sh
    participant Boxer as utils/boxer.sh
    participant Clock as utils/clock.sh
    participant Nav as utils/navigator.sh

    EventLoop->>Menus: menus(current_menu, trail, depth, selected)
    Menus->>Menus: scan YAML and inject main_menu plugins
    EventLoop->>Plugs: unit mid-left and mid-right
    Plugs-->>Boxer: boxer() queues unit boxes
    EventLoop->>Boxer: flush_boxes()
    EventLoop->>Plugs: unit pre-foot
    EventLoop->>Clock: clock_timeout()
    EventLoop->>Nav: cap_key(pressed, timeout)
    User-->>Nav: Keypress or TIMEOUT
    alt TIMEOUT
        EventLoop->>Clock: clock_tick()
        Clock-->>EventLoop: dirty=0 sets refresh=2
    else Navigation keys
        EventLoop->>Nav: grid_nav() sets refresh=0
    else Action or YAML Submenu
        EventLoop->>Menus: load_button(pressed)
        Note over EventLoop: Push YAML onto Stack or eval comm
    end
```

## 4. Core Schemas & Contracts

```mermaid
classDiagram
    class MenuYAML {
        +string title
        +Column[] columns
    }
    class Button {
        +string name
        +string icon
        +string comm
        +string if
        +string alt
        +string msg
        +string alt_comm
        +bool stay
    }
    class PluginYAML {
        +string name
        +string title
        +string icon
        +string enabled
        +string unit
        +bool only_main
        +string start
        +string draw
        +string ui
        +string main_menu
        +int menu_col
        +Option[] options
    }
    class CatalogYAML {
        +CatalogEntry[] installed
        +CatalogEntry[] available
    }
    class BlueprintYAML {
        +string name
        +string created
        +string root
        +Window[] windows
    }

    MenuYAML "1" *-- "*" Button
    CatalogYAML "1" o-- "*" PluginYAML : manages
```
