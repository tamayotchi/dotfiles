import { View, div } from "gpui-kit";
import { checking, focused, spaces, panes, terminals, props, hc, run, closeOverlay, theme } from "herdr";

const LABEL = "tama.lazygit.folder";
const machineOf = address => address.includes("/") ? address.split("/")[0] : null;

export default class Lazygit extends View {
  init(_props, cx) {
    this.message = "Starting Lazygit…";
    this.handle = cx.focus_handle();
    if (checking()) return;
    const focus = focused(), space = spaces().find(s => s.active);
    const pane = focus?.pane && panes().find(p => p.pane === focus.pane);
    const machine = focus?.pane === null && focus.terminal ? machineOf(focus.terminal) : space?.machine ?? null;
    const cwd = pane?.cwd || focus?.cwd || space?.folder;
    const launcher = props().overlay;
    this.handle.focus(); // Keep typing out of the chat while the terminal starts.
    if (!cwd) { this.message = "Open a repository folder first, then try again."; return; }

    cx.spawn(async cx => {
      try {
        // Closing a native peek hides it; reopening should resume it, not start another process.
        let address = terminals().find(t => t.state === "live" && t.labels?.[LABEL] === cwd && machineOf(t.address) === machine)?.address;
        if (!address) {
          const args = ["run", "--bg", "--json", "--no-parent", "--no-notify", "--rm", "--label", `${LABEL}=${cwd}`];
          if (machine) args.push("--on", machine);
          args.push("--cwd", cwd, "--");
          if (machine === "mac") args.push("/bin/sh", "-c", 'exec "${SHELL:-/bin/sh}" -lc "exec lazygit"');
          else args.push("lazygit");
          const result = await hc(args);
          if (result.code !== 0) throw new Error(result.stderr || result.stdout);
          address = JSON.parse(result.stdout).address;
          if (!address) throw new Error("Core didn't return a terminal address.");
          this.pending = address;
          // hc returns before the app necessarily knows the address. Peek needs the app's live model.
          const deadline = Date.now() + 8000;
          while (!terminals().some(t => t.address === address && t.state === "live")) {
            if (Date.now() >= deadline) throw new Error("Lazygit didn't become available. Check the repository and installation.");
            await cx.sleep(30);
          }
        }
        this.pending = null;
        closeOverlay(launcher);
        run("terminal.peek", { terminal: address }); // The native peek gives its terminal the keyboard.
      } catch (error) { this.message = String(error); cx.notify(); }
    });
  }

  async close() { if (this.pending) await hc(["kill", this.pending]); }
  render() { return div().id("lazygit-launch").track_focus(this.handle).p(12).text_color(theme().foreground).child(this.message); }
}
