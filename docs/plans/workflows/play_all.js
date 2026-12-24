export const meta = {
  name: 'housecat-play-all',
  description: 'After round two: three Claude agents repair the seams and play the whole game, then one measures speed and builds',
  phases: [
    { title: 'Play', detail: 'P1 first ten minutes, P2 chaos of body, toys and charms, P3 Robin, secrets, days and saving, side by side' },
    { title: 'Speed', detail: 'P4 alone on the computer: speed, stutter, the finished program' },
  ],
}

const REPORT = {
  type: 'object',
  properties: {
    finished: { type: 'array', items: { type: 'string' }, description: 'what is built or repaired, committed and proven' },
    not_finished: { type: 'array', items: { type: 'string' }, description: 'what is missing or only half there, honestly' },
    proof: { type: 'array', items: { type: 'string' }, description: 'test or film, and its result line' },
    refuted: { type: 'array', items: { type: 'string' }, description: 'findings of the review that are not real, with the line of code that proves it' },
    weak: { type: 'array', items: { type: 'string' }, description: 'what is not good yet, what looks wrong, what is not funny' },
    changed_outside: { type: 'array', items: { type: 'string' }, description: 'files outside of the own ones that were touched, and why' },
    next: { type: 'array', items: { type: 'string' }, description: 'what should come next, most fun first' },
  },
  required: ['finished', 'not_finished', 'proof', 'refuted', 'weak', 'changed_outside', 'next'],
}

const PACKAGES = [
  { id: 'P1', what: 'the first ten minutes: hints, notes, keys, dares, every new thing answers the key use',
    owns: 'src/ui, src/sim/wish*.gd, src/goat/tricks/dares.gd, tests/t_first.gd (new)',
    task: 'This is the part G9a of docs/briefs/G9.md, points 1 to 6, in this order. Also the findings of the reviews that lie in your files.' },
  { id: 'P2', what: 'nothing breaks, the wild half: body, bite, toys, charms, things, all their pairs',
    owns: 'src/cat, src/props, src/goat/toys, src/goat/charms, src/goat/tricks (not dares.gd), src/house, tests/t_chaos.gd (new)',
    task: 'First repair the findings of the reviews that lie in your files, each proven by a small test that failed before. Then points 1 and 2 of the part G9b of docs/briefs/G9.md for everything that the cat does with its body, teeth, toys and charms: tests/t_chaos.gd with many seeds, the table of pairs, every fault repaired at the root. Then play like a person who wants a great run with bite, bungee, charms, carpet, robot, lamps and soap together, film it from the camera of the game, and repair what looks broken, gets stuck, or is slow.' },
  { id: 'P3', what: 'nothing breaks, the quiet half: Robin, secrets, sound, saving, whole days',
    owns: 'src/human, src/goat/secrets, src/audio, src/sim (not wish*.gd), src/core, tests/t_days.gd (new)',
    task: 'First repair the findings of the reviews that lie in your files, each proven by a small test that failed before. Then points 3 and 4 of the part G9b of docs/briefs/G9.md (saving in the middle, a life from before, three days in a row, Robin on time: task T19 in docs/TASKS.md), and the pairs of point 2 that have to do with Robin, secrets, bath day, vet, sleep, diary, title, pause and saving. Robin plays along with every secret and never gets stuck. Then film each secret once with a real Robin and look at it strictly: is it funny without words?' },
]

const rules = `You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers: choose the best answer and write it into the log. Do not start other agents or sessions and give no work to Codex. No branches, no stash, no reset, no checkout of files, no changes undone that are not yours.
How to work well here:
- Shell: Git Bash, from the project folder. Commands that open Godot get a time limit of 600000 ms, because tests of all agents share three places and may wait. Keep every single test below about a minute where that is possible, start parts that do not need each other together in one tools/side.sh, and read or write code while they run (run_in_background). Names of this Godot version: grep in .api/ instead of guessing.
- Read parts of files, look at few and small pictures (sheets of small frames, 960 wide), use the live bench for looking again and again.
- The allowance can end at any moment, so commit every working step at once, only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end. Never push. Keep STATE for your part at the end of docs/briefs/G9.md current.
- Check each finding against the code before you repair it. Some are wrong: say why. Prove what you claim, and see every new test fail once.
- Judge like a player, not like a tester. It has to look real, feel quick, and be funny.
- Not your fault, known from before: t_motion (trot, run, stairs), "board: sync failed" of the agent board.
- At the end: bash tools/check.sh clean, t_boot --ui --mind ok, the old tests of everything that you have touched ok, an entry of at most 12 lines at the top of docs/LOG.md, STATE in docs/briefs/G9.md, the row in docs/TASKS.md, everything committed, live bench stopped, big pictures of your own in shots/ deleted.
Your last answer is the report in the given form. It is read by the main session: facts, names, numbers, no praise. Say plainly what does not work.`

const reviews = (args && args.reviews) || 'docs/reviews/round_two_codex.md, docs/reviews/join_codex.md'
const extra = args && args.extra ? `\nFrom the main session: ${args.extra}` : ''

const prompt = p => `The game Housecat (Godot 4.7.2, GDScript, everything made by code) in D:/CLAUDE PROJECTS/housecat has got a layer "Goat Simulator for cats". Eight agents have built parts of it side by side (G1 to G8), and nobody has played the whole. You are package ${p.id}: ${p.what}.

Read first docs/briefs/G9.md, docs/plans/G_PLAN.md, docs/briefs/COMMON.md, STATE at the end of docs/briefs/G1.md to G8.md, then the reviews ${reviews} and what the agents themselves called weak: docs/reviews/round_two_reports.md.

Your task: ${p.task}
You own: ${p.owns}.
Two other agents work at the same moment in the same checkout:
${PACKAGES.filter(o => o.id !== p.id).map(o => `- ${o.id}: ${o.what}. Owns ${o.owns}.`).join('\n')}
A finding in the files of another package is the work of that package. When you need a repair there, make it as small as possible, commit it at once and say so.${extra}
${rules}`

const speed = `The game Housecat (Godot 4.7.2, GDScript, everything made by code) in D:/CLAUDE PROJECTS/housecat has got a layer "Goat Simulator for cats". It is built, repaired and played (G1 to G8, P1 to P3). You are package P4, the part G9c of docs/briefs/G9.md: speed and build. You are alone on the computer, so every speed test runs with QUIET=1.
Read docs/briefs/G9.md with its STATE, docs/briefs/COMMON.md, the paragraph on speed in docs/ARCHITECTURE.md, and the entries about speed in docs/LOG.md (T15, T18). Then measure, repair what is slow at the root, and measure again, old and new directly one after the other. Keep the quality of the picture as it is: less light, fewer hairs or a smaller picture are not repairs. All files are yours.
Then the old tests of what you have touched, side by side, then bash tools/export.sh and bash tools/play_build.sh, and the bot for ten minutes in the finished program.
${rules}`

const only = args && args.only                       // e.g. ["P2", "P4"] starts only these
const wanted = id => !only || only.includes(id)

phase('Play')
const reports = await parallel(PACKAGES.filter(p => wanted(p.id)).map(p => () =>
  agent(prompt(p), { label: `${p.id} ${p.what.split(':')[0]}`, phase: 'Play', schema: REPORT, effort: 'high' })
    .then(r => { log(r ? `${p.id} is back: ${r.finished.length} parts done, ${r.not_finished.length} open` : `${p.id} ended without a report`); return { id: p.id, report: r } })
))

let last = null
if (wanted('P4')) {
  phase('Speed')
  last = await agent(speed, { label: 'P4 speed and build', phase: 'Speed', schema: REPORT, effort: 'high' })
}
return { reports: reports.filter(Boolean), P4: last }
