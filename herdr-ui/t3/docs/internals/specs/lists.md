# Lists: Spaces and Agents

Geometry, constants and edge rules of Lists (`t3-spaces`, `t3-agents`). The [RECIPE](../../../RECIPE.md) says what Lists shows and how it behaves; shared sizes are in [t3-tokens](../t3-tokens.md); hover details and space marks are in [sidebar](sidebar.md).

## Headings

The personal layout puts Spaces on the left and Agents in the right panel. Both headings are 32px tall with 28px controls. The open space count excludes Home and disabled machines. Agents counts top-level rows, including those in folded groups. The sort label and chevron form a single button.

## Spaces

- Below the 4px gap, rows are 32px high and 1px apart, with 8px padding and a 10px gap. Names take the space beside the 16px mark, capped at 150px only when Git details need room. The active space gets a 3px accent bar. Only blocked spaces get a status mark, a 14px `!`.
- While Spaces stays hidden, poll for machine changes and visibility without copying the space or pane lists. Refresh repository facts on return.
- With more than one machine, group by machine; an empty machine gets a `New space here` row. Right-click any heading (including a sleeping machine) to move it one slot up or down or disable/enable it. Disabled headings keep their slot, show `Disabled` instead of controls and skip repository polling. The last disabled local heading remains available even if every remote disappears. Enabled machines retain New space here when connected and Connect when rebuilt.
- Connect keeps its machine-specific accessibility label; no tooltip repeats the row's machine name. A rebuilt machine's Connect runs `hc machine rm`, then `hc machine add`.
- When `hc machine ls --json` reports `keeps_running_after_logout === false`, the machine heading keeps its connection dot and adds a `blocked` circle-alert after it: a 20px micro row button with a 12px icon, using `trigger()` and its tooltip/focus handling. Its label says agents stop when you disconnect and offers the fix. Clicking opens the shipped `machine-add` dialog (width 560), never runs `sudo`, and never folds the heading. The modal covers the button, so the trigger keeps no popup-open stamp. True or a missing field shows nothing; the report needs remote herdr-core 0.1.21+. The next machine refresh removes the warning after repair.
- Git facts only when unusual: `repo · branch ↑2 ↓1`, leaving out `main` and `master`. Reads are read-only `git status` and `git rev-parse` with `--no-optional-locks -c core.fsmonitor=false`, without untracked scans, on place, command, turn or reconnection changes, with a slow foreground fallback. Machines come from `hc machine ls --json`.
- A local repository's pending folder watch is cancelled as soon as no space uses it, and every watch is released when the view closes. A late event or read cannot restart a released watch. Git probes still have a 60-second foreground fallback; remote repositories use no local watch.
- Worktrees nest under their repository with tree lines. Fold state is kept per repository.
- With the checkout closed, two or more worktrees sit under a dim synthetic checkout at the first worktree's old position; a single one stays a plain `repo · branch` row. Clicking the synthetic checkout opens it once with `space.new`, replacing the row without moving the group; a bare repository folds instead.
- The viewed worktree stays outside a fold and out of its hidden count.

### Space dragging

- Drag 6px to reorder within the space's machine. A checkout moves with its expanded worktrees; a worktree moves only among its siblings.
- The lifted row is `selected` with a shadow, with an insertion gap. Release commits with `space.move`, holding the intent until the model echoes it. Esc or leaving cancels.
- The gap names a side of a group (or a sibling), not a model index. A checkout opening at a synthetic row keeps that gap meaningful; a vanished or no longer legal boundary cancels the drop. Release counts current folded members and Home, not synthetic rows.
- Drops wait for pending automatic moves to echo or time out before translating the gap into a host index. Both types of move use the same current order; once settled, number and previous/next space keys follow the full row order, including folded worktrees but not Home.

## Agents

- Rows 36px, radius 6, 1 apart, padding 8, gap 10, a 16px program slot.
- Viewed, blocked and unread agents use the foreground. Working rows use muted text at full opacity.
- Before the status, time in state (`<1m`, `5m`, `3h`, `2d`, 12px). Hover cross-fades it to a pin control over 150ms.
- No inline machine mark: the hover details card carries it.
- With no space header above the row (sorted by priority, or pinned), the space's name follows the agent's, dim 12px, only where it fits whole; short of room it isn't drawn and the name takes the width.

### Sorting and groups

- Sort by space or by priority. Both sorts omit agents and sub-agents on disabled machines, including pinned agents, without changing their pins. Collapsing a machine in Spaces does not filter Agents.
- Priority headers use the Inbox shelves’ 32px height and count badges. Needs you uses foreground text with a blocked tint behind the count. Space headers have 8px above, a 16px mark, the medium name and a right-click menu.
- A closed group shows its hidden count and urgency mark, and keeps the viewed row outside the fold.
- Each draw or one-second tick observes the current agents, terminals and pins (`observe`): it updates history and drops fold choices and pins for ended agents on machines it has heard from. With Lists selected or Agents docked alone, shown or hidden, it then groups, and the same group member order feeds both `setAgentOrder` and `t3-agents.rows`. Behind the Inbox the tick stops after observing: nothing is sorted, grouped or published.
- Next and Previous include members of closed groups. A hidden sub-agent maps to its nearest listed ancestor. A focused terminal takes precedence over the host’s fallback agent. A mod pane can only select an agent in its own tab.
- The sort menu hangs right-aligned 4px below its button, fades in over 150ms, 28px rows; the same button closes it.
- Motion is the Inbox's ([inbox](inbox.md#motion)) for sorting and folding; fold chevrons cross-fade their direction.

### Sub-agents

- Sub-agents start expanded. A 24px Hide N or Show N button precedes the time. The parent icon toggles the same fold.
- A first-level sub-agent's row is 28 in, each level below 20 further. Status marks sit in a 20px column on every row.
- Tree lines are 1.5 wide and run down the parent icon's centre, 15.25 from the row's edge (a level down, 35.25). A middle child's line runs on; a last child's turns in: 9.75 long, 6 radius, ending 4 before the child's icon. Worktrees under a checkout use the same lines, their icon 20 in, level with a sub-agent's.
- Blocked or errored sub-agents still show one step in while folded.
- A sub-agent with its own pane appears once, under its parent, unless pinned.
- When the row standing for the agent in view changes (its own row, else its sub-agent row, else the lit ancestor), the next frame scrolls it just into view, only while Lists shows in the active window. A row under the pointer isn't scrolled to, and a wheel turn cancels a pending reveal. Windowed, the list moves its top; shorter, its scroll box scrolls to the row.
- A folded sub-agent in view lights its parent. Reading a viewed done agent changes its mark to Idle but keeps it in Done until left.
- Fold state of ended agents is dropped.

### Clicks and pins

- A top-level row runs `agent.focus`; a sub-agent row peeks (`terminal.peek`).
- Pin buttons share the Inbox's pins (`shared/pins.js`) and end Snooze; unpin uses the global Undo notice.
- Settled and snoozed agents keep their order and working mark in Lists; only unread done is suppressed. There is no Settled group here.
