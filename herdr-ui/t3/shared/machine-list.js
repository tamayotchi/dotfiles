import { shared } from "herdr";
import { KEY } from "./store.js";

export function machinePrefs() {
  const prefs = shared(KEY.machineList);
  return { order: Array.isArray(prefs?.order) ? prefs.order : [], disabled: Array.isArray(prefs?.disabled) ? prefs.disabled : [] };
}

// Keep known machines in their saved slots; append newcomers in the original local-first, alphabetical order.
export function orderedMachines(names, order) {
  const rest = new Set(names), saved = order.filter(name => rest.delete(name));
  if (rest.delete(null)) saved.push(null);
  return [...saved, ...[...rest].sort()];
}
