import type { ExtensionAPI, ExtensionContext } from '@earendil-works/pi-coding-agent';
import { StringEnum } from '@earendil-works/pi-ai';
import { Type } from 'typebox';
import { acknowledge, jump, receiptFlag, type Options } from './jump.ts';

export default function (pi: ExtensionAPI) {
  if (!process.env.HC_TERMINAL_ID) return;
  pi.registerFlag(receiptFlag, { type: 'string', description: 'Internal Herdr App session handoff receipt' });
  pi.on('session_start', async (event, ctx) => {
    if (event.reason === 'startup') await acknowledge(pi.getFlag(receiptFlag), ctx);
  });

  let busy = false;
  let pending: Options | undefined;
  async function perform(ctx: ExtensionContext, opts: Options) {
    if (busy) throw new Error('A worktree jump is already in progress.');
    busy = true;
    ctx.ui.setStatus('worktree-jump', 'Opening checkout in Herdr…');
    try { await jump(pi, ctx, opts); }
    catch (e) { ctx.ui.notify(String(e instanceof Error ? e.message : e), 'error'); }
    finally { ctx.ui.setStatus('worktree-jump', undefined); busy = false; }
  }

  pi.registerCommand('worktree-jump', {
    description: 'Move this conversation in Herdr App: new [branch] [base] | main',
    async handler(args, ctx) {
      const [dest, branch, base, extra] = args.trim().split(/\s+/);
      if ((dest !== 'new' && dest !== 'main') || extra || (dest === 'main' && branch)) {
        ctx.ui.notify('Usage: /worktree-jump new [branch] [base]  or  /worktree-jump main', 'info');
        return;
      }
      if (pending || busy || !ctx.isIdle()) { ctx.ui.notify('Wait for Pi to finish before jumping.', 'warning'); return; }
      await perform(ctx, { destination: dest, branch, base });
    },
  });
  pi.registerTool({
    name: 'herdr_app_worktree_jump', label: 'Jump Pi to Git worktree', executionMode: 'sequential',
    description: 'Move this saved conversation to a fresh Herdr App terminal in a new Git worktree or the primary checkout. Not a merge, file transfer or subagent.',
    promptGuidelines: ['Use herdr_app_worktree_jump only if the user explicitly asks to move this conversation. Never infer a jump from a request for isolation, a new branch or a review. Call it alone.'],
    parameters: Type.Object({ destination: StringEnum(['new', 'main'] as const), branch: Type.Optional(Type.String()), base: Type.Optional(Type.String()), label: Type.Optional(Type.String()), repo: Type.Optional(Type.String({ description: 'Only when the user names a local repo instead of the current directory.' })) }),
    async execute(_id, options) {
      if (pending || busy) throw new Error('A worktree jump is already in progress.');
      pending = options;
      return { content: [{ type: 'text', text: 'Jump requested. Opening the destination after this turn is saved.' }], details: options, terminate: true };
    },
  });
  // Fork after tool results are persisted, not in the middle of a tool call.
  pi.on('agent_settled', async (event, ctx) => {
    const opts = pending;
    pending = undefined;
    if (opts && !event.aborted) await perform(ctx, opts);
  });
}
