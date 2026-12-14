// A lone agent inherits its named tab. Peers prefer their own titles and sub-agents never inherit.
import { terminals, spaces, shared, agents } from "herdr";
import { terminalByAddress } from "./tree.js";

const clean = (s) => (s ?? "").replace(/^[^\p{L}\p{N}]+/u, "").trim();
// A terminal can keep the title of a previous program.
function liveTitle(title, key, folder) {
  const text = clean(title);
  if (text.startsWith("OC | ")) return key === "opencode" ? text.slice(5) : "";
  if (!text.startsWith("π - ")) return text;
  if (key !== "pi") return "";
  const session = text.slice(4);
  return folder && session.endsWith(` - ${folder}`) ? session.slice(0, -folder.length - 3) : session;
}

// What a pane runs, for its icon: its program, or for a mod pane what its mod gives in shared("<mod>.program") ({ icon, tint }).
export const programOf = (x) => x.mod ? shared(`${x.mod}.program`) ?? null : x.program;

// What a mod pane reports of its tab in shared("<mod>.status"), as the word an agent would.
export const modStatus = (x) => shared(`${x.mod}.status`)?.[x.tab] ?? null;

// Whether `address` has a live agent ancestor (through any live intermediate shells), using a `Map<address, terminal>`.
export function isSubAgent(address, byAddress) {
  let parent = byAddress.get(address)?.parent;
  if (!parent) return false;
  const visited = new Set([address]);
  while (parent && !visited.has(parent)) {
    const k = byAddress.get(parent);
    if (k?.state !== "live") return false;
    if (k.status != null || Boolean(k.program?.agent)) return true;
    visited.add(parent);
    parent = k.parent;
  }
  return false;
}

// Use the caller's snapshot where available. Every host read copies a whole list.
/** @param {{ terminals?: any[], spaces?: any[], agents?: any[] }} [held] */
export function namer({ terminals: all = terminals(), spaces: sp = spaces(), agents: every = agents() } = {}) {
  const term = terminalByAddress(all), tabs = new Map();
  for (const s of sp) for (const c of s.tabs) tabs.set(c.id, { name: c.named && c.name, space: s.name, leads: 0 });
  for (const a of every) {
    const tab = tabs.get(a.tab);
    if (tab?.name && !isSubAgent(a.address, term)) tab.leads++;
  }
  return (x) => {
    // A mod pane goes by the title its mod gives it in shared("<mod>.titles"), keyed by its tab; else its folder name.
    if (x.mod) return shared(`${x.mod}.titles`)?.[x.tab] || x.title;
    const address = x.address ?? x.terminal;
    const tab = tabs.get(x.tab), k = term.get(address), key = x.program?.key;
    if (key === "pi" && k?.labels?.["pi.session"]) return k.labels["pi.session"];
    const tabName = x.status != null && tab?.name && !isSubAgent(address, term) && tab.name;
    if (tabName && tab.leads < 2) return tabName;
    // A title that only names the folder (Codex's project, Pi with no session) says what the space already does.
    const folder = (k?.cwd ?? x.cwd ?? "").split(/[\\/]/).pop();
    const live = liveTitle(x.title, key, folder);
    const telling = live && live !== x.program?.name && live.toLowerCase() !== key
      && !/^[~/]|^[A-Za-z]:\\/.test(live) && !live.includes("@") && live !== address
      && live !== folder && live !== (x.space_name ?? tab?.space);
    return (telling && live) || tabName || x.program?.name || address || "shell";
  };
}
