extends RefCounted
class_name SpikeLog













const SPIKE_MS: = 33.0

const CAP: = 500

const MAX_TAGS: = 64

const MAX_SAMPLES: = 200000

const DUMP_PATH: = "user://spikes.json"


static var _on: = -1
static var _driver: Node = null
static var _tags: Array = []
static var _prev_tags: Array = []
static var _samples: Array = []
static var _spikes: Array = []
static var _t0: = 0
static var _dumped: = false





static func on() -> bool:
	if _on == -1:
		_detect()
	return _on == 1


static func _detect() -> void :
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a == "--spikes" or a.begins_with("--spikes="):
			_on = 1
			break
	if _on == -1:
		_on = 0
	if _on == 1:
		_attach()



static func set_on(v: bool) -> void :
	_on = 1 if v else 0
	if v:
		_attach()
	else:
		_detach()


static func toggle() -> bool:
	set_on(_on != 1)
	return _on == 1


static func _attach() -> void :
	if _driver != null and is_instance_valid(_driver):
		return
	var loop: = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var root: = (loop as SceneTree).root
	if root == null:
		return
	_driver = Driver.new()
	_driver.name = "SpikeLogDriver"
	_t0 = Time.get_ticks_msec()
	_dumped = false


	_mount.call_deferred()


static func _mount() -> void :
	if _driver == null or not is_instance_valid(_driver) or _driver.is_inside_tree():
		return
	if _on != 1:
		return
	var root: = _root_viewport()
	if root != null:
		root.add_child(_driver)


static func _detach() -> void :
	if _driver != null and is_instance_valid(_driver):
		_driver.queue_free()
	_driver = null





static func mark(tag: String) -> void :
	if _on != 1:
		return
	if _tags.size() < MAX_TAGS:
		_tags.append(tag)



static func _record(delta_usec: int, m: Dictionary = {}) -> void :
	if _on != 1:
		return
	var ms: = float(delta_usec) / 1000.0
	_samples.append(ms)
	if _samples.size() > MAX_SAMPLES:
		_samples.pop_front()
	if ms > SPIKE_MS:


		var e: = {"ms": snappedf(ms, 0.001), "at": Time.get_ticks_msec() - _t0, 
			"tags": _tags.duplicate(), "prev_tags": _prev_tags.duplicate(), 
			"proc": 0.0, "phys": 0.0, "rcpu": 0.0, "rgpu": 0.0, 
			"draws": 0, "nodes": 0, "steps": 0}
		for k in m:
			e[k] = m[k]
		_spikes.append(e)
		while _spikes.size() > CAP:
			_spikes.pop_front()
	_prev_tags = _tags.duplicate()
	_tags.clear()



static func reset() -> void :
	_tags.clear()
	_prev_tags.clear()
	_samples.clear()
	_spikes.clear()
	_t0 = Time.get_ticks_msec()
	_dumped = false


static func spikes() -> Array:
	return _spikes.duplicate()



static func stats() -> Dictionary:
	var n: = _samples.size()
	var out: = {"frames": n, "mean": 0.0, "p50": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0, 
		"over33": 0, "over50": 0, "over100": 0}
	if n == 0:
		return out
	var sorted: = _samples.duplicate()
	sorted.sort()
	var sum: = 0.0
	var o33: = 0
	var o50: = 0
	var o100: = 0
	for v in sorted:
		sum += float(v)
		if v > SPIKE_MS:
			o33 += 1
		if v > 50.0:
			o50 += 1
		if v > 100.0:
			o100 += 1
	out["mean"] = snappedf(sum / n, 0.001)
	out["p50"] = snappedf(_pct(sorted, 0.5), 0.001)
	out["p95"] = snappedf(_pct(sorted, 0.95), 0.001)
	out["p99"] = snappedf(_pct(sorted, 0.99), 0.001)
	out["max"] = snappedf(float(sorted[n - 1]), 0.001)
	out["over33"] = o33
	out["over50"] = o50
	out["over100"] = o100
	return out



static func _pct(sorted: Array, q: float) -> float:
	var n: = sorted.size()
	if n == 0:
		return 0.0
	var i: = clampi(int(ceil(q * n)) - 1, 0, n - 1)
	return float(sorted[i])





static func dump(path: = DUMP_PATH) -> Dictionary:
	var st: = stats()
	var data: = {
		"generated": Time.get_datetime_string_from_system(), 
		"device": _device(), 
		"stats": st, 
		"spikes": _spikes, 
	}
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("[spikes] cannot write " + path)
		return data
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	_dumped = true
	print("[spikes] %d frames  p50 %.1f  p95 %.1f  p99 %.1f  max %.1f ms  >33ms %d  >50ms %d  >100ms %d  -> %s (%d spikes)" % [
		int(st.frames), float(st.p50), float(st.p95), float(st.p99), float(st.max), 
		int(st.over33), int(st.over50), int(st.over100), path, _spikes.size()])
	return data


static func _dump_on_exit() -> void :
	if _on != 1 or _dumped or _samples.is_empty():
		return
	dump()


static func _node(p: String) -> Node:
	var loop: = Engine.get_main_loop()
	if not (loop is SceneTree):
		return null
	return (loop as SceneTree).root.get_node_or_null(p)


static func _device() -> Dictionary:
	var settings: = _node("Settings")
	var quality: = -1
	var scale: = 0.0
	if settings != null:
		quality = int(settings.quality)
		var vp: = _root_viewport()
		scale = vp.scaling_3d_scale if vp != null else 0.0
	return {
		"model": OS.get_model_name(), 
		"os": OS.get_name(), 
		"os_version": OS.get_version(), 
		"gpu": RenderingServer.get_video_adapter_name(), 
		"vendor": RenderingServer.get_video_adapter_vendor(), 
		"rendering_method": RenderingServer.get_current_rendering_method(), 
		"driver": RenderingServer.get_current_rendering_driver_name(), 
		"quality": quality, 
		"render_scale": snappedf(scale, 0.001), 
		"window": _window_size(), 
		"cpu_count": OS.get_processor_count(), 
	}


static func _root_viewport() -> Viewport:
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_viewport()


static func _window_size() -> String:
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return ""
	var w: = tree.root.get_window()
	return "%dx%d" % [w.size.x, w.size.y] if w != null else ""






class Driver extends Node:
	var _last_usec: = 0
	var _last_phys: = 0

	func _ready() -> void :
		process_priority = 100000
		var vp: = get_viewport()
		if vp != null:
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		_last_usec = Time.get_ticks_usec()
		_last_phys = Engine.get_physics_frames()

	func _process(_delta: float) -> void :
		var now: = Time.get_ticks_usec()
		var dt: = now - _last_usec
		_last_usec = now
		var rcpu: = 0.0
		var rgpu: = 0.0
		var vp: = get_viewport()
		if vp != null:
			var rid: = vp.get_viewport_rid()
			rcpu = RenderingServer.viewport_get_measured_render_time_cpu(rid)
			rgpu = RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var ph: = Engine.get_physics_frames()
		var steps: = ph - _last_phys
		_last_phys = ph
		SpikeLog._record(dt, {
			"proc": snappedf(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0, 0.001), 
			"phys": snappedf(float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0, 0.001), 
			"rcpu": snappedf(rcpu, 0.001), 
			"rgpu": snappedf(rgpu, 0.001), 
			"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), 
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), 
			"steps": steps, 
		})

	func _notification(what: int) -> void :
		if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST\
		or what == NOTIFICATION_APPLICATION_PAUSED:
			SpikeLog._dump_on_exit()
