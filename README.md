# dotfiles

Main workspace for my personal configs.

This repo intentionally does **not** include an install/bootstrap script anymore. Existing symlinks on each machine are kept as-is and should be managed manually so nothing is replaced unexpectedly.

## Layout

- `pi/` -> current `~/.pi` config/package content, excluding runtime files and secrets
  - `pi/skills/subagent` -> Pi delegation through Herdr App's `hc` CLI
  - `pi/prompts/feature.md` -> `/feature` coordinates the worker roles in your current chat
- [`herdr-core/templates/`](herdr-core/README.md) -> Herdr worker roles on each machine (`~/.config/herdr-core/templates`)
- [`Omarchy/omado/`](Omarchy/omado/README.md) -> Omado todo-list widget for the Omarchy bar, with installation instructions
- `hm/` -> small Home Assistant helper config/script from `~/hm`
- `tmux/` -> tmux config from `~/.config/tmux/tmux.conf`
- [`nvim/`](nvim/) -> Neovim configuration, tracked directly in dotfiles
- `claude/` -> Claude user settings
- `herdr-tui/` -> Herdr terminal UI config (`~/.config/herdr/config.toml`)
- `herdr-ui/` -> Herdr desktop config, personal layout and mods (`~/.config/herdr-app/`); see [restore notes](herdr-ui/README.md)
- `proxmox/` -> Terraform configuration for existing Proxmox VMs

## Clone

```bash
git clone git@github.com:tamayotchi/dotfiles.git ~/dotfiles
```

If you have an older checkout with an initialized `nvim` submodule, back up any local changes or untracked files in `nvim/`, then run `git submodule deinit -- nvim` **before** pulling this migration. Fresh clones need no submodule setup.

The `nvim/` directory follows the former repo’s `master` branch. Its separate, older `main` branch is preserved at the `nvim-legacy-main` tag.

## Manual links

There is no automatic installer. Create or update links only when you intentionally want a machine to use a config from this repo.

Current expected links:

```text
~/.pi                         -> ~/dotfiles/pi
~/hm                          -> ~/dotfiles/hm
~/.config/tmux/tmux.conf      -> ~/dotfiles/tmux/tmux.conf
~/.config/nvim                -> ~/dotfiles/nvim
```

Herdr's personal T3 desktop layout, mods and merged keys are linked from `herdr-ui/` (see its [link notes](herdr-ui/README.md)); other Herdr configs are snapshots. Renaming `herdr/` to `herdr-tui/` does **not** rename the app's `~/.config/herdr/` directory. The existing TUI config is preserved as-is; the desktop snapshot excludes generated files and session state.

Before changing a link, check what already exists:

```bash
ls -la ~/.pi ~/hm ~/.config/tmux/tmux.conf ~/.config/nvim
```

If a path already exists and points somewhere else, review it manually instead of overwriting it.
