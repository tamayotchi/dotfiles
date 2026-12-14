# Herdr desktop UI

Portable config for `herdr-app`, saved from `~/.config/herdr-app/`.
The terminal UI config lives separately in `../herdr-tui/`.

## Personal T3 layout (live)

Edit the [vendored T3 layout](t3/) here. It started from JinJieBeWater/herdr-t3 `f23efd3`. The older `~/herdr-t3` clone is separate.

- **Spaces** opens first. Click **Spaces** or **Inbox**, or press backtick then `i` to switch. Tabs and **+** stay in place. An accent bar marks the current space. A **!** marks a space that needs you. A single pane skips a title already shown in its named tab.
- **Inbox** highlights cards that need attention. Hover a finished card and click **×** to close its pane. Settle and Snooze remain available separately. **New space** switches to Spaces once you choose a machine. **New tab in…** lists only open spaces and saves no bookmarks.
- **Agents** shares the right panel with Herdr’s **Files** and **Changes**. Open it with backtick then `g` then `a`. Click the sort label to switch between priority and space. Subagents start expanded. Use **Hide N** or **Show N**, click a name to preview the terminal, or click **×** to request a stop. Cancel is selected by default. Hiding the panel leaves agents running.
- **Machines** appear as headings when a remote is present. Click a heading to fold its spaces. Right-click to move it up or down, disable it, or enable it again. Disabling hides that machine’s spaces, cards, search results and agents, including pins and subagents. Its heading remains available. Herdr remembers the choice and keeps the connection and processes running.
- **Changes** shows a selected file’s Git diff. **Lazygit** opens a keyboard-focused terminal peek in the same folder on the same machine, including `mac`. Press `q` to quit and return. A close shortcut dismisses the peek and leaves Lazygit ready to resume in that folder.
- The bottom-left gear opens **Herdr Settings** beside **Clean up**. Open T3 settings with `cmd-shift-,`.

### Linked installation

On this machine `~/.config/herdr-app/keys.json` points to `herdr-ui/keys.json` (personal and T3 bindings merged); `layouts/herdr-t3.{json,svg}` point into `t3/layouts/`. Installed T3 mod files are **hard links** into `t3/mods/` because Herdr does not reliably load mod-local SVGs through symlinks. Edits in place share an inode. After a Git checkout, atomic save or new file, refresh the mod links from `~/dotfiles/herdr-ui` (same filesystem required):

```bash
app="${HERDR_APP_HOME:-$HOME/.config/herdr-app}"
find "$PWD/t3/mods" -type f ! -name 'check*.cjs' ! -name gpui-kit.d.ts ! -name jsconfig.json -print0 |
  while IFS= read -r -d '' src; do
    dst="$app/${src#"$PWD/t3/"}"
    mkdir -p "$(dirname "$dst")"
    [[ "$src" -ef "$dst" ]] || ln -f "$src" "$dst" || exit 1
  done
```

After editing a linked mod, tell the running app to reload it. A save through a hard link in dotfiles may not emit an event in the **installed** directory that Herdr watches. After refreshing links if needed, run `touch ~/.config/herdr-app/mods/<changed-mod>/main.js` using the **installed path**, then `herdr-app status`. `herdr-app check` validates on-disk files; it doesn't reload the window.

Keep custom T3 bindings in both `t3/keys.json` and the merged `keys.json`. Don't run upstream `update.sh` against this linked install: it replaces the links. On a new machine back up existing files, merge shortcuts, link the merged keys and the two layout files, then apply the mod links above. Herdr owns the rest of the app home, including session state.

## Included

- `keys.json`: desktop shortcuts and native backtick key sequences.
- `settings.json`: fonts, terminal metrics, zoom and sounds.
- `layouts/tamayotchi.json` and preview: personal layout.
- `mods/tama-*/`: personal command palette, lazygit popup,
  quiet toasts, spaces, agents, tabs and pane headers, plus their assets.

Herdr supplies the remaining mods, icons and themes. These copies were based on
Herdr 0.1.16; validate them after upgrading. Do not overwrite the shipped mods.

No sessions, terminal contents, sockets, logs, telemetry, backups, generated API
files, or app-owned `shared.json`, `view.json`, and layout click state are saved.
The active layout and per-space open panels are therefore not restored automatically.

## Prefix shortcuts

Press backtick, release, then:

| Key | Action |
| --- | --- |
| `?` | All commands, with your prefix bindings shown first |
| `b` (also `e` in T3) | Toggle left sidebar |
| `Shift+E` | Toggle right panel in T3 |
| `c` | New tab |
| `,` / `.` | Previous / next tab |
| `i` | Switch between Spaces and Inbox in T3 |
| `1` / `2` | Show Spaces / Inbox in T3 (also opens a hidden left sidebar) |
| `[` / `]` | Previous / next Inbox entry while Inbox is selected in T3; otherwise previous / next space |
| `t` | New space |
| `Shift+D` | Close space |
| `x` | Ask before closing the current tab in T3, even an idle tab. Esc or Cancel keeps it open. |
| `Shift+X` | Close tab |
| `r` | Rename the current tab |
| `Shift+R` | Rename the current space |
| `h/j/k/l` | Focus left/down/up/right |
| `\|` / `-` | Split right/down |
| `Shift+F` | Zoom pane |
| `g` then `g` (or `Alt+g`) | Open Lazygit with keyboard focus; no click needed |
| `g` then `c` | Show the Changes tab in T3 |
| `g` then `a` | Show the Agents tab in T3 |
| `f` then `f` | Show the Files tab in T3 |
| backtick | Type a literal backtick |
| `Escape` | Cancel prefix |

Backtick combinations use Herdr/GPUI's native key sequences in `keys.json`
(for example, backtick then `c` runs `tab.new`). No prefix mod, popup, focus transfer or
banner is created. `q` completes a no-op sequence: settings and mods already
reload automatically when saved. Other desktop shortcuts remain available.
The personalized palette reads the actual bindings from `keys.json` and prefers
backtick sequences over alternative desktop shortcuts.

The personal layout adds status dots, pane labels, quiet toasts and sidebar
`j/k` navigation. The personal command palette initializes priority sorting and skips onboarding
once on each new installation. Sounds are configured independently of toasts.
The TUI's experimental pane-history option has no desktop equivalent.

## Mac: live personal links

On the Mac, `keys.json`, `settings.json`, `layouts/tamayotchi.{json,svg}`, and the `mods/tama-*` directories are symlinks to their matching paths under `~/dotfiles/herdr-ui/`. Pulling updates changes those installed files. When adding a personal link, first move any existing destination into a dated backup, preserving its relative path; stop if the backup fails. Link only these personal paths, never the whole app home. The optional `herdr-t3` layout uses the separate T3 mod hard links described above. Installing a layout does not require making it active.

## Manual restore

This repository has no automatic installer. Install and start Herdr once so it
creates its shipped files, then review and back up the destination before copying.
For a custom `HERDR_APP_HOME`, use that directory instead of `~/.config/herdr-app`.

```bash
cd ~/dotfiles
backup="$HOME/.local/state/herdr-ui-backups/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"
cp -a ~/.config/herdr-app "$backup/"

# These replace only the saved personal config files, not the whole app home.
cp herdr-ui/{keys.json,settings.json} ~/.config/herdr-app/
cp herdr-ui/layouts/tamayotchi.{json,svg} ~/.config/herdr-app/layouts/
for dir in herdr-ui/mods/tama-*; do
  mkdir -p "$HOME/.config/herdr-app/mods/${dir##*/}"
  cp -a "$dir/." "$HOME/.config/herdr-app/mods/${dir##*/}/"
done

for dir in ~/.config/herdr-app/mods/tama-*; do
  herdr-app check "$dir" || break
done
herdr-app status
```

After successful checks, optionally select the personalized layout:

```bash
herdr-app do layout.switch --name tamayotchi
```

The prefix bindings also work in the stock Herdr layout; appearance customizations
apply only in `tamayotchi`. Open backtick then `?` once after restoring to
initialize the shared preferences. No application restart is needed.

## Saving later edits

Except for the linked T3 setup and merged keys described above, these are snapshots, **not symlinks**. Copy changed personal files back here when
wanted, review `git diff`, and omit generated `*.d.ts` / `jsconfig.json` files.
Do not sync or symlink the entire app home: Herdr owns much of its contents and
rewrites shipped files on startup. The local `.gitignore` keeps only the selected
portable paths eligible for tracking.
