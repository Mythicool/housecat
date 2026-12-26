# Goal
Write a map of the nonsense layer `game/src/goat/` for the agents who will build the next round: "who to ask for what". Most of the next features join two or three parts that exist already, so a builder must find in one minute how to start, stop and hear each part from outside.

# Read
`docs/ARCHITECTURE.md` (style and length of its entries), `game/src/goat/boot.gd`, then every folder in `game/src/goat/`: its `boot.gd`, the head comment of every file, the public functions, signals and static vars. `game/src/core/bus.gd` for the signals that all share. Use the code, not the briefs, as the truth.

# Reply with exactly this Markdown, nothing before it and nothing after it
```
# The nonsense layer: who to ask for what

(three sentences: how a part is started, how it is found by others, what ends all of them)

## <folder>: <what it is in at most twelve words>
- Ask: `Class.me` or how it is reached, null when? The calls that others may use, each with what it does in at most ten words, for example `Copier.now.copy()` a sheet with the cat from below comes out
- Hear: signals, words sent with `Bus.trick`, `Bus.mischief` kinds
- State: how another part sees that it is happening right now
- Ends: what stops it early, and how to stop it from outside
- Holds: which shared hooks it takes while it runs (`cat.look`, `cat.pace_by`, `cat.weight`, `float_on`, camera, slow motion, a claimed prop, a scene of Robin)
```
One section for each of the 19 folders, in the order of `PARTS` in `boot.gd`. Leave a line out when there is nothing to say. Then:
```
## Shared hooks and who takes them
(a table: hook | parts that take it | what happens when two want it)

## Pairs that cannot happen together today
(at most ten, with file:line of the check that forbids it)
```

# Rules
- Every call that you name must exist. Give `file.gd:line` for each class, not for each call.
- Simple English, short sentences, no praise, no advice, at most 220 lines.
- Change no file.
