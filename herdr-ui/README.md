# Herdr desktop UI

Portable config for `herdr-app`, saved from `~/.config/herdr-app/`.
The terminal UI config lives separately in `../herdr-tui/`.

## Personal T3 layout (live)

Edit `t3/` here, not `~/herdr-t3` (the earlier standalone clone). The source is vendored from JinJieBeWater/herdr-t3 `f23efd3`, with a right-side Agents tree and a **Spaces | Inbox** switch above the left sidebar. Click either label or press **backtick, then `i`** to toggle. Spaces is the default. Clicking **New space** in the Inbox switches the left sidebar to Spaces so you can see the space you just created. If a machine picker opens, the sidebar waits until you choose a machine.

Hover a finished agent card in Inbox and use **Close** (×) to close that agent's pane instead of moving its card to Settled. Snooze, the separate Settle menu/shortcut, and Clean up remain available. **New tab in…** lists open spaces only; this layout does not bookmark project folders when you use them.

On this machine `~/.config/herdr-app/keys.json` points to `herdr-ui/keys.json` (personal and T3 bindings merged); `layouts/herdr-t3.{json,svg}` point into `t3/layouts/`. Installed T3 mod files are **hard links** into `t3/mods/` because Herdr does not reliably load mod-local SVGs through symlinks. Edits in place share an inode. After a Git checkout, atomic save or new file, refresh the mod links from `~/dotfiles/herdr-ui` (same filesystem required):

```bash
app="${HERDR_APP_HOME:-$HOME/.config/herdr-app}"
find "$PWD/t3/mods" -type f ! -name 'check*.cjs' ! -name gpui-kit.d.ts ! -name jsconfig.json -print0 |
  while IFS= read -r -d '' src; do
    dst="$app/${src#"$PWD/t3/"}"
    mkdir -p "$(dirname "$dst")"
    [[ "$src" -ef "$dst" ]] || ln -fT "$src" "$dst" || exit 1
  done
```

After editing a linked mod, tell the running app to reload it. A save through a hard link in dotfiles may not emit an event in the **installed** directory that Herdr watches. After refreshing links if needed, run `touch ~/.config/herdr-app/mods/<changed-mod>/main.js` using the **installed path**, then `herdr-app status`. `herdr-app check` validates on-disk files; it doesn't reload the window.

Keep custom T3 bindings in both `t3/keys.json` and the merged `keys.json`. Don't run upstream `update.sh` against this linked install: it replaces the links. On a new machine back up existing files, merge shortcuts, link the merged keys and the two layout files, then apply the mod links above. Herdr owns the rest of the app home, including session state.

## Mouse pointer trail (Hyprland desktop)

`mouse-trail/trail.py` draws a short blue trail over the focused Herdr App window. It follows the mouse, not the terminal text cursor. The GTK layer-shell surface has an empty input region and never takes keyboard focus. It hides when the trail fades and stops sampling the pointer when another app is focused.

The linked systemd user service starts with the graphical session. Disable it with `systemctl --user disable --now herdr-mouse-trail.service`; enable it from this folder with `systemctl --user enable --now "$PWD/mouse-trail/herdr-mouse-trail.service"`. The unit expects this checkout at `~/dotfiles`. Requires GTK 3, gtk-layer-shell, python-gobject and python-cairo. Restart just this service to apply changes to the helper.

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
| `b` | Toggle left sidebar |
| `c` | New tab |
| `,` / `.` | Previous / next tab |
| `[` / `]` | Previous / next space |
| `t` | New space |
| `Shift+D` | Close space |
| `x` | Ask before closing the current tab in T3, even an idle tab. Esc or Cancel keeps it open. |
| `Shift+X` | Close tab |
| `Shift+R` | Rename tab |
| `h/j/k/l` | Focus left/down/up/right |
| `\|` / `-` | Split right/down |
| `f` | Zoom pane |
| `Alt+g` | Lazygit popup (90% width/height) |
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
