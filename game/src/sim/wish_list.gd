class_name WishList
extends RefCounted
## The wishes of the cat as data. Row: [id, words on the note, event, how often, conditions]. Wishes hears the events and counts.
## Events: "m:kind" and "m:kind:thing" (Bus.mischief), "c:kind" (Bus.cute), "d:verb" and "d:verb:last word of the prompt" (Bus.cat_did), "hr:kind" (Bus.human_reacted), "fell:thing", "carry:thing",
##   "drop:thing" and "drop:thing:room", "room:name", "meow", "nap" and "nap:place" (an hour of sleep), "zoom", "chain:3 5 8", "points" (counts points), "sec:what" (seconds: high top hidden warm near still sneak eyes),
##   the nonsense (sent by Tricks): "t:id" (a trick), "launch:by" (thrown), "slip:cause" (Robin sits down), "run:150 300 1000", "wash" (nothing happened), "dare:id", "secret:id"
## Conditions: hours [from, to], tag (eyes slow seen zoom high night), room, activity (what Robin does), human (needs Robin), each (every different one counts once), row (all in one go, a pause begins again), goat (nonsense: from day 2 on, two of five at most)

## Only these stand on the note of a player: each of them came true in a test through the real events of the game (docs/briefs/T13.md says how). `t_whole --only=wishes --wish=id` proves another one.
const PROVEN := [
	# with the keys of the bot, t_whole --only=wishes
	"alarm", "armchair", "bauble3", "books", "climbtree", "coins", "curtain", "drawer", "fridge", "kitchen", "laps", "mouse", "night", "pens", "plant", "ride", "roll", "spill", "treewater", "typing", "window", "tv", "record", "dj",
	"bell", "mug", "glass", "pushslow", "eyes", "high", "seen", "desk", "bathroom", "bauble", "remote", "glasses", "soap", "zoomcrime", "frame", "sip", "tap", "tapdrink", "rollall", "piano", "piano3", "tvbird", "ride2", "sofa", "scratch3", "post", "rings", "top",
	"highseat", "cupboard", "jumps", "wallkick", "bed", "box", "basin", "towels", "ownbed", "knead", "warm", "hide", "wash", "litter", "sock", "sockbed", "hairtie", "steal3", "pounce", "hit", "bread", "duck", "rooms", "nightwatch", "sneak", "sing", "songnight",
	"lookbad", "gift", "call", "follow", "wake", "zoom2", "still", "curtaindown", "gifts5", "quit",
	# seen while the bot played whole pieces of a day
	"chain3", "chain5", "points60", "eat", "pet", "photo", "scold", "purr", "treedown", "chain8",
	# more of an event that came true above, and the house has enough of it (t_whole --only=list counts): the plans last for days
	"mugs", "ride10", "allnests", "paper3", "broken30", "open10", "stare5", "legend", "concert",
	# nonsense, with the real tricks: t_run --only=real, and t_stunt, t_toys, t_slapstick with --hear
	"flip", "barrel", "boing", "toast", "chair", "sled", "slip", "belly", "bowl", "splat", "cucumber", "shoulder", "run150", "nothing", "run300",
	# the same events more often. Nobody has played these to their end
	"slips10", "thrown4", "dares10",
	# not here, so no player sees it: "flood". Only a test has put the sponge on the drain, nobody has played it
]


static func proven(id: String) -> bool: return id in PROVEN


const SMALL := [
	# --- things and gravity
	["mug", "Show a mug the floor", "m:broke:mug", 1, {}], ["glass", "Find out if glass is still made of glass", "m:broke:glass", 1, {}], ["pushslow", "Push something over the edge. Slowly", "m", 1, {"tag": "slow"}],
	["eyes", "Break something and do not look away", "m:broke", 1, {"tag": "eyes", "human": true}], ["books", "Lend out three books", "fell:book", 3, {}], ["high", "Drop something from very high up", "m", 1, {"tag": "high"}],
	["seen", "Do something bad in front of a witness", "m", 1, {"tag": "seen", "human": true}], ["chain3", "Three crimes in a row", "chain:3", 1, {}], ["chain5", "Five crimes in a row", "chain:5", 1, {}],
	["desk", "Tidy the desk. Down", "m:fell", 3, {"room": "office"}], ["bathroom", "Rearrange the bathroom", "m:fell", 3, {"room": "bath"}], ["kitchen", "Help in the kitchen. Three things", "m", 3, {"room": "kitchen"}],
	["night", "Make a noise at 3 a.m.", "m", 1, {"hours": [0.0, 5.0]}], ["bauble", "Pick a red fruit from the indoor tree", "m:broke:bauble", 1, {}], ["bauble3", "Harvest time. Three glass balls", "fell:bauble", 3, {}],
	["plant", "Set a plant free", "m:broke:plant_pot", 1, {}], ["remote", "Send the remote control on a journey", "fell:remote", 1, {}], ["glasses", "Hide the eyes of the human", "fell:glasses", 1, {}],
	["pens", "Three pens. Off the table. Now", "fell:pen", 3, {}], ["coins", "Money belongs on the floor", "fell:coin", 1, {}], ["soap", "Something slippery wants to fly", "fell:soap", 1, {}], ["points60", "Be a problem worth 60 points", "points", 60, {}],
	["zoomcrime", "Ruin something at full speed", "m", 1, {"tag": "zoom"}], ["frame", "Take a picture. Off the shelf", "m:broke:picture_frame", 1, {}], ["alarm", "Stop time. It stands beside the bed", "fell:alarm_clock", 1, {}],
	# --- water, paper, machines
	["sip", "Drink from a glass that is not yours", "m:drank", 1, {}], ["tap", "Let the shiny tree make water", "m:tap_on", 1, {}], ["tapdrink", "Drink fresh from the wall", "d:tap_drink", 1, {}], ["treewater", "Taste the water of the tree", "d:drink:water", 1, {}],
	["spill", "Make a small lake", "m:spilled", 1, {}], ["roll", "Find out how long paper is", "m:paper", 1, {}], ["rollall", "Find the end of the paper", "m:paper_all", 1, {}], ["piano", "Play something sad on the big table with teeth", "m:piano", 1, {}],
	["piano3", "Give a concert", "m:piano", 3, {}], ["typing", "Help Robin with the letter", "m:typing", 1, {}], ["tv", "Switch the bird window on", "m:tv_on", 1, {}], ["tvbird", "Catch the bird behind the glass", "m:tv_paw", 1, {}],
	["record", "Put on some music for your crimes", "m:record_on", 1, {}], ["dj", "Improve the music with a claw", "m:scratch", 1, {}], ["ride", "Ride the flat round animal", "c:ride", 1, {}], ["ride2", "Travel far on the flat round animal", "c:ride", 4, {}],
	# --- claws and climbing
	["sofa", "Sign the sofa", "m:scratched", 1, {}], ["scratch3", "Leave your name in three places", "m:scratched", 3, {}], ["post", "Scratch the thing that is allowed. Once. For the photo", "c:scratch_post", 1, {}],
	["climbtree", "Look for birds in the indoor tree", "m:tree_shake", 1, {}], ["curtain", "Climb the cloth wall", "m:curtain_claws", 1, {}], ["rings", "Three rings must go ping", "m:curtain_ring", 3, {}], ["top", "Sit so high that all is yours", "sec:top", 5, {}],
	["highseat", "Watch the kingdom from above. Half a minute", "sec:high", 30, {}], ["drawer", "Open a drawer. Only to look", "m:opened:drawer", 1, {}], ["fridge", "Visit the cold cupboard with the light", "m:opened:refrigerator", 1, {}],
	["cupboard", "Open what is closed. Twice", "m:opened", 2, {}], ["jumps", "Forty jumps. For the legs", "d:jump", 40, {}], ["wallkick", "Use a wall as a floor", "d:wall_kick", 1, {}],
	# --- soft and warm
	["bed", "Sleep in the big bed. In the middle", "nap:bed", 1, {}], ["box", "Sleep in a box. It is a rule", "nap:box", 1, {}], ["basin", "Be liquid in the white bowl", "nap:basin", 1, {}], ["towels", "Sleep on fresh towels. Leave hair", "nap:towels", 1, {}],
	["window", "Sleep beside the winter", "nap:window", 1, {}], ["armchair", "Steal the best chair while it is empty", "nap:armchair", 1, {}], ["ownbed", "Use your own bed. Surprise everyone", "nap:bed.", 1, {}],
	["knead", "Bake some bread on something soft", "c:knead", 4, {}], ["purr", "Run the small engine", "c:purr", 3, {}], ["warm", "Sit on something warm for half a minute", "sec:warm", 30, {}], ["hide", "Do not exist for half a minute", "sec:hidden", 30, {}],
	["still", "Do nothing for a whole minute. Do it well", "sec:still", 60, {}], ["wash", "Wash yourself, for no reason", "d:groom", 1, {}], ["litter", "Dig a hole and fill it. Important work", "d:litter", 1, {}], ["eat", "Eat, and complain about it", "d:eat", 1, {}],
	# --- hunting and mouth
	["mouse", "Carry the toy mouse around and be loud about it", "carry:toy_mouse", 1, {}], ["sock", "Steal a sock", "carry:sock", 1, {}], ["sockbed", "Bring a sock to the bedroom. Or home, depends", "drop:sock:bedroom", 1, {}],
	["hairtie", "The hair tie is yours. By law", "carry:hair_tie", 1, {}], ["steal3", "Move three small things that are not yours", "carry", 3, {"each": true}], ["pounce", "Attack five times without a reason", "d:pounce", 5, {}],
	["hit", "Catch something that moves", "d:pounce_hit", 1, {}], ["bread", "Carry bread through the house like a trophy", "carry:bread", 1, {}], ["duck", "Kidnap the yellow duck", "carry:rubber_duck", 1, {}],
	# --- the house
	["rooms", "Check all rooms. Someone has to", "room", 7, {"each": true}], ["laps", "Zoomies", "zoom", 1, {}], ["zoom2", "Zoomies. Again. Because", "zoom", 2, {}], ["nightwatch", "Night watch: five rooms in the dark", "room", 5, {"each": true, "hours": [22.5, 5.0]}],
	["sneak", "Walk half a minute as if you were smoke", "sec:sneak", 30, {}], ["sing", "Sing in the bathroom. The sound is good", "meow:bath", 3, {}], ["songnight", "Sing the song of the empty bowl at night", "meow", 4, {"hours": [0.0, 6.4]}],
	# --- Robin
	["lookbad", "Stare at Robin for ten seconds. Say nothing", "sec:eyes", 10, {"human": true}], ["gift", "Bring Robin a present. A dead sock is fine", "c:gift", 1, {"human": true}], ["pet", "Allow yourself to be petted", "hr:pet", 1, {"human": true}],
	["call", "Say something important in the video call", "meow", 2, {"activity": "call", "human": true}], ["follow", "Follow Robin so close that it is dangerous", "sec:near", 15, {"human": true}], ["photo", "Be so pretty that Robin takes a photo", "hr:photo", 1, {"human": true}],
	["scold", "Hear your full name", "hr:scold", 1, {"human": true}], ["wake", "Wake Robin before the clock does", "meow", 3, {"hours": [4.5, 6.5], "room": "bedroom", "human": true}],
	["bell", "Another cat has lost its bell here. High up", "bell", 1, {"bell": true}],
	# --- nonsense
	["flip", "Turn over in the air. Tell nobody why", "t:flip", 1, {"goat": true}], ["barrel", "Be a barrel, but in the air", "t:roll", 1, {"goat": true}], ["boing", "Find out which furniture throws best", "t:bounce", 3, {"goat": true}],
	["toast", "Stand on the hot box until it goes ding", "launch:toaster", 1, {"goat": true}], ["chair", "Let the chair with the wheels throw you", "t:chair", 1, {"goat": true}], ["sled", "Travel in a box without getting out", "t:sled", 1, {"goat": true}],
	["slip", "Watch Robin sit down very suddenly", "slip", 1, {"goat": true, "human": true}], ["belly", "Arrive on your belly", "t:slide", 1, {"goat": true}], ["bowl", "Go bowling. You are the ball", "t:bowling", 1, {"goat": true}],
	["splat", "Forget how to land", "t:splat", 1, {"goat": true}], ["cucumber", "Meet a cucumber. Stay calm. You will not", "launch:cucumber", 1, {"goat": true}], ["shoulder", "Ride the tall one", "t:shoulder", 1, {"goat": true, "human": true}],
	["run150", "A run of tricks worth 150", "run:150", 1, {"goat": true}], ["nothing", "Wash a paw. Nothing happened. Twice", "wash", 2, {"goat": true}],
]
## They last for days. The last word is what comes for it (Gifts).
const BIG := [
	["treedown", "Bring down the tree", "m:tree_down", 1, {}, "hat"], ["ride10", "Become the captain of the robot", "c:ride", 20, {}, "collar_blue"], ["allnests", "Sleep in every soft place of this house", "nap", 7, {"each": true}, "perch"],
	["mugs", "End the age of mugs. Four of them", "m:broke:mug", 4, {}, "box"], ["quit", "Send Robin's letter for them", "m:letter_sent", 1, {}, "box2"], ["flood", "Bring the sea to the kitchen", "m:flood", 1, {}, "collar_green"],
	["curtaindown", "Defeat a curtain", "m:curtain_down", 1, {}, "tunnel"], ["paper3", "Free all the paper. Every sheet", "m:paper_all", 1, {}, "toys"], ["broken30", "Thirty things that are now more things", "m:broke", 30, {}, "collar_gold"],
	["open10", "No door is closed for you. Ten of them", "m:opened", 10, {"each": false}, "toys2"], ["stare5", "Five crimes with eye contact", "m", 5, {"tag": "eyes", "human": true}, "collar_none"], ["chain8", "Eight crimes in one breath", "chain:8", 1, {}, "tree"],
	["gifts5", "Bring Robin five presents", "c:gift", 5, {"human": true}, "toys3"], ["legend", "Collect 10000 points in one life", "points", 10000, {}, "crown"], ["concert", "Play the piano until Robin loves it", "m:piano", 10, {}, "tunnel2"],
	["run300", "A run of 300 without touching reason", "run:300", 1, {"goat": true}, "collar_orange"], ["slips10", "Make Robin sit down ten times", "slip", 10, {"goat": true, "human": true}, "collar_violet"],
	["thrown4", "Be thrown by four different things", "launch", 4, {"goat": true, "each": true}, "collar_silver"], ["dares10", "Win ten dares", "dare", 10, {"goat": true}, "collar_black"],
]
