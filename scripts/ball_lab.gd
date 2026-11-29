extends Node3D











const Kit: = preload("res://scripts/tests/test_kit.gd")
const CaptureFX: = preload("res://scripts/capture_fx.gd")
const Mon: = preload("res://scripts/stats/mon.gd")

const SPECIES: = ["Caterpie", "Pikachu", "Snorlax", "Onix"]

const DISTS: = [["battle (real rig)", 0.0], ["close", 8.0], ["mid", 16.0]]

@export var level: = 25

var _sp: = 1
var _di: = 0
var _out: = false
var _busy: = false
var _auto: = false
var _trainer: Node3D
var _mon: Node3D = null
var _lbl: Label
var _dist: Node3D
var _rig: Node3D
var _spot: = Vector3(0, 0, -1.4)
var _shots: = "res://tools/shots/n41_ball"
var _seq: PackedFloat32Array = PackedFloat32Array()
var _back: = ""


func _ready() -> void :
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seq="):
			for p in a.substr(6).split(","):
				_seq.append(float(p))
		elif a.begins_with("--shots="):
			_shots = a.substr(8)
		elif a.begins_with("--slow="):
			Engine.time_scale = float(a.substr(7))
		elif a.begins_with("--back="):
			_back = a.substr(7)
		elif a.begins_with("--dist="):
			_di = clampi(int(a.substr(7)), 0, DISTS.size() - 1)
	Kit.environment(self)
	Kit.ground(self, Vector2(26, 26))
	_trainer = Kit.spawn(self, "Bulbasaur", level, Vector3(0, 0, 1.8), null, false)
	_trainer.set("controls_enabled", false)
	_dist = Node3D.new()
	_dist.position = _spot
	add_child(_dist)
	_rig = Kit.camera_rig(self, _dist, 32.0, 16.0)
	_apply_dist()
	_hud()
	if not _seq.is_empty():
		_capture_seq()


func _hud() -> void :
	var cl: = CanvasLayer.new()
	add_child(cl)
	var p: = PanelContainer.new()
	p.position = Vector2(16, 44)
	cl.add_child(p)
	_lbl = Label.new()
	_lbl.add_theme_font_size_override("font_size", 15)
	p.add_child(_lbl)
	_refresh()


func _refresh() -> void :
	if _lbl == null:
		return
	_lbl.text = "N41 ball lab\nspecies  %d  %s\ncamera   %s\ntransition  %s\n\nSPACE out · BACKSPACE back · A auto · 1-4 species · Z/X camera" % [
		_sp + 1, SPECIES[_sp], DISTS[_di][0], "OUT" if _out else ("busy" if _busy else "IN")]


func _unhandled_input(e: InputEvent) -> void :
	if e is not InputEventKey or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_SPACE:
			call_out()
		KEY_BACKSPACE:
			call_back()
		KEY_A:
			_auto = not _auto
			if _auto:
				_auto_loop()
		KEY_1, KEY_2, KEY_3, KEY_4:
			_sp = int(e.keycode) - KEY_1
			if not _out and not _busy:
				_refresh()
		KEY_Z:
			_di = maxi(_di - 1, 0)
			_apply_dist()
		KEY_X:
			_di = mini(_di + 1, DISTS.size() - 1)
			_apply_dist()


func _apply_dist() -> void :
	if is_instance_valid(_rig):
		var d: float = DISTS[_di][1]
		if d <= 0.0:
			_rig.focus_battle(_trainer, _dist)
		else:
			_rig.focus_fixed((_trainer.global_position + _spot) * 0.5 + Vector3(0, 0.4, 0), d)
	_refresh()



func call_out() -> void :
	if _busy or _out:
		return
	_busy = true
	_refresh()
	await CaptureFX.send_out(self, self, _trainer.global_position + Vector3(0, 1.2, 0), _spot, "poke_ball")
	_mon = Kit.spawn(self, SPECIES[_sp], level, _spot, null, false)
	_mon.set("controls_enabled", false)
	Audio.cry(SPECIES[_sp], _spot)
	get_node("/root/Vfx").send_out_reveal(_mon)
	_out = true
	_busy = false
	_refresh()



func call_back() -> void :
	if _busy or not _out:
		return
	_busy = true
	_refresh()
	_out = false
	if is_instance_valid(_mon):
		CaptureFX.recall(self, self, _trainer, _mon, "poke_ball")
	_mon = null
	_busy = false
	_refresh()


func _auto_loop() -> void :
	while _auto:
		await call_out()
		await get_tree().create_timer(1.4).timeout
		if not _auto:
			return
		await call_back()
		await get_tree().create_timer(1.0).timeout




func _capture_seq() -> void :
	DirAccess.make_dir_recursive_absolute(_shots)
	await get_tree().create_timer(0.5).timeout
	var t0: = Time.get_ticks_msec()
	call_out()
	for sec in _seq:
		while float(Time.get_ticks_msec() - t0) / 1000.0 < sec:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: = get_viewport().get_texture().get_image()
		var path: = _shots.path_join("sendout_%04d.png" % int(sec * 1000.0))
		img.save_png(path)
		var cam: = get_viewport().get_camera_3d()
		var t: = "mon -"
		if is_instance_valid(_mon) and _mon.has_method("look_height"):
			var h: float = _mon.look_height()
			var a: = cam.unproject_position(_mon.global_position - Vector3(0, h, 0))
			var b: = cam.unproject_position(_mon.global_position)
			t = "mon %d px tall" % int(absf(a.y - b.y))
		print("[ball_lab] wrote ", path, "  cam ", cam.global_position, "  ", t)
	if _back != "":
		await get_tree().create_timer(1.0).timeout
		call_back()
		var b0: = Time.get_ticks_msec()
		for part in _back.split(","):
			var sec: = float(part)
			while float(Time.get_ticks_msec() - b0) / 1000.0 < sec:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var p2: = _shots.path_join("recall_%04d.png" % int(sec * 1000.0))
			get_viewport().get_texture().get_image().save_png(p2)
			print("[ball_lab] wrote ", p2)
	if "--quit" in OS.get_cmdline_user_args():
		get_tree().quit()
