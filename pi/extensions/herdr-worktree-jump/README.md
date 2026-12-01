# Herdr App worktree jump

A local desktop port of the idea behind [Can Celik's pi-herdr-worktree-jump](https://github.com/ogulcancelik/pi-extensions/tree/main/packages/pi-herdr-worktree-jump). Uses `git`, `herdr-app` and `hc`, **not** the Herdr TUI server. Loaded by the dotfiles Pi package. Requires a local Herdr App pane, a saved Pi conversation, and Pi with `--fork` (tested with Pi 1.7.0).

From a repository, after `/reload`:

- `/worktree-jump new` — generate a branch from this checkout's HEAD.
- `/worktree-jump new fix-login origin/main` — choose the new branch and an existing local base ref. No fetch.
- `/worktree-jump main` — return to the repository's primary checkout, whatever its branch is called.
- Or explicitly ask Pi to jump this conversation. From outside a repo, name its path in the request.

New checkouts follow Herdr's `worktrees.directory` setting (default `~/.herdr/worktrees/<repo>/<branch>`). Uncommitted and untracked files stay where they are; nothing is stashed, merged, pushed or deleted. Returning does not remove the worktree. Existing branches/folders are not overwritten.

The app focuses a fresh Pi tab in an existing local space for the folder, or opens a new space. Pi forks the saved transcript into the destination cwd and waits there for your next prompt. Once the new Pi confirms its cwd, parent session and terminal, the source Pi exits gracefully, unless it has helpers, pending work or a draft. A source shell and the original session file are intentionally preserved. If the destination asks for project trust, review it there. If startup times out, the source stays open: inspect the destination before retrying; do not recreate a worktree that already exists.

Test the handoff without using the live desktop: `node --test jump.test.mjs` from this directory (Node with native TypeScript stripping, Git and Pi on PATH).
