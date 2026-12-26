class_name SoundNames
extends RefCounted
## Every sound that exists. Ask for them with Sfx.play("glass_break", pos), Sfx.loop("tap", node), Sfx.impact("ceramic", "wood", speed, pos, size).
##
## Row: [name, maker, how many versions, loudness, options]
##   name      %s stands for every word of "each"
##   maker     file and function: "cat.step" is MakeCat.step in make_cat.gd. It gets the word of "each", or "of"
##   loudness  dB at one metre. Speech is -20, a soft paw -38, breaking glass -10
##   options   loop: for Sfx.loop. vary: how much the pitch changes from time to time (0.04 = 4 percent). kind: voice, ambience, music (else it is an effect). flat: no place in the room, for menus
##
## Other words are understood too: the two halves of a name may be swapped (glass_break = break_glass), ALSO lists more, and an unknown surface becomes a similar one (LIKE).
## Speech is made while the game runs, see Voice.say(words, mood). Notes of the trio: Sfx.note("piano", 60, pos).

const SURFACES := ["wood", "tile", "carpet", "fabric", "metal", "glass", "ceramic", "paper", "plant", "plastic", "stone", "skin"]
const FLOORS := ["wood", "tile", "carpet", "fabric", "metal", "glass", "ceramic", "paper", "plant", "plastic", "stone", "skin", "snow", "water"]
const HARD := ["wood", "tile", "metal", "glass", "ceramic", "plastic", "stone"]
const HITS := ["glass_s", "glass_m", "glass_l", "ceramic_s", "ceramic_m", "ceramic_l", "wood_s", "wood_m", "wood_l", "metal_s", "metal_m", "metal_l", "plastic_s", "plastic_m", "plastic_l", "stone_s", "stone_m", "stone_l",
	"paper_s", "paper_m", "paper_l", "fabric_s", "fabric_m", "fabric_l", "plant_s", "plant_m", "plant_l", "skin_s", "skin_m", "skin_l"]
const HITS_SOFT := ["glass_s_soft", "glass_m_soft", "ceramic_s_soft", "ceramic_m_soft", "wood_s_soft", "wood_m_soft", "wood_l_soft", "metal_s_soft", "metal_m_soft", "plastic_s_soft", "plastic_m_soft", "stone_m_soft"]

const PIANO := [29, 33, 37, 41, 45, 49, 53, 57, 61, 65, 69, 73, 77, 81, 85, 89]      # notes in between are bent a little
const BASS := [28, 31, 34, 37, 40, 43, 46, 49, 52]
const VIBES := [62, 66, 70, 74, 78, 82, 86]

const TABLE := [
	# --- paws and claws. The cat module plays land, claw, jump and kick_wall, CatSounds plays steps, ticks, skids and the bell
	["step_%s", "cat.step", 6, -38.0, {"each": FLOORS, "vary": 0.05}],
	["land_%s", "cat.land", 4, -26.0, {"each": FLOORS}],
	["tick_%s", "cat.tick", 6, -36.0, {"each": HARD, "vary": 0.06}],
	["claw_%s", "cat.claw", 5, -23.0, {"each": SURFACES, "vary": 0.06}],
	["skid_%s", "cat.skid", 4, -24.0, {"each": ["wood", "tile", "soft"]}],
	["jump", "cat.jump", 4, -34.0, {"of": "off"}],
	["kick_wall", "cat.jump", 4, -24.0, {"of": "wall"}],
	["bell", "cat.bell", 10, -38.0, {"vary": 0.015}],
	# --- mouth and body of the cat: one lick, one bite, one stroke at a time
	["lick", "cat.mouth", 7, -35.0, {"of": "lick", "vary": 0.07}],
	["crunch", "cat.mouth", 8, -30.0, {"of": "crunch", "vary": 0.07}],          # dry food
	["chew", "cat.mouth", 6, -34.0, {"of": "chew", "vary": 0.07}],              # wet food
	["lap", "cat.mouth", 8, -34.0, {"of": "lap", "vary": 0.07}],
	["gulp", "cat.mouth", 3, -38.0, {"of": "gulp"}],
	["sniff", "cat.mouth", 5, -38.0, {"of": "sniff"}],
	["sneeze", "cat.mouth", 3, -24.0, {"of": "sneeze"}],
	["hairball", "cat.mouth", 2, -22.0, {"of": "hairball"}],
	["dig", "cat.body", 6, -27.0, {"of": "dig", "vary": 0.07}],                 # one stroke in the litter
	["shake", "cat.body", 3, -27.0, {"of": "shake"}],
	["swat", "cat.body", 5, -34.0, {"of": "swat", "vary": 0.08}],               # a paw through the air
	["paw", "cat.body", 5, -34.0, {"of": "tap", "vary": 0.08}],                 # a paw on a thing
	["knead", "cat.body", 5, -38.0, {"of": "knead"}],
	["tail", "cat.body", 4, -34.0, {"of": "tail"}],
	["rustle", "cat.body", 5, -40.0, {"of": "rustle"}],                         # fur along a leg
	["purr", "cat.purr", 1, -30.0, {"loop": true}],
	["purr_deep", "cat.purr", 1, -29.0, {"loop": true, "of": "deep"}],
	# --- the voice of the cat. Cat.meow("ask") plays meow_ask
	["meow_ask", "meow.call_", 6, -18.0, {"of": "ask"}],                        # the usual one
	["meow_greet", "meow.call_", 4, -22.0, {"of": "greet"}],                    # short and friendly, somebody comes home
	["meow_demand", "meow.call_", 4, -14.0, {"of": "demand"}],                  # long and loud
	["meow_food", "meow.call_", 3, -15.0, {"of": "food"}],                      # in front of an empty bowl
	["meow_question", "meow.call_", 3, -20.0, {"of": "question"}],              # goes up at the end
	["meow_lost", "meow.call_", 3, -18.0, {"of": "lost"}],                      # alone behind a closed door
	["meow_protest", "meow.call_", 3, -18.0, {"of": "protest"}],                # carried away
	["meow_hurt", "meow.call_", 3, -12.0, {"of": "hurt"}],                      # a tail under a foot
	["meow_happy", "meow.call_", 3, -22.0, {"of": "happy"}],                    # petted
	["meow_sleepy", "meow.call_", 3, -30.0, {"of": "sleepy"}],                  # woken up
	["meow_play", "meow.call_", 3, -20.0, {"of": "play"}],
	["meow_muffled", "meow.call_", 3, -20.0, {"of": "muffled"}],                # with something in the mouth
	["meow_yowl", "meow.call_", 3, -11.0, {"of": "yowl"}],                      # three in the morning
	["meow_trill", "meow.call_", 5, -24.0, {"of": "trill"}],                    # brrrp, while jumping up
	["meow_chirp", "meow.call_", 4, -26.0, {"of": "chirp"}],                    # at a bird
	["meow_chatter", "meow.call_", 3, -26.0, {"of": "chatter"}],                # at a bird behind glass
	["meow_silent", "meow.call_", 3, -36.0, {"of": "silent"}],                  # the mouth opens, nothing comes out
	["meow_hiss", "meow.call_", 3, -20.0, {"of": "hiss"}],
	["meow_growl", "meow.call_", 2, -24.0, {"of": "growl"}],
	["choir_note", "choir.note", 4, -14.0, {"vary": 0.0}], ["choir_long", "choir.note", 4, -14.0, {"of": "long", "vary": 0.0}],          # one note at 440 Hz, Choir sings with it
	# --- things hit things. Sfx.impact chooses: s small (spoon), m hand-sized (mug), l big (chair), soft = lands on carpet or a cushion. thud = the answer of what is below
	["hit_%s", "matter.hit", 5, -16.0, {"each": HITS, "vary": 0.05}],
	["hit_%s", "matter.hit", 3, -20.0, {"each": HITS_SOFT, "vary": 0.05}],
	["thud_%s", "matter.thud", 4, -18.0, {"each": SURFACES, "vary": 0.05}],
	# --- things break
	["break_glass", "matter.break_", 4, -10.0, {"of": "glass"}],                # a vase, a window, a big glass
	["break_drink", "matter.break_", 4, -12.0, {"of": "drink"}],                # a thin drinking glass
	["break_ceramic", "matter.break_", 4, -11.0, {"of": "ceramic"}],            # a mug, a plate
	["break_pot", "matter.break_", 3, -10.0, {"of": "pot"}],                    # clay with soil
	["break_ball", "matter.break_", 4, -16.0, {"of": "ball"}],                  # a glass ball of the tree
	["break_egg", "matter.break_", 3, -21.0, {"of": "egg"}],
	["shard_glass", "matter.shard", 8, -25.0, {"of": "glass", "vary": 0.12}],   # one piece jumps
	["shard_ceramic", "matter.shard", 6, -25.0, {"of": "ceramic", "vary": 0.12}],
	# --- things move over a floor. Loops: Sfx.tune(handle, dB, pitch) with the speed of the thing
	["roll_%s", "matter.roll", 1, -30.0, {"each": ["ball", "glass", "metal", "wood"], "loop": true}],
	["slide_%s", "matter.slide", 1, -33.0, {"each": ["soft", "ceramic", "glass", "wood", "metal"], "loop": true}],
	# --- paper, cloth, small things
	["tear_paper", "matter.tear", 5, -24.0, {"of": "paper"}],
	["tear_cloth", "matter.tear", 4, -24.0, {"of": "cloth"}],
	["crinkle_%s", "matter.crinkle", 5, -27.0, {"each": ["paper", "bag", "box"], "vary": 0.06}],
	["unroll", "house.small", 1, -27.0, {"of": "roll", "loop": true}],          # the toilet paper
	["keys", "matter.jingle", 4, -24.0, {"of": "keys"}],
	["coin", "matter.jingle", 3, -25.0, {"of": "coin"}],
	["cutlery", "matter.jingle", 4, -20.0, {"of": "cutlery"}],
	["baubles", "matter.jingle", 5, -30.0, {"of": "baubles"}],                  # the fir tree shakes
	["spring", "matter.toy", 3, -24.0, {"of": "spring"}],                       # the door stopper
	["squeak", "matter.toy", 4, -23.0, {"of": "squeak"}],                       # a rubber toy
	["yarn", "matter.toy", 3, -40.0, {"of": "yarn"}],
	["feather", "matter.toy", 3, -40.0, {"of": "feather"}],
	["pen", "matter.toy", 4, -28.0, {"of": "pen"}],
	# --- doors and cupboards
	["door_shut", "house.door", 4, -15.0, {"of": "shut"}],
	["door_bump", "house.door", 3, -21.0, {"of": "bump"}],
	["door_creak", "house.door", 5, -26.0, {"of": "creak"}],
	["door_latch", "house.door", 3, -25.0, {"of": "latch"}],
	["door_front", "house.door", 2, -13.0, {"of": "front"}],
	["knock", "house.door", 3, -17.0, {"of": "knock"}],
	["%s", "house.leaf", 3, -23.0, {"each": ["cupboard_open", "drawer_open", "slider_open", "oven_open", "trash_open", "piano_lid_open", "plastic_lid_open", "wardrobe_open", "washer_door_open", "toilet_lid_open", "laptop_open"]}],
	["%s", "house.leaf", 4, -20.0, {"each": ["cupboard_shut", "drawer_shut", "slider_shut", "oven_shut", "trash_shut", "piano_lid_shut", "plastic_lid_shut", "wardrobe_shut", "washer_door_shut", "toilet_lid_shut", "laptop_shut"]}],
	["%s", "house.leaf", 2, -24.0, {"each": ["cupboard_stop", "drawer_stop", "slider_stop", "oven_stop", "fridge_stop", "trash_stop", "piano_lid_stop"]}],
	# --- machines and small things of the house
	["clock", "house.clock", 1, -31.0, {"of": "both", "loop": true}],           # tick, tock, one each second. The clock in the living room asks for -14 dB, so this is meant for that
	["clock_tick", "house.clock", 4, -41.0, {"of": "tick", "vary": 0.0}],
	["clock_tock", "house.clock", 4, -41.0, {"of": "tock", "vary": 0.0}],
	["radiator_tick", "house.radiator", 6, -36.0, {"of": "tick", "vary": 0.08}],
	["radiator_gurgle", "house.radiator", 2, -40.0, {"of": "gurgle"}],
	["fridge", "house.fridge", 1, -42.0, {"of": "hum", "loop": true}],
	["fridge_on", "house.fridge", 1, -36.0, {"of": "on"}],
	["fridge_off", "house.fridge", 2, -34.0, {"of": "off"}],
	["fridge_open", "house.fridge", 3, -24.0, {"of": "open"}],
	["fridge_shut", "house.fridge", 3, -21.0, {"of": "shut"}],
	["washer", "house.washer", 1, -29.0, {"of": "wash", "loop": true}],
	["washer_spin", "house.washer", 1, -23.0, {"of": "spin", "loop": true}],
	["robot", "house.robot", 1, -25.0, {"of": "run", "loop": true}],
	["robot_bump", "house.robot", 4, -24.0, {"of": "bump"}],
	["robot_chime", "house.robot", 1, -24.0, {"of": "chime", "vary": 0.0}],
	["robot_sad", "house.robot", 1, -24.0, {"of": "sad", "vary": 0.0}],         # stuck
	["kettle", "house.kitchen", 1, -26.0, {"of": "kettle"}],                    # nine seconds, ends with the click
	["coffee", "house.kitchen", 1, -23.0, {"of": "coffee"}],                    # eight seconds
	["microwave", "house.kitchen", 1, -31.0, {"of": "microwave", "loop": true}],
	["microwave_beep", "house.kitchen", 1, -25.0, {"of": "beep", "vary": 0.0}],
	["igniter", "house.kitchen", 2, -26.0, {"of": "igniter"}],                  # the gas stove
	["sizzle", "house.kitchen", 1, -30.0, {"of": "sizzle", "loop": true}],
	["key", "house.small", 14, -34.0, {"of": "key", "vary": 0.06}],             # one key of a keyboard
	["mouse_click", "house.small", 4, -38.0, {"of": "mouse"}],
	["switch", "house.small", 4, -28.0, {"of": "switch"}],
	["printer", "house.small", 1, -27.0, {"of": "printer"}],
	["vinyl", "house.small", 1, -44.0, {"of": "vinyl", "loop": true}],
	["floor_creak", "house.small", 7, -33.0, {"of": "creak", "vary": 0.1}],
	["beam", "house.small", 5, -36.0, {"of": "beam", "vary": 0.12}],            # the old house moves
	["curtain", "house.small", 3, -27.0, {"of": "curtain"}],
	["doorbell", "house.bells", 1, -17.0, {"of": "door", "vary": 0.0}],
	["alarm", "house.bells", 1, -13.0, {"of": "alarm", "loop": true}],
	["phone", "house.bells", 1, -21.0, {"of": "phone", "vary": 0.0}],
	["phone_buzz", "house.bells", 1, -26.0, {"of": "buzz", "vary": 0.0}],
	["tv", "voice.tv", 1, -34.0, {"loop": true}],                               # two people talk far away in a box
	# --- water
	["drop", "nature.water", 8, -34.0, {"of": "drop", "vary": 0.12}],           # into water
	["drip", "nature.water", 6, -27.0, {"of": "drip", "vary": 0.12}],           # on metal or tile. The kitchen asks for -14 dB
	["tap", "nature.water", 1, -28.0, {"of": "tap", "loop": true}],
	["shower", "nature.water", 1, -26.0, {"of": "shower", "loop": true}],
	["pour", "nature.water", 2, -28.0, {"of": "pour"}],
	["splash", "nature.water", 4, -18.0, {"of": "splash"}],
	["plop", "nature.water", 5, -26.0, {"of": "plop", "vary": 0.1}],
	["spill", "nature.water", 4, -22.0, {"of": "spill"}],
	["flush", "nature.water", 1, -20.0, {"of": "flush"}],
	# --- fire, wind, animals, far away
	["fire", "nature.fire", 1, -35.0, {"of": "burn", "loop": true}],
	["fire_pop", "nature.fire", 5, -26.0, {"of": "pop", "vary": 0.1}],
	["wind", "nature.wind", 1, -41.0, {"of": "blow", "loop": true, "kind": "ambience"}],
	["wind_gust", "nature.wind", 4, -38.0, {"of": "gust", "kind": "ambience"}],
	["hush", "nature.wind", 1, -58.0, {"of": "hush", "loop": true, "kind": "ambience", "flat": true}],
	["bird_tit", "nature.bird", 4, -40.0, {"of": "tit", "kind": "ambience"}],
	["bird_sparrow", "nature.bird", 5, -40.0, {"of": "sparrow", "kind": "ambience"}],
	["bird_robin", "nature.bird", 5, -40.0, {"of": "robin", "kind": "ambience"}],
	["bird_crow", "nature.bird", 3, -38.0, {"of": "crow", "kind": "ambience"}],
	["bird_owl", "nature.bird", 2, -42.0, {"of": "owl", "kind": "ambience"}],
	["car", "nature.far", 2, -42.0, {"of": "car", "kind": "ambience"}],
	["church_bell", "nature.far", 1, -44.0, {"of": "bell", "vary": 0.0, "kind": "ambience"}],
	["dog", "nature.far", 3, -44.0, {"of": "dog", "kind": "ambience"}],
	["snow_slide", "nature.far", 2, -31.0, {"of": "snow", "kind": "ambience"}],
	# --- the human: feet (at the foot, for every step), clothes, work
	["foot_%s", "people.step", 6, -31.0, {"each": ["sock_wood", "sock_tile", "sock_carpet"], "vary": 0.05}],
	["foot_%s", "people.step", 6, -24.0, {"each": ["shoe_wood", "shoe_tile", "shoe_carpet"], "vary": 0.05}],
	["cloth", "people.clothes", 5, -36.0, {"of": "rustle", "vary": 0.08}],
	["sit", "people.clothes", 3, -28.0, {"of": "sit"}],
	["bed", "people.clothes", 3, -31.0, {"of": "bed"}],
	["clap", "people.clothes", 2, -17.0, {"of": "clap"}],
	["zip", "people.clothes", 2, -28.0, {"of": "zip"}],
	["chop", "people.work", 3, -21.0, {"of": "chop"}],
	["stir", "people.work", 3, -26.0, {"of": "stir"}],
	["can_open", "people.work", 2, -20.0, {"of": "can"}],                       # calls every cat
	["treats", "people.work", 3, -22.0, {"of": "treats"}],                      # so does this
	["kibble", "people.work", 3, -22.0, {"of": "kibble"}],                      # food falls into the bowl
	["sweep", "people.work", 5, -27.0, {"of": "sweep", "vary": 0.06}],
	["page", "people.work", 4, -34.0, {"of": "page"}],
	["camera", "people.work", 1, -28.0, {"of": "camera"}],
	["brush_teeth", "people.work", 1, -35.0, {"of": "brush", "loop": true}],
	["unpack", "people.work", 2, -22.0, {"of": "tape"}],
	["sigh", "voice.noise", 4, -27.0, {"of": "sigh", "kind": "voice"}],
	["gasp", "voice.noise", 3, -23.0, {"of": "gasp", "kind": "voice"}],
	["laugh", "voice.noise", 4, -18.0, {"of": "laugh", "kind": "voice"}],
	["giggle", "voice.noise", 3, -22.0, {"of": "giggle", "kind": "voice"}],
	["yawn", "voice.noise", 3, -25.0, {"of": "yawn", "kind": "voice"}],
	["snore", "voice.noise", 4, -30.0, {"of": "snore", "kind": "voice"}],
	["hum", "voice.noise", 4, -28.0, {"of": "hum", "kind": "voice"}],
	["cough", "voice.noise", 2, -20.0, {"of": "cough", "kind": "voice"}],
	["sneeze_human", "voice.noise", 2, -17.0, {"of": "sneeze", "kind": "voice"}],
	["pspsps", "voice.noise", 3, -26.0, {"of": "pss", "kind": "voice"}],
	["kiss", "voice.noise", 2, -30.0, {"of": "kiss", "kind": "voice"}],
	["tut", "voice.noise", 2, -27.0, {"of": "tut", "kind": "voice"}],
	# --- the nonsense (src/goat). climbs: goes one half tone up with every trick of a run, see RunSounds. Not when somebody asks for a pitch of its own
	["flop", "nonsense.knock", 4, -20.0, {"of": "flop", "vary": 0.05}],         # the cat lets go of all its bones
	["boing_soft", "nonsense.spring", 3, -17.0, {"of": "soft", "climbs": true}],         # a sofa, a cushion
	["boing_big", "nonsense.spring", 3, -14.0, {"of": "big", "climbs": true}],           # a bed
	["cucumber_boing", "nonsense.spring", 2, -14.0, {"of": "cucumber"}],
	["bungee_pluck", "nonsense.spring", 2, -21.0, {"of": "bungee", "vary": 0.0}],        # an elastic line, higher when it is tight
	["rubber_wall", "nonsense.spring", 2, -18.0, {"of": "wall", "vary": 0.0}],
	["toaster_tick", "nonsense.toaster", 4, -40.0, {"of": "tick", "vary": 0.01}],        # the toaster asks for +10 dB
	["toaster_lever", "nonsense.toaster", 2, -18.0, {"of": "lever"}],
	["toaster_pop", "nonsense.toaster", 2, -21.0, {"of": "pop"}],                        # and for +8
	["ding", "nonsense.toaster", 1, -18.0, {"of": "ding", "vary": 0.0}],
	["whoosh_flip", "nonsense.air", 5, -24.0, {"of": "flip", "vary": 0.07}],
	["cloth_whip", "nonsense.air", 2, -16.0, {"of": "cloth"}],                           # a table cloth is gone
	["slip_whistle", "nonsense.slip", 4, -17.0, {"of": "whistle", "vary": 0.04}],        # a wet sock on wood
	["soap_zing", "nonsense.slip", 3, -18.0, {"of": "zing", "vary": 0.05}],
	["rug_slide", "nonsense.slip", 1, -22.0, {"of": "rug", "loop": true}],
	["bonk", "nonsense.knock", 4, -15.0, {"of": "bonk", "vary": 0.05}],
	["heavy_step", "nonsense.knock", 4, -15.0, {"of": "heavy", "vary": 0.05}],
	["hoof", "nonsense.knock", 6, -21.0, {"of": "hoof", "vary": 0.05}],                  # a small cat at three in the morning
	["warp", "nonsense.air", 2, -19.0, {"of": "warp", "vary": 0.04}],                    # a cat is gone, because a can was opened elsewhere
	["chair_kick", "nonsense.knock", 3, -20.0, {"of": "kick"}],
	["bowl_pour", "nonsense.knock", 2, -23.0, {"of": "pour"}],
	["zap", "nonsense.spark", 3, -12.0, {"of": "zap"}],
	["crackle", "nonsense.spark", 5, -28.0, {"of": "crackle", "vary": 0.0}],             # one thing sticks to the fur. Give it a pitch
	["balloon_pop", "nonsense.spark", 3, -19.0, {"of": "balloon", "vary": 0.06}],       # the balloons ask for +8 dB, and a lower pitch
	["bubble_wrap", "nonsense.stick", 6, -20.0, {"of": "bubble", "vary": 0.10}],        # one bubble under a paw
	["label_peel", "nonsense.stick", 3, -22.0, {"of": "peel", "vary": 0.06}], ["label_stick", "nonsense.stick", 3, -23.0, {"of": "press", "vary": 0.06}],
	["party_bang", "nonsense.spark", 2, -16.0, {"of": "party"}],
	["fly", "nonsense.tone", 1, -36.0, {"of": "fly", "loop": true}],                    # one fly in December
	["sonic_meow", "nonsense.sonic", 2, -6.0, {}],
	["toast_hover", "nonsense.tone", 1, -24.0, {"of": "toast", "loop": true}],
	["dot_blip", "nonsense.tone", 1, -27.0, {"of": "dot", "vary": 0.0}],
	["bell_found", "nonsense.tone", 1, -17.0, {"of": "bell", "vary": 0.0}],
	["gong", "nonsense.tone", 1, -14.0, {"of": "gong", "vary": 0.0}],
	["can_chime", "nonsense.tone", 1, -22.0, {"of": "chime", "vary": 0.0}],              # the loudspeaker listens
	["can_voice", "nonsense.tone", 1, -22.0, {"of": "understood", "vary": 0.0}],         # and is sure that it has understood
	["robot_beep", "nonsense.tone", 1, -21.0, {"of": "beep", "vary": 0.0}],
	["robot_rage", "nonsense.robot", 1, -17.0, {"loop": true}],
	["lamp_creak", "nonsense.furniture", 5, -25.0, {"of": "lamp", "vary": 0.05}],
	["chair_whirr", "nonsense.furniture", 1, -23.0, {"of": "whirr", "loop": true}],
	["chair_roll", "nonsense.furniture", 3, -22.0, {"of": "roll"}],
	["sled_scrape", "nonsense.furniture", 5, -21.0, {"of": "sled", "vary": 0.06}],
	["run_tick", "nonsense.count", 1, -31.0, {"of": "tick", "flat": true, "climbs": true, "vary": 0.0}],
	["run_bank", "nonsense.count", 2, -25.0, {"of": "bank", "flat": true, "vary": 0.0}],
	["record", "nonsense.count", 1, -23.0, {"of": "record", "flat": true, "vary": 0.0}],
	["crowd_purr", "nonsense.crowd", 1, -24.0, {"loop": true}],
	["ball_boing", "nonsense.rubber", 4, -16.0, {"of": "boing", "vary": 0.05}], ["ball_hiss", "nonsense.rubber", 3, -21.0, {"of": "hiss", "vary": 0.05}], ["ball_jet", "nonsense.rubber", 1, -13.0, {"of": "jet", "loop": true}],          # the exercise ball (src/goat/roll)
	["ball_pump", "nonsense.rubber", 3, -22.0, {"of": "pump", "vary": 0.04}], ["ball_skin", "nonsense.rubber", 2, -20.0, {"of": "skin"}],
	["pipe_rumble", "nonsense.pipes", 1, -13.0, {"of": "rumble", "vary": 0.0}], ["geyser", "nonsense.pipes", 1, -11.0, {"of": "geyser", "vary": 0.0}], ["plunger", "nonsense.pipes", 3, -17.0, {"of": "plunger", "vary": 0.06}],          # the toilet
	# --- the porch (src/goat/porch)
	["snow_roll", "snow.ball", 1, -23.0, {"of": "roll", "loop": true}], ["snow_burst", "snow.ball", 3, -13.0, {"of": "burst", "vary": 0.05}],
	["ice_ring", "snow.ice", 7, -27.0, {"of": "ring", "vary": 0.06}], ["ice_break", "snow.ice", 4, -21.0, {"of": "break", "vary": 0.06}], ["ice_note", "snow.ice", 1, -25.0, {"of": "note", "vary": 0.0}],          # in tune: Icicles plays it at nine heights
	# --- the pet cameras (src/goat/replay)
	["tv_hiss", "replay.tv", 3, -27.0, {"of": "hiss", "vary": 0.03}], ["cam_zoom", "replay.tv", 1, -28.0, {"of": "zoom", "vary": 0.0}], ["cam_beep", "replay.tv", 1, -36.0, {"of": "beep", "vary": 0.0}],
	# --- the man in the chimney (src/goat/visitor)
	["sleigh_bells", "visitor.bells", 3, -25.0, {"vary": 0.02}], ["hoof_roof", "visitor.roof", 6, -22.0, {"of": "hoof", "vary": 0.05}], ["roof_bump", "visitor.roof", 2, -13.0, {"of": "bump"}],
	["soot_trickle", "visitor.soot", 4, -31.0, {"of": "trickle"}], ["soot_puff", "visitor.soot", 3, -16.0, {"of": "puff"}], ["boot_kick", "visitor.boot", 5, -21.0, {"of": "kick", "vary": 0.05}],
	["boot_tug", "visitor.boot", 4, -18.0, {"of": "tug"}], ["leather_creak", "visitor.boot", 6, -33.0, {"of": "creak", "vary": 0.06}], ["cork_plop", "visitor.cork", 2, -10.0, {}],
	["sack_drop", "visitor.sack", 3, -20.0, {"of": "drop"}], ["sack_drag", "visitor.sack", 4, -30.0, {"of": "drag"}],
	# --- the office (src/goat/office)
	["copy_scan", "office.copier", 2, -21.0, {"of": "scan", "vary": 0.02}], ["copy_sheet", "office.copier", 4, -21.0, {"of": "sheet", "vary": 0.06}], ["copy_jam", "office.copier", 1, -17.0, {"of": "jam", "vary": 0.0}],
	["call_ring", "office.tone", 1, -27.0, {"of": "ring", "vary": 0.0}], ["call_join", "office.tone", 1, -24.0, {"of": "join", "vary": 0.0}], ["call_leave", "office.tone", 1, -24.0, {"of": "leave", "vary": 0.0}],
	["call_mute", "office.tone", 1, -26.0, {"of": "mute", "vary": 0.0}], ["call_hand", "office.tone", 1, -25.0, {"of": "hand", "vary": 0.0}], ["call_fanfare", "office.tone", 1, -20.0, {"of": "fanfare", "vary": 0.0}],
	["call_applause", "office.people", 2, -21.0, {"of": "applause", "vary": 0.0}], ["call_aww", "office.people", 3, -20.0, {"of": "aww", "vary": 0.03}], ["call_ooh", "office.people", 3, -21.0, {"of": "ooh", "vary": 0.03}],
	["call_munch", "office.people", 3, -29.0, {"of": "munch", "vary": 0.05}], ["dog_woof", "office.dog", 3, -20.0, {"of": "woof", "vary": 0.05}], ["dog_whine", "office.dog", 2, -24.0, {"of": "whine", "vary": 0.05}],
	# --- nobody will believe it (src/goat/ghosts)
	["wall_patter", "ghosts.walls", 6, -28.0, {"of": "patter", "vary": 0.05}], ["wall_knock", "ghosts.walls", 4, -17.0, {"of": "knock", "vary": 0.03}], ["nothing", "ghosts.walls", 4, -20.0, {"of": "nothing", "vary": 0.05}],
	# --- the screen: paper notes, pencil, stickers
	["ui_note", "house.screen", 3, -30.0, {"of": "note", "flat": true}],
	["ui_pencil", "house.screen", 4, -34.0, {"of": "pencil", "flat": true}],
	["ui_sticker", "house.screen", 3, -26.0, {"of": "sticker", "flat": true}],
	["ui_tick", "house.screen", 3, -36.0, {"of": "tick", "flat": true}],
	["ui_pick", "house.screen", 2, -32.0, {"of": "pick", "flat": true}],
	["ui_wish", "house.screen", 1, -26.0, {"of": "wish", "flat": true, "vary": 0.0}],
	["ui_title", "house.screen", 1, -26.0, {"of": "title", "flat": true, "vary": 0.0}],
	# --- the trio, note by note (60 is the middle C). Sfx.note("piano", 60, pos) also works for a cat on the keys
	["piano_%s", "music.piano", 2, -20.0, {"each": PIANO, "kind": "music", "vary": 0.0}],
	["bass_%s", "music.bass", 2, -20.0, {"each": BASS, "kind": "music", "vary": 0.0}],
	["vibes_%s", "music.vibes", 1, -20.0, {"each": VIBES, "kind": "music", "vary": 0.0}],
	["drum_%s", "music.drum", 5, -24.0, {"each": ["ride", "hat", "stir", "tap", "snare", "kick", "stick"], "kind": "music", "vary": 0.0}],
	["drum_crash", "music.drum", 2, -20.0, {"of": "crash", "kind": "music", "vary": 0.0}],
]

## Other words for the same thing.
const ALSO := {
	&"meow": &"meow_ask", &"toy_mouse": &"squeak", &"growl": &"meow_growl", &"hiss": &"meow_hiss", &"cat_sneeze": &"sneeze", &"human_sneeze": &"sneeze_human", &"door_open": &"door_latch", &"door_close": &"door_shut", &"front_door": &"door_front", &"handle": &"door_latch", &"water_drop": &"drop", &"dripping": &"drip",
	&"water": &"tap", &"tap_run": &"tap", &"water_tap": &"tap", &"toilet": &"flush", &"toilet_flush": &"flush", &"paper_roll": &"unroll", &"toilet_paper": &"unroll", &"glass_shard": &"shard_glass", &"vase_break": &"break_glass", &"mug_break": &"break_ceramic",
	&"plate_break": &"break_ceramic", &"pot_break": &"break_pot", &"plant_break": &"break_pot", &"bulb_break": &"break_ball", &"bauble_break": &"break_ball", &"window_break": &"break_glass", &"rip": &"tear_cloth", &"tear": &"tear_paper", &"rip_paper": &"tear_paper",
	&"eat": &"crunch", &"eat_dry": &"crunch", &"eat_wet": &"chew", &"drink": &"lap", &"groom": &"lick", &"litter": &"dig", &"fridge_hum": &"fridge", &"fridge_close": &"fridge_shut", &"vacuum": &"robot", &"robot_vacuum": &"robot",
	&"robot_start": &"robot_chime", &"robot_stuck": &"robot_sad", &"keyboard": &"key", &"typing": &"key", &"key_press": &"key", &"mouse": &"mouse_click", &"light_switch": &"switch", &"lamp": &"switch", &"phone_ring": &"phone", &"bell_door": &"doorbell", &"alarm_clock": &"alarm",
	&"television": &"tv", &"fireplace": &"fire", &"radiator": &"radiator_tick", &"creak": &"floor_creak", &"cupboard": &"cupboard_open", &"cupboard_close": &"cupboard_shut", &"drawer": &"drawer_open", &"drawer_close": &"drawer_shut", &"pan": &"sizzle", &"stove": &"igniter", &"cook": &"sizzle",
	&"boil": &"kettle", &"broom": &"sweep", &"vomit": &"hairball", &"food_pour": &"kibble", &"treat": &"treats", &"tin": &"can_open", &"parcel": &"unpack", &"photo": &"camera", &"applause": &"clap", &"psst": &"pspsps", &"door_stopper": &"spring", &"doorstop": &"spring",
	&"box": &"crinkle_box", &"bag": &"crinkle_bag", &"paper": &"crinkle_paper", &"cardboard": &"crinkle_box", &"ornaments": &"baubles", &"tree_shake": &"baubles", &"clothes": &"cloth", &"bubble": &"plop", &"owl": &"bird_owl", &"crow": &"bird_crow", &"bird": &"bird_sparrow",
	&"click": &"ui_pick", &"ui_click": &"ui_pick", &"ui_hover": &"ui_tick", &"ui_move": &"ui_tick", &"ui_open": &"ui_note", &"ui_close": &"ui_note", &"ui_page": &"ui_note", &"ui_done": &"ui_wish", &"ui_points": &"ui_sticker", &"ui_write": &"ui_pencil"}

## Sfx.loop asked for a single sound: this is the endless one.
const LOOP_OF := {&"clock_tick": &"clock", &"clock_tock": &"clock", &"robot_chime": &"robot"}

## A surface that has no sounds of its own sounds like this one.
const LIKE := {"fur": "skin", "hair": "skin", "body": "skin", "leather": "fabric", "velvet": "fabric", "linen": "fabric", "wool": "fabric", "blanket": "fabric", "cloth": "fabric", "rug": "carpet", "sisal": "carpet", "rope": "carpet", "cork": "wood", "bark": "wood", "wicker": "wood",
	"cardboard": "paper", "book": "paper", "leaf": "plant", "leaves": "plant", "soil": "plant", "needles": "plant", "food": "plant", "rubber": "plastic", "foam": "fabric", "brass": "metal", "steel": "metal", "iron": "metal", "tin": "metal", "porcelain": "ceramic", "clay": "ceramic",
	"marble": "stone", "brick": "stone", "plaster": "stone", "concrete": "stone", "ice": "glass", "floor": "wood", "water": "skin", "snow": "carpet"}


## All single sounds: name -> [maker file, function, word for the maker, versions, loudness, options]
static func all() -> Dictionary:
	var out := {}
	for row: Array in TABLE:
		var o: Dictionary = row[4]
		var f: PackedStringArray = (row[1] as String).split(".")
		if o.has("each"):
			for w: Variant in o.each: out[StringName(row[0] % str(w))] = [f[0], f[1], str(w), row[2], row[3], o]
		else: out[StringName(row[0])] = [f[0], f[1], o.get("of", ""), row[2], row[3], o]
	return out
