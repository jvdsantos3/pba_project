@tool
extends RefCounted
class_name BeckettClientConfig








const SERVER_KEY: = "beckett"
const DEFAULT_PORT: = 8770











static func configured_port() -> int:
	var penv: = OS.get_environment("BECKETT_PORT")
	if penv != "" and penv.is_valid_int():
		return penv.to_int()
	return int(ProjectSettings.get_setting("beckett/port", DEFAULT_PORT))





static func mcp_url(port: int, token: String = "") -> String:
	if token.is_empty():
		return "http://127.0.0.1:%d/mcp" % port
	return "http://127.0.0.1:%d/mcp/%s" % [port, token]


static func entry(port: int, token: String = "") -> Dictionary:
	return {"type": "http", "url": mcp_url(port, token)}



static func desktop_entry(port: int, token: String = "") -> Dictionary:
	return {"command": "npx", "args": ["mcp-remote", mcp_url(port, token)]}


static func config_json(port: int, token: String = "") -> String:
	return JSON.stringify({"mcpServers": {SERVER_KEY: entry(port, token)}}, "  ")



static func desktop_json(port: int, token: String = "") -> String:
	return JSON.stringify({"mcpServers": {SERVER_KEY: desktop_entry(port, token)}}, "  ")




static func _home() -> String:
	return OS.get_environment("USERPROFILE") if OS.get_name() == "Windows" else OS.get_environment("HOME")



static func _appdata_dir(app: String) -> String:
	match OS.get_name():
		"Windows":
			return OS.get_environment("APPDATA").path_join(app)
		"macOS":
			return _home().path_join("Library/Application Support").path_join(app)
		_:
			return _home().path_join(".config").path_join(app)



static func desktop_config_path() -> String:
	return _appdata_dir("Claude").path_join("claude_desktop_config.json")





static func _cline_storage_dir() -> String:
	return _appdata_dir("Code").path_join("User/globalStorage/saoudrizwan.claude-dev")


static func cline_settings_path() -> String:
	return _cline_storage_dir().path_join("settings/cline_mcp_settings.json")



static func cline_entry(port: int, token: String = "") -> Dictionary:
	return {"url": mcp_url(port, token), "type": "streamableHttp"}





static func any_entry_in_project() -> bool:
	return _configured("res://.mcp.json", "mcpServers")\
	or _configured("res://.cursor/mcp.json", "mcpServers")\
	or _configured("res://.vscode/mcp.json", "servers")







static func staleness(port: int, token: String = "") -> Array:
	var expect: = mcp_url(port, token)
	var files: = {
		"Claude Code": "res://.mcp.json", 
		"Cursor": "res://.cursor/mcp.json", 
		"VS Code": "res://.vscode/mcp.json", 
		"VS Code (Cline)": cline_settings_path(), 
		"Claude Desktop": desktop_config_path(), 
		"Codex": codex_config_path(), 
		"Windsurf": windsurf_config_path(), 
		"Gemini CLI": gemini_config_path(), 
		"Antigravity": antigravity_config_path(), 
	}
	var out: Array = []
	for cname in files:
		var path: String = files[cname]
		if not FileAccess.file_exists(path):
			continue
		var text: = FileAccess.get_file_as_string(path)
		if not text.contains(SERVER_KEY):
			continue
		out.append({"client": cname, "path": path, "current": text.contains(expect)})
	return out



static func _configured(path: String, root_key: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return false
	var root: Variant = (parsed as Dictionary).get(root_key)
	return root is Dictionary and (root as Dictionary).has(SERVER_KEY)





static func detect() -> Array:
	return [
		{"id": "claude_code", "name": "Claude Code", 
			"installed": DirAccess.dir_exists_absolute(_home().path_join(".claude")), 
			"configured": _configured("res://.mcp.json", "mcpServers")}, 
		{"id": "cursor", "name": "Cursor", 
			"installed": DirAccess.dir_exists_absolute(_home().path_join(".cursor")), 
			"configured": _configured("res://.cursor/mcp.json", "mcpServers")}, 
		{"id": "vscode", "name": "VS Code", 
			"installed": DirAccess.dir_exists_absolute(_appdata_dir("Code")), 
			"configured": _configured("res://.vscode/mcp.json", "servers")}, 
		{"id": "cline", "name": "VS Code (Cline)", 
			"installed": DirAccess.dir_exists_absolute(_cline_storage_dir()), 
			"configured": _configured(cline_settings_path(), "mcpServers")}, 
		{"id": "desktop", "name": "Claude Desktop", 
			"installed": DirAccess.dir_exists_absolute(_appdata_dir("Claude")), 
			"configured": _configured(desktop_config_path(), "mcpServers")}, 
		{"id": "codex", "name": "Codex", 
			"installed": DirAccess.dir_exists_absolute(_home().path_join(".codex")), 
			"configured": _toml_has_section(codex_config_path())}, 
		{"id": "windsurf", "name": "Windsurf", 
			"installed": DirAccess.dir_exists_absolute(_home().path_join(".codeium/windsurf")), 
			"configured": _configured(windsurf_config_path(), "mcpServers")}, 
		{"id": "gemini_cli", "name": "Gemini CLI", 
			"installed": DirAccess.dir_exists_absolute(_home().path_join(".gemini")), 
			"configured": _configured(gemini_config_path(), "mcpServers")}, 
		{"id": "antigravity", "name": "Antigravity", 
			"installed": DirAccess.dir_exists_absolute(_home().path_join(".gemini/config"))\
			or DirAccess.dir_exists_absolute(_home().path_join(".gemini/antigravity")), 
			"configured": _configured(antigravity_config_path(), "mcpServers")}, 
	]








static func ensure_auto(port: int, token: String = "") -> Array:
	var out: Array = []
	out.append(_tag("Claude Code", ensure_mcp_json(port, token)))
	if DirAccess.dir_exists_absolute(_home().path_join(".cursor")):
		out.append(_tag("Cursor", ensure_cursor(port, token)))
	if DirAccess.dir_exists_absolute(_appdata_dir("Code")):
		out.append(_tag("VS Code", ensure_vscode(port, token)))
	return out





static func ensure_all(port: int, token: String = "") -> Array:
	var out: = ensure_auto(port, token)
	if DirAccess.dir_exists_absolute(_cline_storage_dir()):
		out.append(_tag("VS Code (Cline)", ensure_cline(port, token)))
	if DirAccess.dir_exists_absolute(_appdata_dir("Claude")):
		out.append(_tag("Claude Desktop", _merge(desktop_config_path(), "mcpServers", desktop_entry(port, token))))



	if DirAccess.dir_exists_absolute(_home().path_join(".codex")):
		out.append(_tag("Codex", ensure_codex(port, token)))
	if DirAccess.dir_exists_absolute(_home().path_join(".codeium/windsurf")):
		out.append(_tag("Windsurf", ensure_windsurf(port, token)))
	if DirAccess.dir_exists_absolute(_home().path_join(".gemini")):
		out.append(_tag("Gemini CLI", ensure_gemini(port, token)))
	if DirAccess.dir_exists_absolute(_home().path_join(".gemini/config"))\
	or DirAccess.dir_exists_absolute(_home().path_join(".gemini/antigravity")):
		out.append(_tag("Antigravity", ensure_antigravity(port, token)))
	return out


static func _tag(client_name: String, r: Dictionary) -> Dictionary:
	r["name"] = client_name
	return r



static func ensure_mcp_json(port: int, token: String = "") -> Dictionary:
	return _merge("res://.mcp.json", "mcpServers", entry(port, token))



static func ensure_cursor(port: int, token: String = "") -> Dictionary:
	_mkdir(".cursor")
	return _merge("res://.cursor/mcp.json", "mcpServers", entry(port, token))



static func ensure_vscode(port: int, token: String = "") -> Dictionary:
	_mkdir(".vscode")
	return _merge("res://.vscode/mcp.json", "servers", entry(port, token))




static func ensure_cline(port: int, token: String = "") -> Dictionary:
	return _merge_into_entry(cline_settings_path(), "mcpServers", cline_entry(port, token))










static func windsurf_config_path() -> String:
	return _home().path_join(".codeium/windsurf/mcp_config.json")


static func gemini_config_path() -> String:
	return _home().path_join(".gemini/settings.json")


static func antigravity_config_path() -> String:
	return _home().path_join(".gemini/config/mcp_config.json")


static func codex_config_path() -> String:
	return _home().path_join(".codex/config.toml")



static func ensure_windsurf(port: int, token: String = "") -> Dictionary:
	return _merge_into_entry(windsurf_config_path(), "mcpServers", {"serverUrl": mcp_url(port, token)})



static func ensure_gemini(port: int, token: String = "") -> Dictionary:
	return _merge_into_entry(gemini_config_path(), "mcpServers", {"httpUrl": mcp_url(port, token)})





static func ensure_antigravity(port: int, token: String = "") -> Dictionary:
	return _merge_into_entry(antigravity_config_path(), "mcpServers", {"serverUrl": mcp_url(port, token)})






static func ensure_codex(port: int, token: String = "") -> Dictionary:
	var path: = codex_config_path()
	var existed: = FileAccess.file_exists(path)
	var existing: = FileAccess.get_file_as_string(path) if existed else ""
	var res: = _codex_upsert(existing, port, token)
	if not bool(res["changed"]):
		return {"ok": true, "action": "unchanged", "path": path}
	var dir: = path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": error_string(FileAccess.get_open_error()), "path": path}
	f.store_string(String(res["text"]))
	f.close()
	return {"ok": true, "action": ("merged" if existed else "created"), "path": path}






static func _codex_upsert(existing: String, port: int, token: String = "") -> Dictionary:
	var header: = "[mcp_servers.%s]" % SERVER_KEY
	var desired: Array[String] = [header, "url = \"%s\"" % mcp_url(port, token), "enabled = true"]

	var lines: Array[String] = []
	if existing != "":
		for l in existing.split("\n"):
			lines.append(l)


	var start: = -1
	for i in lines.size():
		var s: = lines[i].strip_edges()
		if s == header or s == "[mcp_servers.\"%s\"]" % SERVER_KEY:
			start = i
			break

	var out: Array[String] = []
	if start == -1:
		out.append_array(lines)
		if not out.is_empty() and out[out.size() - 1].strip_edges() != "":
			out.append("")
		out.append_array(desired)
	else:
		var stop: = lines.size()
		for j in range(start + 1, lines.size()):
			if lines[j].strip_edges().begins_with("["):
				stop = j
				break
		if _rstrip_blanks(lines.slice(start, stop)) == desired:
			return {"text": existing, "changed": false}
		for k in start:
			out.append(lines[k])
		out.append_array(desired)
		for k in range(stop, lines.size()):
			out.append(lines[k])

	var payload: = "\n".join(PackedStringArray(out))
	if not payload.ends_with("\n"):
		payload += "\n"
	return {"text": payload, "changed": true}



static func _rstrip_blanks(arr: Array[String]) -> Array[String]:
	var out: Array[String] = arr.duplicate()
	while not out.is_empty() and out[out.size() - 1].strip_edges() == "":
		out.remove_at(out.size() - 1)
	return out



static func _toml_has_section(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	for l in FileAccess.get_file_as_string(path).split("\n"):
		var s: = l.strip_edges()
		if s == "[mcp_servers.%s]" % SERVER_KEY or s == "[mcp_servers.\"%s\"]" % SERVER_KEY:
			return true
	return false


static func _mkdir(dir_name: String) -> void :
	var d: = DirAccess.open("res://")
	if d != null and not d.dir_exists(dir_name):
		d.make_dir(dir_name)


static func _merge(path: String, root_key: String, ent: Dictionary) -> Dictionary:
	var data: Dictionary = {}
	var existed: = FileAccess.file_exists(path)
	var backup: = ""
	if existed:
		var text: = FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			data = parsed
		elif text.strip_edges() != "":



			backup = _backup_unparseable(path, text)
	if not (data.get(root_key) is Dictionary):
		data[root_key] = {}

	var cur: Variant = data[root_key].get(SERVER_KEY)
	if cur is Dictionary and JSON.stringify(cur) == JSON.stringify(ent):
		return {"ok": true, "action": "unchanged", "path": path}
	data[root_key][SERVER_KEY] = ent
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": error_string(FileAccess.get_open_error()), "path": path}
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	if Engine.is_editor_hint() and path.begins_with("res://"):
		EditorInterface.get_resource_filesystem().update_file(path)
	var result: = {"ok": true, "action": ("merged" if existed else "created"), "path": path}
	if backup != "":

		result["action"] = "rewritten"
		result["warning"] = "previous file was not valid JSON; backed up to " + backup
		result["backup"] = backup
	return result






static func _merge_into_entry(path: String, root_key: String, fields: Dictionary) -> Dictionary:
	var data: Dictionary = {}
	var existed: = FileAccess.file_exists(path)
	var backup: = ""
	if existed:
		var text: = FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			data = parsed
		elif text.strip_edges() != "":
			backup = _backup_unparseable(path, text)
	else:
		var dir: = path.get_base_dir()
		if dir != "" and not DirAccess.dir_exists_absolute(dir):
			DirAccess.make_dir_recursive_absolute(dir)
	if not (data.get(root_key) is Dictionary):
		data[root_key] = {}
	var cur: Variant = data[root_key].get(SERVER_KEY)
	var ent: Dictionary = (cur as Dictionary).duplicate() if cur is Dictionary else {}
	var changed: = false
	for k in fields:
		if not ent.has(k) or JSON.stringify(ent[k]) != JSON.stringify(fields[k]):
			ent[k] = fields[k]
			changed = true

	if not changed and backup == "":
		return {"ok": true, "action": "unchanged", "path": path}
	data[root_key][SERVER_KEY] = ent
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": error_string(FileAccess.get_open_error()), "path": path}
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	var result: = {"ok": true, "action": ("merged" if existed else "created"), "path": path}
	if backup != "":
		result["action"] = "rewritten"
		result["warning"] = "previous file was not valid JSON; backed up to " + backup
		result["backup"] = backup
	return result





static func _backup_unparseable(path: String, text: String) -> String:
	var stamp: = Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "-")
	var bak: = "%s.invalid-%s.bak" % [path, stamp]
	var f: = FileAccess.open(bak, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(text)
	f.close()
	if Engine.is_editor_hint() and bak.begins_with("res://"):
		EditorInterface.get_resource_filesystem().update_file(bak)
	return bak
