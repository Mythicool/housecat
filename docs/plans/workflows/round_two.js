export const meta = {
  name: 'housecat-goat-round-two',
  description: 'Four Claude agents build the second half of the Goat Simulator layer for cats: teeth, charms, secrets, sound and more toys',
  phases: [
    { title: 'Base', detail: 'G0b: the hooks that all four packages share, one agent alone' },
    { title: 'Build', detail: 'G5 teeth and claws, G6 charms, G7 secrets, G8 sound and toys two, side by side in one checkout, each with files of its own' },
  ],
}

const REPORT = {
  type: 'object',
  properties: {
    finished: { type: 'array', items: { type: 'string' }, description: 'parts of the brief that are built, committed and proven' },
    not_finished: { type: 'array', items: { type: 'string' }, description: 'parts that are missing or only half there, honestly' },
    proof: { type: 'array', items: { type: 'string' }, description: 'test or film, and its result line' },
    how_others_use_it: { type: 'array', items: { type: 'string' }, description: 'public functions, signals, ids, numbers that other packages need' },
    weak: { type: 'array', items: { type: 'string' }, description: 'what is not good yet, what looks wrong, what may break' },
    changed_outside: { type: 'array', items: { type: 'string' }, description: 'files outside of the own ones that were touched, and why' },
    next: { type: 'array', items: { type: 'string' }, description: 'what should come next, most fun first' },
  },
  required: ['finished', 'not_finished', 'proof', 'how_others_use_it', 'weak', 'changed_outside', 'next'],
}

const PACKAGES = [
  { id: 'G5', what: 'teeth and claws: bite and do not let go, the paw in the air and at full speed, the tablecloth trick, an elastic line', owns: 'src/cat/cat_mouth.gd, cat_paw.gd, cat_bite.gd, src/goat/toys/cloth_trick.gd and bungee.gd' },
  { id: 'G6', what: 'nine lost bells and six charms: thunder meow, static fur, buttered toast, the red dot, the heavy cat, rubber bones', owns: 'src/goat/charms, the clothes page in src/ui/pages.gd, marks in src/ui/scents.gd' },
  { id: 'G7', what: 'what the house hides: the cat orders things on the laptop, the roast chicken, the talking can, catnip, the council of cats', owns: 'src/goat/secrets, src/props/shapes_secrets.gd' },
  { id: 'G8', what: 'all new sounds and music cues, then surfing carpets, the robot in a rage, swinging lamps, soap', owns: 'src/audio, shaders/audio, src/props/set/robot_vac.gd, src/goat/toys/rug_surf.gd lamp_swing.gd soap.gd, src/house/fixtures.gd' },
]

const prompt = p => `You build package ${p.id} of the game Housecat (Godot 4.7.2, GDScript, everything made by code) in F:/CLAUDE PROJECTS/housecat: ${p.what}.

Your brief is docs/briefs/${p.id}.md. Read it first and completely, then its section in docs/plans/G_check_codex.md and the STATE of docs/briefs/G0b.md, then docs/plans/G_PLAN.md and docs/briefs/COMMON.md, then the code that the brief names. The brief says what to build, which files are yours, what proves it, and when it is done. Its numbers are good first guesses: change them when the game feels better with others, and say so.

You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers: choose the best answer and write it into the log. Do not start other agents or sessions and give no work to Codex. Round one (G1 to G4) and its join (J1) are finished, read the STATE at the end of its briefs. Then read docs/reviews/round_one_codex.md: the ten faults of round one all sat at the seams, and they are the ones you will make too. Whatever you build has to end well when, in that very moment, the cat goes limp, is thrown, is picked up by Robin, sleeps, rides something, when the game is paused, saved, loaded or left, when the evening diary opens, and when the thing itself is freed or put away. Three other agents build at the same moment in the same checkout:
${PACKAGES.filter(o => o.id !== p.id).map(o => `- ${o.id}: ${o.what}. Owns ${o.owns}.`).join('\n')}
Do not touch their files. No branches, no stash, no reset, no checkout of files, no changes undone that are not yours. If their half written file breaks your start, load only the modules that you need (--mods=...) or wait a minute.

How to work well here:
- Shell: Git Bash, from the project folder. Every command that opens Godot may wait for a free place, so give it a time limit of 600000 ms. Names of classes and methods of this Godot version: grep in .api/ instead of guessing.
- Read parts of files, not whole ones when they are long. Look at few and small pictures (sheets of small frames, 960 wide). Use the live bench for looking again and again. The allowance of the user can end in the middle of your work, so commit every working step at once, only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end of the message. Never push.
- Order: get each numbered part of the brief to work and commit it before you begin the next one, the first ones matter most. Polish afterwards.
- Judge like a player, not like a tester: play it with the keys of the bench in many combinations, film it from the camera of the game, look at the film strictly. It has to look real and feel quick, and it has to be funny. Once in your work show your best sheet to Gemini with tools/ask_gemini.sh and weigh what it says. tests/t_wild.gd is an example of a test that plays with real keys and films a whole run with the paper strip and Robin.
- Prove what you claim. A test that never failed proves little: see it fail once.
- Tests of all agents share three places, so a test may wait. Keep every single test below about a minute where that is possible, load only the modules you need, and start parts that do not need each other together in one tools/side.sh. Read or write code while they run (run_in_background), do not sit and wait.
- Not your fault, known from before: t_motion (trot, run, stairs), the day part of t_mind, "board: sync failed" of the agent board.
- At the end: bash tools/check.sh is clean for your files, t_boot is ok, your own test and the old tests that the brief names are ok, an entry of at most 12 lines at the top of docs/LOG.md, your row in docs/TASKS.md, STATE at the end of your brief (what a stranger needs to go on), everything committed, your live bench stopped, your own big pictures in shots/ deleted.

Your last answer is the report in the given form. It is read by the main session, not by a person: facts, names, numbers, no praise. Say plainly what does not work.`

const base = `You build the shared base G0b of the game Housecat (Godot 4.7.2, GDScript, everything made by code) in F:/CLAUDE PROJECTS/housecat.

Your brief is docs/briefs/G0b.md. Read it first and completely, then the files that it names. When its STATE says that it is done already, only run its tests and report. Four agents start after you and use exactly the names in the brief.

You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers. Do not start other agents or sessions and give no work to Codex. No branches, no stash, no reset. Shell: Git Bash, from the project folder, commands that open Godot get a time limit of 600000 ms. Names of this Godot version: grep in .api/. The allowance can end at any moment, so commit every working hook at once, only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end. Never push. At the end: bash tools/check.sh clean, the tests of the brief ok, STATE in the brief, a short entry at the top of docs/LOG.md, the row in docs/TASKS.md.

Your last answer is the report in the given form. It is read by the main session: facts, names, numbers. Say plainly what does not work.`

// args: { skipBase: true } starts all four from the beginning.
// { skipBase: true, goon: true, only: ["G5", "G7"], done: ["G6"], extra: { G5: "..." } } goes on with packages whose agents were cut off by the limit.
const only = args && args.only
const done = (args && args.done) || []
const more = p => !(args && args.goon) ? '' : `

You are not the first: the agent before you was cut off by the limit in the middle of the work. So do not begin again. Read STATE at the end of docs/briefs/${p.id}.md, the section ${p.id} of docs/reviews/round_two_state.md (what Codex saw at 11:05, the work went on after it), "git log --oneline --grep=^${p.id}", and "git status --short" with "git diff" of your files: changes there without a commit are the last work of that agent, and now they are yours. Finish or repair them, do not throw them away. Then go on with the first part of the brief that is not done. These packages are finished and nobody works on them now: ${done.length ? done.join(', ') : 'none'}.${args.extra && args.extra[p.id] ? `\nFrom the main session: ${args.extra[p.id]}` : ''}`

let hooks = null
if (!(args && args.skipBase)) {
  phase('Base')
  hooks = await agent(base, { label: 'G0b shared base', phase: 'Base', schema: REPORT, effort: 'high' })
  if (!hooks) return { stopped: 'G0b ended without a report. Finish it first, then start again with args {skipBase: true}.' }
  log(`G0b is back: ${hooks.finished.length} hooks done, ${hooks.not_finished.length} open`)
}

phase('Build')
const reports = await parallel(PACKAGES.filter(p => !only || only.includes(p.id)).map(p => () =>
  agent(prompt(p) + more(p), { label: `${p.id} ${p.owns.split(' ')[0]}`, phase: 'Build', schema: REPORT, effort: 'high' })
    .then(r => { log(r ? `${p.id} is back: ${r.finished.length} parts done, ${r.not_finished.length} open` : `${p.id} ended without a report`); return { id: p.id, report: r } })
))
return { base: hooks, reports: reports.filter(Boolean) }