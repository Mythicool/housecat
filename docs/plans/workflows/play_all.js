export const meta = {
  name: 'housecat-play-all',
  description: 'Four Claude agents finish round two, repair the seams and play the whole game; one more measures speed alone',
  phases: [
    { title: 'Play', detail: 'P1 first ten minutes, P2 teeth and toys, P3 Robin, secrets and days, P5 charms and chaos, side by side in one checkout' },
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
    read: 'docs/briefs/G9.md part G9a, docs/plans/G_round3_gemini.md parts 3 and 4, STATE of docs/briefs/G3.md, tests/t_whole.gd',
    task: `the part G9a of docs/briefs/G9.md, points 1 to 6, in this order. The user is going to play this himself for the first time, so what he meets in the first ten minutes decides everything: he must see Robin at once, understand within a minute that this cat may do nonsense, and find the new keys without reading a manual. Play it with the bot like a person who knows nothing, look at the sheet strictly, and repair what is boring, unclear or unreadable. After that the findings of the reviews in your files.` },
  { id: 'P2', what: 'teeth, claws and toys: finish G5 and G8, then one great run through all of it',
    owns: 'src/cat, src/props, src/goat/toys, src/house, tests/t_bite.gd, tests/t_toys2.gd',
    read: 'docs/briefs/G5.md and G8.md (what was wanted, and STATE)',
    task: `first close what is open in G5 and G8 (docs/reviews/round_two_reports.md): the cat that is towed under the floor, throw, rally, and each part that was not run. The checks of t_toys2 with Robin (part robin) belong to P3. Write the entries of G5 and G8 in docs/LOG.md, their rows in docs/TASKS.md. Then the findings of Codex in your files, each proven by a check that was red before. Then play like a person who wants one great run: bite, elastic line, carpet, robot in a rage, swinging lamps, soap, toaster, chair and sled one after the other without a pause. Film it from the camera of the game and repair what gets stuck, looks broken, feels slow or is not funny. Every toy has to work at the first try of somebody who presses the key at the right moment only roughly.` },
  { id: 'P3', what: 'Robin, secrets, sound, saving and whole days: finish G7, Robin plays along with everything and never gets stuck',
    owns: 'src/human, src/goat/secrets, src/audio, src/sim (not wish*.gd), src/core, tests/t_secrets.gd, tests/t_days.gd (new)',
    read: 'docs/briefs/G7.md and STATE of G8.md, STATE of docs/briefs/G2.md, STATE of docs/briefs/T10.md, task T19 in docs/TASKS.md',
    task: `first close what is open in G7 and in the part robin of t_toys2 (docs/reviews/round_two_reports.md). Write the entry of G7 in docs/LOG.md and its row in docs/TASKS.md. Then the findings of Codex in your files, each proven by a check that was red before. Then points 3 and 4 of the part G9b of docs/briefs/G9.md: save in the middle and go on, a life from before the nonsense opens, three days in a row without something that grows or lies wrong, and Robin on time (T19: they are 30 minutes late and skip dishes and tree; before nine in the morning too little happens). Then film each secret once with a real Robin and look at it strictly: is it funny without words?` },
  { id: 'P5', what: 'bells, charms and chaos: finish G6, then a bot that presses everything at once',
    owns: 'src/goat/charms, src/goat/tricks (not dares.gd), tests/t_charms.gd, tests/t_chaos.gd (new)',
    read: 'docs/briefs/G6.md, docs/briefs/G9.md part G9b, STATE of docs/briefs/G1.md, tests/t_wild.gd',
    task: `first close what is open in G6 (docs/reviews/round_two_reports.md): every bell reached with the keys, the part seams, heavy, rubber, save, cost. Write STATE into docs/briefs/G6.md, the entry of G6 in docs/LOG.md, its row in docs/TASKS.md. Then the findings of Codex in your files, each proven by a check that was red before. Then points 1 and 2 of the part G9b: tests/t_chaos.gd with many seeds and all modules, and the table of pairs (each state begun in the middle of each other one). A fault in a file of another package that you can repair in up to about ten lines: repair it and say so. A larger one: write it into docs/reviews/open_faults.md with its owner. Then play every charm like a player who has just found it: is it felt at once, and does one press the key again?` },
]

const rules = `You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers: choose the best answer and write it into the log. Do not start other agents or sessions and give no work to Codex. No branches, no stash, no reset, no checkout of files, no changes undone that are not yours.
How to work well here:
- **The allowance of this account is small and will end in the middle of your work, without a warning.** So do first what the player feels most, commit every working step at once (only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end, never push), and keep a short STATE of your part at the end of docs/briefs/G9.md current from the first hour on. Keep your own memory small: read parts of files, print few lines of logs, look at few and small pictures (one sheet of small frames, at most 960 wide), use the live bench for looking again and again.
- Shell: Git Bash, from the project folder. Commands that open Godot get a time limit of 600000 ms, because tests of all agents share three places and may wait. Keep every single test below about a minute where that is possible, start parts that do not need each other together in one tools/side.sh, and read or write code while they run (run_in_background). Names of this Godot version: grep in .api/ instead of guessing.
- The computer is busy: a check that is red only beside other tests is a fault of the test. Make it wait for the event and not for a number of seconds.
- Check each finding of a review against the code before you repair it. Some are wrong: say why. Prove what you claim, and see every new test fail once.
- Judge like a player, not like a tester. It has to look real, feel quick, and be funny. The user wants "features that are fun to play, somewhat like Goat Simulator but for cats".
- docs/reviews/open_faults.md is the letter box of the agents: a fault in the files of another package that you do not repair yourself goes there as one line (owner, path:line, what happens). Look into it after every larger step, and strike out what you have done.
- Not your fault, known from before: t_motion (trot, run, stairs), "board: sync failed" of the agent board.
- At the end: bash tools/check.sh clean, t_boot --ui --mind ok, the old tests of everything that you have touched ok, an entry of at most 12 lines at the top of docs/LOG.md, STATE in docs/briefs/G9.md, the row in docs/TASKS.md, everything committed, live bench stopped, big pictures of your own in shots/ deleted.
Your last answer is the report in the given form. It is read by the main session: facts, names, numbers, no praise. Say plainly what does not work.`

const extra = args && args.extra ? `\nFrom the main session: ${args.extra}` : ''
const goon = args && args.goon ? `\nYou are not the first: the agent before you was cut off by the limit in the middle of this task. Do not begin again. Read STATE of your part at the end of docs/briefs/G9.md, "git log --oneline --grep=^PID", and "git status --short" with "git diff" of your files: changes without a commit are its last work and now yours. Finish or repair them, then go on.` : ''

const prompt = p => `The game Housecat (Godot 4.7.2, GDScript, everything made by code) in F:/CLAUDE PROJECTS/housecat has got a layer "Goat Simulator for cats". Eight agents have built parts of it side by side (G1 to G8), and nobody has played the whole. You are package ${p.id}: ${p.what}.

Read first docs/plans/G_PLAN.md, docs/briefs/COMMON.md and docs/reviews/round_two_reports.md, then ${p.read}. Then only the code that you need. Two more files come while you read: docs/reviews/round_two_tests.md (the results of all tests on a clean copy) and docs/reviews/round_two_codex.md (bugs that Codex has found, with the owner of each). When they are not there yet, begin with the first part of your task and look again after it.

Your task: ${p.task}
You own: ${p.owns}.
Three other agents work at the same moment in the same checkout:
${PACKAGES.filter(o => o.id !== p.id).map(o => `- ${o.id}: ${o.what}. Owns ${o.owns}.`).join('\n')}
A finding in the files of another package is the work of that package. When you need a repair there, make it as small as possible, commit it at once and say so.${goon.replace('PID', p.id)}${extra}
${rules}`

const speed = `The game Housecat (Godot 4.7.2, GDScript, everything made by code) in F:/CLAUDE PROJECTS/housecat has got a layer "Goat Simulator for cats". It is built, repaired and played (G1 to G8, P1 to P5). You are package P4, the part G9c of docs/briefs/G9.md: speed and build. You are alone on the computer, so every speed test runs with QUIET=1.
Read docs/briefs/G9.md with its STATE, docs/briefs/COMMON.md, the paragraph on speed in docs/ARCHITECTURE.md, and the entries about speed in docs/LOG.md (T15, T18). Then measure, repair what is slow at the root, and measure again, old and new directly one after the other. Keep the quality of the picture as it is: less light, fewer hairs or a smaller picture are not repairs. All files are yours.
Then the old tests of what you have touched, side by side, then bash tools/export.sh and bash tools/play_build.sh, and the bot for ten minutes in the finished program.${goon.replace('PID', 'P4')}${extra}
${rules}`

// args: { only: ["P2", "P5"] } starts single ones, { goon: true } goes on after a limit, { extra: "..." } hands over what is new. P4 runs only when it is named or when nothing is named.
const only = args && args.only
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
