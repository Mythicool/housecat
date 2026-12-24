export const meta = {
  name: 'housecat-join-and-base',
  description: 'Two Claude agents: one joins and repairs round one of the cat nonsense, one builds the hooks that round two shares',
  phases: [
    { title: 'Join', detail: 'J1 repairs the seams of G1 to G4 and tests everything together, G0b builds the shared hooks' },
  ],
}

const REPORT = {
  type: 'object',
  properties: {
    finished: { type: 'array', items: { type: 'string' }, description: 'what is repaired or built, committed and proven' },
    not_finished: { type: 'array', items: { type: 'string' }, description: 'what is missing or only half there, honestly' },
    proof: { type: 'array', items: { type: 'string' }, description: 'test or film, and its result line' },
    how_others_use_it: { type: 'array', items: { type: 'string' }, description: 'public functions, signals, names that the next packages need' },
    weak: { type: 'array', items: { type: 'string' }, description: 'what is not good yet, what looks wrong, what may break' },
    changed_outside: { type: 'array', items: { type: 'string' }, description: 'files outside of the own ones that were touched, and why' },
  },
  required: ['finished', 'not_finished', 'proof', 'how_others_use_it', 'weak', 'changed_outside'],
}

const rules = `You work alone and to the end. Nobody answers questions, so ask none, show no cards and start no timers: choose the best answer and write it into the log. Do not start other agents or sessions and give no work to Codex. No branches, no stash, no reset, no checkout of files, no changes undone that are not yours. Shell: Git Bash, from the project folder, commands that open Godot get a time limit of 600000 ms, because tests wait for a free place. Names of this Godot version: grep in .api/ instead of guessing. Read parts of files, look at few and small pictures. The allowance can end at any moment, so commit every working step at once, only your own paths: git add <paths> && git commit -m "..." -- <paths>, with the line "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" at the end. Never push. At the end: bash tools/check.sh clean, a short entry at the top of docs/LOG.md, the row in docs/TASKS.md, STATE in the brief, live bench stopped, big pictures of your own in shots/ deleted.
Your last answer is the report in the given form. It is read by the main session: facts, names, numbers, no praise. Say plainly what does not work.`

const extra = args && args.weak ? `\nWhat the four agents themselves called weak or open (repair what a player would notice, most annoying first):\n${args.weak}` : ''

const join = `Round one of the "Goat Simulator for cats" layer of the game Housecat (Godot 4.7.2, GDScript, everything made by code) in D:/CLAUDE PROJECTS/housecat was built by four agents side by side: G1 body, G2 Robin, G3 judge, G4 toys. You join it (task id J1). Read docs/plans/G_PLAN.md, docs/briefs/COMMON.md, the STATE at the end of docs/briefs/G1.md to G4.md, then docs/reviews/round_one_codex.md.

1. Codex has read the code and found ten bugs, with a repair for each. Check each against the code, repair the real ones at the root, prove each with a small test that failed before (in the test of that package).
2. Run the whole set of tests, side by side where it is allowed (tools/side.sh): t_boot also with --ui --mind, t_goat, t_stunt, t_slapstick, t_run, t_toys, t_gym, t_cat_house, t_props, t_use, t_set, t_sim, t_ui, t_mind (words, cost, scenes, ears), t_human_way, t_human_motion, t_shadows, t_sound, t_exit. Repair what round one has broken. The day part of t_mind failed before (Robin 30 minutes late), leave it.
3. Play the whole with everything on (--ui --mind) like a player who wants a great run: toaster, flip, sofa, limp, chair, sled into Robin, bowl, cucumber, climb Robin. Film it from the camera of the game as small sheets and look at them strictly. Repair what looks broken, gets stuck, or interrupts the flow.${extra}
4. Speed (QUIET=1): script of the layer when nothing happens (should be 0) and in a wild run (below 1.0 ms on average), no picture above 50 ms.
Another agent (G0b) builds at the same moment: hooks in src/human/mind.gd, src/cat (cat.gd, cat_ground.gd, cat_flop.gd, cat_leap.gd, cat_motion_face.gd, new cat_float.gd), src/props/prop.gd, src/house/light.gd, src/audio/voice.gd, src/core/bus.gd, tests/t_goat.gd. Do not touch these files; when a repair is needed there, make it as small as possible, commit it at once and say so.
${rules}`

const base = `You build the shared base G0b of the game Housecat (Godot 4.7.2, GDScript, everything made by code) in D:/CLAUDE PROJECTS/housecat. Your brief is docs/briefs/G0b.md. Read it first and completely, then the files that it names. Four agents (G5 to G8) start after you and use exactly the names in the brief.
You are not quite alone: the agent J1 repairs round one at the same moment in src/goat, src/sim, src/ui, src/human (not mind.gd), cat_motion_flop.gd and in the tests of G1 to G4. Do not touch these.
${rules}`

// args: { only: 'base' } or { only: 'join' } starts one of the two, { weak: '...' } hands over what round one itself called weak
const only = args && args.only
const state = only === 'base' ? '\nRight now G2 (src/human) and G4 (src/goat/toys and their furniture) of round one are still finishing their last tests and writing their STATE. Begin with the hooks in src/cat, src/props, src/house, src/audio and src/core. Touch src/human/mind.gd last, and look at git status before: when it is changed by somebody else, wait for the commit.' : ''
phase('Join')
const [j, b] = await parallel([
  () => only === 'base' ? null : agent(join, { label: 'J1 join round one', phase: 'Join', schema: REPORT, effort: 'high' }),
  () => only === 'join' ? null : agent(base + state, { label: 'G0b shared hooks', phase: 'Join', schema: REPORT, effort: 'high' }),
])
return { J1: j, G0b: b }
