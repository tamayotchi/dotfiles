# Pi config

This directory mirrors the safe, versioned parts of `~/.pi`.

## Versioned here

- `package.json` -> local Pi package manifest
- `extensions/` -> custom extensions
- `themes/` -> custom themes / UI colors
- `skills/` -> custom skills
- `prompts/` -> prompt templates

## Omarchy Pi bundle on Linux and macOS

[`vendor/omarchy/pi`](vendor/omarchy/pi) mirrors the entire installed `/usr/share/omarchy/default/agents/pi` directory: `web_search`, `web_fetch`, the new-session backdrop, the footer, the package manifest, and their helpers. Initial snapshot: [Omarchy v4.6.0](https://github.com/omacom/omarchy/tree/v4.6.0/default/agents/pi), [MIT license](vendor/omarchy/LICENSE). This is a mirror, not a place for local edits. It contains no agent credentials or sessions.

**Linux (Omarchy):** Pi already loads the system bundle. Do not link the mirror here. To keep the repo current, install the post-update hook once (already installed on the original Linux machine):

```sh
omarchy hook install post-update "$HOME/dotfiles/pi/scripts/sync-omarchy-pi"
```

After `omarchy update`, changed, added, and removed upstream files appear in the working tree. Nothing is staged, committed, or pushed. For package updates outside that command, run `~/dotfiles/pi/scripts/sync-omarchy-pi` manually. Review with `git -C ~/dotfiles status --short -- pi/vendor/omarchy` and `git -C ~/dotfiles diff -- pi/vendor/omarchy`. Reinstall the hook if its script changes (Omarchy installs a copy).

**Mac (one-time setup):** Pull the repo and use a matching Pi version (tested with Pi 1.8.0 on Linux). If `pi list` shows `npm:pi-web-access`, remove it with `pi remove npm:pi-web-access`. If you installed the earlier search-only link, remove just that symlink (`unlink ~/.pi/agent/extensions/omarchy-web-search`). With no existing entry named `omarchy` in that directory:

```sh
mkdir -p ~/.pi/agent/extensions
ln -s "$HOME/dotfiles/pi/vendor/omarchy/pi" "$HOME/.pi/agent/extensions/omarchy"
```

Restart Pi or type `/reload`. Future updates only need a `git pull` and `/reload`. Web search uses Exa over HTTPS by default (no key required). For PDF text extraction with `web_fetch`, optionally install `pdftotext` via `brew install poppler`. The backdrop appears in an empty interactive session; the footer is below the input box.

## Subagents

Run Pi inside Herdr App and ask it to delegate, or use `/skill:subagent <task>`. The [subagent skill](skills/subagent/SKILL.md) reads the installed Herdr Core manual (`hc --skill`) on demand. Helpers run as interactive Herdr terminals and report back to the parent. No tmux, Pi extension, or CLI symlink is needed.

## Worktree jumps in Herdr App

Use `/worktree-jump new fix-login` to continue this conversation in a new worktree or `/worktree-jump main` to return to the primary checkout. See [usage and recovery](extensions/herdr-worktree-jump/README.md).

## Intentionally not versioned

Machine-local settings, runtime files, and secrets are ignored, including:

- `agent/` -> Pi-managed settings, keybindings, installed packages, sessions, and secrets
- `exa-usage.json`
- `web-search.json`

## Notes

The old standalone `pi-workspace` repo is replaced by the `pi/` folder in the main dotfiles repo.
