import { randomUUID } from 'node:crypto';
import { watch } from 'node:fs';
import { access, lstat, mkdir, mkdtemp, readFile, realpath, rename, rm, writeFile } from 'node:fs/promises';
import { homedir, tmpdir } from 'node:os';
import { basename, dirname, isAbsolute, join, resolve } from 'node:path';
import type { ExtensionAPI, ExtensionContext } from '@earendil-works/pi-coding-agent';

export type Options = { destination: 'new' | 'main'; branch?: string; base?: string; label?: string; repo?: string };
export const receiptFlag = 'herdr-jump-receipt';
const prefix = 'pi-herdr-jump-';
const missing = (e: unknown) => (e as NodeJS.ErrnoException).code === 'ENOENT';

// A window launch reply is not proof Pi restored the conversation. Only the
// replacement runtime can acknowledge its own session header and actual cwd.
export async function acknowledge(token: unknown, ctx: ExtensionContext) {
  if (typeof token !== 'string' || !/^pi-herdr-jump-[a-zA-Z0-9]{6}$/.test(token)) return;
  const dir = join(tmpdir(), token);
  const data = { parent: ctx.sessionManager.getHeader()?.parentSession, cwd: ctx.cwd, terminal: process.env.HC_TERMINAL_ID };
  try {
    await writeFile(join(dir, 'starting'), JSON.stringify(data), { flag: 'wx', mode: 0o600 });
    await rename(join(dir, 'starting'), join(dir, 'ready'));
  } catch (e) { if (!missing(e)) throw e; } // A delayed startup after timeout is still usable.
}

async function receipt(dir: string) {
  // Subscribe before checking: the child may already be ready or may start
  // between the check and the next event. The child's rename publishes atomically.
  const signal = AbortSignal.timeout(45000);
  const events = watch(dir);
  try {
    return await new Promise<string>((ok, fail) => {
      const check = () => readFile(join(dir, 'ready'), 'utf8').then(ok, e => { if (!missing(e)) fail(e); });
      signal.addEventListener('abort', () => fail(new Error('Pi did not acknowledge startup within 45s. Check the destination tab (including any trust prompt).')), { once: true });
      events.on('change', check).on('error', fail);
      void check();
    });
  } finally { events.close(); }
}

async function worktreeDirectory() {
  const home = homedir();
  const settings = join(process.env.HERDR_APP_HOME || join(process.env.XDG_CONFIG_HOME || join(home, '.config'), 'herdr-app'), 'settings.json');
  let root = '~/.herdr/worktrees';
  try { root = JSON.parse(await readFile(settings, 'utf8')).worktrees?.directory ?? root; }
  catch (e) { if (!missing(e)) throw e; }
  if (root === '~') return home;
  if (typeof root === 'string' && root.startsWith('~/')) return join(home, root.slice(2));
  if (typeof root !== 'string' || !isAbsolute(root)) throw new Error('Herdr worktrees.directory must be absolute or start with ~/.');
  return root;
}

type Space = { id: string; folder?: string; machine?: string; tabs: { terminals: { terminal: string; sub_agents?: string[] }[] }[] };
export async function jump(pi: ExtensionAPI, ctx: ExtensionContext, opts: Options) {
  const source = process.env.HC_TERMINAL_ID;
  const session = ctx.sessionManager.getSessionFile();
  if (!source || !session) throw new Error('Start a persisted Pi session in a local Herdr App terminal first.');
  await access(session).catch(() => { throw new Error('No saved conversation yet. Complete a Pi turn first.'); });
  if (opts.destination === 'main' && (opts.branch || opts.base || opts.label)) throw new Error('Branch, base and label apply only to new worktrees.');
  const repo = opts.repo ?? '.';
  const cwd = await realpath(repo === '~' ? homedir() : repo.startsWith('~/') ? join(homedir(), repo.slice(2)) : resolve(ctx.cwd, repo));
  const run = async (command: string, args: string[]) => {
    const r = await pi.exec(command, args, { cwd, timeout: 120000 });
    if (r.code !== 0 || r.killed || r.truncated) throw new Error((r.stderr || r.stdout || `${command} failed`).trim().slice(-2000));
    return r.stdout;
  };
  const git = (...args: string[]) => run('git', args);
  const app = async (...args: string[]) => JSON.parse(await run('herdr-app', args));
  const { spaces }: { spaces: Space[] } = await app('ls');
  if (!spaces.some(s => !s.machine && s.tabs.some(t => t.terminals.some(p => p.terminal === source)))) {
    throw new Error('The calling Pi must have its own pane in the local Herdr App window.');
  }
  const top = await realpath((await git('rev-parse', '--show-toplevel')).replace(/\n$/, ''));
  const first = (await git('worktree', 'list', '--porcelain', '-z')).split('\0\0')[0].split('\0');
  if (!first[0].startsWith('worktree ') || first.includes('bare')) throw new Error('No non-bare primary checkout.');
  const main = await realpath(first[0].slice(9));
  let folder = main;
  let label = basename(main);
  if (opts.destination === 'new') {
    const branch = opts.branch ?? `pi-${randomUUID().slice(0, 8)}`;
    if (branch.startsWith('-') || branch === '@' || branch === 'HEAD') throw new Error('Invalid branch name.');
    await git('check-ref-format', `refs/heads/${branch}`);
    const commit = (await git('rev-parse', '--verify', '--end-of-options', `${opts.base ?? 'HEAD'}^{commit}`)).trim();
    const slug = branch.normalize('NFC').replace(/[^\p{L}\p{M}\p{N}._-]+/gu, '-').replace(/^-+|-+$/g, '');
    if (!slug || slug === '.' || slug === '..') throw new Error('Choose a branch name that can also name a worktree folder.');
    folder = join(await worktreeDirectory(), basename(main), slug);
    if (await lstat(folder).then(() => true, e => { if (missing(e)) return false; throw e; })) throw new Error(`Path already exists: ${folder}`);
    await mkdir(dirname(folder), { recursive: true });
    await git('worktree', 'add', '-b', branch, '--', folder, commit);
    label = opts.label || branch;
  } else if (top === main) throw new Error('Already in the primary checkout.');

  const dir = await mkdtemp(join(tmpdir(), prefix));
  try {
    folder = await realpath(folder);
    const existing = spaces.find(s => !s.machine && s.folder === folder);
    const argv = ['pi', '--fork', session, `--${receiptFlag}`, basename(dir)];
    const launch = existing ? { space: existing.id, name: `Pi · ${label}` } : { machine: '', name: label, tab: 'Pi' };
    await app('do', existing ? 'tab.new' : 'space.new', JSON.stringify({ ...launch, folder, argv, focus: true }));
    const ack = JSON.parse(await receipt(dir));
    if (ack.parent !== session || !ack.terminal || ack.terminal === source || await realpath(ack.cwd) !== folder) {
      throw new Error('Replacement session or directory could not be verified.');
    }
    // Do not end a terminal with dependent helpers or discard queued input.
    const { terminals } = JSON.parse(await run('hc', ['ls']));
    if (terminals.some((t: { parent?: string }) => t.parent === source) || ctx.hasPendingMessages() || !ctx.isIdle() || ctx.ui.getEditorText()?.trim()) {
      ctx.ui.notify(`Jumped to ${folder}. Kept source Pi open (helpers, active work or editor input).`, 'info');
    } else ctx.shutdown(); // Return to the original shell if there is one. Never kill its pane.
  } catch (e) {
    throw new Error(`Jump to ${folder}: ${e instanceof Error ? e.message : String(e)} Original session retained; inspect the checkout and Herdr before retrying.`);
  } finally { await rm(dir, { recursive: true, force: true }); }
}
