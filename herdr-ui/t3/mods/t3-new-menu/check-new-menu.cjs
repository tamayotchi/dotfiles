// Loads the menu in a fake `herdr`: ordering, scrolling, and where new tabs and spaces open.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const kit = require("./check-kit.js");
const element = kit.elements(), { find } = kit;
const text = (n) => typeof n === "string" ? n : n?.items ? n.items.map(text).join(" ") : "";

let spaces, machines, panes = [], paneReads = 0, closed = 0, checking = true, notifies = 0;
let openProps = {};
const calls = [], state = {}, notifications = [];
const missingOnDisk = new Set();
let execHandler = null;
const execCalls = [];
const flush = () => new Promise((r) => setImmediate(r));
const cx = {
  notify() { notifies++; },
  stop_propagation() {},
  focus_handle: () => ({ focus() {}, is_focused: () => false }),
  spawn: (fn) => fn(cx),
};
let platform = "macos";
const context = vm.createContext({
  View: class {}, div: element, svg: element, image: element, h_flex: element, v_flex: element, Input: { new: element },
  InputState: { new: () => { const on = {}; let value = ""; return { on: (e, f) => { on[e] = f; }, value: () => value, focus() {}, set_value(v) { value = v; }, type(v) { value = v; on.change({}, cx); }, submit() { on.submit({}, cx); } }; } },
  settings: () => ({ zoom: 1 }),
  theme: () => ({ foreground: "#fff", ansi1: "#f00" }), spaces: () => spaces, machines: () => machines, panes: () => { paneReads++; return [...panes]; }, run: (name, args) => calls.push([name, args]),
  notify: (n) => notifications.push(n),
  shared: (k) => state[k], setShared: (k, v) => { state[k] = v; }, closeOverlay() { closed++; }, props: () => ({ overlay: "o", ...openProps }), window: () => ({ platform }), keys: () => [{ section: "global", keys: "cmd-n", action: "space.new" }], home: () => "/home/me",
  checking: () => checking,
  exec: async (cmd, args = [], opts) => {
    if (cmd === "sh" && args[0] === "-c" && typeof args[1] === "string" && args[1].includes("[ -d ")) {
      const folders = args.slice(3);
      execCalls.push(folders);
      if (execHandler) return execHandler(folders);
      return { code: 0, stdout: folders.filter((d) => missingOnDisk.has(d)).map((d) => `${d}\0`).join(""), stderr: "" };
    }
    throw new Error(`No icon probe in the test (${cmd} ${JSON.stringify(args)} ${JSON.stringify(opts)})`);
  },
});
const read = (file) => fs.readFileSync(path.join(__dirname, file), "utf8");
// Keep project helpers in their module scope so their private keyOf doesn't collide with tip.js.
const projects = `const { projectMark, placeOf } = (() => {
${kit.strip(read("project.js"))}
return { projectMark, placeOf };
})();`;
const src = ["color.js", "store.js", "list.js", "tip.js", "focus.js", "palette.js", "new-space.js", "main.js"]
  .map((file) => kit.strip(read(file))).join("\n").replace("export default class", "globalThis.Mod = class");
vm.runInContext(projects + "\n" + src, context);
const open = () => { const m = new context.Mod(); m.init({}, cx); return m; };
const list = (m) => find(m.render(), "new-rows");
const keysOf = (m) => list(m).items.map((n) => n.key);
const topHeading = (m) => text(m.render().items[1]);
const click = (m, id) => find(list(m), id).handlers.on_click({}, cx);
const press = (m, key, platform = false, control = false) => m.render().handlers.on_key_down({ key, modifiers: { platform, control } }, cx);
const take = () => JSON.parse(JSON.stringify(calls.splice(0)));

const local = (id, active = false) => ({ id, name: id, folder: "/home/me/" + id, machine: null, active });
const remote = (id, active = false) => ({ id, name: id, folder: "", machine: "kvm", active });
machines = [{ name: null, layout: "ready" }, { name: "kvm", layout: "ready" }, { name: "away", layout: "unavailable" }];

// The current space leads, a machine's spaces stay together, ⌘n follows what's shown.
spaces = [remote("r1"), local("a"), remote("r2", true), local("b")];
let m = open();
assert.deepEqual(keysOf(m), ["space:r2", "space:r1", "space:a", "space:b"]);
press(m, "3", true);
// A space names itself to t3-tabs, in view or not, so the Inbox bar reads the tab as something started there (`fresh`).
assert.deepEqual(take(), [["t3-tabs.new:a", null]]);
press(open(), "1", true);
assert.deepEqual(take(), [["t3-tabs.new:r2", null]]);
// A row's number reads as the platform names the key that picks it.
assert.ok(text(find(list(m), "space:a")).includes("⌘3"));
assert.equal(topHeading(m), "Spaces", "only live spaces: top heading is Spaces");
assert.equal(find(list(m), "new-projects-heading"), null, "only live spaces: no in-list Projects heading");
assert.equal(text(find(list(m), "space:a").items.at(-1)), "⌘3", "only live spaces: ⌘n sits flush right with no 20px spacer");
assert.notEqual(find(list(m), "space:a").items.at(-1)?.style?.w, 20);
platform = "linux";
assert.ok(text(find(list(open()), "space:a")).includes("Super+3"), "not a Mac's ⌘ elsewhere");
platform = "macos";

// New work doesn't start in Home, shown or not.
state["t3-tabs.home"] = "a";
assert.deepEqual(keysOf(open()), ["space:r2", "space:r1", "space:b"]);
delete state["t3-tabs.home"];

// Up and down keep the highlighted row on screen, round the ends too; six rows show.
spaces = Array.from({ length: 9 }, (_, i) => local("s" + i, i === 0));
m = open();
press(m, "up");
assert.deepEqual([m.at, keysOf(m).at(-1)], [8, "space:s8"]);
press(m, "down");
assert.deepEqual([m.at, keysOf(m)[0]], [0, "space:s0"]);
for (let i = 0; i < 6; i++) press(m, "down");
assert.deepEqual([keysOf(m)[0], keysOf(m).at(-1)], ["space:s1", "space:s6"]);
// The pointer lights a row.
find(list(m), "space:s3").handlers.on_hover(true, cx);
assert.equal(m.at, 3);
spaces = [local("a", true), remote("r1"), local("b")];
m = open();
m.spaceInput.type("kvm");
assert.deepEqual(keysOf(m), ["space:r1"], "search finds a space by its machine");
assert.equal(m.at, 0);
m.spaceInput.type("nothing");
assert.equal(list(m), null);
press(m, "down"); // no rows: nothing to reach, nothing thrown
click(open(), "space:r1");
assert.deepEqual(take(), [["t3-tabs.new:r1", null]], "another machine's space, the same");

state["t3.projects"] = [{ folder: "/old", name: "Closed project" }];
assert.ok(keysOf(open()).every(key => key.startsWith("space:")), "stale metadata cannot add rows");
spaces = [local("a", true), remote("r1"), local("b")];

// New space asks which machine; one that's away can't be picked.
m = open();
find(m.render(), "space-new").handlers.on_click({}, cx);
assert.deepEqual(take(), []);
assert.deepEqual(keysOf(m), ["machine:", "machine:away", "machine:kvm"]);
click(m, "machine:away");
assert.deepEqual(take(), []);
click(m, "machine:kvm");
assert.deepEqual(take(), [["space.new", { machine: "kvm" }]]);
m = open();
find(m.render(), "space-new").handlers.on_click({}, cx);
assert.equal(find(m.render(), "new-back").style.tab_index, 0, "Tab reaches ← Spaces");
find(m.render(), "new-back").handlers.on_click({}, cx);
assert.deepEqual(keysOf(m), ["space:a", "space:b", "space:r1"], "Back returns to the spaces");
assert.equal(find(m.render(), "space-new").style.tab_index, 0, "and New space, so the machine step is there without a mouse");
m = open();
find(m.render(), "space-new").handlers.on_click({}, cx);
click(m, "machine:");
assert.deepEqual(take(), [["space.new", { machine: "" }]], "This computer");

// The sidebar stays in Inbox while choosing a machine; show Spaces only when a valid choice creates one.
state.layout = "herdr-t3";
openProps = { pick: true };
m = open();
assert.deepEqual(keysOf(m), ["machine:", "machine:away", "machine:kvm"]);
click(m, "machine:away");
assert.deepEqual(take(), []);
click(m, "machine:kvm");
assert.deepEqual(take(), [["space.new", { machine: "kvm" }], ["layout.select", { stack: "sidebar-lists", child: "lists" }]]);
delete state.layout;
openProps = {};
assert.ok(!text(open().render()).includes("⌘N"), "no ⌘N beside a button that asks");

// On a remote space its machine is offered first; with one machine there is nothing to ask.
spaces = [local("a"), remote("r1", true)];
m = open();
find(m.render(), "space-new").handlers.on_click({}, cx);
assert.equal(keysOf(m)[0], "machine:kvm");
machines = [{ name: null, layout: "ready" }];
spaces = [local("a", true)];
m = open();
find(m.render(), "space-new").handlers.on_click({}, cx);
assert.deepEqual(take(), [["space.new", { machine: "" }]]);
assert.ok(text(open().render()).includes("⌘N"), "⌘N beside a button that does the same");

// A draw reads panes() once: each read copies every pane.
{ const drawn = open(); paneReads = 0; drawn.render(); assert.equal(paneReads, 1); }
// Its contents are there from the first frame: a fade leaves the popup blank.
assert.notEqual(typeof open().render().style.opacity, "number");
// Closing says which step it was on, for the buttons that open each to toggle.
openProps = {}; open().close();
assert.ok(state["t3-new-menu.closed"] && !state["t3-new-menu.pickClosed"]);
openProps = { pick: true }; open().close();
assert.ok(state["t3-new-menu.pickClosed"]);
openProps = {};

(async () => {
  checking = false;
  spaces = [local("a", true), local("missing"), remote("r")];
  missingOnDisk.add("/home/me/missing");
  const menu = open();
  await flush();
  assert.deepEqual(Array.from(execCalls.at(-1)), ["/home/me/a", "/home/me/missing"]);
  click(menu, "space:missing");
  assert.equal(notifications.at(-1).title, "Folder not found");
  assert.deepEqual(take(), []);
  click(menu, "space:a");
  assert.deepEqual(take(), [["t3-tabs.new:a", null]]);
  let release;
  execHandler = () => new Promise(resolve => { release = resolve; });
  const pending = open();
  click(pending, "space:a");
  pending.close();
  release({ code: 0, stdout: "" });
  await flush();
  assert.deepEqual(take(), [], "closing the menu cancels a pending selection");
  console.log("ok: live spaces, search, scrolling, folder checks and machine selection");
})().catch(e => { console.error(e); process.exitCode = 1; });
