extends CanvasLayer







const SPIKE_MS: = 40.0

var _label: Label
var _last: = 0
var _sec_worst: = 0.0
var _sec_t: = 0.0
var _show_worst: = 0.0
var _recent: Array = []
var _spikes: Array = []


func _ready() -> void :
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(10, 6)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_last = Time.get_ticks_usec()


func _process(_d: float) -> void :
	var now: = Time.get_ticks_usec()
	var ms: = (now - _last) / 1000.0
	_last = now
	var stamp: = Time.get_ticks_msec()
	_recent.append([stamp, ms])
	while not _recent.is_empty() and stamp - int(_recent[0][0]) > 10000:
		_recent.pop_front()
	_sec_worst = maxf(_sec_worst, ms)
	_sec_t += ms
	if _sec_t >= 1000.0:
		_show_worst = _sec_worst
		_sec_worst = 0.0
		_sec_t = 0.0
	if ms > SPIKE_MS:
		_spikes.append([stamp, ms, _what()])
		if _spikes.size() > 3:
			_spikes.pop_front()
	var over33: = 0
	var over50: = 0
	for r in _recent:
		if r[1] > 33.0:
			over33 += 1
		if r[1] > 50.0:
			over50 += 1
	var vp: = get_viewport().get_viewport_rid()
	var text: = "%d fps  %.1f ms   worst 1s %.0f ms\nlast 10 s: >33ms %d   >50ms %d\ngpu %.1f  render cpu %.1f  proc %.1f  phys %.1f ms\ndraws %d  %s" % [
		Engine.get_frames_per_second(), ms, _show_worst, over33, over50, 
		RenderingServer.viewport_get_measured_render_time_gpu(vp), 
		RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), 
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), _what()]
	for i in range(_spikes.size() - 1, -1, -1):
		var s: Array = _spikes[i]
		text += "\nspike %.0f ms  %.0f s ago  %s" % [s[1], (stamp - int(s[0])) / 1000.0, s[2]]
	_label.text = text



func _what() -> String:
	var st: Node = get_tree().get_first_node_in_group("zone_streamer")
	if st == null:
		return "(no overworld)"
	var building: Array = []
	for id in st.loaded:
		var z: Node = st.loaded[id]
		if is_instance_valid(z) and not z.is_decorated:
			building.append(id)
	var out: = String(st.active)
	if not building.is_empty():
		out += "  building " + ",".join(building)
	if not st._loading.is_empty():
		out += "  loading " + ",".join(st._loading.keys())
	if not st._sprites_loading.is_empty():
		out += "  sprites " + ",".join(st._sprites_loading.keys())
	return out
