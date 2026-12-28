// Local, read-only scan. No model calls. A cut is the commit point for a round.
import { readFile, readdir } from 'node:fs/promises';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { root, packet, cached, eligible } from './review.mjs';

export function handoff(firstLine, winners) {
  if (firstLine === 'Send none') return [];
  const [verb, ...ids] = firstLine.split(' ');
  if (verb !== 'Send' || !ids.length || ids.length > 2 || new Set(ids).size !== ids.length ||
      ids.some(id => !winners.some(w => w.id === id))) {
    throw new Error('Invalid handoff. Send at most two distinct IDs endorsed by both reviewers.');
  }
  return ids;
}

// A runner can reuse totals for immutable, closed rounds. The CLI always starts fresh.
export async function queue(base = root, completed = new Map()) {
  const rounds = (await readdir(base)).filter(s => /^\d{4,6}$/.test(s)).sort((a,b) => Number(a)-Number(b));
  const state = {
    next: String(Number(rounds.at(-1) ?? 0) + 1).padStart(4,'0'),
    unfinished: [], inbox: [], drafts: [], ready: 0, parked: 0
  };
  for (const n of rounds) {
    const dir = join(base, n);
    const prior = completed.get(dir);
    if (prior) {
      state.ready += prior.ready;
      state.parked += prior.parked;
      continue;
    }
    const files = await readdir(dir);
    if (!files.includes('cut.md')) {
      state.unfinished.push(n);
      continue;
    }
    try {
      const request = await packet(dir);
      const votes = await Promise.all(['gemini','claude'].map(name => cached(dir, name, request)));
      if (votes.some(v => !v)) throw new Error('A vote is missing.');
      const first = (await readFile(join(dir,'cut.md'), 'utf8')).split(/\r?\n/)[0].trim();
      const selected = handoff(first, eligible(...votes));
      let ready = 0, parked = 0;
      for (const id of selected) {
        const key = n + '/' + id;
        if (!files.includes(id + '.md')) {
          state.inbox.push(key);
          continue;
        }
        const stage = (await readFile(join(dir, id + '.md'), 'utf8')).split(/\r?\n/)[1]?.trim();
        if (stage === 'Stage: Draft') state.drafts.push(key);
        else if (stage === 'Stage: Ready') ready++;
        else if (stage === 'Stage: Parked') parked++;
        else throw new Error('Missing stage on line two of ' + key);
      }
      state.ready += ready;
      state.parked += parked;
      if (ready + parked === selected.length) completed.set(dir, {ready, parked});
    } catch (err) {
      throw new Error('Round ' + n + ' — ' + err.message);
    }
  }
  return state;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  queue().then(q => console.log(JSON.stringify(q, null, 2))).catch(err => {
    console.error(err.message);
    process.exitCode = 1;
  });
}
