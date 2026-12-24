extends Node
## Autoload "Bus". Modules talk to each other only through these signals (and through the public parts listed in docs/ARCHITECTURE.md).
@warning_ignore_start("unused_signal")

# --- what happens in the house ---
## A sound that people can hear. loudness: 0.05 paw step, 0.2 toy, 0.4 small thing falls, 0.7 glass breaks, 1.0 wakes the house.
signal noise(pos: Vector3, loudness: float, kind: StringName, source: Node)
## The cat did something naughty. points: 1 trifle .. 100 legend. Send it from the thing that knows (a broken mug, a scratched sofa).
signal mischief(kind: StringName, what: Node, points: int, pos: Vector3)
## The cat did something lovable (purr, slow blink, knead, gift, rub). amount 0..1.
signal cute(kind: StringName, pos: Vector3, amount: float)
signal prop_fell(prop: Node, speed: float, by_cat: bool)
signal prop_broke(prop: Node, pos: Vector3, by_cat: bool)
signal spilled(kind: StringName, pos: Vector3, liters: float, by_cat: bool)

# --- the cat ---
## A finished or running action: eat, drink, sleep, groom, scratch, litter, climb, jump, land, pounce, carry, drop, hide ...
signal cat_did(verb: StringName, what: Node)
signal cat_meowed(kind: StringName, pos: Vector3)
signal zoomies_changed(on: bool)
signal need_changed(need: StringName, value: float)

# --- the human ---
## words use the cat's ears: only words the cat knows are readable, the rest is "blah". mood: calm, happy, sigh, angry, sleepy, baby_talk ...
signal human_said(words: String, mood: StringName, pos: Vector3)
## notice, scold, shoo, pick_up, put_down, pet, feed, clean, laugh, photo ...
signal human_reacted(kind: StringName, about: Node)

# --- the day ---
signal hour_passed(hour: int, day: int)
signal day_started(day: int)               ## midnight
## Half past six, once a day, also when time flew over it or when a life is opened that has missed it. What belongs to a new day is done here, not at midnight.
signal morning(day: int)
signal event_started(id: StringName)
signal event_ended(id: StringName)
signal wish_done(id: StringName, title: String)
signal unlocked(id: StringName, title: String)

# --- the nonsense (src/goat) ---
## The cat has done a trick, or something absurd has happened because of it. Send it once, when it is complete. id: flip roll wall_kick bounce toaster slip ...
## words: for the strip of paper ("Double backflip"). points: before anything is multiplied, 10 small .. 100 great.
signal trick(id: StringName, words: String, points: int, pos: Vector3)
## A run of tricks has ended on calm paws and counts. list: its words in order. room: where most of it happened.
signal run_banked(points: int, list: Array, room: StringName)
## Something has thrown the cat. by: sofa bed toaster chair cucumber charm ... or nothing
signal cat_launched(by: StringName, v: Vector3)
## Robin has lost their balance and is fine. cause: puddle soap ball cat robot sled ... dropped: the things that flew out of their hands
signal human_slipped(cause: StringName, dropped: Array, pos: Vector3)
signal secret_found(id: StringName, title: String, pos: Vector3)
## A charm on the collar works now, or does not any more.
signal charm_changed(id: StringName, on: bool)
## Somebody would like slow motion for a moment. weight 0 .. 1: how great the moment is. The part "tricks" decides if it happens.
signal moment(weight: float, pos: Vector3)
## Everything temporary (charms, floating, moods of the light, things that stick) is over within this picture. why: a state of the game (paused, title ...), sleep, carried, bath_day, vet or quit.
## The game does not send it when it only saves. Listeners give back what they have changed and must stand it twice in a row.
signal spells_end(why: StringName)

# --- the game itself ---
## title, playing, paused, sleeping
signal state_changed(state: StringName)
## a short line on screen, in the cat's words
signal thought(text: String, seconds: float)
