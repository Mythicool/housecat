export const meta = {
  name: 'housecat-build-packages',
  description: 'Builds the packages of rounds three and four of the Goat Simulator layer for cats, one Claude agent for each package named in args.only',
  phases: [{ title: 'Build', detail: 'one Claude agent for each package named in args.only, each with files of its own' }],
}

const REPORT = {
  type: 'object',
  properties: {
    finished: { type: 'array', items: { type: 'string' }, description: 'parts of the brief that are built, committed and proven' },
    not_finished: { type: 'array', items: { type: 'string' }, description: 'parts that are missing or only half there, honestly' },
    proof: { type: 'array', items: { type: 'string' }, description: 'test or film, and its result line' },
    how_others_use_it: { type: 'array', items: { type: 'string' }, description: 'public functions, signals, ids, numbers that other packages need' },
    weak: { type: 'array', items: { type: 'string' }, description: 'what is not good yet, what looks wrong, what is not funny' },
    changed_outside: { type: 'array', items: { type: 'string' }, description: 'files outside of the own ones that were touched, and why' },
    next: { type: 'array', items: { type: 'string' }, description: 'what should come next, most fun first' },
  },
  required: ['finished', 'not_finished', 'proof', 'how_others_use_it', 'weak', 'changed_outside', 'next'],
}

const PACKAGES = [
  { id: 'G10', what: 'doors: under a shut door like a liquid, one paw, the door service', owns: 'src/house/door.gd, src/goat/doors (new), src/cat/cat_squeeze.gd (new), tests/t_doors.gd (new)' },
  { id: 'G11', what: 'its own time and space: the cat that is there when a can opens, and three in the morning at any hour', owns: 'src/goat/hours, src/house/furniture/living_clock.gd, tests/t_hours.gd' },
  { id: 'G12', what: 'the rival behind the glass, and the choir of the neighbourhood', owns: 'src/goat/rival (new), src/house/garden.gd, tests/t_rival.gd (new)' },
  { id: 'G13', what: 'nine lives, things in the walls, the cat in the mirror', owns: 'src/goat/ghosts (new), tests/t_ghosts.gd (new)' },
  { id: 'G14', what: 'the deed to the house: what the cat has rubbed belongs to it, Robin becomes staff', owns: 'src/goat/deed (new), tests/t_deed.gd (new)' },
  { id: 'H1', what: 'the man in the chimney, a visitor in the night of 24 December who must not wake Robin', owns: 'src/goat/visitor, tests/t_visitor.gd, new pieces of clothes in src/human/human_make.gd, human_extras.gd, human_hair.gd and shaders/human/cloth.gdshaderinc' },
  { id: 'H2', what: 'the picture shows the joke: camera, papers, effects', owns: 'src/cat/cat_camera.gd, src/ui/hud.gd, src/ui/run_strip.gd, the stickers, src/goat/charms/charm_paper.gd, tests/t_frame.gd (new)' },
  { id: 'H3', what: 'small things, big trouble: paper bag, sticky label, bubble wrap', owns: 'src/goat/gadgets (new), src/props/shapes_gadgets.gd (new), tests/t_gadgets.gd (new)' },
  { id: 'H4', what: 'Robin has only two hands, the house remembers, it was the robot, one nice photograph', owns: 'src/goat/social (new), tests/t_social.gd (new)' },
  { id: 'H5', what: 'visitors: the plumber under the sink, the guest who is no cat person', owns: 'src/goat/visitors (new), tests/t_visitors.gd (new)' },
  { id: 'H6', what: 'the porch: a door that opens, deep snow, the snowball cat, the roof', owns: 'src/goat/porch (new), src/house/garden.gd, src/house/openings.gd, tests/t_porch.gd (new)' },
  { id: 'H7', what: 'the pet camera: the best moments again, on a page, on the television, in the diary', owns: 'src/goat/replay (new), src/props/set/television.gd, tests/t_replay.gd (new)' },
  { id: 'H8', what: 'the office: the printer copies the cat, the cat takes over the video call', owns: 'src/goat/office (new), src/props/set/typing_cat.gd, shaders/props/set_screen.gdshader, src/house/furniture/office_things.gd, tests/t_office.gd (new)' },
  { id: 'W1', brief: 'W1', what: 'the browser version, the picture: textures, meshes, fur and light without compute shaders', owns: 'src/gen, src/house/light.gd, bounce.gd, quality.gd, src/cat/cat_body_fur.gd, shaders, tests/t_web.gd (new)' },
  { id: 'W2', brief: 'W1', what: 'the browser version, everything around it: export, page, sound pack, start, keys, saving', owns: 'game/export_presets.cfg, tools/export_web.sh (new), src/audio (only for the sound pack), src/ui/loading.gd, src/main.gd, src/core, web (new), tests/t_browser (new)' },
  { id: 'H9', what: 'round things and water: the exercise ball, the toilet that shoots', owns: 'src/goat/roll (new), src/house/furniture/bath_fixtures.gd, tests/t_roll.gd (new)' },
]

const only = (args && args.only) || []
const mine = PACKAGES.filter(p => only.includes(p.id))
const others = (args && args.others) || 'nobody else'
const extra = args && args.extra ? `\nFrom the main session: ${args.extra}` : ''
const goon = id => args && args.goon ? `\nYou are not the first: the agent before you was cut off by the limit in the middle of the work. Do not begin again. Read STATE at the end of docs/briefs/${id[0] === 'W' ? 'W1' : id}.md, "git log --oneline --grep=^${id}", and "git status --short" with "git diff" of your files: changes there without a commit are its last work and now yours. Finish or repair them, then go on with the first part that is not done.` : ''

const prompt = p => `You build package ${p.id} of the game Housecat (Godot 4.7.2, GDScript, everything made by code) in F:/CLAUDE PROJECTS/housecat: ${p.what}. The user wants "features that are fun to play, somewhat like Goat Simulator but for cats".

Read first docs/briefs/${p.brief || p.id}.md completely, then its section in docs/plans/G_check3_codex.md or docs/plans/H_check_codex.md when it has one (what exists already with line numbers, what is wrong in the brief, the trap), then docs/plans/H_PLAN.md (round four), docs/plans/G_PLAN.md, docs/briefs/COMMON.md and STATE of docs/briefs/G0b.md (the hooks that all share). Then only the code that you need. The numbers in the brief are good first guesses: change them when the game feels better with others, and say so.

You own: ${p.owns}. In other files only the smallest line, committed at once, and say so.
At work in the same checkout at this moment: ${others}${mine.length > 1 ? '; and ' + mine.filter(o => o.id !== p.id).map(o => `${o.id} (${o.what}, owns ${o.owns})`).join('; ') : ''}. Do not touch their files, and undo nothing that is not yours.${goon(p.id)}${extra}

You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers. Do not start other agents or sessions and give no work to Codex. No branches, no stash, no reset, no checkout of files.
How to work well here:
- **The allowance of the account can end in the middle of your work, without a warning.** Build the parts in the order of the brief, commit every working step at once (only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end, never push), and keep a short STATE at the end of your brief current from the first hour on. Keep your own memory small: read parts of files, print few lines of logs, look at few and small pictures (one sheet of small frames, at most 960 wide).
- Whatever you build has to end well when, in that very moment, the cat goes limp, is thrown, is picked up by Robin, sleeps, rides something, bites something, wears a charm, floats; when the game is paused, saved, loaded or left; when the evening diary opens. All faults of the rounds before sat at these seams. tests/t_chaos.gd (--only=pairs) begins each state in the middle of each other one: add yours to its list.
- Shell: Git Bash, from the project folder. Commands that open Godot get a time limit of 600000 ms, because tests of all agents share three places and may wait. Keep every single test below about a minute, load only the modules you need (--mods=...), start parts that do not need each other together in one tools/side.sh, and write code while they run (run_in_background). Names of this Godot version: grep in .api/ instead of guessing.
- Judge like a player, not like a tester: play it with the keys, film it from the camera of the game, look at the film strictly. It has to look real, feel quick at the first press, and be funny without words. Once in your work show your best sheet to Gemini with tools/ask_gemini.sh and weigh what it says.
- **You build, the test desk tests** (wish of the user: "push the tests to gemini and codex"). Read the part "Test desk" in docs/briefs/COMMON.md first. Yourself you run only one short look at your own part after a step, the live bench and tools/check.sh. Your test file, the old tests that the brief names, long lists, many seeds and the judgement of films go to the desk (bash tools/desk.sh), where Codex and Gemini do them. Do not wait for it: begin the next part and read the answer when it is there.
- Prove what you claim, and see every new test fail once. A check that is red only beside other tests is a fault of the test: make it wait for the event and not for a number of seconds.
- docs/reviews/open_faults.md is the letter box of the agents: a fault in the files of another package that you do not repair yourself goes there as one line (owner, path:line, what happens). Look into it after every larger step, and strike out what you have done.
- At the end: bash tools/check.sh clean, t_boot --ui --mind ok, your own test and the old tests that the brief names ok, an entry of at most 12 lines at the top of docs/LOG.md, your row in docs/TASKS.md, STATE at the end of your brief, everything committed, live bench stopped, big pictures of your own in shots/ deleted.
Your last answer is the report in the given form. It is read by the main session: facts, names, numbers, no praise. Say plainly what does not work.`

phase('Build')
const reports = await parallel(mine.map(p => () =>
  agent(prompt(p), { label: `${p.id} ${p.what.split(':')[0]}`, phase: 'Build', schema: REPORT, effort: 'high' })
    .then(r => { log(r ? `${p.id} is back: ${r.finished.length} parts done, ${r.not_finished.length} open` : `${p.id} ended without a report`); return { id: p.id, report: r } })
))
return reports.filter(Boolean)
