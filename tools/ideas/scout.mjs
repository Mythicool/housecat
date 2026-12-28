import { readFile, readdir, mkdir, writeFile, rename } from 'node:fs/promises';
import { join } from 'node:path';
import { root, validate, packet } from './review.mjs';
import { handoff } from './queue.mjs';

const read = async file => (await readFile(file,'utf8')).trim();
const ids = 'H1 H2 H3 U1 U2 U3 D1 D2 D3'.split(' ');
const string = {type:'string'};
const record = properties => ({type:'object',properties,required:Object.keys(properties),additionalProperties:false});
const pitchesSchema = record(Object.fromEntries(ids.map(id => [id, record({title:string,pitch:string})])));
const context = [
  'Everything is made in code, 60 fps. Solo. No harm, no fail screens. Walk, sneak, loaf, jump, pounce, swat, push, carry or meow.',
  'Home is realistic December mischief. Robin works, cooks, cleans and reacts. Existing tree climbing, spills, red dot, robot vacuum rides, printer, video call, gifts, garden rival and blanket burrowing.',
  'The Under has low gravity, a sleeper, giant books, marble scale, spinning records, dust bunnies, sneeze, lost keepsakes, a swinging tassel and air currents.',
  'Depot plans include belts, label transfer by bumping, a scanner, wrapping arm, robot crews, boxes, tubes, Ducklings robot procession. EXPRESS, FRAGILE, DANGEROUS, HEAVY, CAT and RETURN change what machines do.'
].join(' ');

function parse(text) {
  try { return JSON.parse(text.trim().replace(/^```(?:json)?\s*|\s*```$/gi,'')); }
  catch { throw new Error('Scout returned invalid JSON.'); }
}

async function save(path, text) {
  const tmp = path + '.' + process.pid + '.tmp';
  await writeFile(tmp, text + '\n');
  await rename(tmp, path);
}

const focus = [
  'ambush and anticipation', 'quiet affection and a delayed surprise', 'improvised vehicles',
  'teach a character or machine a bad habit', 'one cause with two opposite payoffs',
  'small, believable cat rituals', 'a route made by changing an ordinary object',
  'a reversal where the cat becomes the toy', 'choices made by being perfectly still',
  'chain reactions worth setting up a second way', 'curiosity and a secret under your nose'
];

// Alternate concrete prompts with a free invention for each game.
const objects = {
  H: 'frosted window|bathtub plug|paper grocery bag|ice tray|spring doorstop|rolling pin|tinsel garland|sun patch|slippers|dish rack|folding newspaper|bath mat|crumb trail|tissue box|door handle|empty flowerpot|tape measure|lint roller|fresh snow on a coat|desk fan|squeaky floorboard|wool scarf|drying rack|lamp cord|umbrella stand|suitcase|sliding wardrobe|laundry basket|little hand mirror|fly on the window',
  U: 'giant thimble|loose compass needle|spectacles|telescoping spyglass|paper snowflake|broken hourglass|wooden top|abacus|accordion|toy train|old camera shutter|wind-up mouse|glass prism|rubber eraser|coiled measuring tape|pocket sundial|domino|music box lid|snow globe|safety pin|bouncing rubber stamp|unspooling ribbon|buried toy sailboat|cork raft|springy whisk|jigsaw piece|chalk drawing|paper windmill|magnetic horseshoe|flat flashlight',
  D: 'dock leveler|pallet jack|tape dispenser|air curtain|spiral chute|weighbridge|lost parcel shelf|rubber stamp|automatic loading door|route map|packing peanuts|barcode roller|returns counter|swing gate|stack of empty pallets|van ramp|direction arrow|parcel locker|suction cup|inspection lamp|label backing strip|sorting paddle|plastic strip curtain|hand truck|shipping scale|crumpled packing paper|cord reel|tilting tray|stretch wrap turntable|loading bay light'
};
function inspiration(round) {
  const seeds = [];
  for (const [game,list] of Object.entries(objects)) {
    const pool = list.split('|');
    const offset = (+round * 7 + game.charCodeAt(0)) % pool.length;
    seeds.push(game + '1 use ' + pool[offset], game + '2 use ' + pool[(offset+11)%pool.length],
      game + '3 invent a completely NEW object that belongs here.');
  }
  return seeds.join('. ');
}

export async function prepare(round, ask, base = root) {
  if (!/^\d{4,6}$/.test(round)) throw new Error('Invalid round.');
  const dir = join(base, round);
  await mkdir(dir, {recursive:true});
  const files = await readdir(dir);
  if (files.includes('pitches.json')) return (await packet(dir)).cards;
  if (files.some(f => ['gemini.json','claude.json','cut.md'].includes(f))) throw new Error('Missing reviewed pitches.');
  const previous = (await readdir(base)).filter(r => /^\d{4,6}$/.test(r) && +r < +round)
    .sort((a,b) => b-a).slice(0,16);
  const titles = new Set();
  const history = [];
  for (const [i, r] of previous.entries()) {
    const pitches = JSON.parse(await read(join(base,r,'pitches.json')));
    for (const p of pitches) titles.add(p.title.toLowerCase());
    if (i<2) history.push((await read(join(base,r,'cut.md'))).split('## Next round').at(-1).slice(0,450));
  }
  const board = await read(join(base,'../README.md'));
  const task = [
    'You are the Housecat idea scout. Invent 9 fresh, surprising mechanics in round ' + round + '.',
    'H1 H2 H3 for Housecat (gray cat and Robin at home), U1 U2 U3 for The Under (giant lost objects), D1 D2 D3 for The Depot (machines obey parcel labels). Each pitch must have a physical action, meaningful choice, and a visible, funny consequence. Wanting to try the opposite choice matters.',
    'H is believable cat behavior in a home. U is dreamlike low gravity among oversized things. D is a night shift in a warehouse that thinks cats are parcels. Keep these worlds separate.',
    'Use a real cat action like swatting, jumping, hiding, loafing, dropping, grabbing or meowing. No harm, no generic points or menus. Keep the stage small, the effect simple, readable and funny.',
    'Explore ' + focus[+round % focus.length] + ' for a few pitches. Try a substantial improvement on a recent near miss alongside entirely different ideas. Do not reskin past results.',
    'Return a JSON object with keys H1 through D3. Each value contains a unique title (under 75 characters) and pitch (30-45 words, under 390 characters) as single-line strings. Public concept prose only. No private data, code, URLs, links or paths. Only these cards go to Gemini and Claude.',
    'Lesson only: ' + (board.split('## Latest pass')[1]?.split('## Review history')[0] ?? '').slice(-340),
    'Earlier experiments for inspiration only: ' + history.join('\n'),
    'Do NOT repeat these titles or their jokes: ' + [...titles].join(', '),
    'Assignments: ' + inspiration(round),
    'Write in second person. Every card must describe exactly what you do, a surprise you can see, and another outcome if you do it differently. Never repeat a previous idea.'
  ].join('\n');
  const response = parse(await ask(task, pitchesSchema));
  const cards = validate(ids.map(id => ({...response[id],id})));
  for (const c of cards) {
    const name = c.title.trim().toLowerCase();
    if (titles.has(name)) throw new Error('Duplicate recent title.');
    titles.add(name);
  }
  await save(join(dir,'pitches.json'),JSON.stringify(cards,null,2));
  return cards;
}

export async function select(round, ask, cards, panel, base = root) {
  const choices = panel.eligible.map(x => x.id);
  const task = [
    context,
    'Finish Housecat scout round ' + round + '. Pick zero to two different ideas ONLY from ' + JSON.stringify(choices) + '. If the list is empty, send none. Check against existing mechanics above. H home, U The Under, D The Depot. Distinguish planned features from shipped mechanics.',
    'Return JSON with keys send (array of eligible IDs, empty if none), keep, cut and next (each a nonempty prose string). Give each survivor its ID, title, why it earned its place and the hardest design problem. If none, explain why. Group the losses briefly by reason. Propose at most two concrete experiments for the next scout. Use ordinary English, no links or code, under 240 words total.',
    JSON.stringify({cards, panel})
  ].join('\n');
  const send = {type:'array',maxItems:Math.min(choices.length,2),items:choices.length?{type:'string',enum:choices}:string};
  const result = parse(await ask(task, record({send,keep:string,cut:string,next:string})));
  if (!Array.isArray(result.send) || result.send.some(id => !choices.includes(id)) ||
      [result.keep,result.cut,result.next].some(s => typeof s !== 'string' || !s.trim() || s.length > 2000 || /https?:|]\(/i.test(s))) {
    throw new Error('Invalid scout selection.');
  }
  const first = 'Send ' + (result.send.join(' ') || 'none');
  handoff(first, panel.eligible);
  await save(join(base,round,'cut.md'),[first,'## Keep', result.keep.trim(),'## Cut',result.cut.trim(),'## Next round',result.next.trim()].join('\n\n'));
  return first;
}
