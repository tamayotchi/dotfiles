# Pi config

This directory mirrors the safe, versioned parts of `~/.pi`.

## Versioned here

- `package.json` -> local Pi package manifest
- `extensions/` -> custom extensions
- `themes/` -> custom themes / UI colors
- `skills/` -> custom skills
- `prompts/` -> prompt templates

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
