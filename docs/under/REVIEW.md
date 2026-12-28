# The Under: faults found by reading the code, 27 December 2026

Three reviewers read the finished version of 26 December (`build/final26/ship/game`, commit 37480dc): line numbers are from there. A fourth tried to disprove each finding, its verdict stands below it.
Repairs may only touch files of The Under. Whoever repairs one writes `DONE <commit or date>` behind its title.

## exit1 · After a visit to the hall with all parts the program can crash while it shuts down. · DONE 28 December

`src/under/shell_contact.gd:25` · found 27 December · cause proven, repaired

- **Steps**: `TAG=x bash tools/gd.sh 300 --audio-driver Dummy --resolution 960x540 -- --auto=t_under_safe --mods=core,gen,house,props,cat,human,sim,ui,goat --ui --mind --only=mouth --plain=1` (2 minutes, with `BLIND=1` too). It goes down, comes home and ends 10 pictures later.
- **Happened**: the test was green, then `Segmentation fault`, exit 139 here and -1073741819 on the HP.
- **Cause**: at the first visit `Contact.lay()` starts a job on another core that draws the shade at the feet of all things. It takes about a second. `lay()` only waited with `await`, so nobody collected the job when the game ended in this second. The pool of the engine keeps such a job, and the job keeps its script, until after the script language itself is gone. Freeing the script then enters a lock that does not exist any more. The names of the addresses that `CRASH=1` printed, from outside to inside: `Main::cleanup`, `~WorkerThreadPool`, `WorkerThreadPool::finish` ("Task waiting was never re-claimed"), the destructor of `GDScript`, `GDScript::cancel_pending_functions`, the lock of `GDScriptLanguage`. A run that waited 362 ms longer, until the shade was drawn, ended with exit 0.
- **Repair**: every job of The Under goes through `Under.aside()`. It keeps a list, several jobs may run at once, and `_exit_tree` collects all of them. `feet.gd` draws the shade that way, and right after the build instead of at the first visit. The heap of lost things had its own list and could have waited for ever at the end, because its job asks the card for points: it uses `aside()` too.
- **Proof**: the line above without the repair: exit 139. With it: five clean ends in a row, exit 0. `t_under_regression --ui --mind`: exit 0. New check `t_under_safe --only=leaving`: it leaves right after the build, while the job still runs, and has to end with exit 0.

## exit2 · Whoever closed the window while the shaders of the place were read left a program that never ended. · DONE 28 December

`src/under/reader.gd` · found 28 December, made on the same morning by the repair of the stops · cause proven, repaired

- **Steps**: `bash tools/under/ends.sh check first reading`. The export showed it first: its check of all scripts never ended, so no new program could be built.
- **Happened**: the window was gone and the program stayed in memory, exit 124 when the time was up. At the start of the program this lasted for about the first ten seconds.
- **Cause**: the job on another core called `load()` for each shader. When a file includes others, `load()` outside the main core puts a call into the list of the main core and waits until it was made (`ResourceLoader::_load_complete_inner` in the engine). At the end of the program the main core waited for the job, so each waited for the other.
- **Repair**: the engine's own readers read the files (`ResourceLoader.load_threaded_request`), and the job begins when all are in memory. The scripts of the parts, of the shell and of the spire are read the same way: `await under.read(path)`. When the program ends, the job stops after the shader that it has in its hands. The textures of the place are collected even when the program ends before the module `gen` has begun.
- **Proof**: `tools/under/ends.sh` closes the program at six moments. Six times exit 0. With the code before, `check` and `reading` end with exit 124.

## export1 · `tools/under/export.sh` could build no program from 27 December on. · DONE 28 December

`src/under/start.gd` · found 28 December · place proven by trying, the reason inside the engine is not known · repaired

- **Steps**: `bash tools/under/export.sh`. `exit2` stopped it at the check of the scripts. Behind that lay a second fault: the program was built, but the log had `ERROR: 292 resources still in use at exit`, and the script takes no program with an error in its log.
- **Cause**: Godot loads each scene while it exports. Since 27 December the functions of `start.gd` used static variables of `start.gd` itself, for the door that keeps a second copy away. One such function was enough to keep 289 files in memory. With all of them emptied, or with the start of 26 December, there was no error.
- **Repair**: the door has a file of its own, `src/under/one_copy.gd`.
- **Proof**: a fresh export with all three start scenes ends with exit 0 and without an error. `t_under_safe --only=door` is green.

## exit3 · Whoever closes the window while the kitchen, the hall or the office is being built leaves a program that never ends. · OPEN, a fault of the old game

`src/house/rooms/kitchen.gd:28`, `src/house/rooms/hall.gd:28`, `src/house/rooms/office.gd:27` · found 28 December · cause proven in the kitchen, the other two have the same lines · not repaired, because these files do not belong to The Under

- **Steps**: `BLIND=1 KEEP=1 TAG=x bash tools/gd.sh 24 --audio-driver Dummy --quit-after 60 -- --auto=t_boot --mods=core,gen,house,props,cat`. This is the game without The Under.
- **Happens**: exit 124. A list of all jobs showed one that nobody had collected: the group job "kitchen".
- **Cause**: as in `exit1`. The room starts its job and waits with `await` for the next picture. The game ends in between, and nobody collects the job.
- **Repair, not tested**: keep the number of the job in a static variable, and collect it with `WorkerThreadPool.wait_for_group_task_completion()` in a new `_exit_tree()` of `House`.

## life1 · Closing the program soon after the title appears can freeze it for good, because the main thread and the builder of the hall wait for each other. · DONE 27 December

`src/under/under.gd:89` · loses progress or breaks the game · confirmed, replayed

- **Steps**: Start the program. Two seconds after the title appears the hall is built in the background, in every room and also on the title page (way_in.gd:17 and 114-120). Choose "Leave the game" or close the window in the next seconds, for example because it was the wrong Housecat.exe. It happens while the job runs that scatters 110 small lost things in the dust (shell_floor.gd:110 and 119-130). I estimate one to two seconds for this job. It takes longer when pictures come slowly, as on the first start.
- **Happens**: ui.gd:212-214 ends the game and the tree is taken apart. Under._exit_tree then sleeps in WorkerThreadPool.wait_for_task_completion(_job) (under.gd:88-89). The job calls Giant.into, which reads each mesh back with surface_get_arrays (giant.gd:153, also used by overlook.gd:208). In Godot 4.7.2 a worker thread sends this request to the main thread and waits for the answer (mesh_get_surface uses push_and_ret). The main thread sleeps and never answers. The full-screen picture stays, and only the Task Manager ends the program. The life was saved before. The old game had the same freeze: commit e6002e0 repaired it in prop_shards.gd:59-69. I proved this by reading the code and the engine source. I did not run it.
- **Should**: The program ends within about a second at any moment.
- **Repair**: As proposed, tested. under.gd:89: if _job >= 0: while not WorkerThreadPool.is_task_completed(_job): RenderingServer.force_sync(); OS.delay_msec(1). After the loop: WorkerThreadPool.wait_for_task_completion(_job). This is the pattern of prop_shards.gd:66-69. Test for t_under_ways: call build(), wait until _job >= 0 while the shell has no child LostInTheDust yet, call get_tree().quit(). The run has to end by itself.
- **Proof**: REPLAY on the HP: get_tree().quit() while the job of the part 'shell' was running (job not completed). The frozen version never ended, the time limit killed it 40 s later. The same run with the repaired line ended within a second, exit 0. PATH: under.gd:88-89 sleeps in wait_for_task_completion (engine worker_thread_pool.cpp:455). The job (shell_floor.gd:110 and 119-130, also overlook.gd:208) calls surface_get_arrays in giant.gd:153. A worker hands this request to the main thread and waits for the answer (server_wrap_mt_common.h:228-240). The life was saved before, but the picture stays until the Task Manager ends the program. It can only happen while one of these two jobs runs, during the build after each start.

## life3 · The pictures and pet-camera films of the old life are not taken over, and the copied life forgets them at its first save. · DONE 27 December

`src/under/start.gd:29` · loses progress or breaks the game · confirmed, replayed

- **Steps**: Play the normal Housecat until the notes (Tab) have the tab "Pictures", or until the pet cameras have films. Start Housecat The Under for the first time and choose "Go on as ...". On this computer the folder Housecat holds two film pictures, and Housecat The Under has no life yet. So the first real start can meet it.
- **Happens**: inherit_life copies only life.json (start.gd:26-31) and settings.cfg (32-35). The life knows only file names. The pictures lie in user://album/ (album.gd:45) and user://replay/ (pet_cams.gd:177). In the new folder they are missing. Album.unpack drops each entry (album.gd:182), and PetCams.unpack drops each film (pet_cams.gd:557-558). Sim.wake_up saves at once (sim.gd:103) and writes the empty lists. The tab is gone (pages.gd:219), and copying the files by hand later does not help.
- **Should**: The copied life shows the same pictures and films as before.
- **Repair**: As proposed, tested. Before the rename in start.gd:31, for "album" and "replay": skip it when DirAccess.dir_exists_absolute(old folder) is false, because get_files_at prints an engine error for a missing folder. Else make_dir_recursive_absolute in the target and copy each file with DirAccess.copy_absolute. A failed picture must not stop the import. Add a picture to _migration in tests/t_under_tour.gd:51.
- **Proof**: REPLAY of Start.inherit_life on the HP with folders of my own. The old folder has life.json, album/p1.jpg and replay/film_1.jpg. The result is true, and the new folder has only life.json. The forgetting follows from the code: Album.unpack drops a picture without a file (album.gd:182), PetCams.unpack does the same (pet_cams.gd:557-558), and wake_up() saves at once (sim.gd:103). The files in the old folder stay whole.

## life2 · Whoever leaves the game through the pause page in the hall loses the keepsake in the mouth. · DONE 27 December

`src/under/under.gd:111` · loses progress or breaks the game · confirmed, replayed

- **Steps**: Take a keepsake in the hall with F, for example the gold ring. Press Esc and choose "Leave the game" ("Save this life and quit."). The game runs in full screen, so this is the usual way to quit. Closing the window from the taskbar does the same, because the loss of focus pauses the game first (ui.gd:219).
- **Happens**: Spells sends "quit" only while the state is playing (spells.gd:15-23). In the pause Under.leave(&"quit") never runs (under.gd:21 and 79), so the signal left does not come. lost.gd:135-137 does not write "home". Sim.leave then saves a life without the keepsake (ui.gd:204-209, sim.gd:114-130). At the next start it lies in the hall again (lost.gd:100-105). With Alt+F4 while playing it is kept, so the result depends on the way of quitting. The same gap exists after a crash that follows an autosave. It also exists when the window is closed while the cat slides out of the sofa (under.gd:293-297 returns without left).
- **Should**: A keepsake in the mouth comes home with every way of quitting, as it does with Alt+F4 while playing.
- **Repair**: As proposed, tested. pack(): var d := _kept.duplicate(true); var p := World.cat.holding as Prop if World.cat and is_instance_valid(World.cat.holding) else null; if p and p.has_meta(&"lost"): (d.get_or_add("lost", {}) as Dictionary).get_or_add(String(p.get_meta(&"lost")), "home"); return d. Result: the ring is saved as home from the pause, and the live state is not touched. It also covers an autosave before a crash and closing during the slide out of the sofa.
- **Proof**: REPLAY on the HP with a throwaway life. The gold ring is in the mouth in the hall, World.ui.pause(), then sim.leave() as the button 'Leave the game' does: the saved more.under.lost has no ring. The same ring and a close request while playing: "ring": "home". PATH: spells.gd sends quit only while playing, so Under.leave and the signal left never come (under.gd:79, lost.gd:135-137), and pack() (under.gd:111) knows nothing of the mouth. The ring lies in the hall again at the next start, so the way home is lost, not the thing.

## life4 · Started from source, as the README describes, The Under plays in the life of the normal game, and the normal game then deletes its progress. · DONE 27 December

`src/under/start.gd:10` · loses progress or breaks the game · confirmed, replayed

- **Steps**: Start game/under.tscn with Godot (README, "Running from source") and bring keepsakes home. Then start the normal Housecat.exe and play. Start the place from source again.
- **Happens**: The project in game/ is called "Housecat", so user://life.json is the life of the normal game. start.gd:10 does nothing in a source run, and Save.file changes only in tests (sim.gd:52). The normal game writes only the parts it knows (sim.gd:140-143), so more.under is gone after its first save. "A new life" from source also replaces the normal life and deletes its pictures (album.gd:184-187, pet_cams.gd:561-565). tools/under/export.sh:4-5 names this danger and avoids it only for the built program.
- **Should**: A source run keeps its life and its pictures in a folder of its own, like the built program.
- **Repair**: The proposed way works: on the HP set_setting("application/config/name", ...) changed OS.get_user_data_dir() and user:// at once. In start.gd:9-16 call World.read_args() always. If it is no test and the folder has another name: set the name to "Housecat The Under", make the folder with DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir()), then import and Cfg._ready() as now. Price: a cache of its own, so the first start from source is slow. Smallest step: one warning sentence in docs/under/README.md.
- **Proof**: REPLAY on the HP. A life with more.under = {lost: {ring: found, key: home}} lies in the file. The game without The Under goes on with it. After its first save the 21 other parts are there and 'under' is gone. After the second save it is gone from life_before.json too. PATH: sim.gd:140-143 writes only registered keepers, only under.gd:80 registers 'under', and start.gd:10 does nothing in a run from source. game/project.godot:4 is called "Housecat". docs/under/README.md:27-31 describes this start without a warning. It only meets somebody who starts game/under.tscn from source, the built program has its own folder.

## home1 · Going down through the sofa while the night visitor works costs the page of the diary: that day is never told and never counted. · DONE 27 December

`src/under/away.gd:20` · loses progress or breaks the game · confirmed, replayed

- **Steps**: Night of the visitor (third night of a life, every tenth night after it, and each real 24 to 26 December). It is later than half past ten and he works in the living room. The cat crawls below the sofa and into the crack, and comes home later.
- **Happens**: away.gd:20 sends spells_end("under"). visitor_night.gd:1385 calls go_away("under"): he is gone, the presents lie there, and his night counts as done. But visitor_night.gd:1376 writes the diary only for late, others, morning and sleep. The usual page at half past ten was put off, because keeps_diary() was true (sim.gd:204, visitor_night.gd:1401). The fallback in visitor_night.gd:161-163 is not reached, because due() is false for a night that is done (lines 151 and 159). So Sim._evening() (sim.gd:229-239) never runs for this day. The player does not see the page with the line about the man in the fireplace, stats.days misses one day, and mischief.new_day() is not called, so the points of two days land on the next page.
- **Should**: The diary of that evening opens, at the latest after the return, as it does when he leaves by himself.
- **Repair**: NOT as proposed: that repair makes a black screen. The undo runs in _away.back(), while the eyes are shut and the cat is still on its way (under.gd:306-307). I ran it: hud.gd:756-759 opens the page at once, state paused, menu open, lids 1.0, travelling true. Do it after the trip instead, in under.gd:323 _wake_up(), before _away.go(): var v := VisitorNight.now; if v and v.is_on(): left.connect(func(_how: StringName) -> void: if is_instance_valid(v) and v.night >= 0: v._write_diary(), CONNECT_ONE_SHOT). I tested this listener (hung in from away.gd go()): the page opens 17 pictures after the return, lids 0, trip over, day 3 told, stats.days 1. The signal 'left' also comes when the game is closed while playing.
- **Proof**: REPLAY on the HP, night 3, 22:32, the visitor is at 'work'. The cat goes down with enter('sofa') and home with the bellows. He is gone, sim._told_day stays 0 and no page opens. On day 4 at 8:00 there is still no page, stats.days is 0, and the points of the evening run on into the new day (533). CONTROL: when he leaves by himself ('late', night 13) the page opens and day 13 is told. PATH: away.gd:20 sends spells_end('under'), visitor_night.gd:1385 calls go_away('under'), and line 1376 writes the diary only for late, others, morning and sleep. Bedtime was skipped by keeps_diary() (sim.gd:204). The fallback in lines 161-163 is not reached, because due() is false for a night that is done (line 151). If the cat goes down before 22:30, the page still comes.

## life5 · Two running copies of The Under overwrite each other: closing the older one replaces the newer life. · DONE 27 December

`src/under/start.gd:9` · loses progress or breaks the game · confirmed by reading

- **Steps**: Leave the game open in the background. It pauses when it loses the focus. Start it a second time, go on, play for an hour and quit. Then close the first copy.
- **Happens**: Each copy holds its whole life in memory, and start.gd does not look for another copy. Sim.leave of the first copy writes its old state over life.json (sim.gd:114-130, save.gd:22-51). The newer life remains only as life_before.json, and the next start saves at once and removes it (sim.gd:103, save.gd:48-51). Then the hour is lost. The normal game has the same trait. A copy that still shows the title writes nothing.
- **Should**: The second start says that the game already runs, and ends.
- **Repair**: The idea works: a second listen() on the same port of 127.0.0.1 failed on the HP with error 22. As written it is dangerous. TCPServer.listen() gives this error for every failed bind (engine socket_server.cpp:47-51), also for a port that Windows has reserved or another program uses, and then the game could never start. So in start.gd, not in tests: when listen() fails, try StreamPeerTCP.connect_to_host("127.0.0.1", PORT) for about 300 ms. Only when it connects: OS.alert and quit before super(). Otherwise go on without the guard.
- **Proof**: I did not start two programs, but I ran their order of writes with Save.write on the HP. Copy 2 saves day 9, then copy 1 closes with day 3: Save.read() gives day 3, and day 9 is only in life_before.json. The save of the next start puts day 3 there too, and day 9 is gone. PATH: sim.gd:114-130 writes the state from memory without looking at the file, save.gd:22-51 keeps one older copy, sim.gd:103 saves at each start. start.gd does not look for a second copy. Rare, and the normal game has the same trait.

## life7 · On the first start the copied volume settings are shown but not heard. · DONE 27 December

`src/under/start.gd:16` · clearly visible or audible · confirmed, replayed

- **Steps**: Turn the music or the master volume down or off in Housecat. Start The Under for the first time.
- **Happens**: Sfx is an autoload. It has set the volumes before the copy, from the defaults (sfx.gd:75, space.gd:178-179). Cfg._ready() in start.gd:16 reads the copied file but sends no signal (cfg.gd:19-25). The volumes are taken again only after Cfg.changed with "audio/" (sfx.gd:76-77). So the whole first session plays with master 0.9 and music 0.7, while the settings page shows the old values.
- **Should**: The copied volumes are heard from the start.
- **Repair**: As proposed, tested. After start.gd:16: Cfg.changed.emit("audio/master"). One signal sets all volumes.
- **Proof**: REPLAY on the HP with a window. The settings get new values without a signal, as Cfg._ready() does it: they show master 0.2 and music 0.0, but the buses stay at -1.5 and -5.0 dB. After Cfg.changed.emit("audio/master") they are at -22.4 and -80 dB. PATH: Sfx is an autoload and sets the volumes before the import (sfx.gd:75), then only after Cfg.changed with "audio/" (sfx.gd:76-77). Cfg._ready() sends nothing (cfg.gd:19-25). It lasts for the first session, or until a volume is moved.

## home2 · A wish that comes true in the hall is never told, and at home the note still asks for it. · DONE 28 December

`src/under/away.gd:208` · clearly visible or audible · confirmed, replayed

- **Steps**: The note shows for example "Be a problem worth 60 points" or "Show a mug the floor". The cat goes down, does it in the hall (a mug from the porcelain cliffs, a run of tricks), and goes home with the bellows.
- **Happens**: wishes.gd:108-112 marks the wish as done and sends Bus.wish_done. sim.gd:242-255 counts it. The only message for the player is hud.gd:381-410 (tick, red line, the sound ui_wish, "A big plan is done"). away.gd:208 has disconnected exactly this listener, and nothing makes up for it on the way back. After the return away.gd:209 gives _note_time its old value. So hud.gd:416 keeps the old note for up to 45 seconds: it still asks for the wish that is done, without a tick. Then it changes to the next wish without a word.
- **Should**: At home the player sees and hears that the wish came true, and the note shows an open wish.
- **Repair**: As proposed, tested. In _screen() before away.gd:208: connect a collector to Bus.wish_done and append an undo that disconnects it, calls hud._news.append(["A wish came true", words]) for each wish, and sets hud._note_time = 100.0 when there was one. It must be appended before _suspend, so that it runs last. Result: the news come one after the other right after the return, and the note shows an open wish at once.
- **Proof**: REPLAY on the HP, second trip of a life. The note shows 'Be a problem worth 60 points', and a run of tricks in the hall fulfils it (done = true). After the bellows the note still asks for it, no news waits, and it changes without a word after 37.6 s. Sim counts the wish (stats.wishes 1). CORRECTION: after the first flight of a life the old note goes after about 7 s, because that launch also moves the plan 'Be thrown by four different things' (hud.gd:101, 416). The message is missing in both cases. PATH: wishes.gd:108-112, sim.gd:242-255, away.gd:208-209, hud.gd:381-410 and 416.
- **Done**: `_wishes()` in `away.gd` keeps the words and hands them to the notes at home. Checked by `t_under_return --only=wish`, which is red without the repair.

## home3 · The house remembers a mug or a vase that fell in the hall: next morning a strange mended mug stands on the coffee table, or a vase wears a scarf for nothing. · DONE 28 December

`src/under/away.gd:163` · clearly visible or audible · confirmed, replayed

- **Steps**: In the hall push one of the three mugs or one of the five vases (cliffs/pieces.gd:19-27) from its shelf. Go home and play until the next morning.
- **Happens**: _modules() only stops the processing of the modules (_stop, line 163). Their connections to Bus stay. props.gd:176 sends Bus.prop_fell with by_cat, and house_memory.gd:63-68 writes today["mug"] or today["vase"], because _mine() (line 72) does not ask for the place. In the morning house_memory.gd:108-119 and 155-170 look for this mug, do not find it (the things of the hall are not in Props.all then), and make a new red, blue or cream mug with putty on the coffee table. For a vase the best vase of the house gets a scarf (171-186). If Robin's own mug had fallen on the same day, the entry is overwritten and that one is not mended. The memory is saved too. Same cause, but rarer: during the four minutes of the household staff Robin thanks for things that broke in the hall (house_staff.gd:190-193), and a film of the pet camera that is younger than 25 seconds gets the words of a run from the hall (pet_cams.gd:458-463).
- **Should**: Robin knows nothing of the hall (away.gd:97). What falls there leaves no trace in the house.
- **Repair**: As proposed, tested. After away.gd:165: if HouseMemory.me: _suspend(HouseMemory.me, [Bus.prop_fell]); if HouseStaff.now: _suspend(HouseStaff.now, [Bus.prop_broke]); if PetCams.me: _suspend(PetCams.me, [Bus.run_banked]). After a mug broke in the hall the memory stays {}. The undo of _suspend connects everything again.
- **Proof**: REPLAY on the HP. The red mug of the cliffs falls and breaks in the hall: HouseMemory.me.today = {mug: {color b33826, title mug}}, and it is still there at home. Next morning at 6:33 a new mug in this colour with Putty stands on the coffee table at (-1.24, 0.42, 1.2). PATH: house_memory.gd:63-72 does not ask for the place, away.gd:158-165 only stops the processing and leaves the connections. The same gap exists by the code for the staff (house_staff.gd:190-193) and the words of a film (pet_cams.gd:458-463). I did not replay these two.
- **Done**: all three modules rest, as proposed. Checked by `t_under_return --only=mug`, red without the repair.

## stalls3 · While the hall is built beside the game, the living room stops many times for 50 to 120 ms, and for up to 760 ms when the shaders are new. · DONE 28 December

`src/under/under.gd:170` · clearly visible or audible · confirmed, replayed

- **Steps**: Start the program and walk around in the house. The build begins 2 seconds after play starts (way_in.gd:114-120) and lasts about 20 seconds.
- **Happens**: breath() can rest only between two pieces, and some pieces are far longer than the 5 ms of docs/under/CONTRACTS.md:34. Longest pieces in repeat.log / steady.log: shell 91 / 99 ms, lost 117 / 135, sneeze 75 / 113, bunnies 51 / 71, spire 47 / 31, cliffs 47 / 78, storm 42 / 75, air 24 / 42. shots/gd_r1_smooth.log counts 34 stops above 45 ms during the build. The longest was 761 ms, in the dunes, whose shaders had just been changed.
CAUSES IN THE CODE. Shaders are read and translated on the main core: sneeze/drift.gd:54 and :72 (both in one piece), bunnies/looks.gd:38, air.gd:91, air_motes.gd:42, shell_floor.gd:60, shell_walls.gd:44, overlook.gd:166 and :257, cliffs/case.gd:276, cliffs/marble.gd:72, spire/pile.gd:81 and :87, storm/bits.gd:52, storm/column.gd:21 and :37, storm/keys.gd:84, storm/nozzle.gd:36. The aged copies of the house shaders are translated there too (close.gd:70-71).
bunnies/slipper.gd:16 makes an exact body: giant.gd:188 reads the mesh back from the card and sorts all triangles. The herd of 14 follows without a breath. parts/lost.gd:89-93 makes the places, a light and a form in one piece. The records and the dunes already use another core for reading (vinyl/looks.gd:331-338, dunes/wool.gd:92-99).
- **Should**: No piece on the main core is longer than about 5 ms, and shaders are read on another core.
- **Repair**: Right, but not complete. I ran the main part: Close.need_cracks() and every .gdshader through aside() with get_rid() before under.gd:170, and the same for Close.aged(shader) in Giant.prepare. Longest pieces on the HP before and after: above 409 to 24, vinyl 102 to 4, sneeze 79 to 0.4, lost 75 to 15, storm 72 to 5, air 21 to 1 ms (stalls4 and stalls7 were repaired in the same copy). Still long: shell 43, spire 63, cliffs 54, dunes 51, bunnies 60 ms. That is about one whole picture of the slow card there, which fits meshes that are read back (giant.gd:188). I did not test the extra breaths. Print get_stack() in _account() to find the next ones. The lead has to measure on this PC with t_under_ways --only=smooth, QUIET=1.
- **Proof**: Measured by the builder on this PC (shots/gd_du_smooth.log). While the hall is built beside the living room the longest picture takes 115 ms, and 1 of 100 is over 79 ms. After the build the longest is 19 ms. Longest pieces there: sneeze 107, shell 87, bunnies 67, spire 39, air 35 ms. The rule in docs/under/CONTRACTS.md is 5 ms. My run on the HP with a window shows long pieces too: above 409, vinyl 102, sneeze 79, lost 75, storm 72, shell 70, bunnies 59 ms. PATH: breath() (under.gd:207-213) cannot cut a piece, and a shader is translated on the core that first asks for it (engine shader.cpp:56-62). stalls4 and stalls7 are other causes of the same symptom.
- **Done**: `reader.gd` reads all shaders of the hall, also the aged ones of the house, on another core while the program loads. Points are kept instead of read back, and exact bodies and new skins are made on other cores (`Giant.prepare`, `Giant.age`). The longest stop stood in no list of pieces: `load()` of `shell.gd` with all that it needs took 0.45 s on the main core. It goes through `aside()` now (`_read_extra`).
- **Measured** on this PC with `QUIET=1`, 1920 x 1080, `res://under.tscn`, `t_under_ways --only=smooth`, before and now: longest picture 433 to 916 and 44 ms, 99 of 100 pictures below 74 to 136 and 35 ms, pictures above 40 ms 36 and 2, and the hall is ready after 15 to 21 and 13 s. The longest pieces of script are still 20 to 31 ms: a lost thing or a piece of porcelain that the house has never drawn before. `t_under_regression` tells when a shader is missing in the list of `reader.gd`.

## life6 · The robot vacuum swallows the gold ring and the last puzzle piece when they lie on the floor at home. · DONE 28 December

`src/under/lost/relics.gd:69` · clearly visible or audible · confirmed, replayed

- **Steps**: Bring the ring or the puzzle piece up and drop it on a bare floor. Or load a life in which it still waits at the edge of the rug. Wait until eleven o'clock, or step on the button of the robot.
- **Happens**: Both are ordinary loose things of the kinds coin and button (relics.gd:6 and 69). Both kinds are in RobotVac.SNACKS (robot_vac.gd:27), and _eat removes and frees them (robot_vac.gd:1138-1144). The robot cleans the living room every day for 24 seconds. Its goal there is about one metre from the waiting places (robot_vac.gd:29 and 134, lost.gd:63). The state stays "home", so lost.gd:101 does not put the thing back into the hall either. It exists nowhere until the program starts again, and nothing tells the player.
- **Should**: A keepsake cannot disappear.
- **Repair**: As proposed, tested. In Relics.make after line 70: if p.kind in [&"coin", &"button"]: p.kind = &"keepsake". The robot drove over a puzzle piece with this kind and only pushed it aside. Robin still accepts the ring, its state becomes 'found'.
- **Proof**: REPLAY on the HP. The gold ring is carried home and dropped on the floor at (-3.31, 0, 1.59), then the robot starts its round. After 76 s the ring does not exist any more, the state still says 'home', and on the next visit it is not in the hall either. In addition lost.gd:128 then reports a script error in the hall (a freed thing in a typed variable), so the glints of the things after it are not updated. PATH: relics.gd:69 (kinds coin and button), robot_vac.gd:27 and 1138-1144, lost.gd:101. The next start of the program brings it back (lost.gd _restore).
- **Done**: as proposed. Checked by `t_under_return --only=vacuum`: the robot eats a coin beside the ring and leaves the ring.

## stalls2 · Every material is prepared for a picture without edge smoothing, but the game draws with 2x smoothing, so it is finished only at its first sight and the picture waits. · DONE 27 December, speed not measured yet

`src/under/start.gd:17` · clearly visible or audible · confirmed, replayed

- **Steps**: First start of the program, or first start after a new graphics driver. Walk to anything that was not in the picture yet: crown, records, dunes, steam, storm, the eye above.
- **Happens**: When a thing enters the scene, even hidden, the engine makes its graphics program in advance. It does that for only one level of edge smoothing, the project setting rendering/anti_aliasing/quality/msaa_3d (engine, render_forward_clustered.cpp, _update_global_pipeline_data_requirements_from_project). project.godot has no such line, so it prepares for 'off'. src/house/quality.gd:22 sets the window to 2x at the start (called in src/house/light.gd:148). So the prepared programs never fit. At the first sight the main core makes the right one and waits for it (render_forward_clustered.cpp:522). build/joint26/results/gd_joined2.log:71 shows it: two programs prepared and two made while drawing in the same sample.
The old game hides this. Its boot steps draw their effects once before the camera behind the loading picture (charms.gd:67-84, ghosts.gd:103-119, hours.gd:44). The Under has no such step. Its hidden event things (steam puff, storm dust, keys, nozzle, eye, fingers, tear) are in the scene during the build. They would be ready if the level were right.
SIZE. shots/gd_under_all_cost.log hides one picture of about 150 ms in the first look at the crown. shots/gd_du_smooth.log has 322 ms among the first pictures in the hall. With programs already stored on the disk it is much shorter.
- **Should**: The engine prepares for the same smoothing as the window, so a first sight costs nothing.
- **Repair**: As proposed, tested. In start.gd before line 18, after the settings are read: var level: Dictionary = Quality.LEVELS[clampi(int(Cfg.v("video/quality")), 0, 3)]; var part: float = Cfg.v("video/render_scale"); if part <= 0.0: part = level.scale; ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_2X if part < 0.99 else int(level.msaa)). The engine reads the setting anew in each picture, so setting it at run time is enough. The lead measures the picture times on this PC.
- **Proof**: REPLAY on the HP with a window: the project setting msaa_3d is 0, the window draws with 2x. Programs made while drawing (Performance.PIPELINE_COMPILATIONS_DRAW): 109 before the build, 2 during it, 83 on the way in through the sofa, 1 at the first sneeze, 1 at the first dust from above. The same run with the repair: 0 at every one of these places. PATH: render_forward_clustered.cpp:4144-4151 (one level, from the project setting) and 498-532 (the picture waits), quality.gd:10 and 22, no msaa line in project.godot. CORRECTION: after a real arrival the looks at crown, records, dunes, cliffs and east made no more programs, because the first lens already sees the hall. What remains is the way in and each thing that appears later. It is worst at the first start and after a new graphics driver.

## stalls5 · A thing that was lost in this session is drawn only in the moment in which it falls from the sky, so the picture stops at every drop. · DONE 28 December

`src/under/lost/heap.gd:207` · clearly visible or audible · confirmed, replayed

- **Steps**: Lose a mug, a china figure or a book in the house, then go through the sofa in the same session. Watch the catch below the knothole. Or arrive with an old heap of up to 40 things.
- **Happens**: heap.build (104-106) prepares only what was already waiting when the hall was built. Everything lost later is new. _drop (207) calls Giant.loose, and giant.gd:225 look() does all of it in one tick on the main core. PropLooks.of draws the small form, _draw draws it again, _grown makes it large, and Close.of may translate a new aged shader. Mugs, figures and spoons also read their mesh back from the card and compare all points in 42 directions (src/props/prop_looks.gd:152-166). cliffs/pieces.gd:78 notes up to 50 ms for one china figure. I estimate 30 to 110 ms per drop, for up to five drops about five seconds apart.
The old heap has the same fault: tick (241) calls _stack_one once per tick, and most of these ticks come right after the eyes open. _options (52-59) always adds a colour, so the key mostly differs from the form that the house has drawn, and the form is drawn anew.
- **Should**: The forms are made while the eyes are shut.
- **Repair**: As proposed. At the end of wake(): for item: Dictionary in _more: var o := _options(item); Giant.look(StringName(item.kind), _times(item, o), o). Then: var t := Time.get_ticks_msec(); while _stack < _lost.size() and Time.get_ticks_msec() - t < 400: _stack_one(). It is the same key that _drop asks for, and wake() runs behind shut eyes. The code runs in my repaired copy, but I did not measure a drop after it. The dark can last up to about 0.6 s longer when much was lost.
- **Proof**: Script time of one heap._drop with a thing that had not been drawn before, on the HP without a window: vase 19.9, china figure 18.8, frame 8.7, mug 6.6, book 3.4 ms. One _stack_one: 3.1 ms. By the rule of the project (2 ms there = 5 ms here) that is up to about 50 ms here for a vase or a figure and 8 to 17 ms for a book or a mug, in one tick, plus the waits for the card. PATH: heap.gd:102-106 prepares only what already waited when the hall was built. tick() (240-246) hands later things to _drop (207), and giant.gd:225 look() then does everything at once. The lead measures the whole stop on this PC.
- **Done**: `heap.wake()` draws what will fall in this visit behind the shut eyes, for at most 0.3 s. The rest of the work, also a skin that gets old for the first time, happens on another core. The longest time from tick to tick while five things fell went from 277 to 20 ms. Checked by `t_under_lost --only=door`.

## stalls6 · The first time the fur gets dusty, 24,000 points of lint are built within one picture. · DONE 28 December

`src/under/sneeze/lint.gd:26` · clearly visible or audible · confirmed, replayed

- **Steps**: Roll in a drift, or dive into one, until the coat is about one third dusty. It happens once per program start, in the middle of play.
- **Happens**: face.gd:66 calls lint.show(b, coat) in each picture. When the coat passes 0.30 for the first time, lint.gd:26 calls _make (32-50). It builds 15 meshes with 36 balls of 5 layers each. That is 24,300 points with three script calls each and about 121,000 calls of add_index (53-80), all on the main core. Line 61 also asks a fresh ball for its points 15 times. Each time the engine reads three buffers back from the card and waits for it, 45 waits in all. I estimate 50 to 90 ms on this processor.
- **Should**: The lint is made while the eyes are shut, and only shown when the coat is dusty.
- **Repair**: As proposed, tested. At the end of wake() in src/under/parts/sneeze.gd: var b := Face._body(); if b: face.lint.show(b, 0.31); face.lint.show(b, 0.0). At 0.31 everything is built and nothing is visible. The later call with 0.5 shows it in 0.02 ms.
- **Proof**: REPLAY on the HP without a window: the first lint.show(body, 0.31) takes 22.3 ms of script, every later one 0.02 ms. By the rule of the project (2 ms there = 5 ms here) that is about 55 ms here, plus 45 reads from the card (lint.gd:61). PATH: face.gd:66 calls it in each picture. lint.gd:23-27 calls _make when the coat passes 0.30 for the first time: 15 meshes, 36 balls with 5 layers, 24,300 points. Once per program start, in the middle of play.
- **Done**: the lint is made on another core while the hall is built, and hangs hidden in the fur from then on. Showing it only makes it visible. Checked by `t_under_regression`. In the picture it looks the same as before.

## home4 · Robin gasps and applauds right after the return, for a run that the cat made in the hall. · DONE 28 December

`src/under/away.gd:113` · clearly visible or audible · confirmed, replayed

- **Steps**: Robin watches the cat run below the sofa, and the cat goes straight into the crack. In the hall it makes a run of 150 points or more (from 400 points on Robin claps, from 1000 on both arms go up). Then it goes home.
- **Happens**: Line 113 only sets senses.seen to false. senses.unseen_for keeps its value, because the mind stands still in the hall (mind_senses.gd:48). From the edge of the sofa to go() it is only about 1 to 1.5 seconds. The end of the run sends Bus.run_banked (run.gd:188). mind_slapstick.gd:185 lets it pass, because unseen_for is not above 2.5. Line 187 asks for the scene "stunt" for 3 seconds of the time of the mind (mind.gd:161-166), and this time does not go on in the hall. So the first ticks at home start the scene (mind.gd:169-178): a gasp, applause or a photo, and the love of Robin rises (mind_slapstick.gd:196).
- **Should**: Robin has seen nothing of the hall and does not react to it.
- **Repair**: As proposed, tested. After away.gd:113: _set_value(senses, &"unseen_for", 60.0). Result: nothing in mind._wants, no scene 'stunt', and the old value is back at home.
- **Proof**: REPLAY on the HP. Robin stands at (-0.5, 0, 0.2) and looks at the cat, which crawls below the sofa into the crack. In the last tick at home: seen false, unseen_for 1.08. After a run of 900 points in the hall mind._wants holds 'stunt' until 36.7, while the time of the mind stands still at 33.7. In the first tick after the bellows the scene 'stunt' begins. Robin says two lines, one of them laughing, and love rises from 0.537 to 0.579. When Robin had not seen the cat for 3.03 s, nothing happened. PATH: away.gd:113, mind_senses.gd:48, mind_slapstick.gd:183-187, mind.gd:161-178.
- **Done**: as proposed. Checked by `t_under_return --only=applause`, red without the repair.

## home5 · What runs out of broken jars is never cleared away: buttons hang in the air above the pan, and buttons, shells, soil and honey of earlier visits still lie in the hall. · DONE 28 December

`src/under/cliffs/pieces.gd:142` · clearly visible or audible · confirmed, replayed

- **Steps**: Push the jar of buttons from the lowest book above the south pan. It breaks in the pan, and the pan swings. Go home and come again: the jar stands there whole, and its old buttons are still there too. Push it again for a second heap. The same with the jars of shells and honey and with the plant pot.
- **Happens**: props.gd:190 and 201-207 pour the contents. spills.gd:23 and grains.gd:73-98 and 129-146 lay the heap at the height that the pan has at this moment, fixed in the world below World.props. Then the blow swings the pan by up to 0.75 m (scale.gd:21, 246-262, 209-221), and it comes to rest at another height, because _crooked is new after each throw. The buttons do not move with it: they hang above the pan or lie below its floor. Buttons, shells and soil have a life of 0 (grains.gd:12, 17, 18), so they never go. Honey needs 900 seconds. tidy() (142-147) only puts new pieces on the shelves. _sweep() (178-185) only takes shards. Nothing in src/under removes the group "mess", and Robin does not sweep there. So each jar and each visit adds a heap.
- **Should**: The hall starts clean on each visit, as the comment above tidy() says. What lies in a pan moves with it.
- **Repair**: As proposed, both parts tested. (1) At the end of tidy(): for group in [&"mess", &"shard"]: for n in get_tree().get_nodes_in_group(group): if n is Node3D and BOX.has_point(n.global_position): n.queue_free(). BOX is the one of under.gd:16, cliffs/pieces.gd needs its own copy. After it no heap is left and the jars stand there again. (2) On Bus.spilled, when the place lies within a pan: reparent the newest child of World.props that is in the group mess to that pan (scale.gd _pans[i]). Its distance to the pan then stays the same (0.234 m at the blow and at rest).
- **Proof**: REPLAY on the HP with the jar of buttons above the south pan. The heap is laid at the height that the pan has at that moment: 1.311 m in one run, 1.741 m in another. Afterwards the pan rests at 1.585 m. So the buttons hang 27 cm below its floor in the first run and 16 cm above it in the second. On the second visit the jar is whole again and the old heap still lies at the same place. PATH: spills.gd:18-27, grains.gd:88-96 (fixed places in the world), the life of buttons, shells and soil is 0 (grains.gd:12, 17, 18), and pieces.gd:142-147 and 178-185 never touch the group mess.
- **Done**: `things.gd` has `sweep()`, called when the cat goes home. `scale.gd` hangs what is spilled over a pan on that pan. Checked by `t_under_return --only=mess`: the pan moves 1.04 m and the buttons stay with it, before they were up to 0.75 m beside. After the visit nothing is left.

## stalls4 · The 110 small lost things on the floor are read back from the graphics card one after the other, and the picture waits at each of them. · DONE 28 December

`src/under/giant.gd:153` · small · confirmed, replayed

- **Steps**: Same time: the first seconds of the build (part 'shell'), while the player walks in the living room.
- **Happens**: shell_floor.gd:110 makes the mesh 'LostInTheDust' on another core. _scatter (119-130) calls Giant.into for 110 things: 34 buttons, 30 coins and 46 others. Each time giant.gd:153 asks the finished mesh for its points. The engine keeps no copy, so it fetches three buffers from the card (engine, mesh_storage.cpp:641-668). A request of another core is carried out by the main core (server_wrap_mt_common.h:228-240). Each fetch first waits until the card has finished all its pictures (rendering_device.cpp, buffer_get_data, then _flush_and_stall_for_all_frames).
That is at least 330 waits within a short time. Main core and card can no longer work side by side. The bites list does not show it, because aside() books this time as waiting. The builder measured on the HP without a window, where nothing is drawn, so he could not see it.
shots/gd_r1_smooth.log has eight stops of 46 to 123 ms in the part 'shell'. How many of them come from here is not measured.
- **Should**: Each of the ten forms is read at most once, or never.
- **Repair**: As proposed, tested in a whole build. In class Look (giant.gd:19): var arrays: Array = []. In into(), instead of line 153: if l.arrays.size() <= s: l.arrays.append(l.mesh.surface_get_arrays(s)), then var a: Array = l.arrays[s]. into() only reads these lists, so sharing them is safe. It also makes the dangerous moment of life1 shorter, but does not replace that repair.
- **Proof**: REPLAY on the HP with a window: Giant.into for the same button takes 69 to 75 ms each time, one whole picture of the card there. With the list kept it takes 0.1 to 0.2 ms. PATH: shell_floor.gd:97 and 119-130 (110 things, ten forms), giant.gd:153, mesh_storage.cpp:641-668 (several buffer_get_data), rendering_device.cpp:1288-1316 (waits for all pictures of the card), carried out by the main core. On this PC one picture of the card is about 5 to 9 ms. So I expect a lower picture rate for a second or two, not the stops of 46 to 123 ms, those fit stalls3 better. Not measured on this PC.
- **Done**: `Giant` keeps the points of which a mesh was made while the hall is built, and `into()`, `stand()` and the yarn, slipper and cushion of the hall work with these. Nothing is read back from the card any more. After the build the points are thrown away. On this PC the longest piece of the part 'shell' fell from 135 to 9 ms. Checked by `t_under_regression`.

## stalls1 · The engine stops the picture for about 80 to 160 ms each time it stores its grown collection of graphics programs on the disk. · DONE 27 December, speed not measured yet

`src/under/start.gd:17` · clearly visible or audible · confirmed, replayed

- **Steps**: Start the finished program and look at new things for the first time: the records, the east, the dunes. The stop can come seconds after the first look, also with a still camera. It returns with new sights until the collection stops growing.
- **Happens**: WHAT THE LOG SHOWS. _cost_views (tests/t_under_tour.gd:157-172) waits 20 pictures, saves a picture, and perf (tests/bench.gd:155) waits 20 more. Only then does it measure 4 seconds. So neither the camera jump nor the saving of the picture is inside 'longest'. The saved pictures lie 4.51 to 4.59 s apart, so the thrown-away pictures hid no long one in this run. The three stops came 0.35 to 4 s after the jump.
PATH. A new thing is first drawn with a general graphics program. Other cores then make a faster special program for it. After each new program the engine compares the size of its collection (engine 4.7.2, rendering_device.cpp:8617-8658). When it grew by 3 MB, a helper locks the graphics device, copies the whole collection and computes a checksum (rendering_device.cpp:8661-8680, rendering_device_driver_vulkan.cpp:5348-5365). The main core needs the same lock in every picture, for example in screen_prepare_for_drawing and uniform_set_create, so the picture stands still. The collection of this program grew from 50 MB at 16:36 to 106 MB at 16:48, which is about 16 such copies. Copying and checking 50 to 100 MB on this processor fits the size of the three stops (my estimate).
HONEST LIMITS. The path is certain, the link to exactly these three pictures is inferred. No log has a save and picture times side by side. retest.ps1 read 1,745 files during all six views and may have made the stops longer, but three of the six views had no stop. The house shows the same kind of stop before the hall is built (shots/gd_r1_smooth.log 'before': 52, 161, 91 ms). A player will feel it.
- **Should**: The collection is written when the program ends, so no picture waits for it.
- **Repair**: As proposed, tested. In start.gd before line 18: ProjectSettings.set_setting("rendering/rendering_device/pipeline_cache/save_chunk_size_mb", 4096.0). In a whole visit of the hall the file was not written once, and at the end the program stored it (150.9 to 155.2 MB). After a crash the newest programs are made again. The lead measures on this PC: t_under_tour --only=cost before and after, with the stored programs of the TEST profile renamed.
- **Proof**: REPLAY on the HP with a window: only the house in the picture, new materials behind the lens. Store kept back (4096 MB): about 2000 pictures of 26 ms, not one longer picture. Store written after each new program: exactly one long picture for each of four materials, 158, 215, 178 and 183 ms, always the very picture in which the file was written (store 165 MB). The checksum alone of 106 MB takes 43 ms there. PATH: rendering_device.cpp:8617-8666 holds the lock while pipeline_cache_serialize copies and hashes everything (vulkan driver 5348-5365). The main thread needs the same lock in each picture. That the stops of finalcost.log on this PC (vinyl 155, dunes 80, east 140 ms) are these stays an inference. The stops end when the collection stops growing.

## home6 · The pause menu lies behind the shut eyes: Esc or a change of the window during a trip leaves a black screen. · DONE 28 December

`src/under/travel.gd:27` · small · confirmed, replayed

- **Steps**: Press Esc, or switch to another window, in the half second in which it is dark on the way in or on the way out.
- **Happens**: travel.gd:27 puts the lids on layer 40. The interface with the pause menu is on layer 10 (ui/ui.gd:25). The pause stops the trip (travel.gd:93). It also stops the tween of the lids, because they hang below way_in, which is PAUSABLE (way_in.gd:56). So the lids stay shut over the menu as long as the pause lasts. The player sees only black, while the invisible menu still takes keys and clicks, also on "Leave the game".
- **Should**: The pause menu can be seen at every moment.
- **Repair**: The second variant, tested: after travel.gd:29: Bus.state_changed.connect(func(s: StringName) -> void: if is_instance_valid(_screen): _screen.visible = s != &"paused"). In stop(), before line 86: if eyes._tween: eyes._tween.kill(). Result: the menu can be seen, the trip goes on afterwards, and a trip broken off by the vet ends with lids 0. Do not use layer 9: the papers of the interface (layer 10) would then stand in the dark on every trip.
- **Proof**: REPLAY on the HP on both ways: pause() while the lids are at 0.98 and 0.99. The menu is open on layer 10, and the lids stay visible on layer 40 as long as the pause lasts. go_on() continues the trip, so nothing is lost. The second part is real too: when the vet comes while the lids are closing (0.33), they are at 1.0 two seconds later although the cat has its keys. It then stays black until the next trip, because travel.gd:86 calls half(0.0) and the tween goes on (eyelids.gd:32-35).
- **Done**: `travel.gd` hides the lids while the game rests, and `stop()` ends a closing that has begun. Checked by `t_under_return --only=pause`, red without the repair.

## life8 · If the old life cannot be read or copied at the first start, the import can be blocked for ever, without a word. · DONE 27 December by Codex, only Save.mend is not used

`src/under/start.gd:27` · small · confirmed, replayed

- **Steps**: Case A: Housecat was interrupted while saving, so only life_new.json or life_before.json is whole. Or one part of its life does not fit this version. Housecat itself still opens such a life. Case B: the disk is full or the power fails during the copy. Then start The Under for the first time.
- **Happens**: Case A: inherit_life tries only life.json (start.gd:26-27), but Save.read also uses the two other files and mend (save.gd:55-62). The title offers only "A new life". After its first save lines 24-25 never import again. Case B: lines 29-30 return and leave the half file life_new.json behind. At the next start line 25 finds it and stops. The title then says "Could not read your save. It is still on disk." (pages.gd:40-43).
- **Should**: The import takes what Housecat itself would load, and a failed copy is tried again at the next start.
- **Repair**: As proposed, tested, with one detail. Take the first of life.json, life_new.json, life_before.json that Save._read accepts and copy it byte for byte, because t_under_tour.gd expects an exact copy. Only when none is whole, write JSON.stringify(Save.mend(Save._raw(path))). Copy to life_import.tmp, delete it after every failure, rename it to life.json at the end. (My test wrote JSON in both cases, the exact copy is the old way.)
- **Proof**: REPLAY of Start.inherit_life on the HP with folders of my own. (A) life.json is cut off, life_before.json is whole: Save.read() of the game opens this life, inherit_life gives false and copies nothing. The same for a life with one part that does not fit. (B) A half life_new.json lies in the new folder, as an interrupted copy leaves it: the result is false and the file stays, so every later start stops at start.gd:25. PATH: start.gd:24-31 against save.gd:55-62. Rare, and the old life stays untouched.

## stalls7 · Each of the five fields of coins is read back from the graphics card in the moment in which it is hung into the hall. · DONE 28 December

`src/under/vinyl/coins.gd:98` · small · confirmed, replayed

- **Steps**: The build of the records (part 'vinyl'), while the player is in the living room.
- **Happens**: _many sets the whole buffer first (line 91) and then adds the node (line 98). project.godot:44 switches on the smoothing of movement between two physics ticks. When such a node enters the scene, the engine wants its own copy of the buffer (engine, multimesh_instance_3d.cpp:45-67, storage/mesh_storage.cpp multimesh_set_physics_interpolated). There is none, so it reads the buffer back and waits for the card (mesh_storage.cpp _multimesh_get_buffer). I estimate 10 to 25 ms each, five times. shots/gd_r1_smooth.log has two stops of 65 and 106 ms in the part 'vinyl', but their cause is not proven.
- **Should**: The buffer goes to the card once and is never read back.
- **Repair**: As proposed. Before coins.gd:98: i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF. For the loose field also before line 91: if title.begins_with("Loose"): m.set_instance_transform(0, Transform3D.IDENTITY). This is right: it makes the local copy before there is anything to read back (mesh_storage.cpp:1720-1744). Both ran in my repaired copy, and the longest piece of 'vinyl' fell from 102 to 4 ms on the HP together with stalls3.
- **Proof**: REPLAY on the HP with a window, with a field of 700 things made like those in coins.gd. add_child takes 66 to 67 ms as it is, one whole picture of the card there, and 0.01 to 0.03 ms with the smoothing off. PATH: coins.gd:91 sets the buffer, line 98 adds the node, project.godot:44 switches the smoothing on. multimesh_instance_3d.cpp:45-67 and mesh_storage.cpp:286-302 then ask for the buffer, and without a local copy it is read back (renderer_rd mesh_storage.cpp:2165-2181). Five times during the build, with a breath between them. Here about 5 to 9 ms each, not measured on this PC.
- **Done**: as proposed, for all five fields of coins, and for the fluff of the drifts too, which had the same fault. The check in `t_under_regression` looks at every field of small things in the hall.

## stalls8 · The two warm-ups for the sneeze cloud and for the falling dust lie 20 m behind the lens and are normally never drawn. · CHECKED 28 December, needs nothing

`src/under/sneeze/cloud.gd:23` · small · confirmed, replayed

- **Steps**: Go through the sofa, walk east and sneeze for the first time. Or wait for the first dust that falls when the house above makes steps.
- **Happens**: Both warm-ups should make the card finish its program before the event. They are placed at the cat (cloud.gd:23, parts/above.gd:97). under.gd:333 wakes the parts first, and only line 334 moves the cat into the hall. So both lie at the crack in the house, near x = -1.2. The first lens stands near x = 20 and looks east. Things outside the picture are not drawn, so no program is finished. The cloud is gone after 4.6 s and the dust after 9.5 s. The first real sneeze then pays for it.
- **Should**: Both are drawn once in the three dark pictures of way_in.gd:246-248.
- **Repair**: None of its own: the repair of stalls2 makes it needless (tested, 0 and 0). Only if stalls2 is not repaired: place both at Under.HERE + Vector3(3, 0, 0) instead of at the cat.
- **Proof**: REPLAY on the HP with a window: a real arrival through the sofa, 12 s of waiting, then the first sneeze. One program is made while drawing, and one more at the first dust from above, although both warm-ups had run. So they do not work. PATH: under.gd:333 wakes the parts, only line 334 moves the cat, so cloud.gd:23 and parts/above.gd:97 use the place of the cat in the house, while the first lens stands near x = 20 and looks east. It is one program each. With stored programs I saw no longer picture at the sneeze. Same cause as stalls2: with that repair both counts are 0.
- **Checked**: a real start (`res://under.tscn`), the way in through the sofa, 12 s of waiting, the first sneeze with a free view and the first dust from above. No graphics program was made while drawing, 0 at each of these places, and both clouds are in the pictures. The warm-ups do not have to be drawn: the engine prepares whatever enters the scene, and since stalls2 it does that for the right smoothing. They piled up after many short visits, that is repaired in `things.gd` (`sweep`).

## stalls10 · On the way home the eyes open before the first slow pictures of the house are over. · DONE 28 December

`src/under/way_out.gd:235` · small · confirmed by reading

- **Steps**: Jump on the bellows and slide out from under the sofa.
- **Happens**: slide_out() places the cat and opens the eyes in the same tick (228-235). The way in waits three pictures behind shut eyes, because the first ones take long (way_in.gd:246-250). The way out has no such wait. shots/gd_du_smooth.log measured 68 and 56 ms among the first pictures at home. The start of the opening hides a part of it, so the slide jerks only a little.
- **Should**: The first three pictures of the house are drawn behind shut eyes, as on the way in.
- **Repair**: As proposed. Before way_out.gd:235: for i in 3: await get_tree().process_frame, and in the loop: if not travel.on: return. Tested for function in my copy: the lids stay shut for three pictures, then open, the cat comes home and has its keys. The dark lasts about 0.14 s longer. The lead can compare with t_under_ways --only=smooth on this PC.
- **Proof**: Followed through the code, not replayed as a picture. way_out.gd:233-235 places the cat and opens the eyes in the same tick, while the way in waits three pictures behind shut eyes (way_in.gd:246-250). The builder measured on this PC 68 and 56 ms among the first pictures at home (shots/gd_du_smooth.log). The lids open within 0.22 s on a soft curve. So the player sees them shut, then about a quarter open, then about two thirds open, instead of a smooth opening. That is hardly noticeable, and nothing is lost.
- **Done**: as proposed. The first three pictures of the house are drawn behind shut eyes. The longest picture after the switch takes 35 ms now.

## stalls9 · A strong sneeze across a drift works through up to 57,000 cells of dust in a single tick. · DONE 28 December

`src/under/sneeze/drift.gd:187` · small · confirmed, replayed

- **Steps**: Fill the nose, stand 1 to 4 m before a drift, look at it and sneeze.
- **Happens**: parts/sneeze.gd:211 calls blow() for all drifts in one tick. blow (187-193) walks along the breath in steps of 0.35 m, up to 20 steps. Each step calls press() (151-168), a script loop over up to 88 x 88 cells with a square root for each. I counted the cells with the real sizes of the six drifts. A full nose (7 m reach) gives 13,000 cells from close by and 45,000 to 57,000 from 3 to 4 m. I estimate 6 to 28 ms in one tick on this processor. The cloud, the sweeping and the sound start in the same tick. The test part 'cost' of t_under_sneeze prints this script time, but I found no log with it.
- **Should**: The heap changes just as much, but the work takes a few milliseconds.
- **Repair**: As proposed, tested. drift.gd:193: d += maxf(0.35, radius * 0.6). For one drift 5.2 to 7.9 ms become 3.6 to 3.9 ms on the HP. The heap differs from today by at most 3 cm and by less than 3 mm on average, while the furrow is 2 to 5 cm deep on average. Look at the furrow once afterwards.
- **Proof**: Measured on the HP: blow() of all six drifts for one full sneeze (reach 7 m), 192 places around the drifts. Mean 6.2 ms, worst 9.4 ms, all in one tick. The rule of the place is 2 ms there = 5 ms here, so about 15 to 24 ms here. PATH: parts/sneeze.gd:211 calls blow() for every drift in one tick. drift.gd:187-193 walks in 20 steps of 0.35 m, and each press() (151-168) goes through up to 88 x 88 cells. One short stop at a strong sneeze near a drift.
- **Done**: as proposed. The largest number of cells in one tick fell from 57,000 to 31,000. Pictures of a drift after a full sneeze from 3.4 m, before and now: the same furrow.

## Looked at and fine

- life: Autosave while the cat is in the hall or on the way: the life is valid JSON, more.under passes Save.valid, and the cat wakes up in its bed at the next start.
- life: Closing the window with Alt+F4 while playing in the hall, on the way down or in the flight up: the cat is home before the life is saved, and a keepsake in the mouth is kept.
- life: Things of the house that were left in the hall go home. Saved places in the hall (duck, pet camera, bones, gift, cap) are brought back by Props._find_lost.
- life: Keepsakes and heap entries are not doubled by saving, loading or a second visit. _restore frees the old things first, and pending things move to the heap once.
- life: A delivered keepsake cannot be picked up again while it waits for Robin (home.gd:104-110).
- life: The council, the plumber, the paw search and Robin's chase neither remove nor double a keepsake. A sock in the robot vacuum comes out again.
- life: "A new life" after an old one in the same run cannot be reached, because no page leads back to the title. begin_life() would reset The Under completely through unpack({}).
- life: A life of the normal game without "under" opens. The Under registers its keeper before the ui begins.
- life: Half-written or broken life files: Save.write and Save.read keep one whole copy, and mend leaves out only the bad part.
- life: Sound cache: its name changes with each recipe, engine version and synthesizer file, also in the export. It is written under another name first, and its head, sizes and numbers are checked.
- life: The sound cache of 36.6 MB is below its limit of 40 MiB, so the second start really uses it. An unfinished or silent take is made again.
- life: Without a sound thread or a graphics card for sounds the hall is silent and nothing hangs. The sound thread and the saver thread need no answer from the main thread at quit.
- life: The texture jobs of the hall (close.gd:103) are never waited for by a sleeping main thread while playing.
- life: First start without a folder Housecat, with an empty one, or with Housecat open: no error, the last whole life is read, and the original is never changed.
- life: The copied video settings, such as full screen, are applied on the first start, because the loading page reads them after the import.
- life: macOS: the user folder ends with the same name and has the same neighbour, so the import works alike. Closing arrives as the same close request.
- life: Under.aside has one job variable, but all callers wait for each other, so no job is forgotten.
- life: The options of heap things (side, edition, picture, text, size and others) survive JSON.
- life: Tests in the finished program never touch life.json or settings.cfg and skip the import. An override.cfg left by an interrupted play.sh is undone by main.gd for a person.
- life: export.sh keeps the old program until the new one is whole, stops when a part is missing, and gives the program its own name and folder.
- home: All of this was checked by reading the frozen version only. No game and no test was started.
- home: Undo list of away.gd: it runs backwards, each entry once, and guards freed objects. _suspend() connects every listener again exactly once.
- home: light_bones, rubber, slick, weight, driver, attention and the meta taste are given back on every way home. One leftover inside the hall only: a sling off the metronome in the last moment before the rain can leave light_bones at 0.60 instead of 0.35 until the cat goes home (metronome/rider.gd:261, storm/cat_air.gd:311).
- home: Bellows in the middle of the storm, a sneeze, a nap in the sun, a ride on metronome, record or scale, warm air, or with bunnies on the cat: every part ends in its sleep(), volumes and motion come back.
- home: The direct return (quit, title, vet, bath day) is over within one call, also during a trip. A trip that was broken off does not go on (_trip). Entering while the return still runs is refused.
- home: Closing the window in the hall: quit is sent before the save. Autosave and leaving from the pause menu in the hall write a valid life that opens in the house.
- home: The pause menu has no way to the title, to a new life or to another life, so the life cannot change in the hall.
- home: There is no photo mode. Album and notes are pages over the resting game. A pause during the storm ends the float, and the wind takes the cat again at once.
- home: Clock, needs, day director and the ticking of the wishes stand still. Hour, day, hunger, patience, love, findings and the loudest noise that Robin remembers are the same afterwards. Vet and bath day cannot begin in the hall.
- home: Robin hears nothing of the hall and cannot pick up the cat in the crack.
- home: Time scale: the slow motion belongs to World.main, counts in real time and ends by itself.
- home: Things in the mouth in both directions, a thing too big for the crack, relics, the heap, replaced porcelain, and house things left in the hall all end where they belong.
- home: While the cat is in the house the things of the hall are not in Props.all, so Robin, the robot, the television and the memory do not find them. Robot and Robin also do not go for heaps in the hall, they only look close by.
- home: Static fur, label, bag, cloth, bungee, catnip, toilet, ball, window duel, choir, council, garden hunt and duel, 3 a.m., mum, talking can and tin cans end by spells_end. Meows and falls in the hall do not start them, because each asks for a place in the house.
- home: Nine lives cannot begin in the hall and ends at the entry. "Again?" forgets its film at both ends.
- home: Camera: field of view, guide, view through the eyes and the paw print come back.
- home: Light: sun, moon, exposure, fog, bounce light and all global shader values come back, and nothing of the house writes them while the cat is away.
- home: Sound: Ambience.on, Music.on and the reverbs of the far buses come back. The links of the sound part are cut in sleep().
- home: Sense key: the marks of the house are swapped out and put back whole. The colours belong to the interface and are not freed.
- home: Steps, eye, fingers, keys, storm, bridge, springs, scale, marble, records, coins, bunnies, dust and organ start anew on each visit.
- home: A run in the hall is written under the name Under, not as a record of the garden. The run of the house is closed before the cat goes in.
- home: Rooms out of view: after house.visible off and on their furniture is drawn again until each room was seen once more (visible_rooms.gd, meta room_culled). The picture is right. It costs only drawing time, and the occluder of the walls rejects most of it. The cost was not measured.
- home: energy_burst is full after a visit of half a minute: this looks intended (under.gd:337).
- stalls: 'logic 60 to 97 ms' is no script time. The engine writes TIME_PROCESS once per second, as the LONGEST whole round of the main core in that second, with drawing and waiting. perf averages this value. Its first value still contains the saving of the picture. So 60 to 97 ms fits 9 ms per picture. 'a picture X ms' in t_under_all is the same kind of number.
- stalls: Effect of the test: saving the picture and jumping the camera lie outside 'longest', because perf throws away 20 pictures first. They would hide a slow first look, not cause one.
- stalls: Busy computer: retest.ps1 read files during all six views, also during the three without a stop. It can make a stop longer but does not explain the three alone.
- stalls: crossing.log holds no speed numbers. It proves only the 48 checks.
- stalls: Saving the game is not the cause: the same kind of stop appears in runs without the module that saves.
- stalls: Preparing textures: they are translated on other cores and drawn on the card, at most about 8 million pixels per picture. Nothing is read back.
- stalls: First loose coin: I expected a wait for the card there. With the smoothing switched on it does not come, because the engine writes into its own copy.
- stalls: Bunnies and storm bits have the smoothing off, the fluff of the drifts has a copy from the start. None of them is read back from the card.
- stalls: Sounds, the trio, the record and the spoken lines are made in other threads, and files are written by a thread of their own.
- stalls: Breaking china: the old game cuts the pieces in the background as soon as the thing is made.
- stalls: Storm: 14 rays per tick. Only the test start 'up' does everything at once. Its fog program is already made during the build.
- stalls: No mass wake-up of bodies: the flock looks at 12 things per tick, the platters spread their questions over several ticks.
- stalls: Loops over all things of the house (away.gd, things.gd) run only at the switch behind shut eyes. put_away during the build takes below 1 ms.
- stalls: air.gd does little work per picture, and changes of the fog size happen behind shut eyes.
- stalls: The drift picture is sent to the card at most every second tick.
- stalls: The 202 and 269 ms 'longest piece' of the part 'above' contain waited pictures. It is not one long piece of script.
- stalls: Way in: three pictures behind shut eyes hide the slow first pictures of the hall.
- stalls: Setting the smoothing level at run time works: the engine reads project settings again after a change, and all smaller 3D pictures copy the level of the window.
