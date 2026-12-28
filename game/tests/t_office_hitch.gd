extends Bench
## Repeats the end of the joint26 route, including the change to 13:00 and the
## bath -> utility transition where the second run reported a Jolt job warning.
## QUIET=1 TAG=hitch bash tools/gd.sh 480 --resolution 2560x1440 --audio-driver Dummy -- --auto=t_office_hitch --fresh --ui --mind
## SHOT_DIR/office_hitch_<pid>.csv contains every interval, including warm-up.
## CPU/GPU counters are the latest available and can lag the wall-clock markers.

const ROOMS := preload("res://tests/t_rooms.gd")
const ROUTE := [["bath", 19], ["utility", 19], ["kitchen", 13], ["living", 13], ["office", 13]]
const PIPES := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.PIPELINE_COMPILATIONS_CANVAS]
enum { PROCESS, DEFERRED, DRAW, AFTER_DRAW, PHYSICS, AFTER_PHYSICS, PARTS }

# Jolt can report from a worker. Never touch the tree there.
class Jobs extends Logger:
	var warnings: Array[int] = []
	var lock := Mutex.new()

	func _log_error(_function: String, file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if not file.ends_with("jolt_job_system.cpp") and not (code + rationale).contains("Jolt Physics job system"): return
		var stamp := Time.get_ticks_usec()
		lock.lock()
		warnings.append(stamp)
		lock.unlock()


var _rows: Array[Array] = []
var _view := ""
var _phase := ""
var _ticks := 0
var _pipes := 0
var _start := 0
var _last := 0
var _part := PROCESS
var _us := PackedInt64Array()


func go() -> void:
	var vp := get_viewport()
	if not expect(vp.get_visible_rect().size == Vector2(2560, 1440) and is_equal_approx(vp.scaling_3d_scale, 1.0)
			and int(Cfg.v("video/quality")) == 2 and RenderingServer.get_rendering_device() != null, "native 1440p High"): return
	if not expect(World.args.has("fresh") and World.args.has("ui") and World.args.has("mind")
			and World.cat and World.human and World.light and World.ui, "fresh game with UI, cat, Robin and mind"): return
	World.set_state(&"playing")
	await secs(10.0)    # As in t_rooms, let background jobs finish.
	print("HITCH pid=", OS.get_process_id(), " threads=", OS.get_processor_count(), " msaa=", vp.msaa_3d,
		" ticks/s=", Engine.physics_ticks_per_second, " shards ready=", PropShards.is_ready)
	var jobs := Jobs.new()
	OS.add_logger(jobs)
	_us.resize(PARTS)
	process_priority = 1000
	process_physics_priority = 1000
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	get_tree().process_frame.connect(_frame)
	get_tree().physics_frame.connect(_tick)
	RenderingServer.frame_pre_draw.connect(_mark.bind(DRAW))
	RenderingServer.frame_post_draw.connect(_mark.bind(AFTER_DRAW))
	for lap in 4:
		for item in ROUTE:
			await _visit(item[0], item[1], lap + 1)
	OS.remove_logger(jobs)
	get_tree().process_frame.disconnect(_frame)
	_save(jobs.warnings)


func _visit(room: String, hour: int, lap: int) -> void:
	_view = "%s-%d-%d" % [room, hour, lap]
	_phase = "settle"
	World.clock.set_time(float(hour))
	await World.light.settle()
	_phase = "move"
	var v: Array = ROOMS.VIEWS[room][1]
	look(v[0], v[1], v[2])
	ROOMS.bring(v[0], v[1])
	await secs(1.0)
	# Bench.perf discards 20 process frames. Our earlier signal connection
	# has already recorded the last measured interval when perf returns.
	var first := _rows.size() + 20
	_phase = "warm"
	var r := await perf(_view, 1.6)
	for i in range(first, _rows.size()): _rows[i][1] = "sample"
	expect(_rows.size() > first and r.worst_ms < 100.0, "%s  %d measured frames, worst %.2f ms < 100 ms" % [
		_view, _rows.size() - first, r.worst_ms])


# Each row runs from process_frame to process_frame, just like Bench.perf.
# A physics callback ends at our late priority. The gap to the next tick
# or process_frame includes the engine step, synchronization and any waits.
func _mark(next: int) -> void:
	var now := Time.get_ticks_usec()
	if _start: _us[_part] += now - _last
	_last = now
	_part = next


func _tick() -> void:
	_mark(PHYSICS)
	_ticks += 1


func _physics_process(_dt: float) -> void: _mark(AFTER_PHYSICS)
func _process(_dt: float) -> void: _mark(DEFERRED)


func _frame() -> void:
	_mark(PROCESS)
	var pipes := 0
	for p: int in PIPES: pipes += int(Performance.get_monitor(p))
	if _start:
		var vp := get_viewport().get_viewport_rid()
		_rows.append([_view, _phase, _start, _last - _start, _us[PROCESS], _us[DEFERRED], _us[DRAW],
			_us[AFTER_DRAW], _ticks, _us[PHYSICS], _us[AFTER_PHYSICS],
			RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(),
			RenderingServer.viewport_get_measured_render_time_gpu(vp), pipes - _pipes,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
			int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(PropShards.is_ready)])
	_pipes = pipes
	_start = _last
	_us.fill(0)
	_ticks = 0


func _save(warnings: Array[int]) -> void:
	var path := dir.path_join("office_hitch_%d.csv" % OS.get_process_id())
	var out := FileAccess.open(path, FileAccess.WRITE)
	if not expect(out != null, "write trace to " + path): return
	out.store_line("view,phase,start_us,wall_us,process_us,deferred_us,draw_us,after_draw_us,ticks,physics_callbacks_us,after_physics_us,render_cpu_ms,gpu_ms,new_pipelines,draws,triangles,active_3d,pairs_3d,nodes,shards_ready,jolt_warnings")
	for row in _rows:
		var jobs := 0
		for stamp in warnings:
			if stamp >= row[2] and stamp < row[2] + row[3]: jobs += 1
		row.append(jobs)
		if jobs or row[3] >= 100000: print("HITCH ", row)
		out.store_csv_line(PackedStringArray(row.map(func(value: Variant) -> String: return str(value))))
	out.flush()
	expect(out.get_error() == OK, "%d intervals, %d Jolt warnings" % [_rows.size(), warnings.size()])
	out.close()
