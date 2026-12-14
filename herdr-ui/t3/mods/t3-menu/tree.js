// Only terminals() distinguishes a failed turn from a blocked one.
export const ownStatus = (word, address, all) => (byParent(all).at.get(address)?.status === "error" ? "blocked" : word);

// Index each terminals() snapshot once. Exited terminals still have an address.
const indexes = new WeakMap();
function byParent(all) {
  const saved = indexes.get(all);
  if (saved) return saved;
  const kids = new Map(), at = new Map();
  for (const k of all) {
    if (!at.has(k.address)) at.set(k.address, k);
    if (k.state !== "live") continue;
    const list = kids.get(k.parent);
    if (list) list.push(k); else kids.set(k.parent, [k]);
  }
  const ix = { kids, at };
  indexes.set(all, ix);
  return ix;
}

export const terminalByAddress = (all) => byParent(all).at;

// Herdr's fallback agent can be in a different tab. A mod pane only stands for an agent beside it.
export function agentTarget(f, every) {
  if (!f?.pane) return f?.agent ?? f?.terminal;
  if (f.terminal) return f.terminal;
  const here = every.filter(a => a.tab === f.tab);
  return (here.find(a => a.address === f.agent) ?? here[0])?.address;
}

export function listedAncestor(address, byAddress, listed) {
  const seen = new Set();
  while (address && !seen.has(address)) {
    if (listed.has(address)) return address;
    seen.add(address);
    address = byAddress.get(address)?.parent;
  }
  return null;
}

// Only a sub-agent with a pane reports its unread state through agents().
export const kidStatus = (k, listed) => {
  if (k.status === "error") return "error";
  const s = listed.get(k.address) ?? k.status;
  return s === "done" && !listed.has(k.address) && Number(k.labels?.["herdr.seen"]) >= k.turn ? "idle" : s;
};

// A shell between agents is transparent. Before a program's first report its agent flag counts.
export function agentKids(all, addr, seen = new Set(), out = []) {
  for (const k of byParent(all).kids.get(addr) ?? []) {
    if (seen.has(k.address)) continue;
    if (k.status != null || k.program?.agent) out.push(k);
    else { seen.add(k.address); agentKids(all, k.address, seen, out); }
  }
  return out;
}

// Only visible trees need branch guides. Status checks collect the same terminals in depth-first order.
function walkKids(all, addr, lead, seen = new Set(), out = []) {
  if (!byParent(all).kids.has(addr) || seen.has(addr)) return out;
  seen.add(addr);
  const kids = agentKids(all, addr, seen);
  kids.forEach((k, i) => {
    const last = i === kids.length - 1;
    out.push(lead ? { k, depth: lead.length, lines: [...lead, last ? "└" : "├"] } : k);
    walkKids(all, k.address, lead && [...lead, last ? "" : "│"], seen, out);
  });
  return out;
}

export const kidTree = (all, addr) => walkKids(all, addr, []);
export const descendants = (all, addr) => walkKids(all, addr, null);

// A blocked child takes priority over the parent's unread reply. A working one waits behind it.
export function treeStatus(own, kids) {
  if (own == null) return own;
  if (own === "blocked" || kids.includes("blocked")) return "blocked";
  return own !== "done" && kids.includes("working") ? "working" : own;
}

// The label can outlive the settled turn while the Inbox catches up.
export function stillSettled(k, word, kids) {
  const label = k?.labels?.settled;
  if (!label) return false;
  const busy = (s) => s === "working" || s === "blocked";
  return !busy(word) && !kids.some(busy) && (k.turn ?? 0) <= Number(label.split(":")[1]);
}

export function notNews(k, word, kids) {
  return stillSettled(k, word, kids) || Number(k?.labels?.snoozed) > Date.now();
}

export function subAgents(agentList, all, listed = new Map(agentList.map(a => [a.address, a.status]))) {
  return addr => descendants(all, addr).map(k => {
    const state = kidStatus(k, listed);
    return state === "error" ? "blocked" : state;
  });
}
