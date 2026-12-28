// One isolated Codex turn per brief. The worker supplies prose, never file paths.
import { readFile, readdir, realpath, stat, writeFile, rename, unlink } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { randomUUID } from 'node:crypto';
import { packet, cached, eligible } from './review.mjs';
import { handoff } from './queue.mjs';

const games = { H: 'Housecat', U: 'The Under', D: 'The Depot' };
const settings = {
  H: 'The house is a believable December home. Robin is the resident human and can react. Household objects obey ordinary physics.',
  U: 'The Under is a low-gravity dream of gigantic lost objects beneath a sofa. Robin stays upstairs. Use the sleeper, the dust bunnies or the storm for interruptions.',
  D: 'The Depot is a machine-only warehouse at night. There are NO people or Robin here. Labels govern machinery. Account for the four-second STOP and a safe dismount. Treat unbuilt machine parts as proposed additions.'
};
const read = path => readFile(path, 'utf8');
function check(ok, message) {
  if (!ok) throw new Error('Designer: ' + message);
}

function prose(value, max, multiline = false) {
  check(typeof value === 'string' && value.trim() && value.length <= max &&
    !/[\x00-\x09\x0b\x0c\x0e-\x1f<>\[\]\\]|:\/\/|www\./i.test(value) &&
    (multiline || !/[\r\n|]/.test(value)), 'invalid prose or unexpected link.');
  return value.trim();
}

const filesByGame = {
  H: ['human/mind_scene','human/mind_day','human/human','props/prop','props/uses','props/spills','props/prints','goat/office/call_scenes','house/plan'],
  U: ['under/under','under/parts/sneeze','under/parts/storm','under/parts/cliffs','under/parts/vinyl','under/parts/spire','under/bunnies/herd','under/parts/sleeper','under/parts/lost','under/parts/dunes','under/parts/metronome'],
  D: ['depot/tags','depot/carton','depot/pulse','depot/depot','depot/things','depot/away','depot/way_in']
};

// Send just the controls and the best matching declarations to the design worker.
async function extracts(project, card) {
  const words = new Set((card.title + ' ' + card.pitch).toLowerCase().match(/[a-z]{4,}/g));
  const score = text => [...words].reduce((n,w) => n + Number(text.toLowerCase().includes(w)),0);
  const paths = ['core/controls', ...filesByGame[card.id[0]], 'cat/cat_acts','cat/cat_paw','cat/cat_leap','cat/cat_stunt'];
  const items = await Promise.all(paths.map(async p => {
    const path = 'game/src/' + p + '.gd';
    const file = join(project,path);
    try {
      check(await realpath(file) === file && (await stat(file)).isFile(), 'unexpected source path.');
    } catch (err) { if (err.code === 'ENOENT') return; throw err; }
    const lines = (await read(file)).split(/\r?\n/).map(s => s.trim());
    const controls = p === 'core/controls';
    const text = controls ? lines.filter(s => /^"\w+": \[\["/.test(s)).slice(0,18)
      .map(s => s.split('],')[0] + ' ' + (s.split('#')[1] || '')).join('\n') :
      lines.filter(s => /^(## |func |signal |const )/.test(s))
        .sort((a,b) => score(b)-score(a)).slice(0,7).map(s => s.slice(0,125)).join('\n');
    return {path, text, weight: controls ? 10000 : 3*score(path) + score(text)};
  }));
  const top = items.filter(s => s?.text).sort((a,b) => b.weight-a.weight).slice(0,3);
  check(top.length, 'no local source anchors.');
  return top;
}

const fields = ['summary','moment','play','recovery','revision','prototype','lesson'];
function format(key, stages) {
  return {
    type:'object', additionalProperties:false, required:['key','stage',...fields],
    properties:{
      key:{type:'string',enum:[key]}, stage:{type:'string',enum:stages},
      ...Object.fromEntries(fields.map(field => [field,{type:'string'}]))
    }
  };
}

async function commit(outputs) {
  const temps = [];
  try {
    for (const [path, text] of outputs) {
      const temp = path + '.' + randomUUID() + '.tmp';
      await writeFile(temp, text, { flag: 'wx' });
      temps.push([temp, path]);
    }
    // Each renamed brief is a valid queue checkpoint. Publish the board last.
    for (const [temp, path] of temps) await rename(temp, path);
  } finally {
    await Promise.all(temps.map(([temp]) => unlink(temp).catch(() => {})));
  }
}

async function history(root) {
  const rows = [];
  const rounds = (await readdir(root)).filter(s => /^\d{4,6}$/.test(s)).sort((a,b) => Number(b)-Number(a));
  for (const n of rounds) {
    const files = await readdir(join(root, n));
    if (!files.includes('cut.md')) continue;
    const links = ['pitches.json','gemini.json','claude.json','cut.md'].map((file, i) => {
      check(files.includes(file), 'incomplete review history.');
      return '[' + ['Pitches','Gemini','Claude','Cut'][i] + '](rounds/' + n + '/' + file + ')';
    });
    rows.push('| ' + n + ' | ' + links.join(' | ') + ' |');
    if (rows.length === 3) break;
  }
  return rows;
}

export async function design(state, ask, root) {
  const revise = state.drafts.length > 0;
  const key = (revise ? state.drafts : state.inbox)[0];
  if (!key) return '';
  check(typeof key === 'string' && /^\d{4,6}\/[HUD][123]$/.test(key), 'invalid queue ID.');
  root = await realpath(root);
  const board = resolve(root, '../README.md');
  const old = await read(board);
  await stat(resolve(root, '../LOOPS.md'));
  const [n,id] = key.split('/');
  const dir = join(root, n);
  check(await realpath(dir) === dir, 'unexpected round location.');
  const req = await packet(dir);
  const votes = await Promise.all(['gemini','claude'].map(name => cached(dir, name, req)));
  check(votes.every(Boolean), 'missing ballot.');
  const cut = await read(join(dir, 'cut.md'));
  check(handoff(cut.split(/\r?\n/)[0].trim(), eligible(...votes)).includes(id), 'unselected ID.');
  const path = join(dir, id + '.md');
  const prior = await read(path).catch(e => { if (e.code === 'ENOENT') return ''; throw e; });
  check(revise ? /^# .+\r?\nStage: Draft\b/.test(prior) : !prior, 'queue changed. Rescan.');
  const card = req.cards.find(c => c.id === id);
  const title = card.title.replace(/[<>\[\]\\|*_\x60]/g, ' ').trim();
  check(title && title.length <= 80, 'invalid title.');
  const reviews = votes.map(list => list.find(r => r.id === id));
  const anchors = await extracts(resolve(root, '../../..'),card);
  const stages = revise ? ['Ready','Parked'] : ['Draft'];
  const prompt = [
    'Write a compact playable proposal for ' + games[id[0]] + ' with key ' + key + '. No assets, no harm, simple procedural effects, 60 fps on an old PC. The player is a gray cat. Do not claim tests were run.',
    settings[id[0]] + ' Only use characters and objects from the assigned setting. Correct any contradictions from the draft. Use natural second person and avoid semicolons. Lead with the joke and the choice. Include a measurable player behavior when describing a prototype test.',
    revise ? 'Second pass. Break the prior design with impatient play, an interrupted action, blocked view or missing sound. Resolve its hardest issue. Rewrite the entire proposal. Choose Ready for a prototype or Parked if broken and say why.' :
      'First pass. Stage Draft. Improve the pitch using both reviews and leave a specific question for another pass.',
    'Return JSON with the requested fields. Plain English prose only. No links, HTML, paths, brackets, code or tables. Use controls and evidence from supplied extracts only. Be clear about what needs to be added.',
    'summary: ONE sentence under 180 characters. moment: the surprising thing the player sees. play: exact controls and timing over the first 30 seconds, a choice and a different replay payoff. recovery: interruption and funny failure. revision: concrete change to address the two risks. prototype: smallest new parts, one existing hook, performance guardrail and a measurable keep-or-cut test. lesson: one actionable sentence for the scout. Target 250 words total.',
    JSON.stringify({key,card,reviews}), 'Scout context: ' + cut.slice(0,850),
    'Project source extracts:', ...anchors.map(a => a.path + '\n' + a.text),
    prior ? 'Current draft to improve:\n' + prior.slice(0,3300) : ''
  ].join('\n');
  const answer = (await ask(prompt,format(key, stages))).trim().replace(/^```(?:json)?\s*|\s*```$/gi,'');
  let result;
  try { result = JSON.parse(answer); } catch { throw new Error('Designer: expected JSON.'); }
  check(result?.key === key && stages.includes(result.stage), 'wrong ID or stage.');
  const {stage} = result;
  for (const field of fields) result[field] = prose(result[field], field === 'summary' ? 320 : 1800, field !== 'summary');
  const body = [
    '# ' + title, 'Stage: ' + stage, '', result.moment, '',
    '## First 30 seconds', '', result.play, '', result.recovery, '',
    '## What changed', '', result.revision, '',
    '## Smallest useful test', '', result.prototype, '',
    '**For the scout** · ' + result.lesson, '',
    '## Source notes', '', anchors.map(a => '[' + a.path.split('/').at(-1) + '](../../../../' + a.path + ')').join(' · '), ''
  ].join('\n');
  check(body.length > 550 && body.length < 5600, 'empty or oversized design.');

  // Keep previous leaders as competitors. Rank by the two actual votes, breaking ties by readiness.
  const picks = [];
  const row = /^\| \d+ · \[([^\]]+)\]\(rounds\/(\d{4,6}\/[HUD][123])\.md\) \| [^|]+ \| ([^|]+) \| (\d+) \/ (\d+) \| (Draft|Ready for prototype) \|/gm;
  for (const [,name,k,summary,a,b] of old.matchAll(row)) {
    if (k === key) continue;
    const file = join(root,k+'.md');
    check(await realpath(file) === file,'unexpected shortlist path.');
    const phase = (await read(file)).split(/\r?\n/)[1]?.trim();
    if (phase === 'Stage: Ready' || phase === 'Stage: Draft') {
      picks.push({key:k,title:name,summary,a:+a,b:+b,ready:phase === 'Stage: Ready'});
    }
  }
  if (stage !== 'Parked') picks.push({key,title,summary:result.summary,a:reviews[0].score,b:reviews[1].score,ready:stage === 'Ready'});
  picks.sort((x,y) => y.a+y.b-x.a-x.b || Number(y.ready)-Number(x.ready));
  const rows = picks.slice(0,6).map((c,i) =>
    '| ' + (i+1) + ' · [' + c.title + '](rounds/' + c.key + '.md) | ' + games[c.key.split('/')[1][0]] +
    ' | ' + c.summary + ' | ' + c.a + ' / ' + c.b + ' | ' + (c.ready ? 'Ready for prototype' : 'Draft') + ' |');
  const next = [
    '# Housecat · Ideas to try', '', '## Shortlist', '',
    '| Pick | Game | What you get to do | Gemini / Claude | Stage |', '| --- | --- | --- | --- | --- |', ...rows, '',
    'Each reviewer scored the original pitch out of ten. Combined scores determine the order. Designs ready for a prototype win ties.', '',
    '## Latest pass', '', '[' + title + '](rounds/' + key + '.md) · ' + stage, '', result.lesson, '',
    '## Review history', '', '| Round | Ideas | First vote | Second vote | Selection |', '| --- | --- | --- | --- | --- |',
    ...await history(root), '', '[All rounds](rounds/) · [How the agents work and how to pause them](LOOPS.md)', ''
  ].join('\n');
  check(await read(board) === old, 'board changed. Rescan.');
  await commit(new Map([[path, body], [board, next]]));
  return key + ' ' + stage;
}
