# Feature team

Pi leads in the current chat. Run `/reload` then `/feature <task>` inside a Herdr App project terminal. With no task it asks and waits. Approval of the plan starts the builder, followed by independent review, playtesting and copy as needed. This is an adaptation of [Codez's T3 workflow](https://x.com/0xCodez/status/2124586834072330269), not a T3 or Grok Bot installation.

`../pi/prompts/feature.md` is loaded by the personal Pi package (`~/.pi` links to `dotfiles/pi`). No per-project team file or extra prompt symlink is needed. To install the hc roles on another machine with this checkout layout, run the following **only if the destination does not already exist**:

```sh
base=${XDG_CONFIG_HOME:-$HOME/.config}/herdr-core
mkdir -p "$base"
ln -s "$HOME/dotfiles/herdr-core/templates" "$base/templates"
hc templates
```

The filename is the role name. Edit `command:` in a template to switch its installed interactive harness or model. Defaults: dispatcher/playtester/copywriter use Pi, builder uses Codex, reviewer uses Claude Code. Keep the PATH prefix in `command:`: the Mac's background core does not inherit its interactive shell's Homebrew or `~/.local/bin` paths. For a specific Pi model, run `pi --list-models` on the worker machine and append e.g. `--provider openai-codex --model gpt-6.2-astra --thinking medium` after `exec pi`. Without model flags the worker uses that machine's Pi default. Changes apply on the next launch. Each CLI needs its usual login and Herdr status integration. On a remote machine install the templates there as well. The dispatcher only returns briefs for input you supply; it does not subscribe to external services.

Use `/feature` in your **existing** chat: that session is the lead; there is no separate lead template. When assigning a worker from an agent terminal, put the parent's expanded `$HC_TERMINAL_ID` in the brief; the worker's own ID is different. Inspect any undelivered first message or trust prompt with `hc read <id>` before retrying.
