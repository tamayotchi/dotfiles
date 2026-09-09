const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const source = fs.readFileSync(path.join(__dirname, "..", "Panel.qml"), "utf8");

// Execute the actual panel lifecycle JS against host doubles. These tests
// cover API compatibility, not QML rendering or compositor keyboard focus.
function harness(bar) {
  const calls = [];
  const pending = [];
  const root = {
    bar,
    opened: false,
    quickAddOpen: false,
    flushEdit() { calls.push("flush"); },
    controller: {
      show() { root.opened = true; calls.push("show"); },
      hide() { root.opened = false; calls.push("hide"); }
    }
  };
  const context = vm.createContext({
    root,
    flushEdit: root.flushEdit,
    Qt: { callLater(fn) { pending.push(fn); } },
    Hyprland: { focusedMonitor: { name: "HDMI-A-1" } },
    panel: { screen: { name: "HDMI-A-1" } },
    quickAddField: {
      forceActiveFocus() { calls.push("focus"); },
      selectAll() { calls.push("select"); },
      clear() { calls.push("clear"); }
    }
  });
  for (const name of ["openFromHotkey", "close", "toggle", "closeForPopoutSwitch",
    "setCenterHoverRevealSuppressed", "openQuickAdd", "closeQuickAdd"]) {
    const match = source.match(new RegExp(`    function ${name}\\([^]*?\\n    }`));
    assert.ok(match, `missing lifecycle function: ${name}`);
    vm.runInContext(match[0], context);
    root[name] = context[name];
  }
  return { root, calls, context, drain() { while (pending.length) pending.shift()(); } };
}

function facade() {
  let suppressed = false;
  return {
    get centerHoverRevealSuppressed() { return suppressed; },
    set centerHoverRevealSuppressed(_) { throw new TypeError("read-only property"); },
    setCenterHoverRevealSuppressed(value) { suppressed = value; }
  };
}

test("open and every close route work with the read-only plugin bar facade", () => {
  for (const method of ["close", "toggle", "closeForPopoutSwitch"]) {
    const bar = facade();
    const h = harness(bar);
    h.root.openFromHotkey();
    h.drain();
    assert.equal(bar.centerHoverRevealSuppressed, true);
    h.root[method]();
    assert.equal(h.root.opened, false);
    assert.equal(bar.centerHoverRevealSuppressed, false);
    assert.deepEqual(h.calls, ["show", "flush", "hide"]);
  }
});

test("closing before the deferred open callback does not re-suppress hover", () => {
  const bar = facade();
  const h = harness(bar);
  h.root.openFromHotkey();
  h.root.close();
  h.drain();
  assert.equal(bar.centerHoverRevealSuppressed, false);
});

test("legacy writable bar properties and absent bars remain supported", () => {
  for (const bar of [{ centerHoverRevealSuppressed: false }, {}, null]) {
    const h = harness(bar);
    h.root.openFromHotkey();
    h.drain();
    h.root.close();
    assert.equal(h.root.opened, false);
    if (bar && "centerHoverRevealSuppressed" in bar)
      assert.equal(bar.centerHoverRevealSuppressed, false);
  }
});

test("Quick Add uses the anchor output without private bar APIs", () => {
  const h = harness(facade());
  h.root.openFromHotkey();
  h.drain();
  h.root.openQuickAdd();
  h.drain();
  assert.equal(h.root.opened, false);
  assert.equal(h.root.quickAddOpen, true);
  assert.deepEqual(h.calls.slice(-4), ["flush", "hide", "focus", "select"]);
  h.root.closeQuickAdd();
  assert.equal(h.root.quickAddOpen, false);
  assert.equal(h.calls.at(-1), "clear");
});

test("Quick Add ignores unfocused or not-yet-attached instances", () => {
  for (const screen of [{ name: "eDP-2" }, null]) {
    const h = harness(facade());
    h.context.panel.screen = screen;
    h.root.openQuickAdd();
    h.drain();
    assert.equal(h.root.quickAddOpen, false);
    assert.deepEqual(h.calls, []);
  }
  const h = harness(facade());
  h.context.Hyprland.focusedMonitor = null;
  h.root.openQuickAdd();
  assert.equal(h.root.quickAddOpen, false);
});

test("closing Quick Add before mapping skips deferred focus", () => {
  const h = harness(facade());
  h.root.openQuickAdd();
  h.root.closeQuickAdd();
  h.drain();
  assert.deepEqual(h.calls, ["clear"]);
});
