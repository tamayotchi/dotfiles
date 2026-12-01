---
name: subagent
description: Delegate a task to an interactive Pi helper in Herdr App, steer its work, and collect its report. Use when asked to spawn or coordinate subagents, get a second opinion, or delegate a review or investigation.
---

# Subagents in Herdr App

Check that `HC_TERMINAL_ID` is nonempty and `hc` is on PATH. If either is missing, explain that this workflow needs Pi running in a Herdr App terminal; don't fall back to tmux or the `herdr` TUI CLI.

Run `hc --skill` and follow the installed manual's delegation and reporting instructions. Prefer an interactive Pi helper unless the user asks for a different agent. Give it a bounded task, the intended working directory, and the parent's expanded terminal ID so it can report back with `hc send`. Ask it not to spawn further agents unless requested.

Use the helper's actual report, not an idle status, as the result. If it needs a permission decision, ask the user. Clean up only helpers you started, after their work is accepted.
