@tool
extends RefCounted
class_name BeckettJobs














const _OUTPUT_CAP: = 65536
















static func poll_until(timeout_ms: int, interval_ms: int, tick: Callable, pump: Callable = Callable()) -> Dictionary:
	var t0: = Time.get_ticks_msec()
	var out: Dictionary = {}
	while out.is_empty():
		if pump.is_valid():
			pump.call()
		var r: Variant = tick.call()
		if r is Dictionary and not (r as Dictionary).is_empty():
			out = r
		elif Time.get_ticks_msec() - t0 >= timeout_ms:
			out = {"timeout": true}
		else:
			OS.delay_msec(maxi(1, interval_ms))
	return out



var _jobs: Dictionary = {}
var _seq: int = 0




func spawn(kind: String, exe: String, arguments: Array, meta: Dictionary = {}) -> Dictionary:
	_seq += 1
	var id: = "%s-%d" % [kind, _seq]
	var args: = PackedStringArray()
	for a in arguments:
		args.append(str(a))

	var job: = {
		"id": id, "kind": kind, "pid": -1, "started": Time.get_datetime_string_from_system(), 
		"meta": meta, "output": "", "stdio": null, "stderr": null, 
		"done": false, "exit_code": -1, 
	}

	if _has_pipe_spawn():

		var d: Variant = OS.call("execute_with_pipe", exe, args, false)
		if typeof(d) == TYPE_DICTIONARY and d.has("pid"):
			job["pid"] = int(d["pid"])
			job["stdio"] = d.get("stdio")
			job["stderr"] = d.get("stderr")
	if int(job["pid"]) < 0:
		var pid: = OS.create_process(exe, args)
		if pid < 0:
			return {"error": "failed to spawn %s subprocess" % kind}
		job["pid"] = pid
		job["output"] = "(output capture needs Godot 4.4+; falling back to exit code + artifacts)"

	_jobs[id] = job
	return {"ok": true, "job_id": id, "pid": int(job["pid"])}




func status(id: String) -> Dictionary:
	if not _jobs.has(id):
		return {"found": false, "error": "unknown job_id '%s'" % id, "jobs": list()}
	var job: Dictionary = _jobs[id]
	_refresh(job)
	var out: = {
		"found": true, 
		"job_id": id, 
		"kind": job["kind"], 
		"running": not bool(job["done"]), 
		"started": job["started"], 
		"meta": job["meta"], 
		"output_tail": _clean(_tail(str(job["output"]), 4000)), 
	}
	if bool(job["done"]):
		out["exit_code"] = int(job["exit_code"])
	return out



func cancel(id: String) -> Dictionary:
	if not _jobs.has(id):
		return {"found": false, "error": "unknown job_id '%s'" % id}
	var job: Dictionary = _jobs[id]
	_refresh(job)
	if bool(job["done"]):
		return {"found": true, "job_id": id, "cancelled": false, "note": "already finished"}
	var err: = OS.kill(int(job["pid"]))
	return {"found": true, "job_id": id, "cancelled": err == OK}




func tick() -> void :
	for id in _jobs:
		var job: Dictionary = _jobs[id]
		if not bool(job["done"]):
			_drain(job)



func list() -> Array:
	var out: Array = []
	for id in _jobs:
		var job: Dictionary = _jobs[id]
		_refresh(job)
		out.append({
			"job_id": id, "kind": job["kind"], "running": not bool(job["done"]), 
			"started": job["started"], 
		})
	return out




func _refresh(job: Dictionary) -> void :
	_drain(job)
	if bool(job["done"]):
		return
	var pid: = int(job["pid"])
	if OS.is_process_running(pid):
		return
	job["done"] = true
	_drain(job)
	job["exit_code"] = _exit_code(pid)


func _drain(job: Dictionary) -> void :
	for key in ["stdio", "stderr"]:
		var fa: FileAccess = job[key]
		if fa == null:
			continue
		while true:
			var chunk: = fa.get_buffer(4096)
			if chunk.size() == 0:
				break
			job["output"] = _tail(str(job["output"]) + chunk.get_string_from_utf8(), _OUTPUT_CAP)


func _exit_code(pid: int) -> int:

	if OS.has_method("get_process_exit_code"):
		return int(OS.call("get_process_exit_code", pid))
	return -1


func _has_pipe_spawn() -> bool:

	var v: = Engine.get_version_info()
	return int(v.get("major", 4)) > 4\
	or (int(v.get("major", 4)) == 4 and int(v.get("minor", 0)) >= 4)


static func _tail(s: String, n: int) -> String:
	return s if s.length() <= n else "…" + s.substr(s.length() - n)







static func _clean(s: String) -> String:
	if s.is_empty():
		return s
	var ansi: = RegEx.create_from_string("\\x1b\\[[0-9;?]*[ -/]*[@-~]")
	if ansi != null:
		s = ansi.sub(s, "", true)
	var ctrl: = RegEx.create_from_string("[\\x00-\\x08\\x0b\\x0c\\x0e-\\x1f]")
	if ctrl != null:
		s = ctrl.sub(s, "", true)
	return s
