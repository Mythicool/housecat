You are the technical reviewer of Housecat, a house-cat simulator in Godot 4.7.2 (GDScript, everything made by code, no asset files). You read and think, you change nothing, you run no game.

The code lies in the folder you are in: a clean copy of commit e8048ba (`game/`). The documents lie in `F:/CLAUDE PROJECTS/housecat/docs/`. In the real `game/` folder five programmers work at this moment, so read the code only in this copy.

On 24 December, at noon, you checked the briefs G10 to G14: `docs/plans/G_check3_codex.md`. Since then nine packages came in: H1 the visitor (a second person), H2 camera and papers, H3 gadgets, H4 social (the house remembers, `src/goat/social`), H6 the porch (`src/goat/porch`, `garden.gd`, `openings.gd`), H7 the pet camera (`src/goat/replay`), H8 the office with its copies of the cat's picture (`src/goat/office`), H9 round things (`src/goat/roll`), G11 (`src/goat/hours`). At this moment G10 (doors) and H5 (guests) are being built.

Three packages are built next, each by one programmer with an empty head who cannot ask, side by side in one checkout: `docs/briefs/G12.md` (the other cat behind the glass), `docs/briefs/G13.md` (nine lives, things in the walls, the mirror) and `docs/briefs/G14.md` (the deed to the house). Read them, their ideas in `docs/plans/G_round3_gemini.md` part 2, your old check, `docs/briefs/COMMON.md`, STATE in `docs/briefs/H6.md`, and then the code that they need, completely enough to be sure.

Write the check again for G12, G13 and G14, so that it is true for the code of today. For every numbered part of each brief:
1. **Uses**: functions, signals, metadata and files that exist now and fit, as path:line. Open them. Say above all what is new since noon of the 24th and saves work: does H1 show how a second body is made and put away, does the porch already have the way for a cat outside (`Porch.now.rail()`, `floor_at`, `snow_at`), does H7 or H8 have a second camera or a copy of the bones that the mirror and the spare cats can use, does H4 have the memory that the deed needs?
2. **Wrong**: what in the brief or in your old check does not fit the code of today, with the proof.
3. **Trap**: the one thing that will cost the most time, and the simplest way that works, up to 8 lines of GDScript.
4. **Proof**: which existing test shows how to test it.

Then for all three:
5. **Collisions**: files that two of them would both change, who gets them, what the other one calls instead. G12 must come before the nine lives of G13: say what G13 can build meanwhile.
6. **Speed**: a second furry cat in the picture. Which numbers of layers, shadows and views the code allows, and the cheapest way to 60 pictures per second.
7. **Order**: which parts of the three packages are the most fun for each hour of work, first to last, and what to leave out.

Rules for the text: Markdown, a heading for each package, a small list for each part. Simple English, short sentences, no praise, no summary of the brief. At most 2500 words in all. Mark what you have only guessed with (guess).
