export const meta = {
  name: 'housecat-goat-round-one',
  description: 'Four Claude agents build the first half of the Goat Simulator layer for cats: body, Robin, judge, toys',
  phases: [
    { title: 'Build', detail: 'G1 body, G2 Robin, G3 judge, G4 toys, side by side in one checkout, each with files of its own' },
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
  { id: 'G1', what: 'the body without dignity: turning over in the air, going limp, trampolines, wall kicks, belly slide, camera', owns: 'src/cat (not cat_paw, cat_mouth, cat_use)' },
  { id: 'G2', what: 'Robin loses their balance: falls, windmills, throws up what they carry, is climbed and steered, applauds, chases', owns: 'src/human' },
  { id: 'G3', what: 'the judge: runs of tricks, strip of paper, "Nothing happened", slow motion, records, dares, wishes, diary, hints', owns: 'src/goat/tricks, src/sim, src/ui' },
  { id: 'G4', what: 'things that throw the cat and carry it: toaster, cucumber, office chair, box and basket sled, salad bowl', owns: 'src/goat/toys and the furniture that its brief names' },
]

const prompt = p => `You build package ${p.id} of the game Housecat (Godot 4.7.2, GDScript, everything made by code) in F:/CLAUDE PROJECTS/housecat: ${p.what}.

Your brief is docs/briefs/${p.id}.md. Read it first and completely, then docs/plans/G_PLAN.md and docs/briefs/COMMON.md, then the code that the brief names. The brief says what to build, which files are yours, what proves it, and when it is done. Its numbers are good first guesses: change them when the game feels better with others, and say so.

You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers: choose the best answer and write it into the log. Do not start other agents or sessions and give no work to Codex. Three other agents build at the same moment in the same checkout:
${PACKAGES.filter(o => o.id !== p.id).map(o => `- ${o.id}: ${o.what}. Owns ${o.owns}.`).join('\n')}
Do not touch their files. No branches, no stash, no reset, no checkout of files, no changes undone that are not yours. If their half written file breaks your start, load only the modules that you need (--mods=...) or wait a minute.

How to work well here:
- Shell: Git Bash, from the project folder. Every command that opens Godot may wait for a free place, so give it a time limit of 600000 ms. Names of classes and methods of this Godot version: grep in .api/ instead of guessing.
- Read parts of files, not whole ones when they are long. Look at few and small pictures (sheets of small frames, 960 wide). Use the live bench for looking again and again. This saves the allowance of the user, which is nearly used up: it can end in the middle of your work, so commit every working step at once, only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end of the message. Never push.
- Order: get each numbered part of the brief to work and commit it before you begin the next one, the first ones matter most. Polish afterwards.
- Judge like a player, not like a tester: play it with the keys of the bench in many combinations, film it from the camera of the game, look at the film strictly. It has to look real and feel quick, and it has to be funny. Once in your work show your best sheet to Gemini with tools/ask_gemini.sh and weigh what it says.
- Prove what you claim. A test that never failed proves little: see it fail once.
- At the end: bash tools/check.sh is clean for your files, t_boot is ok, your own test and the old tests that the brief names are ok, an entry of at most 12 lines at the top of docs/LOG.md, your row in docs/TASKS.md, STATE at the end of your brief (what a stranger needs to go on), everything committed, your live bench stopped, your own big pictures in shots/ deleted.

Your last answer is the report in the given form. It is read by the main session, not by a person: facts, names, numbers, no praise. Say plainly what does not work.`

phase('Build')
const reports = await parallel(PACKAGES.map(p => () =>
  agent(prompt(p), { label: `${p.id} ${p.owns.split(' ')[0]}`, phase: 'Build', schema: REPORT, effort: 'high' })
    .then(r => { log(r ? `${p.id} is back: ${r.finished.length} parts done, ${r.not_finished.length} open` : `${p.id} ended without a report`); return { id: p.id, report: r } })
))
return reports.filter(Boolean)