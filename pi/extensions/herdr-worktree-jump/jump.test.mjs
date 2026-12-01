import test from 'node:test';
import assert from 'node:assert/strict';
import { execFile, spawn } from 'node:child_process';
import { promisify } from 'node:util';
import { mkdtemp, mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import { randomUUID } from 'node:crypto';
import { jump } from './jump.ts';

const exec = promisify(execFile);
const extension = fileURLToPath(new URL('./index.ts', import.meta.url));

test('round trip with real Git and pi --fork; simulated Herdr desktop/core', async t => {
  const tmp = await mkdtemp(join(tmpdir(), 'jump test-'));
  const agent = join(tmp, 'pi-agent'), main = join(tmp, 'my repo'), root = join(tmp, 'work trees');
  await mkdir(main); await mkdir(agent);
  t.after(() => rm(tmp, { recursive: true, force: true }));
  const env = { ...process.env, HERDR_APP_HOME: tmp, HC_TERMINAL_ID: 'test-source' };
  const previous = [process.env.HERDR_APP_HOME, process.env.HC_TERMINAL_ID];
  Object.assign(process.env, { HERDR_APP_HOME: tmp, HC_TERMINAL_ID: env.HC_TERMINAL_ID });
  t.after(() => ['HERDR_APP_HOME', 'HC_TERMINAL_ID'].forEach((k,i) => { if (previous[i] == null) delete process.env[k]; else process.env[k] = previous[i]; }));
  await writeFile(join(tmp, 'settings.json'), JSON.stringify({ worktrees: { directory: root } }));
  const git = (...args) => exec('git', args, { cwd: main });
  await git('init', '-b', 'trunk');
  await git('-c', 'user.name=test', '-c', 'user.email=test@example.test', 'commit', '--allow-empty', '-m', 'base');
  const file = join(tmp, 'source conversation.jsonl');
  const stamp = new Date().toISOString();
  await writeFile(file, [
    { type: 'session', version: 3, id: randomUUID(), cwd: main, timestamp: stamp },
    { type: 'message', id: '11111111', parentId: null, timestamp: stamp, message: { role: 'user', content: 'Remember the green bicycle', timestamp: Date.now() } },
    { type: 'message', id: '22222222', parentId: '11111111', timestamp: stamp, message: { role: 'assistant', content: [{type:'text', text:'Noted.'}], timestamp: Date.now(), stopReason: 'stop', provider: 'test', model: 'test' } },
  ].map(x => JSON.stringify(x)).join('\n')+'\n');

  let cwd = main, session = file, shutdowns = 0, children = [], failLaunch = false;
  const launches = [];
  const ctx = { get cwd() {return cwd;}, sessionManager: { getSessionFile: () => session }, shutdown: () => ++shutdowns, hasPendingMessages: () => false, isIdle: () => true, ui: { notify() {}, getEditorText: () => '' } };
  const ok = value => ({ code: 0, stdout: JSON.stringify(value) });
  const pi = { async exec(bin, args, options) {
    if (bin === 'git') return { code: 0, ...(await exec(bin, args, { cwd: options.cwd })) };
    if (bin === 'hc') { assert.deepEqual(args,['ls']); return ok({ terminals: children }); }
    assert.equal(bin,'herdr-app');
    if (args[0] === 'ls') return ok({ spaces: [{id:'space-main',folder:main,tabs:[{terminals:[{terminal:env.HC_TERMINAL_ID}]}]}] });
    if (failLaunch) throw Error('desktop unavailable');
    const spec = JSON.parse(args[2]);
    launches.push({ cmd: args[1], spec });
    const [binary, ...argv] = spec.argv;
    const p = spawn(binary, ['--offline','--mode','rpc','--no-extensions','-e',extension,...argv], {cwd:spec.folder,env:{...env,PI_CODING_AGENT_DIR:agent,HC_TERMINAL_ID:'test-destination'},stdio:['pipe','pipe','pipe']});
    const output = []; const errors = [];
    p.stdout.on('data', x => output.push(x)); p.stderr.on('data', x => errors.push(x));
    const closed = new Promise(resolve => p.on('close', resolve));
    p.stdin.end('{"id":"verify","type":"get_state"}\n');
    const code = await closed;
    assert.equal(code,0,errors.join(''));
    const state = output.join('').split('\n').filter(Boolean).map(x=>JSON.parse(x)).find(x=>x.id==='verify').data;
    const raw = await readFile(state.sessionFile,'utf8');
    assert.ok(raw.includes('Remember the green bicycle'));
    assert.equal(JSON.parse(raw.split('\n')[0]).cwd,spec.folder);
    session = state.sessionFile;
    return ok({});
  } };
  await writeFile(join(main,'uncommitted.txt'),'keep me here');
  await assert.rejects(jump(pi,ctx,{destination:'new',repo:tmp}),/not a git repository/);
  await assert.rejects(jump(pi,ctx,{destination:'main'}), /already in the primary/i);
  await assert.rejects(jump(pi,ctx,{destination:'new',branch:'../unsafe'}));
  await jump(pi,ctx,{destination:'new',branch:'demo/test'});
  assert.equal(shutdowns,1); assert.equal(launches[0].cmd,'space.new');
  const linked = launches[0].spec.folder;
  assert.equal(linked,join(root,'my repo','demo-test'));
  await assert.rejects(readFile(join(linked,'uncommitted.txt')), {code:'ENOENT'});
  assert.equal(await readFile(join(main,'uncommitted.txt'),'utf8'),'keep me here');
  assert.equal((await git('branch','--show-current')).stdout.trim(),'trunk');
  await assert.rejects(jump(pi,ctx,{destination:'new',branch:'demo/test'}), /already exists/);
  cwd = linked; children = [{parent:env.HC_TERMINAL_ID}];
  failLaunch = true;
  await assert.rejects(jump(pi,ctx,{destination:'main'}), /Original session retained/);
  failLaunch = false;
  await jump(pi,ctx,{destination:'main'});
  assert.equal(launches[1].cmd,'tab.new'); assert.equal(launches[1].spec.space,'space-main');
  assert.equal(shutdowns,1,'source with live helpers was not shut down');
  assert.ok((await readFile(file,'utf8')).includes('Remember the green bicycle'));
});
