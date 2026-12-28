// node tools/ideas/loop.mjs run | status | stop
import { existsSync, readFileSync, writeFileSync, renameSync, unlinkSync, mkdirSync, statfsSync } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { join } from 'node:path';
import { setTimeout as wait } from 'node:timers/promises';
import { root, panel } from './review.mjs';
import { queue } from './queue.mjs';
import { prepare, select } from './scout.mjs';
import { design } from './design.mjs';
import { ask, model } from './worker.mjs';

const runtime = fileURLToPath(new URL('../../build/ideas-runner/', import.meta.url));
const lock = join(runtime,'runner.pid'), log = join(runtime,'status.json'), stop = join(runtime,'stop');
function owner() {
  if (!existsSync(lock)) return 0;
  const pid = Number(readFileSync(lock,'utf8'));
  if (!Number.isSafeInteger(pid) || pid < 1) throw new Error('Invalid runner lock.');
  try { process.kill(pid,0); return pid; }
  catch (e) {
    if (e.code === 'ESRCH') return 0;
    if (e.code === 'EPERM') return pid; // A sandboxed caller cannot probe the host process.
    throw e;
  }
}
function claim() {
  mkdirSync(runtime,{recursive:true});
  if (existsSync(lock)) {
    if (owner()) throw new Error('An idea loop is already running.');
    unlinkSync(lock);
  }
  writeFileSync(lock, String(process.pid), {flag:'wx'});
  process.on('exit', () => {
    if (existsSync(lock) && readFileSync(lock,'utf8') === String(process.pid)) unlinkSync(lock);
  });
  if (existsSync(stop)) unlinkSync(stop);
}

function diskCheck() {
  for (const [path, min] of [[runtime,128], [process.env.SystemDrive + '\\',192]]) {
    const fs = statfsSync(path);
    if (fs.bavail * fs.bsize < min*1024**2) throw new Error('Low free space on ' + path.slice(0,2));
  }
}

// Each side immediately takes the next unit of work. No polling or inference while idle.
export function pipeline({scan, scout, designer, report, delay = wait}) {
  let stopping = false;
  let wake = () => {};
  const cancel = new AbortController();
  function halt() { stopping = true; wake(); cancel.abort(); }
  async function run(role) {
    let failures = 0;
    while (!stopping) {
      try {
        const signal = role === 'designer' ? new Promise(resolve => {wake = resolve;}) : null;
        const state = await scan();
        if (stopping) break;
        if (role === 'designer') {
          if (!state.drafts.length && !state.inbox.length) {
            report(role,'Waiting for a selection');
            await signal;
            continue;
          }
          report(role,'Working on ' + (state.drafts[0] || state.inbox[0]));
          report(role,await designer(state));
        } else {
          const round = state.unfinished[0] ?? state.next;
          const result = await scout(round, () => stopping);
          if (result) {
            report(role,round + ' ' + result);
            wake();
          }
        }
        failures = 0;
      } catch (err) {
        if (stopping) break;
        const slow = /quota|rate limit|usage limit|low free space/i.test(err.message);
        const seconds = Math.min(1800, (slow ? 600 : 20) * 2**Math.min(7,failures++));
        report(role, 'Retry in ' + seconds + 's — ' + err.message.split('\n').join(' ').slice(0,230));
        await delay(seconds*1000,undefined,{signal:cancel.signal}).catch(e => {if (e.name !== 'AbortError') throw e;});
      }
    }
    report(role,'Stopped');
  }
  return {halt, finished:Promise.all([run('scout'), run('designer')])};
}

async function start() {
  claim();
  const closed = new Map();
  const status = {pid:process.pid,model,started:new Date().toISOString(),events:[]};
  function report(role,message) {
    status[role] = message;
    status.events = [...status.events.slice(-39),{at:new Date().toISOString(),role,message}];
    writeFileSync(log+'.tmp',JSON.stringify(status,null,2)+'\n');
    renameSync(log+'.tmp',log);
  }
  const worker = pipeline({
    scan:() => queue(root,closed),
    report,
    async scout(round, stopping) {
      diskCheck();
      report('scout',round + ' Preparing pitches');
      const cards = await prepare(round,ask);
      if (stopping()) return;
      report('scout',round + ' Getting independent Gemini and Claude votes');
      const votes = await panel(round);
      if (stopping()) return;
      report('scout',round + ' Selecting from ' + votes.eligible.length + ' joint favorites');
      return select(round,ask,cards,votes);
    },
    async designer(state) { diskCheck(); return design(state,ask,root); }
  });
  const timer = setInterval(() => { if (existsSync(stop)) worker.halt(); },1000);
  process.once('SIGINT',worker.halt);
  process.once('SIGTERM',worker.halt);
  try { await worker.finished; } finally { clearInterval(timer); }
}

async function main(command) {
  if (command === 'run') return start();
  const pid = owner();
  if (command === 'status') {
    console.log(pid ? 'Running, PID ' + pid : 'Stopped');
    if (existsSync(log)) {
      const data = JSON.parse(readFileSync(log,'utf8'));
      console.log(data.model, data.scout, '/', data.designer);
      for (const event of data.events.slice(-10)) console.log(event.at, event.role, event.message);
    }
  } else if (command === 'stop') {
    if (pid) writeFileSync(stop,String(pid));
    console.log(pid ? 'Stopping after active calls return.' : 'Already stopped.');
  } else throw new Error('Use run, stop or status.');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv[2]).catch(err => { console.error(err.message); process.exitCode = 1; });
}
