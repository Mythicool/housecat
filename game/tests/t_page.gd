extends CatBench
## A bench that stays open inside of the page, for a look or a measurement without a new export. Only a script of the page can call it, nothing from the address ever gets here.
##   TAG=x bash tools/browser.sh --live=1 --time=280 --args="--auto=t_page" <<< 'await until("page bench", 200)'      in the background, then again and again
##   TAG=x bash tools/browser_do.sh <<< 'log(await gd(`t.look(Vector3(0, 0.3, 2), Vector3(0, 0.2, 0)); t.say(World.cat.global_position)`)); await sleep(500); await shot("a")'
## In a piece: t is this bench (look, hold, release, press, secs, wait, say). window.housecat_do(text) runs the lines and gives what t.say() has written.

var out := PackedStringArray()
var _calls: Array[JavaScriptObject] = []
var _todo := []


func say(s: Variant) -> void: out.append(str(s))


func go() -> void:
	if not WebPage.here:
		expect(false, "this one needs the page")
		return
	_calls.append(JavaScriptBridge.create_callback(func(a: Array) -> void: _todo.append(a)))
	JavaScriptBridge.get_interface("window").housecat_run = _calls[0]
	WebPage.run("window.housecat_do = code => new Promise(f => { const k = 'piece' + Math.random(); window[k] = t => { delete window[k]; f(t); }; housecat_run(String(code), k); }); 0")
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	print("page bench")
	while true:
		await get_tree().process_frame
		if _todo.is_empty(): continue
		var a: Array = _todo.pop_front()
		out.clear()
		var s := GDScript.new()
		s.source_code = "extends RefCounted\nfunc run(t) -> void:\n\t" + String(a[0]).strip_edges().replace("\r", "").replace("\n", "\n\t") + "\n"
		var e := s.reload()
		if e != OK: say("the piece has a mistake: " + error_string(e))
		else: await s.new().run(self)
		WebPage.run("window[%s](%s)" % [JSON.stringify(String(a[1])), JSON.stringify("\n".join(out))])
